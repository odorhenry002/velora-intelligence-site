import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { verifyOneGrantsGovOpportunity } from "./grantsgov-readonly-api-adapter.ts";

const stored = { id: "12345", opportunityNumber: "ABC-2026-01", title: "Research & Development Award" };

function jsonResponse(value: unknown, status = 200): Response {
  return new Response(JSON.stringify(value), {
    status,
    headers: { "content-type": "application/json" },
  });
}

function fixtures(status = "posted") {
  return [
    {
      errorcode: 0,
      data: {
        hitCount: 1,
        oppHits: [{
          id: 12345,
          number: stored.opportunityNumber,
          title: stored.title,
          oppStatus: status,
        }],
      },
    },
    {
      errorcode: 0,
      data: {
        id: 12345,
        opportunityNumber: stored.opportunityNumber,
        opportunityTitle: stored.title,
        revision: "9",
      },
    },
  ];
}

Deno.test("one-record adapter sends exact Search2 and detail requests, then verifies", async () => {
  const calls: { url: string; init?: RequestInit }[] = [];
  const [search, detail] = fixtures();
  const result = await verifyOneGrantsGovOpportunity(stored, {
    now: () => new Date("2026-12-25T22:00:00.000Z"),
    fetcher: async (input, init) => {
      calls.push({ url: String(input), init });
      return jsonResponse(calls.length === 1 ? search : detail);
    },
  });

  assertEquals(result.ok, true);
  if (!result.ok) return;
  assertEquals(result.result.verification, "verified_open");
  assertEquals(calls.length, 2);
  assertEquals(calls[0].url, "https://api.grants.gov/v1/api/search2");
  assertEquals(JSON.parse(String(calls[0].init?.body)), {
    rows: "10",
    keyword: "",
    oppNum: stored.opportunityNumber,
    eligibilities: "",
    agencies: "",
    oppStatuses: "posted|forecasted|closed|archived",
    aln: "",
    fundingCategories: "",
  });
  assertEquals(calls[1].url, "https://api.grants.gov/v1/api/fetchOpportunity");
  assertEquals(JSON.parse(String(calls[1].init?.body)), { opportunityId: stored.id });
  assertEquals(calls.every((call) => call.init?.method === "POST"), true);
  assertEquals(calls.every((call) => (call.init?.redirect) === "error"), true);
});

Deno.test("non-unique Search2 hit fails closed and does not fetch detail", async () => {
  const [search] = fixtures();
  search.data.oppHits.push(search.data.oppHits[0]);
  let calls = 0;
  const result = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => { calls++; return jsonResponse(search); },
  });
  assertEquals(result.ok, false);
  assertEquals(calls, 1);
});

Deno.test("identity mismatch fails closed before detail request", async () => {
  const [search] = fixtures();
  search.data.oppHits[0].number = "OTHER";
  let calls = 0;
  const result = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => { calls++; return jsonResponse(search); },
  });
  assertEquals(result.ok, false);
  assertEquals(calls, 1);
});

Deno.test("HTTP errors and malformed JSON fail closed", async () => {
  const http = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => jsonResponse({}, 429),
  });
  assertEquals(http.ok, false);

  const malformed = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => new Response("{bad json", { status: 200 }),
  });
  assertEquals(malformed.ok, false);
});

Deno.test("oversized response fails closed", async () => {
  const huge = "x".repeat(1024 * 1024 + 1);
  const result = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => new Response(huge, { status: 200 }),
  });
  assertEquals(result.ok, false);
});

Deno.test("API-level error in Search2 is rejected by the decision core", async () => {
  const [, detail] = fixtures();
  let calls = 0;
  const result = await verifyOneGrantsGovOpportunity(stored, {
    fetcher: async () => {
      calls++;
      return jsonResponse(calls === 1 ? { errorcode: 9, data: { hitCount: 1, oppHits: [] } } : detail);
    },
  });
  assertEquals(result.ok, false);
  assertEquals(calls, 1);
});

Deno.test("forecasted, closed, and archived remain not-open", async () => {
  for (const status of ["forecasted", "closed", "archived"]) {
    const [search, detail] = fixtures(status);
    let calls = 0;
    const result = await verifyOneGrantsGovOpportunity(stored, {
      now: () => new Date("2026-12-25T22:00:00.000Z"),
      fetcher: async () => jsonResponse(calls++ === 0 ? search : detail),
    });
    assertEquals(result.ok, true);
    if (result.ok) assertEquals(result.result.verification, "verified_not_open");
  }
});
