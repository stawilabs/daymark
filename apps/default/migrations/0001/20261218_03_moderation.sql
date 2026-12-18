-- Blocking, reporting and operator moderation.
--
-- A block works in both directions: neither person sees or joins the other's
-- tracks, and memberships between them end. In a group owned by someone else
-- both stay members; the app hides the blocked person's entries there.
--
-- These live in their own tables so that tracks, entries and profiles keep the
-- columns scripts/copy_from_supabase.sh copies.

create table public.blocks (
  blocker_id text not null references public.profiles (id),
  blocked_id text not null references public.profiles (id),
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index blocks_blocked_idx on public.blocks (blocked_id);

-- References are plain values, not foreign keys: a report outlives what it is
-- about. The snapshot is what the reporter saw, in case it is edited later.
create table public.reports (
  id uuid primary key,
  reporter_id text not null,
  -- The person whose content or behaviour is reported.
  profile_id text not null,
  track_id uuid,
  entry_id uuid,
  reason text not null check (reason in ('spam', 'harassment', 'hate', 'sexual', 'violence',
                                         'self_harm', 'child_safety', 'privacy', 'other')),
  details text not null default '' check (char_length(details) <= 1000),
  snapshot jsonb not null,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolution text
);
create index reports_open_idx on public.reports (created_at) where resolved_at is null;
create index reports_reporter_idx on public.reports (reporter_id, created_at);

-- Operator decisions. The owner keeps their own data; nobody else sees it.
create table public.track_takedowns (
  track_id uuid primary key references public.tracks (id),
  reason text not null,
  created_at timestamptz not null default now()
);
-- An entry an operator removed. Its author cannot bring it back.
create table public.entry_takedowns (
  entry_id uuid primary key,
  created_at timestamptz not null default now()
);
-- Activity names an operator removed. Nobody can create them again.
create table public.removed_activity_names (
  name_key text primary key,
  activity_id uuid not null,
  created_at timestamptz not null default now()
);
create table public.suspensions (
  profile_id text primary key references public.profiles (id),
  reason text not null,
  created_at timestamptz not null default now()
);

-- No policies and no grants: only the functions below reach these tables.
alter table public.blocks enable row level security;
alter table public.reports enable row level security;
alter table public.track_takedowns enable row level security;
alter table public.entry_takedowns enable row level security;
alter table public.removed_activity_names enable row level security;
alter table public.suspensions enable row level security;

create or replace function public.blocked_between(p_a text, p_b text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from blocks
    where (blocker_id, blocked_id) in ((p_a, p_b), (p_b, p_a))
  )
$$;

create or replace function public.is_suspended(p_user text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from suspensions where profile_id = p_user)
$$;

-- Whether others may see a track at all, whoever they are.
create or replace function public.track_allowed(p_track uuid, p_owner text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from track_takedowns where track_id = p_track)
     and not is_suspended(p_owner)
$$;

-- As in 01, plus blocks, takedowns and suspensions.
create or replace function public.can_view_track(p_track uuid, p_user text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from tracks t
    where t.id = p_track and (
      t.owner_id = p_user
      or (t.deleted_at is null
          and (t.visibility = 'public'
               or (t.visibility = 'shared' and exists (
                     select 1 from track_members m
                     where m.track_id = t.id and m.user_id = p_user and m.deleted_at is null
                       and m.role in ('contributor', 'follower') and m.joined_via <> 'follow')))
          and track_allowed(t.id, t.owner_id)
          and not blocked_between(t.owner_id, p_user))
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
          and is_active_member(t.id, p_user, array['contributor'])
          and track_allowed(t.id, t.owner_id)
          and not is_suspended(p_user)
          and not blocked_between(t.owner_id, p_user))
    )
  )
$$;

-- Nobody joins, or is added to, a track across a block or one taken down.
create or replace function public.track_members_join_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  owner text;
begin
  if current_profile_id() is null or new.role = 'owner' or new.deleted_at is not null then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.deleted_at is null then
    return new;
  end if;
  select owner_id into owner from tracks where id = new.track_id;
  if blocked_between(owner, new.user_id) or not track_allowed(new.track_id, owner) then
    raise exception 'this track is not available' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger track_members_join_guard before insert or update on public.track_members
  for each row execute function public.track_members_join_guard();

create or replace function public.entries_takedown_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if current_profile_id() is not null
     and exists (select 1 from entry_takedowns where entry_id = new.id) then
    raise exception 'this entry was removed' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger entries_takedown_guard before update on public.entries
  for each row execute function public.entries_takedown_guard();

-- Activity names are seen by everyone.
create or replace function public.activities_name_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if is_suspended(current_profile_id()) then
    raise exception 'this account is suspended' using errcode = '42501';
  end if;
  if exists (select 1 from removed_activity_names where name_key = new.name_key) then
    raise exception 'this name is not allowed' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger activities_name_guard before insert on public.activities
  for each row execute function public.activities_name_guard();

