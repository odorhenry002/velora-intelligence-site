# Velora Master Platform Blueprint
**Version:** 1.0 | **Date:** 17 December 2026  
**Product:** Velora — AI-powered Operating System for Global Commerce

## 1. Product definition
Velora is one multi-tenant, multilingual global operating system that discovers demand and supply, qualifies opportunities and counterparties, matches buyers with sellers and capital with projects, coordinates transactions and delivery, and records commercial outcomes across 17 core sectors.

This is not 17 independent websites. All sector engines share one identity, organization, source, search, trust, deal, workflow, payment, delivery, analytics and audit foundation.

## 2. The 17 sector engines
Every sector uses the common lifecycle: **Discover → Normalize → Deduplicate → Evidence → Verify → Match → Qualify → RFQ/Proposal → Approval → Contract/Order → Payment → Fulfilment → Acceptance → Revenue/Analytics.**

| # | Sector | What its engine must do | Core records |
|---:|---|---|---|
| 1 | Real estate | Discover sale/lease assets, land, developments, portfolios, property services, developers, investors, tenants, buyers, JV/PPP projects; compare location, yield and terms; capture title, survey, permits, valuation and inspection evidence. | Property, land, development, mandate, buyer/tenant brief, valuation, due-diligence case, offer, lease/sale deal |
| 2 | Aviation | Discover aircraft sale/lease, charter, cargo capacity, airline/airport projects, MRO, parts, ground handling, fuel, crew services, route concessions and investment; match aircraft specs and mission; track registration, title, operator, airworthiness and maintenance evidence. | Aircraft, operator, charter request, cargo request, fleet capacity, MRO request, airport project, aviation deal |
| 3 | Energy | Discover oil, gas, power, renewables, fuels, LNG/LPG, commodities, projects, offtake, EPC, supply contracts, equipment and storage; match volumes, grade, specification, delivery point and permits. | Commodity offer, buyer mandate, energy project, offtake, EPC package, equipment RFQ, supply contract |
| 4 | Construction | Discover tenders, EPC/EPCM, civil works, buildings, materials, equipment, contractors, consultants, concessions and PPPs; qualify capacity, BOQ, certifications, bonds, references and schedules. | Tender, project, BOQ, contractor, material RFQ, bid package, milestone |
| 5 | Technology | Discover software, AI, SaaS, cybersecurity, cloud, hardware, electronics, data-centres and digital transformation; match products, implementation partners, licences and technical requirements; manage subscriptions and delivery. | Software/product, SaaS subscription, technology RFQ, implementation project, licence, support case |
| 6 | Finance | Discover banks, trade finance, factoring, leasing, investment, grants, insurance and capital providers; compare terms and eligibility; route regulated lending, insurance, custody and investment execution through licensed partners. | Capital request, finance provider, funding programme, trade-finance case, lease, insurance referral |
| 7 | Agriculture | Discover farms, land, inputs, seeds, fertiliser, equipment, produce, livestock, processors, storage, exporters, buyers and off-takers; match crop/grade/season/volume, traceability and logistics. | Farm/producer, crop lot, input RFQ, produce offer, buyer demand, off-take, storage deal |
| 8 | Healthcare | Discover hospitals, clinics, laboratories, pharma, medical devices, consumables, procurement tenders, distributors and health infrastructure; validate product registration, cold-chain and provider credentials; protect patient data. | Medical supplier, product, procurement request, facility project, distributor, compliance evidence |
| 9 | Transport | Discover road/rail/fleet, freight, trucking, passenger mobility, vehicle leasing, fleet assets, operators and cargo demand; match route, capacity, vehicle type, load, timing and delivery proof. | Shipment, freight request, carrier, vehicle/fleet, route, quote, delivery milestone |
| 10 | Maritime | Discover vessels, ship sale/charter, port services, shipping lines, containers, cargo, marine equipment, shipbuilding, offshore support and terminal projects; match capacity, route, cargo, port calls and compliance. | Vessel, voyage, cargo, charter, port call, marine service, shipping RFQ |
| 11 | Manufacturing | Discover manufacturers, factories, OEMs, machinery, components, raw materials, production capacity, contract manufacturing and distributors; compare specs, MOQ, lead time, quality and capacity. | Manufacturer, product/SKU, factory capacity, buyer RFQ, quote, production order, quality record |
| 12 | Mining | Discover mineral rights, mines, concessions, exploration, mineral lots, equipment, processing, offtake, logistics and investment; record jurisdiction, licences, assay, chain of custody and environmental evidence. | Mine/project, mineral lot, assay, concession, equipment RFQ, offtake, investor mandate |
| 13 | Telecoms | Discover carriers, fibre, towers, spectrum, connectivity, satellite, data centres, network equipment and managed services; compare coverage, bandwidth, SLA, licensing and capacity. | Network asset, connectivity offer, tower/fibre project, capacity request, telecom RFQ, SLA |
| 14 | Education | Discover schools, universities, EdTech, training, research, scholarships, grants, learning materials, institutional procurement and partnerships; manage eligibility, cohort, curriculum, accreditation and outcomes. | Institution, programme, scholarship/funding, training contract, research partnership |
| 15 | Professional services | Discover consulting, engineering, legal, accounting, audit, HR, recruitment, design, marketing, research, translation and outsourced services; match scope, credentials, rates, capacity and deliverables. | Service provider, client brief, RFP, proposal, project, milestone, acceptance |
| 16 | Hospitality | Discover hotels, resorts, venues, restaurants, tours, events, travel packages, flights/tickets and experiences; compare availability, capacity, dates, rates and cancellation rules. | Property/venue, room inventory, ticket/event, itinerary, booking request, travel package |
| 17 | Public sector | Discover government procurement, tenders, concessions, PPPs, grants, development projects, public assets and institutional partnerships; track issuing authority, method, eligibility, deadlines, addenda and awards. | Procurement notice, contract award, PPP, public asset, grant, agency, project, bid package |

