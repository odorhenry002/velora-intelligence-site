# Velora Global Discovery & Integration Backlog

**Operating rule:** discover broadly first; qualify separately. Never suppress an opportunity because it does not match the founder's CV, country, language, education, skills, sector preferences or present resources. Preserve source-native country, language, currency, date and eligibility text. Add machine-readable clues as evidence, not as proof.

## Target discovery universe

1. Jobs: permanent, contract, temporary, part-time, remote, onsite, internships, executive and public-service vacancies.
2. Freelance and digital work: software, cybersecurity, cloud, AI/ML, data annotation, evaluation, translation, research, writing, design, video, tutoring, admin, sales, support, consulting and creator work.
3. Procurement: tenders, RFQs, RFPs, EOIs, framework agreements, subcontracting, vendor registrations, consulting assignments and contract awards that reveal buyer demand.
4. Commerce: buyer requests, supplier offers, wholesale, distribution, import/export, inventory, logistics, manufacturing, commodities, assets, franchises, licensing and partnerships.
5. Capital and programmes: grants, prizes, accelerators, research funding, challenges, investment calls, development finance and corporate innovation programmes.
6. Other lawful online revenue: affiliate/partner programmes, marketplaces, digital products, content monetisation, referrals, reseller programmes and platform task marketplaces.

## Integration register

| Source | Coverage | Access | Velora status / next step |
|---|---|---|---|
| Remote OK, Jobicy, Arbeitnow, Himalayas, We Work Remotely | Public remote job feeds | Public feeds / RSS | Existing remote discovery lane; audit freshness, deduplicate and preserve all countries |
| TED | EU procurement notices | Public Search API and open data | Existing importer; audit pagination, languages, deadline freshness |
| World Bank procurement | World Bank-financed procurement | Public Finances One API with documented skip/top pagination | ACTIVE: Edge Function v7 fetches the latest 12,000 rows hourly; last run fetched 12,000, identified 3,128 non-award notices, inserted 2,876, and retained expired notices as expired. 553 World Bank records currently show status new; all remain unverified until original notices are checked |
| Grants.gov | US federal grant opportunities | Public Search2 and fetchOpportunity APIs; no authentication required | ACTIVE: search every 15 minutes; detail enrichment every 5 minutes (50/run). 1,329 notices stored; 150 enriched, 75 with parsed source deadlines and 72 with award-value evidence. No notice is source- or eligibility-verified yet |
| SAM.gov | US federal contract opportunities | Public API requires user API key | Implement after owner obtains key; store only in Supabase Vault; paginate by posted date and monitor daily limits |
| UNGM | UN system procurement, consultancy, implementing-partner notices | Notice API uses OAuth; production client credentials issued by UNGM Secretariat | Request API access; do not scrape account-gated content or assume access |
| ReliefWeb | Humanitarian jobs, reports and related notices | Official API documentation | Assess permitted endpoints, rate limits and attribution; ingest jobs and other opportunity types separately |
| EBRD | Project procurement | Official portal; API/data access to assess | Assess official terms and technical interface before adapter |
| AfDB, BPP Nigeria, BPE Nigeria, EU Funding & Tenders | Regional/national procurement and programmes | Official portals | Directory links now; evaluate open APIs/feeds and legal access before automation |
| Account-gated marketplaces (e.g. Upwork, Fiverr, LinkedIn) | Jobs and freelance contracts | Platform-specific API, partner or user-authorized access | No scraping behind login; use approved integrations or user-authorized saved-search notifications |

## Non-negotiable ingestion model

- **No founder-profile matching at ingestion.** Store all records first. Search filters are optional user interface controls only.
- Keep raw source payload or a bounded evidence snapshot, original URL, source identifier, publisher, first-seen/last-seen times, source publication time, source-native language and currency.
- Separate discovered, source-checked, source-verified, open, closed, expired, upcoming, historical, eligibility-unknown, eligibility-evidence-found-unconfirmed and eligibility-verified. Never infer verified from a feed response.
- Keep original source deadline text and timezone. Ambiguous dates remain ambiguous until confirmed.
- Deduplicate by publisher identifier where available; otherwise normalized source URL plus publisher. Update observations without overwriting user notes or manually verified states.
- Record per-source run status, records fetched, inserted, duplicates, last successful fetch, latest publication date, latest deadline, errors, latency and stale-feed alarms.
- Use incremental windows, pagination, bounded concurrency, exponential backoff, idempotency and provider rate limits. Do not repeatedly pull the same historical page.
- Search across languages and currencies. Store original text; translation is an additional field and never replaces the source text.
- Show raw totals separately from unique records, verified-open records and records with unknown status.

## Automated opportunity review queue

- The Supabase scheduler now backfills the oldest source-linked opportunity records in batches of five every 15 minutes. It does not match against the founder's CV, country, language, education or capability profile.
- The worker processes up to two queued tasks every five minutes. Each task is an internal evidence-triage draft using supplied source material only; it does not browse, contact counterparties, submit applications or alter the opportunity record.
- Latest observed queue: 6,116 records still awaiting triage, 29 queued tasks and 8 completed tasks. This is a multi-day backlog; discovery totals must not be represented as reviewed or actionable results.
- Queue throughput is deliberately bounded by the connected AI provider's rate limits and operating cost. Increase only after measuring provider quotas, latency, failures and cost per completed deliverable.

## Action and application engine

The engine may autonomously research, compare, prepare drafts, prefill internal forms and queue recommended next steps. External submissions, account creation, identity attestations, binding bids, legal agreements, payment, transfers, investment allocations or messages sent in the user's name require explicit authorization or a previously defined, bounded mandate. No false claims, fabricated qualifications, forged documents, application fees or guaranteed-award claims.

## Scale and operating cadence

“Every second” is an aspiration for event-driven processing, not a claim that every external source publishes or permits one request per second. Use source-specific schedules, webhooks where offered, queue workers and event triggers. Measure actual end-to-end throughput and latency before publishing capacity claims. One million discovered records is not one million current, open, legitimate or actionable opportunities.

## Immediate implementation order

1. Continue Grants.gov detail enrichment for the remaining records; reconcile open/closed status and deadlines against current official notices.
2. Obtain and securely configure a SAM.gov public API key; then implement its paginated feed.
3. Request UNGM API client credentials; implement only after authorization is granted.
4. Assess ReliefWeb and EBRD official access methods and terms.
5. Expand the job and commercial discovery lanes without profile matching.
6. Build one global deduplicated index and source-health dashboard; measure new, unique, fresh and verified records separately.
7. Add account-authorized application and marketplace connectors only after access, policy and permission checks.

## Verified external references

- UNGM public procurement: https://www.ungm.org/
- UNGM API developer centre: https://developer.ungm.org/
- Grants.gov API guide: https://www.grants.gov/api/api-guide
- SAM.gov public Opportunities API: https://open.gsa.gov/api/get-opportunities-public-api/
- TED API documentation: https://docs.ted.europa.eu/api/latest/index.html
- World Bank SOURCe: https://source.worldbank.org/
- ReliefWeb API: https://apidoc.reliefweb.int/
- EBRD procurement: https://www.ebrd.com/work-with-us/procurement.html
