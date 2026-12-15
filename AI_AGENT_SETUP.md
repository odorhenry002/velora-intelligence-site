# Velora AI Agent — Groq free-tier setup

This version uses Groq's OpenAI-compatible Chat Completions API from the Supabase Edge Function. The browser never receives the provider secret.

## What it does
- Drafts proposals, service descriptions and business plans.
- Analyses user-supplied job and tender notices.
- Produces supplier research plans, qualification questions and RFQ checklists.
- Identifies missing evidence, risks and approval checkpoints.
- Saves completed runs to the signed-in organisation workspace.

## Important limitations
- This configuration does not include live web search or external browsing. The UI disables that option so the agent does not imply it checked current listings.
- It does not submit applications or bids, contact third parties, sign contracts or process payments.
- Groq's free tier is rate-limited. Check the exact model quota in your Groq console; published limits can change.
- Do not use it for sensitive personal, financial, medical or government data.

## 1. Create a Groq API key
1. Open https://console.groq.com/ and create/sign in to your account.
2. Open API Keys: https://console.groq.com/keys
3. Create a key and copy it privately. Never put it in GitHub, website code or chat.

## 2. Add the key to Supabase
1. Open https://supabase.com/dashboard/project/gecptrxvdjwdtlktmmry/functions/secrets
2. Add a custom secret:
   - Name: `GROQ_API_KEY`
   - Value: your Groq API key
3. Save.
4. Optional: add `GROQ_MODEL` with value `openai/gpt-oss-120b`. The function uses this model by default, so this secret is not required.
5. Supabase automatically provides `SUPABASE_URL` and `SUPABASE_ANON_KEY` to Edge Functions.

## 3. Deploy the updated function
1. Open Supabase → Edge Functions → `velora-agent` → Code.
2. Replace the complete function source with `supabase/functions/velora-agent/index.ts` from this repository.
3. Deploy the new version.
4. Confirm `GROQ_API_KEY` appears under Custom secrets. Do not paste the key into the code editor.

## 4. Test
1. Sign in at https://odorhenry002.github.io/velora-intelligence-site/auth.html
2. Open https://odorhenry002.github.io/velora-intelligence-site/agent.html
3. Ensure live search is off and run a proposal-drafting task.
4. Confirm output appears and a history record is saved.

## Provider and cost notes
Groq publishes a Free Plan with model-specific request/token limits. The public rate-limits page currently lists `openai/gpt-oss-120b` at 10 requests per minute, 100 requests per day, 8,000 tokens per minute and 200,000 tokens per day; the exact quota for your account is authoritative and may change. Free access is not unlimited or guaranteed to remain unchanged. If you exceed a limit, wait for the quota reset rather than enabling paid billing without approval.

Official docs:
- https://console.groq.com/docs/rate-limits
- https://console.groq.com/docs/models
- https://console.groq.com/docs/billing-faqs
