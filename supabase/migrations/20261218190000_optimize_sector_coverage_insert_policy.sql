-- Optimize the authenticated INSERT policy by evaluating auth.uid() once per statement.
drop policy if exists sector_country_coverage_insert_member on public.sector_country_coverage;
create policy sector_country_coverage_insert_member
on public.sector_country_coverage for insert to authenticated
with check (
  private.is_org_member(organization_id)
  and ((updated_by = (select auth.uid())) or (updated_by is null))
);
