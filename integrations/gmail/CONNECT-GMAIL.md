# Connect Velora to odorhenry56@gmail.com

The OAuth endpoints are deployed. The connection is not active until the Google Cloud client and Supabase Edge Function secrets are configured and the account owner completes the Google consent screen.

## 1. Create a Google Cloud OAuth client

1. Open https://console.cloud.google.com/
2. Create or select a project for Velora.
3. Enable **Gmail API**: https://console.cloud.google.com/apis/library/gmail.googleapis.com
4. Configure the OAuth consent screen. Choose External if this is a personal Gmail account.
5. Add `odorhenry56@gmail.com` as a test user while the app is in Testing.
6. Create Credentials → OAuth client ID → **Web application**.
7. Add this exact Authorized redirect URI:

```
https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-google-oauth-callback
```

8. Copy the Client ID and Client Secret. Never put the client secret in GitHub, website JavaScript, or a chat message.

## 2. Configure Supabase Edge Function secrets

Open Supabase Dashboard → Project Settings → Edge Functions → Secrets (or the Edge Functions secrets page):
https://supabase.com/dashboard/project/gecptrxvdjwdtlktmmry/settings/functions

Add these secrets:

- `GOOGLE_CLIENT_ID` — Google OAuth Web Client ID.
- `GOOGLE_CLIENT_SECRET` — Google OAuth Web Client Secret.
- `GMAIL_TOKEN_ENCRYPTION_KEY` — a fresh base64-encoded 32-byte random key. Generate locally with `openssl rand -base64 32`. Do not reuse your Paystack or Supabase keys.

The callback URI defaults to the exact URI above. Only set `GOOGLE_OAUTH_REDIRECT_URI` if you use that exact same value.

## 3. Complete Google consent

1. Open the deployed Velora Action & Approval Centre and sign in as the workspace owner.
2. Click **Connect / Re-authorise with Google**.
3. Choose `odorhenry56@gmail.com`.
4. Review and approve the requested scopes:
   - `openid` and `email` to verify the account identity.
   - `gmail.send` to send messages that you explicitly approve.
   - `gmail.readonly` to import replies only from negotiation threads already tracked by Velora.
5. Google redirects to Velora. The callback rejects any account other than `odorhenry56@gmail.com`, encrypts the refresh token using AES-GCM and stores it in the workspace connection table.

## 4. Verify

- Action Centre should show **Connected · odorhenry56@gmail.com**.
- Create a test email action addressed to an inbox you control, approve it, and send it.
- Verify the sent message and provider message ID.
- Reply from the test mailbox and run **Sync tracked Gmail replies**.
- Verify the reply appears in Negotiation inbox.

No automatic sending is enabled by connecting Gmail. Each outbound message still requires explicit approval.

## Google verification note

Gmail `gmail.readonly` is a restricted scope; `gmail.send` is sensitive. An OAuth app left in External / Testing is limited to configured test users, and refresh tokens for testing projects can expire after seven days. Before offering this connection broadly to Velora customers, complete Google's OAuth app verification and any required security assessment. See:
- https://developers.google.com/identity/protocols/oauth2/web-server
- https://developers.google.com/workspace/gmail/api/auth/scopes
- https://developers.google.com/workspace/gmail/api/auth/web-server

## Current deployment status

- OAuth start endpoint: deployed, JWT required.
- OAuth callback endpoint: deployed, Google redirects here.
- Dispatcher: deployed with encrypted per-workspace refresh-token support.
- Database: OAuth state and encrypted connection tables created with RLS.
- Google Cloud client and secrets: not yet configured.
- User consent and live send/reply test: pending.
