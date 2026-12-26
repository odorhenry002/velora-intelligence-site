# Provider-confirmed revenue and receipt integrity

## Recognition rule

Velora counts a receipt as collected revenue only when all of the following are true:

- `entry_type = 'receipt'` and `status = 'verified'`.
- The server has a provider verification timestamp.
- Structured evidence identifies Paystack, the live domain, an accepted server-to-server success path and a positive numeric transaction ID.
- Amount is positive and currency is a three-letter uppercase code.

A user-entered note, screenshot, URL, owner attestation, test-mode transaction, pending order or browser-supplied status is not provider-confirmed revenue.

## Trust boundaries

- `paystack-webhook` verifies the signed raw webhook body and independently verifies the transaction with Paystack before updating the order and writing an idempotent ledger receipt.
- `store-admin-ops` owner reconciliation independently checks the Paystack transaction, requires the live domain and records the owner actor in the receipt evidence.
- The database trigger is authoritative: authenticated users cannot promote a receipt; trusted service-role writes must carry valid live Paystack evidence.
- Verified receipt rows are immutable. Refunds, reversals and corrections must be separate auditable entries, not edits to the original receipt.
- Invoice allocations lock the invoice and receipt rows, require the same organisation, customer and currency, enforce positive amounts and allocation ceilings, and now require provider-confirmed receipt evidence.
- Existing invoice allocations are preserved. Legacy allocated manual receipts remain visible to workspace operators for audit but cannot be newly allocated or shown as provider-confirmed cash to a customer portal.
- Customer portal receipt visibility requires both a client portal grant and provider-confirmed evidence.

## UI behaviour

The Revenue Intelligence and Commercial Sales surfaces use the shared `assets/js/provider-confirmed-revenue.mjs` display guard. Mobile operations and Operations Health apply the same guard to receipt counts and collected totals. Customer Billing only offers provider-confirmed receipts already mapped to the selected customer. Direct browser edits to verified receipt rows are removed.

The Treasury Control page is a separate owner-attested cash-planning register. Its `verified` database value means owner-attested only; the UI labels it as not bank-verified. It must not be added to Paystack-confirmed revenue totals.

## Production snapshot — 26 December 2026

Read-only Supabase inventory:

- 10 store orders pending, with NGN 250,000 pending checkout value.
- 0 paid orders, 0 fulfilment rows, 0 global revenue ledger rows, 0 invoice payment allocations and 0 CRM client records.
- Therefore provider-confirmed revenue is NGN 0 on this snapshot. Pending checkout value is not revenue.
- Paystack webhook and verification Edge Functions are deployed and active, but no successful live payment has been evidenced in production data.
- The deployed `store-admin-ops` function does not yet write a ledger receipt during owner reconciliation and its current CORS allowlist does not include the Vercel production origin. Draft PR #83 prepares those fixes.
- The receipt guard migration and revenue-surface changes in this PR are not applied to production.

## Verification limitations

The included PostgreSQL 17 test harness validates the migration logic against a disposable synthetic schema, including allocation trigger behaviour and RLS. It is not a production clone and is not evidence that the migration is safe against the complete deployed schema. A realistic staging/clone rehearsal, independent security review and exact-head CI are still required before merge or production migration.

No live payments, customer communications, purchases, deployments or production data mutations were performed for this work.