Additional verticals already represented in the repository—chemicals, automotive, fashion, media, defence, water, climate, precious metals, IP/licensing, advertising, recruitment and connectivity—are sub-sectors or cross-sector specialisms, not disconnected platforms.

## 3. One shared operating platform
### Global Command Centre
One authenticated home for all 17 sectors, global search, alerts, tasks, deals, revenue, source health, approvals and recent activity. Sector pages are views into shared records and workflows.

### Global source and connector registry
Each provider record must hold provider, sector, country/language coverage, official URL, API/feed/manual/partner method, authorization scopes, licence/terms, allowed fields, retention/redistribution rights, rate limits, refresh policy, last attempt, last successful sync, records read/created/updated/duplicates, errors and health. Each imported record preserves source URL/ID, original language, first/last seen and fetched timestamps.

A marketplace link is not an integration. A provider is **connected** only after authorized credentials are configured, a real API call succeeds, data is normalized, a source run is logged and a downstream workflow is tested. It is **healthy** only after recurring successful runs. Planned providers must never be labelled connected.

### Global discovery and intelligence
- Search all countries, industries, opportunity classes and source languages.
- Never use the founder's CV, education, location or language to filter global discovery.
- Preserve original titles/text/source links; translate and normalize separately.
- Discover buyer demand, tenders, RFQs, suppliers, assets, jobs, grants, funding, projects, distributors, agency opportunities, partnerships, M&A/JVs and service requests.
- Normalize currencies, units, dates, locations, specifications and eligibility.
- Deduplicate by source ID, URL, organization, title, specification and date.
- Track lifecycle: new, updated, under review, verified, qualified, matched, contacted (only after approval), closed, expired, withdrawn or rejected.
- Keep source verification, counterparty verification, asset verification, eligibility verification and deal approval as separate states.
- Global discovery stays broad; a separate personal/company matching layer tailors applications after discovery.

### Trust and verification
Check organization identity and authority, registrations, licences, certifications, domain/email/phone consistency, references and risk signals. Sector checks include property title and permits, aircraft registration and airworthiness, mineral rights and assay, medical product registration, shipment/cargo evidence and supplier capability. An imported URL is not proof of a deal.

### Universal commercial workflow
1. Buyer, seller, funder or operator creates a mandate, listing or request.
2. AI structures specifications and identifies missing information.
3. Discovery searches permitted external sources and internal records.
4. Matching ranks by specification, geography, capacity, timing, price, eligibility and risk.
5. Human reviews the shortlist and requests evidence.
6. Velora prepares RFQs/RFPs, quote comparisons, landed-cost calculations, proposals and negotiation drafts.
7. Authorized user approves external communications and terms.
8. Deal room stores parties, documents, milestones, approvals and audit history.
9. Order/contract, invoice and Paystack/partner payment status are reconciled.
10. Fulfilment tracks logistics/service milestones, proof of delivery and acceptance.
11. Revenue ledger records actual receipts, fees, commissions, refunds and costs.
12. Analytics reports conversion, margin, retention, source quality and sector performance.

