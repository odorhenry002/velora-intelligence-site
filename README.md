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

The shared sector ingestion pipeline contains 8,421 records across all 17 sectors; zero are marked source-verified or eligibility-verified. The source registry contains 62 entries, with 16 enabled/healthy. On 17 December 2026, Velora connected two Nigerian public datasets: Taraba State's 2026 OCDS release package (388 releases examined; 209 new records inserted) and Kaduna State KADPPA's paginated OC4IDS API (all 1,769 infrastructure projects imported). Taraba publishes under ODC PDDL 1.0; KADPPA records are project intelligence, not automatically open tenders. The Taraba dataset includes tender, award and contract stages; Kaduna includes active, planning, delayed and completed infrastructure projects. These records must not be presented as live bids without checking their stage/status and the original authority. FreeTender's public JSON Feed was connected on 17 December 2026: the first scheduled-style import examined 200 current-feed items and inserted 200 new tender candidates; the importer now runs every 30 minutes. FreeTender is an aggregator, not the issuing authority, and its open dataset terms require CC BY 4.0 attribution; every notice must still be checked at the original buyer/authority. Source-run history contains 278 successful, 2 partial and 42 failed attempts. Grants.gov returned 1,329 posted/forecasted notices in its first public API search. The detail worker has enriched 150 records with official synopsis/forecast evidence; 75 now have parsed source deadlines and 72 have award-value evidence. None are marked source-verified or eligibility-verified. The World Bank importer has been repaired to page through the newest 12,000 rows; its latest run fetched 12,000, identified 3,128 non-award notice candidates and inserted 2,876. The stored World Bank inventory has 3,961 records, including 966 with publication dates in the last 30 days and 553 with future deadlines. Historical notices remain retained and are not treated as current. The importer runs hourly. All records remain leads until the original notice, status, deadline and applicant/bidder eligibility are checked. Active source results are not guaranteed jobs, awards, or income. Full multilingual discovery and translation remain on the roadmap. All 17 sector taxonomies are now represented in the opportunity inventory through source-based classification; some sectors still have only a small number of records. The live 17-sector status view is available from the Global Command Dashboard.

The repository contains free preview guides and editable CSV examples under [digital-products](digital-products/README.md). The private digital delivery bucket has been provisioned, but the digital products are unpublished until genuinely differentiated paid editions are uploaded privately; public previews remain separate. The Store continues to offer service packages with scope confirmed before work begins. Paystack Live Mode is active according to the owner, and the live configuration is preserved. Server-side verification, webhooks, owner reconciliation and fulfilment controls are part of the commerce workflow. See the [2027 roadmap](docs/VELORA_2027_ROADMAP.md) and [master blueprint](docs/VELORA_MASTER_PLATFORM_BLUEPRINT.md) for the architecture and implementation backlog.

The opportunity review generator now backfills the oldest unreviewed source-linked records across the full inventory, without CV, country, language or capability matching. It enqueues five internal evidence-triage tasks every 15 minutes with idempotency protection. The AI task worker runs every five minutes and its scheduled batch size has been raised from one to two; it drafts and quality-checks internal work from supplied evidence and does not browse the public web. At the latest check, 6,116 source records still awaited AI triage, 29 triage tasks were queued and 8 had completed. This is a multi-day backlog, not completed work. The platform does not automatically submit tenders, job applications, funding applications, messages, contracts, payments or signatures. Human authorization is required for external commitments and regulated decisions.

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


## Operational audit — 17 December 2026

Latest verified maintenance:
- GitHub Pages deployment succeeded for commit `b02d8033055f4ee0323e8e5cbab34b5fe0c194c4`.
- Paystack transaction verifier is active at Edge Function v12. It only marks an order paid after Paystack confirms a matching successful **live** transaction, including reference, amount and currency.
- Paystack webhook is active at v12 and now also rejects test-domain transactions before changing an order to paid.
- Universal task worker is active at v19. Its output quality gate now accepts both Markdown section headings and labelled sections, avoiding false failures on otherwise well-structured drafts.
- Five source-opportunity triage tasks that had failed solely on the old heading-format check were requeued after the worker fix. Their completion and artifact downloads still require runtime confirmation.

Audit findings and limitations:
- The static-source validation workflow has repeatedly failed before its first step; GitHub reports `runner_id: 0` and no executed steps. This is a runner-allocation failure, not a successful source-validation result. The Pages build/deploy workflow is succeeding separately.
- All 112 tables in the exposed `public` schema have RLS enabled. Eight `private.commerce_*` tables have RLS enabled, no policies, and no direct `anon` or `authenticated` table privileges; they remain service-role-only by design.
- The `create_organization(text)` SECURITY DEFINER function is executable by authenticated users only, checks `auth.uid()`, validates the workspace name, and uses an empty search path. Review it before changing its security mode.
- Supabase Auth leaked-password protection is currently disabled and should be enabled in the Supabase Auth security settings by the project owner.
- Performance advisors report unindexed foreign keys, overlapping permissive read policies and one duplicate index. Hundreds of unused-index notices are not grounds for automatic deletion while workloads are still new; review query plans and real usage before changing indexes.
- The internal AI worker creates drafts from queued tasks; successful cron invocation does not prove a task completed, that a result was stored, or that a signed-in user downloaded it. Do not represent imported opportunity records as independently verified.

This audit does not certify the platform as production-complete. Live payment, task-artifact, tenant-isolation and end-to-end customer workflows still need controlled runtime tests.
