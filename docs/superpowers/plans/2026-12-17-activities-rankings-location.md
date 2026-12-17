# Activities, rankings and entry location: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tracks can link to shared activities, show anonymous town/country/world rankings, switch how values add up while viewing, and remember where each entry was recorded, without location ever blocking anything.

**Architecture:**
- **Supabase:** one new migration adds activities, entry places and the ranking RPC. The ranking runs live in SQL over raw entries.
- **Flutter:** activities sync through `pull_changes` into Drift.
- **Location:** captured after an entry is saved, by a `LocationCapture` service. It feeds two new outbox kinds:
  - `entryPlace`, which goes to Supabase
  - `geoPoint`, which goes to the stawi geolocation service via Connect

  Both are sent last, and their failures are isolated.

**Tech stack:**
- Flutter, Drift, Riverpod, go_router
- Supabase (Postgres 17, RLS, plpgsql)
- `geolocator` ^14.1, `geocoding` ^4.0
- `antinvestor_api_geolocation` ^2.0.0 over the existing `RuntimeTransport`

**Spec:** `docs/superpowers/specs/2026-12-17-activities-rankings-location-design.md`

## Global constraints

- **An activity fixes `value_type` and `unit` only.**
  - `aggregations text[]`: the allowed ways of adding up; the first is the default.
  - `better`: `higher`, `lower` or `none`.
- **Rankings:**
  - Never return profile ids, names or anyone's value except the caller's.
  - Scopes with fewer than 5 participants return only `participants`.
- **Coordinates** never go to Supabase. `entry_places` is readable and writable only by the entry's recorder.
- **Periods:** `day`, `week` (Monday start), `month` or `year`, with bounds in UTC around `anchor`. `anchor` may be at most 1 year back.
- **Location capture runs only if:**
  - the setting is on
  - permission is granted
  - `recorded_at` is within 1 hour of now
- **Capture timings:**
  - Last known position is used if under 2 minutes old with accuracy ≤ 500 m.
  - Otherwise a fresh fix with a 15 s timeout.
  - Geocoding times out at 10 s.
- **Saving an entry never awaits location.** No location failure surfaces as an error to the user.
- **Geolocation points:**
  - `extra = {app: "daymark", entry_id, track_id}`
  - source GPS
  - a per-install device id from KeyValues `geo_device_id`
- **Consent:**
  - profile switch `in_rankings`, default true
  - track switch `in_rankings`, default true
  - location setting KeyValues `location_enabled`: `on`, `off`, or absent meaning undecided
- **Retention:** coordinates 90 days (service default, unchanged). Places are kept with the entry.
- **Android:** `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` only, with no background location.
- **Copy** is in sentence case.
  - Disclosure title: "Save where you record?"
  - Ranking footer: "Rankings are anonymous. Turn off in track settings."

## Review focus

1. **Location permission revoked in system settings while the setting is still `on`.** Capture must quietly skip. Covered in Task 6.
2. **Geocoder returns a placemark with empty `locality`.** Fall back to `subAdministrativeArea`, then `administrativeArea`, then null town with the country still kept. Covered in Task 6.
3. **The device clock is ahead by more than 5 minutes,** so the geolocation service rejects the point. A point counted in `rejected` is dropped permanently, not retried forever. Covered in Task 5.
4. **An activity name differing only by case, spaces or punctuation** ("Push ups" vs "push-ups") maps to the same activity. Non-Latin names must still produce a non-empty key. Covered in Task 1.
5. **Ranking an activity nobody has entries for,** or a period where the caller has no entries, returns zeros and nulls, not an error. Covered in Task 3.

---

### Task 1: Activities in the database

**Files:**
- Create: `supabase/migrations/20261218000000_activities_rankings_places.sql`
- Create: `supabase/tests/activities_rankings_test.sql`
- Modify: `scripts/test_db.sh`, which runs every `supabase/tests/*.sql` in name order instead of the one file

