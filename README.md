# Velora Intelligence

**AI-powered Operating System for Global Commerce.**

Velora is a multi-sector commerce, procurement, sourcing, opportunity intelligence, logistics and service-delivery platform. This repository contains the public GitHub Pages website and its connected Supabase Edge Function source.

## 2027 execution roadmap

The [Velora 2027 Global Commerce Operating System Roadmap](docs/VELORA_2027_ROADMAP.md) defines the commercial strategy, global multilingual discovery architecture, revenue engines, phased execution, search-scale benchmarks, operating metrics and current verified baseline. The $1B ambition and 1M queries/second are stretch goals, not current performance claims or guaranteed outcomes.

## Universal work coverage

Velora's task worker supports a broad work catalogue across technology, creative services, research, data, administration, customer operations, sales, recruitment, education, finance operations, engineering, construction, agriculture, procurement, logistics, supply chain, public-sector workflows and general professional tasks. Cybersecurity is one capability among many. See the [Universal Work & Business Task Catalogue](docs/VELORA_UNIVERSAL_WORK_CATALOG.md). The worker currently drafts and quality-checks internal deliverables; external actions require separately authorized integrations and are not implied by task support.

## Master platform specification

The [Velora Master Platform Blueprint](docs/VELORA_MASTER_PLATFORM_BLUEPRINT.md) is the canonical specification for the 17 sector engines, shared operating lifecycle, integration targets, architecture, existing assets, corrections and acceptance gates.

## Live workspaces

