-- Least-privilege permission required by public.capture_operations_activity()
-- when the service_role writes sector_opportunities. RLS remains enabled;
-- anon/authenticated roles are not granted access by this statement.
GRANT INSERT ON TABLE public.operations_activity_events TO service_role;