**Interfaces:**
- **Produces:**
  - table `activities`: `id uuid pk default gen_random_uuid()`, `name`, `name_key unique`, `value_type`, `unit`, `aggregations text[]`, `better`, `status`, `merged_into`, `created_by`, `created_at`, `server_updated_at`. It uses the touch trigger and the same checks style as the init migration.
  - `activity_name_key(p text) returns text`, immutable: `regexp_replace(lower(trim(p)), '[[:space:][:punct:]]+', '', 'g')`, falling back to `lower(trim(p))` if that's empty.
  - `create_activity(p_name text, p_value_type text, p_unit text, p_aggregations text[], p_better text) returns activities`
    - security definer; `created_by = current_profile_id()`; `status = 'community'`
    - returns the existing row on a `name_key` match with the same value type and unit
    - raises `22023` on a mismatch
    - every element of `p_aggregations` must be in `Aggregation.allowedFor(value_type)` (boolean: `count`, `average`)
  - `merge_activity(p_from uuid, p_to uuid) returns void`
    - executable only by `service_role` (revoke from public and authenticated)
    - same value type and unit required
    - unions the aggregations into `to`
    - sets `from.merged_into`
    - repoints tracks and bumps their `version` and `server_updated_at`
  - `tracks.activity_id uuid references activities`, `tracks.in_rankings boolean not null default true`, `profiles.in_rankings boolean not null default true`
  - `push_track` also writes `activity_id` and `in_rankings`:
    - **merged activity:** a pushed `activity_id` that is merged is replaced by its final target
    - **mismatch:** rejects with `22023` when linked and `value_type` or `unit` differs from the activity, or `aggregation` isn't in `aggregations`
  - RLS: `activities` is selectable by `authenticated`; it has no direct insert or update policy.
  - Seed: the 21 curated rows from the spec table, with `status = 'curated'`, in spec order.

- [ ] **Step 1: Make `scripts/test_db.sh` loop over `supabase/tests/*.sql`.** Run it: the existing tests still pass.
- [ ] **Step 2: Write failing SQL tests** in `activities_rankings_test.sql`. Reuse the `act_as` and `check` helpers by copying the two helper functions at the top. Assert:
  - `select count(*) from activities where status='curated'` = 21
  - `create_activity('Push ups','number','reps',array['sum'],'higher')` returns the curated Push-ups id
  - `create_activity('Push-ups','number','km',…)` raises 22023
  - `activity_name_key('Ушу тренировки') <> ''`
  - a boolean activity with `array['sum']` raises 22023
  - `push_track` with Running's id, `unit 'km'`, `aggregation 'average'` succeeds; with `unit 'mi'` it raises 22023; with `aggregation 'last'` it raises 22023
  - as `authenticated`, `merge_activity` raises `insufficient_privilege`
  - as `service_role`, merging a community "Pushups x" (same shape) into Push-ups:
    - repoints the track
    - bumps its version
    - sets `merged_into`
    - a later `push_track` naming the merged id stores the target id
- [ ] **Step 3:** Run `./scripts/test_db.sh`. Expected: it fails at the first new check, because the relation `activities` doesn't exist.
- [ ] **Step 4:** Write the migration sections for activities, the track and profile columns, `push_track` (`create or replace`, keeping its version rule) and the seed.
- [ ] **Step 5:** Run `./scripts/test_db.sh`. Expected: `ALL TESTS PASSED` and no FAILED lines.
- [ ] **Step 6:** Commit with the message `feat(db): activities, linking and merges`.

### Task 2: Entry places in the database

**Files:**
- Modify: `supabase/migrations/20261218000000_activities_rankings_places.sql`
- Test: `supabase/tests/activities_rankings_test.sql`

**Interfaces:**
- **Produces:**
  - table `entry_places`: `entry_id uuid pk references entries`, `profile_id text not null`, `country_code text check (country_code ~ '^[A-Z]{2}$')`, `town text check (char_length(town) <= 120)`, `captured_at timestamptz not null`, `server_updated_at`.
    - RLS: select only where `profile_id = current_profile_id()`; no insert, update or delete policies.
  - `push_entry_place(p jsonb) returns entry_places`
    - security definer
    - raises `42501` unless the entry exists with `recorded_by = current_profile_id()`
    - if the entry doesn't exist yet, raises `P0002`; the client treats this as transient
    - upserts on `entry_id`, with `country_code` uppercased and `town` trimmed, and empty becoming null
  - `pull_changes` adds:
    - `'activities'`: rows with `server_updated_at > since`
    - `'entry_places'`: the caller's own rows with `server_updated_at > since`
  - `push_entry` is unchanged.

