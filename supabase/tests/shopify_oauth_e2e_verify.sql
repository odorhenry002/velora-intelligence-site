\\set ON_ERROR_STOP on
do $$
declare v_secret text; v_connection_count integer; v_audit_count integer;
begin
  select count(*) into v_connection_count
  from private.commerce_provider_connections
  where organization_id='22222222-2222-4222-8222-222222222222'
    and provider='shopify' and external_account_ref='velora-demo.myshopify.com'
    and connection_status='authorized'
    and granted_scopes @> array['read_products','read_inventory'];
  if v_connection_count <> 1 then raise exception 'Expected exactly one authorized connection'; end if;
  select count(*) into v_audit_count
  from private.commerce_integration_audit
  where organization_id='22222222-2222-4222-8222-222222222222'
    and event_type='authorization_completed' and outcome='success';
  if v_audit_count <> 1 then raise exception 'Expected exactly one successful audit event'; end if;
  select ds.decrypted_secret into v_secret
  from vault.decrypted_secrets ds
  join private.commerce_provider_connections c on c.token_secret_id=ds.id
  where c.external_account_ref='velora-demo.myshopify.com';
  if v_secret is null or v_secret not like '%isolated-e2e-access-token%' then
    raise exception 'Expected token to be persisted in actual Vault';
  end if;
  if exists (select 1 from pg_policies where schemaname='private'
    and tablename in ('commerce_oauth_states','commerce_provider_connections','commerce_integration_audit')) then
    raise exception 'Unexpected private-schema RLS policy';
  end if;
  raise notice 'PASS: callback used public service-role RPCs; private tables and actual Vault contain expected isolated result';
end $$;
