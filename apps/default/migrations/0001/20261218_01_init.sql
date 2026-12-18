-- Daymark: tracks, entries, memberships (subscriptions) and invitations.
--
-- Identity comes from the Antinvestor profile service. The service verifies
-- the caller's token, then runs each request in a transaction as the role
-- daymark_client with request.jwt.claims set to {"sub": <profile_id>}.
-- Profile ids are xids, so ids referring to people are TEXT.
--
-- The service's login role owns these tables, and owners bypass row level
-- security. Requests must therefore never run as the login role: only
-- daymark_client is subject to the policies below. SECURITY DEFINER
-- functions rely on the owner's bypass.
--
-- Sync model
--   * Ids are generated on the device, so retried pushes are idempotent.
--   * Every table has server_updated_at, stamped by the server on each write.
--     Clients pull with it as the cursor; client clocks are never trusted
--     for ordering.
--   * Entries carry a revision, tracks a version. A write only applies when
--     it is newer than what the server holds: never blind last-write-wins.
--   * Deletes are tombstones (deleted_at), so they replicate to followers.

-- The role is created outside migrations (a CNPG DatabaseRole in the cluster)
-- because the login role may not create roles.
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'daymark_client') then
    raise exception 'role daymark_client does not exist; create it before migrating';
  end if;
  if not pg_has_role(current_user, 'daymark_client', 'SET') then
    raise exception 'role % must be a member of daymark_client', current_user;
  end if;
end $$;

create or replace function public.current_profile_id() returns text
language sql stable as $$
  select nullif(coalesce(current_setting('request.jwt.claims', true), '{}')::jsonb ->> 'sub', '')
$$;

create or replace function public.touch_server_updated_at() returns trigger
language plpgsql as $$
begin
  new.server_updated_at := clock_timestamp();
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- profiles: a read model of Antinvestor profiles, so track owners and
-- followers can be shown by name. Each user upserts their own row from
-- the profile service after signing in.
create table public.profiles (
  id text primary key,
  username text,
  display_name text,
  avatar_url text,
  server_updated_at timestamptz not null default clock_timestamp()
);
create index profiles_username_idx on public.profiles (lower(username));

-- ---------------------------------------------------------------------------
create table public.tracks (
  id uuid primary key,
  owner_id text not null references public.profiles (id),
  name text not null check (char_length(name) between 1 and 120),
  description text not null default '',
  value_type text not null check (value_type in ('number', 'boolean', 'duration')),
  unit text not null default '',
  frequency text not null check (frequency in ('daily', 'weekly', 'monthly')),
  visibility text not null check (visibility in ('personal', 'shared', 'public')),
  aggregation text not null check (aggregation in ('sum', 'average', 'last', 'min', 'max', 'count')),
  version integer not null default 1 check (version > 0),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp()
);
create index tracks_owner_idx on public.tracks (owner_id);
create index tracks_public_idx on public.tracks (visibility) where deleted_at is null;
create index tracks_sync_idx on public.tracks (server_updated_at);

-- Subscriptions are the spec's track_subscriptions with a role, so the
-- same relationship covers owner, contributor and follower.
create table public.track_members (
  id uuid primary key default gen_random_uuid(),
  track_id uuid not null references public.tracks (id),
  user_id text not null references public.profiles (id),
  role text not null check (role in ('owner', 'contributor', 'follower')),
  notification_enabled boolean not null default true,
  -- owner: the owner or created with the track; invitation: redeemed a
  -- share link; follow: followed while the track was public. Public
  -- followers are dropped when the track stops being public.
  joined_via text not null default 'owner' check (joined_via in ('owner', 'invitation', 'follow')),
  created_at timestamptz not null default now(),
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp(),
  unique (track_id, user_id)
);
create index track_members_user_idx on public.track_members (user_id);
create index track_members_sync_idx on public.track_members (server_updated_at);

