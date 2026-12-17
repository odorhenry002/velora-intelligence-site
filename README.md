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

Latest direct verification: 17 December 2026, approximately 21:10 WAT. See the [Velora Verification Register](docs/VELORA_VERIFICATION_REGISTER.md) for the complete built/working/verified/needs-building matrix.

- The main sector inventory contains **8,479 records across 17 sectors**; the per-sector counts reconcile exactly.
- The source registry contains **63 sources**: **16 enabled/healthy**, **9 auth-required**, **36 not tested**, and **2 degraded**. Both degraded entries are AfDB RSS endpoints that returned HTTP 403 from Supabase; they remain disabled. SAM.gov remains blocked until an API key is configured.
- The source-run ledger contains **395 runs**: **349 succeeded, 2 partial, 44 failed**.
- There are **12 active scheduled jobs** and **45 active Edge Functions**. The recurring jobs have recent successful executions, but this does not certify every source record.
- The automation queue contains **152 tasks**: **110 completed, 41 queued, 1 running**. All 152 are marked auto-approved for internal automation; this does not authorize external submissions, contracts or payments.
- **3,138 of 8,479 sector opportunity records are source-verified.** This includes 3,128 World Bank notice IDs/titles confirmed against the official dataset API and 10 USTDA publisher pages with matching titles. Provenance does not prove open status or eligibility; the sector verifier continues every 15 minutes in batches of 10.
- Grants.gov detail enrichment was repaired and tested: three runs enriched 150 records with zero errors; 982 remain. This is detail enrichment, not source or eligibility verification.
- The commercial pipeline has **0 deals, 0 prospects and 0 revenue-ledger entries**. Store records show **7 pending orders worth ₦175,000 and 0 paid orders**; pending value is not revenue.
- Paystack Live Mode is reported active by the owner, but a genuine customer payment-to-fulfilment cycle has not yet been verified.
- The $1B ambition and 1M searches/second are stretch goals, not present capabilities. External sources publish on their own schedules and enforce their own access limits.

## Secure digital product delivery

A private `velora-digital-products` Storage bucket is configured with owner-only upload/read/update/delete policies. The `store-digital-delivery` Edge Function provisions the bundled toolkit files and issues 10-minute signed download links only for the signed-in customer’s Paystack-verified paid digital orders. The owner-only Revenue & Delivery Control page has a provisioning action; products remain unpublished until their listings are approved. Customers use [My Downloads](my-downloads.html). See [storage policies](backend/supabase/create_private_digital_products_bucket.sql).

## Weekend revenue operations

Use the [Weekend Revenue Launch Runbook](WEEKEND_REVENUE_LAUNCH.md) for the current published service offers, enquiry qualification, scope approval, Paystack verification and delivery workflow.

## Secure setup and launch

Follow [SECRETS_AND_LAUNCH.md](SECRETS_AND_LAUNCH.md) before enabling scheduled execution or payment processing. The Vault-backed schedule definitions are in [backend/supabase/activate-scheduler.sql](backend/supabase/activate-scheduler.sql).

## Quality checks

GitHub Actions is configured for:
- Static HTML checks for duplicate IDs and missing local links.
- Inline JavaScript syntax validation.
- Obvious secret-literal scanning.
- Scheduled/manual HTTP availability checks for published workspaces.

The public site uses GitHub Pages' generated branch-deployment workflow. Its latest successful build is run [50126681057](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50126681057), commit `e598b4c3`. The changes after that build are workflow/backend-only; no HTML or static assets changed. The redundant custom Pages Actions workflow was removed. The separate source-validation workflow still fails before executing any steps because GitHub does not assign a runner; this is not a passed validation. See [GITHUB_ACTIONS_RUNNER_DIAGNOSTIC.md](GITHUB_ACTIONS_RUNNER_DIAGNOSTIC.md) and the [Verification Register](docs/VELORA_VERIFICATION_REGISTER.md).

Run locally with Node 20 or later:

```bash
node tools/validate-site.mjs
```

## Deployment

The public frontend is published through GitHub Pages' branch-based deployment from `main`. The latest successful generated Pages build is run `50126681057`; the later repository commits changed only workflow/backend files, not the published HTML assets. Supabase Edge Functions are deployed separately to project `gecptrxvdjwdtlktmmry`. Never commit service-role/secret API keys, Gemini credentials, Paystack secrets, webhook secrets, passwords or customer data.

## Current verification and operating record

Use the [Velora Verification Register](docs/VELORA_VERIFICATION_REGISTER.md) for the latest evidence-based status. Use the [Master Execution Log](docs/VELORA_EXECUTION_LOG.md) for dated implementation history, decisions, metrics, approvals and outstanding work.
