# Velora global connectivity audit — 22 December 2026

## Executive status

This is an audit of the live repository, Supabase project and connected production deployment. It distinguishes provider discovery, user account registration, Velora authorisation, tested API operations and actual external outcomes.

- Repository: `odorhenry002/velora-intelligence-site`, default branch `main`.
- Supabase project: `gecptrxvdjwdtlktmmry`.
- Production: `https://velora-intelligence-site.vercel.app`.
- Repository tree inspected: 290 tracked files.
- Public database inventory inspected: more than 130 application, commercial, sector and operations tables/views.
- Existing provider account registry: 20 rows — 8 procurement/supplier providers, Gmail, Upwork, Fiverr, Shopify, Paystack, OneForma, Turing, LinkedIn, HubSpot, DHL Developer Portal, SAP Ariba Developer Portal and GitHub. Gmail is the only verified live user-authorised external connection; the other 19 are disconnected, approval-gated or discovery-only. GitHub repository-to-Vercel deployment works, but Velora has no separate GitHub API OAuth grant.
- Portal connectors: 14 records; every connector remains `manual_fallback` and disabled.
- Existing global revenue channels: 12 records; only some are enabled and those still require permission/verification review.
- Revenue pipeline: 8,632 records. Revenue ledger: 0 records. These pipeline rows are not cash receipts.
- Store catalogue: 3 published services — Business Research Report (₦25,000), Procurement Support Package (₦75,000), Supplier Research Package (₦50,000); 3 other digital products remain unpublished.\n- Paystack orders: 10 pending orders totalling ₦250,000. No paid order was identified; pending orders are not revenue. Paystack initialisation, verification and webhook code exists, but live credentials and a successful transaction are not verified.\n- Separate service-offer pipeline: 3 records, all still drafts and requiring human approval. Sales prospects: 12 records.

## Verified working integration: Google Gmail

The existing Gmail integration is a real provider integration, not a directory entry.

- OAuth account: `odorhenry56@gmail.com`. The Gmail authorization-code flow now uses PKCE S256 with a short-lived, one-time verifier stored alongside hashed OAuth state; the callback validates and consumes state once before token exchange. Token-refresh workers now persist any newly issued refresh token encrypted. An owner-only disconnect function calls Google's revocation endpoint and deletes Velora's local encrypted token only after Google confirms revocation.
- Scopes granted: Gmail read-only, Gmail send, email identity and OpenID.
- Refresh-token material is stored encrypted server-side in `velora_gmail_connections`; no token or secret is stored in this repository.
- Gmail Sent search independently confirmed two business-outreach messages accepted by Gmail on 20 December 2026, plus one internal diagnostic message.
- The scheduled Gmail reply monitor completed on 22 December with three tracked threads checked, five uncertain send attempts reconciled against Sent with no unique matches, and zero API errors.
- Gmail provider acceptance does not establish recipient delivery or employer acknowledgement.
- Five older send attempts remain uncertain. Automatic retries are blocked.

### Changes made

1. Added Gmail to `velora_platform_account_registry` using its existing encrypted OAuth connection and evidence from actual Gmail operations.
2. Added searchable provider and category filters to the existing Account & Connection Centre.\n3. Added Upwork, Fiverr, Shopify and Paystack with official account/developer links and truthful approval/credential states. Upwork's API is approval-gated and its published eligibility requirements include USD 25,000 lifetime earnings/spend; Fiverr requires a manual API application and OAuth 2.0 with mandatory PKCE; Shopify Admin API access is scope-controlled.\n4. Added an owner-controlled Developer Access Centre and RLS-protected `velora_provider_access_requests` table. A Fiverr Public API access request is prepared as a draft; it has not been submitted.\n5. Added regression tests and production health-check coverage for the new workflow.\n6. Added official account and developer links for OneForma, Turing, LinkedIn, HubSpot, DHL, SAP Ariba and GitHub, with API or browser-only capability states and approval requirements.
3. Added API-status and permission-review labels to provider cards.
4. Routed Gmail management to the existing Gmail OAuth and tracked-thread workflow rather than the generic provider OAuth dispatcher.
5. Added the Vercel production origin to the Gmail OAuth-start CORS allowlist.
6. Changed the OAuth callback's default return destination to the Vercel production Action Centre, with `VELORA_ACTION_CENTRE_URL` available as a server-side override.
7. Synced the deployed Google OAuth and Gmail auto-sender Edge Function sources into the repository and documented their JWT modes in `supabase/config.toml`.
8. Hardened the scheduled email sender so it refuses to send when the workspace policy requires per-message approval.

