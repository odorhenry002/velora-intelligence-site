# Velora Verification Register

**Snapshot:** 17 December 2026, 21:12 WAT (20:12 UTC)  
**Repository:** `odorhenry002/velora-intelligence-site`  
**Supabase project:** `gecptrxvdjwdtlktmmry` — ACTIVE_HEALTHY, PostgreSQL 17

This register separates what is built, what has run, what has been checked against evidence, and what still needs work. A page, table or deployed function proves that code exists; it does not prove a successful customer outcome.

## 1. Capability verification matrix

| Capability | Built | Working evidence | Verified result | Still needed |
|---|---|---|---|---|
| Public website and 17-sector workspaces | Yes | GitHub Pages generated deployment succeeded in run [50126681057](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50126681057). | Independent Supabase HTTP checks returned **200 for all 42 checked pages**, including homepage, mobile app, global dashboard, store, procurement, sales, logistics and all 17 sector workspaces. No static HTML/assets changed after the successful Pages build. | The GitHub source-validation workflow still fails before any steps start because no runner is assigned. The published website is reachable; the CI runner issue remains separate. |
| Global opportunity inventory | Yes | Supabase database and scheduled ingestion are active. | **8,479 records across 17 sectors**, with sector counts reconciling to the total. | Expand source coverage and keep checking freshness, duplicates and deadlines. |
| Source registry and ingestion | Yes | **63 registered sources**: 16 enabled/healthy, 9 auth-required, 36 not tested, 2 degraded. | **395 source runs**: 349 succeeded, 2 partial, 44 failed. Eleven recurring cron jobs have recent successful executions; weekly cleanup is not due daily. | Diagnose 44 failed and 2 partial runs; test the 36 untested sources and connect credentialed sources when access is available. |
| Source verification | Yes — sector verifier v4 and World Bank API verification | Sector verifier v4 checks approved domains, active records and page/meta titles; it paginates through the inventory. World Bank importer v8 verifies official dataset notice IDs/titles through a restricted RPC. | **3,138 of 8,479 source-verified**: 3,128 World Bank official dataset records plus 10 USTDA publisher-page/title matches. | **5,341 remain unverified.** Continue 10-record/15-minute batches and add source-specific methods only after review. Provenance does not prove a notice is open or an applicant eligible. |
| Grants.gov detail enrichment | Yes | Edge Function v9 deployed and running on schedule. | **150 records enriched since repair; 982 remain.** Three successive 50-record runs completed without errors. | Continue enrichment, then confirm original notice status, amendments and eligibility. |
| AI task worker | Yes | Edge Function v23 active; scheduled worker is running. | **152 automation tasks**: 110 completed, 41 queued, 1 running. All 152 have `requires_human_approval=false` for internal automation. | Review task quality and backlog. This does not authorize external bids, applications, contracts, purchases or payments. |
| Automation scheduler | Yes | **12 active cron jobs** in PostgreSQL. | World Bank discovery runs hourly; source verification runs every 15 minutes; Grants.gov detail enrichment and other discovery/worker jobs are scheduled. The source-verifier schedule has completed an initial successful run. | Monitor the content/results of each job, not just its cron or HTTP success. |
| Procurement and supplier workspaces | Yes | Procurement, RFQ, supplier and project-delivery pages/functions exist. | Supplier directory and promoted supplier leads are still empty. | Populate evidence-backed suppliers and complete real RFQ-to-order workflows. |
| Commercial sales and deal pipeline | Yes | Deal, prospect and revenue-ledger schemas/workspaces exist. | **0 deals, 0 prospects, 0 revenue-ledger entries.** | Create qualified prospects from verified opportunities, track introductions and proposals, and close real deals. |
| Paystack and digital delivery | Yes | Payment initialization, verification and webhook functions are deployed. Owner reports Paystack Live Mode is active. | **7 pending orders worth ₦175,000; 0 paid orders.** Pending order value is not revenue. | Complete a genuine authorized payment, webhook reconciliation, fulfilment and customer acceptance test. |
| External platform connections | Partial | 16 public/API source entries are enabled and healthy, including World Bank, TED, Grants.gov, USTDA, FreeTender, Taraba/Kaduna open-contracting and remote-work feeds. | AfDB project-procurement and corporate-solicitation RSS endpoints both returned HTTP 403 from Supabase Edge; both remain disabled/degraded and unscheduled. SAM.gov requires an API key. | Test the 36 untested sources; configure SAM.gov key when available; resolve AfDB access or use another permitted feed. Marketplace OAuth, carrier and merchant connections remain incomplete. |
| Global scale | Roadmap/specification exists | Current stack uses GitHub Pages, Supabase Postgres/Edge Functions and scheduled imports. | No one-million-searches/second benchmark or complete all-source global coverage has been demonstrated. | Load-test, measure latency/error rates and unit economics, then scale infrastructure against actual usage and revenue. |

## 2. Current live data snapshot

- **Sector opportunities:** 8,479 across 17 sectors.
- **Source provenance verified:** 3,138; **not yet verified:** 5,341.
- **Deadline fields:** 974 future timestamps, 3,425 past timestamps, 4,080 missing. A future date is not proof that a notice remains open.
- **Source registry:** 63 total — 16 enabled/healthy, 9 auth-required, 36 not tested, 2 degraded.
- **Source runs:** 395 total — 349 succeeded, 2 partial, 44 failed.
- **Automation tasks:** 152 total — 110 completed, 41 queued, 1 running. All currently have internal auto-approval enabled.
- **Edge Functions:** 45 listed ACTIVE. ACTIVE is deployment metadata, not proof every invocation succeeds.
- **Cron:** 12 active schedules.
- **Activity events:** 12,216.
- **Commercial pipeline:** 0 deals, 0 prospects, 0 revenue-ledger entries.
- **Store:** 7 pending orders, NGN 175,000 pending value, 0 paid orders.
- **Supplier directory and promoted supplier leads:** 0.

