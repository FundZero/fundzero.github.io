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
