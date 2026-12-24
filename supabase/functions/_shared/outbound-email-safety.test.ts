import { evaluateProspectSafety, normalizeRecipient } from "./outbound-email-safety.ts";
Deno.test("normalizes recipient case and whitespace", () => {
  if (normalizeRecipient("  Sales@Example.com ") !== "sales@example.com") throw new Error("normalization failed");
});
const base = { id:"p1", organization_id:"o1", email:"sales@example.com", contact_basis:"public_business_contact", verification_status:"verified", lead_status:"approved_to_contact", source_url:"https://example.com/contact" };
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
