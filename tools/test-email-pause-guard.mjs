import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { isEmailAutomationPaused } from "../supabase/functions/_shared/email-automation-pause.mjs";

const source = readFileSync(new URL("../supabase/functions/velora-email-auto-sender/index.ts", import.meta.url), "utf8");

test("email sender fails closed unless an operator explicitly releases the server-side pause", () => {
  const pause = source.indexOf('VELORA_EMAIL_AUTOMATION_PAUSED');
  const send = source.indexOf('gmail.googleapis.com/gmail/v1/users/me/messages/send');
  assert.ok(pause >= 0, "server-side emergency pause must exist");
  assert.ok(send > pause, "pause must run before Gmail send");
  assert.ok(source.includes('isEmailAutomationPaused(env("VELORA_EMAIL_AUTOMATION_PAUSED"))'), "sender must apply the shared fail-closed pause predicate");
  assert.ok(source.includes("explicit operator release is required"), "pause response must explain explicit release");
});

test("automatic email is restricted to verified low-risk business outreach", () => {
  assert.ok(source.includes('new Set(["business_outreach"])'), "job applications must remain approval-gated");
  assert.match(source, /prospect_verified!==true/);
  assert.match(source, /contact_basis!=="public_business_contact"/);
  assert.match(source, /risk_level==="high"/);
  assert.match(source, /requires_human_approval/);
  assert.match(source, /approval_required_for_external_messages/);
  assert.match(source, /max_auto_emails_per_day/);
  assert.match(source, /Math\.min\([^\n]*50/);
});


test("pause predicate fails closed for unset, empty, malformed and truthy values", () => {
  for (const value of [undefined, null, "", "true", "TRUE", "yes", "0", " false "]) {
    assert.equal(isEmailAutomationPaused(value), true, `expected ${String(value)} to remain paused`);
  }
  assert.equal(isEmailAutomationPaused("false"), false, "only the exact explicit false string releases the pause");
});
