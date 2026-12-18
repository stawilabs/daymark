#!/usr/bin/env bash
# Copies Daymark's data from Supabase into the service's database.
#
#   SOURCE_URL=postgres://…  TARGET_URL=postgres://…  scripts/copy_from_supabase.sh [--apply]
#
# Without --apply everything runs and is rolled back, so it shows what would
# happen. SOURCE_URL is only read. TARGET_URL must be the tables' owner
# (DATABASE_URL_DIRECT in the cluster) on a database that has been migrated.
#
# Safe to repeat while some people still use a Supabase version of the app:
# a row only replaces one that is older, by the same rules as a push from a
# phone. Entries compare revisions and tracks compare versions; the rest
# compare the time of the last change. Nothing is ever deleted, so an account
# erased in only one of the two databases comes back: erase it in both.
set -euo pipefail

: "${SOURCE_URL:?set SOURCE_URL}" "${TARGET_URL:?set TARGET_URL}"
[[ "$SOURCE_URL" != "$TARGET_URL" ]] || { echo "source and target are the same" >&2; exit 2; }
case "${1:-}" in
  --apply) finish=commit ;;
  '') finish=rollback ;;
  *) echo "usage: $0 [--apply]" >&2; exit 2 ;;
esac
export SOURCE_URL

# One transaction. Children are read before their parents, so a row written
# to Supabase meanwhile can never refer to a parent that was not read.
{
  cat <<'SQL'
\set ON_ERROR_STOP on
begin;
set local search_path = public, pg_temp;
SQL
  for t in entry_places track_invitations track_members entries tracks activities profiles; do
    cols=$(psql "$TARGET_URL" -XAtc "select string_agg(quote_ident(column_name), ',' order by ordinal_position)
      from information_schema.columns where table_schema = 'public' and table_name = '$t'")
    [[ -n "$cols" ]] || { echo "target has no table $t: run the migrations first" >&2; exit 1; }
    echo "create temp table src_$t (like public.$t) on commit drop;"
    echo "\\copy src_$t ($cols) from program 'psql \"\$SOURCE_URL\" -X -v ON_ERROR_STOP=1 -c \"copy public.$t ($cols) to stdout\"'"
  done
  cat <<'SQL'

-- What operators removed here stays removed. Removed activities get the name
-- remove_activity_name gave them, so their tracks still find them.
update src_entries s set deleted_at = coalesce(s.deleted_at, now())
from entry_takedowns r where r.entry_id = s.id;
update src_activities s set name = 'Removed', name_key = 'removed ' || r.activity_id
from removed_activity_names r where r.name_key = s.name_key;

-- These would add and rewrite memberships, which are copied as they are.
alter table tracks disable trigger tracks_owner_guard;
alter table track_members disable trigger track_members_update_guard;

-- Times are compared with the source table, not with "excluded": the touch
-- triggers have already stamped that row with the current time.
insert into profiles as p select * from src_profiles
on conflict (id) do update set
  username = excluded.username, display_name = excluded.display_name,
  avatar_url = excluded.avatar_url, in_rankings = excluded.in_rankings
where p.server_updated_at < (select s.server_updated_at from src_profiles s where s.id = excluded.id);

-- Each database gave the curated activities its own ids. Phones know the ids
-- from Supabase, so those win while nothing uses the local ones.
update activities a set id = s.id
from src_activities s
where a.name_key = s.name_key and a.id <> s.id
  and not exists (select 1 from tracks t where t.activity_id = a.id)
  and not exists (select 1 from activities m where m.merged_into = a.id);

insert into activities (id, name, name_key, value_type, unit, aggregations, better, status, created_by, created_at)
select id, name, name_key, value_type, unit, aggregations, better, status, created_by, created_at
from src_activities
on conflict (name_key) do nothing;

-- Where an activity had to keep its local id, its tracks follow it.
create temp table activity_ids on commit drop as
select s.id as source_id, a.id as target_id, m.id as merged_into
from src_activities s
join activities a on a.name_key = s.name_key
left join src_activities sm on sm.id = s.merged_into
left join activities m on m.name_key = sm.name_key;

update activities a set merged_into = i.merged_into
from activity_ids i
where a.id = i.target_id and a.merged_into is null and i.merged_into is not null;

update src_tracks t set activity_id = i.target_id
from activity_ids i where t.activity_id = i.source_id;

-- Ids are made on phones. The same id with another owner, author or track on
-- the two sides is not the same thing: stop instead of mixing people's data.
do $$ begin
  if exists (select 1 from src_tracks s join tracks t using (id) where t.owner_id <> s.owner_id)
     or exists (select 1 from src_entries s join entries e using (id)
                where (e.recorded_by, e.track_id) <> (s.recorded_by, s.track_id))
     or exists (select 1 from src_track_invitations s join track_invitations i using (id)
                where i.track_id <> s.track_id)
     or exists (select 1 from src_track_members s join src_tracks t on t.id = s.track_id
                where (s.role = 'owner') <> (s.user_id = t.owner_id)) then
    raise exception 'an id belongs to different people in the two databases; nothing was copied';
  end if;
end $$;

insert into tracks as t select * from src_tracks
on conflict (id) do update set
  name = excluded.name, description = excluded.description, value_type = excluded.value_type,
  unit = excluded.unit, frequency = excluded.frequency, visibility = excluded.visibility,
  aggregation = excluded.aggregation, version = excluded.version, updated_at = excluded.updated_at,
  deleted_at = excluded.deleted_at, activity_id = excluded.activity_id, in_rankings = excluded.in_rankings
where t.version < excluded.version;

insert into track_members as m select * from src_track_members
on conflict (track_id, user_id) do update set
  role = excluded.role, notification_enabled = excluded.notification_enabled,
  joined_via = excluded.joined_via, deleted_at = excluded.deleted_at
where m.server_updated_at < (select s.server_updated_at from src_track_members s where (s.track_id, s.user_id) = (excluded.track_id, excluded.user_id));

insert into entries as e select * from src_entries
on conflict (id) do update set
  value = excluded.value, note = excluded.note, recorded_at = excluded.recorded_at,
  revision = excluded.revision, updated_at = excluded.updated_at, deleted_at = excluded.deleted_at
where e.revision < excluded.revision;

insert into track_invitations as i select * from src_track_invitations
on conflict (id) do update set expires_at = excluded.expires_at, revoked_at = excluded.revoked_at
where i.server_updated_at < (select s.server_updated_at from src_track_invitations s where s.id = excluded.id);

insert into entry_places as p select * from src_entry_places
on conflict (entry_id) do update set
  country_code = excluded.country_code, town = excluded.town, captured_at = excluded.captured_at
where p.server_updated_at < (select s.server_updated_at from src_entry_places s where s.entry_id = excluded.entry_id);

alter table tracks enable trigger tracks_owner_guard;
alter table track_members enable trigger track_members_update_guard;

-- Every source row must now be there, at least as new as it was.
do $$
declare missing text;
begin
  select string_agg(what || ': ' || n, ', ') into missing from (
    select 'profiles' as what, count(*) as n from src_profiles s
      where not exists (select 1 from profiles x where x.id = s.id)
    union all select 'activities', count(*) from src_activities s
      where not exists (select 1 from activities x where x.name_key = s.name_key)
    union all select 'tracks', count(*) from src_tracks s
      where not exists (select 1 from tracks x where x.id = s.id and x.version >= s.version)
    union all select 'track_members', count(*) from src_track_members s
      where not exists (select 1 from track_members x where (x.track_id, x.user_id) = (s.track_id, s.user_id))
    union all select 'entries', count(*) from src_entries s
      where not exists (select 1 from entries x where x.id = s.id and x.revision >= s.revision)
    union all select 'track_invitations', count(*) from src_track_invitations s
      where not exists (select 1 from track_invitations x where x.id = s.id)
    union all select 'entry_places', count(*) from src_entry_places s
      where not exists (select 1 from entry_places x where x.entry_id = s.entry_id)
  ) c where n > 0;
  if missing is not null then
    raise exception 'not copied: %', missing;
  end if;
end $$;

\pset footer off
select 'profiles' as "table", (select count(*) from src_profiles) as supabase, (select count(*) from profiles) as service
union all select 'activities', (select count(*) from src_activities), (select count(*) from activities)
union all select 'tracks', (select count(*) from src_tracks), (select count(*) from tracks)
union all select 'track_members', (select count(*) from src_track_members), (select count(*) from track_members)
union all select 'entries', (select count(*) from src_entries), (select count(*) from entries)
union all select 'track_invitations', (select count(*) from src_track_invitations), (select count(*) from track_invitations)
union all select 'entry_places', (select count(*) from src_entry_places), (select count(*) from entry_places);
SQL
  echo "$finish;"
} | psql "$TARGET_URL" -X -q

if [[ $finish == commit ]]; then
  echo "Copied."
else
  echo "Dry run: rolled back, nothing was changed. Repeat with --apply to keep it."
fi
