export type OutboundEligibilityInput = {
  organizationId: string;
  recipient: string;
  prospectId?: string | null;
  requireVerifiedProspect?: boolean;
  requirePublicBusinessContact?: boolean;
};

const normalizeEmail = (value: unknown) => String(value || "").trim().toLowerCase();
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export async function checkOutboundEligibility(db: any, input: OutboundEligibilityInput) {
  const recipient = normalizeEmail(input.recipient);
  if (!emailPattern.test(recipient)) return { ok: false, reason: "Recipient address is invalid." };

  // Fail closed if the shared register is unavailable or not yet installed.
  const { data: suppressions, error: suppressionError } = await db
    .from("velora_email_suppressions")
    .select("id,reason,status,hold_until")
    .eq("organization_id", input.organizationId)
    .eq("email_normalized", recipient)
    .eq("status", "active");
  if (suppressionError) throw new Error("Shared email suppression check unavailable; outbound message held.");
  const now = Date.now();
  for (const item of suppressions || []) {
    const reason = String(item.reason || "");
    if (reason === "temporary_deferral") {
      const until = item.hold_until ? Date.parse(item.hold_until) : Number.POSITIVE_INFINITY;
      if (!Number.isFinite(until) || until > now) {
        return { ok: false, reason: "Recipient is under a temporary delivery deferral." };
      }
      continue;
    }
    return { ok: false, reason: "Recipient is present in the active suppression register (" + (reason || "unspecified") + ")." };
  }

  if (input.requireVerifiedProspect || input.prospectId) {
    if (!input.prospectId) return { ok: false, reason: "A live prospect record is required for business outreach." };
    const { data: prospect, error: prospectError } = await db
      .from("global_sales_prospects")
      .select("id,organization_id,email,verification_status,lead_status,contact_basis,source_url")
      .eq("id", input.prospectId)
      .eq("organization_id", input.organizationId)
      .maybeSingle();
    if (prospectError) throw new Error("Live prospect verification unavailable; outbound message held.");
    if (!prospect) return { ok: false, reason: "The referenced prospect does not exist in this workspace." };
    if (normalizeEmail(prospect.email) !== recipient) return { ok: false, reason: "Live prospect email does not match the recipient." };
    if (prospect.verification_status !== "verified") return { ok: false, reason: "The live prospect is not verified." };
    if (prospect.lead_status !== "approved_to_contact") return { ok: false, reason: "The live prospect is not approved to contact." };
    if (!prospect.source_url) return { ok: false, reason: "The live prospect has no recorded evidence URL." };
    if (input.requirePublicBusinessContact && prospect.contact_basis !== "public_business_contact") {
      return { ok: false, reason: "The live prospect does not have the required public-business contact basis." };
    }
    if (!input.requirePublicBusinessContact && !["consent", "existing_relationship", "legitimate_interest_reviewed", "public_business_contact", "referral_permission"].includes(String(prospect.contact_basis))) {
      return { ok: false, reason: "The live prospect has no approved contact basis." };
    }
  }

  return { ok: true, reason: "Recipient and prospect checks passed." };
}
