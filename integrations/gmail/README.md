# Gmail connection for Velora

## What is implemented

The deployed `velora-action-dispatcher` supports:
- Sending an exact email or negotiation message only after a workspace owner approves the action and `email_enabled=true`.
- Recording the Gmail provider message ID.
- Creating a tracked negotiation thread for approved negotiation sends.
- Syncing only the Gmail threads already tracked by Velora, importing new inbound replies and flagging the thread for human review.

It does not read the whole mailbox. It does not send automatic replies. It does not accept terms.

## Required Google setup

1. In Google Cloud Console, create/select a project and enable the Gmail API.
2. Create an OAuth client for a server-side web application.
3. Authorize these scopes:
   - `https://www.googleapis.com/auth/gmail.send`
   - `https://www.googleapis.com/auth/gmail.readonly`
4. Obtain an offline refresh token for the exact Gmail account Velora is permitted to use.
5. Add the following values as **Supabase Edge Function secrets** (never to GitHub or browser JS):
   - `GOOGLE_CLIENT_ID`
   - `GOOGLE_CLIENT_SECRET`
   - `GOOGLE_REFRESH_TOKEN`
   - `GOOGLE_SENDER_EMAIL`
6. Verify that the sender address returned by Gmail matches the account authorized by the owner.
7. Enable Email workflow in Velora's Action & Approval Centre. Leave automatic sending and automatic negotiation disabled.

Google's web-server OAuth flow returns a refresh token when offline access is requested and the user consents. The current dispatcher expects the refresh token to be provisioned as a server secret; the OAuth consent screen and token provisioning have not yet been completed for this deployment.

## Operational test

1. Create a test action addressed to an email account you control.
2. Approve the action as workspace owner.
3. Click **Send approved message via Gmail**.
4. Verify the message in Sent and confirm its provider message ID in Velora.
5. Reply to that email from the test mailbox.
6. Click **Sync tracked Gmail replies**. Confirm the inbound reply appears under Negotiation inbox and the thread becomes `needs_human`.

Do not use a real counterparty for the first test. Do not enable unattended auto-send.
