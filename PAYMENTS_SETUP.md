# Velora Store and Paystack checkout

## Approved first-version prices
- Business Research Report — NGN 25,000
- Supplier Research Package — NGN 50,000
- Procurement Support Package — NGN 75,000
- Digital Templates — NGN 5,000 (unpublished until files are ready)
- Business Guides — NGN 10,000 (unpublished until files are ready)
- Premium Digital Toolkit — NGN 20,000 (unpublished until files are ready)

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
- Digital products remain unpublished until real files and a secure delivery entitlement flow are implemented.
- Service payments do not mean scope or delivery date is automatically agreed. Confirm scope and delivery terms with the customer before beginning work.
- The `paystack-webhook` Edge Function is deployed and validates the timestamped `Paystack-Signature` header against `PAYSTACK_WEBHOOK_SECRET`, then independently verifies the transaction amount, currency and reference with Paystack before marking an order paid. Confirm the webhook URL and the matching test/live signing secret in Paystack Dashboard. Refund/reversal handling, automated fulfilment, receipts and customer support workflows are not yet implemented. Do not describe the integration as fully production-hardened until those controls are added and tested.
- Never mark an order paid based solely on a browser redirect or screenshot.


## Verified engineering status — 16 December 2026

- The Paystack initialize and verify Edge Functions are active and require a signed-in Supabase user.
- The Paystack webhook is active at version 8 and now uses the same modern Supabase secret-key resolution as the initialize and verify functions.
- A deployed webhook smoke test with a deliberately invalid signature returned HTTP 401, as expected. This confirms the endpoint rejects forged unsigned requests; it is not a successful Paystack delivery test.
- Unauthenticated checkout initialization and payment verification both returned HTTP 401. This confirms the functions reject requests without a user session.
- Store sign-in now preserves the selected product through authentication, and the payment-return page offers a sign-in continuation that retains the payment reference.
- Five existing orders remain in `pending` status. Do not mark them paid or failed based on their age alone; reconcile each reference against Paystack before launch.
- No authenticated end-to-end test payment has yet been completed. A signed-in owner must run a Paystack test-mode transaction and confirm the order is marked paid by server-side verification/webhook.
- Live mode has not been enabled. Switching to live keys and accepting real customer payments requires explicit owner approval after test-mode reconciliation, refund handling and customer support procedures are ready.
