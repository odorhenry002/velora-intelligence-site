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
6. Open `store.html`, sign in, and test the checkout flow using Paystack Test Mode credentials before any real payment.
7. Only switch to live checkout after a successful end-to-end test and explicit owner approval.

## Security and limitations
- The browser never supplies the amount. The server reads the published product amount from the database.
- Orders are created and updated by trusted Edge Functions using Supabase's server-side service role environment variable; customers can only read their own orders.
- The browser return page is not proof of payment. The verify function calls Paystack directly and checks success, reference, exact amount and currency.
- The first version accepts NGN only and currently publishes service products only.
- Digital products remain unpublished until real files and a secure delivery entitlement flow are implemented.
- Service payments do not mean scope or delivery date is automatically agreed. Confirm scope and delivery terms with the customer before beginning work.
- A signed webhook, refunds/reversals, automated fulfilment, receipts and customer support workflow are not yet implemented. Do not describe the integration as fully production-hardened until those controls are added and tested.
- Never mark an order paid based solely on a browser redirect or screenshot.
