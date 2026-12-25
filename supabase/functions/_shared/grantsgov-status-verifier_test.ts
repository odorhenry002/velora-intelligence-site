import {
  classifyGrantsGovRecord,
  isEvidenceFresh,
  parseUsCloseDate,
  type SearchHit,
  type StoredOpportunity
} from "./grantsgov-status-verifier.ts";

const now = new Date("2026-12-25T12:00:00.000Z");
const stored: StoredOpportunity = {
  id: "row-1",
  source_record_id: "364474",
  title: "FY27 Tribal Grant Directed Announcement"
};
const detail = {
  id: "364474",
  opportunityNumber: "EPA-TRIBAL-2027",
  opportunityTitle: "FY27 Tribal Grant Directed Announcement"
};
const hit = (oppStatus: string, closeDate = "12/31/2026"): SearchHit => ({
  id: "364474", number: "EPA-TRIBAL-2027",
  title: "FY27 Tribal Grant Directed Announcement", oppStatus, closeDate
});

Deno.test("posted with exact identity and future close date is verified open", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("posted")], now);
  if (result.outcome !== "verified_open") throw new Error(JSON.stringify(result));
});
Deno.test("forecasted is verified not open", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("forecasted")], now);
  if (result.outcome !== "verified_not_open" || result.status !== "forecasted") throw new Error(JSON.stringify(result));
});
Deno.test("closed is verified not open", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("closed")], now);
  if (result.outcome !== "verified_not_open" || result.status !== "closed") throw new Error(JSON.stringify(result));
});
Deno.test("archived is verified not open", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("archived")], now);
  if (result.outcome !== "verified_not_open" || result.status !== "archived") throw new Error(JSON.stringify(result));
});
Deno.test("detail numeric ID mismatch stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, { ...detail, id: "999" }, [hit("posted")], now);
  if (result.outcome !== "unverified" || result.reason !== "detail_id_missing_or_mismatch") throw new Error(JSON.stringify(result));
});
Deno.test("detail title mismatch stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, { ...detail, opportunityTitle: "Different title" }, [hit("posted")], now);
  if (result.outcome !== "unverified") throw new Error(JSON.stringify(result));
});
Deno.test("missing exact Search2 match stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, detail, [], now);
  if (result.outcome !== "unverified" || result.reason !== "no_exact_search_match") throw new Error(JSON.stringify(result));
});
Deno.test("duplicate exact opportunity hits stay unverified", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("posted"), hit("posted")], now);
  if (result.outcome !== "unverified" || result.reason !== "ambiguous_duplicate_exact_matches") throw new Error(JSON.stringify(result));
});
Deno.test("unknown status stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("pending")], now);
  if (result.outcome !== "unverified" || result.reason !== "missing_or_unknown_status") throw new Error(JSON.stringify(result));
});
Deno.test("elapsed close date conflicting with posted stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("posted", "12/24/2026")], now);
  if (result.outcome !== "unverified" || result.reason !== "posted_status_conflicts_with_elapsed_close_date") throw new Error(JSON.stringify(result));
});
Deno.test("malformed close date stays unverified", () => {
  const result = classifyGrantsGovRecord(stored, detail, [hit("posted", "31/31/2026")], now);
  if (result.outcome !== "unverified" || result.reason !== "malformed_close_date") throw new Error(JSON.stringify(result));
});
Deno.test("US close date parser validates calendar dates", () => {
  if (parseUsCloseDate("12/31/2026") !== "2026-12-31T23:59:59.000Z") throw new Error("valid date rejected");
  if (parseUsCloseDate("02/30/2026") !== null) throw new Error("invalid date accepted");
});
Deno.test("stale, future, and malformed evidence timestamps are rejected", () => {
  if (!isEvidenceFresh("2026-12-25T11:55:00.000Z", now)) throw new Error("fresh evidence rejected");
  if (isEvidenceFresh("2026-12-25T11:00:00.000Z", now)) throw new Error("stale evidence accepted");
  if (isEvidenceFresh("2026-12-25T12:01:00.000Z", now)) throw new Error("future evidence accepted");
  if (isEvidenceFresh("not-a-date", now)) throw new Error("malformed timestamp accepted");
});
