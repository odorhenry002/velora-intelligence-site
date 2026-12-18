# Global Opportunity Collection Policy

**Status:** Approved collection standard for the next Velora deployment.
**Scope:** Every country and every sector. Freelance, independent-contractor and remote project work are first-class opportunity categories, not a separate or excluded feed.

## 1. Opportunity coverage

Collect and classify, where legally and technically accessible:

- Public and private procurement: tenders, RFQs, RFPs, EOIs, framework agreements, supplier registrations and prequalification.
- Grants, accelerators, challenge funds, research funding and technical-assistance programmes.
- Commercial opportunities: buyer demand, supply contracts, distribution, sourcing, joint ventures, investment, asset and project deals.
- Freelance and professional work: one-off gigs, fixed-price projects, hourly contracts, remote roles, consulting assignments, expert rosters, retainers, subcontracting and independent-contractor engagements.
- Commission and referral opportunities: disclosed sales-agent, broker, introducer, reseller, channel-partner and success-fee arrangements.
- Partnerships and consortium invitations, including subcontractor and local-partner routes.

Cover all countries/territories and all Velora sectors. Do not restrict collection to Nigeria or Africa. Prioritisation may rank sources, but must not silently exclude geographies or sectors.

## 2. Required record fields

Every newly collected opportunity must carry these fields or an explicit null/unknown value with a reason:

| Field | Collection rule |
|---|---|
| Country | Country or territory of buyer, project, employer or funding programme; use multi-country where applicable. |
| Sector | Primary Velora sector; add secondary sectors when material. |
| Opportunity category | Controlled category such as tender, grant, freelance gig, consulting, remote contract, supplier registration, JV, investment or commission. |
| Original source | Publisher/issuer/platform name and canonical source URL; preserve the original notice URL when discovered through an aggregator. |
| Evidence | Captured excerpt or source document reference, evidence-captured timestamp, publication/reference ID where available. |
| Deadline | Published deadline, timezone and submission cutoff; distinguish date-only deadlines from exact times. If rolling/open-ended, record that explicitly. |
| Submission route | Official portal, email, application form, marketplace proposal flow, supplier portal or contact route; include URL/instructions when published. |
| Eligibility | Country restrictions, entity/individual status, registration, licensing, experience, turnover, certifications, local-content rules and other mandatory conditions. |
| Qualification requirements | Scope, deliverables, skills, technical criteria, documents, evaluation criteria, bid security and other published requirements. |
| Estimated value | Amount and currency only when published or directly evidenced. Otherwise null; never invent or infer a value. |
| Partnership/commission route | JV, consortium, subcontract, local agent, referral, reseller, introducer or commission route, including published terms where available. Otherwise record none found/not stated. |
| Verification status | Separate source verification, open/current status verification and eligibility verification. Record evidence and timestamp for each; do not collapse them into one boolean. |
| Next action | Concrete next step, owner/queue status and next-action date where relevant. |

Existing schema fields should be reused where semantically correct. Add fields through a reviewed migration where required; do not overwrite or repurpose unrelated columns.

## 3. Freelance and independent-work rules

Freelance collection is global and cross-sector. Include work from technology, design, writing, translation, research, data, AI evaluation/training, cybersecurity, engineering, architecture, construction, energy, finance, legal, healthcare, education, logistics, sales, marketing, operations and other professional services.

For each freelance record capture:
- Whether the engagement is remote, hybrid or location-bound, plus eligible countries/time zones.
- Engagement type (hourly, fixed-price, milestone, retainer, temporary contract or expert roster).
- Published rate, budget or range and currency; otherwise unknown.
- Required skills, portfolio/credential criteria, language and experience.
- Client/employer identity and original listing URL.
- Proposal/application method, platform profile requirements and closing date or rolling status.
- Payment terms, platform fees and any published commission structure, if available.

Do not misclassify conventional salaried employment as freelance. Do not represent an open freelance marketplace category/search page as a specific job. Create an opportunity record only for a specific, identifiable listing or a clearly defined recurring programme/source watchlist.

## 4. Verification and lifecycle

Use distinct states:
- **Source verified:** original publisher/listing and material details match evidence.
- **Current/open verified:** issuer or platform confirms the opportunity remains open at the recorded check time.
- **Eligibility verified:** Velora or the intended applicant meets the published mandatory criteria; this requires an evidence-based review.
- **Unverified / needs review:** source, status or requirements are incomplete or only aggregator-reported.
- **Expired / closed / withdrawn:** retain for audit and deduplication, but exclude from active-opportunity counts.

A source-verified record is not automatically current, eligible, qualified, or actionable. Recheck deadlines and status before recommending pursuit or submission.

## 5. Quality, deduplication and integrity

- Preserve original source URLs and evidence; aggregator links are discovery aids, not substitutes for issuer evidence.
- Deduplicate by issuer/reference ID where available, otherwise normalized source URL plus title and country.
- Keep separate records for genuinely distinct lots or engagements.
- Mark unknown data as unknown/null, never fabricate values, eligibility, deadlines, contact details or commission terms.
- Respect publisher terms, robots/access controls, API limits, privacy rules and platform terms. No credential bypass or prohibited scraping.
- Separate source verification from eligibility and commercial-fit scoring.
- Do not count expired, duplicate, generic category pages or unverified leads as verified active opportunities.

## 6. Action and submission controls

Velora may discover, enrich, classify, score, draft and prepare a submission pack. External outreach, bids, proposals, contracts, payments, declarations and final submissions require the appropriate owner approval and any required legal/commercial review. Never mark a record submitted without an external receipt or confirmation.

## 7. Deployment acceptance checks

Before release, verify:
1. Freelance/independent-contractor categories are included in source registry, ingestion, classification, search filters and dashboards.
2. The required metadata fields are persisted and visible in the opportunity detail view and export.
3. Unknown values are allowed and visibly distinguished from verified facts.
4. Original source/evidence, timezone-aware deadlines and submission routes are retained.
5. Source, current-status and eligibility verification are separate.
6. Deduplication and expired/closed handling work without deleting audit history.
7. Existing features, tenant isolation, RLS and approval gates remain intact.
8. Tests cover procurement, grant, freelance, commission, multi-country and missing-data records.

**Release note:** This policy is a deployment requirement, not proof that every source integration or every metadata field is already implemented. Deployment is complete only after the acceptance checks pass in the target environment.
