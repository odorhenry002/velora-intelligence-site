import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const helper = readFileSync(new URL("../supabase/functions/_shared/outbound-eligibility.ts", import.meta.url), "utf8");
const auto = readFileSync(new URL("../supabase/functions/velora-email-auto-sender/index.ts", import.meta.url), "utf8");
const dispatcher = readFileSync(new URL("../supabase/functions/velora-action-dispatcher/index.ts", import.meta.url), "utf8");
const sql = readFileSync(new URL("../supabase/sql/outbound-email-safety.sql", import.meta.url), "utf8");

test("shared eligibility fails closed when suppression lookup errors", () => {
  assert.match(helper, /if \(suppressionError\) throw new Error/);
});
test("both outbound routes call the shared recipient check before Gmail send", () => {
  const autoCall = auto.indexOf("eligibility = await checkOutboundEligibility");
  const autoSend = auto.indexOf("gmail.googleapis.com/gmail/v1/users/me/messages/send");
  const dispatcherCall = dispatcher.indexOf("eligibility=await checkOutboundEligibility");
  const dispatcherSend = dispatcher.indexOf("gmail.googleapis.com/gmail/v1/users/me/messages/send");
  assert.ok(autoCall >= 0 && autoCall < autoSend);
  assert.ok(dispatcherCall >= 0 && dispatcherCall < dispatcherSend);
});
test("business outreach validates live prospect status and exact recipient", () => {
  assert.match(helper, /from\("global_sales_prospects"\)/);
  assert.match(helper, /normalizeEmail\(prospect.email\) !== recipient/);
  assert.match(helper, /prospect.lead_status !== "approved_to_contact"/);
  assert.match(helper, /prospect.verification_status !== "verified"/);
  assert.match(helper, /prospect.source_url/);
});
test("suppression table is service-role-only and RLS protected", () => {
  assert.match(sql, /enable row level security/i);
  assert.match(sql, /revoke all on table public\.velora_email_suppressions from anon, authenticated/i);
  assert.match(sql, /to service_role/i);
});
test("authenticated users cannot self-verify or self-approve prospect records", () => {
  assert.match(sql, /Prospect verification status can only be changed by privileged review/);
  assert.match(sql, /Contact approval must be granted through the owner-controlled approval workflow/);
  assert.match(sql, /Approved prospect recipient and evidence fields are locked pending privileged review/);
});
test("auto sender retains its policy and daily-cap gates", () => {
  assert.match(auto, /auto_send_enabled/);
  assert.match(auto, /max_auto_emails_per_day/);
  assert.match(auto, /business_outreach/);
});
