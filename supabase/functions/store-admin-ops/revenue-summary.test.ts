function assertEquals(actual: unknown, expected: unknown) { if (JSON.stringify(actual) !== JSON.stringify(expected)) throw new Error(`Expected ${JSON.stringify(expected)}, received ${JSON.stringify(actual)}`); }
import { isProviderConfirmedReceipt, summarizeStoreRevenue } from "./revenue-summary.ts";

Deno.test("pending checkout value is not revenue and minor units are converted", () => {
  const summary = summarizeStoreRevenue([
    { id: "pending-1", status: "pending", amount_kobo: 250000, currency_code: "NGN" },
  ], []);
  assertEquals(summary.orders.pending_count, 1);
  assertEquals(summary.orders.pending_amount_by_currency.NGN, 2500);
  assertEquals(summary.revenue.provider_confirmed_receipt_count, 0);
  assertEquals(summary.revenue.provider_confirmed_amount_by_currency, {});
});

Deno.test("only a live server-to-server Paystack receipt with transaction identity counts", () => {
  const good = {
    id: "receipt-1", store_order_id: "paid-1", entry_type: "receipt", status: "verified",
    amount: 100, currency_code: "NGN", verified_at: "2026-12-26T00:00:00Z",
    evidence_notes: JSON.stringify({ provider: "Paystack", verification: "server_to_server_success", paystack_domain: "live", transaction_id: 12345 }),
  };
  const manual = { ...good, id: "manual", evidence_notes: "Owner checked a statement" };
  const testMode = { ...good, id: "test", evidence_notes: { provider: "Paystack", verification: "server_to_server_success", paystack_domain: "test", transaction_id: 12346 } };
  assertEquals(isProviderConfirmedReceipt(good), true);
  assertEquals(isProviderConfirmedReceipt(manual), false);
  assertEquals(isProviderConfirmedReceipt(testMode), false);
  const summary = summarizeStoreRevenue([
    { id: "paid-1", status: "paid", amount_kobo: 10000, currency_code: "NGN" },
  ], [good, manual, testMode]);
  assertEquals(summary.orders.paid_count, 1);
  assertEquals(summary.orders.paid_orders_missing_receipt, 0);
  assertEquals(summary.revenue.provider_confirmed_receipt_count, 1);
  assertEquals(summary.revenue.provider_confirmed_amount_by_currency.NGN, 100);
  assertEquals(summary.revenue.legacy_verified_receipts_excluded, 2);
});

Deno.test("paid orders without provider receipt and unmatched receipts are surfaced", () => {
  const receipt = {
    id: "receipt-1", store_order_id: null, entry_type: "receipt", status: "verified",
    amount: 5, currency_code: "USD", verified_at: "2026-12-26T00:00:00Z",
    evidence_notes: { provider: "Paystack", verification: "owner_reconciliation_server_to_server_success", paystack_domain: "live", transaction_id: "98765" },
  };
  const summary = summarizeStoreRevenue([
    { id: "paid-1", status: "paid", amount_kobo: 500, currency_code: "USD" },
  ], [receipt], true);
  assertEquals(summary.orders.paid_orders_missing_receipt, 1);
  assertEquals(summary.revenue.unmatched_provider_receipt_count, 1);
  assertEquals(summary.truncated, true);
});
