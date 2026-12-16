// Velora Intelligence AI Agent — Gemini API configuration
// Deploy as Supabase Edge Function: velora-agent
// Required Supabase Function secret: GEMINI_API_KEY
// Optional secret: GEMINI_MODEL (defaults to gemini-3.5-flash-lite)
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
                const origin = req.headers.get("origin") || "";
                  if (origin !== "https://odorhenry002.github.io") return json({ error: "Origin not allowed" }, 403);

                    const url = Deno.env.get("SUPABASE_URL");
                      const anon = _publishable;
                        const apiKey = Deno.env.get("GEMINI_API_KEY");
                          const model = Deno.env.get("GEMINI_MODEL") || "gemini-3.5-flash-lite";
                            if (!url || !anon || !apiKey) {
                                return json({ error: "Gemini backend is not configured. Check the GEMINI_API_KEY secret in Supabase Edge Function secrets." }, 503);
                                  }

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
                                                          if (body.web_search === true) return json({ error: "Live web research is not enabled in this configuration yet. Turn off live search and retry." }, 400);

                                                            const { data: membership, error: memberError } = await supabase.from("organization_members")
                                                                .select("organization_id").eq("organization_id", organizationId).eq("user_id", userData.user.id).maybeSingle();
                                                                  if (memberError || !membership) return json({ error: "You do not have access to this workspace." }, 403);

                                                                    const system = `You are Velora Intelligence Agent, an evidence-conscious business operations copilot. You can draft, analyse and plan, but this deployment has NO live web search or external browsing. Never claim to have searched the web, verified current vacancies or tenders, applied, sent, purchased, paid, contacted anyone or changed external systems. Clearly label all unverified or time-sensitive information and direct the user to official sources for confirmation. Never invent vacancies, tender IDs, contacts, prices, credentials, CV experience, citations or deadlines. Help with job and tender screening based on supplied material, supplier research plans, proposal drafting, market research, data workflows and project operations. Do not encourage mass spam or deceptive applications. For jobs and tenders, produce eligibility checks, official-source checks, deadline checks, required documents and a human approval checkpoint. For financial, legal, hiring or contract decisions, state uncertainties and recommend qualified review where appropriate. Do not ask for passwords, OTPs, bank PINs, secret keys or unnecessary sensitive data. Respond in concise Markdown with: Objective, Findings/Approach, Action Plan, Risks & Verification, Sources to Check, Approval Required.`;

                                                                      try {
                                                                          const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`, {
                                                                                method: "POST",
                                                                                      headers: { "x-goog-api-key": apiKey, "Content-Type": "application/json" },
                                                                                            body: JSON.stringify({
                                                                                                    systemInstruction: { parts: [{ text: system }] },
                                                                                                            contents: [{ role: "user", parts: [{ text: task }] }],
                                                                                                                    generationConfig: { maxOutputTokens: 2200, temperature: 0.3 }
                                                                                                                          })
                                                                                                                              });
                                                                                                                                  const payload = await response.json();
                                                                                                                                      if (!response.ok) {
                                                                                                                                            const providerMessage = payload?.error?.message || "Gemini API request failed.";
                                                                                                                                                  const status = response.status === 429 ? 429 : (response.status >= 500 ? 502 : response.status);
                                                                                                                                                        return json({ error: providerMessage }, status);
                                                                                                                                                            }
                                                                                                                                                                const output = (payload?.candidates?.[0]?.content?.parts || [])
                                                                                                                                                                      .map((part: { text?: string }) => part.text || "").join("").trim();
                                                                                                                                                                          if (!output) return json({ error: "Gemini returned no text. Check the model's availability and try again." }, 502);
                                                                                                                                                                              const { error: saveError } = await supabase.from("agent_runs").insert({
                                                                                                                                                                                    organization_id: organizationId, user_id: userData.user.id, task, output, status: "completed", model
                                                                                                                                                                                        });
                                                                                                                                                                                            if (saveError) return json({ error: "Agent completed, but the run could not be saved to workspace history: " + saveError.message }, 500);
                                                                                                                                                                                                return json({ output, model, saved: true, provider: "Google Gemini" });
                                                                                                                                                                                                  } catch (_error) {
                                                                                                                                                                                                      return json({ error: "The agent service could not reach Gemini. Check the network and try again." }, 502);
                                                                                                                                                                                                        }
                                                                                                                                                                                                        });