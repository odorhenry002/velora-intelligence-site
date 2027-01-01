# Velora global connectivity audit — 22 December 2026

## Executive status

This audit covers the live GitHub repository, Supabase project and Vercel production deployment. It distinguishes discovery, account registration, Velora authorisation, tested API operations and actual external outcomes.

- Repository: `odorhenry002/velora-intelligence-site`, default branch `main`.
- Supabase project: `gecptrxvdjwdtlktmmry`.
- Production: `https://velora-intelligence-site.vercel.app`.\n- Latest audited commit: `dab0a5a6256ebf84542a5192e712182578c344ed`; matching Vercel production deployment: READY.
- Repository tree inspected: 290 tracked files.
- Public database inventory inspected: more than 130 application, commercial, sector and operations tables/views.
- Provider account registry: 20 rows. Gmail is the only verified live user-authorised external connection; the other 19 are disconnected, approval-gated or discovery-only.
- Portal connectors: 14 records; all remain manual-fallback and disabled.
- Global revenue channels: 12 records. Four are enabled for discovery, but still require permission/verification review.
- Revenue pipeline: 8,632 records. Verified revenue ledger: 0. Pipeline records are not cash receipts.
- Store catalogue: three published service products — Business Research Report (₦25,000), Procurement Support Package (₦75,000), Supplier Research Package (₦50,000). Three digital products remain unpublished.
- Paystack orders: 10 pending orders totalling ₦250,000. No paid order was identified; pending orders are not revenue.
- Separate global service-offer pipeline: three drafts requiring owner approval. Sales prospects: 12.

## Verified working integration: Google Gmail

The Gmail integration is a real provider connection, not a directory entry.

- Account: `odorhenry56@gmail.com`.
- The authorization-code flow uses PKCE S256 with a short-lived, one-time verifier stored alongside hashed OAuth state. The callback validates and consumes state once before token exchange.
- Refresh-token material is encrypted server-side in `velora_gmail_connections`. Token-refresh workers now persist any newly issued refresh token encrypted.
- An owner-only disconnect function calls Google's revocation endpoint and deletes Velora's local encrypted token only after Google confirms revocation.
- The scheduled reply monitor successfully checked three tracked threads on 22 December with zero API errors.
- Gmail Sent search independently confirmed two business-outreach messages accepted by Gmail on 20 December, plus one internal diagnostic message.
- Five older send attempts remain uncertain. The system did not retry them automatically.
- Gmail provider acceptance does not establish recipient delivery, a reply, a contract or revenue.

### Gmail changes deployed

1. Added Gmail to `velora_platform_account_registry` using its existing encrypted OAuth connection and actual provider-operation evidence.
2. Added Vercel production to the Gmail OAuth CORS allowlist and changed the callback's default return destination to the Vercel Action Centre. `VELORA_ACTION_CENTRE_URL` can override it server-side.
3. Added refresh-token rotation persistence and owner-controlled provider revocation/local token deletion.
4. Added an explicit Gmail connection test/sync control in the Action Centre.
5. Synced deployed Edge Function sources into the repository and documented JWT modes in `supabase/config.toml`.

## External email safety

The live workspace previously allowed automatic external email without per-message approval, up to 50 messages per day. The policy is now:

- Email workflow enabled: yes, for approved manual sending.
- Automatic sending: disabled.
- Per-message external approval: required.
- Automatic email limit: zero.
- Automatic negotiation: disabled.

The scheduled sender was also hardened in code to refuse sending whenever the workspace policy requires per-message approval. A subsequent scheduled run returned HTTP 200 with `skipped=true`, `sent=0`, and the approval-policy reason. The five uncertain historical attempts remain untouched.

## Global provider registry and developer access

The searchable Account & Connection Centre now contains 20 provider records across procurement, grants, employment, freelance, AI training, marketplaces, payments, logistics, industrial suppliers, CRM/sales, marketing, cloud/productivity and software development.

The current 20 records are:
- Procurement/supplier portals: AusTender, CanadaBuys/SAP Business Network, Grants.gov, TED, UK Contracts Finder, UK Find a Tender, UNGM and World Bank Vendor/eProcure.
- Connected: Google Gmail.
- Freelance: Upwork and Fiverr.
- Employment: Turing.
- AI training/data: OneForma.
- Marketplace/ecommerce: Shopify.
- Payments: Paystack.
- Marketing: LinkedIn.
- CRM/sales: HubSpot.
- Logistics: DHL Developer Portal.
- Industrial: SAP Ariba Developer Portal.
- Software development: GitHub.

