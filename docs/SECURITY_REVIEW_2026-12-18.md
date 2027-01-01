# Velora Security Review — 18 December 2026

## Database access controls

- **112 public tables** inspected.
- **0 public tables** found with Row Level Security disabled.
- **403 RLS policies** reviewed.
- **0** broad `true` policies found in the reviewed public policy set.
- **0** missing policy predicates found for the checked SELECT/UPDATE/DELETE/INSERT cases.
- Two public views were found; both use `security_invoker=true`, so they inherit caller permissions and underlying RLS policies.

Core customer/order policies were reviewed: published product catalogue reads are public by design; store orders and fulfilment records are scoped to the signed-in customer; revenue-ledger access is organization-scoped with a narrow client-portal receipt/invoice exception.

## SECURITY DEFINER review

The linter warning for `public.create_organization(text)` was inspected rather than blindly revoked:

- Uses an empty search path.
- Requires `auth.uid()` and rejects unauthenticated calls.
- Validates the workspace name.
- Sets the new organization owner to the authenticated caller.
- Execute is granted to `authenticated` and `postgres`, not `PUBLIC`.

This is an intended workspace-onboarding function. Revoking authenticated execution without replacing the onboarding path could break account creation. Keep the warning documented and retest the function whenever onboarding changes.

Other privileged helpers were reviewed for restricted execution; the World Bank verification helper is service-role-only.

## Outstanding Auth setting

Supabase currently reports **Leaked Password Protection Disabled**. No Auth setting was changed in this review because the connected project tools do not expose that Auth configuration control.

Supabase documents leaked-password protection as a Pro plan-and-above feature. Check the project's current plan before considering any paid change. Do not upgrade just to clear a dashboard warning without a cost decision. At minimum, use a strong minimum password length, the strongest available character requirements, email confirmation and MFA where supported.

Dashboard location: Authentication → Sign In / Providers or Auth password security settings. Official guidance: https://supabase.com/docs/guides/auth/password-security

## Commerce tenant boundary

The current store schema is single-tenant: `store_products` and `store_orders` do not carry seller `organization_id`; payment functions reconcile revenue to the Velora organization. This is not evidence of a current cross-tenant leak, but it is a blocker to multi-tenant seller commerce. Add organization ownership to the product/order/fulfilment/ledger path and test cross-tenant access before enabling multiple sellers.

## Other controls

- No service-role key, Paystack secret, SAM.gov key or other provider credential was committed in this review.
- The source-registry health checker uses a scheduler secret and does not accept anonymous source URLs from callers; it only probes registry rows.
- Paystack webhook v13 validates raw bytes and signature before server-side transaction verification.
- No production RLS policy, Auth setting or organization-creation privilege was changed during this review.

## Remaining security work

1. Enable leaked-password protection if the current plan supports it; otherwise retain the warning and use available password-strength controls.
2. Review MFA and email-confirmation configuration in the dashboard.
3. Complete seller-organization scoping before multi-tenant commerce.
4. Re-run the Supabase security advisor after any Auth or RLS changes.


## Founder approval queue addition — 18 December 2026

A new public.founder_approval_queue table was added through migration 20261218035445_founder_action_approval_queue. RLS is enabled. Select, insert and update are restricted to organization owners/admins through private.is_org_member; created_by must equal auth.uid() on insert; no DELETE policy exists; anon has no table privileges. HTTPS-only checks apply to source, draft and signed-document URLs. Signed/completed statuses for signature-required requests require a signed document URL, signed_at and signed_by. A rollback-only authenticated owner test successfully exercised the insert → ready_for_signature → signed → completed lifecycle. The page records an externally executed signed copy; it is not an electronic-signature provider. Existing security warnings remain: leaked-password protection disabled and public.create_organization(text) SECURITY DEFINER callable by authenticated users. Do not revoke that onboarding function until its call path is reviewed.
