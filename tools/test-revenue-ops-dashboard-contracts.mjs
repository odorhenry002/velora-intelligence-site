import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const page=readFileSync(new URL("../global-income-command-centre.html",import.meta.url),"utf8");

test("existing income command centre contains a read-only revenue operations snapshot",()=>{
  assert.match(page,/id="revenue-operations-control-centre"/);
  assert.match(page,/store-admin-ops\?summary=1/);
  assert.match(page,/organization_members/);
  assert.match(page,/m\.role==='owner'/);
  for(const table of ["global_revenue_pipeline","global_sales_prospects","velora_service_proposals","global_revenue_channels","clients","commercial_deals","commercial_contracts","commercial_proposals"]) assert.ok(page.includes(table),table+" count missing");
  assert.match(page,/provider_confirmed_amount_by_currency/);
  assert.match(page,/pending_amount_by_currency/);
  assert.match(page,/Pending checkout value, unverified opportunities and draft proposals are not revenue/);
});

test("revenue operations dashboard is read-only and links to existing Velora modules",()=>{
  assert.doesNotMatch(page,/\.from\([^)]*\)\.(insert|update|upsert|delete)\(/);
  assert.match(page,/store-revenue-delivery-control\.html/);
  assert.match(page,/commercial-sales-pipeline\.html/);
  assert.match(page,/global-operations-health\.html/);
});
