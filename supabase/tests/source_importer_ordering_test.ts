import { captureRunLedgerFailure } from "../functions/velora-scheduled-ted-discovery/run-ledger.ts";

function assert(condition: boolean, message: string): void {
  if (!condition) throw new Error(message);
}

Deno.test("TED registry health and iteration cursor follow opportunity, evidence and run persistence", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const opportunityWrite = source.indexOf('.from("sector_opportunities")');
  const evidenceWrite = source.indexOf("record_source_verification_evidence");
  const runSuccess = source.indexOf('status: "succeeded", fetched_count: notices.length');
  const registryHealth = source.indexOf('.update({ health_status: "healthy"');
  const cursorWrite = source.indexOf(".update(stateUpdate)");

  assert(opportunityWrite >= 0, "opportunity persistence call exists");
  assert(evidenceWrite > opportunityWrite, "publisher evidence follows opportunity persistence");
  assert(runSuccess > evidenceWrite, "source-run success is recorded only after publisher evidence");
  assert(registryHealth > runSuccess, "registry health is updated only after the run is finalized");
  assert(cursorWrite > registryHealth, "TED iteration cursor advances only after health finalization");
});

Deno.test("TED health updates preserve administrator-controlled permission fields", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const start = source.indexOf('.update({ health_status: "healthy"');
  const end = source.indexOf('.select("id").maybeSingle()', start);
  const updateBlock = source.slice(start, end);

  assert(start >= 0 && end > start, "bounded registry health update exists");
  assert(!updateBlock.includes("enabled:"), "health update does not set enabled");
  assert(!updateBlock.includes("rights_status:"), "health update does not set rights status");
  assert(updateBlock.includes('.eq("enabled", true)'), "health update rechecks source enablement");
  assert(updateBlock.includes('.eq("rights_status", "open_data")'), "health update rechecks approved rights");
});

Deno.test("TED only degrades registry health for publisher fetch/response failures", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const conditional = source.indexOf("if (publisherFetchFailed)");
  const degraded = source.indexOf('health_status: "degraded"');
  assert(conditional >= 0 && degraded > conditional, "degraded health update is guarded by publisher failure");
  assert(!source.includes("enabled: false"), "catch path does not disable the source");
});

Deno.test("World Bank provenance RPC follows persistence and run finalization", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-worldbank-discovery/index.ts", import.meta.url),
  );
  const opportunityWrite = source.indexOf('.from("sector_opportunities")');
  const evidenceWrite = source.indexOf("record_source_verification_evidence");
  const runSuccess = source.indexOf('status:"succeeded",fetched_count:records.length');
  const provenanceCall = source.indexOf('p_notices: verificationNotices');

  assert(opportunityWrite >= 0, "opportunity persistence call exists");
  assert(evidenceWrite > opportunityWrite, "publisher evidence follows opportunity persistence");
  assert(provenanceCall > evidenceWrite, "provenance RPC follows publisher evidence");
  assert(runSuccess > provenanceCall, "source-run success follows successful provenance finalization");
  assert(!source.includes("p_notice_ids:"), "legacy ID-only RPC is not called");
  assert(
    source.includes('startsWith("https://projects.worldbank.org/")'),
    "only official World Bank notice URLs are submitted for provenance confirmation",
  );
});


Deno.test("TED writes server-created publisher evidence after run persistence and before health finalization", async () => {
  const source = await Deno.readTextFile(new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url));
  const runSuccess = source.indexOf('status: "succeeded", fetched_count: notices.length');
  const evidenceWrite = source.indexOf('db.rpc("record_source_verification_evidence"');
  const healthWrite = source.indexOf('.update({ health_status: "healthy"');
  const cursorWrite = source.indexOf(".update(stateUpdate)");
  assert(runSuccess >= 0 && runSuccess > evidenceWrite, "TED run success follows evidence persistence");
  assert(healthWrite > runSuccess, "TED health finalization follows evidence and run finalization");
  assert(cursorWrite > healthWrite, "TED cursor advances only after health finalization");
  assert(source.includes('const ADAPTER_VERSION = "ted-notices-v1"'), "TED adapter version is explicit");
  assert(source.includes("crypto.subtle.digest"), "TED evidence uses SHA-256");
});

Deno.test("World Bank writes publisher evidence before opportunity provenance", async () => {
  const source = await Deno.readTextFile(new URL("../functions/velora-scheduled-worldbank-discovery/index.ts", import.meta.url));
  const evidenceWrite = source.indexOf('db.rpc("record_source_verification_evidence"');
  const provenanceWrite = source.indexOf('db.rpc("mark_worldbank_source_verified"');
  assert(evidenceWrite >= 0 && provenanceWrite > evidenceWrite, "publisher evidence precedes opportunity provenance");
  assert(source.includes('const ADAPTER_VERSION = "worldbank-procnotices-v1"'), "World Bank adapter version is explicit");
  assert(source.includes("crypto.subtle.digest"), "World Bank evidence uses SHA-256");
});

