import "dotenv/config";
import {hostname} from "node:os";
import {randomUUID} from "node:crypto";
import {mkdir,readFile,writeFile} from "node:fs/promises";
import {join} from "node:path";
import {homedir} from "node:os";
import {chromium,type BrowserContext} from "playwright";
import type {SupabaseClient} from "@supabase/supabase-js";
import {authenticate} from "./auth.js";
import {fillSupportedFields,type ApplicationPackage} from "./portal.js";

const root=join(process.env.LOCALAPPDATA||join(homedir(),"AppData","Local"),"Velora","DesktopAgent");
const profileDir=join(root,"BrowserProfile"),workerFile=join(root,"worker-id.txt");
const pause=(ms:number)=>new Promise(r=>setTimeout(r,ms));
const MAX_OPEN_PORTAL_TABS=5;
const POLL_MIN_SECONDS=20;
const POLL_MAX_SECONDS=300;
const SYNC_INTERVAL_MS=15*60*1000;
type QueueName="velora-browser-agent-queue"|"velora-submission-agent-queue";

async function getWorkerId(){
  await mkdir(root,{recursive:true});
  try{const s=(await readFile(workerFile,"utf8")).trim();if(s.length>=8)return s;}catch{}
  const id="velora-win-"+hostname().toLowerCase().replace(/[^a-z0-9-]/g,"").slice(0,30)+"-"+randomUUID();
  await writeFile(workerFile,id,{encoding:"utf8",mode:0o600});
  return id;
}
async function queue(db:SupabaseClient,name:QueueName,body:Record<string,unknown>):Promise<any>{
  const {data,error}=await db.functions.invoke(name,{body});
  if(error)throw new Error(error.message||name+" request failed.");
  if(data?.error)throw new Error(String(data.error));
  return data;
}
async function updatePresence(db:SupabaseClient,userId:string,id:string,state:"online"|"paused"|"offline"|"error",lastError:string|null=null){
  const {error}=await db.from("velora_desktop_agent_status").upsert({
    user_id:userId,worker_id:id,agent_version:"0.2.1",state,last_seen_at:new Date().toISOString(),
    last_error:lastError,updated_at:new Date().toISOString()
  },{onConflict:"user_id"});
  if(error)throw new Error("Desktop agent status update failed: "+error.message);
}
async function pauseRequested(db:SupabaseClient,userId:string){
  const {data,error}=await db.from("velora_desktop_agent_status").select("pause_requested").eq("user_id",userId).maybeSingle();
  if(error)throw new Error("Could not read desktop agent controls: "+error.message);
  return data?.pause_requested===true;
}
async function handleClaimed(db:SupabaseClient,id:string,context:BrowserContext,name:QueueName,r:any){
  const job=String(r.job_id||"");
  const p=r.package as ApplicationPackage|undefined;
  let leaseLost=false,heartbeatBusy=false;
  const heartbeat=setInterval(async()=>{
    if(heartbeatBusy||leaseLost)return;
    heartbeatBusy=true;
    try{await queue(db,name,{action:"heartbeat",worker_id:id,job_id:job});}
    catch(e){leaseLost=true;console.error("Task lease heartbeat failed; this task must not be treated as submitted:",e instanceof Error?e.message:e);}
    finally{heartbeatBusy=false;}
  },15000);
  try{
    if(!job||!p?.sourceUrl||!p.targetHost){
      await queue(db,name,{action:"report",worker_id:id,job_id:job,outcome:"blocked",report:{stage:"package_validation",reason:"Incomplete application package.",final_submit_clicked:false}});
      return true;
    }
    if(p.adapterVerified!==true||!p.portalAdapterVersion){
      await queue(db,name,{action:"report",worker_id:id,job_id:job,outcome:"blocked",report:{
        stage:"adapter_verification",reason:"This portal adapter has not passed a controlled live verification. Manual route review is required.",
        provider:p.portalProvider||"unknown",adapter_version:p.portalAdapterVersion||null,
        adapter_verified:false,final_submit_clicked:false
      }});
      console.log("Application "+p.applicationId+" held: portal adapter is not verified.");
      return true;
    }
    const kind=(p.applicationType||"job").toLowerCase();
    if(kind==="job"&&!p.cvBase64){
      await queue(db,name,{action:"report",worker_id:id,job_id:job,outcome:"blocked",report:{
        stage:"document_validation",reason:"The tailored CV PDF is missing. No employer portal was opened.",
        application_type:kind,final_submit_clicked:false
      }});
      console.log("Application "+p.applicationId+" held: tailored CV package is missing.");
      return true;
    }
    const u=new URL(p.sourceUrl);
    if(u.protocol!=="https:"||u.username||u.password||!(u.hostname===p.targetHost||u.hostname.endsWith("."+p.targetHost))){
      throw new Error("Official URL does not match the verified HTTPS host.");
    }
    const page=await context.newPage();
    await page.goto(u.toString(),{waitUntil:"domcontentloaded",timeout:45000});
    if(leaseLost)throw new Error("Queue lease heartbeat was lost. Stop and inspect this application before retrying.");
    const result=await fillSupportedFields(page,p);
    if(leaseLost)throw new Error("Queue lease heartbeat was lost. Stop and inspect this application before retrying.");
    const outcome=result.filled.length?"filled":"blocked";
    const report={
      stage:"portal_fill_and_review",provider:result.provider,host:u.hostname,
      application_type:(p as any).applicationType||"job",
      filled_count:result.filled.length,filled_fields:result.filled.slice(0,40),
      skipped:result.skipped.slice(0,30),blockers:result.blockers.slice(0,20),
      adapter_verified:true,adapter_version:p.portalAdapterVersion,
      final_submit_clicked:false,auto_submit_allowed:false,screenshot_saved:false,
      completed_at:new Date().toISOString()
    };
    try{
      await page.screenshot({path:join(root,"application-"+p.applicationId+".png"),fullPage:false});
      report.screenshot_saved=true;
    }catch(e){console.warn("Local screenshot could not be saved:",e instanceof Error?e.message:e);}
    await queue(db,name,{action:"report",worker_id:id,job_id:job,outcome,report});
    console.log("Application "+p.applicationId+": "+outcome+". Filled "+result.filled.length+" supported fields.");
    if(result.blockers.length)console.log("Manual checkpoints: "+result.blockers.join(" | "));
    console.log("Portal left open for your review. Velora has NOT clicked Submit.");
  }catch(e){
    const reason=e instanceof Error?e.message:"Unknown browser error";
    try{await queue(db,name,{action:"report",worker_id:id,job_id:job,outcome:"blocked",report:{stage:"browser_execution",reason,final_submit_clicked:false}});}
    catch(reportError){console.error("Could not report blocked task; lease recovery will handle it:",reportError instanceof Error?reportError.message:reportError);}
    console.error("Application blocked:",reason);
  }finally{clearInterval(heartbeat);}
  return true;
}
async function claimNext(db:SupabaseClient,id:string,context:BrowserContext){
  const browser=await queue(db,"velora-browser-agent-queue",{action:"claim",worker_id:id});
  if(browser?.claimed)return await handleClaimed(db,id,context,"velora-browser-agent-queue",browser);
  const unified=await queue(db,"velora-submission-agent-queue",{action:"claim",worker_id:id});
  if(unified?.claimed)return await handleClaimed(db,id,context,"velora-submission-agent-queue",unified);
  return false;
}
async function syncSubmissionCases(db:SupabaseClient){
  const result=await queue(db,"velora-submission-agent-queue",{action:"sync"});
  console.log("Unified submission sync completed:",JSON.stringify(result.sync||{}));
}

