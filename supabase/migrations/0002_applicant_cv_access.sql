-- KUNANGA: controlled access to candidate CVs and application review.
-- This migration is additive; it does not delete or recreate existing data.

drop policy if exists "Organizations read applicant CVs" on storage.objects;
create policy "Organizations read applicant CVs"
on storage.objects for select to authenticated
using (
  bucket_id = 'private-cvs'
  and exists (
    select 1
    from public.applications a
    join public.opportunities o on o.id = a.opportunity_id
    where a.cv_path = storage.objects.name
      and (o.owner_id = auth.uid() or public.is_org_member(o.organization_id))
  )
);

drop policy if exists "Organization members update application status" on public.applications;
create policy "Organization members update application status"
on public.applications for update to authenticated
using (
  exists (
    select 1 from public.opportunities o
    where o.id = applications.opportunity_id
      and (o.owner_id = auth.uid() or public.is_org_member(o.organization_id))
  )
)
with check (
  exists (
    select 1 from public.opportunities o
    where o.id = applications.opportunity_id
      and (o.owner_id = auth.uid() or public.is_org_member(o.organization_id))
  )
);

-- Ensure the private CV bucket keeps PDF-only uploads and a 10 MB limit.
update storage.buckets
set public = false,
    file_size_limit = 10485760,
    allowed_mime_types = array['application/pdf']
where id = 'private-cvs';
