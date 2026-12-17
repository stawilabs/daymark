# Activities, rankings and entry location: design

Status: draft for approval, 2026-12-17. Target: ships in Daymark's first Play release, so 1.0 is held back until this is done.

## Intent

People want to see how their effort compares with others doing the same thing, near them and worldwide, without exposing anyone. Each entry should also record where it was made, so that a person can later look back at their own movement over time.

Three parts:

1. **Activities.** A track can say *what* it measures by linking to an activity, such as Push-ups or Running (km). Activities make tracks comparable across people.
2. **Rankings.** For a linked track, you see your own position and the anonymous top value and median among people doing the same activity, in your town, your country and the world, for a chosen period.
3. **Entry location.** When you record, the phone captures a GPS fix:
   - The coordinates go to the stawi geolocation service, under your profile, and only you can see them.
   - The town and country derived from the fix are kept in Daymark for rankings.

## Goals

- **An activity defines what is measured, not how it is read.** It fixes the value type and unit, the only things that must match for values to be comparable. How values add up (total, average, best, latest, …) is chosen per track and can be switched while viewing or ranking, within the ways that make sense for that activity. For example, blood sugar is never summed, but distance walked can be a weekly total or a weekly average. *(User correction, 2026-12-17.)*
- **Extensible by data, not code changes.** New activities, units, allowed ways of adding up and ranking directions are rows and columns. A new way of adding up (say, median) is one enum value plus one case in the shared SQL helper and one in `Stats`.

- Linking a track to an activity takes one step when the track is created. Unlinked tracks behave exactly as today.
- Rankings are fair: everyone on an activity uses the same unit, value type and way of adding up.
- **No one is identifiable from a ranking.** No names, no other people's individual values, and no group shown until it has at least 5 people.
- **Location never blocks anything.** Recording, editing, sync, sharing, following, stats and rankings must all work when location is denied, switched off, slow, wrong, not resolvable to a town, or the geolocation service is down. The worst case is that an entry simply has no place.
- Coordinates are never shown to anyone but their owner, never used in rankings, and never sent to Supabase.

## Non-goals

- Named leaderboards, profiles of other rankers, and social features around rankings. Named leaderboards could be added later as an opt-in.
- An in-app curation or admin UI. Curation is done in SQL, through functions on the database.
- Maps. The personal timeline is a list of places in v1; a map can come later.
- Background location tracking. Location is taken only in the foreground, at the moment of recording.
- Anti-cheating. Values are self-reported, as they are today.
- Money activities in the curated list. Currencies don't compare across countries; people can still create "Savings (KES)" themselves.

## Anti-goals (failure even if it works)

- Recording an entry feels slower because it waits for GPS.
- A shared track's members can see where a fellow member was.
- A ranking in a small town lets someone work out a specific neighbour's numbers.
- The activity list fills with near-duplicates that split every leaderboard.

## Decisions made with the user

- Tracks are refined so the same things are ranked against each other. The approach is a **curated list plus suggestions**: users can always create their own activity, which is usable immediately. Every user-created activity is also a suggestion; curators can promote it or merge duplicates.
- Rankings show **your position plus anonymous top value and median**: no names.
- **GPS coordinates are saved** in the stawi geolocation service, shown only on the user's own timeline and never publicly.
- Integrated before the first Play release. A missing location must not stop anything.

## Approaches considered (how to build the rankings)

1. **Compute rankings live in Postgres** with one RPC over `entries` joined to `tracks.activity_id`, grouped per person for the period. **Chosen.** It uses the existing stack, so there are no new moving parts, results are always current, and the privacy rules sit in one SQL function that is easy to test. Indexes on `(activity_id)` and `entries(recorded_at)` keep it fast well beyond launch scale.
2. **Precomputed leaderboard tables** refreshed by a cron or trigger. Faster at very large scale, but it adds a refresh job, staleness and a second copy of the privacy logic. We can move here later behind the same RPC signature.
3. **A ranking service in Go** next to the stawi services. Off-stack for Daymark and needs new deployment work, while the backend is already Supabase.

