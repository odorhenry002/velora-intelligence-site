# Velora Store and Paystack checkout

## Approved first-version prices
- Business Research Report — NGN 25,000
- Supplier Research Package — NGN 50,000
- Procurement Support Package — NGN 75,000
- Procurement & Supplier Sourcing Toolkit — NGN 5,000 (draft; unpublished pending private file delivery)
- Tender & Opportunity Tracker Toolkit — NGN 10,000 (draft; unpublished pending private file delivery)
- Velora Complete Business & Freelance Toolkit — NGN 20,000 (draft; unpublished pending private file delivery)

## Implemented source files
- `backend/supabase/store-payments.sql`: product catalogue and customer order tables with RLS.
- `supabase/functions/paystack-initialize/index.ts`: authenticated checkout initialization; server reads product price.
- `supabase/functions/paystack-verify/index.ts`: checks Paystack transaction status, reference, exact amount and currency before marking an order paid.
- `store.html`: published service catalogue and sign-in-gated checkout.
- `payment-return.html`: calls the server verifier after Paystack redirects back.

## Setup steps
1. Run `backend/supabase/store-payments.sql` in Supabase SQL Editor.
2. Confirm the existing Edge Function secret `PAYSTACK_SECRET_KEY` is present. Never paste it into HTML, GitHub, or chat.
3. In Supabase Edge Functions, deploy `paystack-initialize` from `supabase/functions/paystack-initialize/index.ts`.
4. Deploy `paystack-verify` from `supabase/functions/paystack-verify/index.ts`.
5. Keep both functions protected by JWT verification. They require a signed-in Supabase user.
6. Confirm `PAYSTACK_WEBHOOK_SECRET` is configured for the active Paystack mode and set the webhook URL to `https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/paystack-webhook` in Paystack Dashboard.
7. Open `store.html`, sign in, and test checkout using Paystack Test Mode credentials. Confirm the return verifier and webhook both update the matching order only after Paystack confirms success.
8. Only switch to live checkout after a successful end-to-end test, live-mode key and signing-secret configuration, webhook delivery test, and explicit owner approval.

## Security and limitations
- The browser never supplies the amount. The server reads the published product amount from the database.
- Orders are created and updated by trusted Edge Functions using the Supabase server-side secret-key environment (modern named secret keys, with legacy fallback); customers can only read their own orders.
- The browser return page is not proof of payment. The verify function calls Paystack directly and checks success, reference, exact amount and currency.
- The first version accepts NGN only and currently publishes service products only.
- Public files under `digital-products/` are free preview resources only. The three digital products are unpublished until private file storage, paid customer entitlements and a secure delivery process are implemented. Do not charge customers for public preview files.
- Service payments do not mean scope or delivery date is automatically agreed. Confirm scope and delivery terms with the customer before beginning work.
- The `paystack-webhook` Edge Function is deployed and verifies the timestamped `paystack-signature` header (with a legacy `x-paystack-signature` compatibility path), then independently verifies transaction success, live domain, reference, exact amount and currency with Paystack before marking an order paid. Confirm the webhook URL and matching live signing secret in Paystack Dashboard. It creates an internal fulfilment queue record; actual delivery remains manual. Automated refunds/reversals, customer-facing receipt delivery and a complete customer-support workflow are not yet implemented. Do not describe the integration as fully production-hardened until those controls are added and tested.
- Never mark an order paid based solely on a browser redirect or screenshot.


## Verified engineering status — 16 December 2026

- The Paystack initialize and verify Edge Functions are active and require a signed-in Supabase user.
- The Paystack webhook is active at version 8 and now uses the same modern Supabase secret-key resolution as the initialize and verify functions.
- A deployed webhook smoke test with a deliberately invalid signature returned HTTP 401, as expected. This confirms the endpoint rejects forged unsigned requests; it is not a successful Paystack delivery test.
- Unauthenticated checkout initialization and payment verification both returned HTTP 401. This confirms the functions reject requests without a user session.
- Store sign-in now preserves the selected product through authentication, and the payment-return page offers a sign-in continuation that retains the payment reference.
- The latest 17 December database audit found seven orders in `pending` status totalling NGN 175,000, zero paid orders, zero store receipt entries in `global_revenue_ledger`, and zero fulfilment records. Pending checkout attempts are not revenue. Reconcile each reference against Paystack; do not mark old pending orders paid or failed based on age.
- No successful authenticated end-to-end payment was evidenced in the database audit. The Paystack merchant account has been approved for live transactions according to the owner, but account approval alone does not prove that the deployed checkout secret and webhook signing secret are configured for live mode or that a customer payment has completed. Verify the matching live-mode server secrets and webhook delivery before relying on real customer payments.
- Payment verification and the signed webhook now create an idempotent delivery-queue record for a paid order. The owner-only Revenue & Delivery Control page can record the service/digital type, due date, handover details and acceptance status. Actual delivery remains manual. The Store asks service buyers to confirm scope before payment. Refund/reversal handling, private digital delivery and a complete customer-support workflow still need implementation and testing.


## Current production status — 26 December 2026

This section supersedes the 17 December order-count snapshot above. It is a read-only database and deployed-function inventory; no test payment or live customer transaction was performed.

- Deployed Edge Functions are ACTIVE: `paystack-initialize` v19 (JWT required), `paystack-verify` v22 (JWT required), `paystack-webhook` v18 (provider signature required; JWT disabled as expected for a webhook), and `store-admin-ops` v12 (JWT required).
- Current production data: 10 orders are `pending`, total NGN 2,500; 0 paid orders; 0 fulfilment records; 0 rows in `global_revenue_ledger`; 0 invoice payment allocations; 0 client records. Pending checkout value is not revenue. Confirmed paid revenue is NGN 0 on this snapshot.
- The deployed webhook verifies the signed raw request and independently verifies the Paystack transaction against the order, including `domain = live`, reference, amount and currency. Its code writes a provider-evidence ledger receipt idempotently. No successful live payment has been evidenced in the production tables.
- The deployed `store-admin-ops` v12 reconciliation path verifies live Paystack transaction details and queues fulfilment, but does not yet write the corresponding `global_revenue_ledger` receipt. Draft PR #83 adds that idempotent ledger write, aligns the Vercel/Pages CORS allowlist, resolves the current workspace dynamically rather than hardcoding a historical tenant ID, and exposes a PII-free aggregate summary for the existing Global Income Command Centre. These changes are not deployed.
- The deployed `store-admin-ops` v12 CORS allowlist currently accepts only the legacy `https://odorhenry002.github.io` origin. The Vercel production origin is not currently allowed by that deployed function. Do not treat the Vercel Revenue & Delivery page as live-verified until the reviewed CORS fix is deployed and tested.
- The provider-confirmed receipt migration and invoice-allocation guard are in a separate draft PR #84 and are not applied to production. Until reviewed and staged, do not manually mark receipts verified or allocate a manually attested receipt as a payment.
- The current production database has no customer records. Paystack store receipts are therefore not linked to a CRM client record; they can still be provider-confirmed cash receipts, but customer-portal allocation must wait for a secure server-side client-mapping workflow.
- Live secret values were not read or displayed. The presence and mode of the deployed Paystack signing secret were not independently verified in this audit. Merchant-account approval does not prove a completed live payment.

**Operational decision:** Paystack code is deployed, but live revenue collection is **NOT LIVE VERIFIED**. Keep the test/live secret separation, use no manual payment-status overrides, and do not count pending orders or owner-attested treasury entries as revenue.