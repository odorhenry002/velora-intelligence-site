-- Genuine two-session concurrency test for velora_claim_email_events().
-- Runs only against the disposable PostgreSQL 17 CI database.
\set ON_ERROR_STOP on
create extension if not exists dblink;

insert into public.velora_email_events(
  id,organization_id,action_request_id,kind,gmail_message_id,thread_id,
  classification,subject,snippet,processing_status,processing_attempts,
  processing_lease_until,processing_error,processed_at
) values (
  '66666666-6666-4666-8666-666666666666',
  '11111111-1111-4111-8111-111111111111',
  '44444444-4444-4444-8444-444444444444',
  'reply','gmail-concurrent-claim-fixture','thread-concurrent-claim-fixture',
  'interested','Concurrent claim fixture','Fixture body',
  'pending',0,null,null,null
)
on conflict (id) do update set
  processing_status='pending',
  processing_attempts=0,
  processing_lease_until=null,
  processing_error=null,
  processed_at=null;

select dblink_connect('event_claim_a','host=localhost port=5432 dbname=velora_test user=postgres password=postgres');
select dblink_connect('event_claim_b','host=localhost port=5432 dbname=velora_test user=postgres password=postgres');
select dblink_exec('event_claim_a', $$select set_config('request.jwt.claim.role','service_role',false)$$);
select dblink_exec('event_claim_b', $$select set_config('request.jwt.claim.role','service_role',false)$$);

-- Both independent PostgreSQL sessions issue the same RPC before either result
-- is collected. FOR UPDATE SKIP LOCKED must allow exactly one session to win.
select dblink_send_query('event_claim_a',
  $$select id from public.velora_claim_email_events(
    '44444444-4444-4444-8444-444444444444',50
  )$$);
select dblink_send_query('event_claim_b',
  $$select id from public.velora_claim_email_events(
    '44444444-4444-4444-8444-444444444444',50
  )$$);

create temporary table event_claim_a_result(id uuid);
create temporary table event_claim_b_result(id uuid);
insert into event_claim_a_result select id from dblink_get_result('event_claim_a') as t(id uuid);
insert into event_claim_b_result select id from dblink_get_result('event_claim_b') as t(id uuid);
select count(*) from dblink_get_result('event_claim_a') as t(id uuid);
select count(*) from dblink_get_result('event_claim_b') as t(id uuid);
select dblink_disconnect('event_claim_a');
select dblink_disconnect('event_claim_b');

do $$
declare a integer; b integer;
begin
  select count(*) into a from event_claim_a_result;
  select count(*) into b from event_claim_b_result;
  if a+b <> 1 then
    raise exception 'FAIL: concurrent event claims returned % winners (A %, B %)',a+b,a,b;
  end if;
  if (select processing_status from public.velora_email_events
      where id='66666666-6666-4666-8666-666666666666') <> 'processing' then
    raise exception 'FAIL: concurrently claimed event did not enter processing state';
  end if;
  if (select processing_attempts from public.velora_email_events
      where id='66666666-6666-4666-8666-666666666666') <> 1 then
    raise exception 'FAIL: event was claimed more than once';
  end if;
end $$;

select 'PASS: two concurrent event-claim RPC calls produced exactly one winner' as result;