## External communication safety

Before this change, the live workspace policy allowed automatic sending of up to 50 external messages per day without per-message approval. That policy is now:

- Email integration enabled: yes (approved manual sends remain available).
- Automatic sending: disabled.
- Per-message external approval: required.
- Daily automatic email limit: zero.
- Automatic negotiation: disabled.

The five uncertain historical sends were not retried. The two confirmed business messages are retained as provider-accepted messages; neither is counted as revenue or a completed contract.

## Existing discovery integrations

Scheduled public-source discovery is already operating independently of the provider account registry. A 22 December 00:30 UTC snapshot showed:

- Remote OK and Himalayas: 119 records examined; 1 inserted; 118 existing/duplicate; Jobicy skipped.
- FreeTender: 200 items examined; 2 inserted; records remained unverified.
- TED: 100 notices examined; all 100 already existed.
- Grants.gov: 1,352 records examined; all already existed.
- World Bank dataset: a 12,000-record batch was processed; 3,131 valid records were already present.
- UK Find a Tender and Contracts Finder public OCDS feeds returned HTTP 200.
- The source verifier checked 10 records and independently upgraded none to source-verified; 12,806 records remained unverified at that point.
- One concurrent import/query returned a database statement-timeout 502 and needs targeted performance investigation.

Public-source discovery is not platform-account authorisation and does not grant permission to submit bids or applications.

## Disconnected and approval-gated providers

The eight existing procurement/supplier accounts (AusTender, CanadaBuys/SAP Business Network, Grants.gov, TED, UK Contracts Finder, UK Find a Tender, UNGM and World Bank vendor/eProcure) remain disconnected from Velora. OneForma and Turing are recorded as browser-portal workflows because no public application API route was verified. LinkedIn, HubSpot, DHL and SAP Ariba have documented APIs but require app registration, provider credentials, scopes or approval before connection. GitHub's API is available, but no Velora user-authorised GitHub App grant exists. Some have user-reported registrations or public discovery routes, but no provider-specific third-party OAuth/API submission permission has been established.

No provider is marked connected merely because a registration link, public API or portal is listed. The current registry is searchable but is not yet comprehensive across every global category.

## Security and operational blockers

The live Supabase security advisor reported:

- 14 RLS-enabled tables with no policies; findings include some private-schema tables and several public operational tables. Review the intended service-role-only access paths before changing them.
- 8 SECURITY DEFINER functions callable by authenticated users; review each function's ownership and privilege boundaries.
- Leaked-password protection disabled in Supabase Auth.

These findings predate this connectivity update. No blanket policy or privilege changes were made because that could break worker and owner workflows. They need a separate function-by-function review.

## Revenue status

- Revenue pipeline rows: 8,632 (mostly opportunity pipeline; not booked revenue).
- Verified revenue ledger entries: 0.
- Service offers: 3 drafts, with no published pricing.
- Prospects: 12.
- No confirmed customer order, invoice payment or commission receipt was identified in this audit.

The existing Gmail channel can now be used for individually approved, evidence-backed outreach. Quotes, contracts, scope, financial commitments and payment acceptance remain human-controlled. The Fiverr API access request is in `draft` status in the Developer Access Centre; it has not been submitted. Fiverr requires manual application approval and OAuth 2.0 with mandatory PKCE. Upwork API access is approval-gated and published eligibility includes USD 25,000 lifetime earnings/spend; eligibility is not established for this account.

## Next integration priorities

1. Add and verify a live, owner-approved payment test for the existing Paystack checkout and revenue ledger, without creating a charge or test transaction that costs money.
2. Build provider-specific read connectors for platforms with official public APIs and explicit reuse permission; keep each provider's read and write permissions separate.
3. Add OAuth credentials only after the provider's developer registration and consent screen are approved. Never transfer credentials from ChatGPT or another account.
4. Certify provider-specific write operations with sandbox or no-side-effect tests before enabling them.
5. Expand the searchable registry using official provider URLs, developer documentation, geographic eligibility, permissions and actual integration test evidence.

## Cost and claims

No paid service, subscription, domain, external API credit or financial commitment was added by this work. A 1,000,000-searches-per-second target remains a future benchmark, not a measured capability. Current verified throughput and latency must be measured per source and worker before making scale claims.