### Shared platform services
Multi-tenant organizations; RBAC/ABAC, MFA/SSO and tenant isolation; multilingual, multi-country, multi-currency, tax/timezone/units; shared search, alerts, saved views, CRM, tasks and documents; AI task queue; procurement, suppliers, RFQs and quotes; deal room and approvals; orders, payments, invoices, commissions, refunds and delivery; API gateway, webhooks, usage metering; audit, observability, backups and incident response.

## 4. External platform integration map
Connect by workflow and account authorization, not by adding logos.

| Platform/source | Velora use | Access requirement / official entry |
|---|---|---|
| Alibaba.com Open API | Authorized supplier/product catalogue, product and order synchronization | Eligible account and platform authorization: https://openapi.alibaba.com/ |
| Amazon Selling Partner API | Seller/vendor listings, pricing, inventory, orders, shipment and financial workflows | Developer registration, seller/vendor authorization and role scopes: https://developer-docs.amazon.com/sp-api/ |
| Shopify Admin API | Merchant-owned products, inventory, orders and fulfilment | OAuth app and merchant consent: https://shopify.dev/docs/api/admin-graphql |
| WooCommerce REST API | Merchant-owned products, orders, stock and fulfilment | Store-owner scoped API credentials: https://woocommerce.github.io/woocommerce-rest-api-docs/ |
| eBay APIs | Authorized marketplace listings, inventory and orders | Developer account and OAuth: https://developer.ebay.com/api-docs/static/overview.html |
| Paystack | Checkout, server-side verification, webhook events and reconciliation | Server-side secret, signature verification and amount/reference/currency matching: https://paystack.com/docs/ |
| TED Europa | Public procurement notices and contract opportunities | Official notices: https://ted.europa.eu/ |
| World Bank procurement | Procurement notices, projects, awards and suppliers | Official procurement sources: https://www.worldbank.org/en/projects-operations/products-and-services/procurement-projects-programs |
| USTDA | Feasibility studies, technical assistance and project opportunities | Official programme monitoring: https://www.ustda.gov/ |
| Open Contracting Data Standard publishers | Public tenders, awards and contract datasets | Publisher APIs/datasets and terms: https://standard.open-contracting.org/ |
| ICAO API Data Service | Aviation reference and selected official datasets | API key and product terms; not aircraft-for-sale inventory: https://www.icao.int/api-data-service |
| FAA API portal | Official US aviation data/services | API-specific access: https://api.faa.gov/ |
| JETNET | Licensed aircraft/fleet intelligence | Commercial licence and permitted-use review: https://www.jetnet.com/ |
| PropertyPal / Rightmove feeds | Authorized property listing and portal feeds | Partner/agent access and feed permission: https://api-docs.propertypal.com/ |
| Zillow Group / Bridge | Licensed US property data | Approval and licence: https://www.zillowgroup.com/developers/terms/ |
| Nigeria Property Centre / PropertyPro / Property24 | Source-linked regional property discovery | Manual evidence unless partner API/feed permission is granted; no unlicensed scraping |
| Freightos and carrier APIs | Freight quotes, rate comparison and shipment coordination | Commercial API/partner credentials: https://developers.freightos.com/ |
| Amadeus for Developers | Travel search and booking workflows within provider scope | Developer account and production approval: https://developers.amadeus.com/ |
| OpenStreetMap / Nominatim | Geocoding and map context | Attribution, policy and rate limits: https://operations.osmfoundation.org/policies/nominatim/ |
| GLEIF LEI data | Legal entity reference and identity checks | Open LEI data: https://www.gleif.org/en/lei-data |
| UN Comtrade | International trade statistics and market research | Official API and limits: https://comtradeapi.un.org/ |
| NIST National Vulnerability Database | Technology/cybersecurity vulnerability intelligence | Public API with rate-limit/key conditions: https://nvd.nist.gov/developers/vulnerabilities |
| FAOSTAT | Agriculture, food production and commodity statistics | Official API; current production authentication/token requirements: https://www.fao.org/faostat/en/docs/redoc-static.html |
| WHO Global Health Observatory | Healthcare market and public-health statistics | Public OData API; not patient or provider records: https://www.who.int/data/gho/info/gho-odata-api |
| World Bank Projects & Operations | Transport, infrastructure and development projects | Official Projects API and public project datasets: https://datahelpdesk.worldbank.org/knowledgebase/articles/889386-developer-information-overview |
| UNCTADstat | Maritime, merchant fleet, shipping and port-performance indicators | Official public data centre; use supported data/download access: https://unctadstat.unctad.org/datacentre/ |
| UNIDO Statistics Portal | Manufacturing and industrial production/trade statistics | Official API and datasets: https://stat.unido.org/unido-statistics-portal-api |
| USGS Mineral Resources Online Spatial Data | Mining and mineral-resource geospatial research | Official API directory: https://www.usgs.gov/faqs/does-usgs-have-apis |
| ITU DataHub | Telecoms and ICT connectivity indicators | Official data portal; use documented/public download access only: https://datahub.itu.int/ |
| UNESCO Institute for Statistics | Education, science and culture indicators | Official Data API and bulk data resources: https://databrowser.uis.unesco.org/resources |
| UN Tourism | Hospitality, tourism and accommodation market indicators | Official dashboard/statistics data; not live booking inventory: https://www.untourism.int/tourism-data/un-tourism-tourism-dashboard |


