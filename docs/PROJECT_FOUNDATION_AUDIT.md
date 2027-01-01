# Velora Intelligence — Foundation Audit

**Audit date:** 18 December 2026  
**Repository:** `odorhenry002/velora-intelligence-site`  
**Supabase project:** `gecptrxvdjwdtlktmmry`

## Scope and confidence

The repository inventory contains 292 tracked paths. This first foundation audit reviewed the deployment workflows, root navigation, authentication, workspace dashboard, Action & Approval Centre, Opportunity Desk, store and payment return flow, payment Edge Functions, Gmail OAuth functions, discovery/task-worker functions, database security advisors, scheduler configuration, storage buckets, opportunity metadata and core launch documentation.

This is a foundation and high-risk-path audit, not a claim that every line in all 292 files has passed a manual code review or end-to-end test. The repository contains many sector-specific pages and modules; those still need feature-by-feature runtime testing after the site can be deployed.

## Changes made during this audit

### Deployment workflow
- Found two Pages workflows both automatically deploying on pushes to `main`.
- Kept `.github/workflows/deploy-pages.yml` as the single automatic production deployment.
- Changed `.github/workflows/static.yml` to a manual fallback only.
- Changed the canonical deployment concurrency setting to `cancel-in-progress: false` so a running production deployment is not cancelled by a newer push.
- **Not yet verified live:** GitHub Actions jobs are failing before any workflow steps execute. The latest deployment run is queued; earlier deployment and source-validation jobs failed with zero steps and no downloadable runner logs. This points to a GitHub-hosted runner allocation/account-side issue rather than an observed HTML or test-step error. The Pages URL must not be described as live until a deployment succeeds and the pages return HTTP 200.

### Gmail OAuth
- Added the missing repository source file for `velora-google-oauth-start`.
- Updated start and callback functions to resolve Supabase modern `SUPABASE_PUBLISHABLE_KEYS` / `SUPABASE_SECRET_KEYS` maps, while retaining legacy fallbacks.
- Restricted OAuth start CORS to the known Velora web origins.
- Made OAuth state consumption an atomic one-time claim before exchanging the Google authorization code.
- Kept account matching to `odorhenry56@gmail.com`, required Gmail send/read-only scopes and AES-GCM refresh-token encryption.
- Deployed start version 5 and callback version 6; callback remains unauthenticated at the gateway because Google redirects to it, while its one-time state and code checks remain enforced in the function.
- **Not connected yet:** database check found zero rows in `velora_gmail_connections`. The Google client ID, Google client secret, exact redirect URI, and base64-encoded 32-byte `GMAIL_TOKEN_ENCRYPTION_KEY` must be configured as Supabase Edge Function secrets. Add `odorhenry56@gmail.com` as a Google OAuth test user while the consent screen is in Testing. Do not paste credentials into chat or GitHub.

### Paystack
- Found a deployment/source mismatch: the deployed `paystack-initialize` function still used a Netlify callback URL while the repository source targeted GitHub Pages.
- Redeployed `paystack-initialize` version 16 from the current repository source. It now sends Paystack back to `https://odorhenry002.github.io/velora-intelligence-site/payment-return.html`.
- Existing server-side order price lookup, ownership checks, reference matching, amount/currency verification and payment fulfilment queue were retained.
- **Not production-accepted yet:** no end-to-end successful payment, webhook delivery, receipt, refund/reversal or customer fulfilment test has been demonstrated. The verifier deliberately accepts only Paystack `live` domain transactions; a sandbox test transaction will not pass that production gate. A separate safe test-mode verification path is still needed before a full sandbox acceptance test.
- Published products are service packages; digital products remain unpublished until private file delivery and entitlement controls are ready.

### Database permissions and RLS
- Restricted `public.create_organization(text)` execution: anonymous/public execution is revoked; authenticated execution remains allowed. Changed the function from `SECURITY DEFINER` to `SECURITY INVOKER`; authenticated users have the required table privileges and the owner-only INSERT RLS policy applies. The function checks `auth.uid()`, validates the name and assigns the authenticated user as owner. The security-definer advisor finding is now cleared.
- Removed overlapping owner `ALL` policies on `velora_communication_policies` and `velora_portal_connectors`. Replaced them with separate insert/update/delete owner policies and one select policy that preserves member and owner read access. Also optimized the `sector_country_coverage` insert policy to evaluate `auth.uid()` once per statement; the corresponding RLS performance warning is now cleared.
- Verified the final policy inventory has one policy per action on each table. Verified anonymous RPC execution is false and authenticated execution is true.
- Supabase's nine RLS-enabled/no-policy findings refer to service-only tables in the private schema plus the OAuth state table. They are intentionally fail-closed; do not add broad client policies merely to silence the advisor.
- **Still requires owner action:** Supabase Auth leaked-password protection is not enabled. Enable it in the Supabase Auth security/password settings if the project plan supports it.
- Performance advisor also reports 23 foreign keys without covering indexes and 351 unused indexes. These are informational findings; do not drop unused indexes or add all foreign-key indexes blindly without query-plan and workload review.

