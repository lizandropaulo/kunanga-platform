-- KUNANGA production schema. Execute in Supabase SQL Editor or deploy with Supabase CLI.
create extension if not exists pgcrypto;
create type public.opportunity_type as enum ('emprego','estagio','bolsa','formacao');
create type public.member_role as enum ('candidate','organization','admin');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  headline text,
  location text,
  about text,
  account_type text not null default 'candidate' check(account_type in ('candidate','organization')),
  avatar_url text,
  theme text not null default 'system' check (theme in ('light','dark','system')),
  email_notifications boolean not null default true,
  push_notifications boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  description text,
  website text,
  email text,
  phone text,
  registration_document_path text,
  address text,
  logo_url text,
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected')),
  created_at timestamptz not null default now()
);
create table public.organization_members (
  organization_id uuid references public.organizations(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','recruiter','member')),
  primary key (organization_id,user_id)
);
create table public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  constraint posts_author_profile_fkey foreign key(author_id) references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 5000),
  attachment_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.post_likes (
  post_id uuid references public.posts(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id,user_id)
);
create table public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade,
  constraint comments_author_profile_fkey foreign key(author_id) references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default now()
);
create table public.opportunities (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  owner_id uuid not null references auth.users(id) on delete cascade,
  type public.opportunity_type not null,
  title text not null,
  company_name text not null,
  description text not null,
  requirements text,
  location text,
  work_mode text check (work_mode is null or work_mode in ('Remoto','Híbrido','Presencial')),
  level text,
  salary_min numeric,
  salary_max numeric,
  currency text not null default 'AOA',
  application_url text,
  deadline date,
  is_active boolean not null default true,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.applications (
  id uuid primary key default gen_random_uuid(),
  opportunity_id uuid not null references public.opportunities(id) on delete cascade,
  applicant_id uuid not null references auth.users(id) on delete cascade,
  cover_letter text,
  cv_path text,
  status text not null default 'submitted' check (status in ('submitted','reviewing','shortlisted','rejected','accepted')),
  created_at timestamptz not null default now(),
  unique(opportunity_id,applicant_id)
);
create table public.saved_opportunities (
  opportunity_id uuid references public.opportunities(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(opportunity_id,user_id)
);
create table public.connections (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references auth.users(id) on delete cascade,
  addressee_id uuid not null references auth.users(id) on delete cascade,
  constraint connections_requester_profile_fkey foreign key(requester_id) references public.profiles(id) on delete cascade,
  constraint connections_addressee_profile_fkey foreign key(addressee_id) references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','ignored','blocked')),
  created_at timestamptz not null default now(),
  unique(requester_id,addressee_id),
  check(requester_id <> addressee_id)
);
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);
create table public.conversation_members (
  conversation_id uuid references public.conversations(id) on delete cascade,
  user_id uuid references auth.users(id) on delete cascade,
  last_read_at timestamptz,
  primary key(conversation_id,user_id)
);
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check(char_length(body) between 1 and 5000),
  created_at timestamptz not null default now()
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  constraint notifications_actor_profile_fkey foreign key(actor_id) references public.profiles(id) on delete set null,
  kind text not null,
  entity_id uuid,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references auth.users(id) on delete cascade,
  target_type text not null,
  target_id uuid not null,
  reason text not null,
  details text,
  status text not null default 'open' check(status in ('open','reviewing','resolved','dismissed')),
  created_at timestamptz not null default now()
);
create index posts_created_at_idx on public.posts(created_at desc);
create index opportunities_type_active_idx on public.opportunities(type,is_active,created_at desc);
create index applications_applicant_idx on public.applications(applicant_id,created_at desc);
create index messages_conversation_idx on public.messages(conversation_id,created_at);
create index notifications_user_idx on public.notifications(user_id,created_at desc);

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id,full_name,account_type) values(new.id, coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'), coalesce(new.raw_user_meta_data->>'account_type','candidate')) on conflict(id) do nothing;
  if coalesce(new.raw_user_meta_data->>'account_type','candidate')='organization' and nullif(new.raw_user_meta_data->>'organization_name','') is not null then
    insert into public.organizations(owner_id,name,email) values(new.id,new.raw_user_meta_data->>'organization_name',new.email);
  end if;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Security-definer membership helpers avoid recursive RLS policies.
create or replace function public.is_org_member(org_id uuid, member_id uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.organization_members where organization_id=org_id and user_id=member_id);
$$;
create or replace function public.is_conversation_member(conv_id uuid, member_id uuid default auth.uid()) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.conversation_members where conversation_id=conv_id and user_id=member_id);
$$;
create or replace function public.is_platform_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((auth.jwt()->'app_metadata'->>'role') = 'admin', false);
$$;
create or replace function public.add_org_owner_as_member() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.organization_members(organization_id,user_id,role) values(new.id,new.owner_id,'owner') on conflict do nothing;
  return new;
end; $$;
create trigger organization_owner_membership after insert on public.organizations for each row execute procedure public.add_org_owner_as_member();