These are targets and official entry points, not a claim that every provider is already connected. Implement free/open sources first. Commercial/partner integrations need the owner's account, credentials, contracts, fees or approval and stay pending until tested.

## 5. Sector-specific integration requirements
- Real estate: authorized listing feeds, official title/land sources where accessible, mapping/geospatial, valuation and property management.
- Aviation: ICAO/FAA reference data, authorized aircraft feeds, registry/airworthiness evidence, charter, MRO and cargo systems.
- Energy: official regulators and market data, commodity exchanges, tender portals, offtaker/supplier APIs and logistics.
- Construction: TED/OCDS, procurement portals, BOQ/tender systems, project management and certification evidence.
- Technology: vendor catalogues, cloud marketplaces, software repositories, security advisories and SaaS billing.
- Finance: licensed bank/open-finance APIs, development finance, trade finance and regulated partners.
- Agriculture: commodity exchanges, market data, producer/cooperative, warehouse and traceability systems.
- Healthcare: authorized medical procurement/product registries, pharma distributors and compliance systems.
- Transport: carrier/freight APIs, fleet/telematics, route, shipment tracking and proof of delivery.
- Maritime: port/community systems, vessel/AIS data providers, carrier feeds and compliance sources.
- Manufacturing: OEM/catalogue APIs, ERP/MRP, distributor feeds, standards and quality systems.
- Mining: mineral cadastre/licensing, geological survey, assay and chain-of-custody providers.
- Telecoms: carrier wholesale portals, coverage APIs, infrastructure and equipment catalogues.
- Education: institution/programme directories, scholarship/grant portals, learning and accreditation systems.
- Professional services: CRM, project management, talent marketplaces and credential registries.
- Hospitality: authorized GDS/OTA/airline/hotel/event APIs, property management and booking/payment workflows.
- Public sector: TED, OCDS, national procurement portals, development-bank procurement and award notices.

## 6. Existing assets to integrate, not discard
The repository already contains the Global Command Dashboard, many sector workspaces, global discovery, source registry/run history, TED/World Bank/USTDA/remote-work importers, task worker/dispatcher, supplier directory and quote comparison, supplier evidence capture, counterparty due diligence, deal intelligence/scoring, buyer/seller matching, asset sourcing, follow-ups, revenue modules, application engine/vault, funding research/readiness, Paystack verification/webhook, store admin/fulfilment and digital delivery.

### Database baseline observed 17 December 2026
- Shared sector opportunity pipeline: 1,545 records at the audit point. Counts included agriculture 64, aviation 8, construction 216, education 122, energy 72, finance 83, healthcare 62, maritime 23, mining 32, professional services 228, public sector 317, real estate 42, technology 202, telecoms 5 and transport 69. The query showed zero records marked source_verified. Hospitality and manufacturing were not represented in that pipeline result.
- The source registry now contains 51 entries covering all 17 sectors. Eight are enabled and marked healthy (five remote-work feeds and three procurement/development sources); the remaining 43 are registered but disabled/not tested or awaiting authorization. Registration does not mean the source is connected or ingesting.
- The canonical tenant-scoped sector catalog now contains all 17 sectors, and the Global Command Dashboard links to every sector workspace. The live status view reports 15 sectors with opportunity records, all 17 sectors with registered sources, 2 sectors with successful-run evidence, 51 total source registry rows, 8 enabled/healthy sources, 162 successful source runs and 35 failed runs. Source runs are matched by tenant and source name because existing importer rows have null source_registry_id. The 1,545 opportunity records still have zero records marked source_verified.
- Active Edge Functions include discovery importers, task worker, source dispatcher, supplier evidence capture, payment verification/webhook, commerce operations, digital delivery and other handlers. Each needs a clear owner, trigger, input/output contract, error handling and end-to-end test.
- The AI task worker is deployed and its five-minute cron is active, but public.automation_jobs was empty at the audit. The worker uses Gemini to produce internal drafts from supplied task instructions and input; it does not browse the public web or perform external submissions, communications, purchases, deployments or signatures. It needs queued tasks and sector-specific source adapters to become a sustained operational research layer.
- Paystack Live Mode is in use by the owner. Preserve the live merchant setup; do not reset, disable or replace it. Improve reconciliation and fulfilment without charging a test or live transaction.
- Previous roadmap baselines for source counts and cron schedules are dated snapshots; re-measure before claiming current cadence or freshness.

