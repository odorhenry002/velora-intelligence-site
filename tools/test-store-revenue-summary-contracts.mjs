import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const admin = read("../supabase/functions/store-admin-ops/index.ts");
const webhook = read("../supabase/functions/paystack-webhook/index.ts");

test("store revenue summary is aggregate-only and uses the authenticated workspace", () => {
  const start = admin.indexOf('if(req.method==="GET" && new URL(req.url).searchParams.get("summary")==="1")');
  const end = admin.indexOf('if(req.method==="GET"){', start);
  assert.ok(start >= 0 && end > start, "summary endpoint must precede the full order export");
  const summaryBranch = admin.slice(start, end);
  assert.match(summaryBranch, /summarizeStoreRevenue/);
  assert.match(summaryBranch, /organization_id",orgs\[0\]\.id/);
  assert.doesNotMatch(summaryBranch, /customer_email|user_id|phone|address/);
  assert.doesNotMatch(admin, /fe577b61-ce5a-4a47-9663-32cf9a19b2d7/);
});

test("Paystack webhook resolves the active Velora workspace instead of hardcoding an old tenant ID", () => {
  assert.match(webhook, /from\("organizations"\)/);
  assert.match(webhook, /eq\("name", "VELORA INTELLIGENCE"\)/);
  assert.match(webhook, /organization_id: organization\.id/);
  assert.doesNotMatch(webhook, /fe577b61-ce5a-4a47-9663-32cf9a19b2d7/);
});