- [ ] **Step 1: Write failing tests:**
  - John pushes a place for his entry; Mary, a member of John's shared track, sees 0 rows from `select * from entry_places`
  - Mary calling `push_entry_place` for John's entry raises 42501
  - an unknown entry id raises P0002
  - `pull_changes(null)->'entry_places'` for John has 1 row, and for Mary 0
  - `pull_changes(null)->'activities'` has ≥ 21 rows
  - `country_code 'ke'` is stored as `'KE'`
- [ ] **Step 2:** Run `./scripts/test_db.sh`. Expected: FAIL.
- [ ] **Step 3:** Implement the table, RLS, `push_entry_place` and the `pull_changes` additions (`create or replace` of the whole function, with existing behaviour kept).
- [ ] **Step 4:** Run `./scripts/test_db.sh`. Expected: `ALL TESTS PASSED`.
- [ ] **Step 5:** Commit with the message `feat(db): private entry places`.

### Task 3: Ranking RPC

**Files:**
- Modify: the migration above
- Test: `supabase/tests/activities_rankings_test.sql`

**Interfaces:**
- **Produces:**
  - `activity_person_values(p_activity uuid, p_from timestamptz, p_to timestamptz, p_aggregation text) returns table (profile_id text, value double precision, country_code text, town text)`
    - security definer, not granted to `authenticated`
    - this is the single place a new aggregation is added
    - `last` = the value of the latest `recorded_at`
    - only people whose `profiles.in_rankings` is true, on tracks that aren't deleted and have `in_rankings` true, with entries that aren't deleted
    - activity membership follows `merged_into`
    - place = the most frequent (town, country) among the person's places in the window; ties go to the latest `captured_at`
  - `activity_ranking(p_activity uuid, p_period text, p_anchor date, p_aggregation text) returns jsonb`, granted to `authenticated`
    - shape: `{"period_start","period_end","aggregation","better","world":S,"country":S|null,"town":S|null}`
    - `S = {"name", "participants", "my_value", "my_rank", "top_value", "median", "below_share"}`
    - `name` is the country code or town, and `null` for world
    - when the caller has no place, `country` and `town` are null
    - `my_rank` uses competition ranking
    - `median` = `percentile_cont(0.5)`
    - `below_share` = the count below `my_value` divided by participants
    - **fewer than 5 participants:** only `name` and `participants` are non-null
    - **`better = 'none'`:** `my_rank` and `top_value` are null
    - **raises `22023`** when the aggregation isn't allowed, the period is unknown, or the anchor is more than 1 year back

- [ ] **Step 1: Write failing tests.** Seed six users (`r1`..`r6`), each with a Running-linked track and entries in the same UTC week, and places all in Nairobi, KE except `r6` in Mombasa, KE. Assert as `r1`:
  - **world:** participants 6; `my_rank` and `top_value` correct for `sum` and for `max`, with a tie giving ranks "1, 2, 2, 4"
  - **country:** KE has 6 participants
  - **town:** Nairobi has 5 participants, so it's shown
  - **small group:** as `r6`, Mombasa returns participants 1 with all other fields null
  - **disallowed aggregation:** `aggregation 'count'` on Running raises 22023
  - **switch off:** with `r2`'s `profiles.in_rankings = false`, world participants is 5
  - **better none:** a `better none` activity (Weight) has null rank and top but a median
  - **empty activity:** an activity with no entries gives world participants 0 and the rest null
  - **old anchor:** `anchor = current_date - 400` raises 22023
  - **no leaks:** the result JSON text doesn't contain `'r2'` (no ids leak)
- [ ] **Step 2:** Run `./scripts/test_db.sh`. Expected: FAIL.
- [ ] **Step 3:** Implement both functions. Use `date_trunc(period, anchor::timestamp) at time zone 'UTC'` for the start, and add one period for the end.
- [ ] **Step 4:** Run `./scripts/test_db.sh`. Expected: `ALL TESTS PASSED`.
- [ ] **Step 5:** Commit with the message `feat(db): anonymous activity rankings`.

### Task 4: Local model, payloads and sync of activities and places

