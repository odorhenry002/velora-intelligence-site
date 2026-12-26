import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const rev = read("../global-revenue-intelligence-commission-reconciliation-engine.html");
const sales = read("../commercial-sales-pipeline.html");
const billing = read("../customer-billing-invoice-builder.html");
const portal = read("../customer-portal.html");
const mobile = read("../velora-mobile.html");
const health = read("../global-operations-health.html");
const finance = read("../global-financial-operations-treasury-control.html");

test("revenue intelligence and sales pipeline use shared provider-confirmed receipt logic", () => {
  assert.match(rev, /isProviderConfirmedReceipt/);
  assert.match(rev, /Receipts cannot be manually verified/);
  assert.match(sales, /isProviderConfirmedReceipt/);
  assert.doesNotMatch(sales, /data-verify-receipt|verifyReceipt\(/);
});
test("billing allocations and customer portal display only provider-confirmed receipts", () => {
  assert.match(billing, /filter\(isProviderConfirmedReceipt\)/);
  assert.match(portal, /filter\(isProviderConfirmedReceipt\)/);
  assert.doesNotMatch(billing, /from\(['"]global_revenue_ledger['"]\)\.update\(\{client_id:/);
  assert.doesNotMatch(billing, /linkReceiptButton/);
});
test("mobile and operations health revenue metrics require provider evidence", () => {
  assert.match(mobile, /providerConfirmedRevenueCount/);
  assert.match(mobile, /isProviderConfirmedReceipt/);
  assert.match(health, /filter\(isProviderConfirmedReceipt\)/);
});
test("treasury owner attestations are not labelled as bank-verified revenue", () => {
  assert.match(finance, /owner-attested/i);
  assert.match(finance, /not bank-verified/i);
});
