import { verifyProviderReceipt, type ReceiptEvidenceInput, type ReceiptProviderAdapter, type ProviderReceiptObservation } from "./receipt-verifier.ts";

const digest = "a".repeat(64);
const input: ReceiptEvidenceInput = {
  providerKey: "mock-ats",
  providerApplicationId: "app-42",
  expectedNoticeOrJobId: "job-77",
  applicantBindingSha256: "b".repeat(64),
  providerReceiptReference: "submission-900",
  observedAt: "2026-12-25T12:00:00.000Z",
  sourceHost: "sandbox.mock-ats.example",
  evidenceSha256: digest,
  adapterVersion: "mock-v1",
};
const good: ProviderReceiptObservation = {
  providerApplicationId: "app-42",
  noticeOrJobId: "job-77",
  applicantBindingSha256: "b".repeat(64),
  receiptReference: "submission-900",
  providerReceiptId: "receipt-abc",
  providerObservedAt: "2026-12-25T12:00:01.000Z",
  evidenceSha256: digest,
};
function adapter(observation: ProviderReceiptObservation = good): ReceiptProviderAdapter {
  return { providerKey: "mock-ats", adapterVersion: "mock-v1", sourceHost: "sandbox.mock-ats.example", verify: async () => observation };
}
const options = { now: new Date("2026-12-26T00:00:00.000Z"), hasSeenReceipt: async () => false };

Deno.test("verifies a provider response matching applicant, job, application and receipt", async () => {
  const result = await verifyProviderReceipt(input, adapter(), options);
  if (result.status !== "independently_verified") throw new Error("matching provider receipt not verified: " + JSON.stringify(result));
});
for (const [name, patch, reason] of [
  ["wrong applicant", { applicantBindingSha256: "c".repeat(64) }, "applicant_mismatch"],
  ["wrong job", { noticeOrJobId: "job-other" }, "notice_mismatch"],
  ["wrong application", { providerApplicationId: "app-other" }, "application_mismatch"],
  ["wrong receipt reference", { receiptReference: "receipt-other" }, "receipt_reference_mismatch"],
  ["tampered evidence digest", { evidenceSha256: "d".repeat(64) }, "evidence_digest_mismatch"],
] as const) {
  Deno.test("rejects " + name, async () => {
    const result = await verifyProviderReceipt(input, adapter({ ...good, ...patch }), options);
    if (result.status !== "rejected" || result.reason !== reason) throw new Error("expected " + reason + ": " + JSON.stringify(result));
  });
}
Deno.test("rejects replayed provider receipt", async () => {
  const result = await verifyProviderReceipt(input, adapter(), { ...options, hasSeenReceipt: async () => true });
  if (result.status !== "rejected" || result.reason !== "replayed_receipt") throw new Error("replay not rejected");
});
Deno.test("keeps stale evidence pending review", async () => {
  const result = await verifyProviderReceipt({ ...input, observedAt: "2026-12-01T00:00:00.000Z" }, adapter(), options);
  if (result.status !== "candidate_pending_review" || result.reason !== "stale_evidence") throw new Error("stale evidence not held");
});
Deno.test("keeps stale provider-side receipt observations pending review", async () => {
  const result = await verifyProviderReceipt(input, adapter({ ...good, providerObservedAt: "2026-12-01T00:00:00.000Z" }), options);
  if (result.status !== "candidate_pending_review" || result.reason !== "stale_evidence") throw new Error("stale provider observation not held");
});
Deno.test("keeps provider timeout pending review", async () => {
  const broken = { ...adapter(), verify: async () => { throw new Error("provider timeout"); } };
  const result = await verifyProviderReceipt(input, broken, options);
  if (result.status !== "candidate_pending_review" || result.reason !== "provider_timeout") throw new Error("timeout not held");
});
Deno.test("keeps provider outage pending review", async () => {
  const broken = { ...adapter(), verify: async () => { throw new Error("network unavailable"); } };
  const result = await verifyProviderReceipt(input, broken, options);
  if (result.status !== "candidate_pending_review" || result.reason !== "provider_unavailable") throw new Error("outage not held");
});
Deno.test("keeps unsupported provider pending review without invoking an adapter", async () => {
  let calls = 0;
  const result = await verifyProviderReceipt(input, { ...adapter(), providerKey: "other", verify: async () => { calls++; return good; } }, options);
  if (result.status !== "candidate_pending_review" || result.reason !== "unsupported_provider" || calls !== 0) throw new Error("unsupported provider was called");
});
Deno.test("fails closed when replay lookup is unavailable", async () => {
  const result = await verifyProviderReceipt(input, adapter(), { ...options, hasSeenReceipt: async () => { throw new Error("db unavailable"); } });
  if (result.status !== "candidate_pending_review" || result.reason !== "ambiguous_evidence") throw new Error("replay lookup failure did not hold");
});
Deno.test("does not accept malformed hashes or caller-supplied verified flags", async () => {
  const result = await verifyProviderReceipt({ ...input, evidenceSha256: "not-a-hash", independently_verified: true } as ReceiptEvidenceInput, adapter(), options);
  if (result.status !== "rejected" || result.reason !== "invalid_input") throw new Error("malformed evidence accepted");
});
Deno.test("does not perform network access in mock contract tests", async () => {
  let calls = 0;
  const mock = { ...adapter(), verify: async () => { calls++; return good; } };
  await verifyProviderReceipt(input, mock, options);
  if (calls !== 1) throw new Error("mock adapter invocation count unexpected");
});
