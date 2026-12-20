import test from "node:test";
import assert from "node:assert/strict";
import { chooseUniqueSentMatch } from "../supabase/functions/velora-email-reply-monitor/core.mjs";
const now = Date.parse("2026-12-20T10:00:00.000Z");
const action = { recipient: "apply@example.com", subject: "Application: Engineer", updated_at: new Date(now).toISOString() };
const msg = (id, to="Hiring Team <apply@example.com>", subject="Application: Engineer", offset=0) => ({
  id, internalDate: String(now + offset),
  payload: { headers: [{name:"To",value:to},{name:"Subject",value:subject}] }
});
test("matches one exact sent message in the send-attempt time window", () => {
  const r = chooseUniqueSentMatch([msg("m1")], action);
  assert.equal(r.status, "matched"); assert.equal(r.message.id, "m1");
});
test("does not match a different recipient or subject", () => {
  assert.equal(chooseUniqueSentMatch([msg("m1","other@example.com")], action).status, "not_found");
  assert.equal(chooseUniqueSentMatch([msg("m2","apply@example.com","Other subject")], action).status, "not_found");
});
test("does not match a sent message outside the send-attempt time window", () => {
  assert.equal(chooseUniqueSentMatch([msg("old","apply@example.com","Application: Engineer",20*60*1000)], action).status, "not_found");
});
test("refuses ambiguous duplicate sent-message matches", () => {
  assert.equal(chooseUniqueSentMatch([msg("m1"),msg("m2")], action).status, "ambiguous");
});
test("requires a valid recipient, subject and attempt timestamp", () => {
  assert.equal(chooseUniqueSentMatch([msg("m1")], {...action, recipient:"bad"}).status, "insufficient_data");
  assert.equal(chooseUniqueSentMatch([msg("m1")], {...action, updated_at:"bad"}).status, "insufficient_data");
});
