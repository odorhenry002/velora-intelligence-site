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
    assert.match(source, /import \{ (?:checkOutboundRecipientSafety|sendWithOutboundSafety)/);
    const guard = Math.max(source.indexOf("await checkOutboundRecipientSafety("), source.indexOf("await sendWithOutboundSafety("));
    const providerSend = source.indexOf("https:\/\/gmail.googleapis.com\/gmail\/v1\/users\/me\/messages\/send");
    assert.ok(guard >= 0, "safety guard must be present");
    assert.ok(providerSend > guard, "Gmail send route must occur after safety guard");
    const blocked = Math.max(source.indexOf("if(!safety.ok)", guard), source.indexOf("if(!guardedSend.ok)", guard));
    assert.ok(blocked > guard && blocked < providerSend, "failed safety result must exit before provider send");
    const blockedBranch = source.slice(blocked, providerSend);
    if (name === "manual dispatcher") {
      assert.match(blockedBranch, /return json\(409,/
        "manual route must return a conflict response when the safety gate blocks");
    } else {
      assert.match(blockedBranch, /continue;/,
        "automatic sender must skip the blocked queue item without reaching Gmail");
      assert.match(blockedBranch, /status:"held"/,
        "automatic sender must hold a blocked queue item");
    }
  });
}

test("prospect approval migration fails closed when required fields are null", async () => {
  const migration = await readFile("supabase/migrations/20261224235000_velora_email_suppressions.sql", "utf8");
  assert.match(migration, /new\.verification_status is distinct from 'verified'/i);
  assert.match(migration, /new\.contact_basis is distinct from 'public_business_contact'/i);
});

test("unmatched Gmail delivery notices enter a review queue without suppressing recipients", async () => {
  const monitor = await readFile("supabase/functions/velora-email-reply-monitor/index.ts", "utf8");
  const migration = await readFile("supabase/migrations/20261224235000_velora_email_suppressions.sql", "utf8");
  const start = monitor.indexOf("async function scanDeliveryNotifications");
  const end = monitor.indexOf("async function accessToken", start);
  assert.ok(start >= 0 && end > start, "delivery scan function must be present");
  const scanner = monitor.slice(start, end);
  assert.match(scanner, /users\/me\/messages\?q=/);
  assert.match(scanner, /velora_email_delivery_review/);
  assert.match(scanner, /automatic_suppression:\s*false/);
  assert.match(scanner, /more_available = Boolean\(listing\.nextPageToken\)/);
  assert.doesNotMatch(scanner, /velora_record_email_suppression/);
  assert.match(migration, /create table if not exists public\.velora_email_delivery_review/i);
  assert.match(migration, /revoke all on table public\.velora_email_delivery_review from public, anon, authenticated/i);
});
