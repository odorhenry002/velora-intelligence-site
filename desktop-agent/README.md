# Velora Desktop Agent

Windows Playwright worker for Velora's existing authenticated browser-application queue. This is the desktop alternative to installing the Chrome extension on Android.

## Current release

- Signs into the existing Supabase account using an email and hidden password. The session stays in memory and is not written to disk.
- Claims one eligible application at a time through the existing velora-browser-agent-queue Edge Function.
- Opens the verified HTTPS application URL in a persistent local Chromium profile.
- Includes starter selectors for Greenhouse, Lever, Workday, SAP SuccessFactors and Ashby, plus conservative generic labelled-field matching.
- Attaches the tailored CV and matching supporting documents when visible upload inputs can be safely identified.
- Reports filled/blocked outcomes and saves a local screenshot.
- Never clicks the final submit button and never bypasses login, MFA, CAPTCHA, consent, legal declarations or signatures.

This is a safe first desktop execution slice. It does not claim that every provider is live-validated or that unattended submissions are enabled.

## Install on Windows

1. Install Node.js 20 LTS or later from https://nodejs.org/.
2. Open PowerShell in this folder.
3. Run:

    Set-ExecutionPolicy -Scope Process Bypass
    .\setup.ps1

4. Enter the public Supabase publishable key when prompted. It is the same public key used by the Velora website. Never enter a service-role or secret key.
5. Start with npm start.
6. Enter your Velora account email and the Velora password when prompted (input is hidden).
7. Keep the laptop awake and online while the agent is running.

## Local data and privacy

The Playwright browser profile and screenshots are stored under the current Windows user's local application data folder: %LOCALAPPDATA%\Velora\DesktopAgent. Browser cookies and portal sessions remain on that laptop and are not uploaded to Supabase. Protect the Windows account with a password and device encryption. Do not copy or share the browser profile folder.

## Commands

- npm run health — check local configuration and worker files.
- npm run build — TypeScript check.
- npm test — host-matching and safety tests.
- npm start — sign in and start the worker.
- Ctrl+C — stop the worker.

## Current limitations

- The Android PWA includes owner-scoped status, heartbeat and pause/resume controls backed by the RLS-protected desktop-agent status table. Pause is checked between application tasks; it does not interrupt an open portal page.
- Multi-step forms are not auto-advanced. The agent fills the current page and pauses for owner review.
- Provider host detection is not proof of adapter verification. Employer-specific forms need controlled live tests.
- No automatic final submission. The user personally completes declarations and final submission.
- A real employer portal end-to-end test requires an owner-approved application and portal account/session on the Windows machine.
- Do not use the agent on websites where automation is prohibited by terms or account permissions.

## Queue contract

Uses the existing authenticated velora-browser-agent-queue Edge Function with claim and report actions. It does not create another queue or write directly to application tables.
