# Velora Desktop Agent Implementation Record — 21 December 2026

## Scope delivered in this change

- Added a Windows Node.js 20+ / TypeScript / Playwright desktop agent under desktop-agent/.
- Reused the deployed authenticated velora-browser-agent-queue; no second application queue was introduced.
- Added starter safe-fill adapters for Greenhouse, Lever, Workday, SAP SuccessFactors and Ashby.
- Added exact HTTPS host checks, visible-field filling, CV/supporting-document attachment, CAPTCHA/MFA/declaration blockers, structured reports and local screenshots.
- Added email one-time-code sign-in. The Supabase session remains in memory.
- Added a local persistent Chromium profile under the current Windows user's LOCALAPPDATA directory. Portal cookies and credentials remain on that device.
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
- Existing browser claim RPC requires application_profiles.automation_enabled = true and run_when_online = true, a Ready for review application, a verified permitted browser route and a tailored CV. This implementation does not change those owner preferences.
- The live submission queue Edge Function already loaded application_profiles; the repository source was missing that same query. The source copy was synchronized in this change. No production Edge Function redeployment was needed for that correction.

## Validation status

- The database table and all three owner-scoped RLS policies were verified by live SQL inspection.
- The three existing browser/submission Edge Functions were verified active with JWT checks enabled.
- The dedicated GitHub Actions workflow and existing source-validation workflow were triggered by pull request #7.
- GitHub Actions failed before job steps were available. The job records expose no logs URL and no steps, so npm install, TypeScript compilation and unit tests have not been verified as executed. This is an infrastructure/runner blocker, not evidence that the source tests passed.
- A real authenticated desktop run has not yet been performed. The owner must run setup.ps1 on Windows, complete email and hidden password login and keep the laptop online.
- No live employer portal adapter has been marked verified.
- No external application has been submitted by this change.
- No final submit button is clicked; auto-submit remains disabled.

## Current release gates

1. GitHub Actions must successfully run the desktop-agent TypeScript and unit-test workflow.
2. Merge and deploy the branch only after code validation.
3. Install and run the desktop agent on the owner's Windows laptop.
4. Confirm the owner-scoped status and pause controls from Android.
5. Confirm authenticated queue claim and report against a real owner-approved application.
6. Conduct a controlled live employer portal test with the owner present. Do not submit a fabricated application.
7. Verify portal-specific terms, field mappings, document upload, evidence and receipt handling before marking any adapter verified.

## Installation

From the extracted repository, open PowerShell in desktop-agent/ and run:

    Set-ExecutionPolicy -Scope Process Bypass
    .\setup.ps1
    npm start

The setup prompts for the public Supabase publishable key. Never enter a service-role or secret key. The agent prompts for the Velora account email and password; password input is hidden.

## Related PR

https://github.com/odorhenry002/velora-intelligence-site/pull/7