## Live platform observations

### Discovery and opportunity data
- `sector_opportunities`: 10,795 records.
- `source_verified = true`: 3,211 records.
- `expired`: 4,396 records.
- The current-status field remains `unverified` across the inspected sector records. A source being authentic does not prove the notice is still open or that Velora is eligible.
- Recent ingestion includes 1,593 FreeTender records, 257 Himalayas, 189 Jobicy, 47 Arbeitnow, 21 Remote OK, and other smaller batches. These feed records are not yet verified open/eligible opportunities and must not be presented as confirmed actionable leads.
- `sector_source_runs` contains 1,138+ run records. I added a trigger and backfilled the central `global_discovery_run_history` table; the latest verification showed 1,140 central run records (1,076 successful, 11 partial, 53 failed). Automated runs now have a null `created_by` rather than falsely attributing them to a human.
- Twelve `velora-*` cron jobs are active. Their latest scheduled SQL/HTTP invocations report success. This confirms the scheduler is firing, not necessarily that every external source returned fresh records or passed validation.
- The scheduled AI task worker requires its Gemini provider key and has not yet been accepted through a completed, human-reviewed task result in this audit.

### Storage
Private buckets are configured for supplier evidence, private applications, digital products and task artifacts. Keep them private. Verify object-level storage policies and two-user isolation with separate test accounts before production use.

### Public site and product foundation
- The public homepage describes Velora as an early-stage initiative and acknowledges that some capabilities are still launching.
- The repository has a broad set of sector and operational modules, but a live browser walkthrough of every page is still outstanding because deployment is not confirmed.
- The current static validator checks local links, duplicate IDs, inline JavaScript syntax and obvious secret literals. It does not prove accessibility, mobile usability, external API behaviour, authorization boundaries, payment correctness, or complete business workflows.
- Dedicated public privacy, terms, cookie and refund policy pages were not found in the root site inventory. These should be drafted and reviewed before broad commercial launch, especially because the platform processes account, contact, procurement and Gmail connection data.
- The homepage and store still direct customers to email for service scope confirmation. This is a manual sales workflow, not a complete customer onboarding/fulfilment system.

## Remaining work — ordered by launch risk

1. **GitHub Pages / runner allocation:** obtain a successful runner assignment; inspect GitHub Actions annotations/account runner restrictions; then verify homepage, auth, dashboard, store, payment return, Action Centre and core modules over HTTP.
2. **Google OAuth configuration:** set the four Google/Gmail secrets in Supabase Edge Function Secrets, confirm the exact Google redirect URI and test-user setup, connect the mailbox and verify a connection row. Then test Gmail refresh-token use and message read/draft/send approval flows.
3. **Paystack acceptance:** add an isolated test-mode verification path that cannot book test payments as real revenue; test initialize → Paystack → return → server verification → webhook → order → fulfilment. Add refunds/reversals, receipts, failed-payment reconciliation and customer support controls.
4. **AI task worker:** verify Gemini secret configuration, queue a harmless internal task, inspect the generated private artifact, validate the quality gate and human-review state. Confirm retries, timeout handling and idempotency.
5. **Opportunity quality:** distinguish source authenticity, current open status, eligibility, duplicate status and company/individual engagement type. Prioritise source rechecks for active deadlines; keep expired and unverified records out of actionable totals.
6. **Discovery observability:** connect or retire the empty central run-history table; surface per-source last-success, record counts, error counts, HTTP status, latency and last evidence capture. Verify each scheduled importer beyond cron invocation success.
7. **Legal and customer readiness:** prepare reviewed privacy, terms, cookie and refund policies; publish clear service scope, delivery, cancellation, complaint and support terms. Do not claim regulatory compliance without a proper review.
8. **Quality and security:** run two-account tenant-isolation tests; verify storage object policies; enable leaked-password protection; test owner/member permissions; add targeted indexes based on actual query plans; perform accessibility and mobile checks.
9. **Business readiness:** verify service descriptions, prices, capacity, delivery times and support process; create a reliable lead-to-quote-to-order-to-delivery workflow. No external messages, bids, applications or contractual commitments should be sent without approval.

## Launch status

**Not production-launched.** The database and many Edge Functions are active, but the public deployment, Gmail connection, full payment lifecycle, task-worker acceptance, opportunity verification and legal/customer policies remain incomplete. Do not claim revenue, a successful live checkout, Gmail connection, or completed external submissions until their respective evidence exists.


## Additional runtime checks — 18 December 2026

