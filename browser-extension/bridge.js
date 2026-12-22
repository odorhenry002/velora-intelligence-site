(() => {
  const allowed = new Set([
    "https://odorhenry002.github.io",
    "https://velora-intelligence-site.netlify.app",
    "https://velora-intelligence-site.vercel.app"
  ]);
  if (!allowed.has(location.origin)) return;
  chrome.runtime.onMessage.addListener((message) => {
    if (message?.type === "VELORA_AGENT_REPORT") {
      window.postMessage({ type: "VELORA_AGENT_REPORT", report: message.report || {} }, location.origin);
    }
  });
  window.addEventListener("message", async (event) => {
    if (event.source !== window || event.origin !== location.origin) return;
    if (event.data?.type === "VELORA_QUEUE_SESSION") {\n      const session = event.data.session || null;\n      const result = await chrome.runtime.sendMessage({ type: "VELORA_SET_QUEUE_SESSION", session });\n      window.postMessage({ type: "VELORA_QUEUE_SESSION_RESULT", result: result || { ok: false } }, location.origin);\n      return;\n    }\n    if (event.data?.type !== "VELORA_EXPORT_APPLICATION_TO_EXTENSION") return;
    const result = await chrome.runtime.sendMessage({
      type: "VELORA_SAVE_APPLICATION_PACKAGE",
      payload: event.data.payload
    });
    window.postMessage({
      type: "VELORA_EXTENSION_EXPORT_RESULT",
      result: result || { ok: false, error: "Extension did not respond." }
    }, location.origin);
  });
})();