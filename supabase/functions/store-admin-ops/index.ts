import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const _secretKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}"); } catch { return {}; } })();
const _publishableKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}"); } catch { return {}; } })();
const _publishable = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || _publishableKeys.default || "";
const _secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY") || _secretKeys.default || "";


const cors = {
  "Access-Control-Allow-Origin": "https://odorhenry002.github.io",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Vary": "Origin"
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (!["GET","POST"].includes(req.method)) return json({error:"Method not allowed"},405);
  if ((req.headers.get("origin") || "") !== "https://odorhenry002.github.io") return json({error:"Origin not allowed"},403);
  const auth = req.headers.get("Authorization") || "";
  const url = Deno.env.get("SUPABASE_URL");
  const anon = _publishable;
  const service = _secret;
  if (!auth.startsWith("Bearer ") || !url || !anon || !service) return json({error:"Sign in or function configuration unavailable."},401);
  try {
    const userClient = createClient(url,anon,{global:{headers:{Authorization:auth}},auth:{persistSession:false}});
    const {data:{user},error:userError}=await userClient.auth.getUser();
    if(userError || !user) return json({error:"Session invalid. Sign in again."},401);
    const admin=createClient(url,service,{auth:{persistSession:false}});
    const {data:members,error:memberError}=await admin.from("organization_members").select("organization_id,role").eq("user_id",user.id).eq("role","owner");
    if(memberError) throw memberError;
    if(!members?.length) return json({error:"Owner access required."},403);
    const orgIds=members.map(x=>x.organization_id);
    const {data:orgs,error:orgError}=await admin.from("organizations").select("id,name").in("id",orgIds).eq("name","VELORA INTELLIGENCE");
    if(orgError) throw orgError;
    if(!orgs?.length) return json({error:"Velora workspace owner access required."},403);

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
      return json({orders:orders||[],fulfilments:fulfilments||[],retrieved_at:new Date().toISOString(),
        note:"Paid revenue is counted only from orders whose status is paid after server-side Paystack verification. Pending orders are not revenue."});
    }

    const body=await req.json();
    const orderId=String(body.order_id||"");
    const status=String(body.delivery_status||"");
    if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(orderId)) return json({error:"Invalid order ID."},400);
    const allowed=["not_started","in_progress","ready_for_delivery","delivered","accepted","cancelled"];
    if(!allowed.includes(status)) return json({error:"Invalid delivery status."},400);
    const {data:order,error:orderError}=await admin.from("store_orders").select("id,user_id,status").eq("id",orderId).maybeSingle();
    if(orderError) throw orderError;
    if(!order) return json({error:"Order not found."},404);
    if(order.status!=="paid") return json({error:"Delivery cannot be marked for an unpaid or unverified order."},409);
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
    if(patch.delivery_url && !/^https:\/\//i.test(patch.delivery_url)) return json({error:"Delivery URL must use HTTPS."},400);
    const {data:fulfilment,error:saveError}=await admin.from("store_order_fulfilments")
      .upsert(patch,{onConflict:"order_id"}).select("*").single();
    if(saveError) throw saveError;
    return json({success:true,fulfilment});
  } catch(e) {
    console.error("Store operations error:",e);
    return json({error:e instanceof Error?e.message:"Store operations failed."},500);
  }
});