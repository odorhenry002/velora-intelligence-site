# Velora 2027 Global Commerce Operating System Roadmap

**Product ambition:** Build Velora into an AI-powered operating system for global commerce: discover demand and supply, verify counterparties and opportunities, coordinate transactions, and earn recurring revenue from software and completed commercial activity.

**Planning horizon:** 2027  
**Owner:** Velora Intelligence  
**Status:** Execution roadmap — baseline must be re-measured as systems are verified.

> The $1 billion ambition and one-million-searches-per-second ambition are stretch goals, not forecasts or guaranteed outcomes. They are not current platform capabilities. Valuation, annual revenue, gross merchandise value (GMV), and search throughput are different measures and must never be reported as interchangeable.

## 1. North-star outcomes

### Commercial outcomes
1. Become useful to real buyers, sellers, suppliers, service providers, funders, logistics operators and institutions.
2. Convert verified demand into qualified introductions, RFQs, quotes, proposals, contracts and fulfilled transactions.
3. Build diversified revenue: SaaS subscriptions, enterprise licences, transaction/marketplace fees, research and data products, API access, logistics coordination, and partner/referral revenue where legally permitted.
4. Track collected revenue, refunds, chargebacks, fulfilment cost, gross margin, customer retention and repeat transaction rate. Do not count pending orders, unaccepted proposals, GMV or funding applications as revenue.
5. **No fixed daily revenue ceiling or artificial deal-size cap.** Pursue repeatable, profitable work and legitimate commercial opportunities of any size, including high-value contracts and six-figure deals where the scope, counterparties, authority, financing, delivery capacity and legal requirements can be verified. Report actual collected revenue, refunds, fees, fulfilment costs, taxes and net revenue separately; do not mistake pipeline value or an unsigned deal for income.

### Product outcomes
- Search across countries, sectors, languages and opportunity classes without using the founder's CV or profile to limit global discovery.
- Preserve original-language source titles and links; provide translated summaries and normalized fields where practical.
- Maintain evidence, source provenance, timestamps, deadline, geography, currency, eligibility, counterparty and confidence data.
- Deduplicate records and distinguish new, updated, expired, withdrawn, unverified and confirmed records.
- Require human approval for external applications, bids, outreach, purchases, contracts, payments and other commitments.

### Scale outcomes
- Scale measured search throughput in stages: 10, 100, 1,000, 10,000, 100,000 and only then 1,000,000 queries/second.
- Publish throughput only with benchmark conditions: query mix, index size, hardware, cache state, p50/p95/p99 latency, error rate, availability and cost per thousand queries.
- Distinguish internal index queries from source polling, user searches, qualified matches and delivered results. Velora cannot force third-party websites or APIs to publish new data every second.

## 2. Revenue architecture

| Revenue engine | What customers pay for | Primary proof required |
|---|---|---|
| Procurement and supplier marketplace | Qualified RFQs, supplier discovery, sourcing workflows and transaction services | Buyer demand, supplier verification, completed orders |
| Enterprise SaaS | Multi-user procurement, vendor, opportunity, workflow and compliance workspaces | Active paid tenants, retention, usage |
| Logistics and trade coordination | Freight discovery, shipment visibility, documentation and partner coordination | Reliable partners, completed shipments, service margin |
| Commercial intelligence | Verified market, tender, pricing and counterparty research | Source quality, accuracy, renewal |
| API and data products | Programmatic access to permitted, licensed and normalized data | Stable API, clear rights, usage-based billing |
| Professional services | Research, sourcing, proposals and implementation | Delivered scope, customer acceptance, positive margin |
| Financial and risk partnerships | Introductions or embedded services through licensed providers | Regulatory review, partner agreements, suitability and controls |

Do not launch lending, insurance, custody, escrow, payments or regulated financial products as if Velora were licensed to provide them. Use appropriately licensed partners and obtain legal/regulatory review before offering regulated services.

## 3. Platform architecture

