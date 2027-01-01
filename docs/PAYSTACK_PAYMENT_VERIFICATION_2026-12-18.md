# Paystack Payment Verification — 18 December 2026

The Paystack merchant account is approved and live. This confirms merchant-account activation, not a completed customer transaction or end-to-end payment test.

## Deployed components

| Component | Version | Status |
|---|---:|---|
| `paystack-initialize` | v9 | ACTIVE |
| `paystack-verify` | v12 | ACTIVE |
| `paystack-webhook` | v13 | ACTIVE |

The live initialization function has returned successful HTTP 200 responses in prior checkout attempts. The verification path checks authenticated order ownership and matches the Paystack reference, integer amount, currency and live transaction domain before marking an order paid.

## Webhook hardening completed

Webhook v13 was deployed with these changes:

- Verifies the exact raw request bytes rather than re-encoding parsed text.
- Supports the current timestamped `Paystack-Signature` header.
- Supports the legacy `X-Paystack-Signature` HMAC-SHA512 header as a fallback when the new header is absent.
- Prefers `PAYSTACK_LIVE_WEBHOOK_SECRET`, with the existing `PAYSTACK_WEBHOOK_SECRET` retained as a compatibility fallback.
- Continues server-to-server transaction verification before any order, fulfilment or revenue-ledger update.

A synthetic local HMAC test passed for both signature formats and rejected a tampered payload. An unsigned synthetic webhook request to the deployed endpoint returned HTTP 401 as expected and made no order or revenue changes.

**Not yet verified:** no valid signed Paystack webhook has been exercised end to end.

## Current financial state

| Metric | Verified value |
|---|---:|
| Store orders | 7 |
| Pending orders | 7 |
| Paid orders | 0 |
| Pending order value | ₦175,000 |
| Revenue-ledger entries | 0 |
| Fulfilment records | 0 |

Pending orders are not sales, collected money or revenue. No live customer charge was made during this review.

## Test-mode blocker

The current store checkout and verification flow is live-domain-only. The verifier requires `domain=live`; it does not yet provide an isolated test-order mode with separate test credentials and test-only reconciliation. Do **not** replace the live secret key with a test key: that would interrupt live checkout and could create inconsistent payment states.

To complete an end-to-end test safely, Velora needs an isolated test harness that uses a Paystack test secret key and test webhook signing secret, records test transactions separately from customer orders and the live revenue ledger, and simulates fulfilment without issuing real downloads or deliveries. The test credentials must be entered directly into Supabase Edge Function Secrets, never into GitHub or chat.

## Multi-tenant commerce limitation

The current `store_products` and `store_orders` tables do not carry seller `organization_id` fields, and payment reconciliation writes to the current Velora organization. This is a single-tenant storefront design. Before enabling multi-tenant seller storefronts, add seller-organization scoping to products, orders, fulfilment and ledger writes, then test cross-tenant isolation.

## Release gate

Do not mark payments complete until a controlled test checkout, valid test webhook, server-side verification, idempotent reconciliation and test-only fulfilment simulation all pass. A live customer transaction requires explicit approval and must never be used as a casual test.


## Merchant account status update — 18 December 2026

The merchant account is approved/live. The live Edge Functions remain initialize v9, verify v12 and webhook v13. Database state still shows 7 pending orders, 0 paid orders, 0 revenue-ledger entries and 0 fulfilment records. No signed transaction or live customer charge was created during this review. Keep the release gate unchanged until a genuine signed transaction is reconciled and fulfilment is verified.
