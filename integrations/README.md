# Velora external execution integrations

This directory documents the external execution boundary. A connector is **not live** merely because it appears in the registry. Each provider must pass provider-authorized onboarding, staging tests, evidence checks, and a production verification before `integration_enabled=true` and `integration_status=verified` may be set.

## Current implementation

- `velora-action-dispatcher` (Supabase Edge Function v2): owner-authenticated, approval-gated execution dispatcher.
- Gmail: approved email/negotiation sends and tracked-thread reply sync are implemented in the dispatcher. The website connection is **not configured** until Google OAuth secrets and the sender identity are supplied.
- Portal hand-off: creates a durable manual submission attempt and opens the official portal/copies the prepared pack. It does not submit forms.
- Portal registry: Grants.gov Applicant System-to-System v2.0 is registered as `manual_fallback`, not verified or enabled.
- Negotiation: outbound approved messages are recorded; inbound replies are imported only for tracked Gmail thread IDs and are flagged `needs_human`.

## Safety invariants

1. Only the authenticated workspace owner may execute an approved action.
2. External messages must be explicitly approved and the workspace email workflow enabled.
3. No autonomous acceptance of price, payment, scope, delivery, warranty, liability, exclusivity, or contract terms.
4. A portal action is never marked submitted without provider confirmation evidence.
5. No credential, certificate private key, OAuth refresh token, or API secret belongs in GitHub or browser code.
6. Unsupported, unverified, or failed adapters fail closed to a manual hand-off.

## Provider setup guides

- [Gmail OAuth setup](./gmail/README.md)
- [Grants.gov S2S v2.0 setup](./grantsgov-s2s/README.md)
