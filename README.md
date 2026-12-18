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

Latest direct verification: 18 December 2026, after the v25 worker deployment. See the [Velora Verification Register](docs/VELORA_VERIFICATION_REGISTER.md) and [18 December Platform Audit](docs/VELORA_AUDIT_2026-12-18.md) for the built/working/verified/needs-building matrix and release gates. The opportunity-screening queue excludes expired notices, and the AI worker is now v25.

- The main sector inventory contains **8,732 records across 17 sectors**.
- **3,138 records are source-verified**: 3,128 World Bank notice IDs/titles confirmed against the official dataset API and 10 USTDA publisher pages with matching titles. **5,594 records remain unverified.** Provenance does not prove open status or bidder eligibility.
- The source registry contains **63 sources**: **16 enabled/healthy**, **9 auth-required**, **36 not tested**, and **2 degraded**. Both degraded AfDB RSS endpoints returned HTTP 403 and remain disabled. SAM.gov requires an API key.
- The source-run ledger contains **631 runs**: **584 succeeded, 2 partial, 45 failed**.
- There are **12 active scheduled jobs** and **45 active Edge Functions**.
- The automation queue contains **292 tasks**: **251 completed, 16 queued, 23 cancelled and 2 failed**. The 23 cancelled tasks had already-expired deadlines and were logged. The active queue now excludes expired notices. Internal automation is auto-approved; external bids, contracts, purchases and payments remain approval-gated.
- Grants.gov detail enrichment has repaired its boot error and enriched **150 records**, with **982 remaining**. Detail enrichment is not eligibility verification.
- All **44 configured website URLs** return HTTP 200 from an independent Supabase server check. However, cache-busted responses show that the last published HTML is behind the current `main` branch; the latest prospect-CRM navigation changes are committed but not yet deployed.
- The commercial pipeline now has **1 verified public-source buyer prospect and 1 internal follow-up**, with **0 deals and 0 revenue-ledger entries**. The prospect is the Federal Ministry of Education (FME) – IDEAS Project; no external contact has been made. Store records show **7 pending orders worth ₦175,000 and 0 paid orders**; pending value is not revenue.
- Paystack Live Mode is reported active by the owner, but a genuine customer payment-to-fulfilment cycle has not yet been verified.
- The $1B ambition and 1M searches/second are stretch goals, not present capabilities. External sources publish on their own schedules and enforce their own access limits.

## Secure digital product delivery

A private `velora-digital-products` Storage bucket is configured with owner-only upload/read/update/delete policies. The `store-digital-delivery` Edge Function provisions the bundled toolkit files and issues 10-minute signed download links only for the signed-in customer’s Paystack-verified paid digital orders. The owner-only Revenue & Delivery Control page has a provisioning action; products remain unpublished until their listings are approved. Customers use [My Downloads](my-downloads.html). See [storage policies](backend/supabase/create_private_digital_products_bucket.sql).

## Weekend revenue operations

Use the [Weekend Revenue Launch Runbook](WEEKEND_REVENUE_LAUNCH.md) for the current published service offers, enquiry qualification, scope approval, Paystack verification and delivery workflow.

## Secure setup and launch

Follow [SECRETS_AND_LAUNCH.md](SECRETS_AND_LAUNCH.md) before enabling scheduled execution or payment processing. The Vault-backed schedule definitions are in [backend/supabase/activate-scheduler.sql](backend/supabase/activate-scheduler.sql).

## Quality checks

GitHub Actions is configured for static HTML, inline JavaScript, secret-literal and published-page checks. The separate source-validation workflow currently fails before executing any steps because GitHub does not assign a runner; this is not a completed validation result.

The last successful Pages deployment is run [50126681057](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50126681057), publishing commit `e598b4c3`. All 44 configured URLs currently return HTTP 200, but cache-busted response bodies show the deployed HTML is behind `main`; the latest CRM navigation changes are not yet published. No newer Pages dynamic deployment run is recorded.

The redundant custom `.github/workflows/static.yml` deploy workflow was removed. The Pages dynamic workflow has not run since commit `e598b4c3`. A fresh Pages build is required; see the [Verification Register](docs/VELORA_VERIFICATION_REGISTER.md) for the evidence and owner action.

Run the local validator with Node 20 or later:

```bash
node tools/validate-site.mjs
```

## Deployment

The public frontend is served through GitHub Pages. The last successful build is run `50126681057` for commit `e598b4c3`. All 44 configured URLs return HTTP 200, but the currently served HTML is behind `main`; latest static navigation changes remain pending a fresh Pages build. Supabase Edge Functions are deployed separately to project `gecptrxvdjwdtlktmmry`.

Never commit service-role/secret API keys, SAM.gov credentials, Gemini credentials, Paystack secrets, webhook secrets, passwords or customer data.

## Current verification and operating record

Use the [Velora Verification Register](docs/VELORA_VERIFICATION_REGISTER.md) for the latest evidence-based status. Use the [Master Execution Log](docs/VELORA_EXECUTION_LOG.md) for dated implementation history, decisions, metrics, approvals and outstanding work.
