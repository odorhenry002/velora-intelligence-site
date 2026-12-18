# Velora Founder Operating Directives

**Last updated:** 18 December 2026  
**Purpose:** Persistent project-level record of the founder's standing instructions. Append future instructions; do not silently replace or delete earlier ones.

## Standing instructions

1. **Global scope:** Build Velora as one AI-powered Operating System for Global Commerce. Preserve and extend the existing 17-sector foundation and all useful vertical workspaces. Do not narrow the product to jobs, digital products, one country, one sector or one language.
2. **Pursue every legitimate opportunity:** Search and pursue commercially relevant opportunities of any size—small or large—including products, inventory, wholesale, retail, tenders, contracts, grants, funding, jobs, professional work, property, buyers, suppliers, distributors, customers, investments, partnerships, franchises, acquisitions and local business opportunities. Do not impose an arbitrary daily search cap or deal-value ceiling.
3. **No artificial daily application ceiling:** Keep discovery, review, draft preparation and follow-up queues moving continuously. Respect each source/platform's documented API quotas, rate limits, anti-spam rules, eligibility rules and account permissions. Never bypass CAPTCHA, MFA, access controls, platform limits or terms. Do not represent prepared drafts or queued records as submitted applications. External submissions require a permitted route, truthful content, and user approval for declarations, signatures, fees or binding commitments.
4. **No money left unattended:** Record each qualified lead, its estimated value and currency, counterparty, source, evidence, status, owner, next action, next follow-up date, expected fee/commission, costs and outcome. Follow up until won, lost, expired, withdrawn or explicitly closed. Use respectful, source-appropriate follow-up; no spam or fabricated urgency. Pursue small and high-value deals alike.
5. **Commerce and inventory:** Build multi-channel product, SKU/variant, price, stock-by-location, wholesale tier, retail price, buyer/supplier, order, payment, tax, shipping, returns, fulfilment and reconciliation workflows. Reuse the existing commerce ledger; do not create competing inventory sources of truth.
6. **Marketplace integrations:** Prioritise Shopify and Amazon Seller Central/SP-API, then other relevant marketplaces and regional commerce channels. A connector is live only after official registration/approval where required, account-owner OAuth/authorization, secure server-side token storage, scoped permissions, successful read/write tests, webhooks or reconciliation, error/retry handling and an audited end-to-end transaction. Never claim an integration or listing is live before proof.
7. **Product publishing:** Prepare accurate, evidence-based catalog data. Do not invent products, stock, GTIN/UPC/EAN, brand ownership, images, product safety claims, shipping capacity, certifications, prices or delivery promises. Publish only after required attributes, seller eligibility, marketplace category rules, taxes, shipping, returns, customer support and fulfillment are confirmed.
8. **Speed and delivery:** Make search, page loads, ingestion, matching, order handling and delivery as fast as reliable and economical engineering permits. Measure p50/p95/p99 latency, throughput, error rate, queue age, source freshness, delivery milestones and cost. Do not claim speed or delivery SLAs without measurement and operational capacity. Use provider webhooks, queues, idempotency, caching, pagination, retries and backoff where appropriate.
9. **Revenue truth:** Build sustainable revenue from subscriptions, sourcing/procurement, services, listings, marketplace/transaction fees, logistics coordination, research and licensed data/API services. Count revenue only when collected and reconciled; report GMV, pipeline, awards, pending payments, refunds, costs, taxes and net revenue separately.
10. **Preserve existing work:** Inspect the repository and database before changes. Preserve working features, records and history. Avoid duplicate tables, destructive rewrites, placeholder implementations and paid services unless explicitly approved. Do not expose credentials or private customer data.
11. **Verification and deployment:** Record exact files/functions/tables changed, commit SHA, tests, database verification, deployment state, provider connection state, measured results, blockers and next actions. A commit is not a deployment; a deployment is not a successful integration; a healthy endpoint is not proof of legal reuse rights.
12. **Keep instructions recorded:** Add future founder instructions to this document and the execution ledger, retaining dates and prior instructions.

## Current execution facts to preserve

- Existing commerce database snapshot on 18 December 2026: 6 Velora Store products (3 published service packages and 3 unpublished digital toolkit records); 0 authorized third-party commerce connections; 0 imported marketplace products; 0 inventory levels.
- The three published services are Business Research Report (NGN 25,000), Supplier Research Package (NGN 50,000) and Procurement Support Package (NGN 75,000). The three digital toolkit records remain unpublished and are not to be advertised as downloadable until their deliverable files and secure delivery are complete.
- Shopify and Amazon are not yet connected. Shopify app authorization and Amazon SP-API developer/seller authorization are outstanding.
- No external marketplace listings or external job applications are claimed unless an authenticated provider response and confirmation evidence are recorded.
- No verified end-to-end marketplace order, inventory sync, fulfilment SLA or performance benchmark is currently recorded.
- The latest GitHub Pages and source-validation workflows are failing before runner assignment (runner ID 0, no executed steps). Deployment is not confirmed until a successful Pages run and live URL verification.

## Platform-specific operating notes

- Shopify: use the GraphQL Admin API for new app development; request only necessary merchant-approved scopes; use signed/verified webhooks for near-real-time inventory/order synchronization; keep tokens server-side.
- Amazon: use the Selling Partner API with the correct developer registration, roles, seller authorization and rate-limit handling. Public developer apps require Amazon's public-developer/Appstore process; private apps are for the organization's own use. Seller authorization and region/marketplace availability must be checked.
- Other platforms: verify official API terms, supported countries, seller eligibility, listing policies, fees, rate limits and permitted write operations individually.
