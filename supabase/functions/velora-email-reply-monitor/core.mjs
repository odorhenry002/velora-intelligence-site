export function emailAddresses(value) {
  return String(value || "").match(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi)?.map(x => x.toLowerCase()) || [];
}
export function normalizedSubject(value) {
  return String(value || "").replace(/\s+/g, " ").trim().toLowerCase();
}
export function headerValue(message, name) {
  const headers = message?.payload?.headers || [];
  return headers.find(h => String(h.name || "").toLowerCase() === String(name).toLowerCase())?.value || "";
}
/** Exact recipient + subject + near-time match; ambiguous results never auto-resolve. */
export function chooseUniqueSentMatch(messages, action, windowMs = 10 * 60 * 1000) {
  const expectedRecipient = emailAddresses(action?.recipient)[0];
  const expectedSubject = normalizedSubject(action?.subject);
  const attemptedAt = Date.parse(action?.updated_at || "");
  if (!expectedRecipient || !expectedSubject || !Number.isFinite(attemptedAt)) return { status: "insufficient_data", matches: [] };
  const matches = (messages || []).filter(message => {
    const recipients = emailAddresses(headerValue(message, "To"));
    const subject = normalizedSubject(headerValue(message, "Subject"));
    const sentAt = Number(message?.internalDate);
    return recipients.includes(expectedRecipient) && subject === expectedSubject &&
      Number.isFinite(sentAt) && Math.abs(sentAt - attemptedAt) <= windowMs;
  });
  if (matches.length === 1) return { status: "matched", message: matches[0], matches };
  return { status: matches.length ? "ambiguous" : "not_found", matches };
}

/** Only explicit, high-confidence signals create durable suppression records. */
export function classifySuppression(kind, subject, snippet) {
  const text = String(subject || "") + " " + String(snippet || "");
  if (kind === "bounce") {
    if (/(abuse report|spam complaint|reported as spam|user complaint|complaint feedback loop)/i.test(text)) return "complaint";
    if (/(5\.1\.1|5\.1\.2|550 5\.1\.1|550 5\.1\.2|address not found|user unknown|recipient not found|domain.*nxdomain|no such domain|mailbox does not exist|permanent delivery failure|undeliverable)/i.test(text)) return "hard_bounce";
    return null;
  }
  if (kind === "reply" && /(unsubscribe|remove me|stop (emailing|contacting)|do not contact|don't contact)/i.test(text)) return "unsubscribe";
  return null;
}