### Source-verification meaning

- **World Bank (3,128):** the official World Bank procurement dataset API returned the notice IDs/titles in the latest imported dataset window. The latest 12,000-record window excluded contract awards; 2,575 verified records are marked expired and 553 are marked new with future deadlines.
- **USTDA (10):** approved publisher URLs returned successful responses and the bounded page content matched the stored titles.
- Both methods confirm source provenance only. Neither guarantees open status, deadline validity, bidder eligibility, counterparty legitimacy or award.

## 3. Repairs and deployment checks completed

### GitHub Pages

- The generated branch-based Pages deployment succeeded in run [50126681057](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50126681057), publishing commit `e598b4c3`.
- Later commits changed only workflows, documentation and Supabase functions; no static HTML/assets changed after that Pages build.
- Removed the redundant custom `.github/workflows/static.yml` workflow because it failed before runner assignment while Pages was already using the generated branch-deployment workflow.
- Changed the site health workflow to manual/scheduled triggers independent of the removed workflow.
- Checked all 40 URLs in the site-health workflow plus `velora-mobile.html` from Supabase's network: **42/42 returned HTTP 200**.
- The separate GitHub source-validation workflow still fails before executing steps. Latest checked run [50146240147](https://github.com/odorhenry002/velora-intelligence-site/actions/runs/50146240147) has an empty steps list. This is a runner-allocation failure, not a completed code validation.

### Grants.gov

- Fixed a production boot error caused by duplicate declarations of `remainingCount`.
- Added the function source to the repository and deployed Edge Function v9.
- Three successive 50-record runs completed successfully: 150 enriched, 982 remaining.

### Sector source verification

- Added `velora-sector-opportunity-source-verifier`, deployed v4.
- It only requests approved HTTPS publisher domains, does not follow redirects, reads bounded page content, checks page/meta titles and processes active opportunities first.
- It paginates across the full inventory, so completed early pages do not block later records.
- Scheduled every 15 minutes, batch size 10.
- The first 10 USTDA records passed direct publisher-page/title checks.

### World Bank

- Added restricted RPC `public.mark_worldbank_source_verified(text[],timestamptz)`; privilege tests confirmed anon/authenticated cannot execute it and service_role can.
- Deployed `velora-scheduled-worldbank-discovery` v8 to call the RPC after importing the latest official dataset window.
- Controlled run confirmed 3,128 notice IDs/titles against the official dataset API. Past-deadline notices remain marked expired.

### Other source tests

- AfDB's official RSS directory advertises project and corporate procurement feeds, but both tested feed endpoints returned HTTP 403 from Supabase Edge. Both entries remain disabled/degraded; no schedule was created.
- SAM.gov's official public opportunities API requires an API key. No key has been configured; it is not yet connected.

## 4. Security and authority

Supabase issue checks currently report two warnings:
1. Leaked-password protection is disabled.
2. Authenticated users can execute the existing `public.create_organization(text)` SECURITY DEFINER function; its intended access should be reviewed before privileges are changed.

Internal discovery, deduplication, enrichment, triage, scoring and drafting can run automatically within configured limits. External email/WhatsApp, applications, bids, contracts, purchases, payments, signatures and regulated actions require explicit approval or a previously defined, bounded mandate.

## 5. Current global opportunity examples — 17 December 2026

These records are in Velora's sector inventory, have publisher-dataset provenance confirmed, and have future deadline dates in the source dataset. They are leads for review, not proof that a buyer will accept a bid. Check the original notice for amendments, exact closing time, eligibility and document requirements.

- **Nigeria — IDEAS-TVET vocational training starter kits, Package 2 (ICT & Electronics + Automobile):** deadline date 18 December 2026. [World Bank notice OP00480650](https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00480650).
- **Nigeria — IDEAS-TVET vocational training starter kits, Package 1 (Creative & Personal Services + Construction/Finishing):** deadline date 18 December 2026. [World Bank notice OP00480649](https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00480649).
- **Côte d'Ivoire — standardised student learning assessments using AI:** deadline date 18 December 2026. [World Bank notice OP00484969](https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00484969).
- **Zambia — rehabilitation of approximately 237 km of the Serenje–Mpika Road:** deadline date 18 December 2026. [World Bank notice OP00475760](https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00475760).
- **Tanzania — aircraft hire for aerial patrol against illegal, unreported and unregulated fishing:** deadline date 18 December 2026. [World Bank notice OP00486295](https://projects.worldbank.org/en/projects-operations/procurement-detail/OP00486295).

## 6. Next execution order

1. Resolve the GitHub source-validation runner issue; Pages itself is reachable and its published assets are current.
2. Continue 10-record/15-minute source verification, add reviewed source-specific API methods and work through the 5,341 unverified records.
3. Diagnose 44 failed and 2 partial source runs; test the 36 untested sources and resolve the two AfDB 403 blockers.
4. Configure SAM.gov after a valid API key is available.
5. Populate qualified suppliers/prospects and prove a real customer payment-to-fulfilment transaction.
6. Benchmark internal search, source polling, latency, errors and cost before paid infrastructure scale-up.

## 7. Reporting rule

Every future status update must state **Built**, **Working**, **Verified** and **Needs building** separately. Do not report raw inventory as verified opportunities, pending orders as revenue, a connected API as a completed transaction, or a successful cron invocation as proof that every source record is valid.
