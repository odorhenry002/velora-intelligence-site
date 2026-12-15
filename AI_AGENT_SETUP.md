# Velora AI Agent v1 — secure deployment

This release adds an authenticated AI operations agent and a cloud run-history table. The browser never receives the AI provider secret.

## What the first agent can do
- Analyse a task and produce a structured action plan.
- Help screen user-supplied job descriptions and tender notices.
- Draft proposal structures and supplier-research checklists.
- Identify missing evidence, risks and approval checkpoints.
- Save completed runs to the signed-in organisation workspace.

It does not browse the web by itself, verify live vacancies, submit applications or bids, contact third parties, sign contracts, or process payments. Those require separate integrations and explicit approval.

## 1. Apply the database migration
1. Open the Velora Supabase project dashboard.
2. Open SQL Editor → New query.
3. Copy the complete contents of `backend/supabase/agent-system.sql` from this repository.
4. Run it. It creates the `agent_runs` history table with organisation-level RLS.

## 2. Deploy the Edge Function
1. In Supabase, open Edge Functions and choose **Deploy a new function** (or the function editor).
2. Name it exactly `velora-agent`.
3. Open `supabase/functions/velora-agent/index.ts` in this repository and copy the complete source into the function editor.
4. Deploy the function.
5. In the function's Secrets / Environment Variables, add `OPENAI_API_KEY` using an API key from an account you control. Never paste this key into GitHub or the website.
6. Optional: add `OPENAI_MODEL` with a model available to your API account. The default is `gpt-4.1-mini`.
7. Ensure the standard Supabase function environment variables `SUPABASE_URL` and `SUPABASE_ANON_KEY` are available. Supabase normally injects these automatically.

An OpenAI API account and usage billing may be required; ChatGPT subscriptions do not automatically include API usage. Set a low usage budget and monitor usage before inviting customers.

## 3. Test
1. Open `https://odorhenry002.github.io/velora-intelligence-site/auth.html` and sign in.
2. Open `https://odorhenry002.github.io/velora-intelligence-site/agent.html`.
3. Choose a sample task and press **Run AI agent**.
4. Confirm the output appears and a history record is saved.

If you see a configuration error, check that the Edge Function is deployed and the API key secret is configured. Never share the key in chat.

## Security and limits
- The function validates the user's Supabase session and organisation membership.
- The model key is held in server-side function secrets, not public website JavaScript.
- The agent is a planning and drafting copilot, not an autonomous executor.
- Add provider budgets, rate limits, abuse monitoring and human approvals before public launch.
- Do not use this first version for sensitive personal, financial, medical or government data.
