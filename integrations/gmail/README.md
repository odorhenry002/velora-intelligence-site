# Gmail integration

See [CONNECT-GMAIL.md](./CONNECT-GMAIL.md) for the complete OAuth setup for the official Velora mailbox `odorhenry56@gmail.com`.

The website uses its own Google OAuth Web application client. This is separate from the Gmail connector inside ChatGPT. The site OAuth flow is implemented by these deployed Supabase Edge Functions:

- `velora-google-oauth-start` — authenticated workspace-owner flow that creates a short-lived, single-use OAuth state and returns Google's consent URL.
- `velora-google-oauth-callback` — verifies state, exchanges the code, verifies the exact Gmail identity and stores an AES-GCM encrypted refresh token.
- `velora-action-dispatcher` — refreshes access tokens from the encrypted per-workspace connection, sends only approved messages, and syncs only tracked negotiation threads.

Required Edge Function secrets are `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, and `GMAIL_TOKEN_ENCRYPTION_KEY` (base64-encoded 32-byte random key). The callback URI is:

```
https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-google-oauth-callback
```

The requested Gmail scopes are `gmail.send` and `gmail.readonly`, plus `openid` and `email` for account verification. The mailbox connection is not active until Google Cloud credentials and Edge Function secrets are configured and the owner completes consent.

Sending and negotiation automation remain disabled by default. Outbound messages require an approved action. Inbound messages are imported only for tracked threads and flagged for human review.
