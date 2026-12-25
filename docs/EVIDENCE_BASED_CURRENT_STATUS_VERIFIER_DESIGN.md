# Evidence-Based Current-Status Verifier — Design Contract

## Purpose

Add a separate, source-specific verifier for the *current availability* of opportunities stored in `public.sector_opportunities`. It must not redefine or overwrite the existing `source_verified` provenance flag.

The existing general verifier establishes only that an approved publisher URL is reachable and its bounded response contains the stored title. That is source-page evidence, not proof that a listing is open, has a valid deadline, accepts applicants from a particular country, or is commercially legitimate.

## Existing data contract

The current schema already has:
- `source_verified`: publisher/source provenance and title-match check.
- `current_status_verification`: `verified_open`, `verified_not_open`, or `unverified`.
- `current_status_checked_at`: timestamp for the status decision.
- `deadline_at`, `source_name`, `source_url`, `source_record_id`, `source_reference_id`, `title`, and `match_explanation`.

Keep the three status states distinct. Never infer open status from HTTP 200/206, a title match, feed presence, a future deadline by itself, or a generic page phrase.

## Decision contract

A source adapter may return one of three outcomes:

1. `verified_open`: the original publisher provides an unambiguous, record-specific active/open/accepting-submissions state, the record identity matches the stored opportunity, and any published closing deadline is parseable and in the future. If the source provides no deadline, an explicit active state may still be recorded, but the missing deadline must remain null and be surfaced for review.
2. `verified_not_open`: the original publisher provides an unambiguous, record-specific terminal state (for example closed, cancelled, withdrawn, awarded, terminated, completed, or expired), or a publisher-provided closing deadline is unambiguously in the past and belongs to the matched record.
3. `unverified`: every ambiguous, missing, conflicting, stale, inaccessible, malformed, redirected, unrecognized, or identity-mismatched result. This includes generic listing pages and aggregator feeds that do not prove the individual record's state.

A source's localized status vocabulary must be explicitly mapped and tested. Unknown vocabulary must resolve to `unverified`, never to open or closed.

## Adapter boundary

- Use an explicit allowlist keyed by exact registered source identity and approved publisher host. Do not infer adapters from fuzzy source-name substring matching.
- Each adapter must document its publisher endpoint, record identifier, title/identity matching rule, status fields or authoritative page evidence, localized status mappings, deadline semantics/time zone, and known limitations.
- Prefer official structured APIs or official publisher datasets with record-level status. HTML parsing is a source-specific fallback, not a generic keyword classifier.
- Block redirects and credential-bearing/non-HTTPS URLs unless a separately reviewed adapter explicitly supports a safe canonical destination.
- Bound response bytes, request duration, concurrency, and per-run record count. Do not execute scripts or follow arbitrary links.
- Do not scrape behind authentication, bypass access controls, or submit forms.

## Persistence and audit

- Persist a structured status evidence object under `match_explanation.current_status_verification` containing adapter/version, checked timestamp, publisher host, record identifier match, normalized publisher status, raw status label, published deadline/time zone when available, response metadata, decision, and a concise reason.
- Update `current_status_verification` and `current_status_checked_at` only from an adapter's explicit decision. Keep `source_verified` independent.
- Do not erase an existing deadline when a fresh source response omits it; do not preserve a stale deadline as if it were newly confirmed. Record the distinction in evidence and leave the stored deadline unchanged unless the adapter has an authoritative replacement/withdrawal rule.
- Use compare-and-set update conditions on opportunity ID, organization, source identity, record ID, and the version/snapshot fields read before the network request. If the record changed while checking, discard the result and report a conflict.
- A failed or inconclusive check must not downgrade a valid status silently; mark the check outcome as inconclusive in evidence and require the status freshness policy to expire naturally. Never refresh `current_status_checked_at` for an inconclusive decision.
- Keep eligibility, counterparty identity, commercial legitimacy, application permission, and submission-route verification as separate gates.

## Queue and automation safety

- Existing preparation/requeue gates may release work only for `source_verified = true`, `current_status_verification = 'verified_open'`, and a fresh status timestamp. Preserve the existing freshness limit unless a reviewed policy change is proposed.
- Do not bulk-reset deferred jobs. Let the existing guarded requeue function release only individually verified records.
- The verifier performs reads and evidence/status writes only. It must not prepare applications, send email, submit bids/applications, accept terms, or spend money.
- Start with a small canary batch and inspect evidence before enabling any recurring schedule. No production migration, deployment, cron change, or external action is part of this design document.

## Required tests before implementation can be considered

- Explicit open status + matching record + future deadline => `verified_open`.
- Explicit open status + matching record + absent deadline => open only if the publisher's semantics explicitly support it; deadline remains null and review is flagged.
- Explicit terminal status (including supported French/localized labels) => `verified_not_open`.
- Past publisher deadline for the matched record => `verified_not_open`.
- HTTP 200 with title match but no record-level status => `unverified`.
- HTTP 404/410, redirect, timeout, 429/5xx, malformed payload, unknown status, conflicting status fields, title/reference mismatch, stale data, or unsupported source => `unverified`.
- Future deadline without explicit open/accepting state => `unverified`.
- Record changed during network request => no status write.
- Inconclusive checks do not refresh status freshness or erase prior evidence.
- Cross-organization record IDs cannot be updated; anon/authenticated cannot execute privileged persistence RPCs.
- Repeated runs are idempotent and bounded; one failing source cannot block other adapters.

## Implementation sequencing

1. Reconcile and merge the separate CanadaBuys tri-state fix only after its independent review and branch protections pass.
2. Build one adapter at a time, starting with a publisher that exposes stable record IDs and explicit status fields; do not claim broad coverage until each adapter has source-specific fixtures and live canary evidence.
3. Add local migration/function tests using a disposable database seeded with the real baseline schema. The previously inspected empty Supabase test project is not a valid target for application migrations.
4. Run unit, source-contract, database/RLS, concurrency, and canary tests; request independent security review.
5. Only after all release gates pass, consider production deployment and a low-volume schedule. No production state change is authorized by this design document.

## Current audit finding

The existing `velora-sector-opportunity-source-verifier` writes `source_verified` after approved-host HTTP success and title match. It does not write `current_status_verification` or `current_status_checked_at`. The CanadaBuys official CSV reconciler is a separate source-specific writer. Other source adapters must not be added by extending the reachability verifier's generic page-text heuristic.
