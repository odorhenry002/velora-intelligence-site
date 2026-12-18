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

The four scheduled source importers and the internal task worker authenticate with the named Supabase API secret `velora_scheduler`.

1. In Supabase Project Settings → API Keys, create or confirm a **secret** key named exactly `velora_scheduler`.
2. Open Supabase Dashboard → Vault → Secrets → Add new secret.
3. Set the secret name to `velora_scheduler` and paste the copied key as its value. Save it directly in Vault; do not send it to ChatGPT, put it in GitHub, or paste it into a shared document.
4. Confirm that the secret exists without displaying its value:

```sql
select name, created_at
from vault.secrets
where name = 'velora_scheduler';
```

5. Run `backend/supabase/activate-scheduler.sql` in the SQL Editor.
6. Confirm six scheduled jobs exist:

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


## Gmail OAuth — required server configuration

The Gmail OAuth start and callback functions support the modern Supabase runtime secret-key maps. Configure the following values under Supabase Dashboard → Edge Functions → Secrets; never put them in browser code, GitHub, chat, or a public document.

| Name | Required for | Configuration |
|---|---|---|
| `GOOGLE_CLIENT_ID` | OAuth start and callback | Google Cloud OAuth 2.0 Web client ID |
| `GOOGLE_CLIENT_SECRET` | OAuth callback | Matching Google Cloud OAuth client secret |
| `GOOGLE_OAUTH_REDIRECT_URI` | Both OAuth functions | Exactly `https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-google-oauth-callback` |
| `GMAIL_TOKEN_ENCRYPTION_KEY` | OAuth callback | Base64-encoded 32-byte random key; keep a secure backup for token decryption |

In Google Cloud OAuth client settings, add the exact callback URL above as an authorised redirect URI. While the consent screen is in Testing, add `odorhenry56@gmail.com` as a test user. Complete Google's consent flow using that mailbox. The OAuth callback checks the returned account, required Gmail scopes, state expiry and one-time state consumption before storing an encrypted refresh token. A successful deployment is not proof of a connected mailbox; verify that the connection status is connected in Velora and that the connection row exists.

The current database check found zero Gmail connection rows. Do not paste Google credentials or the encryption key into ChatGPT.

## Current scheduler inventory

The live database currently has **12 active cron jobs**, not six. They cover the AI task worker, weekly cleanup, FreeTender, Grants.gov discovery and detail enrichment, Nigeria open contracting, opportunity task generation, remote-work discovery, sector-source verification, TED, USTDA and World Bank discovery. Verify the live list with:

```sql
select jobname, schedule, active
from cron.job
where jobname like 'velora-%'
order by jobname;
```

Cron job invocation success only confirms that the scheduled SQL/HTTP request ran. Review `cron.job_run_details`, HTTP response records, Edge Function logs and `sector_source_runs` to confirm the importer itself succeeded and records were saved. The central `global_discovery_run_history` table is now backfilled and synchronized from `sector_source_runs` by a database trigger. Confirm the trigger remains active and monitor both tables.

