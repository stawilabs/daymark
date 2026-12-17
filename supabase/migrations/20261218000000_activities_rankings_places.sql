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
create policy activities_read on public.activities for select to authenticated using (true);
-- Supabase default privileges grant ALL on new tables; drop them first.
revoke all on public.activities from anon, authenticated;
-- created_by is not exposed: column-level select on everything else.
grant select (id, name, name_key, value_type, unit, aggregations, better, status,
              merged_into, created_at, server_updated_at)
  on public.activities to authenticated;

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

-- Folds one activity into another. Curator action: service_role only.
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
  public.allowed_aggregations(text) from public, anon;
revoke execute on function public.merge_activity(uuid, uuid) from authenticated;
grant execute on function public.create_activity(text, text, text, text[], text),
  public.activity_name_key(text), public.allowed_aggregations(text) to authenticated;
grant execute on function public.merge_activity(uuid, uuid) to service_role;
grant execute on function public.push_track(jsonb) to authenticated;
