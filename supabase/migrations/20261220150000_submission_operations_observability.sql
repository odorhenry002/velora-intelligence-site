-- Additive observability for the existing Velora execution and submission tables.
-- Does not create a parallel queue or alter existing application data.
-- security_invoker preserves the caller's existing RLS policies.
create index if not exists velora_action_requests_uncertain_email_idx
  on public.velora_action_requests (organization_id, updated_at desc)
  where action_type = 'email' and status = 'send_uncertain';
create index if not exists velora_portal_attempts_org_status_created_idx
  on public.velora_portal_submission_attempts (organization_id, status, created_at desc);

create or replace view public.velora_submission_operations_v
with (security_invoker = true)
as
select
  o.id as organization_id,
  (select count(*) from public.sector_opportunities so where so.organization_id = o.id) as discovered_opportunities,
  (select count(*) from public.sector_opportunities so where so.organization_id = o.id and so.source_verified is true) as verified_opportunities,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.tailored_cv_draft is not null and ja.application_draft is not null) as applications_prepared,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.status in ('Queued','Preparing','Screening')) as applications_queued,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.status in ('Ready for review','Approval required')) as applications_awaiting_review,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.status = 'Submitted' and ja.submitted_at is not null and (ja.submission_reference is not null or ja.submission_evidence_url is not null)) as confirmed_submissions,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.action_type = 'email' and ar.status = 'executed' and ar.result->>'provider_status' = 'accepted') as provider_accepted_unconfirmed,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'send_uncertain') +
  (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status = 'unknown') as uncertain_submissions,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'send_uncertain') + (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status in ('unknown','awaiting_human')) as pending_reconciliation,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'failed') +
  (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status = 'failed') as failed_submissions,
  (select count(*) from public.velora_portal_connectors pc where pc.organization_id = o.id) as connector_count,
  (select count(*) from public.velora_portal_connectors pc where pc.organization_id = o.id and pc.integration_enabled is true) as enabled_connectors,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'queued') as queue_queued,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'running') as queue_running,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'waiting_human') as queue_waiting_human,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'failed' and aj.attempts >= aj.max_attempts) as queue_dead_letter,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'failed' and aj.attempts < aj.max_attempts) as queue_retryable,
  (select count(*) from public.commercial_applications ca where ca.organization_id = o.id and ca.status not in ('rejected','withdrawn','expired')) as active_commercial_applications,
  (select count(*) from public.commercial_contracts cc where cc.organization_id = o.id and cc.status in ('signed','mobilised','in_delivery','accepted','invoiced','part_paid','paid','closed') and cc.signed_document_url is not null and cc.owner_approved_by is not null) as signed_contracts,
  (select coalesce(sum(cc.amount_received),0) from public.commercial_contracts cc where cc.organization_id = o.id and cc.payment_evidence_url is not null and cc.received_at is not null) as reconciled_revenue
from public.organizations o;
grant select on public.velora_submission_operations_v to authenticated;
comment on view public.velora_submission_operations_v is
'Read-only operational metrics over existing Velora tables. Prepared, provider-accepted and receipt-confirmed submissions are counted separately. Security invoker preserves underlying RLS.';

-- Rollback: drop view if exists public.velora_submission_operations_v;
-- drop index if exists public.velora_action_requests_uncertain_email_idx;
-- drop index if exists public.velora_portal_attempts_org_status_created_idx;
