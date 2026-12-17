# Velora Intelligence

**AI-powered Operating System for Global Commerce.**

Velora is a multi-sector commerce, procurement, sourcing, opportunity intelligence, logistics and service-delivery platform. This repository contains the public GitHub Pages website and its connected Supabase Edge Function source.

## 2027 execution roadmap

The [Velora 2027 Global Commerce Operating System Roadmap](docs/VELORA_2027_ROADMAP.md) defines the commercial strategy, global multilingual discovery architecture, revenue engines, phased execution, search-scale benchmarks, operating metrics and current verified baseline. The $1B ambition and 1M queries/second are stretch goals, not current performance claims or guaranteed outcomes.

## Master platform specification

The [Velora Master Platform Blueprint](docs/VELORA_MASTER_PLATFORM_BLUEPRINT.md) is the canonical specification for the 17 sector engines, shared operating lifecycle, integration targets, architecture, existing assets, corrections and acceptance gates.

## Live workspaces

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
- Public opportunity importers for TED, World Bank, USTDA, remote-work feeds and Kaduna open-contracting data.
- Authenticated task queue, approval gates, retry/cancel controls and AI task worker.
- Portfolio draft, client delivery, acceptance and feedback records.
- Paystack checkout and transaction verification functions.
- Audit events, tenant-scoped records and Row Level Security.

## Honest operating status

Deployment of source code and Edge Functions is not proof of end-to-end operation. The 17 December 2026 audit confirmed six active Velora cron jobs (four discovery jobs every 15 minutes, a task worker every five minutes and weekly history cleanup), with the scheduler secret present in Supabase Vault.

The sector ingestion pipeline contained 1,541 records (707 marked new), 33 source-registry entries and 174 source-run records. TED, World Bank and USTDA have successful ingestion history. The remote-work connector had a recurring audit-trigger permission fault; a least-privilege INSERT grant for service_role was applied while RLS remained enabled, and a manual post-fix run returned HTTP 200, examined 289 feed items, normalized 271 recent unique records and inserted 101 new records. These are unverified leads, not guaranteed jobs or eligible offers. TED and World Bank importers now preserve localized source values rather than selecting only English language keys; full language detection and translation are still on the roadmap. The separate legacy public.opportunities table contains 14 mixed saved prospects, job records and a connection-test record.

The repository now contains free preview guides and editable CSV examples under [digital-products](digital-products/README.md). These are public resources, not paid download entitlements. The three draft digital products have been unpublished until private file delivery and customer entitlement are implemented. The Store continues to offer the three published research/procurement service packages; scope and delivery dates must be agreed before work begins. A fresh 17 December database check found seven pending orders totalling ₦175,000, zero paid orders, zero store receipt entries and zero fulfilment records. Pending orders are not revenue; no successful end-to-end payment was evidenced. The homepage now directs visitors to the Store. The next priorities are payment/webhook reconciliation, manual fulfilment controls, refund handling, customer support, connector alerting, data-quality review and multilingual/global source expansion. See the [2027 roadmap](docs/VELORA_2027_ROADMAP.md) for the detailed baseline and backlog.

The platform does not automatically submit tenders, job applications, funding applications, messages, contracts, payments or signatures. Human authorization is required for external commitments and regulated decisions.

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

