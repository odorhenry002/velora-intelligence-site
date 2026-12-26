-- Least-privilege correction for sector_source_registry.
-- Apply only after review; this file is a branch candidate and is not deployed.

revoke all privileges on table public.sector_source_registry from anon;
revoke references, trigger, truncate on table public.sector_source_registry from authenticated;

-- Preserve authenticated workspace CRUD; RLS continues to scope rows.
grant select, insert, update, delete on table public.sector_source_registry to authenticated;
