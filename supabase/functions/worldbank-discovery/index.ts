import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const _publishableKeys = (() => { try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}"); } catch { return {}; } })();
const _publishable = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY") || _publishableKeys.default || "";


const cors = {
  "Access-Control-Allow-Origin": "https://odorhenry002.github.io",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin"
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  if ((req.headers.get("origin") || "") !== "https://odorhenry002.github.io") return json({ error: "Origin not allowed" }, 403);

  const url = Deno.env.get("SUPABASE_URL");
  const anon = _publishable;
  if (!url || !anon) return json({ error: "Supabase function configuration is incomplete." }, 503);
  const auth = req.headers.get("Authorization") || "";
  if (!auth.startsWith("Bearer ")) return json({ error: "Sign in is required." }, 401);

  const supabase = createClient(url, anon, {
    global: { headers: { Authorization: auth } },
    auth: { persistSession: false }
  });
  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError || !userData.user) return json({ error: "Your session is invalid or expired. Sign in again." }, 401);

  let body: { organization_id?: string; keyword?: string; limit?: number; country?: string };
  try { body = await req.json(); } catch { return json({ error: "Invalid JSON request." }, 400); }
  const organizationId = String(body.organization_id || "");
  const keyword = String(body.keyword || "").trim().replace(/\s+/g, " ");
  const country = String(body.country || "").trim();
  const limit = Math.min(50, Math.max(1, Number(body.limit || 10)));
  if (!/^[0-9a-f-]{36}$/i.test(organizationId)) return json({ error: "Select a valid workspace." }, 400);
  if (keyword.length < 2 || keyword.length > 100) return json({ error: "Enter a search term between 2 and 100 characters." }, 400);
  if (country.length > 80) return json({ error: "Country filter is too long." }, 400);

  const { data: membership, error: memberError } = await supabase.from("organization_members")
    .select("organization_id").eq("organization_id", organizationId).eq("user_id", userData.user.id).maybeSingle();
  if (memberError || !membership) return json({ error: "You do not have access to this workspace." }, 403);

  try {
    const api = new URL("https://search.worldbank.org/api/v2/procnotices");
    api.searchParams.set("format", "json");
    api.searchParams.set("qterm", keyword);
    api.searchParams.set("rows", String(limit));
    api.searchParams.set("os", "0");
    api.searchParams.set("srt", "publication_date");
    api.searchParams.set("order", "desc");
    api.searchParams.set("fl", "id,url,notice_type,publication_date,submission_deadline_date,project_ctry_name,project_id,project_name,bid_description,procurement_category,procurement_method");
    if (country) api.searchParams.set("project_ctry_name", country);

    const response = await fetch(api.toString(), {
      headers: { "Accept": "application/json", "User-Agent": "Velora-Intelligence/1.0 (public procurement discovery)" }
    });
    const raw = await response.text();
    let payload: any;
    try { payload = JSON.parse(raw); } catch { payload = { raw: raw.slice(0, 1200) }; }
    if (!response.ok) {
      return json({ error: "World Bank procurement API returned HTTP " + response.status + ".", source_status: response.status, detail: payload }, 502);
    }
    const collection = payload?.procnotices ?? payload?.notices ?? payload?.results ?? {};
    const results = Array.isArray(collection) ? collection : Object.values(collection).filter((v) => v && typeof v === "object");
    return json({
      source: "World Bank Group — Procurement Notices",
      source_url: "https://projects.worldbank.org/en/projects-operations/opportunities",
      query: keyword,
      country: country || null,
      total: Number(payload?.total ?? payload?.total_count ?? payload?.totalCount ?? results.length),
      count: results.length,
      results,
      retrieved_at: new Date().toISOString(),
      note: "World Bank-financed procurement only. Verify the original notice, deadline, eligibility, project documents and submission channel. General and potential opportunities may not yet be open for bids."
    });
  } catch (error) {
    return json({ error: "Could not complete the World Bank procurement search.", detail: error instanceof Error ? error.message : String(error) }, 502);
  }
});