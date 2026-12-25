import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { handleShopifyCallback } from "./shopify-callback-handler.ts";
import { canonicalizeShopifyQuery, hmacSha256Hex } from "./shopify-oauth.ts";

const JWT_SECRET = "velora-e2e-only-jwt-secret-never-use-in-production";
const SHOPIFY_SECRET = "velora-e2e-only-shopify-secret";
const RAW_STATE = "a".repeat(64);
const SHOP = "velora-demo.myshopify.com";

function base64url(value: Uint8Array): string {
  let binary = "";
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("=", "").replaceAll("+", "-").replaceAll("/", "_");
}
async function jwtForRole(role: string): Promise<string> {
  const now = Math.floor(Date.now()/1000);
  const header = base64url(new TextEncoder().encode(JSON.stringify({alg:"HS256",typ:"JWT"})));
  const payload = base64url(new TextEncoder().encode(JSON.stringify({role,iss:"supabase",iat:now,exp:now+300})));
  const input = header+"."+payload;
  const key = await crypto.subtle.importKey("raw",new TextEncoder().encode(JWT_SECRET),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC",key,new TextEncoder().encode(input)));
  return input+"."+base64url(signature);
}
async function signedUrl(): Promise<string> {
  const params = new URLSearchParams({
    code:"mock-one-time-code",shop:SHOP,state:RAW_STATE,timestamp:String(Math.floor(Date.now()/1000)),
  });
  params.set("hmac",await hmacSha256Hex(SHOPIFY_SECRET,canonicalizeShopifyQuery(params)));
  return "https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/commerce-connection-callback?"+params.toString();
}

Deno.test("real callback -> PostgREST service-role RPCs -> migrated PostgreSQL + Supabase Vault", async () => {
  const postgrestUrl = Deno.env.get("E2E_POSTGREST_URL") || "http://127.0.0.1:3000";
  const jwt = await jwtForRole("service_role");
  const response = await handleShopifyCallback(
    new Request(await signedUrl(),{method:"GET"}),
    {
      env:(name:string)=>({
        SUPABASE_URL:"https://gecptrxvdjwdtlktmmry.supabase.co",
        SUPABASE_SERVICE_ROLE_KEY:jwt,
        SHOPIFY_CLIENT_ID:"e2e-client-id",
        SHOPIFY_CLIENT_SECRET:SHOPIFY_SECRET,
      } as Record<string,string>)[name] || "",
      createAdmin:(_url:string,key:string)=>{
        const client=createClient(postgrestUrl,key,{
          auth:{persistSession:false,autoRefreshToken:false},
          global:{headers:{apikey:key}},
        });
        return {
          rpc:async(name:string,args:Record<string,unknown>)=>{
            const result=await client.rpc(name,args);
            // Diagnostic metadata only: never emit request args, JWTs, or secret values.
            console.log("E2E_RPC_RESULT",JSON.stringify({
              name,
              error:result.error ? {
                code:result.error.code,
                message:result.error.message,
                details:result.error.details,
                hint:result.error.hint,
              } : null,
              rowCount:Array.isArray(result.data) ? result.data.length : (result.data===null ? 0 : 1),
            }));
            return result;
          },
        };
      },
      fetcher:async (input:RequestInfo|URL,init?:RequestInit)=>{
        if(String(input)!=="https://"+SHOP+"/admin/oauth/access_token") throw new Error("Unexpected external request: "+String(input));
        if(init?.method!=="POST") throw new Error("Shopify token exchange must be POST");
        return new Response(JSON.stringify({
          access_token:"isolated-e2e-access-token",
          scope:"read_products,read_inventory",
          expires_in:3600,
        }),{status:200,headers:{"content-type":"application/json"}});
      },
      now:()=>Date.now(),
    },
  );
  if(response.status!==303) throw new Error("Callback did not complete: HTTP "+response.status+" "+await response.text());
  const location=response.headers.get("location")||"";
  if(!location.includes("commerce_connection=shopify_success")) throw new Error("Missing successful callback redirect");
  if(location.includes("isolated-e2e-access-token")) throw new Error("Token leaked into redirect");
  const anonJwt = await jwtForRole("anon");
  const anon = createClient(postgrestUrl,anonJwt,{
    auth:{persistSession:false,autoRefreshToken:false},
    global:{headers:{apikey:anonJwt}},
  });
  const denied=await anon.rpc("velora_consume_shopify_oauth_state",{
    p_state_hash:"ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb",
    p_shop_domain:SHOP,
    p_redirect_uri:"https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/commerce-connection-callback",
  });
  if(!denied.error) throw new Error("Unauthenticated PostgREST caller unexpectedly executed the service-only RPC");
});
