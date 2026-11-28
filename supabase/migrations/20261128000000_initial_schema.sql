create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'New Player',
  avatar jsonb not null default '{"body":"#d8a45f","shirt":"classic"}'::jsonb,
  dynatix_balance bigint not null default 0 check (dynatix_balance >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.dynatix_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  amount bigint not null,
  reason text not null,
  reference_id text,
  created_at timestamptz not null default now(),
  unique (user_id, reason, reference_id)
);

create table if not exists public.daily_stipends (
  user_id uuid not null references auth.users(id) on delete cascade,
  stipend_date date not null,
  primary key (user_id, stipend_date)
);

create table if not exists public.verified_play_visits (
  user_id uuid not null references auth.users(id) on delete cascade,
  place_id uuid not null,
  visit_date date not null,
  verified_seconds integer not null check (verified_seconds >= 120),
  primary key (user_id, place_id, visit_date)
);

create table if not exists public.play_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  place_id uuid not null,
  started_at timestamptz not null default now(),
  last_heartbeat_at timestamptz,
  verified_seconds integer not null default 0 check (verified_seconds >= 0),
  rewarded boolean not null default false,
  expires_at timestamptz not null default (now() + interval '1 hour')
);

create table if not exists public.places (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  description text not null default '',
  visibility text not null default 'public' check (visibility in ('public','friends','private')),
  dmx_sha256 text,
  dmx_storage_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.verified_play_visits
  add constraint verified_play_visits_place_fk foreign key (place_id) references public.places(id) on delete cascade;

create table if not exists public.friend_requests (
  requester_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','blocked')),
  created_at timestamptz not null default now(),
  primary key (requester_id, recipient_id),
  check (requester_id <> recipient_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  subject text not null default '',
  body text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  description text not null default '',
  shout text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'Member' check (role in ('Owner','Admin','Member')),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.forum_posts (
  id bigint generated always as identity primary key,
  author_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null,
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email,'@',1)));
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.apply_dynatix()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.profiles
  set dynatix_balance = dynatix_balance + new.amount
  where id = new.user_id;
  if not found then raise exception 'profile does not exist'; end;
  return new;
end;
$$;
create trigger dynatix_ledger_applied
after insert on public.dynatix_ledger
for each row execute function public.apply_dynatix();

create or replace function public.claim_daily_stipend()
returns bigint language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  today date := (now() at time zone 'UTC')::date;
begin
  if uid is null then raise exception 'authentication required'; end if;
  insert into public.daily_stipends(user_id, stipend_date) values (uid, today);
  insert into public.dynatix_ledger(user_id, amount, reason, reference_id)
  values (uid, 25, 'daily_login', today::text);
  return 25;
exception when unique_violation then
  return 0;
end;
$$;

create or replace function public.award_verified_play(session_id uuid)
returns bigint language plpgsql security definer set search_path = public as $$
declare
  session_record record;
  today date := (now() at time zone 'UTC')::date;
begin
  select * into session_record
  from public.play_sessions
  where id = session_id
    and rewarded = false
    and expires_at > now()
    and verified_seconds >= 120
  for update;
  if not found then return 0; end if;
  insert into public.verified_play_visits(user_id, place_id, visit_date, verified_seconds)
  values (session_record.user_id, session_record.place_id, today, session_record.verified_seconds);
  insert into public.dynatix_ledger(user_id, amount, reason, reference_id)
  values (session_record.user_id, 1, 'verified_daily_visit',
          session_record.user_id::text || ':' || session_record.place_id::text || ':' || today::text);
  update public.play_sessions set rewarded = true where id = session_id;
  return 1;
exception when unique_violation then
  return 0;
end;
$$;

alter table public.profiles enable row level security;
alter table public.dynatix_ledger enable row level security;
alter table public.daily_stipends enable row level security;
alter table public.verified_play_visits enable row level security;
alter table public.play_sessions enable row level security;
alter table public.places enable row level security;
alter table public.friend_requests enable row level security;
alter table public.messages enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.forum_posts enable row level security;

create policy profiles_read on public.profiles for select using (true);
create policy profiles_update_own on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);
create policy ledger_read_own on public.dynatix_ledger for select using (auth.uid() = user_id);
create policy stipend_read_own on public.daily_stipends for select using (auth.uid() = user_id);
create policy visit_read_own on public.verified_play_visits for select using (auth.uid() = user_id);
create policy play_session_read_own on public.play_sessions for select using (auth.uid() = user_id);

create policy places_public_read on public.places for select using (visibility = 'public' or owner_id = auth.uid());
create policy places_owner_insert on public.places for insert with check (owner_id = auth.uid());
create policy places_owner_update on public.places for update using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy places_owner_delete on public.places for delete using (owner_id = auth.uid());

create policy friends_read on public.friend_requests for select using (auth.uid() = requester_id or auth.uid() = recipient_id);
create policy friends_insert on public.friend_requests for insert with check (auth.uid() = requester_id);
create policy friends_update on public.friend_requests for update using (auth.uid() = requester_id or auth.uid() = recipient_id);

create policy messages_read on public.messages for select using (auth.uid() = sender_id or auth.uid() = recipient_id);
create policy messages_insert on public.messages for insert with check (auth.uid() = sender_id);
create policy messages_delete on public.messages for delete using (auth.uid() = sender_id or auth.uid() = recipient_id);

create policy groups_read on public.groups for select using (true);
create policy groups_owner_insert on public.groups for insert with check (auth.uid() = owner_id);
create policy groups_owner_update on public.groups for update using (auth.uid() = owner_id);
create policy group_members_read on public.group_members for select using (true);
create policy group_members_join on public.group_members for insert with check (auth.uid() = user_id);

create policy forum_read on public.forum_posts for select using (true);
create policy forum_insert on public.forum_posts for insert with check (auth.uid() = author_id);
create policy forum_update on public.forum_posts for update using (auth.uid() = author_id);
create policy forum_delete on public.forum_posts for delete using (auth.uid() = author_id);

revoke update on public.profiles from anon, authenticated;
grant update (display_name, avatar) on public.profiles to authenticated;
revoke all on public.dynatix_ledger from anon, authenticated;
revoke all on public.daily_stipends from anon, authenticated;
revoke all on public.verified_play_visits from anon, authenticated;
revoke all on public.play_sessions from anon, authenticated;
grant select on public.dynatix_ledger to authenticated;
grant select on public.daily_stipends to authenticated;
grant select on public.verified_play_visits to authenticated;
grant select on public.play_sessions to authenticated;
grant execute on function public.claim_daily_stipend() to authenticated;
revoke execute on function public.award_verified_play(uuid) from public, anon, authenticated;
