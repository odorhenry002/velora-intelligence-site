# Shopify OAuth callback implementation

This branch adds the missing callback half of the existing Shopify connection-start flow.

## Scope

- GET callback only; Shopify HMAC-SHA256 verification before state use.
- Strict `.myshopify.com` domain validation and 10-minute callback timestamp window.
- SHA-256 state lookup, exact shop/redirect/provider match, one-time atomic state consumption.
- Token exchange occurs only after signature and state checks.
- Only the exact requested read-only scopes `read_products` and `read_inventory` are accepted.
- Tokens are passed directly to a service-role-only SQL finalizer and stored in Supabase Vault; the callback never returns tokens or logs them.
- Connection and audit rows are created transactionally by the finalizer.
- No catalogue or inventory sync is started by authorization.

## Files

- `supabase/functions/commerce-connection-callback/index.ts`
- `supabase/migrations/20261224180000_shopify_oauth_finalize.sql`

## Required server secrets

- `SHOPIFY_CLIENT_ID`
- `SHOPIFY_CLIENT_SECRET`

Existing Supabase URL and service-role secret are required by the project.

Exact registered callback URL:

`https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/commerce-connection-callback`

## Safety gate

Do not set `COMMERCE_SHOPIFY_CALLBACK_READY=true` yet. This branch is an implementation candidate, not an end-to-end verified connection. It still needs migration review/application, function deployment, automated HMAC/state/Vault tests, provider app configuration, and a controlled merchant authorization. The existing connection-start endpoint must remain fail-closed until all gates pass.

## First sync boundary

Even after authorization, only read-only catalogue and inventory jobs are in scope. Order/customer data, listing publication, price changes, stock writes, cancellations, refunds and fulfilment mutations remain disabled.
