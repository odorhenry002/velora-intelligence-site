
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const _secretKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}"); } catch { return {}; } })();
const _publishableKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}"); } catch { return {}; } })();
const _publishable = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || _publishableKeys.default || "";
const _secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY") || _secretKeys.default || "";






const corsHeaders = {
  "Access-Control-Allow-Origin": "https://odorhenry002.github.io",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      };

      Deno.serve(async (req) => {
        if (req.method === "OPTIONS") {
            return new Response("ok", { headers: corsHeaders });
              }

                const json = (body: unknown, status = 200) =>
                    new Response(JSON.stringify(body), {
                          status,
                                headers: { ...corsHeaders, "Content-Type": "application/json" },
                                    });

                                      if (req.method !== "POST") {
                                          return json({ error: "Method not allowed" }, 405);
                                            }

                                              try {
                                                  const authHeader = req.headers.get("Authorization");
                                                      if (!authHeader) {
                                                            return json({ error: "Sign in to verify this order." }, 401);
                                                                }

                                                                    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
                                                                        const anonKey = _publishable;
                                                                            const serviceKey = _secret;
                                                                                const paystackKey = Deno.env.get("PAYSTACK_SECRET_KEY");

                                                                                    if (!paystackKey) {
                                                                                          return json({ error: "Payment verification is not configured." }, 503);
                                                                                              }

                                                                                                  const userClient = createClient(supabaseUrl, anonKey, {
                                                                                                        global: { headers: { Authorization: authHeader } },
                                                                                                              auth: { persistSession: false },
                                                                                                                  });

                                                                                                                      const { data: { user }, error: userError } =
                                                                                                                            await userClient.auth.getUser();

                                                                                                                                if (userError || !user) {
                                                                                                                                      return json({
                                                                                                                                              error: "Your session is invalid. Sign in again."
                                                                                                                                                    }, 401);
                                                                                                                                                        }

                                                                                                                                                            const body = await req.json();
                                                                                                                                                                const reference =
                                                                                                                                                                      typeof body?.reference === "string"
                                                                                                                                                                              ? body.reference
                                                                                                                                                                                      : "";

                                                                                                                                                                                          if (!/^VELORA-[A-F0-9]{32}$/.test(reference)) {
                                                                                                                                                                                                return json({ error: "Invalid payment reference." }, 400);
                                                                                                                                                                                                    }

                                                                                                                                                                                                        const admin = createClient(supabaseUrl, serviceKey, {
                                                                                                                                                                                                              auth: { persistSession: false },
                                                                                                                                                                                                                  });

                                                                                                                                                                                                                      const { data: order, error: orderError } =
                                                                                                                                                                                                                            await admin
                                                                                                                                                                                                                                    .from("store_orders")
                                                                                                                                                                                                                                            .select("id,user_id,amount_kobo,currency_code,paystack_reference,status,store_products(product_type)")
                                                                                                                                                                                                                                                    .eq("paystack_reference", reference)
                                                                                                                                                                                                                                                            .eq("user_id", user.id)
                                                                                                                                                                                                                                                                    .maybeSingle();

                                                                                                                                                                                                                                                                        if (orderError || !order) {
                                                                                                                                                                                                                                                                              return json({ error: "Order not found for this account." }, 404);
                                                                                                                                                                                                                                                                                  }

                                                                                                                                                                                                                                                                                      const response = await fetch(
                                                                                                                                                                                                                                                                                            "https://api.paystack.co/transaction/verify/" +
                                                                                                                                                                                                                                                                                                  encodeURIComponent(reference),
                                                                                                                                                                                                                                                                                                        {
                                                                                                                                                                                                                                                                                                                headers: {
                                                                                                                                                                                                                                                                                                                          Authorization: "Bearer " + paystackKey,
                                                                                                                                                                                                                                                                                                                                  },
                                                                                                                                                                                                                                                                                                                                        }
                                                                                                                                                                                                                                                                                                                                            );

                                                                                                                                                                                                                                                                                                                                                const verified = await response.json();
                                                                                                                                                                                                                                                                                                                                                    const tx = verified?.data;

                                                                                                                                                                                                                                                                                                                                                        if (
                                                                                                                                                                                                                                                                                                                                                              !response.ok ||
                                                                                                                                                                                                                                                                                                                                                                    !verified.status ||
                                                                                                                                                                                                                                                                                                                                                                          tx?.status !== "success" ||
                                                                                                                                                                                                                                                                                                                                                                                tx.reference !== order.paystack_reference ||
                                                                                                                                                                                                                                                                                                                                                                                      Number(tx.amount) !== Number(order.amount_kobo) ||
                                                                                                                                                                                                                                                                                                                                                                                            tx.currency !== order.currency_code
                                                                                                                                                                                                                                                                                                                                                                                                ) {
                                                                                                                                                                                                                                                                                                                                                                                                      const paidAt = tx.paid_at || new Date().toISOString();
const fractionDigits = new Intl.NumberFormat("en", {
  style: "currency",
  currency: order.currency_code,
}).resolvedOptions().maximumFractionDigits;
const majorAmount = Number(tx.amount) / (10 ** fractionDigits);
if (!Number.isFinite(majorAmount) || majorAmount <= 0) {
  return json({ error: "Verified payment amount could not be reconciled." }, 409);
}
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
  return json({ error: "Payment is verified, but revenue reconciliation is pending. Contact support with your reference." }, 500);
}

return json({
                                                                                                                                                                                                                                                                                                                                                                                                              status: order.status,
                                                                                                                                                                                                                                                                                                                                                                                                                      paid: false,
                                                                                                                                                                                                                                                                                                                                                                                                                              message: "Paystack has not confirmed a matching successful payment. Your order remains unpaid."
                                                                                                                                                                                                                                                                                                                                                                                                                                    });
                                                                                                                                                                                                                                                                                                                                                                                                                                        }

                                                                                                                                                                                                                                                                                                                                                                                                                                            if (order.status !== "paid") {
                                                                                                                                                                                                                                                                                                                                                                                                                                                  const { error: updateError } =
                                                                                                                                                                                                                                                                                                                                                                                                                                                          await admin
                                                                                                                                                                                                                                                                                                                                                                                                                                                                    .from("store_orders")
                                                                                                                                                                                                                                                                                                                                                                                                                                                                              .update({
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          status: "paid",
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      paid_at: tx.paid_at || new Date().toISOString(),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  updated_at: new Date().toISOString(),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            })
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      .eq("id", order.id)
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                .eq("status", "pending");

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      if (updateError) {
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              throw new Error(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        "Payment was verified but order status could not be updated. Contact support with your reference."
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                );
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
  return json({ error: "Payment is verified, but the delivery queue could not be updated. Contact support with your reference." }, 500);
}

return json({
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    status: "paid",
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          paid: true,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                reference,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      message: "Payment confirmed by Paystack. Velora will contact you to confirm service scope and delivery."
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          });

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            } catch (error) {
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                return json({
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      error: error instanceof Error
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              ? error.message
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      : "Could not verify payment."
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          }, 400);
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            }
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            });
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            