create type user_role as enum ('candidate','company','admin');
create type app_status as enum ('submetida','em_analise','entrevista','aprovada','rejeitada');
create table profiles (id uuid primary key references auth.users on delete cascade, full_name text not null, role user_role not null default 'candidate', headline text, created_at timestamptz not null default now());
create table companies (id uuid primary key default gen_random_uuid(), owner_id uuid not null unique references profiles on delete cascade, name text not null, sector text, location text);
create table opportunities (id uuid primary key default gen_random_uuid(), company_id uuid not null references companies on delete cascade, title text not null, description text not null, kind text not null, location text, deadline date, is_open boolean not null default true, created_at timestamptz not null default now());
create table applications (id uuid primary key default gen_random_uuid(), opportunity_id uuid not null references opportunities on delete cascade, candidate_id uuid not null references profiles on delete cascade, cv_path text not null, note text, status app_status not null default 'submetida', created_at timestamptz not null default now(), unique (opportunity_id, candidate_id));
create index on opportunities (company_id);
create index on applications (candidate_id);

-- o registo nunca cria administradores
create function handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, full_name, role) values (new.id, coalesce(new.raw_user_meta_data->>'full_name','Utilizador'),
    case when new.raw_user_meta_data->>'role' = 'company' then 'company'::user_role else 'candidate' end);
  return new;
end $$;
create trigger on_auth_user after insert on auth.users for each row execute function handle_new_user();

create function owns_opportunity(o uuid) returns boolean language sql stable security definer set search_path = public as
$$ select exists (select 1 from opportunities p join companies c on c.id = p.company_id where p.id = o and c.owner_id = auth.uid()) $$;

alter table profiles enable row level security;
alter table companies enable row level security;
alter table opportunities enable row level security;
alter table applications enable row level security;
-- só estas colunas podem ser alteradas pelo utilizador
revoke update on profiles, applications from anon, authenticated;
grant update (full_name, headline) on profiles to authenticated;
grant update (status) on applications to authenticated;

create policy p_read on profiles for select using (id = auth.uid() or exists (select 1 from applications a where a.candidate_id = profiles.id and owns_opportunity(a.opportunity_id)));
create policy p_update on profiles for update using (id = auth.uid());
create policy c_read on companies for select using (true);
create policy c_write on companies for all using (owner_id = auth.uid()) with check (owner_id = auth.uid() and exists (select 1 from profiles where id = auth.uid() and role = 'company'));
create policy o_read on opportunities for select using (is_open or owns_opportunity(id));
create policy o_write on opportunities for all using (exists (select 1 from companies c where c.id = company_id and c.owner_id = auth.uid())) with check (exists (select 1 from companies c where c.id = company_id and c.owner_id = auth.uid()));
create policy a_read on applications for select using (candidate_id = auth.uid() or owns_opportunity(opportunity_id));
create policy a_insert on applications for insert with check (candidate_id = auth.uid() and status = 'submetida' and cv_path like auth.uid()::text || '/%'
  and exists (select 1 from profiles where id = auth.uid() and role = 'candidate')
  and exists (select 1 from opportunities o where o.id = opportunity_id and o.is_open and (o.deadline is null or o.deadline >= current_date)));
create policy a_status on applications for update using (owns_opportunity(opportunity_id));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('cvs','cvs',false,5242880,
  array['application/pdf','application/vnd.openxmlformats-officedocument.wordprocessingml.document']);
create policy cv_own on storage.objects for all using (bucket_id = 'cvs' and (storage.foldername(name))[1] = auth.uid()::text) with check (bucket_id = 'cvs' and (storage.foldername(name))[1] = auth.uid()::text);
create policy cv_company on storage.objects for select using (bucket_id = 'cvs' and exists (select 1 from public.applications a where a.cv_path = storage.objects.name and public.owns_opportunity(a.opportunity_id)));
