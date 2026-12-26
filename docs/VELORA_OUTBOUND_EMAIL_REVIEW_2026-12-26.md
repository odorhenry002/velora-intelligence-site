# Outbound email safety review refresh — 2026-12-26

Repository: `velora-intelligence-org/velora-intelligence-site`

## Exact-head evidence

- PR #59: `audit/outbound-email-safety-implementation`
- Current head reviewed: `dde09f05c8e0d9cfe9dfb87320ea03a26f598e9e`
- Base: `main` at `07430895c06faffd076fbdf27052d57cd75de446`
- PR remains open, draft, and non-mergeable.
- Push workflow run `51850101740` completed successfully: PostgreSQL 17 migration/concurrency tests and source validation both passed.
- No pull-request-triggered workflow run was returned for this exact head.
- Review history contains an earlier security review against `a8bdccceb4e0c84ca87454dd83e34766007b7ee2`; no fresh review on the current head was found.

## Earlier review findings rechecked

1. **Evidence URL validation — source fix present.** Current `outbound-email-safety.ts` uses HTTPS URL parsing, requires a hostname, rejects credentials/whitespace/malformed hostnames, and tests malformed and valid examples.
2. **Ambiguous Gmail thread linking — source fix present.** Current `uniqueActionIdForThread` returns an action ID only for exactly one match. Pending delivery-review rows are conditionally linked only while still pending and unlinked; ambiguous matches remain pending.
3. **Route safety tests — improved, with scope limits.** Executable Deno tests exercise the shared suppression/prospect/claim gate and mocked provider callbacks for both manual and scheduled paths. They cover suppression, lookup failures, prospect eligibility, claim contention and no-provider-call cases. These are shared-helper tests, not a full deployed Edge Function HTTP/runtime test against Supabase Auth, actual RLS, Vault and Gmail.

## Additional limitations to retain

- The migration's suppression-reason constraint excludes `temporary_deferral`, and its `hold_until` constraint requires NULL. The expiry test supplies a synthetic row containing `reason: temporary_deferral` and a non-null `hold_until`; it verifies helper behavior for that hypothetical/legacy shape, not a state that this migration permits to be persisted. Do not describe temporary deferrals as an implemented persisted feature.
- The reply monitor passes a bounded set of up to 40 recent executed email actions into thread matching. Uniqueness is therefore proven only within that supplied set, not necessarily across every historical action sharing a Gmail thread. Before treating links as authoritative, either query the complete relevant candidate set by thread ID or keep matches review-only where the candidate universe is truncated.
- The disposable PostgreSQL 17 migration fixture reproduces selected production-shaped RLS policies and verifies grants/RLS flags. It is not a live Supabase-compatible staging test of the deployed policies, service-role behavior, Auth claims, Vault or Edge Function runtime.
- Current push CI is not PR-triggered CI on the exact head. The older review does not substitute for a fresh independent review of the latest diff.

## Required next gates

1. Reconcile PR #59 onto current `main` without changing production.
2. Resolve the bounded-thread-candidate limitation or explicitly keep such matches pending for human review.
3. Align expiry tests and documentation with the migration's actual schema contract; do not represent synthetic impossible rows as supported persisted behavior.
4. Run full handler-level no-send tests and realistic Supabase staging tests for both send routes, including RLS, tenant isolation, service-role access and failure behavior.
5. Obtain fresh exact-head CI and independent security review.
6. Keep email policy disabled and daily auto-send limit at zero until separately approved after all gates pass.

## Safety and disposition

No production migration, deployment, merge, email, application, purchase or paid staging resource was initiated by this review. No production policy or queue state was changed.

**PR #59 disposition: HOLD — implementation improvements are evidenced by source and isolated CI, but staging/RLS verification, exact-head PR CI, independent review and the bounded-candidate issue remain unresolved.**

Overall Velora decision remains **NOT PRODUCTION READY**.
