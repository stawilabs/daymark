-- Daymark: shared activities ("what is measured"), anonymous rankings and
-- entry places. Tracks may link to an activity; linking locks value type
-- and unit so every linked track measures the same thing.

-- ---------------------------------------------------------------------------
-- activities
create or replace function public.activity_name_key(p text) returns text
language sql immutable as $$
  select case
    when regexp_replace(lower(trim(p)), '[[:space:][:punct:]]+', '', 'g') = ''
      then lower(trim(p))
    else regexp_replace(lower(trim(p)), '[[:space:][:punct:]]+', '', 'g')
  end
$$;

create table public.activities (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 60),
  name_key text not null unique,
  value_type text not null check (value_type in ('number', 'boolean', 'duration')),
  unit text not null default '',
  aggregations text[] not null check (
    cardinality(aggregations) >= 1
    and aggregations <@ array['sum', 'average', 'last', 'min', 'max', 'count']
  ),
  better text not null default 'higher' check (better in ('higher', 'lower', 'none')),
  status text not null default 'community' check (status in ('curated', 'community')),
  merged_into uuid references public.activities (id),
  created_by text references public.profiles (id),
  created_at timestamptz not null default now(),
  server_updated_at timestamptz not null default clock_timestamp()
);
create index activities_sync_idx on public.activities (server_updated_at);

create trigger activities_touch before insert or update on public.activities
  for each row execute function public.touch_server_updated_at();

alter table public.activities enable row level security;
create policy activities_read on public.activities for select to daymark_client using (true);
-- created_by is not exposed: column-level select on everything else.
grant select (id, name, name_key, value_type, unit, aggregations, better, status,
              merged_into, created_at, server_updated_at)
  on public.activities to daymark_client;

-- ---------------------------------------------------------------------------
-- tracks and profiles
alter table public.tracks
  add column activity_id uuid references public.activities (id),
  add column in_rankings boolean not null default true;
create index tracks_activity_idx on public.tracks (activity_id) where activity_id is not null;

alter table public.profiles
  add column in_rankings boolean not null default true;

-- ---------------------------------------------------------------------------
-- Which ways of adding up make sense for a value type (mirrors the app).
create or replace function public.allowed_aggregations(p_value_type text) returns text[]
language sql immutable as $$
  select case p_value_type
    when 'boolean' then array['count', 'average']
    else array['sum', 'average', 'last', 'min', 'max', 'count']
  end
$$;

-- Creates a community activity, or returns the existing one when the name
-- key matches and it measures the same thing.
create or replace function public.create_activity(
  p_name text, p_value_type text, p_unit text, p_aggregations text[], p_better text
) returns public.activities
language plpgsql security definer set search_path = public as $$
declare
  k text := activity_name_key(p_name);
  existing activities;
  result activities;
begin
  if current_profile_id() is null then
    raise exception 'sign in required' using errcode = '42501';
  end if;
  if p_value_type is null or p_value_type not in ('number', 'boolean', 'duration') then
    raise exception 'invalid value type' using errcode = '22023';
  end if;
  if p_aggregations is null or cardinality(p_aggregations) < 1
     or not (p_aggregations <@ allowed_aggregations(p_value_type)) then
    raise exception 'aggregation not allowed for % activities', p_value_type
      using errcode = '22023';
  end if;

  select * into existing from activities where name_key = k;
  if found then
    if existing.value_type <> p_value_type or existing.unit <> coalesce(p_unit, '') then
      raise exception 'activity "%" already exists with a different value type or unit', existing.name
        using errcode = '22023';
    end if;
    if existing.created_by is distinct from current_profile_id() then existing.created_by := null; end if;
    return existing;
  end if;

  insert into activities (name, name_key, value_type, unit, aggregations, better, status, created_by)
  values (trim(p_name), k, p_value_type, coalesce(p_unit, ''), p_aggregations,
          coalesce(p_better, 'higher'), 'community', current_profile_id())
  on conflict (name_key) do nothing
  returning * into result;
  if result.id is null then
    select * into result from activities where name_key = k;
    if result.value_type <> p_value_type or result.unit <> coalesce(p_unit, '') then
      raise exception 'activity "%" already exists with a different value type or unit', result.name
        using errcode = '22023';
    end if;
  end if;
  if result.created_by is distinct from current_profile_id() then result.created_by := null; end if;
  return result;
