# Global Source Registry Schema Compatibility and Security Audit

**Audit date:** 26 December 2026  
**Scope:** Read-only compatibility review of PR #103's proposed additive metadata migration against the current Supabase schema.  
**Project:** `gecptrxvdjwdtlktmmry`  
**Status:** Audit only. No migration or production change was made.

## Executive result

The proposed `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` statements are structurally compatible with the currently observed `public.sector_source_registry` table: none of the ten proposed column names currently exists, and the table already has workspace-scoped RLS policies and the expected organization key.

**Do not apply the migration yet.** The lifecycle comment currently says that `live_verified` requires successful production ingestion evidence, but the proposed SQL does not enforce that statement. Existing source-run recording is not sufficient proof: `public.record_sector_source_run(...)` is SECURITY DEFINER, checks that the caller is authenticated and a workspace member, but accepts caller-supplied status and fetched/candidate/inserted counts. A member could therefore record a successful-looking run without an independently verified fetch. The existing registry UPDATE policy also permits an organization member to update the row, including new lifecycle metadata, unless a database guard is added.

## Existing schema observations

- `public.sector_source_registry` currently has 24 columns, including `organization_id`, `sector`, `source_name`, `source_type`, `source_url`, `enabled`, `health_status`, `coverage_scope`, `country_codes`, `rights_status`, `permitted_fields`, refresh interval and rate-limit metadata.
- Its current sector constraint is a 17-value internal taxonomy. The proposed ISIC A-U array is additive and should not replace the original sector field.
- RLS is enabled. SELECT is scoped through `private.is_org_member(organization_id)`; INSERT requires workspace membership and `created_by = auth.uid()`; UPDATE has membership predicates in both USING and WITH CHECK; DELETE is limited to owner/admin.
- Existing UPDATE membership policy is not a field-level lifecycle authorization rule.
- `public.sector_source_runs` records counts and statuses, but the public recording RPC accepts those values from the authenticated caller. Treat those rows as operational telemetry, not independently verified proof of source delivery.
- The table grants currently include TRUNCATE for both `anon` and `authenticated`. PostgreSQL TRUNCATE is not protected by row-level security. This is a separate high-priority privilege issue and must be reviewed in a dedicated security change; this PR does not alter grants.

## Required changes before migration approval

1. Define the evidence contract for each lifecycle transition. In particular, `live_verified` must require a trusted server-side verification event tied to the exact source row, workspace, adapter version, official endpoint, timestamp and ingestion result.
2. Do not use caller-supplied `sector_source_runs` counts as the sole proof of `live_verified`. Introduce a server-controlled evidence record or an equivalent protected verification mechanism.
3. Add a database guard that prevents ordinary workspace members from promoting lifecycle state or overwriting trusted verification timestamps/evidence. Keep ordinary metadata editing separate from privileged verification transitions.
4. Validate M49 identifiers as three-digit codes and preserve the distinction between M49 country/area codes and ISO alpha-2 codes. Do not backfill unknown geography.
5. Review and revoke unnecessary `TRUNCATE` grants from `anon` and `authenticated` on the source registry (and audit other exposed tables) in a separate, tested security migration.
6. Add migration tests for idempotency, constraints, workspace isolation and prohibited lifecycle promotion before any production application.

## Verification limits

- Schema, migration history, constraints, RLS policy expressions, grants, source-run columns and recorder function definition were inspected read-only.
- The draft migration was not applied.
- No live endpoint was fetched and no source record was independently verified.
- No RLS impersonation tests, SQL migration tests, browser tests or deployment tests were run.
- The proposed dashboard remains a static dated snapshot, not a live Supabase-connected dashboard.

## Decision

**Compatibility: structurally plausible. Security/readiness: not approved for application.** Keep PR #103 draft until the lifecycle evidence and privilege issues are addressed and tested.