import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const source = readFileSync(new URL("../supabase/functions/velora-email-reply-monitor/index.ts", import.meta.url), "utf8");
const start = source.indexOf("const reconciliation =");
const end = source.indexOf("const summary =", start);
assert.ok(start >= 0 && end > start, "uncertain-send reconciliation block must be present");
const block = source.slice(start, end);

test("a unique Gmail Sent match is review evidence, never automatic execution", () => {
  assert.match(block, /review_candidates\+\+/);
  assert.match(block, /Human-review only/);
  assert.doesNotMatch(block, /from\(["\']velora_action_requests["\']\)[\s\S]*?\.update\(/);
  assert.doesNotMatch(block, /status\s*:\s*["\']executed["\']/);
  assert.doesNotMatch(block, /velora_portal_submission_attempts/);
  assert.doesNotMatch(block, /velora_action_audit/);
  assert.doesNotMatch(block, /job_applications/);
});
