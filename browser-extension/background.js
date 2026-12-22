const VELORA_ORIGINS = new Set([
  "https://odorhenry002.github.io",
  "https://velora-intelligence-site.netlify.app",
  "https://velora-intelligence-site.vercel.app"
]);
const PACKAGE_KEY = "veloraApplicationPackage";
const MAX_AGE_MS = 24 * 60 * 60 * 1000;

function cleanPackage(input) {
  if (!input || typeof input !== "object") throw new Error("Application package is missing.");
  const sourceUrl = new URL(String(input.sourceUrl || ""));
  if (sourceUrl.protocol !== "https:") throw new Error("Only HTTPS application targets are accepted.");
  const fields = {};
  for (const key of ["fullName", "email", "phone", "location", "roleTitle", "organisation", "coverLetter", "applicationText", "linkedinUrl", "portfolioUrl"]) {
    const value = String(input[key] || "").trim();
    fields[key] = value.slice(0, key === "applicationText" || key === "coverLetter" ? 18000 : 500);
  }
  const cvBase64 = String(input.cvBase64 || "");
  if (!cvBase64.startsWith("JVBERi0") || cvBase64.length > 5.5 * 1024 * 1024) throw new Error("A valid, size-limited tailored CV PDF is required.");
  const supportingDocuments = Array.isArray(input.supportingDocuments) ? input.supportingDocuments.slice(0,4).map(doc => {
    const base64 = String(doc?.base64 || "");
    if (!base64 || base64.length > 3.7 * 1024 * 1024) throw new Error("A supporting document is too large for the browser assistant.");
    return {
      documentType: String(doc.documentType || "supporting").slice(0,80),
      title: String(doc.title || "Supporting document").slice(0,120),
      fileName: String(doc.fileName || "supporting-document").replace(/[^a-z0-9._ -]/gi, "_").slice(0,100),
      mimeType: String(doc.mimeType || "application/octet-stream").slice(0,120),
      base64
    };
  }) : [];
  if (supportingDocuments.reduce((n, doc) => n + doc.base64.length, 0) > 2.7 * 1024 * 1024) {
    throw new Error("Supporting documents exceed the combined browser transfer limit.");
  }
  return {
    ...fields,
    supportingDocuments,
    cvBase64,
    cvFileName: String(input.cvFileName || "Velora_Tailored_CV.pdf").replace(/[^a-z0-9._ -]/gi, "_").slice(0, 100),
    cvMimeType: "application/pdf",
    applicationId: String(input.applicationId || "").slice(0, 80),
    sourceUrl: sourceUrl.href,
    targetHost: sourceUrl.hostname.toLowerCase(),
    createdAt: Date.now(),
    autoSubmitAllowed: false,
    routeMode: "fill_and_review",
    source: "velora_signed_in_application_engine"
  };
}

chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  (async () => {
    try {
      if (message?.type === "VELORA_SAVE_APPLICATION_PACKAGE") {
        const origin = new URL(sender.url || "").origin;
        if (!VELORA_ORIGINS.has(origin)) throw new Error("Only the signed-in Velora application page can send a package.");
        const value = cleanPackage(message.payload);
        await chrome.storage.local.set({ [PACKAGE_KEY]: value, ...(sender.tab?.id ? { veloraAgentConsoleTabId: sender.tab.id } : {}) });
        sendResponse({ ok: true, applicationId: value.applicationId, targetHost: value.targetHost });
        return;
      }
      if (message?.type === "VELORA_GET_APPLICATION_PACKAGE") {
        const { [PACKAGE_KEY]: value } = await chrome.storage.local.get(PACKAGE_KEY);
        if (!value || Date.now() - Number(value.createdAt || 0) > MAX_AGE_MS) {
          await chrome.storage.local.remove(PACKAGE_KEY);
          sendResponse({ ok: true, package: null });
          return;
        }
        const fromPopup = String(sender.url || "").startsWith(chrome.runtime.getURL(""));
        const senderHost = (() => { try { return new URL(sender.url || "").hostname.toLowerCase(); } catch { return ""; } })();
        if (!fromPopup && !(senderHost === value.targetHost || senderHost.endsWith("." + value.targetHost))) {
          throw new Error("Application data is available only to the Velora popup and the saved target website.");
        }
        sendResponse({ ok: true, package: value });
        return;
      }
      if (message?.type === "VELORA_SET_APPLICATION_TARGET") {
        if (!String(sender.url || "").startsWith(chrome.runtime.getURL(""))) throw new Error("Only the extension popup can change the application target.");
        const target = new URL(String(message.targetUrl || ""));
        if (target.protocol !== "https:" || target.username || target.password) throw new Error("Only credential-free HTTPS application pages are accepted.");
        const { [PACKAGE_KEY]: saved } = await chrome.storage.local.get(PACKAGE_KEY);
        if (!saved || Date.now() - Number(saved.createdAt || 0) > MAX_AGE_MS) throw new Error("No active application package is available.");
        const updated = { ...saved, sourceUrl: target.href, targetHost: target.hostname.toLowerCase(), targetConfirmedAt: Date.now() };
        await chrome.storage.local.set({ [PACKAGE_KEY]: updated });
        sendResponse({ ok: true, targetHost: updated.targetHost });
        return;
      }
      if (message?.type === "VELORA_CLEAR_APPLICATION_PACKAGE") {
        if (!String(sender.url || "").startsWith(chrome.runtime.getURL(""))) throw new Error("Only the extension popup can clear the saved package.");
        await chrome.storage.local.remove([PACKAGE_KEY, "veloraLastPortalReport"]);
        sendResponse({ ok: true });
        return;
      }
      if (message?.type === "VELORA_LOCK_SUBMISSION_ATTEMPT") {
        const { [PACKAGE_KEY]: saved } = await chrome.storage.local.get(PACKAGE_KEY);
        const senderHost = (() => { try { return new URL(sender.url || "").hostname.toLowerCase(); } catch { return ""; } })();
        if (!saved || Date.now() - Number(saved.createdAt || 0) > MAX_AGE_MS) throw new Error("No active application package is available.");
        if (!sender.tab?.id || !(senderHost === saved.targetHost || senderHost.endsWith("." + saved.targetHost))) {
          throw new Error("Only the saved official application tab can request a submission lock.");
        }
        if (!saved.applicationId) throw new Error("This application has no stable ID; submission is blocked to prevent duplicates.");
        const legacyKey = "veloraSubmissionAttemptedForApplicationId";
        const { [legacyKey]: legacyAttempt, veloraSubmissionAttemptLocks = {} } = await chrome.storage.local.get([legacyKey, "veloraSubmissionAttemptLocks"]);
        if (veloraSubmissionAttemptLocks[saved.applicationId] || legacyAttempt === saved.applicationId) {
          throw new Error("A submission attempt is already locked for this application. Do not retry.");
        }
        const lock = { applicationId: saved.applicationId, host: senderHost, lockedAt: new Date().toISOString(), state: "locked_before_click" };
        await chrome.storage.local.set({
          [legacyKey]: saved.applicationId,
          veloraSubmissionAttemptLocks: { ...veloraSubmissionAttemptLocks, [saved.applicationId]: lock }
        });
        sendResponse({ ok: true, lock });
        return;
      }
      if (message?.type === "VELORA_PORTAL_REPORT") {
        const { [PACKAGE_KEY]: saved } = await chrome.storage.local.get(PACKAGE_KEY);
        const senderHost = (() => { try { return new URL(sender.url || "").hostname.toLowerCase(); } catch { return ""; } })();
        if (!saved || !(senderHost === saved.targetHost || senderHost.endsWith("." + saved.targetHost))) {
          throw new Error("Portal reports are accepted only from the saved application target website.");
        }
        const report = {
          at: new Date().toISOString(),
          host: String(message.host || "").slice(0, 255),
          filled: Number(message.filled || 0),
          skipped: Array.isArray(message.skipped) ? message.skipped.slice(0, 30).map(x => String(x).slice(0, 180)) : [],
          blockers: Array.isArray(message.blockers) ? message.blockers.slice(0, 20).map(x => String(x).slice(0, 180)) : [],
          submissionAttempted: message.submissionAttempted === true,
          submissionState: String(message.submissionState || "").slice(0, 80),
          submissionButton: String(message.submissionButton || "").slice(0, 120),
          receiptCandidate: message.receiptCandidate && typeof message.receiptCandidate === "object" ? {
            url: String(message.receiptCandidate.url || "").startsWith("https://") ? String(message.receiptCandidate.url).slice(0, 2048) : "",
            reference: String(message.receiptCandidate.reference || "").slice(0, 120),
            phrase: String(message.receiptCandidate.phrase || "").slice(0, 120)
          } : null
        };
        await chrome.storage.local.set({ veloraLastPortalReport: report });
        const { veloraAgentConsoleTabId } = await chrome.storage.local.get("veloraAgentConsoleTabId");
        if (Number.isInteger(veloraAgentConsoleTabId)) {
          chrome.tabs.sendMessage(veloraAgentConsoleTabId, { type: "VELORA_AGENT_REPORT", report }).catch(() => {});
        }
        sendResponse({ ok: true });
        return;
      }
      if (message?.type === "VELORA_GET_PORTAL_REPORT") {
        const { veloraLastPortalReport } = await chrome.storage.local.get("veloraLastPortalReport");
        sendResponse({ ok: true, report: veloraLastPortalReport || null });
        return;
      }
      sendResponse({ ok: false, error: "Unsupported extension message." });
    } catch (error) {
      sendResponse({ ok: false, error: error?.message || "Extension operation failed." });
    }
  })();
  return true;
});