end $$;

-- Folds one activity into another. Curator action: owner role only.
create or replace function public.merge_activity(p_from uuid, p_to uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  f activities;
  t activities;
begin
  if p_from = p_to then
    raise exception 'cannot merge an activity into itself' using errcode = '22023';
  end if;
  select * into f from activities where id = p_from for update;
  select * into t from activities where id = p_to for update;
  if f.id is null or t.id is null then
    raise exception 'activity not found' using errcode = '22023';
  end if;
  if f.merged_into is not null or t.merged_into is not null then
    raise exception 'activity already merged' using errcode = '22023';
  end if;
  if f.value_type <> t.value_type or f.unit <> t.unit then
    raise exception 'activities differ in value type or unit' using errcode = '22023';
  end if;

  update activities set aggregations = (
    select array_agg(a order by ord) from (
      select a, min(ord) as ord from unnest(t.aggregations || f.aggregations)
        with ordinality as u(a, ord) group by a
    ) s
  ) where id = p_to;
  update activities set merged_into = p_to where id = p_from;
  update tracks set activity_id = p_to, version = version + 1 where activity_id = p_from;
end $$;

-- ---------------------------------------------------------------------------
-- Linked tracks must match their activity, whoever writes them (RLS lets
-- owners write tracks directly, so this cannot live only in push_track).
-- A merged activity is replaced by its final target.
create or replace function public.tracks_activity_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  act activities;
begin
  loop
    select * into act from activities where id = new.activity_id;
    if not found then
      raise exception 'unknown activity' using errcode = '22023';
    end if;
    exit when act.merged_into is null;
    new.activity_id := act.merged_into;
  end loop;
  if act.value_type <> new.value_type or act.unit <> new.unit then
    raise exception 'track value type or unit differs from its activity' using errcode = '22023';
  end if;
  if not (new.aggregation = any (act.aggregations)) then
    raise exception 'aggregation not allowed for this activity' using errcode = '22023';
  end if;
  return new;
end $$;
create trigger tracks_activity_guard before insert or update on public.tracks
  for each row when (new.activity_id is not null)
  execute function public.tracks_activity_guard();

-- push_track: now carries activity_id and in_rankings. Same version-wins
-- rule as before; activity validation is the tracks trigger's job.
create or replace function public.push_track(p jsonb) returns public.tracks
language plpgsql security invoker set search_path = public as $$
declare
  result tracks;
begin
  insert into tracks as t (id, owner_id, name, description, value_type, unit, frequency,
                           visibility, aggregation, version, created_at, updated_at, deleted_at,
                           activity_id, in_rankings)
  values ((p->>'id')::uuid, current_profile_id(), p->>'name', coalesce(p->>'description', ''),
          p->>'value_type', coalesce(p->>'unit', ''), p->>'frequency', p->>'visibility',
          p->>'aggregation', (p->>'version')::int, (p->>'created_at')::timestamptz,
          (p->>'updated_at')::timestamptz, (p->>'deleted_at')::timestamptz,
          (p->>'activity_id')::uuid, coalesce((p->>'in_rankings')::boolean, true))
  on conflict (id) do update set
    name = excluded.name, description = excluded.description, unit = excluded.unit,
    frequency = excluded.frequency, visibility = excluded.visibility,
    aggregation = excluded.aggregation, value_type = excluded.value_type,
    version = excluded.version, updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at,
    activity_id = excluded.activity_id, in_rankings = excluded.in_rankings
  where t.version < excluded.version;

  select * into result from tracks where id = (p->>'id')::uuid;
  return result;
end $$;

-- ---------------------------------------------------------------------------
-- Curated seed. The first aggregation is the default.
insert into activities (name, name_key, value_type, unit, aggregations, better, status)
select s.name, activity_name_key(s.name), s.value_type, s.unit, s.aggs, s.better, 'curated'
from (values
  ('Steps', 'number', 'steps', array['sum','average','max'], 'higher'),
  ('Push-ups', 'number', 'reps', array['sum','average','max'], 'higher'),
  ('Sit-ups', 'number', 'reps', array['sum','average','max'], 'higher'),
  ('Squats', 'number', 'reps', array['sum','average','max'], 'higher'),
  ('Running', 'number', 'km', array['sum','average','max'], 'higher'),
  ('Walking', 'number', 'km', array['sum','average','max'], 'higher'),
  ('Cycling', 'number', 'km', array['sum','average','max'], 'higher'),
  ('Swimming', 'number', 'm', array['sum','average','max'], 'higher'),
  ('Workout time', 'duration', '', array['sum','average','max'], 'higher'),
  ('Reading time', 'duration', '', array['sum','average','max'], 'higher'),
  ('Pages read', 'number', 'pages', array['sum','average','max'], 'higher'),
  ('Meditation', 'duration', '', array['sum','average','max'], 'higher'),
  ('Sleep', 'duration', '', array['average','min','max'], 'higher'),
  ('Water', 'number', 'glasses', array['sum','average'], 'higher'),
  ('Fruit and veg', 'number', 'servings', array['sum','average'], 'higher'),
  ('Screen time', 'duration', '', array['sum','average'], 'lower'),
  ('Workout days', 'boolean', '', array['count'], 'higher'),
  ('Alcohol-free days', 'boolean', '', array['count'], 'higher'),
  ('Blood sugar', 'number', 'mmol/L', array['average','last','min','max'], 'none'),
  ('Weight', 'number', 'kg', array['last','average','min','max'], 'none'),
  ('Resting heart rate', 'number', 'bpm', array['average','min','max','last'], 'none')
) as s(name, value_type, unit, aggs, better);

-- ---------------------------------------------------------------------------
-- Grants. The init migration revoked execute from public, so each new
-- function must be granted explicitly.
revoke execute on function public.create_activity(text, text, text, text[], text),
  public.merge_activity(uuid, uuid), public.activity_name_key(text),
  public.allowed_aggregations(text) from public;
grant execute on function public.create_activity(text, text, text, text[], text),
  public.activity_name_key(text), public.allowed_aggregations(text) to daymark_client;
grant execute on function public.push_track(jsonb) to daymark_client;

-- ---------------------------------------------------------------------------
-- Entry places: where an entry was recorded. Private to the recorder; only
-- push_entry_place (security definer) writes them.
create table public.entry_places (
  entry_id uuid primary key references public.entries (id),
  profile_id text not null references public.profiles (id),
  country_code text check (country_code ~ '^[A-Z]{2}$'),
  town text check (char_length(town) <= 120),
  captured_at timestamptz not null,
  server_updated_at timestamptz not null default clock_timestamp()
);
create index entry_places_sync_idx on public.entry_places (profile_id, server_updated_at);
alter table public.entry_places enable row level security;
grant select on public.entry_places to daymark_client;
create policy entry_places_select on public.entry_places for select to daymark_client
  using (profile_id = public.current_profile_id());

create or replace function public.push_entry_place(p jsonb) returns public.entry_places
language plpgsql security definer set search_path = public as $$
declare
  me text := public.current_profile_id();
  eid uuid := (p->>'entry_id')::uuid;
  owner text;
  result entry_places;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  select recorded_by into owner from entries where id = eid;
  if not found then
    raise exception 'entry not found' using errcode = 'P0002';
  end if;
  if owner <> me then
    raise exception 'not your entry' using errcode = '42501';
  end if;

  insert into entry_places as ep (entry_id, profile_id, country_code, town, captured_at)
  values (eid, me, nullif(upper(trim(p->>'country_code')), ''), nullif(trim(p->>'town'), ''),
          (p->>'captured_at')::timestamptz)
  on conflict (entry_id) do update set
    country_code = excluded.country_code, town = excluded.town,
    captured_at = excluded.captured_at, server_updated_at = clock_timestamp()
  returning * into result;
  return result;
end $$;
revoke execute on function public.push_entry_place(jsonb) from public;
grant execute on function public.push_entry_place(jsonb) to daymark_client;

-- pull_changes, now also returning activities (without created_by) and the
-- caller's own entry places.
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
    -- Others learn that an entry was deleted, not what it said. Sent on a full
    -- refetch too: the phone may still hold the entry.
    e as (
      select en.id, en.track_id, en.recorded_by,
             case when en.deleted_at is null or en.recorded_by = me then en.value else 0 end as value,
             case when en.deleted_at is null or en.recorded_by = me then en.note end as note,
             en.recorded_at, en.revision, en.created_at, en.updated_at, en.deleted_at,
             en.server_updated_at
      from entries en join mine on mine.track_id = en.track_id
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
    act as (
      select to_jsonb(a) - 'created_by' as j from activities a where a.server_updated_at > since
    ),
    ep as (
      select p.* from entry_places p where p.profile_id = me and p.server_updated_at > since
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
      'revoked', coalesce((select jsonb_agg(track_id) from revoked), '[]'::jsonb),
      'activities', coalesce((select jsonb_agg(j) from act), '[]'::jsonb),
      'entry_places', coalesce((select jsonb_agg(to_jsonb(ep)) from ep), '[]'::jsonb)
    )
  );
end $$;

-- ---------------------------------------------------------------------------
-- Rankings. activity_person_values computes one value (and place) per
-- consenting person; it sees identities, so only activity_ranking (security
-- definer) may call it. It is the single place a new aggregation is added.

-- A person's place for a period: the most frequent (town, country) among all
-- their placed, non-deleted entries in it, on any track. Ties go to the
-- latest capture, then country and town so the result is deterministic.
create or replace function public.period_places(p_profiles text[], p_from timestamptz, p_to timestamptz)
returns table (profile_id text, country_code text, town text)
language sql stable security definer set search_path = public as $$
  select distinct on (en.recorded_by) en.recorded_by, ep.country_code, ep.town
  from entries en
  join tracks t on t.id = en.track_id
  join entry_places ep on ep.entry_id = en.id and ep.profile_id = en.recorded_by
  where en.recorded_by = any (p_profiles)
    and en.deleted_at is null and t.deleted_at is null
    and en.recorded_at >= p_from and en.recorded_at < p_to
    and (ep.country_code is not null or ep.town is not null)
  group by en.recorded_by, ep.country_code, ep.town
  order by en.recorded_by, count(*) desc, max(ep.captured_at) desc, ep.country_code, ep.town
$$;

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

-- Entry values are bounded so ranking sums and averages cannot overflow.
-- NaN sorts above every number and +-Infinity are out of range, so all
-- three fail this check too.
alter table public.entries add constraint entries_value_range
  check (value between -1e12 and 1e12);

-- Rounds to 2 significant figures (1234 -> 1200, 13.5 -> 14, 0.0347 -> 0.035).
-- Non-finite input gives null.
create or replace function public.round_sig2(p double precision) returns double precision
language sql immutable as $$
  select case
    when p is null or p in ('NaN'::float8, 'Infinity'::float8, '-Infinity'::float8) then null
    when p = 0 then 0::double precision
    else round(p::numeric, 1 - floor(log(abs(p::numeric)))::int)::double precision end
$$;

-- One scope of a ranking. Thresholds count the other participants only:
-- below 5 others only name and participants are returned, and top_value
-- needs 20 others. Aggregate figures are rounded; my_value and my_rank are
-- exact. The caller is in p_values exactly when p_mine is not null.
create or replace function public.ranking_scope(
  p_values double precision[], p_mine double precision, p_better text, p_name text
) returns jsonb
language sql immutable as $$
  select case when s.others < 5 then
    jsonb_build_object('name', p_name, 'participants', s.n, 'my_value', null, 'my_rank', null,
                       'top_value', null, 'median', null, 'below_share', null)
  else
    jsonb_build_object(
      'name', p_name,
      'participants', s.n,
      'my_value', p_mine,
      'my_rank', case
        when p_mine is null then null
        when p_better = 'higher' then 1 + s.above
        when p_better = 'lower' then 1 + s.below
      end,
      'top_value', case when s.others >= 20 then
        round_sig2(case p_better when 'higher' then s.mx when 'lower' then s.mn end) end,
      'median', round_sig2(s.med),
      'below_share', case when p_mine is not null then
        (round(s.below::numeric / s.n * 20) / 20)::double precision end)
  end
  from (
    select n, n - (p_mine is not null)::int as others, mx, mn, med, above, below
    from (
      select count(*)::int as n, max(v) as mx, min(v) as mn,
             percentile_cont(0.5) within group (order by v) as med,
             count(*) filter (where v > p_mine) as above,
             count(*) filter (where v < p_mine) as below
      from unnest(coalesce(p_values, '{}'::double precision[])) as v
    ) c
  ) s
$$;

create or replace function public.activity_ranking(
  p_activity uuid, p_period text, p_anchor date, p_aggregation text
) returns jsonb
language plpgsql stable security definer set search_path = public set timezone = 'UTC' as $$
declare
  me text := current_profile_id();
  act activities;
  v_start timestamptz;
  v_end timestamptz;
  my_country text;
  my_town text;
  result jsonb;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if p_period is null or p_period not in ('day', 'week', 'month', 'year') then
    raise exception 'unknown period' using errcode = '22023';
  end if;
  if p_anchor is null
     or p_anchor < ((now() at time zone 'UTC')::date - interval '1 year')::date then
    raise exception 'anchor must be within the last year' using errcode = '22023';
  end if;

  select * into act from activities where id = p_activity;
  if not found then
    raise exception 'unknown activity' using errcode = '22023';
  end if;
  while act.merged_into is not null loop
    select * into act from activities where id = act.merged_into;
  end loop;
  if p_aggregation is null or not (p_aggregation = any (act.aggregations)) then
    raise exception 'aggregation not allowed for this activity' using errcode = '22023';
  end if;

  v_start := date_trunc(p_period, p_anchor::timestamp) at time zone 'UTC';
  v_end := (date_trunc(p_period, p_anchor::timestamp) + ('1 ' || p_period)::interval) at time zone 'UTC';

  -- The caller's place, by the same rule as everyone else's, whether or not
  -- they have a value in this activity.
  select pl.country_code, pl.town into my_country, my_town
  from period_places(array[me], v_start, v_end) pl;

  with pv as (
    select * from activity_person_values(act.id, v_start, v_end, p_aggregation)
  ),
  m as (
    select (select pv.value from pv where pv.profile_id = me) as value
  )
  select jsonb_build_object(
    'period_start', v_start,
    'period_end', v_end,
    'aggregation', p_aggregation,
    'better', act.better,
    'world', ranking_scope((select array_agg(pv.value) from pv),
                           m.value, act.better, null),
    'country', case when my_country is not null then ranking_scope(
                 (select array_agg(pv.value) from pv where pv.country_code = my_country),
                 m.value, act.better, my_country) end,
    'town', case when my_town is not null and my_country is not null then ranking_scope(
              (select array_agg(pv.value) from pv
               where pv.town = my_town and pv.country_code = my_country),
              m.value, act.better, my_town) end
  ) into result
  from m;
  return result;
end $$;

revoke execute on function public.activity_person_values(uuid, timestamptz, timestamptz, text),
  public.period_places(text[], timestamptz, timestamptz),
  public.ranking_scope(double precision[], double precision, text, text),
  public.round_sig2(double precision)
  from public;
revoke execute on function public.activity_ranking(uuid, text, date, text) from public;
grant execute on function public.activity_ranking(uuid, text, date, text) to daymark_client;

revoke execute on function public.tracks_activity_guard() from public;