## 7. Corrections required
1. One command centre: all 17 sectors reachable from one authenticated shell and reporting actual state.
2. One canonical sector taxonomy: map all pages, sources, records, assets, tasks and deals; do not fork schemas without need.
3. Registry completeness: provision all 17 sectors even if some have no connector; show not connected, awaiting authorization, manual source only, healthy, degraded and disabled distinctly.
4. Data model completeness: common opportunity, buyer mandate, supplier, asset, project, RFQ, quote, deal, counterparty, document, order, payment, shipment, fulfilment and revenue entities; sector attributes are extensions.
5. Sector ingestion: at least one permitted useful source/adapter per sector; where no legal public API exists, create manual evidence workflow. Every connector writes normalized records to the shared pipeline and logs its run.
6. Verification: check source identity, URL, date/deadline, duplicates and evidence; require human review for high-risk facts. Never label imported records verified by default.
7. Real AI work: source monitoring, extraction, deduplication, classification, scoring, RFQ structuring, supplier comparisons, proposal drafts, document prep, reminders and reports; store outputs and next actions.
8. Commercial conversion: discovery → supplier onboarding → RFQ → quote → deal room → approval → order → Paystack reconciliation → delivery → revenue ledger.
9. Operational control: each task records start/end, source, rows read/inserted/updated/duplicates, errors, duration and last success; alert on stale or failed feeds.
10. One user experience: sector pages are views into the same records and workflows; global search/filters span sectors and languages.
11. Integration truth: links are not API integrations. Store credentials only server-side; get authorization; obey scopes/terms; end-to-end test before status is connected.
12. Security/compliance: tenant isolation, RLS, role-based approvals, audit, least privilege, data minimization and regulated-sector controls.

## 8. Execution roadmap and acceptance gates
### Stage 1 — Master foundation
Make this the canonical specification; create a 17-sector registry; map existing pages and data; make Global Command Dashboard the single entry point; show real source and workflow telemetry; audit RLS, indexes, jobs, secrets, payment callbacks and duplicate modules.
**Done when:** 17 sectors appear in one dashboard, map to the shared tenant-scoped model and show truthful status.

### Stage 2 — Real discovery coverage
Complete public/open connectors first: procurement, development-bank, government open contracting, remote work, open trade/market data and official registries. Add a source path for every sector; where no legal API exists, provide manual evidence capture. Add language preservation, translation, deduplication, freshness and health monitoring.
**Done when:** each sector has a working discovery path, successful run evidence, visible records and provenance.

### Stage 3 — Commercial operations
Unify buyer/seller, supplier evidence, RFQs, quote comparison, property/aviation/asset mandates, deal rooms, approvals, order and delivery. Integrate Paystack with live settings preserved, idempotent webhooks, reconciliation and fulfilment. Add invoices, commissions, entitlements, refunds and cash/revenue reporting.
**Done when:** a real customer workflow completes end-to-end with audit evidence and no manual database edits.

### Stage 4 — External platform integrations
Implement Alibaba, Amazon, Shopify, WooCommerce and eBay connectors according to account authorization/scopes. Implement licensed property, aviation, travel and freight adapters after access approval. Add partner API gateway, webhooks, credential rotation and health monitoring.
**Done when:** every provider marked connected has an authenticated successful sync and tested downstream workflow.

### Stage 5 — AI orchestration and scale
Build durable task queue, bounded agents, retries, human approvals, quality scoring and cost controls. Build multilingual search index/query APIs; benchmark 10, 100, 1,000, 10,000, 100,000 and 1,000,000 queries/second only as capacity permits. Add distributed/regional components only when measured load justifies the cost.
**Done when:** every AI task produces a stored reviewable output; search and source ingestion have separate measurable SLAs and cost per result.

