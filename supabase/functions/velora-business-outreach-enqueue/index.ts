import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const ORG_ID = "fe577b61-ce5a-4a47-9663-32cf9a19b2d7";
const cors = {
  "Access-Control-Allow-Origin": "https://velora-intelligence-site.vercel.app",
  "Access-Control-Allow-Headers": "content-type, x-velora-outreach-enqueue-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json"
};

function equalSecret(a: string, b: string): boolean {
  const left = new TextEncoder().encode(a);
  const right = new TextEncoder().encode(b);
  if (left.length !== right.length) return false;
  let diff = 0;
  for (let i = 0; i < left.length; i++) diff |= left[i] ^ right[i];
  return diff === 0;
}

function reply(status: number, body: Record<string, unknown>) {
  return new Response(JSON.stringify(body), { status, headers: cors });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "POST required" });

  const expected = Deno.env.get("VELORA_OUTREACH_ENQUEUE_SECRET") || "";
  const supplied = req.headers.get("x-velora-outreach-enqueue-secret") || "";
  if (!expected) return reply(503, { error: "Enqueue worker secret is not configured; no queue action was created." });
  if (!equalSecret(expected, supplied)) return reply(401, { error: "Unauthorized enqueue request." });

  const url = Deno.env.get("SUPABASE_URL") || "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!url || !serviceRoleKey) return reply(503, { error: "Trusted database configuration is unavailable." });

  let limit = 5;
  try {
    const body = await req.json();
    if (body && Number.isInteger(body.limit)) limit = Math.min(Math.max(body.limit, 1), 5);
    if (body && body.organization_id && body.organization_id !== ORG_ID) {
      return reply(403, { error: "Workspace override is not permitted." });
    }
  } catch {
    // Empty request body is valid; the producer has a hard maximum of five.
  }

  const db = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false }
  });
  const { data, error } = await db.rpc("velora_enqueue_trusted_business_outreach_batch", {
    p_organization_id: ORG_ID,
    p_limit: limit
  });
  if (error) {
    return reply(503, {
      error: "Trusted outreach enqueue failed closed.",
      reason: String(error.message || "database enqueue failed").slice(0, 300)
    });
  }
  return reply(200, {
    ok: true,
    queued: Number(data?.queued || 0),
    result: data,
    note: "Queue creation only. This function does not send email or change communication policy."
  });
});
