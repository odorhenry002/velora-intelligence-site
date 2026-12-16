# Velora production secrets and scheduler activation

This guide separates browser-safe keys from privileged credentials. Never commit secret values, place them in HTML, send them in chat, or include them in screenshots.

## Automatically supplied by Supabase

Modern Supabase Edge Function runtimes provide:
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEYS` (JSON map of named publishable keys)
- `SUPABASE_SECRET_KEYS` (JSON map of named secret keys)

The deployed backend has been updated to read the modern maps and retain legacy fallbacks. Do not manually create duplicate `SUPABASE_*` secrets unless Supabase specifically instructs you to.

## Additional application secrets

Set these in Supabase Dashboard → Edge Functions → Secrets. Enter values directly in the dashboard.

| Name | Required for | Where the value comes from |
|---|---|---|
| `GEMINI_API_KEY` | AI task worker | Your Google AI Studio / Gemini project |
| `PAYSTACK_SECRET_KEY` | Checkout and transaction verification | Paystack Dashboard, matching test or live mode |
| `PAYSTACK_WEBHOOK_SECRET` | Webhook signature validation | Paystack webhook configuration / signing secret |
| `GEMINI_MODEL` | Optional model override | Leave unset to use the deployed default |

Do not use a publishable key in place of a secret key. Use test credentials for payment testing first. Do not switch to live Paystack until checkout, verification, webhook delivery, order ownership and amount/currency checks pass.

## Scheduled discovery key

The four scheduled source importers authenticate with the named Supabase API secret `velora_scheduler`.

1. In Supabase Project Settings → API Keys, create or confirm a **secret** key named exactly `velora_scheduler`.
2. Copy that key directly into the Supabase SQL Editor; do not send it to ChatGPT or put it in GitHub.
3. Run this once, replacing the quoted instruction text with the copied key:

```sql
select vault.create_secret(
  'PASTE_THE_velora_scheduler_SECRET_KEY_HERE',
  'velora_scheduler',
  'Velora scheduled Edge Function invocation credential'
);
```

4. Confirm it exists without displaying its value:

```sql
select name, created_at
from vault.secrets
where name = 'velora_scheduler';
```

5. Run `backend/supabase/activate-scheduler.sql` in the SQL Editor.
6. Confirm four discovery jobs exist:

```sql
select jobname, schedule, active
from cron.job
where jobname like 'velora-%'
order by jobname;
```

The scheduler invokes TED, World Bank, USTDA and remote-work public-feed discovery every 15 minutes, runs the internal AI task worker every five minutes (one queued task per run), and performs weekly cron-history cleanup. That is six scheduled jobs in total. Tasks held in `waiting_human` are not processed. The AI worker also requires `GEMINI_API_KEY`. It does not submit bids, applications or messages. Source eligibility and deadlines remain subject to review. Scheduler execution can be monitored in `cron.job_run_details`.

## Key rotation before launch

After confirming each integration works, rotate the API keys in their issuing dashboards, then update the corresponding Supabase Edge Function Secrets and Vault value. Rotate the named `velora_scheduler` API key and its Vault copy together. Never revoke the old credential before the replacement is saved and tested.

Rotating Supabase secret API keys can restart Edge Function isolates. A temporary cold start immediately after rotation is expected.

## Launch acceptance checklist

- [ ] `GEMINI_API_KEY` set and one internal task completed successfully.
- [ ] `PAYSTACK_SECRET_KEY` set in test mode and a test payment verified server-side.
- [ ] `PAYSTACK_WEBHOOK_SECRET` set and webhook signature test succeeds.
- [ ] `velora_scheduler` exists as a named secret API key and in Vault.
- [ ] All six cron jobs are active; discovery and task-worker runs succeed, and weekly history cleanup is scheduled.
- [ ] At least one source import is reviewed for record accuracy, date, deadline, eligibility and duplicate handling.
- [ ] Supabase Auth leaked-password protection is enabled if supported by the current plan.
- [ ] Workspace isolation is tested with two separate user accounts.
- [ ] Live payment mode and any external submissions receive explicit owner approval.

A successful deployment is not proof of live execution or revenue. Do not mark the platform launched until the acceptance checks have passed.