create table public.entries (
  id uuid primary key,
  track_id uuid not null references public.tracks (id),
  recorded_by text not null references public.profiles (id),
  value double precision not null,
  note text,
  recorded_at timestamptz not null,
  revision integer not null default 1 check (revision > 0),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_updated_at timestamptz not null default clock_timestamp()
);
create index entries_track_idx on public.entries (track_id, recorded_at desc);
create index entries_sync_idx on public.entries (track_id, server_updated_at);

create table public.track_invitations (
  id uuid primary key,
  track_id uuid not null references public.tracks (id),
  invited_by text not null references public.profiles (id),
  invite_code text not null unique check (invite_code ~ '^[A-Za-z0-9]{8,32}$'),
  role text not null default 'follower' check (role in ('contributor', 'follower')),
  expires_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  server_updated_at timestamptz not null default clock_timestamp()
);

create trigger profiles_touch before insert or update on public.profiles
  for each row execute function public.touch_server_updated_at();
create trigger tracks_touch before insert or update on public.tracks
  for each row execute function public.touch_server_updated_at();
create trigger track_members_touch before insert or update on public.track_members
  for each row execute function public.touch_server_updated_at();
create trigger entries_touch before insert or update on public.entries
  for each row execute function public.touch_server_updated_at();
create trigger track_invitations_touch before insert or update on public.track_invitations
  for each row execute function public.touch_server_updated_at();

-- The owner is a member of their own track; a track's owner never changes.
create or replace function public.tracks_owner_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into track_members (track_id, user_id, role)
    values (new.id, new.owner_id, 'owner')
    on conflict (track_id, user_id) do update set role = 'owner', deleted_at = null;
  elsif new.owner_id <> old.owner_id then
    raise exception 'track owner cannot change' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger tracks_owner_guard after insert or update on public.tracks
  for each row execute function public.tracks_owner_guard();

-- Entry authorship and track never change after creation.
create or replace function public.entries_immutable_guard() returns trigger
language plpgsql as $$
begin
  if new.track_id <> old.track_id or new.recorded_by <> old.recorded_by
     or new.created_at <> old.created_at then
    raise exception 'entry track, author and creation time are immutable' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger entries_immutable_guard before update on public.entries
  for each row execute function public.entries_immutable_guard();

-- ---------------------------------------------------------------------------
-- Access rules. SECURITY DEFINER so policies can consult other tables
-- without recursing through their RLS.

create or replace function public.is_active_member(p_track uuid, p_user text, p_roles text[])
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from track_members m
    where m.track_id = p_track and m.user_id = p_user
      and m.deleted_at is null and m.role = any (p_roles)
  )
$$;

-- Personal: owner only. Shared: owner and members the owner added or
-- invited. Public: anyone. A membership that came from following a public
-- track grants nothing once the track is not public, even if it was not
-- tombstoned (a follow racing the visibility change can leave one behind).
create or replace function public.can_view_track(p_track uuid, p_user text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from tracks t
    where t.id = p_track and (
      t.owner_id = p_user
      or (t.deleted_at is null and (
            t.visibility = 'public'
            or (t.visibility = 'shared' and exists (
                  select 1 from track_members m
                  where m.track_id = t.id and m.user_id = p_user and m.deleted_at is null
                    and m.role in ('contributor', 'follower') and m.joined_via <> 'follow'))))
    )
  )
$$;

create or replace function public.can_contribute(p_track uuid, p_user text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from tracks t
    where t.id = p_track and t.deleted_at is null and (
      t.owner_id = p_user
      or (t.visibility <> 'personal'
          and public.is_active_member(t.id, p_user, array['contributor']))
    )
  )
$$;

create or replace function public.is_track_owner(p_track uuid, p_user text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from tracks t where t.id = p_track and t.owner_id = p_user)
$$;

-- ---------------------------------------------------------------------------
-- Row level security

alter table public.profiles enable row level security;
alter table public.tracks enable row level security;
alter table public.track_members enable row level security;
alter table public.entries enable row level security;
alter table public.track_invitations enable row level security;

