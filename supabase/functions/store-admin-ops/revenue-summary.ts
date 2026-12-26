export type StoreOrderSummaryRow = {
  id: string;
  status: string | null;
  amount_kobo: number | string | null;
  currency_code: string | null;
  paid_at?: string | null;
};

export type RevenueReceiptSummaryRow = {
  id: string;
  store_order_id?: string | null;
  entry_type: string | null;
  status: string | null;
  amount: number | string | null;
  currency_code: string | null;
  evidence_notes: unknown;
  verified_at?: string | null;
};

function currencyCode(value: unknown): string {
  const code = String(value || "").toUpperCase();
  return /^[A-Z]{3}$/.test(code) ? code : "UNKNOWN";
}

function currencyFractionDigits(code: string): number {
  if (code === "UNKNOWN") return 2;
  try {
    return new Intl.NumberFormat("en", { style: "currency", currency: code }).resolvedOptions().maximumFractionDigits ?? 2;
  } catch {
    return 2;
  }
}

function minorToMajor(value: unknown, code: string): number {
  const minor = Number(value);
  if (!Number.isFinite(minor)) return 0;
  return minor / (10 ** currencyFractionDigits(code));
}

export function isProviderConfirmedReceipt(row: RevenueReceiptSummaryRow): boolean {
  if (row.entry_type !== "receipt" || row.status !== "verified" || !row.verified_at) return false;
  if (!Number.isFinite(Number(row.amount)) || Number(row.amount) <= 0 || currencyCode(row.currency_code) === "UNKNOWN") return false;
  let evidence: Record<string, unknown>;
  try {
    evidence = typeof row.evidence_notes === "string"
      ? JSON.parse(row.evidence_notes)
      : row.evidence_notes as Record<string, unknown>;
  } catch {
    return false;
  }
  if (!evidence || typeof evidence !== "object" || Array.isArray(evidence)) return false;
  const transactionId = evidence.transaction_id;
  const numericId = typeof transactionId === "number"
    ? Number.isSafeInteger(transactionId) && transactionId > 0
    : typeof transactionId === "string" && /^\d+$/.test(transactionId.trim()) && Number.isSafeInteger(Number(transactionId));
  return evidence.provider === "Paystack"
    && evidence.paystack_domain === "live"
    && ["server_to_server_success", "owner_reconciliation_server_to_server_success"].includes(String(evidence.verification))
    && numericId;
}

function addAmount(target: Record<string, number>, code: string, amount: number): void {
  target[code] = Number(((target[code] || 0) + amount).toFixed(2));
}

export function summarizeStoreRevenue(
  orders: StoreOrderSummaryRow[],
  receipts: RevenueReceiptSummaryRow[],
  truncated = false,
) {
  const orderCountsByStatus: Record<string, number> = {};
  const pendingOrderAmountByCurrency: Record<string, number> = {};
  const paidOrderAmountByCurrency: Record<string, number> = {};
  for (const order of orders) {
    const status = String(order.status || "unknown").toLowerCase();
    orderCountsByStatus[status] = (orderCountsByStatus[status] || 0) + 1;
    const code = currencyCode(order.currency_code);
    const amount = minorToMajor(order.amount_kobo, code);
    if (status === "pending") addAmount(pendingOrderAmountByCurrency, code, amount);
    if (status === "paid") addAmount(paidOrderAmountByCurrency, code, amount);
  }

  const providerReceipts = receipts.filter(isProviderConfirmedReceipt);
  const providerConfirmedAmountByCurrency: Record<string, number> = {};
  for (const receipt of providerReceipts) {
    addAmount(providerConfirmedAmountByCurrency, currencyCode(receipt.currency_code), Number(receipt.amount));
  }

  const paidOrderIds = new Set(orders.filter(o => String(o.status).toLowerCase() === "paid").map(o => o.id));
  const receiptOrderIds = new Set(providerReceipts.map(r => r.store_order_id).filter((id): id is string => Boolean(id)));
  const legacyVerifiedReceiptsExcluded = receipts.filter(r => r.entry_type === "receipt" && r.status === "verified" && !isProviderConfirmedReceipt(r)).length;
  const reportedReceiptCount = receipts.filter(r => r.entry_type === "receipt" && r.status === "reported").length;
  const unmatchedProviderReceiptCount = providerReceipts.filter(r => !r.store_order_id || !orders.some(o => o.id === r.store_order_id)).length;
  const latestProviderConfirmationAt = providerReceipts
    .map(r => r.verified_at || "")
    .filter(Boolean)
    .sort()
    .at(-1) || null;

  return {
    orders: {
      total: orders.length,
      by_status: orderCountsByStatus,
      pending_count: orderCountsByStatus.pending || 0,
      paid_count: orderCountsByStatus.paid || 0,
      pending_amount_by_currency: pendingOrderAmountByCurrency,
      paid_amount_by_currency: paidOrderAmountByCurrency,
      paid_orders_missing_receipt: [...paidOrderIds].filter(id => !receiptOrderIds.has(id)).length,
    },
    revenue: {
      provider_confirmed_receipt_count: providerReceipts.length,
      provider_confirmed_amount_by_currency: providerConfirmedAmountByCurrency,
      latest_provider_confirmation_at: latestProviderConfirmationAt,
      legacy_verified_receipts_excluded: legacyVerifiedReceiptsExcluded,
      reported_receipt_count: reportedReceiptCount,
      unmatched_provider_receipt_count: unmatchedProviderReceiptCount,
    },
    truncated,
  };
}