1. **Source registry and connector layer:** official APIs, open-data portals, partner feeds, webhooks and permitted crawling. Store source owner, licence/terms, geography, languages, refresh policy, rate limits and health.
2. **Ingestion and event pipeline:** scheduled and event-driven jobs, durable queue, retries, dead-letter handling, idempotency and per-source rate limits.
3. **Normalization and language layer:** language detection, original text preservation, translation, entity extraction, currency/date/units normalization and schema validation.
4. **Trust and verification layer:** provenance, duplicate detection, stale/expired status, domain and counterparty checks, risk flags and human review.
5. **Search and matching layer:** relational source of truth plus search index, faceted filters, multilingual retrieval, semantic/vector retrieval where justified, ranking and buyer/supplier matching.
6. **Workflow and transaction layer:** RFQ, quote, proposal, deal room, approval, order, payment status, delivery evidence, dispute and audit trail.
7. **Revenue and analytics layer:** subscription entitlements, invoices, transaction fees, refunds, reconciliation, cohort retention and unit economics.
8. **Security and operations:** tenant isolation, least privilege, RLS, audit logs, secret management, backups, observability, incident response and disaster recovery.

Use the current Supabase/Postgres foundation while validating actual bottlenecks. Introduce distributed queues, dedicated search clusters, regional infrastructure and additional databases only when load tests and product needs justify the cost. Do not pre-buy infrastructure for an unproven traffic target.

## 4. 2027 execution phases

### Phase 0 — Baseline and reliability (first 30 days)
- Reconcile README, UI claims, database state, scheduled jobs, Edge Function logs and actual imported records.
- Verify each connector end-to-end: scheduled trigger → source response → parsing → deduplication → database insert/update → user-visible result.
- Build source registry entries with language, country coverage, rights, rate limits, last success and next run.
- Add a durable ingestion-run record for every connector attempt, including zero-result and failed runs.
- Fix stale status labels and distinguish scheduler HTTP dispatch success from successful source ingestion.
- Complete Paystack payment verification and webhook reconciliation tests without charging a real customer; implement secure paid digital delivery before advertising automatic fulfilment.
- Add automated smoke tests, health checks, error alerts and an operational dashboard.

**Exit criteria:** repeatable, observable source ingestion; no false live/verified claims; payment and fulfilment test evidence; security review of exposed tables and functions.

### Phase 1 — Revenue proof (days 31–90)
- Choose one narrow initial commercial workflow while keeping global discovery broad: buyer need → qualified supplier shortlist → RFQ → quote → approved introduction/order.
- Recruit a small number of design partners and obtain explicit permission to use their requirements and data.
- Verify supplier identity, capability, geography, certifications and references before presenting a supplier as verified.
- Launch paid research/sourcing and SaaS tiers with clear scope, turnaround, refunds and service terms.
- Add customer onboarding, CRM follow-up, support and measurable delivery acceptance.
- Track first paying customers, repeat usage, conversion, margin and collection time.

**Exit criteria:** real paid customer value, repeatable fulfilment, positive contribution margin on at least one offer, and no reliance on fabricated listings or unapproved outreach.

### Phase 2 — Multi-country and multilingual expansion (Q2 2027)
- Expand official and licensed source connectors by country and sector.
- Store original-language content and translated normalized summaries; validate translations for legal, financial and procurement terms.
- Add country-specific eligibility, tax, currency, date, sanctions and trade-compliance metadata.
- Add supplier onboarding, buyer RFQs, quote comparison, deal rooms and auditable approvals.
- Add enterprise roles, tenant administration, SSO/MFA roadmap, API keys and usage metering.
- Establish commercial/logistics partnerships only after due diligence and signed agreements.

**Exit criteria:** demonstrated source coverage in multiple regions and languages; measurable connector reliability; paying customers outside the first market.

