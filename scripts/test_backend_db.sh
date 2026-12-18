#!/usr/bin/env bash
# Applies the service's migrations to a throwaway Postgres and runs the SQL
# tests. Needs Docker. The roles match the cluster: the tables' owner is an
# ordinary login role, and pg_stat_statements is installed by a superuser.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)/apps/default/migrations"
NAME="daymark-backend-test-db-$$"
IMAGE="${POSTGRES_IMAGE:-postgres:18-alpine}"

docker run -d --rm --name "$NAME" -e POSTGRES_PASSWORD=postgres "$IMAGE" >/dev/null
trap 'docker stop -t 1 "$NAME" >/dev/null' EXIT

# -h: the image's first start only listens on the socket, then restarts.
for _ in $(seq 1 120); do
  docker exec "$NAME" pg_isready -h 127.0.0.1 -U postgres -q && break
  sleep 0.25
done

run() { docker exec -i "$NAME" psql -v ON_ERROR_STOP=1 -q "$@"; }

# outsider stands for any role the schema grants nothing to.
run -U postgres <<'SQL'
create role daymark_client nologin;
create role outsider nologin;
create role daymark login in role daymark_client, outsider;
create database daymark owner daymark;
\c daymark
create extension pg_stat_statements;
SQL

for f in "$ROOT"/0001/*.sql "$ROOT"/tests/*.sql; do
  echo "== ${f#"$ROOT"/}"
  run -U daymark -d daymark < "$f"
done

# The accounts the tests left behind have a bit of everything.
echo "== account deletion"
for id in mod-owner mod-fan john; do
  run -U daymark -d daymark <<< "select delete_account('$id'); select finish_deletion(id) from data_deletions where profile_id = '$id';" >/dev/null
  left="$(run -U daymark -d daymark -At -c "select (select count(*) from tracks where owner_id = '$id')
    + (select count(*) from entries where recorded_by = '$id') + (select count(*) from track_members where user_id = '$id')
    + (select count(*) from entry_places where profile_id = '$id')
    + (select count(*) from profiles where id = '$id' and (username is not null or display_name is not null))")"
  [[ "$left" == 0 ]] || { echo "FAILED: $left rows of $id are still there" >&2; exit 1; }
done
echo "ok: accounts can be deleted"