- Inspected Supabase `net._http_response` rather than relying only on cron job status. The internal AI worker returned HTTP 200 and reported two completed evidence-triage tasks in both the 17:45 and 17:50 UTC cycles. This confirms the worker is doing real internal processing; its outputs remain drafts for human review.
- The remote-work scheduled importer returned HTTP 200 and reported feed responses for Remote OK, Arbeitnow, Himalayas, WordPress Jobs and Hacker News. Jobicy and We Work Remotely were skipped in that cycle; the source registry explicitly has We Work Remotely disabled pending written permission for product use.
- FreeTender, Grants.gov, TED, USTDA, World Bank and Nigeria OCDS importers have recent successful runs. Most recent runs returned zero new inserts because records were already present; that is expected idempotent behaviour, not a new-opportunity count.
- One Grants.gov detail-enrichment run failed with a database statement timeout at 17:45 UTC and a later run succeeded at 17:50 UTC. A previous World Bank run failed on an invalid dataset count, while later World Bank runs succeeded. Retry/recovery exists, but timeouts and upstream data validation need monitoring.
- The source registry has additional disabled sources that are not ready for ingestion, including a NOCPO endpoint with an expired TLS certificate, a source returning HTTP 403, and a state procurement endpoint with DNS failure. These should remain disabled until publisher-side access is restored; do not bypass TLS or access controls.
- `global_discovery_run_history` is now populated and synchronized from `sector_source_runs`; the latest verified count is 1,140 records. The central dashboard can now use this run history.


## Additional remediation and commercial baseline

### AI opportunity-screen classification
- The automation queue contained seven failed opportunity-screen jobs whose quality-reviewer errors all stemmed from confusing consulting-firm procurement with individual freelance work.
- Inspected the underlying World Bank source evidence. The failed records used firm-selection methods such as Quality and Cost-Based Selection (QCBS), Consultant Qualification Selection (CQS), and Least Cost Selection (LCS); these do not by themselves describe individual freelancer engagements.
- Updated `velora-task-worker` to classify explicit Individual Consultant Selection (ICS) as individual work, and QCBS/QBS/CQS/LCS/FBS as consulting-firm procurement. Generic words such as consultant, consultancy or Consultant Services no longer force an individual classification. The reviewer now receives the same deterministic classification control.
- Deployed worker version 34. Added a regression test for selection-method classification. The seven affected jobs were requeued. Two initially encountered a scope bug in the first remediation deployment; that scope issue was fixed in version 34. The jobs remain queued for retry; do not count them as completed until their job records show `completed`.

### Automated testing
- The original repository inventory contained no unit or integration test files and no package-manager manifest. It had a static HTML/JavaScript validator only.
- Added `tools/test-source-contracts.mjs` with nine Node-native source-contract checks and wired it into `.github/workflows/site-validation.yml`. The checks cover Pages workflow uniqueness, Gmail OAuth safeguards, Paystack return/verification controls, RLS migration protections, opportunity metadata, Action Centre wiring and consulting-method classification.
- Direct source-level checks passed during this audit. **The GitHub Actions workflow has not executed the new tests** because the latest validation job failed before any steps ran and produced no runner logs.

### Commercial baseline
- Store catalog: 6 products, 3 published.
- Store orders: 10 total, 0 marked paid. No paid order or revenue event was evidenced in the database snapshot.
- Commercial pipeline: 0 commercial deals, 5 supplier-sourcing leads and 0 global funding-opportunity rows.
- Automation jobs at the snapshot: 522 completed, 7 failed and 40 queued, with 23 cancelled. The seven classification failures were requeued after the worker fix; their final completion still needs confirmation.

These figures show that discovery and internal drafting are active, but Velora has not yet demonstrated paid customer conversion or a populated commercial-deal/funding pipeline.


### Repository governance
- The `main` branch is currently unprotected: GitHub reports branch protection disabled and no required status checks. Once hosted runners are working, enable pull-request review and require the source-validation workflow before merging. Keep direct emergency changes limited and reviewed.
- Reviewed the Edge Functions configured with gateway JWT verification disabled. The scheduled discovery endpoints use the server-side `velora_scheduler` secret through the Supabase function wrapper; the Paystack webhook validates its HMAC signature; the Google OAuth callback validates and atomically consumes one-time OAuth state; and the commerce connection start endpoint authenticates the signed-in user. Do not remove these application-level checks or change their gateway settings casually.


### Latest checks after the fixes
- The source-contract assertions were checked directly against the committed source and passed. The CI workflow is still not executing: latest validation run `50355509954` failed with zero steps and no logs. Latest Pages run `50355510212` also failed before its first step. The issue remains outside the HTML/test steps; the public site is not confirmed deployed.
- After deploying task-worker version 34, the internal worker returned HTTP 200 and completed four of the seven requeued opportunity-screen jobs. Three remained queued at the latest verified snapshot. Their outputs are internal drafts only and still require human review.


### Final reprocessing check
- All seven previously rejected consulting-opportunity screening jobs now show `completed` with no remaining error after task-worker version 34. This confirms the classification correction and reviewer prompt fix resolved that queue issue.
- Latest automation queue snapshot: 529 completed, 44 queued, 1 running and 23 cancelled. The 44 queued items are other internal work, not failed external submissions.
- The latest GitHub Pages retry is still waiting/queued with no steps; source validation retry is also waiting/queued. No successful public deployment has been confirmed.