create policy profiles_read on public.profiles for select to daymark_client using (true);
create policy profiles_insert_self on public.profiles for insert to daymark_client
  with check (id = public.current_profile_id());
create policy profiles_update_self on public.profiles for update to daymark_client
  using (id = public.current_profile_id()) with check (id = public.current_profile_id());

-- owner_id is checked inline too: on upsert the new row must pass this
-- policy before can_view_track() could find it in the table.
create policy tracks_read on public.tracks for select to daymark_client
  using (owner_id = public.current_profile_id()
         or public.can_view_track(id, public.current_profile_id()));
create policy tracks_insert_own on public.tracks for insert to daymark_client
  with check (owner_id = public.current_profile_id());
create policy tracks_update_own on public.tracks for update to daymark_client
  using (owner_id = public.current_profile_id())
  with check (owner_id = public.current_profile_id());

create policy members_read on public.track_members for select to daymark_client
  using (user_id = public.current_profile_id()
         or public.can_view_track(track_id, public.current_profile_id()));
-- Following a public track yourself, or an owner adding people directly.
create policy members_insert on public.track_members for insert to daymark_client
  with check (
    role <> 'owner' and (
      (public.is_track_owner(track_id, public.current_profile_id()) and joined_via = 'owner')
      or (user_id = public.current_profile_id() and role = 'follower' and joined_via = 'follow'
          and exists (select 1 from public.tracks t
                      where t.id = track_id and t.visibility = 'public' and t.deleted_at is null))
    )
  );
create policy members_update on public.track_members for update to daymark_client
  using (user_id = public.current_profile_id()
         or public.is_track_owner(track_id, public.current_profile_id()));

-- Members may only toggle notifications or leave (tombstone). Owners may
-- also change a non-owner's role and restore removed members. Nobody may
-- alter the owner's membership. follow_track and redeem_invitation mark
-- their transaction (daymark.joining) so the guard can allow the narrow
-- changes they make on the caller's behalf; clients cannot set it.
create or replace function public.track_members_update_guard() returns trigger
language plpgsql as $$
declare
  me text := public.current_profile_id();
  joining text := coalesce(current_setting('daymark.joining', true), '');
  is_owner boolean;
  restoring boolean := old.deleted_at is not null and new.deleted_at is null;
begin
  if me is null then
    return new; -- owner role: migrations and the Supabase import
  end if;
  is_owner := public.is_track_owner(old.track_id, me);
  if new.track_id <> old.track_id or new.user_id <> old.user_id then
    raise exception 'membership track and user are immutable' using errcode = '42501';
  end if;
  if old.role = 'owner' and (new.role <> 'owner' or new.deleted_at is not null) then
    raise exception 'owner membership cannot change' using errcode = '42501';
  end if;
  if new.role = 'owner' and old.role <> 'owner' then
    raise exception 'only the track owner can change roles' using errcode = '42501';
  end if;
  if joining = 'invitation' and old.user_id = me then
    -- redeem_invitation: may restore, promote follower to contributor, and
    -- record the invitation; it never demotes an active member.
    if new.role <> old.role and not restoring and not (old.role = 'follower' and new.role = 'contributor') then
      raise exception 'an invitation cannot demote a member' using errcode = '42501';
    end if;
  elsif joining = 'follow' and old.user_id = me then
    -- follow_track: only restores the caller as a public follower.
    if not (restoring and new.role = 'follower' and new.joined_via = 'follow'
            and exists (select 1 from public.tracks t where t.id = old.track_id
                        and t.visibility = 'public' and t.deleted_at is null)) then
      raise exception 'only public tracks can be followed' using errcode = '42501';
    end if;
  else
    if new.role <> old.role and not is_owner then
      raise exception 'only the track owner can change roles' using errcode = '42501';
    end if;
    if restoring and not is_owner then
      raise exception 'only the track owner can restore a membership' using errcode = '42501';
    end if;
    if new.joined_via <> old.joined_via then
      raise exception 'joined_via is set by the server' using errcode = '42501';
    end if;
  end if;
  if new.notification_enabled <> old.notification_enabled and old.user_id <> me then
    raise exception 'only the member can change notifications' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger track_members_update_guard before update on public.track_members
  for each row execute function public.track_members_update_guard();

