# Velora Commerce Connector Foundation

Last reviewed: 2026-12-17

## Purpose

Velora is being developed as a multi-tenant commerce operations platform that can connect authorized merchant stores, marketplaces, wholesale sourcing networks, suppliers, logistics providers and business systems.

This document distinguishes planned integrations from live connections. No marketplace account is currently authorized by this foundation deployment, and no marketplace tokens are stored by these tables.

## Provider roadmap

- Amazon Selling Partner API (SP-API): marketplace seller/vendor workflows subject to developer registration, role approval, seller authorization and restricted-data permissions.
- Shopify: merchant-authorized app OAuth and explicitly granted scopes.
- Alibaba.com Open Platform: supplier authorization and approved buyer/seller sourcing capabilities.
- eBay Sell APIs: eligible seller listing, inventory, order and fulfilment workflows.
- Walmart Marketplace APIs: eligible seller/solution-provider item, inventory, order, pricing and returns workflows.
- WooCommerce REST API: merchant-generated API credentials; read-only connection first.
- TikTok Shop: Partner Center app approval and supported-market permissions.
- AliExpress: separate evaluation of available API programmes; do not assume Alibaba.com access grants AliExpress access.
- Etsy, BigCommerce, Jumia and Mercado Libre: candidates requiring separate API, country coverage, commercial terms and eligibility review.

## Database foundation deployed

Migration: `commerce_connector_foundation`

Tables are in the existing non-exposed `private` schema:

- `private.commerce_provider_connections`: organization-scoped provider/account metadata, status, granted scopes, region, sync health and a Vault secret ID reference. It intentionally does not contain plaintext tokens.
- `private.commerce_sync_jobs`: idempotent inbound/outbound sync job records, retry limits, scheduling, cursor and sanitized result summaries.
- `private.commerce_integration_audit`: organization-scoped audit events for connector authorization and operations.

All three tables have RLS enabled. Direct `anon` and `authenticated` table privileges are revoked; `service_role` has the backend privileges needed by trusted Edge Functions. These tables are not intended for browser-side access. A backend endpoint must authenticate the user, verify organization membership and role, validate provider OAuth state/scopes, store credentials in Supabase Vault, and write audit records before creating an authorized connection.

## Required implementation sequence

1. Build authenticated connection initiation and callback endpoints for each provider. Use state/nonce validation, PKCE where supported, exact redirect URI allowlists and CSRF protection.
2. Store provider credentials only in Supabase Vault or an equivalently protected server-side secret store. Keep only the Vault secret UUID reference in the connection row. Never return secrets to the browser or commit them to Git.
3. Start with read-only product/catalogue, inventory and order synchronization.
4. Normalize provider payloads into a canonical product, SKU, location, order and fulfilment model while preserving provider IDs and source timestamps.
5. Process webhooks idempotently and reconcile with scheduled pull jobs. Use provider-specific quotas, exponential backoff, dead-letter handling and replay controls.
6. Gate outbound mutations (publishing listings, changing prices/stock, cancelling orders, refunds and shipment confirmations) behind explicit merchant configuration, role checks and audit trails.
7. Add provider sandboxes, contract tests, replay fixtures, load tests and monitoring before enabling production writes.

## Scale and revenue targets

One million tracked records/search results/leads/opportunities is a design objective, not current demonstrated throughput. One million verified opportunities or completed deals is not claimed. The system must measure:
- ingestion volume, source freshness and deduplication rates;
- provider API errors, quota consumption, queue lag and retry/dead-letter rates;
- evidence completeness, geographic relevance and eligibility confidence;
- qualified leads, proposals, conversion, won deals, gross margin and cash collected;
- per-tenant cost, latency, availability and security events.

The $1 billion annual revenue ambition is a business target, not a forecast or guarantee. It requires repeatable customer acquisition, product-market fit, delivery capacity, working capital, provider approvals and verified unit economics. Automation must not fabricate opportunities, submit applications or commit merchants without authorization.

## Official developer starting points

- Amazon SP-API onboarding: https://developer-docs.amazon.com/sp-api/docs/onboarding-overview
- Shopify app authentication: https://shopify.dev/docs/apps/build/authentication-authorization
- Alibaba.com Open Platform: https://openapi.alibaba.com/doc/doc.htm?docId=118729&nodeId=27493
- eBay Sell APIs: https://developer.ebay.com/api-docs/sell/static/overview.html
- Walmart Marketplace APIs: https://developer.walmart.com/us-marketplace/docs/introduction-to-marketplace-apis
- WooCommerce REST API: https://developer.woocommerce.com/docs/apis/rest-api/
- TikTok Shop Partner Center: https://partner.tiktokshop.com/


## Shopify setup and safety gate

The connection-start Edge Function is deployed as version 2. It accepts a signed-in Velora user, verifies that the user owns the workspace or is an administrator, restricts the requested scopes to `read_products` and `read_inventory`, and stores only a SHA-256 hash of a short-lived random OAuth state. The raw state is returned only as part of the provider authorization URL.

**Authorization remains deliberately disabled.** The function checks that `COMMERCE_SHOPIFY_CALLBACK_READY=true` before it will start OAuth. Do not set this flag until the callback has been implemented, reviewed and end-to-end tested. No callback function currently exists, no Shopify client credentials are configured/verified here, and no merchant account is connected.

When the callback implementation is ready, the registered Shopify app callback URL must exactly match:

`https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/commerce-connection-callback`

Before enabling the gate, the callback must:
- validate Shopify's callback HMAC using the app client secret and constant-time comparison;
- validate the shop domain against the original, stored authorization request;
- hash and consume the state exactly once, reject expired/replayed state, and verify provider and redirect URI;
- exchange the authorization code only after those checks;
- securely store the resulting access/refresh credentials in Supabase Vault, with no token returned to the browser or written to logs;
- handle Shopify expiring offline-token rotation safely, including atomic secret replacement and recovery from partial failures;
- verify granted scopes against the requested minimum scopes and persist the authorized connection plus an audit event;
- reject open redirects and unexpected origins, and use no wildcard CORS;
- include tests for invalid HMAC, wrong shop, missing/expired/replayed state, insufficient scopes, token exchange failure and successful Vault persistence.

### Merchant/operator preparation

1. Create the Velora Shopify app in the Shopify developer environment and review Shopify's current app distribution and authorization requirements.
2. Configure the exact callback URL above in the app settings.
3. Keep the app secret private. Add credentials only through the Supabase project's Edge Function Secrets interface; never paste them into chat, HTML, GitHub, or a browser console.
4. Do not authorize a real merchant until the callback and Vault lifecycle pass the tests above.
5. Start with read-only product and inventory access. Add further scopes only for a documented business need and explicit merchant approval.

## Current status

- Database metadata/job/audit foundation: deployed and SQL-verified.
- RLS enabled on all three private tables; direct browser-role privileges revoked.
- Provider OAuth callbacks: not implemented.
- Marketplace credentials: none stored.
- Marketplace synchronization: not active.
- Production listing/order mutation: disabled.
- Public roadmap page: deployed to GitHub Pages; actual marketplace connection still requires account authorization and end-to-end testing.
