# Velora Cloud Opportunity Desk — setup

The Cloud Opportunity Desk stores opportunity records in the existing Velora Supabase workspace.

## One-time database setup
1. Open the Supabase project dashboard for Velora.
2. Select **SQL Editor**.
3. Choose **New query**.
4. Open the file `backend/supabase/opportunity-desk.sql` in this GitHub repository and copy its complete contents.
5. Paste the SQL into the Supabase SQL Editor and press **Run**.
6. Wait for the success message. Do not paste passwords or secret API keys into the SQL editor.

## Open the desk
1. Sign in at `https://odorhenry002.github.io/velora-intelligence-site/auth.html`.
2. Open `https://odorhenry002.github.io/velora-intelligence-site/opportunity-desk.html`.
3. Add a real opportunity and its official source URL. Confirm the record appears in the pipeline.

## Important
- The Cloud Opportunity Desk is connected to Supabase and currently searches public listings from Remote OK, Jobicy and Arbeitnow. It does not submit applications. See `sources.html` for official procurement and employer source links; those portals are not all automatically ingested.
- Check employer legitimacy, eligibility, deadline and application requirements yourself.
- Never pay an application or recruitment fee without independently verifying the organisation.
- Applications, tenders, contracts and payments require your approval.
- Access is restricted by Supabase authentication and organisation-level row-level security.
