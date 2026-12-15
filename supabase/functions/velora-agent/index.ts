// Velora Intelligence AI Agent v1
// Deploy as Supabase Edge Function: velora-agent
// Required Supabase Function secrets: OPENAI_API_KEY
// Optional secret: OPENAI_MODEL (defaults to gpt-4.1-mini)
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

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
  const origin = req.headers.get("origin") || "";
  if (origin !== "https://odorhenry002.github.io") return json({ error: "Origin not allowed" }, 403);

  const url = Deno.env.get("SUPABASE_URL");
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  const model = Deno.env.get("OPENAI_MODEL") || "gpt-4.1-mini";
  if (!url || !anon || !apiKey) return json({ error: "Agent backend is not configured. Add the required secrets in Supabase Edge Function settings." }, 503);

  const auth = req.headers.get("Authorization") || "";
  if (!auth.startsWith("Bearer ")) return json({ error: "Sign in is required." }, 401);
  const supabase = createClient(url, anon, { global: { headers: { Authorization: auth } }, auth: { persistSession: false } });
  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError || !userData.user) return json({ error: "Your session is invalid or expired. Sign in again." }, 401);

  let body: { task?: string; organization_id?: string; web_search?: boolean };
  try { body = await req.json(); } catch { return json({ error: "Invalid JSON request." }, 400); }
  const task = String(body.task || "").trim();
  const organizationId = String(body.organization_id || "");
  if (task.length < 10 || task.length > 12000) return json({ error: "Enter a task between 10 and 12,000 characters." }, 400);
  if (!/^[0-9a-f-]{36}$/i.test(organizationId)) return json({ error: "Select a valid workspace." }, 400);

  const { data: membership, error: memberError } = await supabase.from("organization_members")
    .select("organization_id").eq("organization_id", organizationId).eq("user_id", userData.user.id).maybeSingle();
  if (memberError || !membership) return json({ error: "You do not have access to this workspace." }, 403);

  const useWebSearch = body.web_search === true;\n  const system = `You are Velora Intelligence Agent, an evidence-conscious business operations copilot. Help with job and tender screening, supplier research plans, proposal drafting, market research, data workflows and project operations. Never claim to have browsed, verified, applied, sent, purchased, paid, contacted anyone or changed external systems unless a connected tool result proves it. Clearly separate verified facts supplied by the user from assumptions and items needing verification. Never invent vacancies, tender IDs, contacts, prices, credentials, CV experience, citations or deadlines. Do not encourage mass spam or deceptive applications. For jobs and tenders, produce eligibility checks, official-source checks, deadline checks, required documents and a human approval checkpoint. For financial, legal, hiring or contract decisions, state uncertainties and recommend qualified review where appropriate. Do not ask for passwords, OTPs, bank PINs, secret keys or unnecessary sensitive data. When live web search is enabled, research current information, prefer official employer/procuring-entity sources, include clickable source URLs and publication/deadline dates when available, distinguish search snippets from verified notice documents, and state when evidence is incomplete. Respond in concise Markdown with: Objective, Findings/Approach, Action Plan, Risks & Verification, Sources, Approval Required.`;
  try {
    const response = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: { "Authorization": `Bearer ${apiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({ model, instructions: system, input: task, max_output_tokens: 2200, ...(useWebSearch ? { tools: [{ type: "web_search" }] } : {}) })
    });
    const payload = await response.json();
    if (!response.ok) return json({ error: payload?.error?.message || "AI provider request failed." }, 502);
    const output = (payload.output || []).flatMap((item: any) => item.content || [])
      .filter((item: any) => item.type === "output_text").map((item: any) => item.text).join("\n").trim();
    if (!output) return json({ error: "The AI provider returned no text. Please try again." }, 502);
    const { error: saveError } = await supabase.from("agent_runs").insert({
      organization_id: organizationId, user_id: userData.user.id, task, output, status: "completed", model
    });
    if (saveError) return json({ error: "Agent completed, but the run could not be saved to workspace history: " + saveError.message }, 500);
    return json({ output, model, saved: true });
  } catch (_error) {
    return json({ error: "The agent service could not reach its AI provider. Please try again later." }, 502);
  }
});
