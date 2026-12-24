import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const cases = [
  ["automatic sender", "supabase/functions/velora-email-auto-sender/index.ts"],
  ["manual dispatcher", "supabase/functions/velora-action-dispatcher/index.ts"],
];

for (const [name, path] of cases) {
  test(name + " checks suppression/live prospect safety before Gmail send", async () => {
    const source = await readFile(path, "utf8");
    assert.match(source, /import \{ checkOutboundRecipientSafety \}/);
    const guard = source.indexOf("await checkOutboundRecipientSafety(");
    const providerSend = source.indexOf("https:\/\/gmail.googleapis.com\/gmail\/v1\/users\/me\/messages\/send");
    assert.ok(guard >= 0, "safety guard must be present");
    assert.ok(providerSend > guard, "Gmail send route must occur after safety guard");
    const blocked = source.indexOf("if(!safety.ok)", guard);
    assert.ok(blocked > guard && blocked < providerSend, "failed safety result must exit before provider send");
  });
}

test("prospect approval migration fails closed when required fields are null", async () => {
  const migration = await readFile("supabase/migrations/20261224235000_velora_email_suppressions.sql", "utf8");
  assert.match(migration, /new\.verification_status is distinct from 'verified'/i);
  assert.match(migration, /new\.contact_basis is distinct from 'public_business_contact'/i);
});
