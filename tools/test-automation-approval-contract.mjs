import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const source = readFileSync("supabase/functions/velora-automation-approval/index.ts", "utf8");

test("approval endpoint delegates the decision and audit write to one atomic RPC", () => {
  assert.match(source, /admin\.rpc\(["']velora_decide_automation_job_approval["']/);
  assert.doesNotMatch(source, /from\(["']automation_job_events["']\)\.insert/);
  assert.doesNotMatch(source, /from\(["']automation_jobs["']\)\.update/);
});

test("approval endpoint allows only the explicit production origins", () => {
  for (const origin of [
    "https://odorhenry002.github.io",
    "https://velora-intelligence-org.github.io",
    "https://velora-intelligence-site.vercel.app",
    "https://velora-intelligence-site.netlify.app"
  ]) assert.ok(source.includes(origin), "missing allowed origin: " + origin);
  assert.doesNotMatch(source, /Access-Control-Allow-Origin["']?\s*:\s*["']\*["']/);
  assert.doesNotMatch(source, /deploy-preview|[a-z0-9-]+-odorhenry64-5242\.vercel\.app/);
});
