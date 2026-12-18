# Velora Intelligence

**AI-powered Operating System for Global Commerce.**

Velora is a multi-sector commerce, procurement, sourcing, opportunity intelligence, logistics and service-delivery platform. This repository contains the public GitHub Pages website and its connected Supabase Edge Function source.

## Global opportunity collection standard

The [Global Opportunity Collection Policy](docs/GLOBAL_OPPORTUNITY_COLLECTION_POLICY.md) is the release standard for all countries and sectors. Freelance and independent-contractor opportunities are first-class records, alongside tenders, grants, consulting, remote contracts, supplier registrations, partnerships and commission-based deals. Every record must preserve source evidence, deadline/submission route, eligibility/qualification, published value, partnership route, verification status and next action; unknown fields must be explicitly marked unknown rather than invented.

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
- Geographic source coverage registry: ISO 3166-1 alpha-2 country coverage, language tags, reuse-rights review, permitted data fields, refresh intervals and rate-limit policies. Existing sources default to `unspecified` / `unreviewed` until evidenced; this does not claim worldwide source coverage.
- Global country and sector coverage workspace: 249 ISO 3166-1 country/territory reference entries linked to the 17 existing sector engines. Coverage is tracked per workspace × sector × country, with evidence, source counts, opportunity counts, restrictions and explicit `not_assessed` defaults. This is a coverage register, not a claim that every location has live source integrations.
- Supplier evidence capture, review and sourcing-lead promotion.
- Real-estate and aviation asset/transaction workspaces.
- Public opportunity importers for TED, Grants.gov, World Bank Finances One, FreeTender global tender feed, Taraba State OCDS 2026 procurement releases, Kaduna State KADPPA OC4IDS infrastructure projects, USTDA, eight remote-work/freelance public feed endpoints (Remote OK, Jobicy, Arbeitnow, Himalayas, We Work Remotely, WordPress Jobs, and Hacker News hiring/freelance via HNRSS) and Taraba/Kaduna Nigerian open-contracting data.
- Authenticated task queue, approval gates, retry/cancel controls and AI task worker.
- Portfolio draft, client delivery, acceptance and feedback records.
- Paystack checkout, transaction verification and raw-byte webhook signature verification functions.
- Audit events, tenant-scoped records and Row Level Security.

## Honest operating status

Latest direct verification: 18 December 2026. See the [Velora Verification Register](docs/VELORA_VERIFICATION_REGISTER.md), [Platform Audit](docs/VELORA_AUDIT_2026-12-18.md), [Source Coverage Review](docs/VELORA_SOURCE_COVERAGE_REVIEW_2026-12-18.md), [Commercial Pipeline](docs/VELORA_COMMERCIAL_PIPELINE_2026-12-18.md), [Supplier Due Diligence](docs/VELORA_SUPPLIER_DUE_DILIGENCE_2026-12-18.md), [Founder Approval Queue](docs/FOUNDER_APPROVAL_QUEUE.md), [Payment Verification](docs/PAYSTACK_PAYMENT_VERIFICATION_2026-12-18.md), and [Security Review](docs/SECURITY_REVIEW_2026-12-18.md). Worker v26 is deployed with deterministic individual-consultant classification and an Evidence/Assumptions fallback; its source is mirrored in the repository. One exhausted classification-failure task has been requeued for verification.

- The main sector inventory contains **8,932 records across 17 sectors**.
- **3,138 records are source-verified**: 3,128 World Bank notice IDs/titles confirmed against the official dataset API and 10 USTDA publisher pages with matching titles. **5,794 records remain unverified.** Provenance does not prove open status or bidder eligibility.
- The source registry contains **65 entries**: **43 healthy**, **12 degraded**, and **10 requiring credentials/licensing or appname approval**. All **36 previously untested sources** received a reachability review; 16 sources remain enabled and healthy. The two AfDB RSS feeds remain blocked (HTTP 403); official manual alternatives are documented. No paid feed or credential was enabled.
- The source-run ledger contains **649 runs**: **602 succeeded, 2 partial, 45 failed**. Recent Grants.gov, World Bank, Remote Work, KADPPA, Taraba OCDS, TED and USTDA runs succeeded; historical failures remain in the audit ledger.
- There are **12 active scheduled jobs** and **45 active Edge Functions**.
- The automation queue contains **312 tasks**: **272 completed, 17 queued, 23 cancelled and 0 failed** at the latest query. Worker v26 adds deterministic classification for Individual Consultant Selection notices and a source-grounded Evidence/Assumptions fallback. The previously exhausted Grants/Training Coordinator task was reprocessed successfully in one attempt: the output now correctly classifies the Individual Consultant Selection as individual work, includes Evidence/Assumptions, and preserves source_verified: true and eligibility_verified: false. Its factual accuracy and eligibility still require human review. Internal automation does not authorize external bids, contracts, purchases or payments.

