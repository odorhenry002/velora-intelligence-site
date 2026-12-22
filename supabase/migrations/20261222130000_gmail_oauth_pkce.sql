-- Add PKCE to the confidential Gmail OAuth authorization-code flow.
alter table public.velora_google_oauth_states
  add column if not exists code_verifier text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'velora_google_oauth_states_code_verifier_check'
      and conrelid = 'public.velora_google_oauth_states'::regclass
  ) then
    alter table public.velora_google_oauth_states
      add constraint velora_google_oauth_states_code_verifier_check
      check (code_verifier is null or length(code_verifier) between 43 and 128);
  end if;
end $$;