Deno.test("TED iteration lease prevents overlapping workers and permits stale recovery", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const lease = source.indexOf("const leaseMs = 15 * 60 * 1000");
  const staleCheck = source.indexOf("Date.now() - lastUpdatedAt < leaseMs");
  const compareAndSet = source.indexOf('.eq("id", state.id).eq("status", "running").eq("updated_at", state.updated_at)');
  const lostClaimGuard = source.indexOf("if (!claimedState)");
  const pageRequest = source.indexOf("const requestPage = async");
  assert(lease >= 0, "TED uses a bounded 15-minute iteration lease");
  assert(staleCheck > lease && staleCheck < compareAndSet, "fresh leases are retained and only stale leases are reclaimed");
  assert(compareAndSet > staleCheck, "stale iteration lease is claimed with a compare-and-set update");
  assert(lostClaimGuard > compareAndSet && lostClaimGuard < pageRequest, "a worker that loses the lease exits before any publisher request");
  assert(source.includes("An active worker currently owns the TED iteration lease."), "fresh running iterations are skipped instead of processed concurrently");
  assert(source.includes("leaseUpdatedAt = String(state.updated_at)"), "worker retains the exact claimed lease version as a fencing token");
  assert(source.includes('.eq("id", state.id).eq("status", "running").eq("updated_at", leaseUpdatedAt)'), "cursor commit is conditional on the worker still owning the same lease version");
  assert(source.includes("if (!committedState) throw new Error(\"TED iteration lease was lost before cursor commit"), "a worker that lost its lease cannot overwrite a newer cursor");
});

Deno.test("TED scheduled importer stays within a bounded Edge Function runtime budget", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  assert(source.includes("AbortSignal.timeout(20000)"), "each TED publisher request has a 20-second timeout");
  assert(source.includes("batchPage < 3"), "each scheduled invocation processes at most three sequential pages");
  assert(source.includes("Three sequential pages per invocation"), "the runtime budget is documented beside pagination");
});


Deno.test("TED resumes only the running iteration for the requested query", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const runningLookup = source.indexOf('.eq("query_text", requestedQuery).eq("status", "running")');
  assert(runningLookup >= 0, "running iteration lookup is scoped to the requested query");
});

Deno.test("TED reports failed run-ledger compensation without masking the importer error", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const catchStart = source.indexOf("} catch (error) {", source.indexOf("const { data: committedState"));
  const catchEnd = source.indexOf("return Response.json({", catchStart);
  const catchBlock = source.slice(catchStart, catchEnd);

  assert(catchStart >= 0 && catchEnd > catchStart, "TED finalization catch path exists");
  assert(catchBlock.includes("captureRunLedgerFailure"), "catch path delegates compensation to the failure-capture helper");
  assert(catchBlock.includes("runLedgerFailure = await captureRunLedgerFailure"), "secondary ledger failure is retained separately");
  assert(source.includes('import { captureRunLedgerFailure } from "./run-ledger.ts"'), "importer uses the independently tested compensation helper");
  assert(
    source.includes("run_ledger_update_error: runLedgerFailure"),
    "error response discloses when the corrective run-ledger update failed",
  );
  assert(
    catchBlock.includes('const message = error instanceof Error ? error.message : "Scheduled TED import failed."'),
    "original importer failure remains the primary error",
  );
});


Deno.test("TED ledger compensation helper handles successful and returned database errors", async () => {
  const success = await captureRunLedgerFailure(() => Promise.resolve({ error: null, data: { id: "run-1" } }));
  assert(success === null, "successful compensation returns no secondary error");

  const missingRow = await captureRunLedgerFailure(() => Promise.resolve({ error: null, data: null }));
  assert(missingRow === "Run-ledger update matched no row.", "zero-row compensation is reported");

  const returnedError = await captureRunLedgerFailure(() =>
    Promise.resolve({ error: { message: "permission denied" }, data: null })
  );
  assert(returnedError === "permission denied", "PostgREST error message is preserved");
});

Deno.test("TED ledger compensation helper captures rejected writes without masking the original failure", async () => {
  const rejectedError = await captureRunLedgerFailure(() =>
    Promise.reject(new Error("network disconnected"))
  );
  assert(rejectedError === "network disconnected", "rejected Error message is captured");

  const rejectedValue = await captureRunLedgerFailure(() =>
    Promise.reject("unexpected rejection")
  );
  assert(rejectedValue === "Run-ledger failure update rejected unexpectedly.", "non-Error rejection receives a safe fallback");
});

Deno.test("TED ledger compensation helper bounds secondary error details", async () => {
  const longMessage = "x".repeat(800);
  const result = await captureRunLedgerFailure(() =>
    Promise.resolve({ error: { message: longMessage }, data: null })
  );
  assert(result?.length === 500, "secondary error text is capped at 500 characters");
});


