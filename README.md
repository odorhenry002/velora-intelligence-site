# Velora Intelligence

**AI-powered Operating System for Global Commerce.**

Velora is a multi-sector commerce, procurement, sourcing, opportunity intelligence, logistics and service-delivery platform. This repository contains the public GitHub Pages website and its connected Supabase Edge Function source.

## 2027 execution roadmap

The [Velora 2027 Global Commerce Operating System Roadmap](docs/VELORA_2027_ROADMAP.md) defines the commercial strategy, global multilingual discovery architecture, revenue engines, phased execution, search-scale benchmarks, operating metrics and current verified baseline. The $1B ambition and 1M queries/second are stretch goals, not current performance claims or guaranteed outcomes.

## Live workspaces

- [Public website](https://odorhenry002.github.io/velora-intelligence-site/)
- [Global Command Dashboard](https://odorhenry002.github.io/velora-intelligence-site/global-command-dashboard.html)
- [Global Sector & Revenue Engine](https://odorhenry002.github.io/velora-intelligence-site/global-sector-revenue-engine.html)
- [Supplier Sourcing Workspace](https://odorhenry002.github.io/velora-intelligence-site/sector-sourcing-workspace.html)
- [Operations Control Centre](https://odorhenry002.github.io/velora-intelligence-site/operations-control-centre.html)
- [Store and service catalogue](https://odorhenry002.github.io/velora-intelligence-site/store.html)

All workspace links above use the repository's current GitHub Pages base path.

## Platform capabilities prepared

- 17-sector opportunity and revenue data model.
- Supplier evidence capture, review and sourcing-lead promotion.
- Real-estate and aviation asset/transaction workspaces.
- Public opportunity importers for TED, World Bank, USTDA, remote-work feeds and Kaduna open-contracting data.
- Authenticated task queue, approval gates, retry/cancel controls and AI task worker.
- Portfolio draft, client delivery, acceptance and feedback records.
- Paystack checkout and transaction verification functions.
- Audit events, tenant-scoped records and Row Level Security.

## Honest operating status

Deployment of source code and Edge Functions is not proof of end-to-end operation. The 17 December 2026 audit confirmed six active Velora cron jobs (four discovery jobs every 15 minutes, a task worker every five minutes and weekly history cleanup), with the scheduler secret present in Supabase Vault.

The sector ingestion pipeline contained 1,541 records (707 marked new), 33 source-registry entries and 172 source-run records. TED, World Bank and USTDA have successful ingestion history. The remote-work connector had a recurring audit-trigger permission fault; a least-privilege INSERT grant for service_role was applied while RLS remained enabled, and a manual post-fix run returned HTTP 200, examined 289 feed items, normalized 271 recent unique records and inserted 101 new records. These are unverified leads, not guaranteed jobs or eligible offers. TED and World Bank importers now preserve localized source values rather than selecting only English language keys; full language detection and translation are still on the roadmap. The separate legacy public.opportunities table contains 14 mixed saved prospects, job records and a connection-test record.

The store contained seven pending orders totalling ₦175,000 and zero paid orders at audit time. Pending orders are not revenue. The next priorities are connector alerting, data-quality review, multilingual/global source expansion, payment reconciliation and secure digital fulfilment. See the [2027 roadmap](docs/VELORA_2027_ROADMAP.md) for the detailed baseline and backlog.

The platform does not automatically submit tenders, job applications, funding applications, messages, contracts, payments or signatures. Human authorization is required for external commitments and regulated decisions.

## Secure setup and launch

Follow [SECRETS_AND_LAUNCH.md](SECRETS_AND_LAUNCH.md) before enabling scheduled execution or payment processing. The Vault-backed schedule definitions are in [backend/supabase/activate-scheduler.sql](backend/supabase/activate-scheduler.sql).

## Quality checks

GitHub Actions is configured to run:
- Static HTML checks for duplicate IDs and missing local links.
- Inline JavaScript syntax validation.
- Obvious secret-literal scanning.
- HTTP availability checks for the published workspaces. The Pages deployment succeeds, but health-check jobs currently fail before runner assignment; see [GITHUB_ACTIONS_RUNNER_DIAGNOSTIC.md](GITHUB_ACTIONS_RUNNER_DIAGNOSTIC.md) for the run evidence and owner-side checks.

Run locally with Node 20 or later:

```bash
node tools/validate-site.mjs
```

## Deployment

The site is published through GitHub Pages from the `main` branch. Supabase Edge Functions are deployed separately to project `gecptrxvdjwdtlktmmry`. Never commit service-role/secret API keys, Gemini credentials, Paystack secrets, webhook secrets, passwords or customer data.

