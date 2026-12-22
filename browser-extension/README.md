# Velora Application Assistant (browser extension)

**Version 0.4.2**

Version 0.4.1 hardens the persistent one-time submission lock and supports the live Velora Vercel origin.

## What it does

1. Receives one application package from the signed-in Velora Application Engine.
2. Stores that package locally in Chrome for up to 24 hours.
3. Lets the user grant host permission for an individual HTTPS employer/ATS website.
4. Detects visible, labelled application fields and fills only fields with a supported, explicit value.
5. Reports skipped fields and blockers in the extension popup and a temporary page banner.
6. Offers a separate **Submit reviewed application once** action after the user reviews the form and confirms the exact role and host.
7. Stops before submission when CAPTCHA, MFA, invalid required fields, legal/consent declarations, or ambiguous submit controls are detected; reports a portal confirmation when one is visible.
6. Offers a separate **Submit reviewed application once** action after the user reviews the form and confirms the exact role and host.
7. Stops before submission when CAPTCHA, MFA, invalid required fields, legal/consent declarations, or ambiguous submit controls are detected; reports a portal confirmation when one is visible.

## Important current limits

- This is a browser-side autofill foundation, not a claim of universal portal auto-submission.
- Version 0.1.0 does not click Submit, apply to multiple jobs unattended, or run while the browser is closed.
- It does not bypass CAPTCHA, MFA, login, legal declarations, consent, signatures, eligibility attestations, or sensitive demographic questions.
- A role-tailored CV PDF is fetched from the authenticated Velora package endpoint and attached to clearly labelled resume/CV fields when the browser allows it. Other required uploads remain blockers.
- The generic adapter only works on the exact HTTPS host (or a subdomain) of the application URL saved in Velora. Starter field selectors are included for Greenhouse, Lever, Workday, SAP SuccessFactors and Ashby, but they are not yet live-validated against employer-specific forms. No provider is marked verified.
- Do not enable it on a website unless the website's terms and the user's account permissions allow the workflow.

## Install in Chrome

1. Download the Velora repository ZIP from GitHub and extract it.
2. Open chrome://extensions.
3. Turn on Developer mode.
4. Choose Load unpacked and select the browser-extension folder.
5. Sign in to Velora, open Application Engine, prepare an application, and choose Send to browser assistant.
6. Open the original listing and follow its Apply link to the actual employer/ATS application form.
7. On the actual application form, click the extension icon and choose Use this site for this application. Confirm only if it is the official employer application page.
8. Choose Enable on this website and grant permission for that site only.
9. Review every filled field and attachment. Resolve any CAPTCHA, MFA, required upload, legal declaration or consent checkpoint yourself.
10. If the form is complete and the site permits assisted submission, open the extension popup and choose **Submit reviewed application once**. Confirm the displayed role and website.
11. Wait for a portal confirmation. If no confirmation is detected, do not click again; check the portal's application history and confirmation email.

## Data and privacy

- No employer-site passwords, cookies, or portal credentials are read or stored by the extension.
- The application package is held in chrome.storage.local on the user's device and expires after 24 hours.
- Host access is granted per site by the user, not globally by default.
- The extension reads only visible labelled form controls needed for supported fields; it skips password fields, checkboxes, radio buttons and file inputs.
- Clear the package using the popup's Clear saved application button. The per-application submission lock is retained after clearing so the same application cannot be submitted twice.

## Current boundary

This release enables one user-authorized submit attempt on the current saved HTTPS host. It does not bypass platform controls, solve CAPTCHA, complete legal declarations, create accounts, or run a global background browser. Portal success is not inferred from a button click; a provider-issued confirmation/reference must be captured and reconciled in the Velora Submission Hub. ATS adapters still need live certification per provider and employer form.
