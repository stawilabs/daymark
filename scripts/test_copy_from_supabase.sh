#!/usr/bin/env bash
# Runs copy_from_supabase.sh between two throwaway databases, one with the
# Supabase schema and one with the service's. Needs Docker and psql.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="daymark-copy-test-$$"

docker run -d --rm --name "$NAME" -p 127.0.0.1::5432 -e POSTGRES_PASSWORD=postgres postgres:18-alpine >/dev/null
trap 'docker stop -t 1 "$NAME" >/dev/null' EXIT
for _ in $(seq 1 120); do
  docker exec "$NAME" pg_isready -h 127.0.0.1 -U postgres -q && break
  sleep 0.25
done
HOST="$(docker port "$NAME" 5432/tcp | head -1)"
admin="postgres://postgres:postgres@$HOST"
export SOURCE_URL="$admin/supabase" TARGET_URL="postgres://daymark:daymark@$HOST/daymark"
src() { psql "$SOURCE_URL" -X -q -v ON_ERROR_STOP=1 "$@"; }
dst() { psql "$TARGET_URL" -X -q -v ON_ERROR_STOP=1 "$@"; }
copy() { "$ROOT/scripts/copy_from_supabase.sh" "$@"; }
check() { # description, expected, query on the service's database
  local got; got="$(dst -At -c "$3")"
  [[ "$got" == "$2" ]] || { echo "FAILED: $1: expected '$2', got '$got'" >&2; exit 1; }
  echo "ok: $1"
}