### Phase 3 — Transaction and enterprise scale (Q3 2027)
- Expand search infrastructure based on measured query volume and latency.
- Add queue partitioning, back-pressure, retry budgets, caching, index lifecycle management and regional failover where required.
- Add enterprise procurement integrations and governed API access.
- Add logistics milestones, proof of delivery, reconciliation and dispute workflows.
- Integrate licensed financial, insurance and trade-finance partners only after regulatory and legal review.
- Commission penetration testing, privacy review, disaster-recovery exercise and independent controls assessment.

**Exit criteria:** documented service levels, tested recovery, predictable unit economics and repeatable enterprise deployment.

### Phase 4 — Global expansion and capital readiness (Q4 2027)
- Expand regions and sectors based on demand, source rights and unit economics.
- Benchmark at progressively higher traffic tiers; publish independently reproducible performance results.
- Strengthen governance, financial reporting, security controls, data licensing and customer references.
- Prepare an investor data room with audited metrics, customer contracts, retention, gross margin, pipeline quality and risk disclosures.
- Consider strategic capital only when the business has evidence of product-market fit and a credible use of funds.

**Exit criteria:** defensible customer value, scalable economics, trusted data operations and evidence-backed expansion plan.

## 5. Search and delivery performance ladder

| Stage | Target | Gate before moving up |
|---|---:|---|
| 1 | 10 queries/second | Correct results, basic monitoring |
| 2 | 100 queries/second | Stable p95 latency and error budget |
| 3 | 1,000 queries/second | Load test, cost baseline, cache strategy |
| 4 | 10,000 queries/second | Distributed index, queue isolation, capacity plan |
| 5 | 100,000 queries/second | Multi-region design, resilience and cost controls |
| 6 | 1,000,000 queries/second | Independent benchmark, sustained test, documented economics |

One million queries per second is not the same as one million fresh external-source scans per second. External refresh frequency is governed by each provider's publication cadence, API limits, licensing and access rules. Search result delivery also requires a clear definition: raw matches, deduplicated records, qualified matches or actionable opportunities.

## 6. Operating metrics

**Discovery:** source coverage by country/language/sector; connector success rate; records ingested; duplicate rate; stale/expired rate; source-to-index delay; evidence completeness.

**Search:** queries/second; p50/p95/p99 latency; error rate; zero-result rate; relevance/precision; cost per 1,000 queries.

**Commercial:** qualified leads; RFQs; quotes; conversion; completed transactions; GMV; recognized revenue; gross margin; CAC; payback; retention; repeat purchases; refunds and disputes.

**Trust:** verified-counterparty rate; provenance completeness; false-positive rate; abuse reports; privacy incidents; policy exceptions.

## 7. Current baseline — rechecked 17 December 2026

The following are live database/repository observations, not marketing claims:

