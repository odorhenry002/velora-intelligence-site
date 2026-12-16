# Velora Application Engine setup

## Apply the database setup
1. Open the existing Supabase project and its SQL Editor.
2. Open `backend/supabase/application-engine.sql` in this repository.
3. Copy the entire file into a new SQL query and run it.
4. Confirm **Success**.

## What this creates
A private, organisation-scoped application pipeline with statuses for queued, screening, preparation, review, human approval, submission, interview, win, rejection, ineligibility and failure. It can link an application to an opportunity and to a private CV document.

## Important limits
This schema and the companion page are an application tracker and preparation workflow. They do not yet connect to employer accounts or submit forms. A submission may be marked Submitted only after the user or a verified permitted integration actually completes it and records evidence. Do not bypass CAPTCHA, MFA, access controls or portal rules. Do not sign declarations, make payments or accept binding terms automatically.