-- A deleted entry is its author's only; pull_changes tells others that it is
-- gone without what it said.
create policy entries_read on public.entries for select to daymark_client
  using (public.can_view_track(track_id, public.current_profile_id())
         and (deleted_at is null or recorded_by = public.current_profile_id()));
create policy entries_insert on public.entries for insert to daymark_client
  with check (recorded_by = public.current_profile_id()
              and public.can_contribute(track_id, public.current_profile_id()));
create policy entries_update_own on public.entries for update to daymark_client
  using (recorded_by = public.current_profile_id())
  with check (recorded_by = public.current_profile_id()
              and public.can_contribute(track_id, public.current_profile_id()));

create policy invitations_owner_read on public.track_invitations for select to daymark_client
  using (public.is_track_owner(track_id, public.current_profile_id()));
create policy invitations_owner_insert on public.track_invitations for insert to daymark_client
  with check (invited_by = public.current_profile_id()
              and public.is_track_owner(track_id, public.current_profile_id()));
create policy invitations_owner_update on public.track_invitations for update to daymark_client
  using (public.is_track_owner(track_id, public.current_profile_id()));

grant usage on schema public to daymark_client;
grant select, insert, update on public.profiles, public.tracks, public.track_members,
  public.entries, public.track_invitations to daymark_client;

-- ---------------------------------------------------------------------------
-- Sync RPCs. SECURITY INVOKER: RLS still applies; they only add
-- version-aware upsert semantics.

-- Applies a track snapshot if it is newer than the server copy and returns
-- the server's current row either way, so the client can adopt it.
create or replace function public.push_track(p jsonb) returns public.tracks
language plpgsql security invoker set search_path = public as $$
declare
  result tracks;
begin
  insert into tracks as t (id, owner_id, name, description, value_type, unit, frequency,
                           visibility, aggregation, version, created_at, updated_at, deleted_at)
  values ((p->>'id')::uuid, current_profile_id(), p->>'name', coalesce(p->>'description', ''),
          p->>'value_type', coalesce(p->>'unit', ''), p->>'frequency', p->>'visibility',
          p->>'aggregation', (p->>'version')::int, (p->>'created_at')::timestamptz,
          (p->>'updated_at')::timestamptz, (p->>'deleted_at')::timestamptz)
  on conflict (id) do update set
    name = excluded.name, description = excluded.description, unit = excluded.unit,
    frequency = excluded.frequency, visibility = excluded.visibility,
    aggregation = excluded.aggregation, value_type = excluded.value_type,
    version = excluded.version, updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at
  where t.version < excluded.version;

  select * into result from tracks where id = (p->>'id')::uuid;
  return result;
end $$;

-- Applies an entry snapshot if its revision is newer. Concurrent
-- measurements are distinct entries (distinct ids), so they never collide;
-- only corrections to the same entry compete, and the higher revision wins.
create or replace function public.push_entry(p jsonb) returns public.entries
language plpgsql security invoker set search_path = public as $$
declare
  result entries;
begin
  insert into entries as e (id, track_id, recorded_by, value, note, recorded_at, revision,
                            created_at, updated_at, deleted_at)
  values ((p->>'id')::uuid, (p->>'track_id')::uuid, current_profile_id(),
          (p->>'value')::double precision, p->>'note', (p->>'recorded_at')::timestamptz,
          (p->>'revision')::int, (p->>'created_at')::timestamptz,
          (p->>'updated_at')::timestamptz, (p->>'deleted_at')::timestamptz)
  on conflict (id) do update set
    value = excluded.value, note = excluded.note, recorded_at = excluded.recorded_at,
    revision = excluded.revision, updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at
  where e.revision < excluded.revision;

  -- A stale revision skips the update and its ownership check.
  select * into result from entries
  where id = (p->>'id')::uuid and recorded_by = current_profile_id();
  if not found then
    raise exception 'this entry is not yours' using errcode = '42501';
  end if;
  return result;
