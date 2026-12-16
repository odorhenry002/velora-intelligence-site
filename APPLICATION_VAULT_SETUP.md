# Velora private application vault

This setup creates a private Supabase Storage bucket for CVs and application documents, plus user-only metadata and application-profile tables.

## Apply the secure storage setup

1. Open the existing Supabase project for Velora.
2. Open **SQL Editor** and create a new query.
3. Open `backend/supabase/application-vault.sql` in this repository.
4. Copy the entire SQL file into the SQL Editor and run it.
5. Confirm Supabase reports **Success**. If there is an error, share only the error text.

The bucket is private. Its Storage policies restrict files to a folder named with the signed-in user's own ID. The profile and document metadata tables also use Row Level Security. CV files must not be committed to GitHub or placed in a public bucket.

## Important status

This step creates the secure storage foundation only. It does not upload a CV, build the upload screen, submit job applications, browse every website, or generate income. The next implementation step is an authenticated upload and document-management screen, followed by a controlled application queue.

Do not paste passwords, OTPs, Supabase secret/service-role keys, BVN, or identity documents into chat. Use the signed-in Supabase interface only.
