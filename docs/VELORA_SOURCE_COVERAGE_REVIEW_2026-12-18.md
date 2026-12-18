# Velora Source Coverage Review — 18 December 2026

**Project:** `gecptrxvdjwdtlktmmry`  
**Scope:** The 36 source-registry entries previously marked not tested, plus two AfDB fallback pages added during this review.  
**Method:** Public API GET/POST checks; manual-only pages receive HEAD or one-byte Range checks. No content scraping, credential guessing, proxying, access-control bypass, or automatic source enabling.

## Current registry snapshot

| Status | Count |
|---|---:|
| Healthy | 43 |
| Degraded | 12 |
| Authentication / licence required | 10 |
| Total registry entries | 65 |
| Enabled and healthy | 16 |

The 36 previously untested entries received a reachability review. The two AfDB manual fallback pages were also checked. A successful HTTP response means only that an endpoint or page responded; it does **not** establish freshness, data quality, reuse rights, open procurement status, bidder eligibility, or suitability for automated ingestion.

The health-check Edge Function is `velora-source-registry-health-check` v3. It is protected by the project scheduler secret, has a 40-record run limit and four-request concurrency, and never changes `enabled`. Manual pages are checked with HEAD or a one-byte Range fallback; TED and Grants.gov use POST probes.

## Corrected and confirmed public endpoints

- **Grants.gov Search2:** corrected to `https://api.grants.gov/v1/api/search2`. A documented POST search returned HTTP 200 and 792 posted opportunities. Scheduled importer v4 subsequently fetched 1,333 posted/forecasted records, with 0 new inserts because the records were already present. The source is no-key for this public search endpoint.
- **NIST NVD:** corrected from a documentation page to the NVD 2.0 JSON endpoint: `https://services.nvd.nist.gov/rest/json/cves/2.0?resultsPerPage=1`.
- **WHO GHO:** corrected from a documentation page to the OData indicator endpoint: `https://ghoapi.azureedge.net/api/Indicator?$top=1`.
- **World Bank Projects:** corrected from the project homepage to the JSON API: `https://search.worldbank.org/api/v2/projects?format=json&rows=1`.
- **UNESCO UIS:** corrected from the resources page to the public indicator-data endpoint. Respect UIS attribution and CC BY-SA 4.0 terms.
- **USGS MRData:** corrected from the FAQ page to the WFS GetCapabilities endpoint.
- **EBRD:** corrected its legacy URL to the current project-procurement page.
- **Nigeria Property Centre:** corrected the canonical host after the www URL returned a redirect.
- **TED:** the generic POST probe body returned HTTP 400, but the separate canonical TED Search API importer is enabled and has successful runs (100 records per run, 38,099 matches in its latest reported run). The duplicate registry row remains disabled and is marked healthy based on the canonical integration, not the rejected generic probe.

## Degraded sources and permitted alternatives

| Source | Observed issue | Permitted alternative / handling |
|---|---|---|
| AfDB corporate RSS | HTTP 403 | Use the official [current corporate solicitations page](https://www.afdb.org/en/about-us/corporate-procurement/procurement-notices/current-solicitations) manually. |
| AfDB project-procurement RSS | HTTP 403 | Use the official [project-related procurement notices page](https://www.afdb.org/en/documents/project-related-procurement/Procurement-notices) manually. |
| AfDB RSS directory and the two fallback pages | Direct backend HTTP 403 | The official pages are indexed and usable for human browser review; backend access remains blocked. Keep disabled; do not scrape or bypass. |
| Controller aircraft listings | HTTP 403 | AvBuyer is a separate manual aviation-listing alternative; verify seller authority and listing terms. |
| ITU DataHub | HTTP 403 | Keep manual/disabled until an approved public endpoint is confirmed. |
| UNCTADstat | HTTP 403 | Keep manual/disabled; no access-control bypass. |
| UNIDO Statistics API | HTTP 403 | Keep disabled. Do not use anti-bot workarounds; use only an officially permitted download/API route. |
| PropertyPro | HTTP 403 | Nigeria Property Centre is a separate manual listing alternative; check listing reuse rights. |
| Nigeria BPP NOCOPO | TLS certificate validation failed (expired certificate) | Use the separate [Nigeria OCDS dataset](https://data.open-contracting.org/en/publication/64) hosted by the Open Contracting Data Registry while the portal certificate is repaired. |
| Taraba BPP live tender portal | DNS resolution failed | The separate Taraba OCDS API/release package is the structured-data alternative. |
| ReliefWeb API | Appname approval required | See authorization section; no request sent without an approved appname. |

## Nine originally authorization-required registry entries reviewed

The nine original entries represent eight unique providers because SAM.gov is listed twice.

| Provider | Requirement found | Cost / access decision |
|---|---|---|
| FAA API portal | Registered developer account and API key; some datasets have additional operator eligibility/approval | No credentials supplied. Do not assume every FAA dataset is open to all users. |
| FAOSTAT API | Dedicated login and bearer token for production API calls | FAO data is free to access, but automated API use requires credentials. Bulk-download route remains available. |
| ICAO Data Service | API key; 100 free calls on registration, then paid packs or subscription | Do not exceed free allowance or start a paid plan without approval. |
| JETNET | Account token and subscription entitlements | Commercial licensed service; no subscription or credentials. |
| PropertyPal / Rightmove feed | OAuth2 client credentials; some feeds require client certificate/network ID and authorised agent account | Licensed/partner data; not an open property feed. |
| SAM.gov Public API (two registry rows) | Public API key from a registered SAM.gov account | No-cost public-key route; consolidate duplicate registry rows before further ingestion. |
| UNGM Notice API | Secretariat-issued client ID, OAuth authorisation-code flow, and an authorised UNGM UN user/role | Not a general unauthenticated feed. |
| Zillow Bridge | Invite-only access dependent on MLS partners, account credentials and partner data permissions | Licensed/partner access; no open global listings API. |

### Additional authorization discovery

ReliefWeb was initially misclassified as no-key. Its V2 API requires a **pre-approved appname** on requests. This is not a paid API key, but approval is required. No appname request has been submitted and no credential was invented.

No API keys, OAuth credentials, subscriptions, or paid feeds were added during this review.

## Active ingestion evidence

- Source registry: 65 rows; 16 enabled and healthy.
- Source-run ledger: 601 succeeded, 2 partial, 45 failed (historical failures remain in the audit ledger).
- Grants.gov importer v4: 1,333 records returned; 0 inserted because records were already present.
- World Bank importer: 12,000 records fetched in 12 pages; 3,128 valid official notice IDs/titles; 0 inserted because records were already present.
- Recent Remote Work, KADPPA, Taraba OCDS, TED and USTDA runs succeeded.
- The prior Remote Work activity-event permission error is no longer reproducing; recent runs are succeeding.
- The earlier Grants.gov status-constraint and Nigeria OCDS source-type failures are historical; current deployed importers use the permitted internal status/source-type values and recent runs succeed.

## Next actions

1. Keep the 12 degraded sources disabled until the publisher or a permitted alternative is available.
2. Request a free SAM.gov API key only if the user chooses to create a SAM.gov account.
3. Request ReliefWeb appname approval before enabling that API.
4. Add FAA/FAOSTAT/ICAO credentials only when the user controls them; avoid JETNET, PropertyPal and Zillow licensing costs unless a commercial case justifies them.
5. Verify source freshness, content parsing, terms and notice status before promoting any source from reachable to production ingestion.
