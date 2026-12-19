create table public.campaigns (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  title text not null check (char_length(title) between 5 and 100),
  story text not null check (char_length(story) between 20 and 3000),
  wallet text not null check (wallet ~ '^[1-9A-HJ-NP-Za-km-z]{32,44}$'),
  link text check (link is null or link ~ '^https://'),
  photo text check (photo is null or photo ~ '^[a-z0-9-]{36}\.(jpg|png|webp)$'),
  payment text not null unique check (payment ~ '^[1-9A-HJ-NP-Za-km-z]{64,90}$'),
  approved boolean not null default false
);
alter table public.campaigns enable row level security;
grant insert (title, story, wallet, link, photo, payment) on public.campaigns to anon;
grant select on public.campaigns to anon;
create policy "anyone can submit" on public.campaigns for insert to anon with check (approved = false);
create policy "only approved are visible" on public.campaigns for select to anon using (approved);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', false, 3145728, array['image/jpeg','image/png','image/webp']);
create policy "anyone can upload a photo" on storage.objects for insert to anon
  with check (bucket_id = 'photos');
create policy "photos of approved campaigns" on storage.objects for select to anon
  using (bucket_id = 'photos' and exists (
    select 1 from public.campaigns c where c.photo = storage.objects.name and c.approved));

alter table public.campaigns add column needed_by date;
alter table public.campaigns add column rejected boolean not null default false;
grant insert (needed_by) on public.campaigns to anon;
create function public.board_stats() returns json language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'published', count(*) filter (where approved and not rejected),
    'pending',   count(*) filter (where not approved and not rejected),
    'rejected',  count(*) filter (where rejected))
  from public.campaigns
$$;
revoke all on function public.board_stats() from public;
grant execute on function public.board_stats() to anon;
alter policy "only approved are visible" on public.campaigns using (approved and not rejected);

-- listing is free
alter table public.campaigns alter column payment drop not null;

-- community spam flags (see supabase/functions/flag)
create table public.flags (
  campaign text not null,
  wallet text not null,
  created_at timestamptz not null default now(),
  primary key (campaign, wallet)
);
alter table public.flags enable row level security;
grant select, insert on public.flags to service_role;
create function public.flag_counts() returns json language sql stable security definer set search_path = '' as $$
  select coalesce(json_object_agg(campaign, n), '{}'::json)
  from (select campaign, count(*) n from public.flags group by campaign) c
$$;
revoke all on function public.flag_counts() from public;
grant execute on function public.flag_counts() to anon;

-- open publishing, community support and hiding
alter table public.campaigns alter column approved set default true;
alter policy "anyone can submit" on public.campaigns with check (approved and not rejected);

create table public.cheers (
  campaign text not null,
  wallet text not null,
  created_at timestamptz not null default now(),
  primary key (campaign, wallet)
);
alter table public.cheers enable row level security;
grant select, insert on public.cheers to service_role;
create function public.cheer_counts() returns json language sql stable security definer set search_path = '' as $$
  select coalesce(json_object_agg(campaign, n), '{}'::json)
  from (select campaign, count(*) n from public.cheers group by campaign) c
$$;
revoke all on function public.cheer_counts() from public;
grant execute on function public.cheer_counts() to anon;

-- three community flags hide a campaign
create function public.hidden_by_flags(campaign_id bigint) returns boolean language sql stable security definer set search_path = '' as $$
  select count(*) >= 3 from public.flags where campaign = 'db:' || campaign_id
$$;
alter policy "only approved are visible" on public.campaigns
  using (approved and not rejected and not public.hidden_by_flags(id));

create or replace function public.board_stats() returns json language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'published', count(*) filter (where approved and not rejected and not public.hidden_by_flags(id)),
    'hidden',    count(*) filter (where not rejected and public.hidden_by_flags(id)),
    'rejected',  count(*) filter (where rejected))
  from public.campaigns
$$;
