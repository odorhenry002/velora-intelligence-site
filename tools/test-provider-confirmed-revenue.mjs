import test from "node:test";
import assert from "node:assert/strict";
import { isProviderConfirmedReceipt, providerReceiptDisplayStatus } from "../assets/js/provider-confirmed-revenue.mjs";

const base = {
  entry_type: "receipt",
  status: "verified",
  verified_at: "2026-12-26T01:00:00.000Z",
  amount: 100,
  currency_code: "NGN",
  evidence_notes: JSON.stringify({
    provider: "Paystack",
    verification: "server_to_server_success",
    paystack_domain: "live",
    transaction_id: 12345,
  }),
};

test("accepts only a live server-to-server Paystack receipt with transaction identity", () => {
  assert.equal(isProviderConfirmedReceipt(base), true);
  assert.equal(providerReceiptDisplayStatus(base), "provider-confirmed");
});

test("accepts owner reconciliation evidence only when provider domain is live", () => {
  const row = { ...base, evidence_notes: { provider: "Paystack", verification: "owner_reconciliation_server_to_server_success", paystack_domain: "live", transaction_id: "12345" } };
  assert.equal(isProviderConfirmedReceipt(row), true);
});

test("rejects test mode, wrong provider, manual evidence, missing IDs and malformed evidence", () => {
  const cases = [
    { ...base, evidence_notes: { ...JSON.parse(base.evidence_notes), paystack_domain: "test" } },
    { ...base, evidence_notes: { ...JSON.parse(base.evidence_notes), provider: "Manual" } },
    { ...base, evidence_notes: { note: "Owner checked bank statement" } },
    { ...base, evidence_notes: { ...JSON.parse(base.evidence_notes), transaction_id: null } },
    { ...base, evidence_notes: "not-json" },
    { ...base, verified_at: null },
    { ...base, status: "reported" },
    { ...base, entry_type: "invoice" },
    { ...base, amount: 0 },
    { ...base, currency_code: "naira" },
  ];
  for (const row of cases) assert.equal(isProviderConfirmedReceipt(row), false);
});

test("legacy verified receipts remain visibly excluded from revenue", () => {
  const row = { ...base, evidence_notes: "Owner manually checked; no provider response" };
  assert.equal(isProviderConfirmedReceipt(row), false);
  assert.equal(providerReceiptDisplayStatus(row), "legacy verified · excluded from revenue");
});