- The repository contains the sector workspaces, Global Command Dashboard, global discovery/orchestration, supplier sourcing and evidence, counterparty trust, deal intelligence, applications/funding, store, payment and fulfilment modules. The new [Master Platform Blueprint](VELORA_MASTER_PLATFORM_BLUEPRINT.md) defines the canonical 17-sector system.
- A tenant-scoped public.sector_catalog has been created and seeded with all 17 sectors. The public.sector_operating_status view is security-invoker and supplies the command dashboard with per-sector opportunity counts, source counts, run evidence and latest success time.
- The Global Command Dashboard now displays all 17 sector workspaces and their live source-readiness state. All 17 sector workspace links were checked against the repository tree.
- public.sector_opportunities contains 1,545 records across 15 of the 17 sectors at this check. Hospitality and manufacturing currently have no records in that shared pipeline. The query returned zero records marked source_verified. These are imported/normalized leads, not independently verified commercial opportunities.
- public.sector_source_registry now contains 51 source entries covering all 17 sectors. Eight are enabled and marked healthy: five remote-work feeds and three procurement/development sources. The other 43 are registered but disabled/not tested or awaiting authorization; registration is a source plan, not a live integration.
- public.sector_source_runs contains 197 attempts: 162 succeeded and 35 failed. By importer: TED 46 successful / 1 failed (288 cumulative inserts); World Bank 49 successful (833 inserts); USTDA 48 successful / 1 failed (10 inserts); remote-work 19 successful / 33 failed (413 cumulative inserts). The successful runs show the currently enabled importers are executing; they do not make every resulting lead verified or eligible. Only professional services and public sector currently have successful-run evidence in the 17-sector status view.
- The remote-work connector's recurring audit-trigger permission fault was repaired with a least-privilege INSERT grant for service_role while RLS remained enabled. Recent runs have continued to succeed. TED and World Bank preserve localized source values, but full translation and worldwide sector coverage remain unfinished.
- The active source-run records use source names rather than source_registry_id foreign keys for the existing importers. The sector status view therefore joins by tenant and exact source name, and uses distinct source/run counts to avoid join multiplication.
- The AI worker cron is active every five minutes, but the automation_jobs queue was empty at this check. The worker generates and quality-checks internal drafts from supplied instructions/input only; it has no external browsing and does not perform third-party actions. Automatic task generation and sector-specific data adapters are still required for sustained AI operations.
- The owner confirms Paystack Live Mode is active and transactions are visible in the live merchant account. Preserve this configuration. Paystack verify and webhook functions are deployed at version 11; store-admin-ops is version 6 and has owner-only transaction reconciliation that checks provider status, amount and currency before changing an order or unlocking fulfilment. No test or live charge was initiated during this audit.
- The private velora-digital-products Storage bucket contains 10 provisioned files across three product folders. The three digital products are currently unpublished because the original editions also exist in the public GitHub repository/history; genuinely differentiated paid editions must be created and uploaded privately before relisting.
- Commercial and third-party platform connections must be reported by actual authorization and successful API runs. A provider link or integration plan is not a live API connection.

## 8. Immediate implementation backlog

The canonical 17-sector scope, workflows, integration map and acceptance gates now live in [Velora Master Platform Blueprint](VELORA_MASTER_PLATFORM_BLUEPRINT.md). The live database has a tenant-scoped sector catalog and a status view consumed by the Global Command Dashboard. Existing importer run records use source names rather than registry foreign keys, so the status view joins by tenant and source name.

1. **P0 — Connector observability:** scheduled source-run history is present; improve alerting and ensure every connector failure exposes structured diagnostics. The remote-work audit-trigger permission fault has been fixed and a manual run verified.
2. **P0 — Source registry:** 51 entries now cover all 17 sectors; only 8 are enabled/healthy. Validate each disabled source, implement its source-specific importer, document rights/coverage/rate limits and only enable it after an end-to-end ingestion test.
3. **P0 — Data quality:** inspect the 14 opportunity rows; label test/sample/stale records and separate raw leads from verified opportunities without deleting user data.
4. **P0 — Payment and delivery:** preserve the working Paystack Live Mode configuration; verify webhook/reconciliation and fulfilment end-to-end without initiating a charge; implement refund/reversal and dispute handling. Keep the digital products unpublished until differentiated paid editions are privately stored and reviewed.
5. **P1 — Multilingual coverage:** remove default single-country assumptions where global search is intended; preserve source language and add translation/locale metadata.
6. **P1 — Unified search:** define canonical opportunity schema and deduplicate across sector tables and the global opportunity pipeline.
7. **P1 — Commercial conversion:** connect buyer demand, supplier verification, RFQ, quotes, CRM and revenue ledger with auditability.
8. **P2 — Scale engineering:** load-test, measure and scale infrastructure in stages; no million-QPS claim until independently measured.

## 9. Safety, legal and execution rules