-- Secure RPC to create a private 1:1 conversation and add both members atomically.
create or replace function public.start_conversation(other_user uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare conv_id uuid; current_user_id uuid := auth.uid();
begin
  if current_user_id is null or other_user is null or current_user_id=other_user then raise exception 'Participantes inválidos'; end if;
  select cm1.conversation_id into conv_id from public.conversation_members cm1
    join public.conversation_members cm2 on cm1.conversation_id=cm2.conversation_id
    where cm1.user_id=current_user_id and cm2.user_id=other_user limit 1;
  if conv_id is null then
    insert into public.conversations default values returning id into conv_id;
    insert into public.conversation_members(conversation_id,user_id) values(conv_id,current_user_id),(conv_id,other_user);
  end if;
  return conv_id;
end; $$;
grant execute on function public.start_conversation(uuid) to authenticated;

-- Notifications are generated server-side from real activity.
create or replace function public.notify_connection_activity() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if TG_OP='INSERT' then
    insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(new.addressee_id,new.requester_id,'connection_request',new.id,'Recebeste um novo convite de conexão.');
  elsif TG_OP='UPDATE' and old.status is distinct from new.status and new.status='accepted' then
    insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(new.requester_id,new.addressee_id,'connection_accepted',new.id,'O teu convite de conexão foi aceite.');
  end if;
  return new;
end; $$;
create trigger connection_notification after insert or update of status on public.connections for each row execute procedure public.notify_connection_activity();
create or replace function public.notify_application_activity() returns trigger language plpgsql security definer set search_path = public as $$
declare recipient uuid; label text;
begin
  select owner_id,title into recipient,label from public.opportunities where id=new.opportunity_id;
  insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(recipient,new.applicant_id,'application',new.id,'Recebeste uma candidatura para: '||coalesce(label,'oportunidade')||'.');
  return new;
end; $$;
create trigger application_notification after insert on public.applications for each row execute procedure public.notify_application_activity();
create or replace function public.notify_post_interaction() returns trigger language plpgsql security definer set search_path = public as $$
declare recipient uuid;
begin
  if TG_TABLE_NAME='post_likes' then
    select author_id into recipient from public.posts where id=new.post_id;
    if recipient<>new.user_id then insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(recipient,new.user_id,'post_like',new.post_id,'Alguém reagiu à tua publicação.'); end if;
  else
    select author_id into recipient from public.posts where id=new.post_id;
    if recipient<>new.author_id then insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(recipient,new.author_id,'post_comment',new.post_id,'Recebeste um comentário numa publicação.'); end if;
  end if;
  return new;
end; $$;
create trigger post_like_notification after insert on public.post_likes for each row execute procedure public.notify_post_interaction();
create trigger post_comment_notification after insert on public.post_comments for each row execute procedure public.notify_post_interaction();
create or replace function public.notify_message_activity() returns trigger language plpgsql security definer set search_path = public as $$
declare recipient uuid;
begin
  for recipient in select user_id from public.conversation_members where conversation_id=new.conversation_id and user_id<>new.sender_id loop
    insert into public.notifications(user_id,actor_id,kind,entity_id,body) values(recipient,new.sender_id,'message',new.conversation_id,'Recebeste uma nova mensagem.');
  end loop;
  return new;
end; $$;
create trigger message_notification after insert on public.messages for each row execute procedure public.notify_message_activity();

-- RLS is enabled on every table reachable through the Data API.
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['profiles','organizations','organization_members','posts','post_likes','post_comments','opportunities','applications','saved_opportunities','connections','conversations','conversation_members','messages','notifications','reports'] LOOP
    EXECUTE format('alter table public.%I enable row level security',t);
  END LOOP;
END $$;

create policy "Profiles are visible to authenticated members" on public.profiles for select to authenticated using (true);
create policy "Users update own profile" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);
create policy "Users insert own profile" on public.profiles for insert to authenticated with check (auth.uid()=id);
create policy "Organization members and owners can view organizations" on public.organizations for select to authenticated using (verification_status='verified' or owner_id=auth.uid() or public.is_org_member(id));
create policy "Authenticated users can create organization profile" on public.organizations for insert to authenticated with check (owner_id=auth.uid());
create policy "Admins view all organizations" on public.organizations for select to authenticated using (public.is_platform_admin());
create policy "Admins update organizations" on public.organizations for update to authenticated using (public.is_platform_admin()) with check (public.is_platform_admin());
create policy "Owners can update organization" on public.organizations for update to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
create policy "Members can view membership" on public.organization_members for select to authenticated using (user_id=auth.uid() or public.is_org_member(organization_id));
create policy "Organization owners manage members" on public.organization_members for all to authenticated using (exists(select 1 from public.organizations o where o.id=organization_id and o.owner_id=auth.uid())) with check (exists(select 1 from public.organizations o where o.id=organization_id and o.owner_id=auth.uid()));
create policy "Authenticated users can read posts" on public.posts for select to authenticated using (true);
create policy "Users create own posts" on public.posts for insert to authenticated with check (author_id=auth.uid());
create policy "Authors update own posts" on public.posts for update to authenticated using (author_id=auth.uid()) with check (author_id=auth.uid());
create policy "Authors delete own posts" on public.posts for delete to authenticated using (author_id=auth.uid());
create policy "Likes visible to authenticated" on public.post_likes for select to authenticated using (true);
create policy "Users manage own likes" on public.post_likes for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy "Comments visible to authenticated" on public.post_comments for select to authenticated using (true);
create policy "Users add own comments" on public.post_comments for insert to authenticated with check (author_id=auth.uid());
create policy "Users delete own comments" on public.post_comments for delete to authenticated using (author_id=auth.uid());
create policy "Admins view all opportunities" on public.opportunities for select to authenticated using (public.is_platform_admin());
create policy "Approved active opportunities visible" on public.opportunities for select to authenticated using ((approved_at is not null and is_active=true) or owner_id=auth.uid() or public.is_org_member(organization_id) or public.is_platform_admin());
create policy "Org members publish opportunities" on public.opportunities for insert to authenticated with check (owner_id=auth.uid() and public.is_org_member(organization_id));
create policy "Admins review opportunities" on public.opportunities for update to authenticated using (public.is_platform_admin()) with check (public.is_platform_admin());
create policy "Org members update opportunities" on public.opportunities for update to authenticated using (public.is_org_member(organization_id) or public.is_platform_admin()) with check (public.is_org_member(organization_id) or public.is_platform_admin());
create policy "Applicants see own applications and orgs see received" on public.applications for select to authenticated using (applicant_id=auth.uid() or exists(select 1 from public.opportunities o where o.id=opportunity_id and public.is_org_member(o.organization_id)) or public.is_platform_admin());
create policy "Applicants submit own application" on public.applications for insert to authenticated with check (applicant_id=auth.uid());
create policy "Applicants withdraw own application" on public.applications for delete to authenticated using (applicant_id=auth.uid());
create policy "Users manage own saved opportunities" on public.saved_opportunities for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy "Users see own connections" on public.connections for select to authenticated using (requester_id=auth.uid() or addressee_id=auth.uid());
create policy "Users send connection requests" on public.connections for insert to authenticated with check (requester_id=auth.uid());
create policy "Participants update connections" on public.connections for update to authenticated using (requester_id=auth.uid() or addressee_id=auth.uid()) with check (requester_id=auth.uid() or addressee_id=auth.uid());
create policy "Members see conversations" on public.conversations for select to authenticated using (public.is_conversation_member(id));
create policy "Authenticated can create conversations" on public.conversations for insert to authenticated with check (true);
create policy "Members see conversation membership" on public.conversation_members for select to authenticated using (user_id=auth.uid() or public.is_conversation_member(conversation_id));
create policy "Users join conversations" on public.conversation_members for insert to authenticated with check (user_id=auth.uid() or public.is_conversation_member(conversation_id));
create policy "Users update own read status" on public.conversation_members for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy "Conversation members read messages" on public.messages for select to authenticated using (public.is_conversation_member(conversation_id));
create policy "Conversation members send messages" on public.messages for insert to authenticated with check (sender_id=auth.uid() and public.is_conversation_member(conversation_id));
create policy "Users read own notifications" on public.notifications for select to authenticated using (user_id=auth.uid());
create policy "Users update own notifications" on public.notifications for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy "Users report content" on public.reports for insert to authenticated with check (reporter_id=auth.uid());
create policy "Admins manage reports" on public.reports for all to authenticated using (public.is_platform_admin()) with check (public.is_platform_admin());
create policy "Users view own reports" on public.reports for select to authenticated using (reporter_id=auth.uid());

