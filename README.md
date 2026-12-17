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

Deployment of source code and Edge Functions is not proof of end-to-end operation. The 17 December 2026 audit confirmed six active Velora cron jobs (four discovery jobs every 15 minutes, a task worker every five minutes and weekly history cleanup) and the named scheduler secret in Supabase Vault. Recent cron records confirm scheduled dispatches, but do not independently prove that each Edge Function successfully fetched, parsed and saved source data.

At audit time, the database contained 14 mixed opportunity records, but zero rows in the global discovery source registry, global procurement notices, discovery run history, global sales prospects and global funding opportunities. The 14 opportunity records include saved prospects, job records and a connection-test record; they are not 14 verified live tenders or deals. The store contained seven pending orders totalling ₦175,000 and zero paid orders. Pending orders are not revenue.

The next priority is end-to-end connector observability, source registry population, data-quality review, payment reconciliation and secure digital fulfilment. AI execution and payment execution still depend on their configured provider credentials. See the [2027 roadmap](docs/VELORA_2027_ROADMAP.md) for the detailed baseline and backlog.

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

