import {createClient,type SupabaseClient} from "@supabase/supabase-js";
import {createInterface} from "node:readline/promises";
import {stdin as input,stdout as output} from "node:process";

async function readHidden(prompt:string):Promise<string>{
  if(!input.isTTY||typeof input.setRawMode!=="function")throw new Error("Run the agent in an interactive Windows PowerShell or Terminal window.");
  output.write(prompt);
  return await new Promise((resolve,reject)=>{
    let value="";
    const finish=(error?:Error)=>{input.removeListener("data",onData);input.setRawMode(false);input.pause();output.write("\\n");if(error)reject(error);else resolve(value);};
    const onData=(chunk:Buffer|string)=>{for(const ch of chunk.toString("utf8")){if(ch==="\\u0003"){finish(new Error("Sign-in cancelled."));return;}if(ch==="\\r"||ch==="\\n"){finish();return;}if(ch==="\\u007f"||ch==="\\b"){value=value.slice(0,-1);continue;}value+=ch;}};
    input.setRawMode(true);input.resume();input.on("data",onData);
  });
}
export async function authenticate():Promise<SupabaseClient>{
  const url=process.env.SUPABASE_URL?.trim(),key=process.env.SUPABASE_PUBLISHABLE_KEY?.trim();
  if(!url||!key)throw new Error("Set SUPABASE_URL and the public SUPABASE_PUBLISHABLE_KEY in desktop-agent/.env first.");
  const supabase=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
  const rl=createInterface({input,output});
  let email="";
  try{email=(await rl.question("Velora account email: ")).trim();}finally{rl.close();}
  if(!email||!email.includes("@"))throw new Error("Enter a valid account email.");
  const password=await readHidden("Velora password (input hidden): ");
  if(!password)throw new Error("Password is required.");
  const {data,error}=await supabase.auth.signInWithPassword({email,password});
  if(error||!data.session)throw new Error("Sign-in failed: "+(error?.message||"No session returned."));
  console.log("Signed in. Session remains in memory and is not written to disk.");
  return supabase;
}
