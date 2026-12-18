# Moving Daymark from Supabase to the cluster

## What changes

| | Supabase | Cluster |
|---|---|---|
| API | REST, RPCs and an edge function | One Go service, `api.stawi.org/daymark` (Connect RPC) |
| Sign-in | Stawi token exchanged for a Supabase token | Stawi token used directly |
| Data and access rules | Postgres, row level security, SQL functions | The same schema, rules and functions |
| Others' new entries | Pushed live | Fetched every 30 s while the app is open |
| Backups and uptime | Supabase | Ours: `pg-products` (one instance, daily backups and continuous WAL archiving) |

Installed versions up to 1.1.0 have the Supabase address built in. They work
until Supabase is switched off and never reach the cluster, so both run for a
while and the data copy is repeated.

## Order

Each step works without the next, and the app is untouched until step 5.

1. **Sign-in audience.** Merge `feat/daymark-service-audience` in
   `service-authentication` and release it. Sign-in then grants
   `https://api.stawi.org/daymark` to Daymark's two clients.
2. **Service image.** Merge this repo, then tag `service-v1.0.0`. After the
   first run, make the GitHub package `daymark` public; the cluster pulls
   without credentials. Merging also runs the Supabase deployment, which has
   nothing new to apply.
3. **Deploy.** Merge `feat/daymark` in `deployment.manifests`. Wait for the
   Flux unit `prod-products-daymark` to be ready, then check:

   ```sh
   curl -s -X POST -H 'content-type: application/json' -d '{}' \
     https://api.stawi.org/daymark/daymark.v1.DaymarkService/PullChanges
   # {"code":"unauthenticated",…}
   ```

   Pin the image digest in `release.yaml`, as the other apps do.
4. **First copy, before anyone uses the new service.** It lets the service
   take over Supabase's activity ids, which phones already refer to.

   ```sh
   kubectl -n prod-datastore port-forward svc/pg-products-rw 15432:5432 &
   export SOURCE_URL='postgres://postgres:…@…supabase…:5432/postgres?sslmode=require'
   export TARGET_URL='postgres://products_daymark:…@localhost:15432/products_daymark?sslmode=require'
   scripts/copy_from_supabase.sh           # dry run
   scripts/copy_from_supabase.sh --apply
   ```

   The target's password is in the Secret `db-credentials-daymark`
   (namespace `prod-daymark`).
5. **App.** Update the privacy texts (below), then tag the app, `v1.2.0`. On
   first start it fetches everything again, and people are asked to sign in
   once more because older sessions lack the new audience. Nothing on the
   phone is lost, and unsynced changes are sent to the service.
6. **Repeat the copy** (`--apply`) every day or so while 1.1.0 or older is
   still in use. Someone on an old version and someone on a new one do not see
   each other's new entries until then, and changes made in the new version
   never reach old ones.
7. **Retire Supabase** once no old installs are left: one last copy, keep a
   `pg_dump`, disconnect the GitHub integration, delete the project, then
   delete `supabase/`, its CI jobs, the copy scripts and the repository
   variables `SUPABASE_URL` and `SUPABASE_ANON_KEY`.

## Going back

Until step 5, revert the manifests; nobody uses the service yet. After step 5,
entries made in the new version exist only in the cluster, so fix forward: the
app keeps recording offline while the service is down. The copy script does
not work in the other direction.

## Privacy texts (with step 5)

`docs/store/privacy-policy.html`, `site/content/privacy.md` and
`docs/store/data-safety.md` say the data is "hosted by Supabase in the European
Union (Stockholm, Sweden)". That stays true until step 5. Then it must name
where the cluster's server **and its backups** (Cloudflare R2) are, and during
step 6 Supabase as well.
