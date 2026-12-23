import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const source=readFileSync(new URL("../supabase/functions/velora-scheduled-application-preparer/index.ts",import.meta.url),"utf8");
test("worker is paused by default before claiming jobs or calling providers",()=>{const guard=source.indexOf("VELORA_APPLICATION_PREPARATION_ENABLED");const claim=source.indexOf('rpc("velora_claim_application_preparation_jobs"');const groq=source.indexOf("api.groq.com/openai/v1/chat/completions");assert.ok(guard>=0&&claim>guard&&groq>guard);assert.match(source,/!== "true"/);});
test("worker routes to Groq first and Gemini only as fallback",()=>{const groq=source.indexOf("api.groq.com/openai/v1/chat/completions");const gemini=source.indexOf("generativelanguage.googleapis.com");assert.ok(groq>=0&&gemini>groq);assert.match(source,/if \(!output && geminiKey\)/);});
test("worker uses bounded text extraction, fixed batch cap and records provider telemetry",()=>{assert.match(source,/extractCvText\(blob\)/);assert.match(source,/Math\.min\(1,/);assert.match(source,/fallback_used/);assert.match(source,/latency_ms/);assert.match(source,/usage/);});
test("worker saves drafts only for review and never submits",()=>{assert.match(source,/\"Ready for review\"/);assert.match(source,/No external forms, emails, or applications were submitted/);assert.match(source,/status: \"ready\"/);assert.match(source,/retry_scheduled/);});