-- As in 02, without what operators have hidden.
create or replace function public.activity_person_values(
  p_activity uuid, p_from timestamptz, p_to timestamptz, p_aggregation text
) returns table (profile_id text, value double precision, country_code text, town text)
language sql stable security definer set search_path = public as $$
  with recursive
  -- Walk up to the final target, then down to everything merged into it.
  up as (
    select a.id, a.merged_into from activities a where a.id = p_activity
    union
    select a.id, a.merged_into from activities a join up on a.id = up.merged_into
  ),
  members as (
    select up.id from up where up.merged_into is null
    union
    select a.id from activities a join members m on a.merged_into = m.id
  ),
  e as (
    select en.id, en.recorded_by, en.value, en.recorded_at
    from entries en
    join tracks t on t.id = en.track_id
    join profiles p on p.id = en.recorded_by
    where t.activity_id in (select members.id from members)
      and t.deleted_at is null and t.in_rankings
      and p.in_rankings
      and track_allowed(t.id, t.owner_id) and not is_suspended(en.recorded_by)
      and en.deleted_at is null
      and en.recorded_at >= p_from and en.recorded_at < p_to
  ),
  vals as (
    select e.recorded_by,
           case p_aggregation
             when 'sum' then sum(e.value)
             when 'average' then avg(e.value)
             when 'min' then min(e.value)
             when 'max' then max(e.value)
             when 'count' then (count(*) filter (where e.value <> 0))::double precision
             when 'last' then (array_agg(e.value order by e.recorded_at desc, e.id desc))[1]
           end as v
    from e group by e.recorded_by
  )
  select vals.recorded_by, vals.v, pl.country_code, pl.town
  from vals
  left join period_places((select array_agg(vals.recorded_by) from vals), p_from, p_to) pl
    on pl.profile_id = vals.recorded_by
  where vals.v is not null
$$;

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
    and track_allowed(t.id, t.owner_id)
    and not blocked_between(t.owner_id, current_profile_id())
    and (p_query is null or p_query = ''
         or t.name ilike '%' || p_query || '%' or t.description ilike '%' || p_query || '%')
  order by t.created_at desc
  limit least(greatest(p_limit, 1), 100)
$$;

-- ---------------------------------------------------------------------------
-- For the app

-- Whether the caller and p_user are kept apart.
create or replace function public.is_blocked(p_user text) returns boolean
language sql stable security definer set search_path = public as $$
  select blocked_between(current_profile_id(), p_user)
$$;

create or replace function public.set_blocked(p_user text, p_blocked boolean) returns void
language plpgsql security definer set search_path = public as $$
declare
  me text := current_profile_id();
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if not p_blocked then
    delete from blocks where blocker_id = me and blocked_id = p_user;
    return;
  end if;
  if p_user = me then
    raise exception 'you cannot block yourself' using errcode = '22023';
  end if;
  if not exists (select 1 from profiles where id = p_user) then
    raise exception 'no such person' using errcode = '22023';
  end if;
  insert into blocks (blocker_id, blocked_id) values (me, p_user) on conflict do nothing;
  -- Tombstones tell both phones to drop the tracks.
  update track_members m set deleted_at = now()
  from tracks t
  where t.id = m.track_id and m.deleted_at is null
    and (t.owner_id, m.user_id) in ((me, p_user), (p_user, me));
end $$;

-- The people the caller has blocked, always in full.
create or replace function public.blocked_people() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'username', p.username,
           'display_name', p.display_name, 'avatar_url', p.avatar_url) order by b.created_at),
         '[]'::jsonb)
  from blocks b join profiles p on p.id = b.blocked_id
  where b.blocker_id = current_profile_id()
$$;

