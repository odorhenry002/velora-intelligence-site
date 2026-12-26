import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
const source = readFileSync(new URL("../supabase/functions/store-admin-ops/index.ts", import.meta.url), "utf8");

test("store admin CORS uses exact approved production and preview origins", () => {
  assert.match(source, /https:\/\/velora-intelligence-site\.vercel\.app/);
  assert.match(source, /https:\/\/velora-intelligence-site-org\.vercel\.app/);
  assert.match(source, /https:\/\/velora-intelligence-org\.github\.io/);
  assert.match(source, /https:\/\/velora-intelligence-site\.netlify\.app/);
  assert.match(source, /ALLOWED_ORIGINS\.has\(origin\)/);
  assert.doesNotMatch(source, /Access-Control-Allow-Origin["']?\s*:\s*["']\*["']/);
});

test("unknown browser origins are rejected before request processing", () => {
  const reject = source.indexOf('if (origin && !ALLOWED_ORIGINS.has(origin))');
  const options = source.indexOf('if (req.method === "OPTIONS")');
  assert.ok(reject >= 0 && options > reject);
  assert.match(source, /const jsonForOrigin = \(body: unknown, status = 200\) => json\(body, status, origin\)/);
});