Location storage was decided by the user: coordinates go to the existing geolocation service. Town and country come from the phone's own geocoder (Android `Geocoder` via the `geocoding` package), which is free and needs no new service; the geolocation service has no reverse geocoding.

## Design

### Data model (Supabase, new migration)

**`activities`**

| column | notes |
|---|---|
| `id uuid` pk | |
| `name text` | 1–60 chars, e.g. "Push-ups" |
| `name_key text` unique | lowercased, punctuation and spaces stripped, e.g. "pushups". Blocks exact duplicates and drives "did you mean". |
| `value_type` | same enum as tracks |
| `unit text` | e.g. "reps", "km"; empty for duration and boolean |
| `aggregations text[]` | the ways of adding up that make sense for this activity, from the tracks enum, at least one; **the first is the default** |
| `better text` | `higher`, `lower` or `none`. `none` is for measures with no "better" direction, such as blood sugar or weight: the ranking shows where you sit against the median but gives no position or top value. |
| `status text` | `curated` or `community` |
| `merged_into uuid` | null, or the activity it was merged into |
| `created_by text` | profile id, null for curated |
| `created_at`, `server_updated_at` | `server_updated_at` lets activities sync via `pull_changes` |

- **RLS:** everyone signed in can read activities.
- **Creating:** only through the RPC `create_activity(name, value_type, unit, aggregations, better)`. It returns the existing row if `name_key` already exists with the same value type and unit, and errors if it exists with a different value type or unit. Curators can widen a community activity's `aggregations` later.
- **Seeded curated list.** In the ways-of-adding-up column, the first is the default.

| activity | value type | unit | ways of adding up | better |
|---|---|---|---|---|
| Steps | number | steps | sum, average, max | higher |
| Push-ups | number | reps | sum, average, max | higher |
| Sit-ups | number | reps | sum, average, max | higher |
| Squats | number | reps | sum, average, max | higher |
| Running | number | km | sum, average, max | higher |
| Walking | number | km | sum, average, max | higher |
| Cycling | number | km | sum, average, max | higher |
| Swimming | number | m | sum, average, max | higher |
| Workout time | duration | | sum, average, max | higher |
| Reading time | duration | | sum, average, max | higher |
| Pages read | number | pages | sum, average, max | higher |
| Meditation | duration | | sum, average, max | higher |
| Sleep | duration | | average, min, max | higher |
| Water | number | glasses | sum, average | higher |
| Fruit and veg | number | servings | sum, average | higher |
| Screen time | duration | | sum, average | lower |
| Workout days | boolean | | count | higher |
| Alcohol-free days | boolean | | count | higher |
| Blood sugar | number | mmol/L | average, last, min, max | none |
| Weight | number | kg | last, average, min, max | none |
| Resting heart rate | number | bpm | average, min, max, last | none |

**`tracks`** gains:
- `activity_id uuid null` referencing activities.
- `in_rankings boolean not null default true`.

When `activity_id` is set, `push_track` rejects the track unless its `value_type` and `unit` match the activity's and its `aggregation` is one of the activity's `aggregations`. Linking copies the value type and unit, which are then locked. The track's own way of adding up stays the person's choice, defaulting to the activity's first, and can be changed any time without affecting stored entries.

The owner can link or unlink an existing track, but only to an activity with the same value type and unit as the track already has. If the track's way of adding up isn't allowed for that activity, linking switches it to the activity's default and says so. A track is never reshaped by linking, so old entries can never be misread. To track the same thing in a different unit, start a new track. *(Builder-check call.)*

**`profiles`** gains `in_rankings boolean not null default true`, which each person sets for themselves.

**`entry_places`**: kept separate from `entries` so that shared-track members can't read it.

| column | notes |
|---|---|
| `entry_id uuid` pk | references entries |
| `profile_id text` | the recorder |
| `country_code text` | ISO-3166 alpha-2, uppercased, or null |
| `town text` | trimmed, or null |
| `captured_at timestamptz` | |
| `server_updated_at` | |

