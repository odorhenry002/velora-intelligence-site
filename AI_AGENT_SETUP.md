# Velora AI Agent — Google Gemini setup

This version calls the Gemini Developer API from the Supabase Edge Function. The browser never receives the provider secret.

## What it does
- Drafts proposals, service descriptions and business plans.
- Analyses user-supplied job and tender notices.
- Produces supplier research plans, qualification questions and RFQ checklists.
- Identifies missing evidence, risks and approval checkpoints.
- Saves completed runs to the signed-in organisation workspace.

## Important limitations
- This configuration does not include live web search or external browsing. The UI disables that option so the agent does not imply it checked current listings.
- It does not submit applications or bids, contact third parties, sign contracts or process payments.
- Gemini API free-tier access, model availability and quotas depend on Google's eligibility rules and can change. A working AI Studio page or key does not guarantee API generation access.
- Do not use it for sensitive personal, financial, medical or government data.

## 1. Create a Gemini API key
1. Open https://aistudio.google.com/
2. Choose **Get API key**, then create a key.
3. Copy it privately. Never put it in GitHub, website code or chat.

## 2. Add the key to Supabase
1. Open https://supabase.com/dashboard/project/gecptrxvdjwdtlktmmry/functions/secrets
2. Add a custom secret:
   - Name: `GEMINI_API_KEY`
   - Value: your Gemini API key
3. Save.
4. Optional: add `GEMINI_MODEL` with value `gemini-3.5-flash-lite`. This is the default, so the extra secret is not required.
5. Supabase automatically provides `SUPABASE_URL` and `SUPABASE_ANON_KEY` to Edge Functions.

## 3. Deployment status
The `velora-agent` Supabase Edge Function is already deployed and active. The website calls it directly with the signed-in user's session. Do not redeploy it just to change a provider secret.

If you intentionally update the function source, deploy the complete `supabase/functions/velora-agent/index.ts` file through Supabase Edge Functions. Keep `GEMINI_API_KEY` in Supabase server-side secrets only; never add it to this repository or browser code.

## 4. Test
1. Sign in at https://odorhenry002.github.io/velora-intelligence-site/auth.html
2. Open https://odorhenry002.github.io/velora-intelligence-site/agent.html
3. Ensure live search is off and run a proposal-drafting task.
4. Confirm output appears and a history record is saved. The deployed endpoint has returned successful responses in recent logs, but each workspace should still be tested with its own signed-in session.

## Provider and cost notes
Google's free tier is not guaranteed for every account or project and is subject to model-specific limits. Check the project's status and current rate limits in AI Studio before relying on it. If the API returns a free-tier eligibility or billing error, do not enable billing unless you explicitly choose to pay. A free tier is not unlimited.

Official documentation:
- https://ai.google.dev/gemini-api/docs
- https://ai.google.dev/gemini-api/docs/rate-limits
- https://ai.google.dev/gemini-api/docs/models