API availability is not the same as Velora authorisation:
- Fiverr's official API requires a manual developer-access application and OAuth 2.0 with mandatory PKCE. A request is prepared as a draft in the Developer Access Centre; it has not been submitted.
- Upwork API access is approval-gated, requires at least USD 25,000 lifetime earnings/spend plus other account checks, and is limited to personal/internal use; Upwork states commercial API use is not supported. Do not use it as Velora's multi-user commercial connector. Fiverr refresh tokens are replaced on every refresh, so any future adapter must atomically store the replacement before another API call.
- LinkedIn product permissions and enterprise programs require provider approval for most APIs.
- HubSpot offers scoped public-app OAuth and recommends its newer OAuth v3 token endpoints.
- Shopify Admin API access is scope-controlled.
- DHL API access requires a developer application and provider-issued API credentials; individual API instances may remain pending until onboarding is complete.
- SAP Ariba API use requires a developer account and application, with organization/customer prerequisites.
- OneForma and Turing are recorded as browser-portal workflows because no public API route for application submission was verified.
- GitHub's official API exists, but no separate Velora GitHub App/OAuth grant has been authorised. The existing GitHub-to-Vercel deployment connection is separate.

The registry is searchable and contains official account/developer links and permission states, but it is not yet comprehensive across every global platform.

### Developer Access Centre

Added:
- `velora_provider_access_requests` table with RLS, owner-only approval/update, provider receipt/reference fields and no raw credential storage.
- `developer-access-centre.html` to prepare drafts, record owner approval, record provider submission references and track provider responses.
- One Fiverr Public API access request in `draft` status. It has not been sent or submitted.
- The form is linked to Fiverr's official access request page.

## Paystack and the revenue workflow

Velora already contains Paystack transaction initialisation, verification and signed-webhook code. The store currently has 10 pending orders totalling ₦250,000; none was verified as paid. No payment is counted as revenue.

Added an owner-authenticated `velora-paystack-health-check` function and an Account Centre control:
- Calls Paystack's read-only `GET /transaction/totals` endpoint.
- Does not create a payment, transaction, order or charge.
- Identifies whether the configured server-side key is test or live without returning the key.
- Updates the Paystack registry status only after a successful provider response.
- Requires the signed-in workspace owner.

This check has not yet been run from the signed-in Account Centre. Paystack credentials and live payment success therefore remain unverified. If the secret is missing or invalid, the function reports that fact without exposing the key.

## Existing public-source discovery

Scheduled public-source discovery operates separately from platform-account authorisation. A 22 December 00:30 UTC snapshot showed:

- Remote OK and Himalayas: 119 records examined; 1 inserted; 118 already existed; Jobicy skipped.
- FreeTender: 200 items examined; 2 inserted; records remained unverified.
- TED: 100 notices examined; all already existed.
- Grants.gov: 1,352 records examined; all already existed.
- World Bank dataset: a 12,000-record batch was processed; 3,131 valid records were already present.
- UK Find a Tender and Contracts Finder public OCDS feeds returned HTTP 200.
- The source verifier checked 10 records and independently upgraded none to source-verified; 12,806 records remained unverified at that point.
- One concurrent import/query returned a database statement-timeout 502 and needs targeted performance investigation.

Public-source discovery does not grant permission to submit bids, job applications or supplier responses.

## Security and operational blockers

The live Supabase security advisor reported:
- 14 RLS-enabled tables with no policies. Findings include private-schema tables and several public operational tables; intended service-role-only paths need review.
- Eight SECURITY DEFINER functions callable by authenticated users; review ownership and privilege boundaries individually.
- Leaked-password protection disabled in Supabase Auth.

These findings predate this update. No blanket privilege changes were made because they could break existing worker and owner workflows. They require a separate function-by-function security review.

## Revenue status

- Opportunity/revenue pipeline rows: 8,632; most remain discovered/unverified.
- Verified revenue ledger entries: 0.
- Published store products: three service products; the three separate global service-offer records remain drafts.
- Pending Paystack orders: 10, totalling ₦250,000; none verified paid.
- Sales prospects: 12.
- No confirmed customer contract, invoice payment or commission receipt was identified in this audit.

The existing Gmail channel can be used for individually approved, evidence-backed outreach. Quotes, contracts, scope, financial commitments and payment acceptance remain human-controlled.

## Next integration priorities

1. Run the no-charge Paystack read-only health check from Account & Connection Centre. If credentials are missing or invalid, configure them only in Supabase Edge Function secrets.
2. Submit the prepared Fiverr API access request only after the workspace owner reviews and approves it; record the provider receipt.
3. Build provider-specific read connectors for official public APIs with explicit reuse permission. Keep read and write permissions separate.
4. Add provider OAuth credentials only after developer registration and consent-screen approval. Never transfer credentials from ChatGPT or another account.
5. Certify provider-specific write operations using sandbox or no-side-effect tests before enabling them.
6. Continue expanding the searchable registry with official provider URLs, developer documentation, geographic eligibility, permissions and real integration test evidence.

## Cost and claims

No paid service, subscription, domain, external API credit or financial commitment was added by this work. One million searches per second remains a future load-testing target, not a measured capability. Throughput, latency, errors, cost and source coverage must be measured before making scale claims.
