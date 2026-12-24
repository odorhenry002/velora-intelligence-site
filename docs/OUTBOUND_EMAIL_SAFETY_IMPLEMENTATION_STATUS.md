# Outbound email enforcement implementation — review required

## Branch status

This branch is a non-production implementation proposal based on the live Supabase Edge Function source retrieved on 24 December 2026. It is not deployed and must not be merged or deployed until the migration, reply-monitor ingestion, and tests are completed and reviewed.

## Implemented in this branch

- Added a shared outbound-eligibility helper.
- Updated velora-email-auto-sender to check the shared suppression register and independently load the live prospect row before claiming/sending a business-outreach action.
- Added the currently live velora-action-dispatcher source to the repository and inserted the same shared suppression/prospect check before Gmail access/send.
- Added draft SQL to supabase/sql/outbound-email-safety.sql for a service-role-only suppression table and database protection against self-asserted prospect verification/contact approval.
- Added static source tests in tools/test-outbound-email-safety.mjs.

## Fail-closed behavior

Both send paths now expect public.velora_email_suppressions to exist. A missing table or lookup error returns a held/blocked result before Gmail send. Business outreach requires a live prospect in the same organization, exact normalized recipient match, verified status, approved_to_contact, a recorded source URL, and the expected contact basis.

## Not completed / release blockers

1. Migration not generated or applied. Supabase CLI is not available through the connected tools in this session. The SQL is deliberately stored as a draft under supabase/sql/; it is not a timestamped migration. Do not deploy the Edge Functions until this SQL is reviewed and converted into a CLI-generated migration, applied, and security-tested.
2. Reply-monitor ingestion not yet changed. The current monitor still only detects bounces on known sent threads and does not reliably ingest separate Gmail bounce-notification threads. The suppression table will remain unpopulated automatically until that work is completed.
3. Owner approval workflow not yet implemented. The proposed trigger intentionally blocks authenticated self-verification and self-approval. A separate owner-controlled server-side review action is needed before the CRM can approve contact safely.
4. Static tests are added but not executed here. Run the repository's supported Node test command and Supabase function type checks in CI.
5. Manual dispatcher repository source is newly tracked. Compare the committed source against the live deployed function and review its deployment/configuration ownership before any deployment.

## Production safety

- No database schema change was applied.
- No Edge Function was deployed.
- No communication policy was changed.
- Existing email, auto-send, and auto-negotiate policies remain disabled; daily automatic send limit remains zero.
- No email was sent, retried, or queued by this implementation.
