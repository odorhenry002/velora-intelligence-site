import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
const env=(k:string)=>Deno.env.get(k)||"";
const secrets=(()=>{try{return JSON.parse(env("SUPABASE_SECRET_KEYS")||"{}")}catch{return {}}})();
const pubs=(()=>{try{return JSON.parse(env("SUPABASE_PUBLISHABLE_KEYS")||"{}")}catch{return {}}})();
const publishable=env("SUPABASE_ANON_KEY")||env("SUPABASE_PUBLISHABLE_KEY")||pubs.default||"";
const service=env("SUPABASE_SERVICE_ROLE_KEY")||env("SUPABASE_SECRET_KEY")||secrets.default||"";
const origins=new Set(["https://odorhenry002.github.io","https://velora-intelligence-site.netlify.app","https://velora-intelligence-site.vercel.app"]);
const cors=(req:Request)=>{const origin=req.headers.get("Origin")||"";return {"Access-Control-Allow-Origin":origins.has(origin)?origin:"https://odorhenry002.github.io","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"}};
const json=(req:Request,body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors(req),"Content-Type":"application/json","Cache-Control":"no-store"}});
Deno.serve(async(req:Request)=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors(req)});
 if(req.method!=="POST")return json(req,{error:"POST required"},405);
 const auth=req.headers.get("Authorization")||"";
 if(!auth.startsWith("Bearer "))return json(req,{error:"Sign in to Velora first."},401);
 if(!env("SUPABASE_URL")||!publishable||!service)return json(req,{error:"Backend configuration unavailable."},503);
 const userClient=createClient(env("SUPABASE_URL"),publishable,{global:{headers:{Authorization:auth}},auth:{persistSession:false,autoRefreshToken:false}});
 const {data:userData,error:userError}=await userClient.auth.getUser(auth.slice(7));
 if(userError||!userData.user)return json(req,{error:"Your Velora session is invalid or expired."},401);
 let body:Record<string,unknown>;try{body=await req.json()}catch{return json(req,{error:"Valid JSON required."},400)}
 const organizationId=String(body.organization_id||"");
 if(!/^[0-9a-f-]{36}$/i.test(organizationId))return json(req,{error:"Valid organization_id required."},400);
 const admin=createClient(env("SUPABASE_URL"),service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:org,error:orgError}=await admin.from("organizations").select("id,owner_id").eq("id",organizationId).maybeSingle();
 if(orgError||!org||org.owner_id!==userData.user.id)return json(req,{error:"Only the workspace owner can test the Paystack connection."},403);
 const {data:providerRecord}=await admin.from("velora_platform_account_registry").select("metadata").eq("organization_id",organizationId).eq("provider_key","paystack").maybeSingle();
 const priorMetadata=providerRecord?.metadata||{};
 const key=env("PAYSTACK_SECRET_KEY");
 if(!key)return json(req,{error:"PAYSTACK_SECRET_KEY is not configured in Supabase Edge Function secrets. No transaction was created."},503);
 const environment=key.startsWith("sk_live_")?"live":key.startsWith("sk_test_")?"test":"unknown";
 if(environment==="unknown")return json(req,{error:"Paystack key format is not recognised. No transaction was created."},503);
 let response:Response;
 try{
  response=await fetch("https://api.paystack.co/transaction/totals",{method:"GET",headers:{Authorization:"Bearer "+key,Accept:"application/json"},signal:AbortSignal.timeout(15000),redirect:"error"});
 }catch{return json(req,{error:"Paystack read-only health request failed to reach the provider. No transaction was created."},502)}
 const result=await response.json().catch(()=>({}));
 if(!response.ok||result?.status!==true){
  const status=response.status===401||response.status===403?"reconnect_required":"blocked";
  await admin.from("velora_platform_account_registry").update({
   connection_status:status,last_connection_check_at:new Date().toISOString(),
   last_error:"Paystack read-only health check failed (HTTP "+response.status+").",
   metadata:{...priorMetadata,api_status:"read_only_health_check_failed",oauth_supported:false,oauth_configured:false,last_test_environment:environment,last_test_at:new Date().toISOString()}
  }).eq("organization_id",organizationId).eq("provider_key","paystack");
  await admin.from("velora_platform_connection_events").insert({
   organization_id:organizationId,provider_key:"paystack",actor_user_id:userData.user.id,
   event_type:"connection_tested",outcome:"failure",granted_scopes:[],error_code:"http_"+response.status,
   details:{environment,operation:"GET /transaction/totals",provider_status_code:response.status,write_operation_performed:false}
  });
  return json(req,{error:"Paystack rejected the read-only API check (HTTP "+response.status+"). No transaction was created.",environment,provider_status_code:response.status},502);
 }
 const checkedAt=new Date().toISOString();
 const {error:updateError}=await admin.from("velora_platform_account_registry").update({
  connection_status:"connected",last_connection_check_at:checkedAt,last_error:null,
  metadata:{...priorMetadata,api_availability:"official_rest_api",api_status:"read_only_transaction_totals_verified",oauth_supported:false,oauth_configured:false,auth_method:"server_side_secret_key",last_test_environment:environment,last_test_at:checkedAt,last_test_operation:"GET /transaction/totals",write_operation_performed:false,permission_review_status:"server_secret_configured"}
 }).eq("organization_id",organizationId).eq("provider_key","paystack");
 if(updateError)return json(req,{error:"Paystack read test passed, but Velora could not save the connection status.",environment,provider_status_code:response.status},500);
 await admin.from("velora_platform_connection_events").insert({
  organization_id:organizationId,provider_key:"paystack",actor_user_id:userData.user.id,
  event_type:"connection_tested",outcome:"success",granted_scopes:[],error_code:null,
  details:{environment,operation:"GET /transaction/totals",provider_status_code:response.status,write_operation_performed:false}
 });
 await admin.from("velora_action_audit").insert({organization_id:organizationId,actor_id:userData.user.id,event_type:"paystack_read_only_health_check",details:{environment,provider_status_code:response.status,operation:"GET /transaction/totals",write_operation_performed:false}});
 return json(req,{ok:true,provider:"Paystack",environment,provider_status_code:response.status,test_type:"read_only_transaction_totals",write_operation_performed:false,message:"Paystack API authentication passed. No payment, charge, order or transaction was created."});
});