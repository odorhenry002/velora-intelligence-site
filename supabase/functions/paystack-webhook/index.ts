import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const _secretKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}"); } catch { return {}; } })();
const _publishableKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}"); } catch { return {}; } })();
const _publishable = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || _publishableKeys.default || "";
const _secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY") || _secretKeys.default || "";






const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

function safeEqualHex(a: string, b: string): boolean {
  if (!/^[0-9a-f]{128}$/i.test(a) || !/^[0-9a-f]{128}$/i.test(b)) return false;
  let diff = 0;
  for (let i = 0; i < 128; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

async function hmacSha512Hex(secret: string, message: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw", enc.encode(secret), { name: "HMAC", hash: "SHA-512" }, false, ["sign"],
  );
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC", key, enc.encode(message)));
  return Array.from(signature, (b) => b.toString(16).padStart(2, "0")).join("");
}

async function validPaystackSignature(rawBody: string, header: string, secret: string): Promise<boolean> {
  const parts = header.split(",");
  let timestamp = "";
  const signatures: string[] = [];
  for (const part of parts) {
    const trimmed = part.trim();
    if (trimmed.startsWith("t=")) timestamp = trimmed.slice(2);
    if (trimmed.startsWith("v1=")) {
      const value = trimmed.slice(3);
      const colon = value.indexOf(":");
      if (colon > 0) signatures.push(value.slice(colon + 1));
    }
  }
  if (!/^\d{10}$/.test(timestamp)) return false;
  const age = Math.abs(Math.floor(Date.now() / 1000) - Number(timestamp));
  if (age > 300 || signatures.length === 0) return false;
  const expected = await hmacSha512Hex(secret, timestamp + "." + rawBody);
  return signatures.some((candidate) => safeEqualHex(expected, candidate));
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const signingSecret = Deno.env.get("PAYSTACK_WEBHOOK_SECRET");
    const paystackKey = Deno.env.get("PAYSTACK_SECRET_KEY");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceKey = _secret;

    if (!signingSecret || !paystackKey || !supabaseUrl || !serviceKey) {
      console.error("Webhook configuration missing.");
      return json({ error: "Webhook is not configured." }, 503);
    }

    const rawBody = await req.text();
    const signature = req.headers.get("paystack-signature") || "";
    if (!signature || !(await validPaystackSignature(rawBody, signature, signingSecret))) {
      return json({ error: "Invalid webhook signature." }, 401);
    }

    const event = JSON.parse(rawBody);
    if (event?.event !== "charge.success") {
      return json({ received: true, ignored: true });
    }

    const reference = event?.data?.reference;
    if (typeof reference !== "string" || !/^VELORA-[A-F0-9]{32}$/.test(reference)) {
      return json({ received: true, ignored: true });
    }

    const admin = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false },
    });

    const { data: order, error: orderError } = await admin
      .from("store_orders")
      .select("id,user_id,amount_kobo,currency_code,paystack_reference,status,store_products(product_type)")
      .eq("paystack_reference", reference)
      .maybeSingle();

    if (orderError) {
      console.error("Webhook order lookup failed:", orderError.message);
      return json({ error: "Order lookup failed." }, 500);
    }
    if (!order) return json({ received: true, ignored: true });

    const verifyResponse = await fetch(
      "https://api.paystack.co/transaction/verify/" + encodeURIComponent(reference),
      { headers: { Authorization: "Bearer " + paystackKey } },
    );
    const verification = await verifyResponse.json();
    const tx = verification?.data;

    if (
      !verifyResponse.ok ||
      !verification?.status ||
      tx?.status !== "success" ||
      tx?.domain !== "live" ||
      tx?.reference !== order.paystack_reference ||
      Number(tx?.amount) !== Number(order.amount_kobo) ||
      tx?.currency !== order.currency_code
    ) {
      console.error("Paystack webhook did not match a successful verified order:", reference);
      return json({ error: "Payment could not be verified." }, 409);
    }

    if (order.status !== "paid") {
      const { data: updated, error: updateError } = await admin
        .from("store_orders")
        .update({
          status: "paid",
          paid_at: tx.paid_at || new Date().toISOString(),
          updated_at: new Date().toISOString(),
        })
        .eq("id", order.id)
        .neq("status", "paid")
        .select("id")
        .maybeSingle();

      if (updateError) {
        console.error("Webhook order update failed:", updateError.message);
        return json({ error: "Could not update the order." }, 500);
      }
      if (!updated) {
        const { data: latest } = await admin.from("store_orders")
          .select("status").eq("id", order.id).maybeSingle();
        if (latest?.status !== "paid") return json({ error: "Order status was not updated." }, 500);
      }
    }

    const { error: fulfilmentError } = await admin.from("store_order_fulfilments").upsert({
      order_id: order.id,
      user_id: order.user_id,
      fulfilment_type: order.store_products?.product_type === "digital" ? "digital" : "service",
      delivery_status: "not_started",
      delivery_summary: "Payment verified by Paystack. Awaiting manual fulfilment.",
      updated_at: new Date().toISOString(),
    }, { onConflict: "order_id", ignoreDuplicates: true });
    if (fulfilmentError) {
      console.error("Verified payment fulfilment queue write failed:", fulfilmentError.message);
      return json({ error: "Payment is verified, but delivery queue creation is pending webhook retry." }, 500);
    }

    const paidAt = tx.paid_at || new Date().toISOString();
    const fractionDigits = new Intl.NumberFormat("en", {
      style: "currency",
      currency: order.currency_code,
    }).resolvedOptions().maximumFractionDigits;
    const majorAmount = Number(tx.amount) / (10 ** fractionDigits);
    if (!Number.isFinite(majorAmount) || majorAmount <= 0) {
      console.error("Verified payment has an unsupported amount representation:", reference);
      return json({ error: "Verified payment amount could not be reconciled." }, 409);
    }

    // Idempotent: one revenue receipt per paid store order. Paystack's verified
    // transaction is the evidence; browser redirects never create this record.
    const { error: ledgerError } = await admin.from("global_revenue_ledger").upsert({
      organization_id: "fe577b61-ce5a-4a47-9663-32cf9a19b2d7",
      created_by: order.user_id,
      store_order_id: order.id,
      entry_type: "receipt",
      title: "Velora Store order payment",
      amount: majorAmount,
      currency_code: order.currency_code,
      status: tx.domain === "live" ? "verified" : "reported",
      event_date: paidAt.slice(0, 10),
      payment_reference: reference,
      evidence_notes: JSON.stringify({
        provider: "Paystack",
        verification: "server_to_server_success",
        paystack_domain: tx.domain ?? "unknown",
        transaction_id: tx.id ?? null,
        channel: tx.channel ?? null,
        paid_at: paidAt,
      }),
      verified_at: tx.domain === "live" ? paidAt : null,
      verified_by: null,
      updated_at: new Date().toISOString(),
    }, {
      onConflict: "organization_id,store_order_id",
      ignoreDuplicates: true,
    });

    if (ledgerError) {
      console.error("Verified payment ledger write failed:", ledgerError.message);
      return json({ error: "Payment is verified, but revenue reconciliation is pending webhook retry." }, 500);
    }

    return json({ received: true, paid: true, reference });
  } catch (error) {
    console.error("Paystack webhook error:", error);
    return json({ error: "Webhook processing failed." }, 500);
  }
});
