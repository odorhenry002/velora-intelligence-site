import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { summarizeStoreRevenue } from "./revenue-summary.ts";
const _secretKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}"); } catch { return {}; } })();
const _publishableKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}"); } catch { return {}; } })();
const _publishable = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || _publishableKeys.default || "";
const _secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY") || _secretKeys.default || "";


const ALLOWED_ORIGINS = new Set([
  "https://velora-intelligence-site.vercel.app",
  "https://velora-intelligence-site-org.vercel.app",
  "https://velora-intelligence-org.github.io",
  "https://velora-intelligence-site.netlify.app",
  "https://odorhenry002.github.io"
]);
const corsHeadersFor = (origin: string) => ({
  ...(ALLOWED_ORIGINS.has(origin) ? { "Access-Control-Allow-Origin": origin } : {}),
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Vary": "Origin"
});
const json = (body: unknown, status = 200, origin = "") =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeadersFor(origin), "Content-Type": "application/json" } });
const isLivePaystackReceiptEvidence = (notes: unknown): boolean => {
  if (typeof notes !== "string") return false;
  try {
    const evidence = JSON.parse(notes);
    return !!evidence &&
      typeof evidence === "object" &&
      !Array.isArray(evidence) &&
      evidence.provider === "Paystack" &&
      evidence.paystack_domain === "live" &&
      ["server_to_server_success", "owner_reconciliation_server_to_server_success"].includes(evidence.verification) &&
      (typeof evidence.transaction_id === "number"
        ? Number.isSafeInteger(evidence.transaction_id) && evidence.transaction_id > 0
        : typeof evidence.transaction_id === "string" &&
          /^\d+$/.test(evidence.transaction_id.trim()) &&
          Number.isSafeInteger(Number(evidence.transaction_id)));
  } catch {
    return false;
  }
};

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin") || "";
  if (origin && !ALLOWED_ORIGINS.has(origin)) return json({error:"Origin not allowed"},403);
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: corsHeadersFor(origin) });
  const jsonForOrigin = (body: unknown, status = 200) => json(body, status, origin);
  if (!["GET","POST"].includes(req.method)) return jsonForOrigin({error:"Method not allowed"},405);
  const auth = req.headers.get("Authorization") || "";
  const url = Deno.env.get("SUPABASE_URL");
  const anon = _publishable;
  const service = _secret;
  if (!auth.startsWith("Bearer ") || !url || !anon || !service) return jsonForOrigin({error:"Sign in or function configuration unavailable."},401);
  try {
    const userClient = createClient(url,anon,{global:{headers:{Authorization:auth}},auth:{persistSession:false}});
    const {data:{user},error:userError}=await userClient.auth.getUser();
    if(userError || !user) return jsonForOrigin({error:"Session invalid. Sign in again."},401);
    const admin=createClient(url,service,{auth:{persistSession:false}});
    const {data:members,error:memberError}=await admin.from("organization_members").select("organization_id,role").eq("user_id",user.id).eq("role","owner");
    if(memberError) throw memberError;
    if(!members?.length) return jsonForOrigin({error:"Owner access required."},403);
    const orgIds=members.map(x=>x.organization_id);
    const {data:orgs,error:orgError}=await admin.from("organizations").select("id,name").in("id",orgIds).eq("name","VELORA INTELLIGENCE");
    if(orgError) throw orgError;
    if(!orgs?.length) return jsonForOrigin({error:"Velora workspace owner access required."},403);

    if(req.method==="GET" && new URL(req.url).searchParams.get("summary")==="1"){
      const [orderResult,receiptResult]=await Promise.all([
        admin.from("store_orders")
          .select("id,status,amount_kobo,currency_code,paid_at")
          .order("created_at",{ascending:false}).limit(1000),
        admin.from("global_revenue_ledger")
          .select("id,store_order_id,entry_type,status,amount,currency_code,evidence_notes,verified_at")
          .eq("organization_id",orgs[0].id).eq("entry_type","receipt").limit(1000)
      ]);
      if(orderResult.error) throw orderResult.error;
      if(receiptResult.error) throw receiptResult.error;
      const orders=orderResult.data||[];
      const receipts=receiptResult.data||[];
      const summary=summarizeStoreRevenue(orders,receipts,orders.length>=1000||receipts.length>=1000);
      return jsonForOrigin({summary,generated_at:new Date().toISOString()});
    }

    if(req.method==="GET"){
      const {data:orders,error:ordersError}=await admin.from("store_orders")
        .select("id,product_id,user_id,customer_email,amount_kobo,currency_code,paystack_reference,status,paid_at,created_at,store_products(name,slug,product_type)")
        .order("created_at",{ascending:false}).limit(500);
      if(ordersError) throw ordersError;
      const ids=(orders||[]).map(x=>x.id);
      const {data:fulfilments,error:fulfilError}=ids.length
        ? await admin.from("store_order_fulfilments").select("*").in("order_id",ids)
        : {data:[],error:null};
      if(fulfilError) throw fulfilError;
      return jsonForOrigin({orders:orders||[],fulfilments:fulfilments||[],retrieved_at:new Date().toISOString(),
        note:"Paid revenue is counted only from orders whose status is paid after server-side Paystack verification. Pending orders are not revenue."});
    }

    const body=await req.json();
    if(body.action==="reconcile"){
      const orderId=String(body.order_id||"");
      if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(orderId)) return jsonForOrigin({error:"Invalid order ID."},400);
      const paystackKey=Deno.env.get("PAYSTACK_SECRET_KEY");
      if(!paystackKey) return jsonForOrigin({error:"Paystack verification is not configured."},503);
      const {data:order,error:orderError}=await admin.from("store_orders")
        .select("id,user_id,amount_kobo,currency_code,paystack_reference,status,store_products(product_type)")
        .eq("id",orderId).maybeSingle();
      if(orderError) throw orderError;
      if(!order) return jsonForOrigin({error:"Order not found."},404);
      if(order.status!=="pending" && order.status!=="paid") return jsonForOrigin({error:"Only pending or already-paid orders can be reconciled."},409);
      if(!/^VELORA-[A-F0-9]{32}$/.test(order.paystack_reference||"")) return jsonForOrigin({error:"Order has no valid Paystack reference."},409);
      const verifyResponse=await fetch("https://api.paystack.co/transaction/verify/"+encodeURIComponent(order.paystack_reference),{
        headers:{Authorization:"Bearer "+paystackKey}
      });
      const verification=await verifyResponse.json();
      if(!verifyResponse.ok || !verification?.status || !verification?.data) {
        console.error("Paystack reconciliation request failed:",verification?.message||verifyResponse.status);
        return jsonForOrigin({error:"Paystack could not confirm this transaction yet. The order remains unchanged."},502);
      }
      const tx=verification.data;
      if(tx.reference!==order.paystack_reference || Number(tx.amount)!==Number(order.amount_kobo) || tx.currency!==order.currency_code || tx.domain!=="live"){
        console.error("Paystack reconciliation details did not match the order.");
        return jsonForOrigin({error:"Paystack transaction details do not match this order. No changes were made."},409);
      }
      if(tx.status!=="success"){
        if(["failed","abandoned"].includes(tx.status) && order.status==="pending"){
          const {error:updateError}=await admin.from("store_orders").update({status:"failed",updated_at:new Date().toISOString()})
            .eq("id",order.id).eq("status","pending");
          if(updateError) throw updateError;
        }
        return jsonForOrigin({success:true,paid:false,status:tx.status,message:"Paystack reports "+String(tx.status||"an unresolved status")+". No payment was recorded as revenue and delivery remains locked."});
      }
      if(order.status!=="paid"){
        const {data:updated,error:updateError}=await admin.from("store_orders").update({
          status:"paid",paid_at:tx.paid_at||new Date().toISOString(),updated_at:new Date().toISOString()
        }).eq("id",order.id).eq("status","pending").select("id").maybeSingle();
        if(updateError) throw updateError;
        if(!updated){
          const {data:latest,error:latestError}=await admin.from("store_orders").select("status").eq("id",order.id).maybeSingle();
          if(latestError) throw latestError;
          if(latest?.status!=="paid") return jsonForOrigin({error:"Order status changed during reconciliation. Refresh and check again."},409);
        }
      }
      const {error:fulfilmentError}=await admin.from("store_order_fulfilments").upsert({
        order_id:order.id,user_id:order.user_id,
        fulfilment_type:order.store_products?.[0]?.product_type==="digital"?"digital":"service",
        delivery_status:"not_started",
        delivery_summary:"Payment verified against Paystack. Awaiting fulfilment.",
        updated_at:new Date().toISOString()
      },{onConflict:"order_id",ignoreDuplicates:true});
      if(fulfilmentError) throw fulfilmentError;
      const paidAt=tx.paid_at||new Date().toISOString();
      const fractionDigits=new Intl.NumberFormat("en",{style:"currency",currency:order.currency_code}).resolvedOptions().maximumFractionDigits ?? 2;
      const majorAmount=Number(tx.amount)/(10**fractionDigits);
      if(!Number.isFinite(majorAmount)||majorAmount<=0){
        return jsonForOrigin({error:"Verified payment amount could not be reconciled."},409);
      }
      const {error:ledgerError}=await admin.from("global_revenue_ledger").upsert({
        organization_id:orgs[0].id,
        created_by:order.user_id,
        store_order_id:order.id,
        entry_type:"receipt",
        title:"Velora Store order payment",
        amount:majorAmount,
        currency_code:String(order.currency_code||"").toUpperCase(),
        status:"verified",
        event_date:paidAt.slice(0,10),
        payment_reference:order.paystack_reference,
        evidence_notes:JSON.stringify({
          provider:"Paystack",
          verification:"owner_reconciliation_server_to_server_success",
          paystack_domain:tx.domain,
          transaction_id:tx.id||null,
          channel:tx.channel||null,
          paid_at:paidAt
        }),
        verified_at:paidAt,
        verified_by:user.id,
        updated_at:new Date().toISOString()
      },{onConflict:"organization_id,store_order_id",ignoreDuplicates:true});
      if(ledgerError) throw new Error("Payment is verified, but revenue reconciliation is pending. Retry reconciliation.");
      return jsonForOrigin({success:true,paid:true,status:"success",message:"Paystack confirms successful payment. Velora has marked the order paid and queued fulfilment."});
    }
    const orderId=String(body.order_id||"");
    const status=String(body.delivery_status||"");
    if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(orderId)) return jsonForOrigin({error:"Invalid order ID."},400);
    const allowed=["not_started","in_progress","ready_for_delivery","delivered","accepted","cancelled"];
    if(!allowed.includes(status)) return jsonForOrigin({error:"Invalid delivery status."},400);
    const {data:order,error:orderError}=await admin.from("store_orders").select("id,user_id,status,amount_kobo,currency_code,paystack_reference").eq("id",orderId).maybeSingle();
    if(orderError) throw orderError;
    if(!order) return jsonForOrigin({error:"Order not found."},404);
    if(order.status!=="paid") return jsonForOrigin({error:"Delivery cannot be marked for an unpaid or unverified order."},409);
    const {data:receipt,error:receiptError}=await admin.from("global_revenue_ledger")
      .select("evidence_notes,amount,currency_code,payment_reference")
      .eq("organization_id",orgs[0].id)
      .eq("store_order_id",order.id)
      .eq("entry_type","receipt")
      .eq("status","verified")
      .maybeSingle();
    if(receiptError) throw receiptError;
    const fractionDigits=new Intl.NumberFormat("en",{style:"currency",currency:order.currency_code}).resolvedOptions().maximumFractionDigits ?? 2;
    const expectedMinorAmount=Math.round(Number(receipt?.amount||0)*(10**fractionDigits));
    if(!receipt ||
       !isLivePaystackReceiptEvidence(receipt.evidence_notes) ||
       receipt.payment_reference!==order.paystack_reference ||
       receipt.currency_code!==order.currency_code ||
       expectedMinorAmount!==Number(order.amount_kobo)){
      return jsonForOrigin({error:"Delivery requires a matching provider-confirmed live Paystack receipt. Reconcile the order before recording delivery."},409);
    }
    const patch={
      order_id:order.id,user_id:order.user_id,
      fulfilment_type:body.fulfilment_type==="digital"?"digital":"service",
      delivery_status:status,
      delivery_summary:String(body.delivery_summary||"").slice(0,2000)||null,
      delivery_url:String(body.delivery_url||"").slice(0,1000)||null,
      tracking_reference:String(body.tracking_reference||"").slice(0,300)||null,
      due_at:body.due_at||null,
      delivered_at:["delivered","accepted"].includes(status)?new Date().toISOString():null,
      accepted_at:status==="accepted"?new Date().toISOString():null,
      internal_notes:String(body.internal_notes||"").slice(0,4000)||null,
      updated_at:new Date().toISOString()
    };
    if(patch.delivery_url && !/^https:\/\//i.test(patch.delivery_url)) return jsonForOrigin({error:"Delivery URL must use HTTPS."},400);
    const {data:fulfilment,error:saveError}=await admin.from("store_order_fulfilments")
      .upsert(patch,{onConflict:"order_id"}).select("*").single();
    if(saveError) throw saveError;
    return jsonForOrigin({success:true,fulfilment});
  } catch(e) {
    console.error("Store operations error:",e);
    return jsonForOrigin({error:e instanceof Error?e.message:"Store operations failed."},500);
  }
});