- **RLS:** a row can be read and written only by the profile that recorded the entry.
- **Writing:** only through `push_entry_place(entry_id, country_code, town, captured_at)`. It checks that the caller recorded that entry.
- **Reading:** the ranking function reads it as security definer.
- **No coordinates are stored here.**

**Merging:** `merge_activity(from_id, to_id)` is callable only with the service role. It refuses unless both have the same `value_type` and `unit`. It then:
- adds `from`'s `aggregations` to `to`'s, so no track loses its way of adding up
- sets `from.merged_into = to`
- points every track on `from` at `to`, bumping `server_updated_at` so the change syncs

The picker hides merged activities. A client that pushes a track still linked to a merged activity is redirected to the target on the server side.

**Promoting:** curators run `update activities set status = 'curated' where id = …` via SQL.

### Rankings RPC

`activity_ranking(activity_id uuid, period text, anchor date, aggregation text) returns jsonb`

- **`aggregation`** must be one of the activity's `aggregations`, so "weekly total" and "weekly average" distance are two views of the same people.

- **Period** is `day`, `week`, `month` or `year`, with bounds fixed in UTC around `anchor`. Weeks start on Monday.
  - No caller-chosen time zone, so nobody can slide windows across zones and subtract results to isolate one person's entries.
  - `anchor` may be at most 1 year back.
  - *(Builder-check call.)* Kenya's day therefore turns over at 03:00 local time, which is acceptable for rankings.
  - Top and median are real values but carry no identity; that's the agreed trade-off.
- **Participants:** people (`entries.recorded_by`) with at least one non-deleted entry in the period, on a non-deleted track where `activity_id` matches (following merges) and `in_rankings` is true, **and** whose own `profiles.in_rankings` is true.
  - Consent is per person: the track owner's switch controls the track, and each person's switch in Profile ("Include me in anonymous rankings", default on) controls their own entries on any track, including other people's shared ones. *(Builder-check call.)* A person with several linked tracks on the same activity is one participant, with all their entries combined.
- **Value:** the requested aggregation over that person's raw entries in the period: sum, count, average, last (by `recorded_at`), min or max. This uses one shared SQL helper, `aggregate_values(values, aggregation)`, which is the single place a new way of adding up is added. Rankings work from raw entries, so any allowed aggregation is available with nothing precomputed.
- **Town and country:** a person's place for the period is the most frequent (town, country) among their entries in it that have places. Ties go to the latest entry. People with no places count in the world scope only.
- **Output, per scope** (`world`, `country`, `town`):

  ```
  { participants, my_value, my_rank, top_value, median }
  ```

  - `my_rank` uses competition ranking ("1, 2, 2, 4") in the activity's `better` direction.
  - When `better` is `none`, `my_rank` and `top_value` are always null. The card shows "You 6.1 · median in Kenya 5.8 · 62% are below you".
    - For this, the output also carries `below_share`: the share of participants whose value is below yours.
    - It's returned only when the threshold is met, for every `better` value.
  - **Anti-inference hardening (security review, 2026-12-17):** thresholds count **other** participants only, never the caller. `top_value` appears only when there are at least 20 others. `top_value` and `median` are rounded to 2 significant figures, and `below_share` to the nearest 0.05. Together these stop fake accounts or self-chosen places from isolating one real person's value.
  - If a scope has **fewer than 5 other participants**, only `participants` is returned and the other fields are null. That includes `my_value`, which the client already knows. The UI then says "Not enough people in Nairobi yet".
  - If the caller has no value in the period, `my_value` and `my_rank` are null, and the other fields are still shown if allowed.
- **Never returned:** profile ids, names, or anyone's individual value other than the caller's own.
- **Security:** security definer, scoped to `current_profile_id()`.

### App changes (Flutter)

**Track form**
- A new "What are you tracking?" field opens a picker:
  - search over curated activities first, then community ones
  - "did you mean" suggestions based on `name_key`
  - "Create '…'" at the bottom
