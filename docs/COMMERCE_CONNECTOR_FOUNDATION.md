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


## Canonical commerce data mapping (schema inspection, 2026-12-17)

An information-schema inspection found existing commerce-related tables: `public.store_products`, `public.store_orders`, `public.store_order_fulfilments`, and `public.global_retail_consumer_commerce_records`. Their current shapes do not yet constitute a complete multi-tenant marketplace catalogue/inventory model. Do not repurpose them blindly or create duplicate tables before a migration design and tenant-access review.

### Existing records and intended boundaries

- `store_products` is the Velora-owned storefront catalogue: product name, description, type, slug, NGN-oriented amount/currency and publication flag. Keep merchant-owned third-party listings separate from Velora's own service/product catalogue.
- `store_orders` is the Velora storefront payment-order ledger, with a customer user, product, customer email, amount in kobo, currency, Paystack reference and payment status. Do not merge external marketplace orders into this payment ledger; provider order IDs and payment settlement are not equivalent to Paystack transactions.
- `store_order_fulfilments` tracks fulfilment for existing Velora orders. External channel fulfilment events need provider identity and external order references before they can safely share a model.
- `global_retail_consumer_commerce_records` is a broader sourcing/retail opportunity record, with organisation ownership, product/supplier details, source URL and verification status. It is not a transactional SKU or stock-location ledger.

### Canonical mapping for future adapters

| Canonical concept | Required identity / data | Mapping rule |
| --- | --- | --- |
| Channel account | organization, provider, external account ID, region | Use `commerce_provider_connections`; never infer tenant from provider payload. |
| External product | connection ID, provider product ID, source updated-at | Preserve provider ID and raw source timestamp; upsert idempotently per connection/provider ID. |
| Variant / SKU | external variant ID, SKU, barcode when supplied | Do not treat SKU alone as globally unique; scope identity to provider account. |
| Inventory level | variant, location ID, quantity, provider timestamp | Keep quantities by location and distinguish available, committed, on-hand and incoming when provider supplies them. Never invent missing quantities. |
| External order | connection, provider order ID, currency, totals, status, source timestamps | Keep separate from Velora's Paystack checkout order. Preserve original currency and provider status. |
| Fulfilment | external order/fulfilment IDs, carrier, tracking, status events | Append/retain source events; do not overwrite history with a single inferred status. |
| Source evidence | provider URL/ID, fetched-at, source updated-at, payload hash | Store minimal evidence and redact personal data; apply provider retention and privacy rules. |

### Import invariants

1. Every imported row is tenant-scoped through a verified `commerce_provider_connections.id` and its `organization_id`.
2. Unique keys are provider/account scoped; repeated webhook delivery must not duplicate rows or side effects.
3. Preserve source timestamps, source IDs, raw currency codes and provider status values alongside normalized fields.
4. Record data provenance and sync job IDs so a row can be traced to its import and reconciled.
5. Minimize customer personal data. Do not import restricted buyer data until the provider has granted the required role and the merchant has explicitly authorized the scope.
6. Begin with read-only catalogue and inventory imports. Order data is enabled only after its data-access permissions and retention obligations are reviewed.
7. Never translate an import into a listing publication, price change, stock update, order cancellation, refund or shipment confirmation without a separately approved outbound workflow.

This mapping is a design contract, not a claim that the canonical tables or adapters have been deployed. A migration must first define tenant-safe RLS, unique constraints, retention, deletion handling and reconciliation semantics.

## Canonical catalogue and inventory schema deployed (2026-12-17)

Migration `canonical_commerce_product_inventory` has been applied to production Supabase project `gecptrxvdjwdtlktmmry`.

Deployed private backend tables:
- `private.commerce_products`: tenant- and connection-scoped external products, provider product IDs, source timestamps, source URL and provider payload.
- `private.commerce_variants`: provider-scoped variants, SKU/barcode, optional price and currency, with composite foreign keys tying each variant to the same connection and organization as its parent product.
- `private.commerce_locations`: provider location identities and structured address metadata.
- `private.commerce_inventory_levels`: quantities per variant and location, preserving available/on-hand/committed/incoming as separate nullable source values.

Security verification:
- RLS is enabled on all four tables.
- `anon` and `authenticated` have no direct SELECT privileges; verification returned false for both roles on every table.
- `service_role` has the required backend SELECT and INSERT privileges.
- No public storefront, Paystack order or fulfilment table was altered.
- Composite foreign keys prevent a variant or inventory level from being attached across organizations or provider connections.
- Unique constraints make provider product, variant and location identities idempotent within each connection; inventory is unique per connection/variant/location.

The Supabase advisor reports INFO `rls_enabled_no_policy` for the private backend-only tables. This is intentional for the current service-role-only access model: no browser role is granted table privileges, and no broad user-facing policy was added. Existing unrelated warnings remain: `public.create_organization(text)` is SECURITY DEFINER and executable by authenticated users (previously reviewed as an intentional owner-checked workflow), and leaked-password protection is disabled.

No records were seeded: there are still no merchant connections, and no product/inventory sync is active. These tables are schema foundations only. Provider-specific API adapters, webhook verification, callback token persistence and operational reconciliation remain launch gates.


