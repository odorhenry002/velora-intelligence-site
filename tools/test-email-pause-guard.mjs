import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const source = readFileSync(new URL("../supabase/functions/velora-email-auto-sender/index.ts", import.meta.url), "utf8");

test("email sender has a default-on server-side pause before any send processing", () => {
  const pause = source.indexOf('VELORA_EMAIL_AUTOMATION_PAUSED');
  const send = source.indexOf('gmail.googleapis.com/gmail/v1/users/me/messages/send');
  assert.ok(pause >= 0, "server-side pause flag must exist");
  assert.ok(send > pause, "pause must run before the Gmail send operation");
  assert.ok(source.includes('if(env("VELORA_EMAIL_AUTOMATION_PAUSED") !== "false")'), "pause must be active unless explicitly switched off");
});

test("email sender still enforces workspace communication approval policy after the pause is lifted", () => {
  assert.match(source, /approval_required_for_external_messages/);
  assert.match(source, /!policy\?\.email_enabled/);
  assert.match(source, /!policy\?\.auto_send_enabled/);
});
