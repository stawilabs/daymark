#!/usr/bin/env bash
# Applies the Supabase migrations to a throwaway Postgres and runs the
# SQL tests. Needs Docker.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="daymark-test-db-$$"
IMAGE="${POSTGRES_IMAGE:-postgres:17-alpine}"

docker run -d --rm --name "$NAME" -e POSTGRES_PASSWORD=postgres "$IMAGE" >/dev/null
trap 'docker stop "$NAME" >/dev/null' EXIT

for _ in $(seq 1 60); do
  docker exec "$NAME" pg_isready -U postgres -q && break
  sleep 0.5
done
sleep 1

run() { docker exec -i "$NAME" psql -v ON_ERROR_STOP=1 -q -U postgres "$@"; }

# Minimal stand-ins for the roles Supabase provides.
run <<'SQL'
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
-- Supabase grants everything on new public tables to these roles by default.
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
SQL

for f in "$ROOT"/supabase/migrations/*.sql; do
  run < "$f"
done

for f in "$ROOT"/supabase/tests/*.sql; do
  run < "$f"
done