**Files:**
- Modify:
  - `lib/domain/track_types.dart`: add `enum Better { higher('higher'), lower('lower'), none('none') }` with `fromCode`
  - `lib/data/database.dart`:
    - new `Activities` table (`@DataClassName('Activity')`)
    - `Tracks.activityId` (nullable text), `Tracks.inRankings` (bool, default true)
    - `Entries.placeTown` and `Entries.placeCountry` (nullable text)
    - `schemaVersion` 2, with an `onUpgrade` from 1 that adds the table and columns
  - `lib/data/payloads.dart`: `track()` adds `activity_id` and `in_rankings`; `trackFromServer` reads them; add `activityFromServer`, `entryPlace`, `placeFromServer`
  - `lib/sync/remote_api.dart`: `PullResult` gains `activities` and `entryPlaces` lists
  - `RemoteApi` gains:
    - `Future<Map<String, dynamic>> createActivity(Map<String, Object?> a)`
    - `Future<void> pushEntryPlace(Map<String, Object?> p)`
    - `Future<Map<String, dynamic>> activityRanking({required String activityId, required String period, required DateTime anchor, required Aggregation aggregation})`
  - `lib/sync/supabase_remote.dart`: implement those via `rpc`. `P0002` maps to a transient `RemoteException`; `22023` and `42501` map to permanent ones, as `_guard` does today.
  - `lib/sync/sync_engine.dart`: `pull()` upserts activities and applies own places onto local entries (`placeTown`, `placeCountry`)
  - `test/support/fake_remote.dart`: in-memory versions of the three methods plus `activities` and `places` maps
- Run: `dart run build_runner build --delete-conflicting-outputs` after the schema changes
- Test: `test/data/migration_test.dart` (new), `test/sync/sync_engine_test.dart`

**Interfaces:**
- **Produces:**
  - `Activity`: `id`, `name`, `nameKey`, `valueType`, `unit`, `aggregations` (stored as comma-joined codes; expose `List<Aggregation> get allowed` through an extension in `lib/domain/activity_x.dart`), `better`, `status`, `mergedInto`
  - `TrackRepository.watchActivities(): Stream<List<Activity>>`: unmerged only, curated first, then by name
  - `TrackRepository.activityFor(String? id): Future<Activity?>`
  - `Payloads.entryPlace(String entryId, Place p, DateTime capturedAt)`, where `Place` is `{String? countryCode, String? town}` in `lib/location/place.dart`

- [ ] **Step 1: Write failing tests.**
  - **Migration test:** open an in-memory `AppDatabase` at version 1, then reopen at version 2; the `activities` table exists and `tracks.in_rankings` defaults true. Use drift's `SchemaVerifier`, or a raw v1 `CREATE` followed by an upgrade.
  - **Sync test:** a pull returning one activity and one own place → `db.activities` has 1 row and the entry has `placeTown == 'Nairobi'`.
- [ ] **Step 2:** Run `flutter test test/data test/sync`. Expected: FAIL.
- [ ] **Step 3:** Implement the schema, codegen, payloads, remote methods, pull handling and fakes.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass, including the 45 existing tests.
- [ ] **Step 5:** Commit with the message `feat(app): activities and places in the local model`.

### Task 5: Outbox kinds for places and geolocation points

**Files:**
- Modify: `lib/data/track_repository.dart`:
  - `OutboxKind` adds `entryPlace(4)` and `geoPoint(5)`
  - `deleteEntry` deletes outbox rows of both kinds for that entry id
  - add `Future<void> attachPlace(String entryId, Place? place, GeoFix fix)`, which:
    - sets the local place columns when `place` is not null and enqueues `entryPlace` in that case
    - always enqueues `geoPoint`
- Create: `lib/location/geo_sink.dart`:
  - `abstract class GeoSink { Future<GeoIngestResult> ingest(String subjectId, List<Map<String, Object?>> points); }`
  - `class GeoIngestResult { final int accepted; final int rejected; }`
  - `GeolocationGeoSink(AuthRuntime runtime)`: uses `GeolocationServiceClient` over `RuntimeTransport(baseUrl: Uri.parse(Env.geolocationUrl))`, mapping the payload to `LocationPointInput`
