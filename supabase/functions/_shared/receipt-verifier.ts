/**
 * Provider-neutral receipt verification boundary.
 *
 * Server-side only. Inputs contain structured evidence metadata, never arbitrary
 * URLs, credentials, cookies, or caller-controlled verification booleans.
 * A provider adapter must be selected from server-owned code/configuration.
 */
export type ReceiptEvidenceInput = {
  providerKey: string;
  providerApplicationId: string;
  expectedNoticeOrJobId: string;
  applicantBindingSha256: string;
  providerReceiptReference: string;
  observedAt: string;
  sourceHost: string;
  evidenceSha256: string;
  adapterVersion: string;
};

export type ProviderReceiptObservation = {
  providerApplicationId: string;
  noticeOrJobId: string;
  applicantBindingSha256: string;
  receiptReference: string;
  providerReceiptId: string;
  providerObservedAt: string;
  evidenceSha256: string;
};

export type ReceiptVerificationResult =
  | { status: "independently_verified"; providerKey: string; adapterVersion: string; sourceHost: string; verifierReference: string; evidenceSha256: string; verifiedAt: string }
  | { status: "candidate_pending_review"; reason: "provider_unavailable" | "provider_timeout" | "stale_evidence" | "ambiguous_evidence" | "unsupported_provider" | "unsupported_evidence" }
  | { status: "rejected"; reason: "applicant_mismatch" | "notice_mismatch" | "application_mismatch" | "receipt_reference_mismatch" | "evidence_digest_mismatch" | "replayed_receipt" | "invalid_input" };

export interface ReceiptProviderAdapter {
  readonly providerKey: string;
  readonly adapterVersion: string;
  readonly sourceHost: string;
  /** Must call only a provider-specific, reviewed read-only endpoint. */
  verify(input: Readonly<ReceiptEvidenceInput>): Promise<ProviderReceiptObservation>;
}

export type ReceiptVerifierOptions = {
  now?: Date;
  maxEvidenceAgeMs?: number;
  /** Server-side replay lookup. Return true only for an already-consumed provider receipt. */
  hasSeenReceipt: (providerKey: string, providerReceiptId: string) => Promise<boolean>;
};

const SHA256 = /^[a-f0-9]{64}$/;
const NONEMPTY = (value: unknown): value is string =>
  typeof value === "string" && value.trim().length > 0 && value === value.trim();

function validInput(input: ReceiptEvidenceInput): boolean {
  return NONEMPTY(input.providerKey) &&
    NONEMPTY(input.providerApplicationId) &&
    NONEMPTY(input.expectedNoticeOrJobId) &&
    SHA256.test(input.applicantBindingSha256) &&
    NONEMPTY(input.providerReceiptReference) &&
    Number.isFinite(Date.parse(input.observedAt)) &&
    NONEMPTY(input.sourceHost) &&
    SHA256.test(input.evidenceSha256) &&
    NONEMPTY(input.adapterVersion);
}

export async function verifyProviderReceipt(
  input: ReceiptEvidenceInput,
  adapter: ReceiptProviderAdapter | null,
  options: ReceiptVerifierOptions,
): Promise<ReceiptVerificationResult> {
  if (!validInput(input)) return { status: "rejected", reason: "invalid_input" };
  if (!adapter || adapter.providerKey !== input.providerKey)
    return { status: "candidate_pending_review", reason: "unsupported_provider" };
  if (adapter.adapterVersion !== input.adapterVersion || adapter.sourceHost.toLowerCase() !== input.sourceHost.toLowerCase())
    return { status: "candidate_pending_review", reason: "unsupported_evidence" };

  const now = options.now ?? new Date();
  const observed = Date.parse(input.observedAt);
  const maxAge = options.maxEvidenceAgeMs ?? 7 * 24 * 60 * 60 * 1000;
  if (observed > now.getTime() || now.getTime() - observed > maxAge)
    return { status: "candidate_pending_review", reason: "stale_evidence" };

  let receipt: ProviderReceiptObservation;
  try {
    receipt = await adapter.verify(Object.freeze({ ...input }));
  } catch (error) {
    const message = error instanceof Error ? error.message.toLowerCase() : "";
    return { status: "candidate_pending_review", reason: message.includes("timeout") ? "provider_timeout" : "provider_unavailable" };
  }

  if (!receipt || !NONEMPTY(receipt.providerReceiptId) || !NONEMPTY(receipt.providerObservedAt))
    return { status: "candidate_pending_review", reason: "ambiguous_evidence" };
  const providerObserved = Date.parse(receipt.providerObservedAt);
  if (!Number.isFinite(providerObserved) || providerObserved > now.getTime() || now.getTime() - providerObserved > maxAge)
    return { status: "candidate_pending_review", reason: "stale_evidence" };
  if (receipt.applicantBindingSha256 !== input.applicantBindingSha256)
    return { status: "rejected", reason: "applicant_mismatch" };
  if (receipt.noticeOrJobId !== input.expectedNoticeOrJobId)
    return { status: "rejected", reason: "notice_mismatch" };
  if (receipt.providerApplicationId !== input.providerApplicationId)
    return { status: "rejected", reason: "application_mismatch" };
  if (receipt.receiptReference !== input.providerReceiptReference)
    return { status: "rejected", reason: "receipt_reference_mismatch" };
  if (receipt.evidenceSha256 !== input.evidenceSha256)
    return { status: "rejected", reason: "evidence_digest_mismatch" };

  let replayed: boolean;
  try {
    replayed = await options.hasSeenReceipt(input.providerKey, receipt.providerReceiptId);
  } catch {
    return { status: "candidate_pending_review", reason: "ambiguous_evidence" };
  }
  if (replayed) return { status: "rejected", reason: "replayed_receipt" };

  return {
    status: "independently_verified",
    providerKey: adapter.providerKey,
    adapterVersion: adapter.adapterVersion,
    sourceHost: adapter.sourceHost,
    verifierReference: receipt.providerReceiptId,
    evidenceSha256: receipt.evidenceSha256,
    verifiedAt: now.toISOString(),
  };
}
