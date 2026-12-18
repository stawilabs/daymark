# Daymark

Track anything that produces a value over time, share it with the people who
matter, and follow the statistics that matter to you. Push-ups, blood
pressure, savings or litres of milk all run on the same mechanism.

- **Track**: a definition of what is measured (value type, unit, frequency,
  aggregation, visibility).
- **Entry**: one observation of a track.
- **Membership** (the subscription): someone's relationship to a track, with
  the role `owner`, `contributor` or `follower`.

Accounts are **Antinvestor accounts**. Sign-in uses
`antinvestor_auth_runtime`, and names, handles and avatars come from the
Antinvestor **profile service**. The JWT `sub` is the profile id, and that id
identifies the user everywhere in Daymark.

## Architecture

```
Flutter app ── UI reads only from SQLite (Drift)
   │  writes: SQLite + outbox row in one transaction, returns immediately
   ▼
SyncEngine ── push outbox (idempotent, version-aware) → pull changes
   │          triggers: local write, reconnect, app resume, every 30 s while
   │          the app is open, Workmanager every 30 min in background
   ▼
Daymark service ── Connect RPC over HTTPS, Go on Frame (apps/default)
   ▼
Postgres ── tables, row level security and sync functions
```

**Service.** `proto/daymark/v1/daymark.proto` is the API. The service verifies
the Antinvestor token itself (issuer, and the audience
`https://api.stawi.org/daymark`, which only Daymark's clients are granted), so
no token is exchanged. The app calls it through the auth runtime, which
attaches the token and never reveals it.

**Who may do what** is decided in Postgres. Each request runs in one
transaction as the role `daymark_client`, with the caller's profile id in
`request.jwt.claims`; the policies read it with `current_profile_id()`. The
login role owns the tables and bypasses the policies, so requests never run
as it. The rules live in SQL, next to the data, so the service has no business
layer, and it does not use Frame's `BaseModel`: ids come from phones, and rows
belong to people rather than tenants.

**Sync rules**
- Every id (track, entry, invitation) is generated on the device, so a
  retried push is a no-op.
- Entries carry a `revision` and tracks a `version`. The server applies a
  write only if it is newer (`push_entry` / `push_track`) and always returns
  its current row, which the client adopts. Concurrent measurements are
  separate entries, so only corrections of the same entry compete.
- Deletes are tombstones (`deleted_at`), so they reach followers.
- `pull_changes(since)` uses a server-stamped cursor with a 2-minute
  overlap. Newly joined tracks come back with their full history. Tracks the
  user lost access to (unshared, deleted, unfollowed) come back as `revoked`
  and are dropped locally.
- The outbox keeps one row per entity, holding the latest snapshot. A push
  clears only the exact change it sent, so an edit made while a push is in
  flight is not lost. Transient failures back off exponentially (5 s up to
  30 min). Permanent rejections such as RLS denials are parked and shown in
  Profile → Sync.
- The app polls every 30 seconds while it is in the foreground, so a
  follower sees a new entry within about that time.
- A refusal carries the database's error code (`ErrorInfo.reason`). Only a
  refusal with a code can be final. An error page from a proxy is always
  retried, so an outage never discards a change.
- If the service stops accepting the session, sync pauses and asks the user
  to sign in again. Local data and queued changes stay.

## Layout

```
lib/
  domain/       value types, aggregation, period bucketing (pure Dart)
  data/         Drift schema, repository (local writes + outbox), wire payloads
  sync/         SyncEngine, RemoteApi, Daymark service client, Workmanager task
  core/         env, auth runtime, Connect transport, profile service client
  app/          providers, router, shell, theme
  features/     home, tracks, following (+ discover, join), profile, sign-in
  gen/          generated from proto/ (do not edit)
proto/          the API definition
apps/default/   the service
  migrations/   schema, policies, functions (0001/) and their SQL tests
gen/go/         generated from proto/ (do not edit)
supabase/       the previous backend, kept until old app versions are gone
```

## Running

### 1. Service

It runs in the Stawi cluster at `https://api.stawi.org/daymark`, from the
manifests in `deployment.manifests` (`domains/products/daymark/daymark`).
Tag `service-vX.Y.Z` to test, build and publish the image; Flux rolls it out.
App releases use `vX.Y.Z` tags and don't touch the service.

Migrations run before each rollout, in the `setup` Job. They need the role
`daymark_client` to exist and the login role to be a member of it. Never edit
an applied migration: add a new file.

Locally, with a Postgres prepared as in `scripts/test_backend_db.sh`:

```sh
export DATABASE_URL=postgres://daymark:…@localhost:5432/daymark?sslmode=disable
export OAUTH2_SERVICE_URI=https://oauth2.stawi.org OAUTH2_JWT_VERIFY_ISSUER=https://stawi.org
export OAUTH2_RESOURCE_AUDIENCE=https://api.stawi.org/daymark
cd apps/default && go run ./cmd setup && go run ./cmd
```

The move from Supabase is described in `docs/cluster-cutover.md`. Until it is
finished, every push to `main` still deploys `supabase/` to production.

### 2. Antinvestor OAuth clients

Daymark has two public PKCE clients, seeded by migrations in
`antinvestor/service-authentication`
(`apps/tenancy/migrations/0001/20261217_partition_daymark*.sql`). Each
lives in its own partition under the platform root, redirects to
`org.stawi.daymark://sso/redirect`, and carries the
`https://api.stawi.org/profile` and `https://api.stawi.org/daymark` audiences.

| | client_id | partition |
|---|---|---|
| Production | `dchut14pf2t1tsu24sr0` | `dchut14pf2t1tsu24sog` (Daymark) |
| Development | `dchut1spf2t1vemum170` | `dchut1spf2t1vemum14g` (Daymark Development) |

The release workflow builds with the production client (repository
variable `OAUTH2_CLIENT_ID`). Local and test builds use the development
client. Both talk to the one Daymark service.

### 3. App

```sh
flutter run --dart-define=OAUTH2_CLIENT_ID=dchut1spf2t1vemum170
# optional: DAYMARK_API_URL, OAUTH2_ISSUER_URL, OAUTH2_AUDIENCES, API_BASE_URL, PROFILE_URL, SHARE_LINK_BASE
```

Share links are `https://daymark.stawi.org/join/<code>`. Android App Link
verification needs `/.well-known/assetlinks.json` on that host. Until then,
`org.stawi.daymark://app/join/<code>` works, and so does typing the code
under Following → Join.

**iOS.** The `ios/` folder is not generated yet: iOS is disabled in this
machine's Flutter config. On a Mac, run `flutter create --platforms ios .`,
then add the following to `Runner/Info.plist`:
- `CFBundleURLTypes` with the scheme `org.stawi.daymark`
- `BGTaskSchedulerPermittedIdentifiers` with `daymark.periodic-sync`, plus
  `UIBackgroundModes` containing `fetch` and `processing` (for Workmanager)
- Associated Domains `applinks:daymark.stawi.org`

## Tests

```sh
flutter test                           # domain, sync engine, API client, widget flows
go test ./...                          # the service over HTTP, on a real Postgres (Docker)
golangci-lint run
./scripts/test_backend_db.sh           # migrations, policies and functions (Docker)
./scripts/test_copy_from_supabase.sh   # the data move (Docker and psql)
./scripts/test_db.sh                   # the Supabase schema, until it is retired (Docker)
```

Regenerate Drift code after schema changes with `dart run build_runner build`, and
the API code after changing `proto/` with `buf generate && dart format lib/gen`.

## Scope of this first version

Built: accounts (Antinvestor), creating and editing tracks (number, yes/no,
duration), offline recording with corrections and deletes, background sync,
history charts, following public tracks, share links (follow or contribute),
adding people by name, group totals for collaborative tracks, public
discovery, and in-app notices for new entries on followed tracks.

Not yet: push notifications (the `notification_enabled` flag is stored and
respected in-app), comments and messaging, removing a follower from a track,
and caching avatar images offline.