- Create: `lib/location/geo_fix.dart`: `class GeoFix { double lat, lng, accuracy; double? altitude, speed, bearing; DateTime at; }` plus `Map<String, Object?> toPoint({required String deviceId, required String entryId, required String trackId})`
- Modify:
  - `lib/core/env.dart`: `geolocationUrl`, default `'https://api.stawi.org/geolocation'`
  - `pubspec.yaml`: `antinvestor_api_geolocation: ^2.0.0`
  - `lib/sync/sync_engine.dart`:
    - the constructor takes `GeoSink? geo`
    - `_send` handles `entryPlace` (via `remote.pushEntryPlace`) and `geoPoint` (via `geo.ingest(me, [payload])`)
    - **geoPoint results:** `rejected > 0` throws a permanent `RemoteException`; any other exception from `geo` becomes a transient `RemoteException`, never `offline`, so it can't abort the cycle or flip the online status; a null `geo` is treated as transient
  - `lib/app/providers.dart`: wire `GeolocationGeoSink` into `syncEngineProvider`
- Test: `test/sync/sync_engine_test.dart` with a `FakeGeoSink` in `test/support/fake_geo_sink.dart`

**Interfaces:**
- **Consumes:** `Place` and `Payloads.entryPlace` from Task 4
- **Produces:** `attachPlace`, `GeoSink`, `GeoFix`, `Env.geolocationUrl`

- [ ] **Step 1: Write failing tests:**
  - `geo point failure does not block entries`: the geo sink throws; the entry and track still reach `FakeRemote`; the geoPoint row stays with `attempts == 1` and no `failedReason`
  - `rejected geo point is dropped for good`: the sink returns `rejected: 1`, so the row has a `failedReason`
  - `deleting an entry drops its pending place and point`
  - `place push waits for its entry`: the remote throws a transient error for the place; the next cycle succeeds
  - `geo sink unreachable does not mark the app offline`: the status stays online
- [ ] **Step 2:** Run `flutter test test/sync`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(sync): places and location points, isolated and last`.

### Task 6: Location capture

**Files:**
- Create: `lib/location/location_capture.dart`:
  - `abstract class LocationSource { Future<bool> hasPermission(); Future<bool> requestPermission(); Future<GeoFix?> lastKnown(); Future<GeoFix?> current(Duration timeout); }`
  - `abstract class PlaceResolver { Future<Place?> resolve(double lat, double lng); }`
  - `class LocationCapture { LocationCapture({required AppDatabase db, required TrackRepository repo, required LocationSource source, required PlaceResolver resolver, DateTime Function()? clock}); Future<void> captureFor(Entry e); Future<LocationSetting> setting(); Future<void> setSetting(LocationSetting s); }`
  - `enum LocationSetting { undecided, on, off }`, stored in KeyValues `location_enabled`
- Create: `lib/location/device_location.dart`: `GeolocatorSource` (geolocator, medium accuracy) and `GeocodingResolver` (geocoding). Town = first non-empty of `locality`, `subAdministrativeArea`, `administrativeArea`; country = `isoCountryCode`.
- Modify: `lib/app/providers.dart` with `locationCaptureProvider`; `pubspec.yaml` with `geolocator: ^14.1.2` and `geocoding: ^4.0.0`; `android/app/src/main/AndroidManifest.xml` with the two permissions.
- Test: `test/location/location_capture_test.dart` with fakes

**Interfaces:**
- **Consumes:** `attachPlace` and `GeoFix` from Task 5
- **Produces:** `locationCaptureProvider`, `LocationSetting`
- `captureFor` **never throws**: everything is wrapped and failures are swallowed, with `debugPrint` only. The device id is created once in KeyValues `geo_device_id` as `daymark-<uuid v4>`.

- [ ] **Step 1: Write failing tests.** Each asserts the outbox and entry state after `captureFor`:
  - setting off → no outbox rows
  - setting undecided → none
  - permission false → none
  - `recordedAt` 2 h ago → none
  - last known 1 min old with 50 m accuracy → `current` is not called, and both rows are created
  - last known 5 min old → `current(15 s)` is called
  - `current` throws → no rows
  - `current` returns null (timeout) → no rows
  - resolver throws → a geoPoint row exists, no entryPlace row, and the entry place columns are null
  - resolver returns `Place(countryCode: 'KE', town: null)` → an entryPlace row with a null town
- [ ] **Step 2:** Run `flutter test test/location`. Expected: FAIL.
- [ ] **Step 3:** Implement `LocationCapture` and the device adapters. Resolver timeout is 10 s via `.timeout`.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(location): capture where entries are recorded, never blocking`.

### Task 7: Disclosure and recording hook

