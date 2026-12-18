import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
const env=(k:string)=>Deno.env.get(k)||"";
const redirect=(status:string)=>Response.redirect("https://odorhenry002.github.io/velora-intelligence-site/action-control-centre.html?gmail_oauth="+encodeURIComponent(status),303);
async function sha(v:string){const d=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(v));return [...new Uint8Array(d)].map(x=>x.toString(16).padStart(2,"0")).join("");}
const b64=(b:Uint8Array)=>btoa(String.fromCharCode(...b));
async function encrypt(value:string,keyText:string){const raw=Uint8Array.from(atob(keyText),c=>c.charCodeAt(0));if(raw.length!==32)throw new Error("GMAIL_TOKEN_ENCRYPTION_KEY must be base64-encoded 32-byte key");const key=await crypto.subtle.importKey("raw",raw,{name:"AES-GCM"},false,["encrypt"]);const iv=crypto.getRandomValues(new Uint8Array(12));const cipher=await crypto.subtle.encrypt({name:"AES-GCM",iv},key,new TextEncoder().encode(value));return {ciphertext:b64(new Uint8Array(cipher)),iv:b64(iv)};}
Deno.serve(async(req:Request)=>{
 if(req.method!=="GET")return new Response("GET required",{status:405});
 const u=new URL(req.url),code=u.searchParams.get("code"),state=u.searchParams.get("state"),error=u.searchParams.get("error");
 if(error||!code||!state)return redirect("failed");
 const url=env("SUPABASE_URL"),service=env("SUPABASE_SERVICE_ROLE_KEY"),client=env("GOOGLE_CLIENT_ID"),secret=env("GOOGLE_CLIENT_SECRET"),encKey=env("GMAIL_TOKEN_ENCRYPTION_KEY");
 if(!url||!service||!client||!secret||!encKey)return new Response("Velora Gmail OAuth callback is not configured. Ask the workspace administrator to complete server configuration.",{status:503});
 const db=createClient(url,service,{auth:{persistSession:false}});
 const {data:pending}=await db.from("velora_google_oauth_states").select("*").eq("state_hash",await sha(state)).is("consumed_at",null).gt("expires_at",new Date().toISOString()).maybeSingle();
 if(!pending)return new Response("OAuth state invalid or expired. Return to Velora and start again.",{status:400});
 await db.from("velora_google_oauth_states").update({consumed_at:new Date().toISOString()}).eq("id",pending.id).is("consumed_at",null);
 const callback=env("GOOGLE_OAUTH_REDIRECT_URI")||`${url}/functions/v1/velora-google-oauth-callback`;
 const tr=await fetch("https://oauth2.googleapis.com/token",{method:"POST",headers:{"Content-Type":"application/x-www-form-urlencoded"},body:new URLSearchParams({code,client_id:client,client_secret:secret,redirect_uri:callback,grant_type:"authorization_code"})});
 const td=await tr.json();if(!tr.ok||!td.access_token)return redirect("token_exchange_failed");
 const pr=await fetch("https://www.googleapis.com/oauth2/v2/userinfo",{headers:{Authorization:`Bearer ${td.access_token}`}});const profile=await pr.json();
 if(!pr.ok||String(profile.email||"").toLowerCase()!==String(pending.expected_email).toLowerCase())return redirect("wrong_account");
 if(!td.refresh_token)return redirect("missing_refresh_token");
 const granted=String(td.scope||"").split(" ");
 const required=["https://www.googleapis.com/auth/gmail.send","https://www.googleapis.com/auth/gmail.readonly"];
 if(!required.every(s=>granted.includes(s)))return redirect("missing_scopes");
 let encrypted;try{encrypted=await encrypt(td.refresh_token,encKey);}catch{return new Response("Encryption configuration error. No token was stored.",{status:503});}
 const {error:saveError}=await db.from("velora_gmail_connections").upsert({organization_id:pending.organization_id,user_id:pending.user_id,email:profile.email,google_user_id:profile.id||null,refresh_token_ciphertext:encrypted.ciphertext,refresh_token_iv:encrypted.iv,scopes:granted,connection_status:"connected",connected_at:new Date().toISOString(),updated_at:new Date().toISOString()},{onConflict:"organization_id,email"});
 if(saveError)return new Response("Could not securely store Gmail connection. No connection was activated.",{status:500});
 await db.from("velora_action_audit").insert({organization_id:pending.organization_id,actor_id:pending.user_id,event_type:"gmail_oauth_connected",details:{email:profile.email,scopes:granted}});
 return redirect("connected");
});