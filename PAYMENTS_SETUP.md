# Velora payments — secure activation plan

## Current status
The Command Centre's payment records are an internal ledger only. They do not charge customers or move money. Paystack checkout is not live. The account previously showed Test Mode and compliance review pending, so no live-payment activation should be attempted until Paystack confirms approval and the account's live mode is available.

## Required flow
1. Create an order/invoice record on the server with the authoritative amount, currency, customer email and order ID.
2. Server initializes the Paystack transaction using a server-side secret key.
3. Browser receives only the checkout access code or hosted authorization URL.
4. Customer completes checkout on Paystack.
5. Server verifies the transaction reference and checks status, amount, currency, reference and order mapping.
6. A signed Paystack webhook is validated on the raw request body; only confirmed successful events update the order as paid.
7. Fulfilment happens once, idempotently, after server verification.

## Secrets and controls
- Store Paystack secret and webhook signing secrets only in Supabase Edge Function secrets.
- Never put a secret key in HTML, JavaScript, GitHub, a browser local-storage value or ChatGPT.
- Never trust a browser redirect as proof of payment.
- Do not let a customer supply or override the amount; read it from the server-side order record.
- Add unique transaction references, duplicate-event protection, audit logs, refund/reversal handling, rate limits and test/live environment separation.
- Test with Paystack test credentials first. Switch to live only after compliance approval, webhook verification and end-to-end tests.

## Paystack official implementation guidance
- Build checkout: https://paystack.com/docs/v2/payments/online/quickstart
- Verify payments: https://paystack.com/docs/payments/verify-payments/
- Webhooks and signature validation: https://paystack.com/docs/payments/webhooks/

## Next activation gate
Do not connect live payment until the Paystack account is approved and the user explicitly authorizes a test transaction flow. This document is an architecture plan, not a claim that payments are enabled.
