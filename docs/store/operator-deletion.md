# Operator procedure: deleting a person's data

People delete their data themselves in the app: **Profile → Delete some data** for chosen entries or places, **Profile → Delete account** for everything. The server erases it at once. Two things are left for an operator: the weekly second step, and people who write in because they no longer have the app.

The public instructions are at https://daymark.stawi.org/delete-account/ and the policy at https://daymark.stawi.org/privacy/. The promise: erased at once in the app, or within 30 days by email; exact coordinates within 30 days; backups keep deleted data for up to 14 more days.

## The second step

The alert `DaymarkDeletionsWaiting` fires when a request is a week old. Run:

```sh
scripts/finish_deletions.sh         # what is due
scripts/finish_deletions.sh --run   # do it
```

It removes the person's Daymark points from Stawi's geolocation service (database `platform_geolocation`), which has no call for this, and then the empty rows that told other phones to drop their copies. Requests are in the table `data_deletions`; it keeps the profile id and the dates, nothing else.

## Someone writes in

1. Check that the request comes from the account's owner: reply to the address, or confirm through the email or phone of their Stawi account. Don't delete on an unverified request. `<PROFILE_ID>` is their Stawi profile id; look it up with `select id, username from profiles where …`.
2. Open the database: `kubectl cnpg psql pg-products -n prod-datastore -- products_daymark`
3. Everything: `select delete_account('<PROFILE_ID>');`

   Only a part. `what` is `entries`, or `places` to keep the entries; the rest is optional:

   ```sql
   begin;
   select set_config('request.jwt.claims', json_build_object('sub', '<PROFILE_ID>')::text, true);
   select delete_my_data('{"what": "entries", "track_id": "…", "recorded_from": "2026-01-01", "recorded_to": "2026-02-01"}');
   commit;
   ```
4. The second step follows a week later, as above. Then confirm by email from info@stawi.org, and mention the backups.

### Their profile photo

Removing or changing a photo in the app also deletes the old file. The file stays, open to anyone with its link, if that delete failed, or if an older app made the change. Deleting the Daymark account keeps the photo, because other Stawi apps use it. If they ask for a photo to be erased:

1. Find every photo they have had, in the profile service's database: `select value, created_at from property_entries where profile_id = '<PROFILE_ID>' and key = 'avatar_url' and value <> '';`. The media id is the last part of each link.
2. If they still use that photo, ask them to remove it in the app first. Other Stawi apps show it too.
3. Call `files.v1.FilesService/DeleteContent` with that `media_id`, signed in as an administrator, then check that the link no longer opens.

If they still have the app on a phone, ask them to sign out there first: it would send their name again.

## What stays

- Reports: those they sent, without their id, and those about them.
- A suspension, and blocks other people made. The bare profile id stays with them, without a name.
- Community activity names, without who created them.
- The Stawi account, which other Stawi apps use. Remove it only if they ask, with the Stawi profile and authentication tools, and tell them it signs them out of those apps too.
