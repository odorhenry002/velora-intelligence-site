import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const read = (path) => readFileSync(new URL("../" + path, import.meta.url), "utf8");
const migration = read("supabase/migrations/20261226090000_receipt_candidate_integrity.sql");
const browserQueue = read("supabase/functions/velora-browser-agent-queue/index.ts");
const browserConsole = read("browser-agent-console.html");
const submissionHub = read("submission-hub.html");
const humanSubmissionGuard = read("supabase/migrations/20261220170000_require_completed_handoff_for_submitted.sql");
const sqlIntegration = read("tools/test-receipt-integrity-migration.sql");

test("authenticated receipt RPCs accept candidate reports but not verified receipt outcomes", () => {
  for (const name of ["velora_report_browser_application_task", "velora_report_submission_task"]) {
    const start = migration.indexOf("create or replace function public." + name);
    assert.notEqual(start, -1, name + " migration definition exists");
    const body = migration.slice(start, migration.indexOf("$function$;", start) + 11);
    assert.match(body, /'receipt_candidate'/);
    assert.match(body, /p_outcome is null or p_outcome not in/);
    assert.match(body, /receipt verification is not available through this authenticated RPC/);
    assert.doesNotMatch(body, /'receipt_detected'\s*\)/);
    assert.match(body, /receipt_verified',false/);
  }
});

test("receipt candidates remain pending human review and do not complete jobs", () => {
  assert.match(migration, /when 'receipt_candidate' then 'receipt_candidate'/);
  assert.match(migration, /status=case when p_outcome='filled' then 'completed' else 'waiting_human' end/);
  assert.match(migration, /'receipt_verified',false/);
  assert.match(migration, /'receipt_candidate'/);
  assert.doesNotMatch(migration, /execution_state','receipt_detected'/);
});


test("direct authenticated table writes cannot forge execution or receipt fields", () => {
  assert.match(migration, /guard_job_application_execution_fields/);
  assert.match(migration, /guard_submission_case_receipt_fields/);
  assert.match(migration, /before insert or update on public\.job_applications/i);
  assert.match(migration, /before insert or update on public\.velora_submission_cases/i);
  assert.match(migration, /current_user in \('anon','authenticated'\)/);
  assert.match(migration, /new\.execution_state is distinct from old\.execution_state/);
  assert.match(migration, /new\.submission_reference is distinct from old\.submission_reference/);
  assert.match(migration, /new\.submission_evidence_url is distinct from old\.submission_evidence_url/);
  assert.match(migration, /new\.submitted_at is distinct from old\.submitted_at/);
  assert.match(humanSubmissionGuard, /velora_confirm_portal_submission/);
  assert.match(humanSubmissionGuard, /human_confirmed_submission/);
  assert.match(migration, /coalesce\(new\.execution_state,\x27\x27\) in \(\x27receipt_detected\x27,\x27submitted\x27\)/);
  assert.match(sqlIntegration, /authenticated browser RPC unexpectedly accepted receipt_detected/);
  assert.match(sqlIntegration, /direct application receipt update unexpectedly succeeded/);
  assert.match(sqlIntegration, /receipt candidate migration integration tests passed/);
  assert.match(browserConsole, /execution_state:"ready"/);
});


test("existing human-confirmed portal handoff remains the route for job application Submitted status", () => {
  assert.match(humanSubmissionGuard, /state = 'completed'/);
  assert.match(humanSubmissionGuard, /confirmed_by' = auth\.uid\(\)::text/);
  assert.match(humanSubmissionGuard, /provider_delivery_independently_verified', false/);
});

test("browser queue validates receipt candidate evidence without claiming independent verification", () => {
  assert.match(browserQueue, /"receipt_candidate"/);
  assert.match(browserQueue, /outcome==="receipt_candidate"/);
  assert.match(browserQueue, /it is not independently verified/);
  assert.doesNotMatch(browserQueue, /"receipt_detected"/);
});

test("operator consoles label receipt reports as candidates for review", () => {
  assert.match(browserConsole, /Save receipt candidate for review/);
  assert.match(browserConsole, /independent portal verification is required/);
  assert.match(browserConsole, /sendReport\("receipt_candidate"/);
  assert.match(submissionHub, /Save receipt candidate for review/);
  assert.match(submissionHub, /report\("receipt_candidate"/);
  assert.doesNotMatch(browserConsole, /sendReport\("receipt_detected"/);
  assert.doesNotMatch(submissionHub, /report\("receipt_detected"/);
});
