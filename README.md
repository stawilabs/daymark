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
   │          triggers: local write, reconnect, realtime event, app resume,
   │          5-min timer, Workmanager every 30 min in background
   ▼
Supabase ── Postgres + RLS + RPCs + Realtime
   ▲
   └── exchange-token edge function: Antinvestor token → Supabase JWT
```

**Auth bridge.** The auth runtime never exposes the Antinvestor access token
(it can be DPoP-bound). The app calls `functions/v1/exchange-token` through
`runtime.fetch`, so the runtime attaches the token and any DPoP proof. The
function verifies the token against the issuer's JWKS, checks the DPoP
binding (`cnf.jkt`, `htm`, `htu`, `ath`), and mints a 15-minute Supabase JWT
with `sub = profile_id` and `role = authenticated`. Profile ids are xids,
not UUIDs, so RLS uses `public.current_profile_id()` rather than
`auth.uid()`.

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
- Realtime events only *trigger* a pull. They are never applied directly.

## Layout

```
lib/
  domain/       value types, aggregation, period bucketing (pure Dart)
  data/         Drift schema, repository (local writes + outbox), wire payloads
  sync/         SyncEngine, RemoteApi, Supabase implementation, Workmanager task
  core/         env, auth runtime, token exchange, profile service client
  app/          providers, router, shell, theme
  features/     home, tracks, following (+ discover, join), profile, sign-in
supabase/
  migrations/   schema, RLS, RPCs, realtime publication
  functions/exchange-token/   token bridge (+ Deno tests)
  tests/        SQL tests for RLS and sync RPCs
```

## Running

### 1. Supabase

Production is project `hefvlzaqaxpsfrzvopfr`, connected to this repo through
the Supabase GitHub integration (working directory `.`). Every push to
`main` applies new files in `supabase/migrations/` and deploys the functions
declared in `supabase/config.toml`. Migrations run inside one transaction
each, so avoid non-transactional statements such as `create index
concurrently`. The integration does not set function secrets, and it does
not apply the rest of `config.toml`: set those once, as below.

For a project without the integration:

```sh
supabase link --project-ref <ref>
supabase db push
supabase secrets set ANTINVESTOR_ISSUER=https://oauth2.stawi.org   # discovery host; tokens carry iss=https://stawi.org
supabase secrets set ANTINVESTOR_CLIENT_IDS=<daymark client id>      # only Daymark's tokens are exchanged
# Sign Daymark tokens with one of:
supabase secrets set DAYMARK_JWT_PRIVATE_JWK='<private JWK with kid>'  # import its public half under
                                                                        # Project Settings → JWT signing keys
supabase secrets set DAYMARK_JWT_SECRET='<legacy JWT secret>'          # projects on the legacy HS256 secret
supabase functions deploy exchange-token --no-verify-jwt
```

Optional: `ANTINVESTOR_AUDIENCE` (comma-separated accepted audiences) and
`DAYMARK_TOKEN_TTL` (seconds, default 900).

### 2. Antinvestor OAuth clients

Daymark has two public PKCE clients, seeded by migrations in
`antinvestor/service-authentication`
(`apps/tenancy/migrations/0001/20261217_partition_daymark*.sql`). Each
lives in its own partition under the platform root, redirects to
`org.stawi.daymark://sso/redirect`, and carries the
`https://api.stawi.org/profile` audience.

| | client_id | partition |
|---|---|---|
| Production | `dchut14pf2t1tsu24sr0` | `dchut14pf2t1tsu24sog` (Daymark) |
| Development | `dchut1spf2t1vemum170` | `dchut1spf2t1vemum14g` (Daymark Development) |

The release workflow builds with the production client (repository
variable `OAUTH2_CLIENT_ID`). Local and test builds use the development
client. `exchange-token` accepts both (`ANTINVESTOR_CLIENT_IDS`), because
both talk to the one Supabase project.

### 3. App

```sh
flutter run \
  --dart-define=OAUTH2_CLIENT_ID=dchut1spf2t1vemum170 \
  --dart-define=SUPABASE_URL=https://hefvlzaqaxpsfrzvopfr.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_IbdvqPQ6BG9HCJO8IONBbw_KsqHUbDw
# optional: OAUTH2_ISSUER_URL, OAUTH2_AUDIENCES, API_BASE_URL, PROFILE_URL, SHARE_LINK_BASE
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
flutter test                 # domain, sync engine, token source, widget flows
./scripts/test_db.sh         # migration + RLS + RPCs on a throwaway Postgres (Docker)
docker run --rm -v "$PWD/supabase/functions/exchange-token":/app -w /app \
  denoland/deno:latest deno test --allow-net --allow-env handler_test.ts
```

Regenerate Drift code after schema changes with `dart run build_runner build`.

## Scope of this first version

Built: accounts (Antinvestor), creating and editing tracks (number, yes/no,
duration), offline recording with corrections and deletes, background sync,
history charts, following public tracks, share links (follow or contribute),
adding people by name, group totals for collaborative tracks, public
discovery, and in-app notices for new entries on followed tracks.

Not yet: push notifications (the `notification_enabled` flag is stored and
respected in-app), comments and messaging, removing a follower from a track,
and caching avatar images offline.
