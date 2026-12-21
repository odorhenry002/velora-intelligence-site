import test from "node:test";
import assert from "node:assert/strict";
import {targetHostMatches,isBlockedLabel,providerFor} from "../src/portal.js";

test("accepts exact HTTPS target host",()=>assert.equal(targetHostMatches("https://boards.greenhouse.io/acme/jobs/1","boards.greenhouse.io"),true));
test("accepts a subdomain of the verified target",()=>assert.equal(targetHostMatches("https://jobs.example.com/apply","example.com"),true));
test("matches host names case-insensitively",()=>assert.equal(targetHostMatches("https://JOBS.Example.com/apply","example.com"),true));
test("rejects HTTP, credentials and unrelated lookalike hosts",()=>{
  assert.equal(targetHostMatches("http://example.com/apply","example.com"),false);
  assert.equal(targetHostMatches("https://user:pass@example.com/apply","example.com"),false);
  assert.equal(targetHostMatches("https://example.com.evil.test/apply","example.com"),false);
  assert.equal(targetHostMatches("https://example.com/apply",""),false);
});
test("detects supported provider hosts",()=>{
  assert.equal(providerFor("boards.greenhouse.io"),"greenhouse");
  assert.equal(providerFor("jobs.lever.co"),"lever");
  assert.equal(providerFor("company.myworkdayjobs.com"),"workday");
  assert.equal(providerFor("jobs.ashbyhq.com"),"ashby");
  assert.equal(providerFor("careers.successfactors.eu"),"successfactors");
  assert.equal(providerFor("careers.example.org"),"generic");
});
test("blocks legal, sensitive and authentication fields",()=>{
  for(const x of ["Password","I certify this information is true","Work authorization","Date of birth","Race and ethnicity","Signature","One-time code","Required consent","Visa sponsorship"])
    assert.equal(isBlockedLabel(x),true,x);
  assert.equal(isBlockedLabel("Email address"),false);
  assert.equal(isBlockedLabel("Phone number"),false);
});