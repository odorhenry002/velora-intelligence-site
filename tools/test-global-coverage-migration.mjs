import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const migration = readFileSync(new URL("../supabase/migrations/20261223170000_seed_global_sector_country_coverage.sql", import.meta.url), "utf8");

test("seeds every active country-sector pair without claiming coverage", () => {
  assert.match(migration, /cross join public\.velora_country_catalog/i);
  assert.match(migration, /where c\.active = true/i);
  assert.match(migration, /'not_assessed'/i);
  assert.match(migration, /on conflict \(organization_id, sector_key, country_code\) do nothing/i);
});

test("does not invent source, verified-source, or opportunity counts", () => {
  assert.match(migration, /from public\.sector_source_registry source/i);
  assert.match(migration, /source\.health_status = 'healthy'/i);
  assert.match(migration, /source\.enabled = true/i);
  assert.match(migration, /from public\.sector_opportunities opportunity/i);
  assert.doesNotMatch(migration, /coverage_status\s*=\s*'verified'/i);
});

test("preserves explicit limitations for unassessed pairs", () => {
  assert.match(migration, /discovery and source verification are still required/i);
});