## Commerce sync queue reliability foundation deployed (2026-12-17)

Migration `commerce_sync_queue_leases_and_payload` has been applied and verified on production.

Additive fields on `private.commerce_sync_jobs`:
- `job_payload`: sanitized connector parameters; never credentials, tokens or unnecessary personal data.
- `priority`: bounded 0–1000, with lower numbers processed first.
- `lease_owner` and `lease_expires_at`: reserved for atomic worker claim/lease handling and abandoned-job recovery.
- `last_attempt_at`, `cancel_requested_at` and `dead_lettered_at`: operational lifecycle timestamps.

Three indexes support ready-job ordering, expired-lease recovery and tenant/status monitoring. Verification confirmed all seven new columns and all three indexes exist. RLS remains enabled; `anon` and `authenticated` still have no direct SELECT access, while `service_role` retains backend SELECT/UPDATE access.

Important implementation boundary: this is the queue data-model foundation, not a running commerce worker. No commerce sync jobs exist, no provider accounts are connected and no audit events have been recorded. Atomic claim/heartbeat/finish operations, provider adapters, callback credential persistence and sandbox tests are still required before any marketplace sync can run. The existing Velora AI task worker processes the separate internal automation queue and must not be represented as a commerce sync worker.


## Atomic commerce sync worker lifecycle deployed (2026-12-17)

Two production migrations now provide the server-side queue lifecycle:
- `commerce_sync_worker_lifecycle`
- `commerce_sync_finish_requires_live_lease`

Service-role-only database operations:
- `public.velora_commerce_claim_sync_jobs(worker_id, limit, lease_seconds)`: atomically recovers expired leases, moves eligible queued work to `processing`, increments attempts, and assigns a bounded lease. It claims only `authorized` connections and only inbound `catalog_import` / `inventory_sync` jobs. It does not claim outbound changes, order/customer imports or unapproved job types.
- `public.velora_commerce_heartbeat_sync_job(job_id, worker_id, lease_seconds)`: extends only a live lease owned by the calling worker and refuses cancellation-requested jobs.
- `public.velora_commerce_finish_sync_job(...)`: requires the same worker to hold an unexpired lease; completes, cancels, schedules exponential-backoff retry, or dead-letters a terminal failure. A successful completion updates the connection's last-sync timestamp.

Security verification:
- All three functions use a fixed empty search path and explicit `service_role` JWT-role checks.
- Execute privilege is false for `anon` and `authenticated`, and true for `service_role`.
- The security advisor does not report these functions; its existing SECURITY DEFINER warning remains limited to the previously reviewed `public.create_organization(text)` function.
- Existing private-table RLS and browser-role restrictions remain unchanged.


The queue also has `public.velora_commerce_enqueue_sync_job(connection_id, job_type, idempotency_key, payload, priority, max_attempts)`. It accepts only authorized connections and inbound catalogue/inventory jobs, enforces bounded payload/priority/retry settings, rejects common credential field names in payloads, and returns the existing job for an identical idempotent request. Reusing a key with different job parameters is rejected. Execute is restricted to `service_role`; a future authenticated Edge Function must perform owner/admin membership checks before calling it. The function does not grant browser users direct queue access.

This deploys atomic queue lifecycle primitives, not an active marketplace worker. No job rows or authorized merchant connections exist yet. The worker endpoint, provider-specific adapters, credential lifecycle, sandbox contract tests and end-to-end sync verification remain outstanding. The existing internal AI task worker is a separate queue and is not the commerce worker.

## Current status

- Database metadata/job/audit foundation: deployed and SQL-verified.
- RLS enabled on all three private tables; direct browser-role privileges revoked.
- Provider OAuth callbacks: not implemented.
- Marketplace credentials: none stored.
- Marketplace synchronization: not active.
- Production listing/order mutation: disabled.
- Public roadmap page: deployed to GitHub Pages; actual marketplace connection still requires account authorization and end-to-end testing.

## Authenticated commerce operations endpoint deployed (2026-12-17)

Supabase Edge Function `commerce-operations` version 1 is deployed with platform JWT verification enabled.

Supported actions:
- `overview`: returns only the selected workspace's provider connection metadata and latest sync-job operational fields; secrets and Vault IDs are not returned.
- `enqueue`: after verifying the signed-in user and workspace owner/admin permission, validates the connection belongs to that workspace and is already `authorized`, then calls the service-role-only safe enqueue RPC.
- Only inbound `catalog_import` and `inventory_sync` jobs are accepted. Payloads must be JSON objects under 32 KB; idempotency keys and priorities are bounded. Outbound listing, pricing, inventory mutation, order changes, refunds and customer-data imports remain disabled.
- Requests are restricted to the Velora GitHub Pages origin, use no-store responses, and never return provider credentials.

Deployment verification: a fresh Edge Function fetch confirmed `commerce-operations` is ACTIVE at version 1 with `verify_jwt=true`. This verifies deployment/source retrieval, not a signed-in browser end-to-end test.

Current operational status remains: no authorized marketplace connections, no queued commerce jobs, no provider adapters and no live marketplace synchronization. The endpoint is an authenticated control plane, not a provider worker. A separate adapter/worker plus provider sandbox tests and an authorized merchant connection are still required.
