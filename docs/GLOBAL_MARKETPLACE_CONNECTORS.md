# Global marketplace connectors and batch applications

**Last updated:** 18 December 2026

## Non-negotiable application policy

- Retain individual jobs, freelance projects, gigs and online work globally.
- Never match, score, rank, filter or exclude a listing using the founder's CV, education, experience, skills, language, nationality or location.
- Display employer-published requirements and geography as facts to verify, not reasons to hide a listing.
- Prepare truthful applications for every imported listing; do not invent qualifications, work history, samples, pay expectations or eligibility.
- Never bypass CAPTCHA, MFA, rate limits, access controls or platform terms. Pause for founder approval where the portal asks for a binding declaration, fee/Connects spend, identity attestation, compensation commitment or signature.
- Record Submitted only after a genuine portal response and store its confirmation reference/evidence.

## Current discovery baseline

Eight public feeds are active in the scheduled importer: Remote OK, Jobicy, Arbeitnow, Himalayas, We Work Remotely, WordPress Jobs, Hacker News Who is Hiring, and Hacker News freelance requests. The existing imported inventory is retained without CV matching. The number of stored rows is not the number of verified open vacancies.

## Platform connection assessment

| Platform | Current status | What is required | What the public docs actually support |
|---|---|---|---|
| Upwork | Not connected | Approved API key and owner-authorized OAuth credentials | API access is reviewed. Upwork's current eligibility guidance includes $25,000 lifetime earnings/spend, identity verification and an active verified payment method. Current guidance says API access is for personal/internal use, not commercial use. Upwork explicitly warns against spamming proposals or invites; API approval does not authorize bulk indiscriminate submissions. Proposal submission can consume Connects and require truthful screening answers. |
| Fiverr | Not connected | Fiverr app review, client ID/secret, approved scopes, OAuth user consent | Fiverr's current public API requires app registration/approval and OAuth. The published reference documents seller/buyer profiles, gigs, inbox and orders; it does not establish a general job-board or proposal-submission endpoint for applying to all buyer requests. |
| LinkedIn | Not connected | Approved partner relationship / Apply Connect where applicable | Job Posting API is for approved posting partners, not a general candidate-side apply API. The current docs direct new posting partners to Apply Connect. |
| Indeed | Not connected | Indeed partner onboarding, app provisioning, applicable developer agreement and OAuth credentials | Indeed Apply / Job Sync are employer and ATS/agency workflows to publish jobs and receive applications; they do not create unrestricted candidate-side submission rights for all listings. |
| Direct employer ATS portals | Partial link-out/preparation only | Per-ATS official API/partner access or permitted user-authorized browser workflow | No universal candidate application API. Use official integrations when available; otherwise prepare the application and hand off to the employer portal. |
| Freelancer.com, PeoplePerHour, Guru, Contra and specialist marketplaces | Not connected | Verify current official API, terms and application permissions individually | Keep in the discovery/integration backlog; do not claim support until a permitted connector is authenticated and tested. |

Official references:
- Upwork API access requirements: https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork
- Upwork API authentication: https://support.upwork.com/hc/en-us/articles/115015933448-API-authentication-and-security
- Upwork automation policy: https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly
- Fiverr authentication and OAuth: https://www.fiverr.com/docs/authentication
- Upwork proposal process: https://support.upwork.com/hc/en-us/articles/211062998-How-to-submit-a-proposal-on-Upwork
- Fiverr API access: https://www.fiverr.com/docs/get-access
- Fiverr API reference: https://www.fiverr.com/docs
- LinkedIn Job Posting API overview: https://learn.microsoft.com/en-us/linkedin/talent/job-postings/api/overview
- Indeed partner onboarding: https://docs.indeed.com/getstarted/integrate-and-call-apis
- Indeed Apply: https://docs.indeed.com/indeed-apply

## Implemented in this repository

1. Added `platform-connections.html`, an honest platform-by-platform connector readiness center with official access links and required approval/authentication steps.
2. Added a batch queue control to `application-engine.html`. Each click creates up to 25 application-preparation records from the existing global individual-work inventory and links the private CV record.
3. Deployed `velora-application-preparer` Edge Function v1. It validates the signed-in user's workspace, reads only that user's private PDF CV, and uses the configured Gemini model to draft a cover letter, short application message, employer requirements to verify, CV facts used, missing candidate answers, and submission checklist. The UI automatically prepares the first two newly queued records and can prepare the next two queued records on demand. The function is capped at two records per request.
4. Added navigation from Application Engine to Platform Connections.
5. Kept the no-match policy: no CV-fit score, candidate ranking, applicant-based filtering or exclusion is introduced by batch preparation.
6. Preserved the distinction between an application-preparation record and an actual employer submission.

## Not yet complete / owner action required

