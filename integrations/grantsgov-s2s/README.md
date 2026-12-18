# Grants.gov Applicant System-to-System v2.0

## Connector status

Registered in Velora as `grants_gov_s2s_v2` with `manual_fallback`. Automated submission is **not enabled**.

## Official service facts

Grants.gov documents an Applicant S2S v2.0 SOAP service library. The SubmitApplication service accepts a Grants.gov XML application package and optional binary attachments, and returns a Grants.gov tracking number and received timestamp. The v2.0 service uses MTOM for large submissions.

Official references:
- Submit Application: https://www.grants.gov/system-to-system/applicant-system-to-system/web-services/submit-application
- Versions and WSDLs: https://www.grants.gov/system-to-system/applicant-system-to-system/versions-wsdls
- Certificates: https://www.grants.gov/system-to-system/applicant-system-to-system/certificates
- Testing: https://www.grants.gov/system-to-system/applicant-system-to-system/testing
- Workspace human submission: https://www.grants.gov/help/manage-workspaces/submit-a-workspace-application

## Required before an automated submission adapter can be activated

1. The applicant organization must be registered and eligible for the specific opportunity.
2. The applicant's system must be onboarded to Grants.gov Applicant S2S v2.0.
3. The organization must obtain a certificate from a Grants.gov-approved Certificate Authority. Grants.gov requires mutual TLS; self-signed and free/open CA certificates are not accepted.
4. Submit the certificate chain to Grants.gov for installation and have the appropriate Expanded AOR / Manage Certificates role assign the certificate.
5. Complete connectivity and application submission tests in the Grants.gov Training environment.
6. Build and validate the opportunity-specific XML against the schema supplied for that opportunity. Prepare every required form and attachment.
7. Confirm that the organization's AOR has the authority to submit the application. For legal/authorized representative actions, keep the human approval gate.
8. Run a final test that verifies the tracking number and received timestamp. Only then may the connector be promoted to verified/enabled.

## Why Velora has not enabled it yet

The current workspace does not have an installed Grants.gov mTLS client certificate, S2S authorization evidence, AOR credentials, or a tested opportunity-specific XML package available to this integration. The Edge Function runtime is not yet equipped with the approved client certificate/private key for the Grants.gov mTLS connection. No production submission has been attempted.

Until those prerequisites exist, the connector must remain manual fallback. Velora may prepare and validate a package, but the user must complete the official Workspace submission and retain the tracking number.