-- Files a report about one track, entry or person. Idempotent by id. Someone
-- who was a member may still report after leaving or blocking, because the app
-- sends both and either can arrive first.
create or replace function public.report_content(p jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
  me text := current_profile_id();
  v_track uuid := nullif(p->>'track_id', '')::uuid;
  v_entry uuid := nullif(p->>'entry_id', '')::uuid;
  v_person text := nullif(p->>'user_id', '');
  v_snapshot jsonb;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if num_nonnulls(v_track, v_entry, v_person) <> 1 then
    raise exception 'report one track, entry or person' using errcode = '22023';
  end if;
  if exists (select 1 from reports where id = (p->>'id')::uuid) then
    return;
  end if;
  if (select count(*) from reports where reporter_id = me and created_at > now() - interval '1 day') >= 50 then
    raise exception 'too many reports today' using errcode = '22023';
  end if;

  if v_entry is not null then
    select e.track_id, e.recorded_by, to_jsonb(e) into v_track, v_person, v_snapshot
    from entries e where e.id = v_entry;
  elsif v_track is not null then
    select t.owner_id, to_jsonb(t) into v_person, v_snapshot from tracks t where t.id = v_track;
  else
    select to_jsonb(q) into v_snapshot from profiles q where q.id = v_person;
  end if;
  if v_snapshot is null or (v_track is not null and not exists (
       select 1 from tracks t where t.id = v_track and (
         t.visibility = 'public' or t.owner_id = me
         or exists (select 1 from track_members m where m.track_id = t.id and m.user_id = me)))) then
    raise exception 'this cannot be reported' using errcode = '42501';
  end if;
  if v_person = me then
    raise exception 'you cannot report yourself' using errcode = '22023';
  end if;

  insert into reports (id, reporter_id, profile_id, track_id, entry_id, reason, details, snapshot)
  values ((p->>'id')::uuid, me, v_person, v_track, v_entry, p->>'reason',
          coalesce(p->>'details', ''), v_snapshot)
  on conflict (id) do nothing;
end $$;

-- ---------------------------------------------------------------------------
-- For operators: docs/store/operator-moderation.md

create view public.open_reports as
  select r.id, r.created_at, r.reason, r.details, r.profile_id, p.display_name, p.username,
         r.track_id, r.entry_id, r.snapshot, r.reporter_id,
         (select count(*) from reports o where o.profile_id = r.profile_id) as reports_about_person
  from reports r left join profiles p on p.id = r.profile_id
  where r.resolved_at is null
  order by (r.reason = 'child_safety') desc, r.created_at;

-- For the database's metrics exporter, which reads as pg_monitor: the alert
-- DaymarkReportsWaiting. It sees a number, never a report.
create or replace function public.open_report_count() returns bigint
language sql stable security definer set search_path = public as $$
  select count(*) from reports where resolved_at is null
$$;

-- Makes every phone look at the tracks again: gone, or back in full.
create or replace function public.resend_tracks(p_tracks uuid[]) returns void
language sql security definer set search_path = public as $$
  update tracks set id = id where id = any (p_tracks);
  update track_members set id = id where track_id = any (p_tracks);
$$;

create or replace function public.take_down_track(p_track uuid, p_reason text) returns void
language sql security definer set search_path = public as $$
  insert into track_takedowns (track_id, reason) values (p_track, p_reason) on conflict do nothing;
  select resend_tracks(array[p_track]);
$$;
create or replace function public.restore_track(p_track uuid) returns void
language sql security definer set search_path = public as $$
  delete from track_takedowns where track_id = p_track;
  select resend_tracks(array[p_track]);
$$;

create or replace function public.remove_entry(p_entry uuid) returns void
language sql security definer set search_path = public as $$
  update entries set deleted_at = now(), updated_at = now(), revision = revision + 1
  where id = p_entry and deleted_at is null;
  insert into entry_takedowns (entry_id) values (p_entry) on conflict do nothing;
$$;

-- The name of a community activity; tracks linked to it keep working.
create or replace function public.remove_activity_name(p_activity uuid) returns void
language sql security definer set search_path = public as $$
  insert into removed_activity_names (name_key, activity_id)
  select name_key, id from activities
  where id = p_activity and status = 'community' and name_key <> 'removed ' || id
  on conflict do nothing;
  update activities set name = 'Removed', name_key = 'removed ' || id
  where id = p_activity and status = 'community';
$$;

create or replace function public.suspend_person(p_profile text, p_reason text) returns void
language sql security definer set search_path = public as $$
  insert into suspensions (profile_id, reason) values (p_profile, p_reason) on conflict do nothing;
  select resend_tracks(array(select id from tracks where owner_id = p_profile));
$$;
create or replace function public.unsuspend_person(p_profile text) returns void
language sql security definer set search_path = public as $$
  delete from suspensions where profile_id = p_profile;
  select resend_tracks(array(select id from tracks where owner_id = p_profile));
$$;

create or replace function public.resolve_report(p_report uuid, p_resolution text) returns void
language sql security definer set search_path = public as $$
  update reports set resolved_at = now(), resolution = p_resolution where id = p_report;
$$;

revoke execute on function
  public.is_suspended(text), public.entries_takedown_guard(), public.activities_name_guard(),
  public.remove_activity_name(uuid),
  public.open_report_count(), public.blocked_between(text, text), public.track_allowed(uuid, text),
  public.track_members_join_guard(), public.is_blocked(text), public.set_blocked(text, boolean),
  public.blocked_people(), public.report_content(jsonb), public.resend_tracks(uuid[]),
  public.take_down_track(uuid, text), public.restore_track(uuid), public.remove_entry(uuid),
  public.suspend_person(text, text), public.unsuspend_person(text),
  public.resolve_report(uuid, text)
from public;
grant execute on function
  public.is_blocked(text), public.set_blocked(text, boolean),
  public.blocked_people(), public.report_content(jsonb)
to daymark_client;
grant execute on function public.open_report_count() to pg_monitor;

-- Unless it is named last, a session's temporary schema is searched first, so
-- whoever may create temporary tables could stand in for ours.
do $$
declare
  f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p
           join pg_roles r on r.oid = p.proowner
           where p.pronamespace = 'public'::regnamespace and p.prosecdef and r.rolname = current_user
  loop
    execute format('alter function %s set search_path = public, pg_temp', f);
  end loop;
end $$;
