import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { createInterface } from "node:readline/promises";
import { stdin as input, stdout as output } from "node:process";

export async function authenticate(): Promise<SupabaseClient> {
  const url=process.env.SUPABASE_URL?.trim(), key=process.env.SUPABASE_PUBLISHABLE_KEY?.trim();
  if(!url||!key||key.includes("PASTE_THE_PUBLIC")) throw new Error("Set SUPABASE_URL and the public SUPABASE_PUBLISHABLE_KEY in desktop-agent/.env first.");
  const supabase=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
  const rl=createInterface({input,output});
  try {
    const email=(await rl.question("Velora account email: ")).trim();
    if(!email||!email.includes("@")) throw new Error("Enter a valid account email.");
    const {error:sendError}=await supabase.auth.signInWithOtp({email,options:{shouldCreateUser:false}});
    if(sendError) throw new Error("Could not send sign-in code: "+sendError.message);
    const token=(await rl.question("Enter the one-time code sent to your email: ")).trim().replace(/\\s/g,"");
    if(!/^\\d{6,8}$/.test(token)) throw new Error("The email code should contain 6–8 digits.");
    const {data,error}=await supabase.auth.verifyOtp({email,token,type:"email"});
    if(error||!data.session) throw new Error("Sign-in failed: "+(error?.message||"No session returned."));
    console.log("Signed in. Session remains in memory and is not written to disk.");
    return supabase;
  } finally { rl.close(); }
}
