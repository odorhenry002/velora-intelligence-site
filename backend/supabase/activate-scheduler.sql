-- Run only after the named API secret "velora_scheduler" has been stored in Supabase Vault.
-- The scheduled functions themselves validate this named key with auth: "secret:velora_scheduler".
do $$
begin
  if not exists (select 1 from vault.decrypted_secrets where name = 'velora_scheduler') then
    raise exception 'Missing Vault secret velora_scheduler. Follow SECRETS_AND_LAUNCH.md first.';
  end if;
end $$;

select cron.schedule(
  'velora-ted-discovery-15m',
  '*/15 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-scheduled-ted-discovery',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 15000
    );
  $job$
);

select cron.schedule(
  'velora-worldbank-discovery-hourly',
  '17 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-scheduled-worldbank-discovery',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 120000
    );
  $job$
);

select cron.schedule(
  'velora-grantsgov-discovery-15m',
  '*/15 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-scheduled-grantsgov-discovery',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 60000
    );
  $job$
);

select cron.schedule(
  'velora-grantsgov-detail-enrichment-5m',
  '*/5 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-grantsgov-detail-enrichment',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 120000
    );
  $job$
);

select cron.schedule(
  'velora-opportunity-task-generator-15m',
  '*/15 * * * *',
  $select public.velora_enqueue_opportunity_review_jobs();$
);

select cron.schedule(
  'velora-ustda-discovery-15m',
  '*/15 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-scheduled-ustda-discovery',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 15000
    );
  $job$
);

select cron.schedule(
  'velora-remote-work-discovery-15m',
  '*/15 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-scheduled-remote-work-discovery',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := '{}'::jsonb,
      timeout_milliseconds := 15000
    );
  $job$
);


select cron.schedule(
  'velora-ai-task-worker-5m',
  '*/5 * * * *',
  $job$
    select net.http_post(
      url := 'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/velora-task-worker',
      headers := jsonb_build_object('Content-Type','application/json','apikey',(select decrypted_secret from vault.decrypted_secrets where name='velora_scheduler')),
      body := jsonb_build_object('organization_id','fe577b61-ce5a-4a47-9663-32cf9a19b2d7','batch_size',1),
      timeout_milliseconds := 60000
    );
  $job$
);

-- Keep cron's execution history bounded.
select cron.schedule(
  'velora-cron-history-cleanup-weekly',
  '17 3 * * 0',
  $$delete from cron.job_run_details where end_time < now() - interval '30 days'$$
);