**Files:**
- Create: `lib/features/location/location_disclosure.dart`: `Future<void> maybeAskForLocation(BuildContext, WidgetRef)`. It shows the sheet only when the setting is `undecided`.
  - **Copy:** title "Save where you record?"
  - **Body:** "Daymark can save your location with each entry. Exact coordinates stay private to you; your town and country power anonymous rankings. You can change this in Profile."
  - **Buttons:** "Allow", which requests permission and sets `on` if granted (otherwise `off`), and "Not now", which sets `off`.
- Modify:
  - `lib/features/tracks/entry_sheet.dart`, and the quick-add in `track_detail_screen.dart:355`: after `recordEntry` returns, call `maybeAskForLocation` and then `unawaited(ref.read(locationCaptureProvider).captureFor(entry))`
  - the entry sheet closes before capture runs
- Test: `test/widget/location_flow_test.dart`. Override `locationCaptureProvider` with a capture built on a fake source and resolver.

- [ ] **Step 1: Write failing widget tests:**
  - the first record shows "Save where you record?"
  - "Not now" stores `off`, and the next record shows no sheet
  - "Allow" with permission granted gives a geoPoint row
  - "Allow" with permission denied still records the entry, which appears in the list, and shows no error snackbar
- [ ] **Step 2:** Run the test. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(app): location disclosure on first record`.

### Task 8: Activity picker and track editor

**Files:**
- Create: `lib/features/activities/activity_picker.dart`: `Future<Activity?> showActivityPicker(BuildContext, WidgetRef, {String? initialQuery})`
  - full-screen search over `watchActivities()`, filtered by name containing the query (case-insensitive) or `nameKey` containing `activityNameKey(query)`
  - curated first
  - when the exact key exists, a "Did you mean Push-ups?" row
  - a final row, `Create "<query>"`, opens `CreateActivitySheet`
- Create: `lib/features/activities/create_activity_sheet.dart`, which collects:
  - value type
  - unit (number only)
  - ways of adding up as filter chips, prechecked by value type: number or duration → sum, average, max; boolean → count; at least one required
  - better: higher, lower or neither

  It calls `TrackRepository.createActivity(...)`, which calls `remote.createActivity` directly (online only), upserts the result into `db.activities` and returns it. Offline, it shows "Creating activities needs a connection. You can link it later." and returns null.
- Create: `lib/domain/activity_x.dart`: `String activityNameKey(String s)`, mirroring the SQL rule using `RegExp(r'[\s\p{P}\p{S}]+', unicode: true)`. Also `List<Aggregation> allowedAggregations(ValueType t, Activity? a)`.
- Modify: `lib/features/tracks/track_editor_screen.dart`:
  - a "What are you tracking?" row at the top (`None (personal)` or the activity name, with a clear button)
  - picking an activity sets and disables value type and unit, and limits the aggregation chips to `activity.allowed`, preselecting the first
  - linking an existing track is allowed only when value type and unit match; otherwise the picker greys out the incompatible activity with "Different unit"
  - an "Include in anonymous rankings" switch appears when linked
  - `TrackRepository.createTrack` and `updateTrack` carry `activityId` and `inRankings`
- Test: `test/widget/activity_picker_test.dart`

- [ ] **Step 1: Write failing tests:**
  - typing "push ups" shows "Did you mean Push-ups?"
  - picking Running disables the unit field showing "km", and the aggregation chips are exactly Total, Average and Highest
  - saving gives the payload `activity_id` equal to Running's id and `aggregation 'sum'`
  - offline create shows the connection message
  - editing a track with unit "mi" greys out Running
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(app): link tracks to activities`.

### Task 9: View-as selector and Rankings card

**Files:**
- Modify:
  - `lib/features/tracks/track_summary.dart`: constructor `TrackSummary(track, entries, {DateTime? now, Aggregation? viewAs})`; all figures use `aggregation => viewAs ?? track.aggregation`
  - `lib/features/tracks/track_detail_screen.dart`: a "View as" `SegmentedButton` with `allowedAggregations(track.valueType, activity)`, as local widget state. The default is `track.aggregation`. It's hidden when only one option exists. It feeds `TrackSummary` and `HistoryChart`.
