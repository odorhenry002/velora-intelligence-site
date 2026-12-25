import { checkOutboundRecipientSafety, evaluateProspectSafety, normalizeRecipient, isValidEvidenceUrl, sendWithOutboundSafety } from "./outbound-email-safety.ts";
Deno.test("normalizes recipient case and whitespace", () => {
  if (normalizeRecipient("  Sales@Example.com ") !== "sales@example.com") throw new Error("normalization failed");
});
const base = { id:"p1", organization_id:"o1", email:"sales@example.com", contact_basis:"public_business_contact", verification_status:"verified", lead_status:"approved_to_contact", source_url:"https://example.com/contact" };
Deno.test("validates evidence URLs with a real HTTPS host", () => {
  for (const value of ["https://", "https://   ", "https://?x=1", "http://example.com", "https://user:pass@example.com"]) {
    if (isValidEvidenceUrl(value)) throw new Error("invalid evidence URL accepted: " + value);
  }
  if (!isValidEvidenceUrl("https://example.com/contact")) throw new Error("valid HTTPS URL rejected");
});
Deno.test("allows only matching verified, approved public business prospect", () => {
  const result = evaluateProspectSafety(base, "o1", "p1", "SALES@example.com");
  if (!result.ok) throw new Error("expected eligible prospect: " + result.reason);
});
for (const [name,row,org,id,email,reason] of [
  ["missing prospect",null,"o1","p1","sales@example.com","prospect_not_found"],
  ["wrong organization",base,"o2","p1","sales@example.com","prospect_scope_mismatch"],
  ["wrong prospect id",base,"o1","p2","sales@example.com","prospect_scope_mismatch"],
  ["email mismatch",base,"o1","p1","other@example.com","prospect_email_mismatch"],
  ["unverified",{...base,verification_status:"in_review"},"o1","p1","sales@example.com","prospect_not_verified"],
  ["not approved",{...base,lead_status:"qualified"},"o1","p1","sales@example.com","prospect_not_approved_to_contact"],
  ["do not contact",{...base,lead_status:"do_not_contact"},"o1","p1","sales@example.com","prospect_do_not_contact"],
  ["bad evidence",{...base,source_url:"http://example.com"},"o1","p1","sales@example.com","prospect_evidence_url_missing_or_invalid"]
] as const) {
  Deno.test("blocks " + name, () => {
    const result = evaluateProspectSafety(row, org, id, email);
    if (result.ok || result.reason !== reason) throw new Error("expected " + reason + ", got " + JSON.stringify(result));
  });
}

function fakeDb(suppression: any, prospect: any = { data: base, error: null }) {
  return {
    from(table: string) {
      let activeHoldFilter = "";
      const query: any = {
        select() { return query; }, eq() { return query; },
        or(value: string) { activeHoldFilter = value; return query; }, limit() { return query; },
        maybeSingle() {
          if (table !== "velora_email_suppressions") return Promise.resolve(prospect);
          const row = suppression?.data;
          if (row?.reason === "temporary_deferral" && row.hold_until) {
            const match = activeHoldFilter.match(/hold_until\.gt\.(.+)$/);
            const cutoff = match ? Date.parse(match[1]) : NaN;
            if (!Number.isFinite(cutoff) || Date.parse(row.hold_until) <= cutoff) {
              return Promise.resolve({ data: null, error: suppression.error || null });
            }
          }
          return Promise.resolve(suppression);
        }
      };
      return query;
    }
  };
}
Deno.test("blocks an actively suppressed recipient", async () => {
  const result = await checkOutboundRecipientSafety(fakeDb({ data: { reason: "hard_bounce" }, error: null }), {
    organizationId: "o1", recipient: "sales@example.com", businessOutreach: false
  });
  if (result.ok || !String(result.reason).startsWith("recipient_suppressed:")) throw new Error("active suppression was not enforced");
});
Deno.test("fails closed when suppression lookup fails", async () => {
  const result = await checkOutboundRecipientSafety(fakeDb({ data: null, error: { message: "table unavailable" } }), {
    organizationId: "o1", recipient: "sales@example.com", businessOutreach: false
  });
  if (result.ok || result.reason !== "suppression_lookup_failed") throw new Error("suppression lookup failure did not fail closed");
});
Deno.test("fails closed when the live prospect lookup fails", async () => {
  const result = await checkOutboundRecipientSafety(fakeDb({ data: null, error: null }, { data: null, error: { message: "query failed" } }), {
    organizationId: "o1", recipient: "sales@example.com", businessOutreach: true, prospectId: "p1"
  });
  if (result.ok || result.reason !== "prospect_lookup_failed") throw new Error("prospect lookup failure did not fail closed");
});

Deno.test("expired temporary deferral no longer suppresses the recipient", async () => {
  const result = await checkOutboundRecipientSafety(fakeDb({
    data: { reason: "temporary_deferral", hold_until: "2000-01-01T00:00:00.000Z" }, error: null
  }), { organizationId: "o1", recipient: "sales@example.com", businessOutreach: false });
  if (!result.ok) throw new Error("expired temporary deferral should not block: " + result.reason);
});
Deno.test("unexpired temporary deferral continues to suppress the recipient", async () => {
  const result = await checkOutboundRecipientSafety(fakeDb({
    data: { reason: "temporary_deferral", hold_until: "2999-01-01T00:00:00.000Z" }, error: null
  }), { organizationId: "o1", recipient: "sales@example.com", businessOutreach: false });
  if (result.ok || !String(result.reason).startsWith("recipient_suppressed:temporary_deferral"))
    throw new Error("active temporary deferral was not enforced: " + result.reason);
});

Deno.test("provider callback is never invoked when suppression lookup fails", async () => {
  let providerCalls = 0;
  const result = await sendWithOutboundSafety(
    fakeDb({ data: null, error: { message: "table unavailable" } }),
    { organizationId: "o1", recipient: "sales@example.com", businessOutreach: false },
    async () => { providerCalls++; return { id: "mock-message" }; }
  );
  if (result.ok || result.reason !== "suppression_lookup_failed" || providerCalls !== 0)
    throw new Error("provider callback ran or lookup failure did not block: " + JSON.stringify({ result, providerCalls }));
});
Deno.test("provider callback is never invoked for an actively suppressed recipient", async () => {
  let providerCalls = 0;
  const result = await sendWithOutboundSafety(
    fakeDb({ data: { reason: "complaint", hold_until: null }, error: null }),
    { organizationId: "o1", recipient: "sales@example.com", businessOutreach: false },
    async () => { providerCalls++; return { id: "mock-message" }; }
  );
  if (result.ok || !result.reason.startsWith("recipient_suppressed:") || providerCalls !== 0)
    throw new Error("suppressed recipient reached provider callback: " + JSON.stringify({ result, providerCalls }));
});
Deno.test("provider callback runs for a recipient that passes the safety gate", async () => {
  let providerCalls = 0;
  const result = await sendWithOutboundSafety(
    fakeDb({ data: null, error: null }),
    { organizationId: "o1", recipient: "sales@example.com", businessOutreach: false },
    async () => { providerCalls++; return { id: "mock-message" }; }
  );
  if (!result.ok || result.value.id !== "mock-message" || providerCalls !== 1)
    throw new Error("eligible send callback did not run exactly once: " + JSON.stringify({ result, providerCalls }));
});
