const $ = (id) => document.getElementById(id);
async function refresh() {
  const data = await chrome.runtime.sendMessage({ type: "VELORA_GET_APPLICATION_PACKAGE" });
  const p = data?.package;
  $("package").textContent = p
    ? "Prepared: " + (p.roleTitle || "Application") + "\nTarget: " + p.targetHost + "\nExpires after 24 hours."
    : "No application package saved. Open Velora Application Engine and choose “Send to browser assistant”.";
  const report = await chrome.runtime.sendMessage({ type: "VELORA_GET_PORTAL_REPORT" });
  $("report").textContent = report?.report
    ? "Last page: " + report.report.host + "\nFields filled: " + report.report.filled + "\nBlockers: " + (report.report.blockers.join("; ") || "None reported")
    : "No page report yet.";
}
$("target").addEventListener("click", async () => {
  try {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    const url = new URL(tab.url);
    if (url.protocol !== "https:") throw new Error("Only HTTPS application pages are supported.");
    const result = await chrome.runtime.sendMessage({ type: "VELORA_SET_APPLICATION_TARGET", targetUrl: url.href });
    if (!result?.ok) throw new Error(result?.error || "Could not confirm this application host.");
    $("status").textContent = "Application target confirmed: " + result.targetHost + ". Now enable the extension on this website.";
    await refresh();
  } catch (e) { $("status").textContent = e.message || "Could not confirm this application target."; }
});
$("enable").addEventListener("click", async () => {
  try {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    const url = new URL(tab.url);
    if (url.protocol !== "https:") throw new Error("Only HTTPS websites are supported.");
    const originPattern = url.origin + "/*";
    const granted = await chrome.permissions.request({ origins: [originPattern] });
    if (!granted) throw new Error("Website permission was not granted.");
    await chrome.scripting.registerContentScripts([{
      id: "velora-portal-agent-" + url.hostname.replace(/[^a-z0-9]/gi, "-"),
      matches: [originPattern],
      js: ["portal-agent.js"],
      runAt: "document_idle",
      persistAcrossSessions: true
    }]).catch(async (error) => {
      if (!String(error.message).includes("Duplicate")) throw error;
    });
    await chrome.scripting.executeScript({ target: { tabId: tab.id }, files: ["portal-adapters.js", "portal-agent.js"] });
    $("status").textContent = "Enabled on " + url.hostname + ". Reload the page if the form was not detected.";
  } catch (e) { $("status").textContent = e.message || "Could not enable this website."; }
});
$("fill").addEventListener("click", async () => {
  try {
    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
    await chrome.scripting.executeScript({ target: { tabId: tab.id }, files: ["portal-adapters.js", "portal-agent.js"] });
    $("status").textContent = "Form scan started. Review the Velora banner on the page.";
  } catch (e) { $("status").textContent = e.message || "Could not scan this page."; }
});
$("submit").addEventListener("click", async () => {\n  try {\n    const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });\n    const p = (await chrome.runtime.sendMessage({ type: "VELORA_GET_APPLICATION_PACKAGE" }))?.package;\n    if (!p) throw new Error("No active application package.");\n    const current = new URL(tab.url);\n    if (current.protocol !== "https:" || !(current.hostname === p.targetHost || current.hostname.endsWith("." + p.targetHost))) throw new Error("Open the verified application form on " + p.targetHost + " first.");\n    if (!confirm("FINAL SUBMISSION\\n\\nRole: " + (p.roleTitle || "Application") + "\\nWebsite: " + current.hostname + "\\n\\nI have reviewed every field and attachment and authorize one submission attempt now. Continue?")) return;\n    await chrome.storage.local.set({ veloraSubmissionAttemptedForApplicationId: p.applicationId });\n    $("submit").disabled = true;\n    await chrome.scripting.executeScript({ target: { tabId: tab.id }, files: ["portal-submit.js"] });\n    $("status").textContent = "Submission action dispatched once. Wait for the portal confirmation and check the page report. If the result is uncertain, do not retry.";\n    await refresh();\n  } catch (e) { $("status").textContent = e.message || "Could not start the submission attempt."; }\n});\n$("clear").addEventListener("click", async () => {
  await chrome.runtime.sendMessage({ type: "VELORA_CLEAR_APPLICATION_PACKAGE" });
  $("status").textContent = "Saved application package cleared from this browser.";
  await refresh();
});
refresh();