- Create:
  - `lib/features/rankings/ranking_result.dart`: `RankingResult.fromJson` with `RankingScope{String? name; int participants; double? myValue; int? myRank; double? topValue; double? median; double? belowShare}`
  - `lib/features/rankings/ranking_card.dart`: `RankingCard({required Track track, required Activity activity, required Aggregation aggregation})`, with:
    - period chips Day, Week, Month, Year, defaulting to the track's frequency
    - one row per available scope
    - fetching via `remote.activityRanking` with the anchor set to today
    - caching the JSON in KeyValues `ranking:<activityId>:<period>:<aggregation>`
- **Row text, using `Values.formatAggregate` for numbers:**
  - normal: `"You 420 · #12 of 340 · top 1,150 · median 210"`
  - `better none`: `"You 6.1 · median 5.8 · 62% are below you"`
  - fewer than 5: `"Not enough people in Nairobi yet"`
  - no value: `"No entries this week · median 210"`
- **Offline:** shows the cache with "As of 14:05", or "Rankings need a connection".
- **Footer:** "Rankings are anonymous. Turn off in track settings."
- Test: `test/features/track_summary_view_as_test.dart`, `test/widget/ranking_card_test.dart`

- [ ] **Step 1: Write failing tests:**
  - **View as:** entries 2 and 4 this week on a sum track give `currentText` "6"; with `viewAs: average` it's "3"
  - **Rankings, normal:** a fake ranking JSON renders "#12 of 340"
  - **Rankings, small town:** town participants 3 renders "Not enough people in Nairobi yet"
  - **Rankings, better none:** renders "62% are below you"
  - **Rankings, offline:** the cache renders with "As of"
  - **Rankings, no cache:** renders "Rankings need a connection"
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(app): view as and anonymous rankings`.

### Task 10: Profile settings, My places and entry places

**Files:**
- Modify: `lib/features/profile/profile_screen.dart`:
  - switch "Save location with entries", bound to `LocationSetting`; turning it on runs the permission request
  - switch "Include me in anonymous rankings", via `TrackRepository.setInRankings(bool)`, which stores KeyValues `in_rankings` and enqueues the `profile` outbox kind with `in_rankings` in the payload
  - a "My places" tile opening route `/places`
- Modify: `lib/data/payloads.dart`: `profile(p, {bool? inRankings})`
- Create: `lib/features/profile/places_screen.dart`
  - shows own entries with `placeTown` or `placeCountry`, newest first, grouped by local day
  - row: `"Nairobi, KE · Push-ups 40 · 07:10"`
  - between consecutive days with different towns, a line: `"Nairobi → Nakuru"`
  - empty state: "Entries you record with location on will appear here."
- Modify: `lib/app/router.dart` adds `/places`; `track_detail_screen.dart` `_EntryTile` shows `placeTown` in small text when the entry is mine
- Test: `test/widget/places_test.dart`

- [ ] **Step 1: Write failing tests:**
  - two entries in Nairobi on day 1 and one in Nakuru on day 2 → the screen shows "Nairobi → Nakuru"
  - turning off "Include me in anonymous rankings" gives a profile outbox payload with `in_rankings: false`
  - another member's entry tile shows no town
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test`. Expected: all pass.
- [ ] **Step 5:** Commit with the message `feat(app): my places and ranking consent`.

### Task 11: Store, policy and release readiness

**Files:**
- Modify:
  - `docs/store/privacy-policy.html` and `docs/store/data-safety.md`:
    - location: precise and approximate, collected, not shared, optional, app functionality
    - coordinates kept 90 days
    - town and country used for anonymous rankings and the user's own places
    - consent switches
    - deletion includes location history
  - `docs/store/listing.md`: activities, rankings and places in the full description
  - `test_store/screenshots_test.dart`: add `4-rankings.png`, a track detail with the Rankings card from a fake ranking
- Create: `docs/store/operator-deletion.md`, covering account-deletion steps including the geolocation points, removed by an operator with the service role
- Verify: `dart format --set-exit-if-changed lib test test_store`, `flutter analyze` (no warnings or errors), `flutter test`, `./scripts/test_db.sh` and `deno test` all pass; `flutter build appbundle --release` succeeds locally

- [ ] **Step 1:** Update the docs and screenshots, then run `flutter test test_store/screenshots_test.dart --update-goldens` and look at `4-rankings.png`.
- [ ] **Step 2:** Run the full verification list above. Expected: all pass.
- [ ] **Step 3:** Commit with the message `docs: location, rankings and deletion for Play`.
