export const GRANTS_GOV_STATUSES = ["posted", "forecasted", "closed", "archived"] as const;
export type GrantsGovStatus = typeof GRANTS_GOV_STATUSES[number];

export interface StoredOpportunity {
  id: string;
  source_record_id: string | number;
  title: string;
  match_explanation?: Record<string, unknown> | null;
}

export interface DetailIdentity {
  id?: unknown;
  opportunityNumber?: unknown;
  opportunityTitle?: unknown;
}

export interface SearchHit {
  id?: unknown;
  number?: unknown;
  title?: unknown;
  oppStatus?: unknown;
  closeDate?: unknown;
}

export type Verification =
  | { outcome: "verified_open"; status: "posted"; closeDate: string | null; evidence: Record<string, unknown> }
  | { outcome: "verified_not_open"; status: "forecasted" | "closed" | "archived"; closeDate: string | null; evidence: Record<string, unknown> }
  | { outcome: "unverified"; reason: string; evidence: Record<string, unknown> };

export function normalizeTitle(value: unknown): string {
  return String(value ?? "").normalize("NFKC").toLowerCase()
    .replace(/[^\\p{L}\\p{N}]+/gu, " ").replace(/\\s+/g, " ").trim();
}
export function normalizeNumber(value: unknown): string {
  return String(value ?? "").trim().toUpperCase();
}
export function normalizeId(value: unknown): string {
  const valueText = String(value ?? "").trim();
  return /^\\d+$/.test(valueText) ? valueText.replace(/^0+(?=\\d)/, "") : "";
}
export function parseUsCloseDate(value: unknown): string | null {
  const raw = String(value ?? "").trim();
  if (!raw) return null;
  const match = /^(\\d{1,2})\\/(\\d{1,2})\\/(\\d{4})$/.exec(raw);
  if (!match) return null;
  const month = Number(match[1]), day = Number(match[2]), year = Number(match[3]);
  const date = new Date(Date.UTC(year, month - 1, day, 23, 59, 59));
  if (date.getUTCFullYear() !== year || date.getUTCMonth() !== month - 1 || date.getUTCDate() !== day) return null;
  return date.toISOString();
}
export function classifyGrantsGovRecord(
  stored: StoredOpportunity,
  detail: DetailIdentity,
  hits: SearchHit[],
  now = new Date()
): Verification {
  const id = normalizeId(stored.source_record_id);
  const detailId = normalizeId(detail.id);
  const number = normalizeNumber(detail.opportunityNumber);
  const detailTitle = normalizeTitle(detail.opportunityTitle);
  const storedTitle = normalizeTitle(stored.title);
  const baseEvidence = {
    checked_at: now.toISOString(),
    method: "grants_gov_fetchOpportunity_plus_search2_exact_identity",
    stored_id: id || null,
    detail_id: detailId || null,
    opportunity_number: number || null,
    stored_title: stored.title,
    detail_title: String(detail.opportunityTitle ?? "")
  };
  if (!id || !detailId || id !== detailId) {
    return { outcome: "unverified", reason: "detail_id_missing_or_mismatch", evidence: baseEvidence };
  }
  if (!number || !detailTitle || !storedTitle || detailTitle !== storedTitle) {
    return { outcome: "unverified", reason: "detail_number_or_title_missing_or_mismatch", evidence: baseEvidence };
  }
  const matching = hits.filter(hit =>
    normalizeId(hit.id) === id &&
    normalizeNumber(hit.number) === number &&
    normalizeTitle(hit.title) === storedTitle
  );
  if (matching.length !== 1) {
    return { outcome: "unverified", reason: matching.length === 0 ? "no_exact_search_match" : "ambiguous_duplicate_exact_matches", evidence: { ...baseEvidence, exact_match_count: matching.length } };
  }
  const status = String(matching[0].oppStatus ?? "").trim().toLowerCase();
  const closeDate = parseUsCloseDate(matching[0].closeDate);
  const evidence = { ...baseEvidence, search_status: status || null, search_close_date: matching[0].closeDate ?? null, parsed_close_date: closeDate };
  if (!GRANTS_GOV_STATUSES.includes(status as GrantsGovStatus)) {
    return { outcome: "unverified", reason: "missing_or_unknown_status", evidence };
  }
  if (status === "posted") {
    if (matching[0].closeDate && !closeDate) {
      return { outcome: "unverified", reason: "malformed_close_date", evidence };
    }
    if (closeDate && Date.parse(closeDate) < now.getTime()) {
      return { outcome: "unverified", reason: "posted_status_conflicts_with_elapsed_close_date", evidence };
    }
    return { outcome: "verified_open", status: "posted", closeDate, evidence };
  }
  return { outcome: "verified_not_open", status: status as "forecasted" | "closed" | "archived", closeDate, evidence };
}

export function isEvidenceFresh(checkedAt: unknown, now = new Date(), maxAgeMs = 15 * 60 * 1000): boolean {
  const parsed = Date.parse(String(checkedAt ?? ""));
  return Number.isFinite(parsed) && parsed <= now.getTime() && now.getTime() - parsed <= maxAgeMs;
}