psql "$admin/postgres" -X -q -v ON_ERROR_STOP=1 <<'SQL'
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
create role daymark_client nologin;
create role daymark login password 'daymark' in role daymark_client;
create database supabase;
create database daymark owner daymark;
SQL
for f in "$ROOT"/supabase/migrations/*.sql; do src < "$f"; done
for f in "$ROOT"/apps/default/migrations/0001/*.sql; do dst < "$f"; done

T1=10000000-0000-4000-8000-000000000001 T2=10000000-0000-4000-8000-000000000002
E1=20000000-0000-4000-8000-000000000001 E2=20000000-0000-4000-8000-000000000002
src <<SQL
insert into profiles (id, username, display_name, in_rankings) values ('ann', 'ann', 'Ann', false), ('bob', null, 'Bob', true);
insert into activities (name, name_key, value_type, unit, aggregations, created_by)
  values ('Juggling', 'juggling', 'number', 'balls', array['max'], 'ann');
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation, version, created_at, updated_at, activity_id)
  select '$T1', 'ann', 'Run', 'number', 'km', 'daily', 'public', 'sum', 2, now(), now(), id from activities where name_key = 'running';
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation, version, created_at, updated_at, activity_id)
  select '$T2', 'ann', 'Juggle', 'number', 'balls', 'daily', 'shared', 'max', 1, now(), now(), id from activities where name_key = 'juggling';
insert into track_members (track_id, user_id, role, joined_via, notification_enabled) values ('$T1', 'bob', 'follower', 'follow', false);
insert into entries (id, track_id, recorded_by, value, note, recorded_at, revision, created_at, updated_at)
  values ('$E1', '$T1', 'ann', 0.1, E'tab\tand\nline', now(), 1, now(), now()),
         ('$E2', '$T1', 'ann', 0, null, now(), 1, now(), now());
insert into track_invitations (id, track_id, invited_by, invite_code) values (gen_random_uuid(), '$T2', 'ann', 'abcdefgh');
insert into entry_places (entry_id, profile_id, country_code, town, captured_at) values ('$E1', 'ann', 'KE', 'Nairobi', now());
SQL
everything="select (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by id) from profiles x),
  (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by id) from tracks x),
  (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by id) from track_members x),
  (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by id) from entries x),
  (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by id) from track_invitations x),
  (select jsonb_agg(to_jsonb(x) - 'server_updated_at' order by entry_id) from entry_places x),
  (select jsonb_agg(jsonb_build_array(id, name_key, created_by) order by name_key) from activities x)"

copy >/dev/null
check "a dry run changes nothing" "0 0" "select (select count(*) from profiles) || ' ' || (select count(*) from entries)"

copy --apply >/dev/null
check "a first copy is exact" "$(src -At -c "$everything")" "$everything"
check "triggers are back on" "0" \
  "select count(*) from pg_trigger where tgrelid in ('tracks'::regclass, 'track_members'::regclass) and not tgisinternal and tgenabled <> 'O'"

# Both sides change. The service's are newer for E1, T2 and Ann's profile.
src <<SQL
update entries set value = 5, revision = 2 where id = '$E1';
update entries set value = 7, revision = 2 where id = '$E2';
update tracks set name = 'Old phone', version = 2 where id = '$T2';
update profiles set display_name = 'Ann, earlier' where id = 'ann';
update profiles set display_name = 'Robert' where id = 'bob';
update track_members set deleted_at = now() where track_id = '$T1' and user_id = 'bob';
insert into activities (name, name_key, value_type, unit, aggregations) values ('Chess', 'chess', 'number', 'games', array['sum']);
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation, created_at, updated_at, activity_id)
  select '10000000-0000-4000-8000-000000000003', 'bob', 'Chess', 'number', 'games', 'daily', 'personal', 'sum', now(), now(), id from activities where name_key = 'chess';
SQL
dst <<SQL
update entries set value = 9, revision = 3 where id = '$E1';
update tracks set name = 'New phone', version = 3 where id = '$T2';
update profiles set display_name = 'Ann, later' where id = 'ann';
insert into activities (name, name_key, value_type, unit, aggregations) values ('Chess', 'chess', 'number', 'games', array['sum']);
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation, created_at, updated_at, activity_id)
  select '10000000-0000-4000-8000-000000000004', 'ann', 'Chess', 'number', 'games', 'daily', 'personal', 'sum', now(), now(), id from activities where name_key = 'chess';
SQL

copy --apply >/dev/null
check "the higher revision wins" "9 7" "select string_agg(value::text, ' ' order by id) from entries"
check "the higher version wins" "New phone" "select name from tracks where id = '$T2'"
check "the later profile change wins" "Ann, later,Robert" "select string_agg(display_name, ',' order by id) from profiles"
check "unfollowing is copied" "t" "select deleted_at is not null from track_members where track_id = '$T1' and user_id = 'bob'"
check "an activity made on both sides is one" "1 2" \
  "select count(distinct a.id) || ' ' || count(*) from activities a join tracks t on t.activity_id = a.id where a.name_key = 'chess'"
# Operators remove an activity name and an entry here; old phones keep using both.
dst -c "select remove_activity_name((select id from activities where name_key = 'chess')); select remove_entry('$E2')" >/dev/null
src <<SQL
update entries set value = 8, revision = 9 where id = '$E2';
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation, created_at, updated_at, activity_id)
  select '10000000-0000-4000-8000-000000000005', 'bob', 'Chess 2', 'number', 'games', 'daily', 'personal', 'sum', now(), now(), id from activities where name_key = 'chess';
SQL
copy --apply >/dev/null
check "a removed entry stays removed" "t" "select deleted_at is not null from entries where id = '$E2'"
check "a removed activity name stays removed" "0 3" \
  "select (select count(*) from activities where name_key = 'chess') || ' ' || (select count(*) from tracks t join activities a on a.id = t.activity_id where a.name = 'Removed')"
before="$(dst -At -c "$everything")"
copy --apply >/dev/null
check "copying again changes nothing" "$before" "$everything"

src -c "insert into tracks (id, owner_id, name, value_type, frequency, visibility, aggregation, created_at, updated_at)
  values ('10000000-0000-4000-8000-000000000009', 'ann', 'Hers', 'number', 'daily', 'personal', 'sum', now(), now())"
dst -c "insert into tracks (id, owner_id, name, value_type, frequency, visibility, aggregation, created_at, updated_at)
  values ('10000000-0000-4000-8000-000000000009', 'bob', 'His', 'number', 'daily', 'public', 'sum', now(), now())"
if copy --apply >/dev/null 2>&1; then
  echo "FAILED: an id with two owners must stop the copy" >&2; exit 1
fi
check "an id with two owners stops the copy" "His" "select name from tracks where id = '10000000-0000-4000-8000-000000000009'"

if SOURCE_URL="$admin/nowhere" copy --apply >/dev/null 2>&1; then
  echo "FAILED: an unreachable source must fail" >&2; exit 1
fi
echo "ALL COPY TESTS PASSED"
