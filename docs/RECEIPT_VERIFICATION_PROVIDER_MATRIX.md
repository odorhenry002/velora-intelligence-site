# Receipt verification provider matrix

Reviewed: 2026-12-26

## Purpose

Keep a human attestation, a supplier-registration status, an expression of interest, a provider-accepted message, and an independently verified tender/application receipt as separate facts. This document records only what the official material reviewed establishes. It does not authorize live portal access, submission, or credential use.

## UNGM boundary

UNGM is an opportunity-discovery and supplier-registration marketplace that can route suppliers to separate e-procurement systems. The bid/proposal submission system depends on the procuring UN organization and the notice instructions.

Official guidance establishes:

- An electronic-submission opportunity can expose a non-binding **Express interest** action. Expressing interest changes the action to **View documents**, which redirects the supplier to the UN organization's e-procurement system. The bid/proposal is submitted in that system, not by treating the expression of interest as a bid receipt.
- Some notices require hard-copy or email submission instead. The notice and bidding documents define the permitted route.
- UNGM says 17 UN organizations have e-procurement systems integrated with UNGM. The named systems include Ariba, UNOPS eSourcing, In-Tend and Jaggaer. Quantum is described separately as a standalone supplier portal, not integrated with UNGM.
- The UNGM Developer Center documents a read API for `GET /API/ExpressionsOfInterest`. Its example response contains `NoticeId`, `UngmNumber`, `CreatedDate` and `ApiClientId`. This proves an expression of interest, not that a bid/proposal was submitted to an e-procurement system.
- The Vendor API can expand a vendor's `Submissions` collection. UNGM's Help Center explains that **My Submission Statuses** concern the evaluation of supplier/consultant/implementing-partner account information at a registration level. That is supplier registration status, not a tender bid receipt.

## Adapter decision

**Do not implement an UNGM bid-receipt verifier against the UNGM Expressions of Interest endpoint.** It is the wrong evidence type.

Treat the following separately:

| Evidence | What it can establish | What it cannot establish |
|---|---|---|
| UNGM vendor registration status | Registration/profile evaluation at a particular agency level | A bid was submitted |
| UNGM expression of interest | Supplier expressed interest in a notice | Bid/proposal submission or receipt |
| UNGM View documents redirect | Access path to the relevant e-procurement system | Successful submission |
| E-procurement provider receipt | Potential evidence of a tender response, subject to provider-specific validation | Nothing beyond the provider's authoritative record |
| User-entered reference or screenshot/URL | User attestation / evidence candidate | Independent verification by Velora |

A separate adapter is required for the actual e-procurement provider named in each notice (for example Ariba, In-Tend, Jaggaer, UNOPS eSourcing, Quantum, or another provider). Before implementing one, obtain and review that provider's official API documentation, authorization requirements, read-only receipt lookup semantics, stable notice/application identifiers, and test/sandbox availability.

## Minimum acceptance criteria for a provider adapter

1. Uses a documented official read-only API or an explicitly authorized read-only provider interface; no generic scraper and no arbitrary URL fetch.
2. Uses provider-approved credentials from the server-side secret store only. Never logs tokens, cookies, private supplier data, or raw credential-bearing URLs.
3. Binds the receipt to the expected supplier identity, notice/tender identifier, submission reference, and provider record. A status string or user-entered reference alone is insufficient.
4. Restricts requests to exact, reviewed provider hosts and documented API paths. HTTPS only; reject URL credentials, unexpected ports, IP literals, localhost/private/reserved destinations, and unapproved redirects. Redirects must be disabled or revalidated hop by hop.
5. Enforces response size, content type, timeouts, replay/duplicate handling, and rate limits.
6. Stores evidence hash, provider host, adapter/version, verification method, provider record reference, observed timestamp, verifier timestamp, and a minimal redacted result.
7. Fails closed to `candidate_pending_review` or `rejected` when evidence is missing, ambiguous, stale, mismatched, or inaccessible. It must never infer success from an HTTP 200 alone.
8. Uses mock fixtures for automated tests. Live verification requires a provider-approved test account and sandbox before any production credential or data access.

## Official references reviewed

