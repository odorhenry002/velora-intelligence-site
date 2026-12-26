/**
 * Client-side display guard for payment receipts.
 * Database triggers and server-to-server Paystack verification are authoritative;
 * this helper prevents legacy/manual attestations from being presented as cash.
 */
export function isProviderConfirmedReceipt(row) {
  if (!row || row.entry_type !== "receipt" || row.status !== "verified" || !row.verified_at) return false;
  let evidence = row.evidence_notes;
  if (typeof evidence === "string") {
    try { evidence = JSON.parse(evidence); } catch { return false; }
  }
  if (!evidence || typeof evidence !== "object" || Array.isArray(evidence)) return false;
  const transactionId = evidence.transaction_id;
  const hasTransactionId = typeof transactionId === "number"
    ? Number.isSafeInteger(transactionId) && transactionId > 0
    : typeof transactionId === "string" && /^\d+$/.test(transactionId.trim()) && Number.isSafeInteger(Number(transactionId));
  return evidence.provider === "Paystack"
    && ["server_to_server_success", "owner_reconciliation_server_to_server_success"].includes(evidence.verification)
    && evidence.paystack_domain === "live"
    && hasTransactionId
    && Number.isFinite(Number(row.amount))
    && Number(row.amount) > 0
    && /^[A-Z]{3}$/.test(String(row.currency_code || ""));
}
export function providerReceiptDisplayStatus(row) {
  if (isProviderConfirmedReceipt(row)) return "provider-confirmed";
  if (row?.entry_type === "receipt" && row?.status === "verified") return "legacy verified · excluded from revenue";
  if (row?.entry_type === "receipt" && row?.status === "reported") return "reported · unverified";
  return String(row?.status || "unknown").replaceAll("_", " ");
}
