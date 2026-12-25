import {
  verifyGrantsGovPayloads,
  type GrantsGovStoredIdentity,
  type GrantsGovVerification,
} from "./grantsgov-status-verifier.ts";

const SEARCH_URL = "https://api.grants.gov/v1/api/search2";
const DETAIL_URL = "https://api.grants.gov/v1/api/fetchOpportunity";
const OPPORTUNITY_STATUSES = "posted|forecasted|closed|archived";
const MAX_RESPONSE_BYTES = 1024 * 1024;
const REQUEST_TIMEOUT_MS = 10_000;

export type GrantsGovAdapterResult =
  | {
    ok: true;
    result: GrantsGovVerification;
    evidence: {
      searchCapturedAt: string;
      detailCapturedAt: string;
      searchEndpoint: string;
      detailEndpoint: string;
    };
  }
  | {
    ok: false;
    verification: "unverified";
    reason: string;
    checkedAt: string;
  };

type Fetcher = (input: RequestInfo | URL, init?: RequestInit) => Promise<Response>;

function failure(reason: string, now: () => Date): GrantsGovAdapterResult {
  return {
    ok: false,
    verification: "unverified",
    reason,
    checkedAt: now().toISOString(),
  };
}

async function boundedJson(
  fetcher: Fetcher,
  url: string,
  body: Record<string, string>,
  now: () => Date,
): Promise<{ payload: unknown; capturedAt: string } | { error: string }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
  try {
    const response = await fetcher(url, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "accept": "application/json",
      },
      body: JSON.stringify(body),
      redirect: "error",
      signal: controller.signal,
    });

    if (!response.ok) {
      try { await response.body?.cancel(); } catch { /* best effort */ }
      return { error: `Grants.gov returned HTTP ${response.status}.` };
    }

    const declaredLength = Number(response.headers.get("content-length"));
    if (Number.isFinite(declaredLength) && declaredLength > MAX_RESPONSE_BYTES) {
      try { await response.body?.cancel(); } catch { /* best effort */ }
      return { error: "Grants.gov response exceeded the 1 MiB limit." };
    }

    if (!response.body) return { error: "Grants.gov response body was empty." };
    const reader = response.body.getReader();
    const chunks: Uint8Array[] = [];
    let total = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      total += value.byteLength;
      if (total > MAX_RESPONSE_BYTES) {
        await reader.cancel();
        return { error: "Grants.gov response exceeded the 1 MiB limit." };
      }
      chunks.push(value);
    }

    const bytes = new Uint8Array(total);
    let offset = 0;
    for (const chunk of chunks) {
      bytes.set(chunk, offset);
      offset += chunk.byteLength;
    }

    let payload: unknown;
    try {
      payload = JSON.parse(new TextDecoder().decode(bytes));
    } catch {
      return { error: "Grants.gov returned malformed JSON." };
    }

    // Timestamp is generated locally only after the complete response body arrives.
    return { payload, capturedAt: now().toISOString() };
  } catch (error) {
    const message = error instanceof Error && error.name === "AbortError"
      ? "Grants.gov request timed out."
      : "Grants.gov request failed before a trustworthy response was received.";
    return { error: message };
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Performs at most two read-only official API requests for one stored identity.
 * No retries, persistence, database access, queue work, or submission side effects.
 */
export async function verifyOneGrantsGovOpportunity(
  stored: GrantsGovStoredIdentity,
  options: {
    fetcher?: Fetcher;
    now?: () => Date;
  } = {},
): Promise<GrantsGovAdapterResult> {
  const fetcher = options.fetcher ?? fetch;
  const now = options.now ?? (() => new Date());

  if (!/^\d+$/.test(stored.id) || !stored.opportunityNumber?.trim() || !stored.title?.trim()) {
    return failure("Stored Grants.gov identity is incomplete or invalid.", now);
  }

  const search = await boundedJson(fetcher, SEARCH_URL, {
    rows: "10",
    keyword: "",
    oppNum: stored.opportunityNumber,
    eligibilities: "",
    agencies: "",
    oppStatuses: OPPORTUNITY_STATUSES,
    aln: "",
    fundingCategories: "",
  }, now);
  if ("error" in search) return failure(search.error, now);

  const searchData = search.payload as {
    data?: { hitCount?: unknown; oppHits?: unknown };
  } | null;
  const hits = searchData && typeof searchData === "object" &&
      searchData.data && typeof searchData.data === "object"
    ? (searchData.data as { oppHits?: unknown }).oppHits
    : null;
  if (!Array.isArray(hits) || hits.length !== 1) {
    return failure("Search2 did not return exactly one opportunity hit.", now);
  }

  const hit = hits[0] as Record<string, unknown> | null;
  if (!hit || String(hit.id ?? "").trim() !== stored.id ||
      String(hit.number ?? "").trim() !== stored.opportunityNumber ||
      typeof hit.title !== "string" || !hit.title.trim()) {
    return failure("Search2 result does not match the stored opportunity identity.", now);
  }

  const detail = await boundedJson(fetcher, DETAIL_URL, {
    opportunityId: stored.id,
  }, now);
  if ("error" in detail) return failure(detail.error, now);

  const checkedAt = now().toISOString();
  const evidenceCapturedAt = new Date(Math.min(
    Date.parse(search.capturedAt),
    Date.parse(detail.capturedAt),
  )).toISOString();

  const result = verifyGrantsGovPayloads({
    stored,
    searchPayload: search.payload,
    detailPayload: detail.payload,
    checkedAt,
    evidenceCapturedAt,
  });

  return {
    ok: true,
    result,
    evidence: {
      searchCapturedAt: search.capturedAt,
      detailCapturedAt: detail.capturedAt,
      searchEndpoint: SEARCH_URL,
      detailEndpoint: DETAIL_URL,
    },
  };
}
