import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const read = (path) => readFileSync(new URL("../" + path, import.meta.url), "utf8");
const manifest = JSON.parse(read("browser-extension/manifest.json"));
const background = read("browser-extension/background.js");
const bridge = read("browser-extension/bridge.js");
const agent = read("browser-extension/portal-agent.js");
const popup = read("browser-extension/popup.js");
const appEngine = read("application-engine.html");
const packageEndpoint = read("supabase/functions/velora-browser-application-package/index.ts");
const adapters = read("browser-extension/portal-adapters.js");

test("Application Engine requests an authenticated tailored application package", () => {
  assert.match(appEngine, /velora-browser-application-package/);
  assert.match(appEngine, /Authorization.*Bearer.*session\.access_token/);
  assert.match(packageEndpoint, /auth\.getUser\(\)/);
  assert.match(packageEndpoint, /app\.created_by !== authData\.user\.id/);
  assert.match(packageEndpoint, /app\.status !== "Ready for review"/);
  assert.match(packageEndpoint, /target\.protocol !== "https:"/);
  assert.match(packageEndpoint, /cvBase64: toBase64\(pdf\)/);
  assert.match(packageEndpoint, /autoSubmitAllowed: false/);
});
test("extension is Manifest V3 and requests portal host access per site", () => {
  assert.equal(manifest.manifest_version, 3);
  assert.ok(manifest.optional_host_permissions.includes("https://*/*"));
  assert.ok(!manifest.host_permissions.includes("https://*/*"));
});
test("extension requires and attaches a tailored PDF resume", () => {
  assert.match(background, /cvBase64\.startsWith\("JVBERi0"\)/);
  assert.match(agent, /new File\(\[bytes\]/);
  assert.match(agent, /resumeInput\.files = transfer\.files/);
  assert.match(agent, /curriculum vitae/);
});
test("application package accepts HTTPS targets only and expires locally", () => {
  assert.match(background, /sourceUrl\.protocol !== "https:"/);
  assert.match(background, /MAX_AGE_MS = 24 \* 60 \* 60 \* 1000/);
  assert.match(background, /autoSubmitAllowed: false/);
});
test("only Velora origins can export an application package", () => {
  assert.match(background, /VELORA_ORIGINS\.has\(origin\)/);
  assert.match(bridge, /event\.source !== window/);
  assert.match(bridge, /event\.origin !== location\.origin/);
});
test("only the extension popup can confirm a redirected HTTPS application host", () => {
  assert.match(background, /VELORA_SET_APPLICATION_TARGET/);
  assert.match(background, /Only the extension popup can change the application target/);
  assert.match(background, /target\.protocol !== "https:"/);
  assert.match(popup, /VELORA_SET_APPLICATION_TARGET/);
});
test("saved application data is readable only by the extension popup or the exact target host", () => {
  assert.match(background, /fromPopup/);
  assert.match(background, /senderHost === value\.targetHost/);
  assert.match(background, /Only the extension popup can clear the saved package/);
  assert.match(background, /Portal reports are accepted only from the saved application target website/);
});
test("ATS adapter registry includes Greenhouse, Lever, Workday, SuccessFactors and Ashby", () => {
  for (const provider of ["greenhouse", "lever", "workday", "successfactors", "ashby"]) {
    assert.ok(adapters.includes('key: "' + provider + '"'));
  }
  assert.match(adapters, /applyKnownFields/);
  assert.match(adapters, /visibleSafe/);
  assert.match(adapters, /data-automation-id/);
});
test("portal agent refuses a host mismatch and skips human-only fields", () => {
  assert.match(agent, /if \(!hostMatches\(pkg\)\)/);
  assert.match(agent, /blockedLabel/);
  assert.match(agent, /captcha/i);
  assert.match(agent, /one time code|one-time-code/i);
  assert.match(agent, /signature/i);
});
test("portal agent never clicks a submit button or accepts legal declarations", () => {
  assert.doesNotMatch(agent, /\.click\(\)/);
  assert.match(agent, /checkbox.*required/);
  assert.match(agent, /no submit button was clicked/i);
});
test("extension supports user-requested per-site permission", () => {
  assert.match(popup, /chrome\.permissions\.request/);
  assert.match(popup, /chrome\.scripting\.registerContentScripts/);
});