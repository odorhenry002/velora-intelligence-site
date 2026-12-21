# Velora Desktop Agent Implementation Record — 21 December 2026

## Scope delivered in this change

- Added a Windows Node.js 20+ / TypeScript / Playwright desktop agent under desktop-agent/.
- Reused the deployed authenticated velora-browser-agent-queue; no second application queue was introduced.
- Added starter safe-fill adapters for Greenhouse, Lever, Workday, SAP SuccessFactors and Ashby.
- Added strict HTTPS host checks, visible-field filling, CV/supporting-document attachment, CAPTCHA/MFA/declaration blockers, structured reports and local screenshots.
- Uses the existing Velora email/password sign-in. Password input is hidden and the Supabase session remains in memory only.
- Added a local persistent Chromium profile under the current Windows user's LOCALAPPDATA directory. Portal cookies and credentials remain on that device.
- Added continuous polling of both the job browser queue and the unified grant/tender/freelance/supplier queue, with startup and 15-minute case sync, active task lease heartbeats, a five-open-tab review limit and mobile pause/resume handling in agent version 0.2.1.
- Added a fail-closed adapter verification gate and a required tailored-CV check for job applications; unverified adapters are held before any portal is opened.
- Added owner-scoped desktop-agent heartbeat and pause/resume status in the Android PWA.
- Added an RLS-protected status table and PowerShell setup, health, test and TypeScript-check commands.
- Updated the mobile desktop-agent setup page and project README.

## Live Supabase evidence

Project: gecptrxvdjwdtlktmmry

- velora-browser-agent-queue: ACTIVE, version 2, JWT verification enabled.
- velora-browser-application-package: ACTIVE, version 5, JWT verification enabled.
- velora-submission-agent-queue: ACTIVE, version 3, JWT verification enabled.
- velora_desktop_agent_status migration applied as version 20261221065033.
- The status table has RLS enabled and authenticated SELECT/INSERT/UPDATE policies scoped to auth.uid() = user_id.
- No service-role key is used by the desktop agent.
- application_profiles contains one profile with desktop automation enabled and run_when_online enabled; auto_submit_enabled is false.
- job_applications currently contains 168 records marked Ready for review, but none has application_route = 'Permitted browser workflow', none has submission_route_verified = true, and none has a verified_submission_url. Consequently, the browser claim RPC has zero eligible application tasks to claim.
- All 14 configured velora_portal_connectors rows are integration_enabled = false and integration_status = 'manual_fallback'; none has a successful live test status.
- velora_submission_cases currently has zero rows. The Windows agent now runs the authenticated cross-category sync at startup and every 15 minutes once the owner signs in; this has not yet been exercised from the owner's Windows session.
- The browser claim RPC creates idempotent application_submission tasks only when an application has a permitted browser route, a verified official URL, a linked CV and a tailored CV. It does not downgrade these gates.
- The live submission queue Edge Function already loaded application_profiles; the repository source was missing that same query. The source copy was synchronized in this change. No production Edge Function redeployment was needed for that correction.

## Validation status

- The database table and all three owner-scoped RLS policies were verified by live SQL inspection.
- The three existing browser/submission Edge Functions were verified active with JWT checks enabled.
- Updated desktop-agent TypeScript and safety tests are committed on the PR branch.
- GitHub Actions runs triggered for PR #7 failed before job steps were available. The job records expose no logs URL and no steps, so npm install, TypeScript compilation and unit tests have not been verified as executed. This is an infrastructure/runner blocker, not evidence that the source tests passed.
- A real authenticated desktop run has not yet been performed. The owner must run setup.ps1 on Windows, sign in and keep the laptop online.
- All 14 portal connectors remain disabled/manual_fallback, and no live employer portal adapter has been marked verified. The worker now refuses to open a portal unless its package carries adapter_verified=true and a non-empty adapter version.
- No external application has been submitted by this change.
- No final submit button is clicked; auto-submit remains disabled.

## Current release gates

1. Obtain a successful GitHub Actions run for the latest desktop-agent TypeScript and safety tests.
2. Install and run the desktop agent on the owner's Windows laptop.
3. Confirm the owner-scoped status and pause controls from Android.
4. Confirm the Windows agent completes authenticated cross-category sync at startup and inspect its output.
5. Verify official portal routes and portal-specific terms; do not enable any connector solely because a provider name is recognized.
6. Conduct a controlled live employer portal test with the owner present. Validate selectors, screening-answer evidence, document upload, blockers and report reconciliation before marking the adapter verified.
7. Only consider automatic final submission for a specific verified portal after explicit owner opt-in, portal terms permitting it, and all legal, consent, identity, payment, CAPTCHA and MFA checkpoints being clear. Do not retry uncertain submissions.
8. Do not submit a fabricated application or claim success without a real receipt or equivalent evidence.

## Installation

From the extracted repository, open PowerShell in desktop-agent/ and run:

    Set-ExecutionPolicy -Scope Process Bypass
    .\setup.ps1
    npm start

The setup prompts for the public Supabase publishable key. Never enter a service-role or secret key. The agent prompts for the Velora account email and password; password input is hidden.

## Related PR

https://github.com/odorhenry002/velora-intelligence-site/pull/7
