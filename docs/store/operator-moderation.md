# Operator procedure: reports

People report a track, an entry or a person from the app. The [terms](../../site/content/terms.md) say we aim to act within 24 hours. The alert `DaymarkReportsWaiting` emails the owner while any report is open.

Open the database (Daymark's own tables are in `public`):

```sh
kubectl cnpg psql pg-products -n prod-datastore -- products_daymark
```

## 1. Look

```sql
\x on
select * from open_reports;
```

`snapshot` is the content as it was when reported. `profile_id` is the person it is about; `reports_about_person` counts all reports about them. `reporter_id` is never shared with them.

## 2. Act

Each takes effect on other people's phones at their next sync.

| Situation | Statement |
|---|---|
| One entry or note breaks the rules | `select remove_entry('<entry_id>');` |
| A community activity's name does | `select remove_activity_name('<activity_id>');` |
| The track itself does | `select take_down_track('<track_id>', 'why');` (undo: `restore_track`) |
| The person does, repeatedly or seriously | `select suspend_person('<profile_id>', 'why');` (undo: `unsuspend_person`) |

A taken-down track stays visible to its owner only. A suspended person keeps their own data, nobody else sees their tracks, and they can't add to anyone else's or create activities. Their earlier entries in other people's groups stay: remove those one by one if needed. A name or picture that breaks the rules is in the Stawi profile and has to be changed there.

**Child safety:** suspend at once. Don't copy or forward the material. Report it to the authorities, and keep the report row.

## 3. Close

```sql
select resolve_report('<report id>', 'what was done');
```

If someone appeals to info@stawi.org, have someone else look at it where possible.