end $$;

-- Follows (or re-follows) a public track. Idempotent.
create or replace function public.follow_track(p_track uuid) returns public.track_members
language plpgsql security invoker set search_path = public as $$
declare
  result track_members;
begin
  -- The insert path is checked by members_insert; the restore path by the
  -- guard trigger, which this marker narrows to public follows.
  perform set_config('daymark.joining', 'follow', true);
  insert into track_members as m (track_id, user_id, role, joined_via)
  values (p_track, current_profile_id(), 'follower', 'follow')
  on conflict (track_id, user_id) do update
    set deleted_at = null, role = 'follower', joined_via = 'follow'
  where m.deleted_at is not null;
  perform set_config('daymark.joining', '', true);
  select * into result from track_members
  where track_id = p_track and user_id = current_profile_id();
  return result;
end $$;

-- Redeems a share link. SECURITY DEFINER because the redeemer cannot yet
-- see a shared track; every check is explicit below.
create or replace function public.redeem_invitation(p_code text) returns public.track_members
language plpgsql security definer set search_path = public as $$
declare
  me text := current_profile_id();
  inv track_invitations;
  trk tracks;
  result track_members;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  select * into inv from track_invitations where invite_code = p_code;
  if not found or inv.revoked_at is not null
     or (inv.expires_at is not null and inv.expires_at < now()) then
    raise exception 'invitation is invalid or has expired' using errcode = 'P0002';
  end if;
  select * into trk from tracks where id = inv.track_id;
  if trk.deleted_at is not null or trk.visibility = 'personal' then
    raise exception 'this track is no longer shared' using errcode = 'P0002';
  end if;
  if trk.owner_id = me then
    select * into result from track_members where track_id = trk.id and user_id = me;
    return result;
  end if;

  perform set_config('daymark.joining', 'invitation', true);
  insert into track_members as m (track_id, user_id, role, joined_via)
  values (trk.id, me, inv.role, 'invitation')
  on conflict (track_id, user_id) do update
    set deleted_at = null,
        joined_via = 'invitation',
        -- An invitation can promote a follower to contributor, never demote.
        -- Someone who left starts over with the role they are invited to.
        role = case when m.deleted_at is not null or m.role = 'follower'
                    then excluded.role else m.role end;
  perform set_config('daymark.joining', '', true);

  select * into result from track_members where track_id = trk.id and user_id = me;
  return result;
end $$;