- No Upwork, Fiverr, LinkedIn or Indeed account is authenticated in Velora.
- No platform API/partner approval or OAuth credentials were available to this implementation session. No credentials have been fabricated or placed in source control.
- Upwork's API eligibility and personal/internal-use restriction may prevent the desired commercial Velora integration under its current published policy.
- Fiverr's documented public API does not establish a general job proposal submission capability.
- LinkedIn and Indeed access is partner-gated and the available public documentation does not authorize unrestricted applications on behalf of a candidate.
- A permitted browser workflow for each target employer portal still needs to be designed and tested separately. CAPTCHA/MFA, legal attestations, spending, identity checks and binding commitments must remain human-controlled.
- The listing batch creates up to 25 queue records. The separate AI preparer generates no more than two CV-grounded draft packs per request. Drafts are saved as Ready for review; a queued record is not a completed application and no employer is contacted.
- A target of 5,000–30,000 submissions per day is not a permitted or verified capability. It would require per-platform authorization, documented rate limits and safeguards; Upwork specifically prohibits proposal spam. Velora will not bypass CAPTCHA, MFA, platform limits or anti-abuse controls.

## Release acceptance criteria

A platform connector is not “live” until:
1. Its official API/partner approval and permitted scopes are documented.
2. OAuth/account consent is completed by the account owner.
3. Tokens are stored server-side in a secret manager and never committed to Git.
4. Listing ingestion preserves every individual listing without CV matching.
5. Application drafts are honest and grounded in supplied evidence.
6. A controlled test submission is completed only with explicit user authorization.
7. The actual platform response and confirmation evidence are persisted.
8. Duplicate protection, rate limits, retries and response tracking are tested.


## Additional feed-use safeguards

- Jobicy public API synchronization is rate-limited to one poll per 60 minutes. A more frequent importer schedule skips Jobicy until its hourly window is due.
- We Work Remotely RSS ingestion is paused pending written permission because its published API terms restrict use in job-search services and require applications to route through its own site. Existing WWR rows are held and excluded from the active job view; they are not deleted.
- The feed register may therefore show eight configured sources, but only seven are active for ingestion until WWR grants permission. The other active sources remain subject to their individual rate limits, attribution rules and original apply links.


## 18 December 2026 — commerce channel readiness and standing operating directive

### Founder instruction
Pursue all legitimate commercial opportunities, products and services, wholesale and retail, buyers/suppliers/distributors/customers, investments, partnerships, franchises, acquisitions, contracts, grants, jobs and professional work globally. Do not impose an arbitrary Velora daily search ceiling or deal-value ceiling. Continue respectful follow-up until each lead is won, lost, expired, withdrawn or explicitly closed. Keep every instruction and meaningful implementation in the dated project directive and execution ledger.

This does **not** override source/platform quotas, API rate limits, seller eligibility, licensing, anti-spam policies, human approvals or legal requirements. Search and preparation can run continuously within permitted limits; actual applications, listing publication, purchases, offers, contracts and payments need the relevant authorization and approval.

### Commerce channels
| Channel | Current status | Required implementation and authorization |
|---|---|---|
| Shopify | Not connected to Velora | Register the Velora app, configure OAuth/callback and minimum GraphQL Admin API scopes, obtain merchant consent, store tokens server-side, subscribe to signed webhooks, import products/variants/inventory/orders, reconcile periodically and test one approved write action. |
| Amazon Seller Central / SP-API | Not connected to Velora | Create Solution Provider Portal developer profile, choose roles, register private or public app as appropriate, obtain seller authorization, implement Login with Amazon tokens and SP-API signing/headers, follow usage plans and regional marketplace restrictions, and test catalog/listing/inventory/order workflows. Public apps serving multiple sellers require Amazon public developer/Appstore processes. |
| eBay, Walmart, WooCommerce, TikTok Shop, Jumia, Mercado Libre, Etsy, BigCommerce, Alibaba.com | Planned / individually unverified | Evaluate official APIs, supported seller countries, partner approvals, fees, terms, listing/write permissions and rate limits before development or claims of availability. |

### Product readiness baseline
The database contains six Velora Store catalogue records: three published service offers (Business Research Report NGN 25,000; Supplier Research Package NGN 50,000; Procurement Support Package NGN 75,000) and three unpublished digital toolkit offers (NGN 5,000; NGN 10,000; NGN 20,000). The toolkit records are not ready for external publishing until files, secure fulfilment and customer delivery are complete. There are no physical SKUs, stock quantities, inventory locations, GTIN/UPC/EAN records or external marketplace listings in the verified snapshot. Do not fabricate any of these.

### Performance and delivery acceptance
- Measure page/search p50/p95/p99 latency, throughput, error rate, cache behaviour and cost before publishing performance claims.
- Measure source freshness and ingestion lag separately from internal index search speed.
- No arbitrary application-preparation daily cap is a product objective, but provider-specific rate limits, user approvals, account quotas, anti-spam controls and cost/safety backpressure remain mandatory.
- Record service scope, accepted delivery date, milestones, responsible operator, fulfilment proof, customer acceptance, delay reasons, refunds and final cost before publishing any delivery SLA.
