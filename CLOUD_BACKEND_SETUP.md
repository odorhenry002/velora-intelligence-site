# Velora cloud workspace — setup guide

## What has been prepared

- `backend/supabase/schema.sql`: PostgreSQL schema for user profiles, organisations, team memberships, clients, projects, tasks and a payment-status ledger.
- Row Level Security (RLS) is enabled on every application table. The policies scope records to the signed-in user's organisation membership.
- The first user who creates an organisation is automatically added as its owner.
- The payment table is only a record of expected/received amounts. It does not collect, transfer or settle money.

## Important current status

This repository is hosted as a static GitHub Pages site. The cloud database is **not connected yet**. No accounts, cloud sync or shared records are live until a Supabase project is created, the SQL is applied, and the frontend is integrated with Supabase Auth and its database API.

## Create a free Supabase project

1. Open [Supabase](https://supabase.com/) and create an account using an email you control.
2. Create a new organisation/project. Select the Free plan; do not enter payment details or upgrade just to follow this setup.
3. Choose a strong, unique database password and store it in a password manager. Never send it in ChatGPT or commit it to GitHub.
4. Open the new project's **SQL Editor**.
5. Open this repository file: `backend/supabase/schema.sql`. Copy its complete contents into a new SQL Editor query and run it.
6. If Supabase reports an SQL error, stop and share only the error text, never your password or API secret.
7. In **Project Settings → API** (wording may vary), locate the Project URL and the publishable key. These are the public-client values used by the browser SDK when protected by Auth and RLS. Do not expose a secret/service-role key.
8. Do not paste any key into a public GitHub file. For the future frontend connection, the publishable key can be configured as a public environment variable; any secret key must remain on a trusted server and never in browser code.

## Security checks before connecting a frontend

- Keep Row Level Security enabled on every exposed table.
- Test with two separate user accounts: each should see only organisations and records they belong to.
- Do not use the service-role/secret key in GitHub Pages or any browser JavaScript. It bypasses RLS.
- Do not store passwords, bank credentials, OTPs, government identity numbers or unnecessary sensitive customer information in the CRM.
- Invite team members only after a real invitation and role-management flow is implemented.
- Back up important data. Supabase Free projects can pause after a period of low activity and have no automatic backups included in the Free tier; check the current plan details.

## Next integration stage

After the project exists and the SQL has run successfully, the next code change can add Supabase Auth sign-in and replace local-only storage with authenticated database operations. That work requires the Project URL and publishable key to be configured safely. It must be tested with separate accounts before real customer data is entered.

## References

- [Supabase Free plan and pricing](https://supabase.com/pricing)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Supabase secure data guidance](https://supabase.com/docs/guides/database/secure-data)
- [Free project pausing](https://supabase.com/docs/guides/platform/free-project-pausing)