- Picking an activity fills in and locks value type and unit. "How it adds up" stays editable but only offers the activity's allowed ways, with the default preselected.
- "None (personal)" is the default and keeps today's form.
- Creating an activity asks for:
  - its unit
  - which ways of adding up make sense, with sensible ones prechecked by value type (number: sum, average, max; duration: sum, average, max; boolean: count)
  - whether higher, lower or neither is better

  It then calls `create_activity`.
- Offline, the picker searches the locally synced activities. Creating needs to be online; otherwise the track saves unlinked with a note to link it later.

**Track detail: flexible viewing.** On any track, linked or not, the summary and history chart get a "View as" selector with the track's allowed ways of adding up. An unlinked track offers all that fit its value type. The default is the track's own setting.
- Switching the view is temporary and changes no data.
- Stats are already computed on the device from raw entries, so this is a parameter to `Stats`, not new storage.
- Future targets will use the same parameter, so a target can be "average ≤ 7 mmol/L per week" or "≥ 30 km total per week".

For a linked track, a **Rankings card**:
- Period chips: Day, Week, Month, Year. The default is the track's frequency period.
- The aggregation follows the "View as" selector, so rankings and the chart always agree.
- Three rows: Town, Country, World, each with "You 420 · #12 of 340 · top 1,150 · median 210" or the not-enough-people message.
- A short line: "Rankings are anonymous. Turn off in track settings." That links to the `in_rankings` toggle.
- Offline, it shows the last cached result with its time, or "Rankings need a connection".

**Recording an entry: the location flow**
- **Saving is never delayed.**
- **Order of steps:**
  1. The entry saves locally and joins the outbox exactly as today.
  2. Then, in the background, a `LocationCapture` service runs if all of these hold:
     - location is enabled in Daymark
     - permission is granted
     - the entry's `recorded_at` is within 1 hour of now (backdated entries get no place, since "where you are now" would be wrong for them)
  3. It uses the last known position if it is under 2 minutes old and within 500 m accuracy. Otherwise it requests a fix with a 15-second timeout and medium accuracy. On timeout or error it stops: the entry has no place.
- **With a fix:**
  - **Geolocation point:** an outbox item of the new kind `geo_point` (entityId = entry id). Its payload is lat, lng, accuracy, altitude, speed, bearing, timestamp, a device id, source GPS, and `extra = {app: "daymark", entry_id, track_id}`.
  - **Place:** reverse-geocode on the device with a 10-second timeout:
    - `country_code` comes from `isoCountryCode`
    - `town` is `locality`, or else `subAdministrativeArea`, or else `administrativeArea`
    - Geocoding failure is fine: the place can still be pushed with only the country if known, or skipped.
    - The place is stored locally on the entry, in new nullable columns `placeTown` and `placeCountry` on the Drift entries table, and joins the outbox as kind `entry_place`.
- **Sending:** the sync engine pushes `geo_point` items to `GeolocationService.IngestLocations` with `subject_id` = my profile id, through `RuntimeTransport` on `Env.apiBaseUrl + /geolocation`. It pushes `entry_place` items via the `push_entry_place` RPC.
  - Both use the existing retry and backoff.
  - A failing `geo_point` or `entry_place` **never holds up** entry, track or membership pushes, because they are processed after them and failures are isolated per item.
  - A permanently rejected point (counted in `rejected`) is marked failed and dropped, with no user-facing error.
- **Dropped when the entry is deleted before they're sent.** Edits to an entry don't re-capture.
- **Sign-out** clears the outbox as today, which drops unsent points.
- **Access is unverified.** The geolocation service checks tenancy access (`TenancyAccessInterceptor`) before its self-access rule. The builder verifies that a Daymark-client token is accepted once the sign-in servers are back.
  - If it isn't, the needed tenancy grant goes in a service-authentication migration like the client one.
  - Until then, failed `geo_point` pushes simply wait in the outbox, per the no-blocking rule, so this can't hold up the release.

**Permission and disclosure**
- **Prompt:** the first time you record after the update, before the system prompt, Daymark shows a short sheet explaining:
  - that the place is saved with each entry
  - that coordinates are private to you and town and country are used for anonymous rankings
