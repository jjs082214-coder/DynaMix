insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('dmx-places', 'dmx-places', false, 52428800, array['application/json', 'application/octet-stream', 'text/plain']),
  ('creator-assets', 'creator-assets', false, 20971520, array['image/png', 'image/jpeg', 'image/webp', 'model/gltf-binary', 'application/octet-stream'])
on conflict (id) do update
set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create table if not exists public.creator_assets (
  id uuid primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  asset_type text not null check (asset_type in ('clothing', 'ugc')),
  name text not null check (length(name) between 1 and 80),
  storage_path text not null unique,
  content_type text not null,
  byte_size bigint not null check (byte_size between 1 and 20971520),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  check (storage_path like (owner_id::text || '/' || asset_type || '/%')),
  check (
    (asset_type = 'clothing' and content_type in ('image/png', 'image/jpeg', 'image/webp'))
    or (asset_type = 'ugc' and content_type in ('image/png', 'image/jpeg', 'image/webp', 'model/gltf-binary', 'application/octet-stream'))
  )
);

alter table public.creator_assets enable row level security;
revoke all on public.creator_assets from anon, authenticated;
grant select, insert, delete on public.creator_assets to authenticated;

create policy creator_assets_read_own
on public.creator_assets for select to authenticated
using (owner_id = auth.uid());

create policy creator_assets_insert_own_pending
on public.creator_assets for insert to authenticated
with check (owner_id = auth.uid() and status = 'pending');

create policy creator_assets_delete_own
on public.creator_assets for delete to authenticated
using (owner_id = auth.uid());

create policy dmx_places_upload_own
on storage.objects for insert to authenticated
with check (
  bucket_id = 'dmx-places'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy dmx_places_read_own
on storage.objects for select to authenticated
using (
  bucket_id = 'dmx-places'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy dmx_places_delete_own
on storage.objects for delete to authenticated
using (
  bucket_id = 'dmx-places'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy creator_assets_upload_own
on storage.objects for insert to authenticated
with check (
  bucket_id = 'creator-assets'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy creator_assets_read_own
on storage.objects for select to authenticated
using (
  bucket_id = 'creator-assets'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy creator_assets_delete_own
on storage.objects for delete to authenticated
using (
  bucket_id = 'creator-assets'
  and (storage.foldername(name))[1] = auth.uid()::text
);
