#!/usr/bin/env bash
# The second step of deleting data: removes the location points of requests that
# are a week old from Stawi's geolocation service, then finishes the requests.
# The first step is done at once, by the app or with operator-deletion.md.
#
#   scripts/finish_deletions.sh         shows what is due
#   scripts/finish_deletions.sh --run   does it
#
# Needs kubectl access to the cluster. Safe to repeat.
set -euo pipefail

run=no; [[ $# -eq 0 ]] || run=yes
NS="${DATASTORE_NAMESPACE:-prod-datastore}"
[[ $# -eq 0 || "$*" == "--run" ]] || { echo "usage: $0 [--run]" >&2; exit 2; }

primary() {
  kubectl get pod -n "$NS" -l "cnpg.io/cluster=$1,cnpg.io/instanceRole=primary" -o name | grep . | head -1
}
DAYMARK="$(primary pg-products)"
PLACES="$(primary pg-platform)"
daymark() { kubectl exec -i -n "$NS" "$DAYMARK" -c postgres -- psql -v ON_ERROR_STOP=1 -qAt -d products_daymark; }
places() { kubectl exec -i -n "$NS" "$PLACES" -c postgres -- psql -v ON_ERROR_STOP=1 -qAt -d platform_geolocation; }

due="$(daymark <<< "select id, profile_id, coalesce(array_to_string(entry_ids, ','), 'all') from data_deletions
  where finished_at is null and requested_at < now() - interval '7 days' order by requested_at")"
[[ -n "$due" ]] || { echo "Nothing is due."; exit 0; }

# Called in a condition, where set -e does not apply: every step needs its own.
finish() {
  local id="$1" profile="$2" entries="$3" which
  [[ "$id" =~ ^[0-9a-f-]{36}$ && "$profile" =~ ^[A-Za-z0-9_-]+$ && "$entries" =~ ^(all|[0-9a-f,-]+)$ ]] ||
    { echo "unexpected request" >&2; return 1; }
  # Only Daymark's own points: other Stawi apps may have some of this person.
  which="subject_id = '$profile' and (extras->>'app' = 'daymark' or device_id like 'daymark-%')"
  [[ "$entries" == all ]] || which+=" and extras->>'entry_id' = any (string_to_array('$entries', ','))"
  if [[ "$run" == no ]]; then
    echo "$id: $(places <<< "select count(*) from location_points where $which") location points"
    return
  fi
  places <<SQL || return 1
begin;
delete from geo_events where point_id in (select id from location_points where $which);
with gone as (delete from location_points where $which returning 1)
select '$id: ' || count(*) || ' location points removed' from gone;
delete from latest_positions l where l.subject_id = '$profile' and l.device_id like 'daymark-%'
  and not exists (select 1 from location_points p where p.subject_id = l.subject_id
                  and p.device_id = l.device_id and p.true_created_at = l.ts);
delete from geofence_states g where g.subject_id = '$profile'
  and not exists (select 1 from location_points p where p.subject_id = g.subject_id);
commit;
SQL
  daymark <<< "select finish_deletion('$id')" >/dev/null
}

failed=0
while IFS='|' read -r -u 3 id profile entries; do
  finish "$id" "$profile" "$entries" || { echo "FAILED: $id" >&2; failed=1; }
done 3<<< "$due"
exit "$failed"