-- Everything the caller needs to update their local copy since `since`:
-- tracks they belong to, all of their members and entries, and the
-- profiles behind them. Tracks whose membership is new or reactivated
-- since `since` come back with their full history. `revoked` lists
-- tracks the caller is a member of but can no longer see (unshared,
-- deleted or unfollowed), so the client can drop its copy.
create or replace function public.pull_changes(p_since timestamptz) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  me text := current_profile_id();
  since timestamptz := coalesce(p_since, '-infinity');
  now_ts timestamptz := clock_timestamp();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  return (
    with mine as (
      select m.track_id, m.server_updated_at as joined_at
      from track_members m
      where m.user_id = me and m.deleted_at is null
        and public.can_view_track(m.track_id, me)
    ),
    fresh as (
      select track_id from mine where joined_at > since
    ),
    t as (
      select tr.* from tracks tr join mine on mine.track_id = tr.id
      where tr.server_updated_at > since or tr.id in (select track_id from fresh)
    ),
    mem as (
      select m.* from track_members m join mine on mine.track_id = m.track_id
      where m.server_updated_at > since or m.track_id in (select track_id from fresh)
    ),
    e as (
      select en.* from entries en join mine on mine.track_id = en.track_id
      where en.server_updated_at > since or en.track_id in (select track_id from fresh)
    ),
    revoked as (
      select m.track_id from track_members m
      where m.user_id = me and m.server_updated_at > since and m.deleted_at is not null
      union
      select tr.id from tracks tr
      join track_members m on m.track_id = tr.id and m.user_id = me
      where tr.server_updated_at > since and not public.can_view_track(tr.id, me)
    ),
    -- Everyone referenced by a returned row, plus profile edits by anyone
    -- the caller shares a track with.
    people as (
      select p.* from profiles p
      where p.id in (select user_id from mem union select owner_id from t
                     union select recorded_by from e union select me)
         or (p.server_updated_at > since
             and p.id in (select m2.user_id from track_members m2
                          join mine on mine.track_id = m2.track_id))
    )
    select jsonb_build_object(
      'server_time', now_ts,
      'tracks', coalesce((select jsonb_agg(to_jsonb(t)) from t), '[]'::jsonb),
      'members', coalesce((select jsonb_agg(to_jsonb(mem)) from mem), '[]'::jsonb),
      'entries', coalesce((select jsonb_agg(to_jsonb(e)) from e), '[]'::jsonb),
      'profiles', coalesce((select jsonb_agg(to_jsonb(people)) from people), '[]'::jsonb),
      'revoked', coalesce((select jsonb_agg(track_id) from revoked), '[]'::jsonb)
    )
  );
end $$;

-- Public discovery: newest public tracks, optionally filtered by name.
create or replace function public.discover_tracks(p_query text default null, p_limit int default 30)
returns table (
  id uuid, owner_id text, owner_name text, owner_username text, name text, description text,
  value_type text, unit text, frequency text, aggregation text, follower_count bigint,
  last_entry_at timestamptz
)
language sql stable security definer set search_path = public as $$
  select t.id, t.owner_id, p.display_name, p.username, t.name, t.description, t.value_type,
         t.unit, t.frequency, t.aggregation,
         (select count(*) from track_members m
          where m.track_id = t.id and m.role <> 'owner' and m.deleted_at is null),
         (select max(recorded_at) from entries en where en.track_id = t.id and en.deleted_at is null)
  from tracks t
  join profiles p on p.id = t.owner_id
  where t.visibility = 'public' and t.deleted_at is null
    and (p_query is null or p_query = ''
         or t.name ilike '%' || p_query || '%' or t.description ilike '%' || p_query || '%')
  order by t.created_at desc
  limit least(greatest(p_limit, 1), 100)
$$;

-- Only this schema's own functions: extensions installed by a superuser
-- (pg_stat_statements) also live in public, and revoking on those fails.
do $$
declare
  f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p
           join pg_roles r on r.oid = p.proowner
           where p.pronamespace = 'public'::regnamespace and r.rolname = current_user
  loop
    execute format('revoke execute on function %s from public', f);
  end loop;
end $$;
grant execute on function
  public.current_profile_id(),
  public.is_active_member(uuid, text, text[]),
  public.can_view_track(uuid, text),
  public.can_contribute(uuid, text),
  public.is_track_owner(uuid, text),
  public.push_track(jsonb),
  public.push_entry(jsonb),
  public.follow_track(uuid),
  public.redeem_invitation(text),
  public.pull_changes(timestamptz),
  public.discover_tracks(text, int)
to daymark_client;

-- ---------------------------------------------------------------------------
-- When a track stops being public, tombstone follow-only memberships so
-- members lists and notices stay accurate. Access itself is already denied
-- by can_view_track; this is cleanup, not the security boundary.

create or replace function public.drop_public_followers() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.visibility = 'public' and new.visibility <> 'public' then
    update track_members set deleted_at = now()
    where track_id = new.id and joined_via = 'follow' and deleted_at is null;
  end if;
  return null;
end $$;
create trigger tracks_drop_public_followers after update of visibility on public.tracks
  for each row execute function public.drop_public_followers();

revoke execute on function public.drop_public_followers() from public;
