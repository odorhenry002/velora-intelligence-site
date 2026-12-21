# Velora Desktop Agent

Windows Playwright worker for Velora's existing authenticated browser-application queue. This is the desktop execution component; Android is the remote command and monitoring surface.

## Current release: 0.2.1

- Signs into the existing Supabase account using an email and hidden password. The session stays in memory and is not written to disk.
- Continuously polls the authenticated browser-application queue and the unified grant, tender, freelance and supplier submission queue for eligible, verified tasks.
- Synchronizes grant, tender, freelance and supplier cases at startup and every 15 minutes, and sends a queue lease heartbeat while each task is being processed.
- Opens each verified HTTPS application URL in a persistent local Chromium profile.
- Includes starter selectors for Greenhouse, Lever, Workday, SAP SuccessFactors and Ashby, plus conservative generic labelled-field matching.
- Attaches the tailored CV and matching supporting documents when visible upload inputs can be safely identified.
- Reports filled/blocked outcomes and saves a local screenshot.
- Leaves portal pages open for owner review, up to five tabs. Close reviewed tabs to let the worker continue.
- Checks the Android PWA pause request between tasks and publishes an online/paused/offline heartbeat.
- Never clicks the final Submit button and never bypasses login, MFA, CAPTCHA, consent, legal declarations or signatures.

This is a safe first desktop execution slice. It does not claim that every provider is live-validated or that unattended submissions are enabled.

## Install on Windows

1. Install Node.js 20 LTS or later from https://nodejs.org/.
2. Open PowerShell in this folder.
3. Run:

    Set-ExecutionPolicy -Scope Process Bypass
    .\setup.ps1

4. Enter the public Supabase publishable key when prompted. It is the same public key used by the Velora website. Never enter a service-role or secret key.
5. Start with npm start.
6. Enter your Velora account email and Velora password when prompted. Password input is hidden.
7. Keep the laptop awake and online while the agent is running.

## Local data and privacy

The Playwright browser profile and screenshots are stored under the current Windows user's local application data folder: %LOCALAPPDATA%\Velora\DesktopAgent. Browser cookies and portal sessions remain on that laptop and are not uploaded to Supabase. Protect the Windows account with a password and device encryption. Do not copy or share the browser profile folder.

## Commands

- npm run health — check local configuration and worker files.
- npm run build — TypeScript check.
- npm test — host-matching and safety tests.
- npm start — sign in and start the continuous worker.
- Ctrl+C — stop the worker.

## Current limitations and release gates

- The Android PWA has owner-scoped status, heartbeat and pause/resume controls backed by the RLS-protected desktop-agent status table. Pause takes effect between tasks; it does not interrupt an open portal form.
- The worker only claims tasks already released by the authenticated queue's database eligibility checks. An empty queue means there is no application work to process.
- Multi-step forms are not auto-advanced. The agent fills the current page and pauses at human checkpoints.
- The worker refuses to open an application unless the server package marks its portal adapter verified and provides an adapter version. Provider host detection is not proof of adapter verification. Employer-specific forms need controlled live tests.
- Automatic final submission remains disabled. The owner must review each portal and personally complete declarations and final submission.
- A real employer portal end-to-end test requires an owner-approved application and portal account/session on the Windows machine.
- Do not use the agent on websites where automation is prohibited by terms or account permissions.

## Queue contract

Uses the existing authenticated velora-browser-agent-queue Edge Function with claim, heartbeat and report actions. It does not create another queue or write directly to application tables.
