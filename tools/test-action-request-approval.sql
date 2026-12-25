-- Read-only post-migration assertions. Run only on disposable/staging after applying migration.
do $test$
declare
  v_oid oid;
  v_config text[];
begin
  if has_table_privilege('authenticated','public.velora_action_requests','UPDATE') then
    raise exception 'authenticated still has direct UPDATE';
  end if;
  if has_table_privilege('anon','public.velora_action_requests','TRUNCATE')
     or has_table_privilege('anon','public.velora_action_requests','TRIGGER')
     or has_table_privilege('anon','public.velora_action_requests','REFERENCES') then
    raise exception 'anon retains structural table privileges';
  end if;
  if not has_table_privilege('authenticated','public.velora_action_requests','SELECT')
     or not has_table_privilege('authenticated','public.velora_action_requests','INSERT') then
    raise exception 'authenticated read/create privileges were not preserved';
  end if;
  if exists (select 1 from pg_policies where schemaname='public'
      and tablename='velora_action_requests' and cmd='UPDATE') then
    raise exception 'A direct UPDATE RLS policy remains';
  end if;
  if not exists (select 1 from pg_trigger t
      join pg_class c on c.oid=t.tgrelid
      join pg_namespace n on n.oid=c.relnamespace
      where n.nspname='public' and c.relname='velora_action_requests'
        and t.tgname='trg_guard_action_request_client_insert'
        and not t.tgisinternal) then
    raise exception 'Client insert guard trigger is missing';
  end if;
  v_oid := to_regprocedure('public.velora_decide_action_request(uuid,text)');
  if v_oid is null then raise exception 'Owner decision RPC is missing'; end if;
  select proconfig into v_config from pg_proc where oid=v_oid;
  if not (select prosecdef from pg_proc where oid=v_oid) then
    raise exception 'RPC must be SECURITY DEFINER';
  end if;
  if not exists (select 1 from unnest(v_config) as cfg where cfg like 'search_path=%') then
    raise exception 'RPC must pin an empty search_path';
  end if;
  if not has_function_privilege('authenticated','public.velora_decide_action_request(uuid,text)','EXECUTE') then
    raise exception 'authenticated cannot execute RPC';
  end if;
  if has_function_privilege('anon','public.velora_decide_action_request(uuid,text)','EXECUTE') then
    raise exception 'anon must not execute RPC';
  end if;
end;
$test$;