## 9. Approval and operating boundaries
- Search broadly across all countries, languages and industries. Do not filter global discovery by the founder's CV, education, location or language.
- Tailor personal applications only after discovery, with the CV attached to job/funding applications as requested.
- Do not fabricate listings, counterparties, prices, inventory, licences, eligibility, verification, demand, revenue or successful integrations.
- **Default operating mode: autonomous AI execution within a pre-authorized mandate.** Velora should discover, research, compare, draft, communicate, coordinate, transact and complete routine workflows itself when the relevant connector is authenticated and the tenant's rules, limits and permissions authorize the action. Do not require a human click for every routine step.
- Routine customer/supplier follow-ups, RFQs, quote collection, approved listings, scheduling, order updates, logistics coordination and other reversible/low-risk operations may run automatically within configured templates, rate limits, spending caps and audit controls.
- AI may prepare, negotiate and execute commercial steps within explicit pricing, volume, delivery, payment and risk boundaries. It must not invent authority, exceed a mandate, accept material changes outside approved limits or misrepresent the user.
- **Human-only actions:** legally binding signatures, personal identity proof/biometric checks where law or provider requires the person, sworn/legal attestations, regulated approvals reserved to licensed persons, physical inspections or actions requiring a human body, and exceptional decisions outside the approved mandate.
- Escalate only when law/provider rules require a human, the action exceeds configured financial/risk limits, a fraud/sanctions/safety/privacy alert is raised, evidence conflicts materially, or the action is irreversible and outside standing authorization. Otherwise complete the work and report it.
- Payments, refunds, credit, insurance, investments and regulated services require the relevant licensed provider and pre-authorized transaction limits; no autonomous borrowing, investment allocation or uncapped transfers.
- Every external action must have an authenticated connector, least-privilege scope, idempotency, pre/post validation, timestamped audit trail, receipt/evidence, failure recovery and a defined rollback or compensation path where possible.
- Regulated finance, insurance, healthcare, aviation, mining and public procurement must use applicable licensed/authorized parties and controls.
- The $1 billion 2027 ambition and 1,000,000 searches/second are stretch goals. Report revenue, GMV, pipeline, valuation and throughput separately.
- Prefer free official/public sources and current infrastructure. Add paid APIs, domains, licences or infrastructure only after value/cost and owner approval are clear.

## 10. Definition of real work
A task is complete only when Velora records its input/source and timestamp, action performed, records changed or artifact produced, validation result, errors/limitations, owner/tenant, audit event, next action and approval state. A scheduled invocation, empty page, imported URL, generated draft or queued task is not itself a completed commercial outcome.


## 11. Autonomy implementation baseline (17 December 2026)

Velora's existing queue and scheduled worker are retained. The task worker was upgraded to version 15 with an opt-in Google Search grounding path for research-oriented task families. When enabled, it requires provider grounding metadata before accepting a researched result and stores source URLs, search queries and Google's search-suggestion payload alongside the task output. It defaults to disabled until the project setting `GEMINI_GROUNDING_ENABLED=true` is configured; the grounded model defaults to `gemini-2.5-flash-lite`. This is a deployed capability, not proof that grounded research is currently enabled or that external business actions are connected. The worker still does not send communications, transact, sign or modify third-party systems. Those require dedicated, least-privilege action adapters and the autonomy controls above.


## 12. Independent work and digital-services marketplace

Freelance and remote work is a permanent first-class Velora business line, not a temporary feed or a feature subordinate to the 17 sectors. Preserve and expand discovery for freelance projects, remote employment, consulting, retainers, contract work, paid research, virtual assistance, AI training/data work, software engineering, website design/development, mobile apps, cloud architecture/operations, DevOps/SRE, cybersecurity (defensive and authorized work only), data/ML, design, writing, tutoring and other digital services. Serve both individuals seeking paid work and companies buying services. Keep personal jobs, business contracts, tenders, grants and supplier opportunities separately typed and filterable while sharing global search, provenance, deduplication, CRM, proposals, delivery and revenue infrastructure. Search all countries and source languages; do not remove or narrow the existing remote-work feeds when adding enterprise-sector adapters.

Each freelance/remote listing must retain the original source URL, source language, captured time, engagement type, location/remote status, compensation only when published, deadline and eligibility evidence. Detect scams and application fees, flag unpaid/speculative work, and never invent client demand, pay, credentials or successful placements.