Deno.test("TED recent-completion skip checks the run-ledger write before returning success", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const recentBranch = source.indexOf("if (recentCompleted)");
  const recentReturn = source.indexOf('return Response.json({ ok: true, importer: "TED", skipped: true, reason: "matching query completed within four hours"', recentBranch);
  const recentBlock = source.slice(recentBranch, recentReturn);
  assert(recentBranch >= 0 && recentReturn > recentBranch, "recent-completion skip branch exists");
  assert(recentBlock.includes("const { data: recentSkipLedger, error: recentSkipLedgerError }"), "recent-completion branch captures ledger errors and affected row");
  assert(recentBlock.includes("if (recentSkipLedgerError) throw recentSkipLedgerError;"), "ledger failure prevents a successful skipped response");
  assert(recentBlock.includes("if (!recentSkipLedger) throw new Error"), "zero-row ledger update prevents a successful recent-skip response");
  const leaseSkipBranch = source.indexOf("if (!Number.isFinite(lastUpdatedAt)");
  const leaseSkipEnd = source.indexOf("return Response.json({", leaseSkipBranch);
  const leaseSkipBlock = source.slice(leaseSkipBranch, leaseSkipEnd);
  assert(leaseSkipBlock.includes('.select("id").maybeSingle()'), "active-lease skip requests affected-row confirmation");
  assert(leaseSkipBlock.includes("if (!skipLedger) throw new Error"), "active-lease skip rejects a missing run row");
  const claimSkipBranch = source.indexOf("if (!claimedState)");
  const claimSkipEnd = source.indexOf("return Response.json({", claimSkipBranch);
  const claimSkipBlock = source.slice(claimSkipBranch, claimSkipEnd);
  assert(claimSkipBlock.includes('.select("id").maybeSingle()'), "lease-race skip requests affected-row confirmation");
  assert(claimSkipBlock.includes("if (!skipLedger) throw new Error"), "lease-race skip rejects a missing run row");
});


Deno.test("World Bank reports failed run-ledger compensation without masking importer failure", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-worldbank-discovery/index.ts", import.meta.url),
  );
  const catchStart = source.indexOf("} catch(e)");
  const catchEnd = source.indexOf("\n  }\n })", catchStart);
  const catchBlock = source.slice(catchStart, catchEnd);
  assert(catchStart >= 0 && catchEnd > catchStart, "World Bank catch path exists");
  assert(catchBlock.includes("captureRunLedgerFailure"), "World Bank catch path captures secondary ledger failures");
  assert(catchBlock.includes("run_ledger_update_error:runLedgerFailure"), "World Bank error response exposes failed compensation");
  assert(catchBlock.includes('const message=e instanceof Error?e.message:"World Bank scheduled import failed."'), "original importer failure remains primary");
});

Deno.test("TED reports registry-health compensation failures without masking the publisher error", async () => {
  const source = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const catchStart = source.indexOf("} catch (error) {", source.indexOf("const { data: committedState"));
  const catchEnd = source.indexOf("return Response.json({", catchStart);
  const catchBlock = source.slice(catchStart, catchEnd);
  assert(catchStart >= 0 && catchEnd > catchStart, "TED finalization catch path exists");
  assert(catchBlock.includes("registryHealthFailure = await captureRunLedgerFailure"), "publisher-failure health update captures returned and rejected database errors");
  assert(source.includes("registry_health_update_error: registryHealthFailure"), "TED failure response exposes health-update compensation errors");
  assert(catchBlock.includes("const message = error instanceof Error ? error.message : \"Scheduled TED import failed.\""), "original publisher/importer failure remains primary");
});

Deno.test("TED and World Bank require run-ledger updates to affect a row before reporting success", async () => {
  const ted = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-ted-discovery/index.ts", import.meta.url),
  );
  const worldBank = await Deno.readTextFile(
    new URL("../functions/velora-scheduled-worldbank-discovery/index.ts", import.meta.url),
  );
  assert(ted.includes('if (!ledgerRun) throw new Error("TED successful-run ledger update matched no row.")'), "TED success is rejected when its run row is missing");
  assert(worldBank.includes('if(!ledgerRun)throw new Error("World Bank successful-run ledger update matched no row.")'), "World Bank success is rejected when its run row is missing");
  assert(ted.includes('if (!skipLedger) throw new Error("TED skipped-run ledger update matched no row.")'), "TED skip paths require a persisted run row");
  assert(ted.includes('if (!recentSkipLedger) throw new Error("TED recent-skip ledger update matched no row.")'), "TED recent-skip path requires a persisted run row");
  assert((ted.match(/\.select\("id"\)\.maybeSingle\(\)/g) ?? []).length >= 5, "TED run and health updates request affected-row confirmation");
  assert(worldBank.includes('.eq("id",runId).select("id").maybeSingle()'), "World Bank success and failure compensation request affected-row confirmation");
});
