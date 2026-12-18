-- Operator actions: they run as the tables' owner, not as a user.
\set ON_ERROR_STOP on
create or replace function pg_temp.check(ok boolean, label text) returns void language plpgsql as $$
begin
  if ok is not true then raise exception 'FAILED: %', label; end if;
  raise notice 'ok: %', label;
end $$;
create or replace function pg_temp.act_as(p text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p)::text, false);
  perform set_config('role', 'daymark_client', false);
end $$;

reset role;
insert into profiles (id, display_name) values ('mod-owner', 'Owner'), ('mod-fan', 'Fan');
select pg_temp.act_as('mod-owner');
select push_track(jsonb_build_object('id', '77777777-0000-0000-0000-000000000001', 'name', 'Ads',
  'value_type', 'number', 'unit', '', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()));
select push_entry(jsonb_build_object('id', '77777777-0000-0000-0000-00000000000e',
  'track_id', '77777777-0000-0000-0000-000000000001', 'value', 1, 'note', 'Buy now', 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));
select pg_temp.act_as('mod-fan');
select follow_track('77777777-0000-0000-0000-000000000001');
select report_content(jsonb_build_object('id', '77777777-0000-0000-0000-00000000000a',
  'entry_id', '77777777-0000-0000-0000-00000000000e', 'reason', 'spam'));
select set_config('test.seen', clock_timestamp()::text, false);

do $$ begin
  begin
    perform take_down_track('77777777-0000-0000-0000-000000000001', 'x');
    raise exception 'FAILED: a user took a track down';
  exception when insufficient_privilege then raise notice 'ok: users cannot moderate';
  end;
  begin
    perform 1 from reports;
    raise exception 'FAILED: a user read the reports';
  exception when insufficient_privilege then raise notice 'ok: users cannot read reports';
  end;
end $$;

reset role;
select set_config('request.jwt.claims', '{}', false);
select pg_temp.check((select snapshot->>'note' = 'Buy now' and profile_id = 'mod-owner' from open_reports
  where id = '77777777-0000-0000-0000-00000000000a'), 'the report names the author and keeps what was said');
select pg_temp.check(open_report_count() = 1 and has_function_privilege('pg_monitor', 'open_report_count()', 'execute')
  and not has_function_privilege('daymark_client', 'open_report_count()', 'execute'), 'only monitoring counts reports');
select take_down_track('77777777-0000-0000-0000-000000000001', 'spam');

select pg_temp.act_as('mod-fan');
select pg_temp.check(pull_changes(current_setting('test.seen')::timestamptz)->'revoked'
  ? '77777777-0000-0000-0000-000000000001', 'followers are told to drop it');
select pg_temp.check(not exists (select 1 from discover_tracks()
  where id = '77777777-0000-0000-0000-000000000001'), 'it leaves Discover');
select pg_temp.act_as('mod-owner');
select pg_temp.check(exists (select 1 from tracks where id = '77777777-0000-0000-0000-000000000001'),
  'the owner keeps it');

reset role;
select set_config('request.jwt.claims', '{}', false);
select set_config('test.seen', clock_timestamp()::text, false);
select restore_track('77777777-0000-0000-0000-000000000001');
select pg_temp.act_as('mod-fan');
select pg_temp.check(jsonb_array_length(pull_changes(current_setting('test.seen')::timestamptz)->'entries') = 1,
  'restoring brings the whole history back');

reset role;
select set_config('request.jwt.claims', '{}', false);
select suspend_person('mod-owner', 'spam');
select pg_temp.act_as('mod-fan');
select pg_temp.check(not exists (select 1 from tracks where owner_id = 'mod-owner'),
  'nobody sees the tracks of a suspended person');
reset role;
select set_config('request.jwt.claims', '{}', false);
select unsuspend_person('mod-owner');
select remove_entry('77777777-0000-0000-0000-00000000000e');
select resolve_report('77777777-0000-0000-0000-00000000000a', 'entry removed');
select pg_temp.check(not exists (select 1 from open_reports), 'a resolved report leaves the queue');
select pg_temp.act_as('mod-fan');
select pg_temp.check((pull_changes(null)->'entries'->0->>'deleted_at') is not null, 'the entry is gone for others');
reset role;
-- The other test files count public tracks.
update tracks set deleted_at = now() where owner_id = 'mod-owner';
select 'ALL TESTS PASSED' as result;