- [Platform Execution Log — verified history, metrics and outstanding work](https://odorhenry002.github.io/velora-intelligence-site/platform-execution-log.html)

- [Public website](https://odorhenry002.github.io/velora-intelligence-site/)
- [Global Command Dashboard — 17-sector Command Centre](https://odorhenry002.github.io/velora-intelligence-site/global-command-dashboard.html)
- [Global Sector & Revenue Engine](https://odorhenry002.github.io/velora-intelligence-site/global-sector-revenue-engine.html)
- [Supplier Sourcing Workspace](https://odorhenry002.github.io/velora-intelligence-site/sector-sourcing-workspace.html)
- [Operations Control Centre](https://odorhenry002.github.io/velora-intelligence-site/operations-control-centre.html)
- [Store and service catalogue](https://odorhenry002.github.io/velora-intelligence-site/store.html)

All workspace links above use the repository's current GitHub Pages base path.

## Platform capabilities prepared

- 17-sector opportunity and revenue data model.
- Supplier evidence capture, review and sourcing-lead promotion.
- Real-estate and aviation asset/transaction workspaces.
- Public opportunity importers for TED, Grants.gov, World Bank Finances One, FreeTender global tender feed, Taraba State OCDS 2026 procurement releases, Kaduna State KADPPA OC4IDS infrastructure projects, USTDA, eight remote-work/freelance public feed endpoints (Remote OK, Jobicy, Arbeitnow, Himalayas, We Work Remotely, WordPress Jobs, and Hacker News hiring/freelance via HNRSS) and Taraba/Kaduna Nigerian open-contracting data.
- Authenticated task queue, approval gates, retry/cancel controls and AI task worker.
- Portfolio draft, client delivery, acceptance and feedback records.
- Paystack checkout and transaction verification functions.
- Audit events, tenant-scoped records and Row Level Security.

## Honest operating status

Deployment of source code and Edge Functions is not proof of end-to-end operation. The 17 December 2026 audit confirmed eleven active Supabase cron jobs: TED, Grants.gov, USTDA and remote-work discovery every 15 minutes; World Bank procurement discovery hourly; Grants.gov detail enrichment every five minutes; opportunity task generation every 15 minutes; the AI task worker every five minutes; FreeTender global tender discovery every 30 minutes; Taraba/Kaduna open-contracting discovery every 30 minutes; and weekly history cleanup. Scheduler credentials are held in Supabase Vault.

The shared sector ingestion pipeline returned **8,453 records** at the 17 December 2026 audit, represented across all 17 sectors; the grouped sector breakdown returned 8,450, leaving a three-record reconciliation issue. **Zero of 8,453 records are marked source-verified.** The source registry contains 62 entries, 16 enabled and marked healthy. Source-run history contains 304 succeeded, 2 partial and 42 failed attempts at the latest audit. The 11 active cron jobs run the connected sources on source-specific schedules (15 minutes, 30 minutes, hourly, and weekly cleanup); they do not poll every second. Taraba State's 2026 OCDS release package and Kaduna State KADPPA's OC4IDS infrastructure project API are connected. FreeTender is connected as an aggregator, not the issuing authority. World Bank, TED, Grants.gov, USTDA and remote-work feeds are also in the discovery network. Historical notices, forecasts, awards and project records are retained as intelligence, not automatically labelled open tenders or jobs. At the audit, 886 records had future deadline timestamps, 3,425 had past timestamps and 4,142 had no deadline; none of these counts independently proves an opportunity is open or that the founder is eligible. See the [Master Execution Log](docs/VELORA_EXECUTION_LOG.md) for the timestamped data baseline and per-sector counts.

The repository contains free preview guides and editable CSV examples under [digital-products](digital-products/README.md). The private digital delivery bucket has been provisioned, but the digital products are unpublished until genuinely differentiated paid editions are uploaded privately; public previews remain separate. The Store continues to offer service packages with scope confirmed before work begins. Paystack Live Mode is active according to the owner, and the live configuration is preserved. Server-side verification, webhooks, owner reconciliation and fulfilment controls are part of the commerce workflow. See the [2027 roadmap](docs/VELORA_2027_ROADMAP.md) and [master blueprint](docs/VELORA_MASTER_PLATFORM_BLUEPRINT.md) for the architecture and implementation backlog.

The opportunity review generator now backfills the oldest unreviewed source-linked records across the full inventory, without CV, country, language or capability matching. It enqueues five internal evidence-triage tasks every 15 minutes with idempotency protection. The AI task worker runs every five minutes and its scheduled batch size has been raised from one to two; it drafts and quality-checks internal work from supplied evidence and does not browse the public web. At the latest check around 19:15 WAT, the automation queue contained 66 completed tasks, 50 queued tasks and 1 running task, with no failed tasks. Worker v22 completed one previously failing historical-notice triage task; worker v23 now enforces explicit verification-status fields and restores provider fallback. This is a real processing backlog, not completed work; the worker does not independently browse the public web. The platform does not automatically submit tenders, job applications, funding applications, messages, contracts, payments or signatures. Human authorization is required for external commitments and regulated decisions.

## Secure digital product delivery

A private `velora-digital-products` Storage bucket is configured with owner-only upload/read/update/delete policies. The `store-digital-delivery` Edge Function provisions the bundled toolkit files and issues 10-minute signed download links only for the signed-in customer’s Paystack-verified paid digital orders. The owner-only Revenue & Delivery Control page has a provisioning action; products remain unpublished until their listings are approved. Customers use [My Downloads](my-downloads.html). See [storage policies](backend/supabase/create_private_digital_products_bucket.sql).

## Weekend revenue operations

Use the [Weekend Revenue Launch Runbook](WEEKEND_REVENUE_LAUNCH.md) for the current published service offers, enquiry qualification, scope approval, Paystack verification and delivery workflow.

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


## Operational audit — 17 December 2026, 19:00 WAT

Latest verified maintenance:
- GitHub Pages deployment succeeded for commit `e2bfaef7a1ccdf5fa17929aa52f9b1ed9c3b1547` (run 50123516439), publishing the Platform Execution Log page and homepage/Global Command Dashboard links.
- Paystack transaction verifier is active at Edge Function v12; webhook is active at v12. Both are deployed. The latest owner reconciliation function is v7 and now requires a live transaction domain, matching reference, safe integer amount and matching currency.
- Universal task worker is active at v21.
- Store has seven pending orders and zero paid orders at the audit; pending value is not revenue.
- The private digital delivery bucket contains ten private toolkit files; digital products remain unpublished. The Store no longer links paid product cards directly to the public GitHub source folder.

Audit findings and limitations:
- GitHub Pages deployment succeeded. The two custom GitHub Actions source-validation and health-check jobs fail before executing any steps: job details show runner ID 0, blank runner name and empty steps. This is an account/runner provisioning issue, not a passed validation. See [runner diagnostic](GITHUB_ACTIONS_RUNNER_DIAGNOSTIC.md) and [GitHub Actions settings](https://github.com/odorhenry002/velora-intelligence-site/settings/actions).
- Supabase security advisors report eight private commerce tables with RLS and no policies (service-role-only design), one warning for authenticated execution of `public.create_organization(text)` as SECURITY DEFINER, and leaked-password protection disabled. The create-organization function must be reviewed before changing privileges; the project owner should enable leaked-password protection.
- Performance advisors report 342 unused-index notices. Do not bulk-drop indexes on a new workload; inspect query plans and real usage first.
- Health advisors returned no lints at this snapshot. This does not certify production readiness.
- The worker prepares internal drafts and quality checks; it does not automatically submit applications, bids, emails, contracts, payments or signatures. End-to-end customer payment, delivery and acceptance must be tested before claiming fully automated revenue.

See the [Master Execution Log](docs/VELORA_EXECUTION_LOG.md) for the complete product scope, current metrics, project history, targets, blockers and prioritized backlog.
