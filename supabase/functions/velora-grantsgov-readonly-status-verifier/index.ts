import { withSupabase } from "npm:@supabase/server@1";
import {
  classifyGrantsGovRecord,
  GRANTS_GOV_STATUSES,
  type SearchHit,
  type StoredOpportunity
} from "../_shared/grantsgov-status-verifier.ts";

const ORG_ID = "fe577b61-ce5a-4a47-9663-32cf9a19b2d7";
const SOURCE = "Grants.gov Applicant Search API";
const DETAIL_API = "https://api.grants.gov/v1/api/fetchOpportunity";
const SEARCH_API = "https://api.grants.gov/v1/api/search2";
const TIMEOUT_MS = 15000;
const MAX_RESPONSE_BYTES = 2_000_000;

async function readBoundedText(response: Response, maxBytes: number): Promise<string> {
  const contentLength = response.headers.get("content-length");
  if (contentLength !== null) {
    const declaredLength = Number(contentLength);
    if (Number.isFinite(declaredLength) && declaredLength > maxBytes) {
      await response.body?.cancel();
      throw new Error("Grants.gov response exceeded 2 MB safety limit");
    }
  }
  if (!response.body) return "";
  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let totalBytes = 0;
  let result = "";
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        await reader.cancel();
        throw new Error("Grants.gov response exceeded 2 MB safety limit");
      }
      result += decoder.decode(value, { stream: true });
    }
    result += decoder.decode();
    return result;
  } finally {
    reader.releaseLock();
  }
}

async function postJson(url: string, body: Record<string, unknown>): Promise<Record<string, unknown>> {
  const response = await fetch(url, {
    method: "POST",
    redirect: "error",
    headers: { "Accept": "application/json", "Content-Type": "application/json", "User-Agent": "VeloraReadOnlyGrantsVerifier/1.0" },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(TIMEOUT_MS)
  });
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error("Grants.gov HTTP " + response.status);
  }
  const raw = await readBoundedText(response, MAX_RESPONSE_BYTES);
  const payload = JSON.parse(raw);
  if (!payload || typeof payload !== "object" || Number(payload.errorcode) !== 0 || !payload.data || typeof payload.data !== "object") {
    throw new Error("Grants.gov response envelope invalid");
  }
  return payload.data as Record<string, unknown>;
}

async function verifyOne(row: StoredOpportunity) {
  const numericId = String(row.source_record_id ?? "").trim();
  if (!/^\d+$/.test(numericId) || !Number.isSafeInteger(Number(numericId))) {
    return { id: row.id, outcome: "unverified", reason: "invalid_stored_numeric_id" };
  }
  try {
    const detailData = await postJson(DETAIL_API, { opportunityId: Number(numericId) });
    const detail = detailData as { id?: unknown; opportunityNumber?: unknown; opportunityTitle?: unknown };
    if (!detail.opportunityNumber || !detail.opportunityTitle) {
      return { id: row.id, outcome: "unverified", reason: "detail_identity_fields_missing" };
    }
    const searchData = await postJson(SEARCH_API, {
      rows: 20,
      startRecordNum: 0,
      keyword: "",
      oppNum: String(detail.opportunityNumber),
      oppStatuses: GRANTS_GOV_STATUSES.join("|"),
      searchOnly: false
    });
    if (!Array.isArray(searchData.oppHits)) {
      return { id: row.id, outcome: "unverified", reason: "search_hits_missing_or_malformed" };
    }
    const hitCount = Number(searchData.hitCount);
    if (!Number.isSafeInteger(hitCount) || hitCount < 0 || hitCount > searchData.oppHits.length) {
      return { id: row.id, outcome: "unverified", reason: "search_hit_count_inconsistent_or_truncated" };
    }
    const result = classifyGrantsGovRecord(
      row,
      detail,
      searchData.oppHits as SearchHit[],
      new Date()
    );
    return { id: row.id, title: row.title, ...result };
  } catch (error) {
    return {
      id: row.id,
      title: row.title,
      outcome: "unverified",
      reason: "api_error",
      detail: error instanceof Error ? error.message.slice(0, 250) : "Unknown API error"
    };
  }
}

export default {
  fetch: withSupabase({ auth: "secret:velora_scheduler" }, async (req, ctx) => {
    if (req.method !== "POST") return Response.json({ error: "POST required." }, { status: 405 });
    let parsedBody: unknown = {};
    try { parsedBody = await req.json(); } catch { /* empty body uses bounded default */ }
    const body = parsedBody && typeof parsedBody === "object" && !Array.isArray(parsedBody)
      ? parsedBody as { limit?: number; ids?: unknown }
      : {};
    const limitValue = Number(body.limit);
    const limit = Math.max(1, Math.min(10, Number.isFinite(limitValue) ? Math.floor(limitValue) : 5));
    const requestedIds = body.ids;
    if (requestedIds !== undefined && (
      !Array.isArray(requestedIds) ||
      requestedIds.length < 1 ||
      requestedIds.length > 10 ||
      requestedIds.some(id => typeof id !== "string" || id.trim().length === 0 || id.trim().length > 64) ||
      new Set(requestedIds.map(id => typeof id === "string" ? id.trim() : "")).size !== requestedIds.length
    )) {
      return Response.json({ error: "ids must contain 1–10 unique, non-blank string record IDs of at most 64 characters." }, { status: 400 });
    }
    const ids = Array.isArray(requestedIds) ? requestedIds.map(id => (id as string).trim()) : undefined;

    let query = ctx.supabaseAdmin.from("sector_opportunities")
      .select("id,source_record_id,title,match_explanation")
      .eq("organization_id", ORG_ID)
      .eq("source_name", SOURCE)
      .not("source_record_id", "is", null)
      .order("created_at", { ascending: true })
      .limit(ids?.length ?? limit);
    if (ids !== undefined) query = query.in("id", ids);
    const { data, error } = await query;
    if (error) return Response.json({ error: "Opportunity read failed: " + error.message }, { status: 500 });

    const rows = (data ?? []) as StoredOpportunity[];
    const results = [];
    for (const row of rows) results.push(await verifyOne(row));

    return Response.json({
      ok: results.length > 0 && results.every(result => result.outcome !== "unverified"),
      verifier: "Grants.gov read-only current-status verifier",
      mode: "read_only_no_persistence",
      checked: results.length,
      results,
      safety: {
        databaseWrites: false,
        registryChanges: false,
        deadlineChanges: false,
        eligibilityChanges: false,
        queueChanges: false,
        submissionActions: false
      },
      note: "Results are returned as transient evidence only. Nothing is persisted or reclassified. A posted status with an elapsed or malformed close date remains unverified; applicant eligibility is never inferred."
    });
  })
};