-- Enable live database events for core collaborative tables.
alter publication supabase_realtime add table public.posts;
alter publication supabase_realtime add table public.post_likes;
alter publication supabase_realtime add table public.post_comments;
alter publication supabase_realtime add table public.opportunities;
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.conversation_members;
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.connections;

-- Private file buckets; policies prevent users from reading another user's private CV.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
 ('avatars','avatars',true,2097152,array['image/jpeg','image/png','image/webp']),
 ('post-media','post-media',true,10485760,array['image/jpeg','image/png','image/webp']),
 ('private-cvs','private-cvs',false,10485760,array['application/pdf'])
on conflict(id) do nothing;
create policy "Authenticated avatar uploads to own folder" on storage.objects for insert to authenticated with check(bucket_id='avatars' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Avatar and public post media readable" on storage.objects for select to authenticated using(bucket_id in ('avatars','post-media') or (bucket_id='private-cvs' and (storage.foldername(name))[1]=auth.uid()::text));
create policy "Users upload own CV" on storage.objects for insert to authenticated with check(bucket_id='private-cvs' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "Users update own uploads" on storage.objects for update to authenticated using((storage.foldername(name))[1]=auth.uid()::text) with check((storage.foldername(name))[1]=auth.uid()::text);
create policy "Users delete own uploads" on storage.objects for delete to authenticated using((storage.foldername(name))[1]=auth.uid()::text);