- Search all countries, sectors, languages and opportunity classes; do not narrow global discovery to the founder's CV, education, language, location or experience.
- Preserve source links and distinguish source statements from Velora analysis or estimates.
- Respect website terms, API licences, robots/access restrictions, rate limits, privacy law, sanctions and local procurement rules.
- Never invent opportunities, suppliers, buyers, qualifications, prices, deadlines, source evidence or performance figures.
- **Autonomy default:** AI executes routine, authorized workflows end-to-end through authenticated connectors. Human review is an exception, not a default queue state.
- Permit routine external messages, RFQs, quote collection, approved publishing, scheduling, order updates and logistics coordination when tenant policy, templates, rate limits and connector scopes authorize them.
- Require a human only for legally binding signatures, identity/biometric proof where required, sworn attestations, regulated approvals reserved to licensed persons, physical-world actions, and exceptions outside the authorized mandate.
- Enforce pre-authorized transaction limits, least-privilege scopes, fraud/sanctions/safety/privacy escalation, idempotency, audit receipts and rollback/compensation. Never allow uncapped transfers, autonomous borrowing or investment allocation.
- Never expose secret keys, service-role credentials, customer records or private application documents.
- Keep regulated financial services with properly licensed providers pending legal approval.
- Do not treat valuation, funding sought, GMV, pipeline value, pending orders or search throughput as recognized revenue.

---
*This roadmap is a living plan. Update its baseline only after tests or direct system observations, and record material changes in Git history.*


## 10. Autonomy and live research baseline (17 December 2026)

- Deployed `velora-task-worker` version 15 with opt-in Gemini Google Search grounding for approved research task families. It rejects a purported grounded result if the provider returns no grounding metadata and stores source URLs, search queries and search-suggestion markup with the task output.
- Grounding is **not yet enabled**: the project must set `GEMINI_GROUNDING_ENABLED=true` in Supabase Edge Function secrets. The grounded model defaults to `gemini-2.5-flash-lite`; existing non-research tasks keep the configured standard model.
- This upgrade enables a real web-research path but does not yet provide autonomous external execution. Next build: authenticated action adapters, tenant mandates, bounded permissions, idempotency, action receipts, retries and compensation/rollback.
- Do not describe a connector as operational until authorization, a successful API test and a real end-to-end workflow are verified.


## 11. Protected work and digital-services coverage

Freelance and remote employment remain permanent first-class Velora channels alongside all 17 sectors. Preserve existing remote-work connectors and the 413 previously imported remote-work/freelance records in the current opportunity baseline; do not delete or replace these records when adding sector importers. Expand discovery for website design/development, cloud computing, cybersecurity (defensive/authorized engagements), software engineering, AI/data work, DevOps, data/ML, design, writing, tutoring, virtual assistance, consulting and contract projects. Distinguish personal jobs from corporate service contracts, tenders and procurement. Keep source URLs, language, date, compensation evidence, remote/location status and eligibility; detect scams and never fabricate listings.

Worker v16 expands grounded-search eligibility to application/proposal drafting, website, cloud, defensive cybersecurity, software build, business-development and client-follow-up task families. Grounded research remains opt-in until `GEMINI_GROUNDING_ENABLED=true` is configured.


## 12. Founder direction: durable income and high-value deals — 17 December 2026

- The founder clarified that USD 5,000/day is not a cap, quota or fixed target. Velora should pursue sustainable, recurring income and worthwhile one-off contracts without imposing an arbitrary daily revenue ceiling.
- A potential USD 100,000 deal (or larger) must not be filtered out because of size. It must be qualified for source evidence, buyer/seller authority, counterparty identity, realistic scope, commercial terms, delivery partners/capacity, compliance, financing and payment security.
- Optimise for quality-adjusted opportunity value, probability of conversion, time-to-cash, gross margin, repeatability, execution risk and actual collected cash. Maintain separate states for discovered lead, verified opportunity, qualified prospect, proposal submitted, contract signed, work delivered, invoice issued and payment received.
- Prioritise recurring service contracts, retainers, supply agreements, procurement mandates, logistics coordination, software/AI delivery, research and other repeatable revenue channels alongside large projects. Never present a large pipeline figure as revenue.
