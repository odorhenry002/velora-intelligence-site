# Global Tech Job Operations — No-Matching Policy

**Operating rule:** Velora must not match, score, rank, filter, or exclude individual employment, freelance, gig, remote, contract, or online-work opportunities based on the founder's CV, education, skills, experience, language, nationality, or location. Preserve and display all imported individual opportunities. This policy is separate from employer-stated requirements: record them accurately and mark eligibility unknown until verified; do not use them as a profile-fit exclusion filter.

## Live discovery coverage

The scheduled remote-work importer runs every 15 minutes and now checks eight public feeds:

1. Remote OK — API
2. Jobicy — API
3. Arbeitnow — API
4. Himalayas — API
5. We Work Remotely — RSS
6. WordPress Jobs — RSS
7. Hacker News — Who is hiring RSS
8. Hacker News — freelance requests RSS

Latest manual verification run on 18 December 2026:

- 336 feed entries fetched.
- 298 recent unique candidate records examined.
- 0 new records inserted because all candidates were already present in the deduplicated opportunity store.
- 0 feed errors; all eight source registry entries healthy.
- 824 remote-employment/freelance opportunities currently stored.

These are feed records, not 824 verified open vacancies. Current status, employer identity, Nigeria eligibility, compensation, application route and deadline must be confirmed at the original listing.

## Application status

- Four job-application table records currently exist; all are test/placeholders, not real applications.
- Zero applications submitted.
- Zero submission references or evidence.
- The application tracker prepares and records drafts; it does not yet integrate with employer accounts or submit forms.
- The Application Engine now lists global individual jobs without CV matching and allows a user to queue an application-preparation record. The private CV document reference is linked to that record; it is not automatically uploaded to employer portals.

## Throughput and limits

The worker is scheduled every five minutes and claims at most two automation tasks per invocation. The theoretical ceiling is eight task executions in 20 minutes if all worker slots are available. This is not an application-submission rate. The existing worker queue contains other opportunity-screen tasks, and no dedicated job-application submission connector is deployed. Therefore actual applications submitted per 20 minutes remains zero until permitted platform integrations, account authorization, source verification and submission evidence are available.

## Submission controls

Never bypass CAPTCHA, MFA, platform access controls, rate limits or terms of service. Never create fake accounts, fabricate credentials, sign declarations, pay application fees or accept binding terms automatically. Mark an application Submitted only after a real portal submission and store its confirmation reference/evidence. Do not send bulk duplicate or spam applications.

## Expert operating mode

The authenticated AI Agent and task worker now use expert-level professional instructions and HIGH reasoning effort on their configured Gemini model. This is a reasoning/prompt configuration; it does not represent a model fine-tune, professional credential, or guaranteed factual accuracy. Source verification and human review remain required.


## No-match user-interface audit

The Opportunity Desk no longer offers keyword or applicant-country/eligibility filters on its individual job feed view. All imported listings are displayed without profile matching or ranking. Employer-stated geographic information is displayed as a check-only note. Its AI evidence-review prompt no longer returns a candidate-fit verdict; it assesses the opportunity record only. The Application Engine likewise has no `matchAssessment` routine and displays global listings without CV matching. Business procurement matching remains a separate workflow.