- **Choices:** "Allow" opens the system prompt (precise, foreground only). "Not now" stores the choice and never asks again automatically.
- **Settings:** Profile gets a "Save location with entries" switch that re-runs the flow.
- **Android manifest:** `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`, no background permission.

**Personal places timeline**
- Profile gains "My places": your entries that have a place, newest first, grouped by day, as "Nairobi, KE · Push-ups 40 · 07:10".
- Consecutive days in different towns show a "moved to" line, such as "Nairobi → Nakuru".
- It is built from local entries plus `entry_places` synced back for your own entries, so it works offline.
- Coordinates from `GetTrack` are not needed for v1. The data is there for a map later.
- Each entry row on your own tracks also shows its town in small text, visible only to you because `entry_places` is owner-only.

### Sync

- `pull_changes` also returns `activities` changed since the cursor, plus the caller's own `entry_places`.
- The Drift schema version goes up, with a migration adding:
  - the `activities` table
  - tracks' `activityId` and `inRankings`
  - entries' `placeTown` and `placeCountry`

### Account deletion and privacy

- **Retention (decided by the user):** coordinates are kept while the account exists and deleted when the account is deleted (the service may also purge on its own schedule; confirm with the platform team). Town and country stay with each entry for the life of the account.
- **Privacy policy:** location section added:
  - precise location at recording
  - coordinates stored in stawi's geolocation service, visible only to you
  - town and country used for anonymous rankings
  - how to turn it off
  - coordinates kept while the account exists, town and country kept with the entry
  - deletion covers location history
- **Data safety:** precise and approximate location, collected, not shared, optional, for app functionality.
- **Deletion requests** now also mean deleting the user's points in the geolocation service. There's no self-serve RPC for that, so it's an operator step, documented in `docs/store/`.

### Testing

- **SQL** (`supabase/tests`):
  - activity creation and dedupe by `name_key`
  - `push_track` shape check
  - `entry_places` RLS: another member of a shared track can't read your place
  - every aggregation, including a non-default one on the same activity
  - rejection of an aggregation the activity doesn't allow
  - `better = none` returning no rank or top but a median and `below_share`
  - ranking direction, tie ranks, and the 5-person threshold per scope
  - town as the period's most frequent place
  - merges re-pointing tracks
  - `in_rankings = false` excluded, deleted entries excluded
- **Dart unit:** `LocationCapture` with fake location and geocoder:
  - permission denied, service off, timeout, geocoder throws, backdated entry, stale last-known position
  - in each case the entry is saved and pushed unchanged
- **Dart unit:** the sync engine:
  - `geo_point` failure doesn't block entry pushes
  - a rejected point is dropped
  - a deleted entry drops its pending point and place
- **Widget tests:**
  - activity picker: pick, did-you-mean, create, locked fields
  - Rankings card: all three scopes, not enough people, offline cached
  - disclosure sheet: Allow / Not now
  - the full record flow with location denied
- **Screenshots** updated to include the Rankings card.

## Left to the builder

- Exact copy and layout of the picker, Rankings card, disclosure sheet and places list, within the existing theme.
- Index choices and query shape for `activity_ranking`, as long as the output contract and privacy rules hold.
- The device id scheme for geolocation points: a random id per install, kept in KeyValues.
- Whether `geo_point` items are batched into one `IngestLocations` call. Batching is fine, up to 1000 per call.

## Risks

- **Town names from the geocoder vary** ("Nairobi" vs "Nairobi County"). We use `locality` first and accept some splitting in v1; a normalisation table can come later.
- **Duplicate points:** geolocation ingestion has no idempotency key. A response lost after success makes the retry insert a duplicate point. This is harmless for the timeline, which is keyed by entry id.
- **Play review:** precise location gets stricter review, so the prominent disclosure and policy text must match the behaviour exactly.
- **Login outage:** the stawi sign-in servers (on-prem cluster) are down as of writing. Nothing here fixes that, and the release still depends on them being up.