- UNGM Help Center — How to participate in procurement opportunities: https://help.ungm.org/hc/en-us/articles/360012822020-How-to-participate-in-procurement-opportunities-on-UNGM
- UNGM Help Center — e-procurement systems and integration: https://help.ungm.org/hc/en-us/articles/360012821900-What-are-e-procurement-systems-and-how-are-these-integrated-with-UNGM
- UNGM Help Center — Electronic submission instructions: https://help.ungm.org/hc/en-us/articles/360012912519-How-to-participate-in-procurement-opportunities-requiring-electronic-submission-on-UNGM
- UNGM Help Center — Quantum supplier portal: https://help.ungm.org/hc/en-us/articles/20272518655644-The-e-procurement-portal-Quantum
- UNGM Help Center — Meaning of submission statuses: https://help.ungm.org/hc/en-us/articles/360012808560-What-are-the-submission-statuses-and-what-do-they-mean
- UNGM Developer Center — Get expressions of interest: https://developer.ungm.org/Article/GetExpressionsOfInterest
- UNGM Developer Center — Vendor search and Submissions collection: https://developer.ungm.org/Article/VendorSearch
- UNGM Developer Center — OData query options: https://developer.ungm.org/Article/ODataQueryOptions

## Current status

- UNGM discovery / supplier-registration context: documented by official sources.
- UNGM expression-of-interest API: documented, but not a bid-receipt verifier.
- Provider-specific tender receipt adapters: not implemented.
- Provider credentials, sandbox access, and read-only receipt APIs: not verified.
- Production migrations/deployments: not performed by this branch work.


## Existing Velora connector inventory: ATS boundary

A read-only inspection of the existing production `velora_portal_connectors` registry found 14 connector definitions. The only ATS entries are Greenhouse, Lever and Workday Career Portals. All three are currently `manual_fallback`, `integration_enabled=false`, with no last-test status. Their supported actions are listing/question capture/application preparation/portal handoff—not independently verified submission receipt. No UNGM, Ariba, In-Tend, Jaggaer, UNOPS eSourcing or Quantum connector is currently registered in this table. This is a snapshot of registry configuration, not a claim that those are the only providers used elsewhere in Velora.

### Greenhouse: no applicant-side receipt API established

Greenhouse Harvest v3 exposes employer-side application records. The official API documentation describes applications as records that place a candidate on a job/prospect pipeline and provides list/search endpoints. Greenhouse's own access guidance says Harvest credentials are created by a Greenhouse Site Admin, with scopes/permissions configured by the employer organization; the API is designed to access that organization's recruiting data. Therefore, the public documentation reviewed does **not** establish an applicant-authorized endpoint that lets an external applicant or Velora independently verify their own submission to an arbitrary Greenhouse employer.

- Harvest v3 List applications: https://harvestdocs.greenhouse.io/reference/get_v3-applications
- Harvest v3 Search applications: https://harvestdocs.greenhouse.io/reference/get_v3-applications-search
- Harvest v3 authentication: https://harvestdocs.greenhouse.io/docs/authentication
- Greenhouse API overview and employer-side credential management: https://support.greenhouse.io/hc/en-us/articles/360029266032-Harvest-API-overview

**Decision:** Do not build a general Greenhouse Harvest receipt verifier using Velora's job-seeker credentials. A Harvest adapter is only viable for an employer customer that explicitly authorizes an integration to its own Greenhouse account and grants least-privilege access; that would verify employer-side ATS records, not provide a universal job-seeker receipt lookup. Until such an employer integration exists, Greenhouse submissions remain user-attested unless the employer sends an authoritative confirmation that can be validated through a separately documented route.

### Lever: same authorization boundary

Lever's official API documentation says its API is authenticated using an API key created by a Super Admin in the Lever account, and its application endpoints expose applications belonging to candidates in that Lever account. Lever distinguishes the authenticated account API from its public Postings API, which is for published job postings/custom job sites. The public Postings API is not evidence of a submitted application.

- Lever API documentation: https://hire.lever.co/developer/documentation
- Lever API support: https://hire.lever.co/developer/support
- Lever Postings API: https://github.com/lever/postings-api

**Decision:** Do not build a universal applicant-side Lever receipt verifier from the public Postings API. An authenticated Lever API adapter would require an employer's authorized API key and scope; absent that relationship, use the official portal confirmation and keep it user-attested.

### Pilot recommendation

Given the current Velora registry and the official authorization boundaries, there is no verified applicant-side Greenhouse or Lever API suitable for a general receipt-verification pilot. The safe next pilot is an **employer-authorized test integration** only if a real employer customer grants a sandbox/test account and scoped API credentials. Otherwise, prioritize a portal that explicitly offers applicants an authenticated application-history or receipt API. Do not request employer credentials from an ordinary job applicant, and do not store or reuse employer API keys as applicant credentials.