async function main(){
  console.log("VELORA DESKTOP AGENT — continuous multi-category safe fill-and-review mode");
  console.log("Portal passwords, cookies and sessions stay on this laptop.");
  const db=await authenticate(),id=await getWorkerId();
  const {data:userData,error:userError}=await db.auth.getUser();
  if(userError||!userData.user)throw new Error("Authenticated user could not be verified.");
  const userId=userData.user.id;
  await mkdir(profileDir,{recursive:true});
  await updatePresence(db,userId,id,"online");
  try{await syncSubmissionCases(db);}catch(e){console.error("Initial grant/tender/freelance/supplier sync failed:",e instanceof Error?e.message:e);}
  const context=await chromium.launchPersistentContext(profileDir,{headless:false,viewport:{width:1365,height:900}});
  for(const page of context.pages()){if(!page.url()||page.url()==="about:blank")await page.close().catch(()=>{});}
  console.log("Worker: "+id);
  console.log("Browser profile: "+profileDir);
  console.log("Maximum open review tabs: "+MAX_OPEN_PORTAL_TABS+". Close reviewed tabs to let the worker continue.");
  console.log("Keep this laptop awake and online while the agent runs.");
  const seconds=Math.max(POLL_MIN_SECONDS,Math.min(POLL_MAX_SECONDS,Number(process.env.POLL_SECONDS||30)));
  let stop=false,lastState:"online"|"paused"="online",presenceBusy=false,lastSyncAt=Date.now();
  process.on("SIGINT",()=>{stop=true;});
  const presenceTimer=setInterval(async()=>{
    if(presenceBusy||stop)return;
    presenceBusy=true;
    try{await updatePresence(db,userId,id,lastState);}catch(e){console.error("Presence heartbeat failed:",e instanceof Error?e.message:e);}
    finally{presenceBusy=false;}
  },15000);
  try{
    while(!stop){
      try{
        if(await pauseRequested(db,userId)){
          lastState="paused";
          await updatePresence(db,userId,id,"paused");
          await pause(10000);
          continue;
        }
        lastState="online";
        if(Date.now()-lastSyncAt>=SYNC_INTERVAL_MS){
          try{await syncSubmissionCases(db);}catch(e){console.error("Scheduled submission sync failed:",e instanceof Error?e.message:e);}
          lastSyncAt=Date.now();
        }
        const openPages=context.pages().filter(p=>!p.isClosed());
        if(openPages.length>=MAX_OPEN_PORTAL_TABS){
          console.log("Review-tab limit reached. Close a reviewed portal tab to resume queue processing.");
          await pause(10000);
          continue;
        }
        const did=await claimNext(db,id,context);
        if(!did)await pause(seconds*1000);
      }catch(e){
        const message=e instanceof Error?e.message:"Unknown agent error";
        console.error("Agent cycle failed:",message);
        await updatePresence(db,userId,id,"error",message.slice(0,500)).catch(()=>{});
        lastState="online";
        await pause(30000);
      }
    }
  }finally{
    clearInterval(presenceTimer);
    await updatePresence(db,userId,id,"offline").catch(()=>{});
    await context.close();
    await db.auth.signOut().catch(()=>{});
  }
}
main().catch(e=>{console.error(e instanceof Error?e.message:e);process.exitCode=1;});
