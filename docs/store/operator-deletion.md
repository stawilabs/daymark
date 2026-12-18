# Operator procedure: deleting a Daymark account

Account deletion is handled by an operator, because there is no self-serve delete. The user asks in the app (Profile → Delete account, which opens an email to info@stawi.org containing their profile id) or by emailing info@stawi.org with the subject "Delete my Daymark account". The public instructions are at https://daymark.stawi.org/delete-account/ and the policy at https://daymark.stawi.org/privacy/. The promise to users is: done within 30 days, with a confirmation email.

Three places hold the user's data. Do all three, in this order. `<PROFILE_ID>` is the Stawi profile id from the request email; it is the Antinvestor profile id (`profiles.id`, text), and it is also the `subject_id` used for geolocation points.

## 0. Before you start

- Check the request came from the account owner (reply to the address the in-app email came from, or confirm through the Stawi account's verified email or phone). Don't delete on an unverified request.
- Look up the profile and note what will go: `select id, username from profiles where id = '<PROFILE_ID>';`

## 1. Daymark data

Daymark's data is in the database `products_daymark` in the Stawi cluster. **Until Supabase is retired (`docs/cluster-cutover.md`), it is also in Supabase: run this in both databases.** Otherwise the next data copy brings the account back.

- Cluster: `kubectl cnpg psql pg-products -n prod-datastore -- products_daymark`
- Supabase: the project's SQL editor

The foreign keys in both schemas (`apps/default/migrations/0001/` and `supabase/migrations/`) have **no `ON DELETE CASCADE`**. Deleting the `profiles` row alone fails while anything still references it, so rows must be removed child-first. Run as `postgres` (RLS bypassed; there are no delete triggers). Use one transaction:

```sql
begin;

-- Tracks the user owns, and all their data (including other people's
-- entries and memberships on those tracks: the track no longer exists).
create temp table _del_tracks on commit drop as
  select id from public.tracks where owner_id = '<PROFILE_ID>';

-- Cluster only: Supabase has no blocks, takedowns or suspensions.
delete from public.blocks
 where blocker_id = '<PROFILE_ID>' or blocked_id = '<PROFILE_ID>';
delete from public.track_takedowns where track_id in (select id from _del_tracks);
delete from public.entry_takedowns where entry_id in
 (select id from public.entries where recorded_by = '<PROFILE_ID>' or track_id in (select id from _del_tracks));
delete from public.suspensions where profile_id = '<PROFILE_ID>';
update public.reports set reporter_id = 'deleted' where reporter_id = '<PROFILE_ID>';

-- Places (town and country) for entries the user recorded, or that sit on their tracks.
delete from public.entry_places
 where profile_id = '<PROFILE_ID>'
    or entry_id in (select id from public.entries
                     where recorded_by = '<PROFILE_ID>'
                        or track_id in (select id from _del_tracks));

delete from public.entries
 where recorded_by = '<PROFILE_ID>'
    or track_id in (select id from _del_tracks);

delete from public.track_invitations
 where invited_by = '<PROFILE_ID>'
    or track_id in (select id from _del_tracks);

delete from public.track_members
 where user_id = '<PROFILE_ID>'
    or track_id in (select id from _del_tracks);

delete from public.tracks where owner_id = '<PROFILE_ID>';

-- Community activities the user created stay (other people's tracks link to them);
-- only the link to the user is removed.
update public.activities set created_by = null where created_by = '<PROFILE_ID>';

delete from public.profiles where id = '<PROFILE_ID>';

commit;
```

What this removes, by table, and what stays:

| Table | Removed |
|---|---|
| `entry_places` | the user's places, plus places on entries of tracks they owned |
| `entries` | everything the user recorded (including in other people's shared tracks), plus all entries on tracks they owned |
| `track_invitations` | invitations they created, plus all invitations on their tracks |
| `track_members` | their own memberships (owner, contributor, follower), plus all memberships on their tracks |
| `tracks` | tracks they own |
| `blocks`, `track_takedowns`, `suspensions` | everything about them (cluster only) |
| `reports` | reports they sent stay without their id; reports about them stay, as the privacy policy says |
| `profiles` | their profile row (includes the `in_rankings` consent flag) |
| `activities` | nothing deleted; `created_by` is set to null on activities they created |

Rankings are computed live from `entries` and have no stored copy, so the user drops out of them as soon as the rows are gone. The on-device copy is removed when they sign out or uninstall.

Verify afterwards that nothing remains (each should return 0): `select count(*) from entries where recorded_by = '<PROFILE_ID>'`, same for `entry_places(profile_id)`, `tracks(owner_id)`, `track_members(user_id)`, `track_invitations(invited_by)`, `activities(created_by)` and `profiles(id)`.

Note: backups (the cluster's, and Supabase's until it is retired) keep deleted data until the backup is rotated. Confirm the retention window with the platform team and state it in the confirmation email if it exceeds 30 days.

## 2. Geolocation points (Stawi geolocation service)

Daymark sends each recorded location point to Stawi's geolocation service (api.stawi.org, run on Stawi's Antinvestor platform; `https://api.stawi.org/geolocation`, `GeolocationService.IngestLocations`) with `subject_id` = the user's profile id, a random per-install device id (`daymark-<uuid>`) and `extra = {app: "daymark", entry_id, track_id}`. Daymark promises users that coordinates are kept while the account exists and deleted when the account is deleted, so a deletion request means removing them. The geolocation service may also purge old points on its own schedule; confirm this with the platform team.

Cannot be verified from this repo: the geolocation service's code and its delete API are not here, and Daymark has no self-serve delete for points. **Confirm with the platform team:**

- the supported way to delete all points for a subject (an RPC on the service called with service-role credentials, or a database delete against the service's points table keyed on `subject_id`), and who has the credentials;
- whether the service purges old points on its own schedule (confirm with the platform team). Daymark does not rely on it: deletion requests must remove the points.

Then delete every point where `subject_id = '<PROFILE_ID>'` (the Daymark ones are identifiable by `extra.app = "daymark"` and device ids starting `daymark-`; the user's points from other Stawi apps, if any, are not Daymark's to remove unless they asked for it). Record the command used and the number of points removed.

## 3. The Stawi (Antinvestor) account

The Stawi account is separate, shared with other Stawi apps, and managed by Antinvestor's profile and authentication services (issuer `https://stawi.org`). Daymark holds no password or credential for it.

- By default **leave the Stawi account in place**: the policy says it is separate and is removed only if the user asks.
- If they ask, delete it through the Stawi profile/authentication admin tooling. **Confirm with the platform team** the exact procedure and what else the account is used for, because it would also sign the user out of other Stawi apps.

## 4. Close out

- Email the user from info@stawi.org confirming what was deleted (Daymark data, location history, and the Stawi account if requested).
- Keep a short record (date, profile id, which steps ran, who ran them) without keeping the deleted data.
