-- Deleting data: what goes at once, what other phones are told, and what is
-- left afterwards.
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
create or replace function pg_temp.track(p_id text, p_name text, p_version int) returns jsonb language sql as $$
  select jsonb_build_object('id', p_id, 'name', p_name, 'description', 'Private words', 'value_type', 'number',
    'unit', 'km', 'frequency', 'daily', 'visibility', 'public', 'aggregation', 'sum', 'version', p_version,
    'created_at', now(), 'updated_at', now())
$$;
create or replace function pg_temp.entry(p_id text, p_track text) returns jsonb language sql as $$
  select jsonb_build_object('id', p_id, 'track_id', p_track, 'value', 7, 'note', 'Private words',
    'recorded_at', now(), 'revision', 1, 'created_at', now(), 'updated_at', now())
$$;
\set hers '88888888-0000-0000-0000-000000000001'
\set his '88888888-0000-0000-0000-000000000002'
\set e_hers '88888888-0000-0000-0000-00000000000a'
\set e_his_in_hers '88888888-0000-0000-0000-00000000000b'
\set e_hers_in_his '88888888-0000-0000-0000-00000000000c'
\set e_his '88888888-0000-0000-0000-00000000000d'

insert into profiles (id, username, display_name) values ('del-her', 'her', 'Her'), ('del-him', 'him', 'Him');
select pg_temp.act_as('del-him');
select push_track(pg_temp.track(:'his', 'His', 1));
insert into track_members (track_id, user_id, role) values (:'his', 'del-her', 'contributor');
select push_entry(pg_temp.entry(:'e_his', :'his'));
select pg_temp.act_as('del-her');
select push_track(pg_temp.track(:'hers', 'Hers', 1));
insert into track_members (track_id, user_id, role) values (:'hers', 'del-him', 'contributor');
select push_entry(pg_temp.entry(:'e_hers', :'hers'));
select push_entry(pg_temp.entry(:'e_hers_in_his', :'his'));
select push_entry_place(jsonb_build_object('entry_id', :'e_hers', 'country_code', 'KE', 'town', 'Nairobi', 'captured_at', now()));
select pg_temp.act_as('del-him');
select push_entry(pg_temp.entry(:'e_his_in_hers', :'hers'));

-- Part of it. Not his entry, which is in her track.
select pg_temp.act_as('del-her');
select set_config('test.before', clock_timestamp()::text, false);
select push_entry(pg_temp.entry('88888888-0000-0000-0000-0000000000a1', :'hers')
  || '{"recorded_at": "2025-03-01T10:00:00Z"}');
select push_entry_place('{"entry_id": "88888888-0000-0000-0000-0000000000a1", "country_code": "KE", "town": "Kisumu", "captured_at": "2025-03-01T10:00:00Z"}');
do $$ begin
  begin
    perform delete_my_data('{}');
    raise exception 'FAILED: deleted without saying what';
  exception when invalid_parameter_value then raise notice 'ok: nothing is deleted unless it is named';
  end;
end $$;
select pg_temp.check(delete_my_data('{"what": "places", "recorded_to": "2026-01-01T00:00:00Z"}') = 1, 'places of a period');
select pg_temp.check((select value = 7 and note is not null from entries where id = '88888888-0000-0000-0000-0000000000a1')
  and (select (country_code, town) is not distinct from (null, null) from entry_places where entry_id = '88888888-0000-0000-0000-0000000000a1')
  and (select town = 'Nairobi' from entry_places where entry_id = :'e_hers'), 'the entries and other places stay');
select pg_temp.check(exists (select 1 from jsonb_array_elements(pull_changes(current_setting('test.before')::timestamptz)->'entry_places') x
  where x->>'entry_id' = '88888888-0000-0000-0000-0000000000a1' and x->>'town' is null), 'and other phones are told');
select pg_temp.check(delete_my_data(jsonb_build_object('what', 'entries', 'track_id', :'his', 'recorded_to', '2026-01-01T00:00:00Z')) = 0,
  'nothing matches');
select pg_temp.check(delete_my_data(jsonb_build_object('what', 'entries', 'track_id', :'hers', 'recorded_to', '2026-01-01T00:00:00Z')) = 1,
  'entries of a track and period');
select push_entry(pg_temp.entry('88888888-0000-0000-0000-0000000000a1', :'hers') || '{"revision": 3}');
select pg_temp.check((select value = 0 and note is null and deleted_at is not null from entries where id = '88888888-0000-0000-0000-0000000000a1'),
  'they are erased, and a late edit does not bring them back');
select pg_temp.check((select count(*) = 3 and bool_and(value = 7) from entries
  where id in (:'e_hers', :'e_his_in_hers', :'e_hers_in_his') and deleted_at is null), 'everything else stays');

-- Deleting one entry the usual way erases it as well.
select push_entry(pg_temp.entry('88888888-0000-0000-0000-0000000000a2', :'hers'));
select push_entry(pg_temp.entry('88888888-0000-0000-0000-0000000000a2', :'hers')
  || jsonb_build_object('revision', 2, 'deleted_at', now()));
select pg_temp.check((select value = 0 and note is null from entries where id = '88888888-0000-0000-0000-0000000000a2'),
  'a deleted entry is erased');
select push_track(pg_temp.track('88888888-0000-0000-0000-000000000009', 'Short lived', 1));
select push_entry(pg_temp.entry('88888888-0000-0000-0000-0000000000a3', '88888888-0000-0000-0000-000000000009'));
select push_track(pg_temp.track('88888888-0000-0000-0000-000000000009', 'Short lived', 2) || jsonb_build_object('deleted_at', now()));
reset role;
select set_config('request.jwt.claims', '{}', false);
select pg_temp.check((select name = 'Deleted' and description = '' from tracks where id = '88888888-0000-0000-0000-000000000009')
  and (select value = 0 and note is null and deleted_at is not null from entries where id = '88888888-0000-0000-0000-0000000000a3'),
  'a deleted track is erased with its entries');
select pg_temp.check((select count(*) = 1 and bool_and(entry_ids = array['88888888-0000-0000-0000-0000000000a1'::uuid])
  from data_deletions where profile_id = 'del-her'), 'the location points are on the list once');
select finish_deletion(id) from data_deletions where profile_id = 'del-her';
select pg_temp.check((select finished_at is not null and entry_ids = '{}' from data_deletions where profile_id = 'del-her')
  and exists (select 1 from tracks where id = :'hers' and deleted_at is null), 'and can be ticked off');
delete from data_deletions;
select pg_temp.act_as('del-him');

select set_config('test.seen', clock_timestamp()::text, false);

do $$ begin
  begin
    perform delete_account('del-her');
    raise exception 'FAILED: someone deleted another account';
  exception when insufficient_privilege then raise notice 'ok: nobody can delete another account';
  end;
end $$;

do $$ begin
  begin
    perform push_entry(pg_temp.entry('88888888-0000-0000-0000-00000000000a', '88888888-0000-0000-0000-000000000001')
      || jsonb_build_object('revision', 9, 'deleted_at', now()));
    raise exception 'FAILED: someone deleted another person''s entry';
  exception when insufficient_privilege then raise notice 'ok: nobody can delete another person''s entry';
  end;
  perform delete_my_data('{"what": "places"}');
end $$;
reset role;
select pg_temp.check((select town = 'Nairobi' from entry_places where entry_id = '88888888-0000-0000-0000-00000000000a')
  and (select value = 7 from entries where id = '88888888-0000-0000-0000-00000000000a'), 'nor erase it');

-- The removed entry, the suspension and the block must not get in the way, or be lifted.
reset role;
select set_config('request.jwt.claims', '{}', false);
select remove_entry(:'e_hers_in_his');
insert into suspensions (profile_id, reason) values ('del-her', 'test');
insert into blocks (blocker_id, blocked_id) values ('del-him', 'del-her'), ('del-her', 'del-him');

select pg_temp.act_as('del-her');
select delete_my_account();

reset role;
select set_config('request.jwt.claims', '{}', false);
select pg_temp.check(not exists (select 1 from entries where note is not null and (recorded_by = 'del-her' or track_id = :'hers'))
  and not exists (select 1 from tracks where owner_id = 'del-her' and (name <> 'Deleted' or description <> '' or deleted_at is null))
  and not exists (select 1 from entry_places where profile_id = 'del-her' and coalesce(country_code, town) is not null)
  and not exists (select 1 from profiles where id = 'del-her' and (username, display_name, avatar_url) is distinct from (null, null, null)),
  'everything is blank at once');
select pg_temp.check(exists (select 1 from entries where id = :'e_his' and value = 7 and deleted_at is null),
  'other people keep their own entries');
select pg_temp.check(exists (select 1 from entry_takedowns where entry_id = :'e_hers_in_his'), 'what an operator removed stays removed');
select pg_temp.check((select array_agg(blocker_id) from blocks where 'del-her' in (blocker_id, blocked_id)) = array['del-him']
  and is_suspended('del-her'), 'a suspension and others'' blocks stay');

-- Either would hide the track from others already.
delete from suspensions where profile_id = 'del-her';
delete from blocks where blocked_id = 'del-her';
select pg_temp.act_as('del-him');
select pg_temp.check((select count(*) = 1 and bool_and(e->>'deleted_at' is not null and e->>'note' is null)
  from jsonb_array_elements(pull_changes(current_setting('test.seen')::timestamptz)->'entries') e
  where e->>'id' = '88888888-0000-0000-0000-00000000000c'),
  'others are told to drop an entry in their track');
select pg_temp.check(pull_changes(current_setting('test.seen')::timestamptz)->'revoked' ? '88888888-0000-0000-0000-000000000001',
  'others are told to drop the track');

-- A phone of theirs that missed it still has an edit to send.
select pg_temp.act_as('del-her');
select push_track(pg_temp.track(:'hers', 'Hers again', 5));
select pg_temp.check((select name = 'Deleted' and deleted_at is not null from tracks where id = :'hers'),
  'a late edit does not bring a track back');

select push_entry_place(jsonb_build_object('entry_id', :'e_hers', 'country_code', 'KE', 'town', 'Nairobi', 'captured_at', now()));
select pg_temp.check((select coalesce(country_code, town) is null from entry_places where entry_id = :'e_hers'),
  'nor does a late place');
insert into track_invitations (id, track_id, invited_by, invite_code) values (gen_random_uuid(), :'hers', 'del-her', 'lateinvite1');
select report_content(jsonb_build_object('id', gen_random_uuid(), 'user_id', 'del-him', 'reason', 'spam'));
select delete_my_account();
reset role;
select pg_temp.check(exists (select 1 from reports where reporter_id = 'del-her'), 'the daily report limit is not reset');
select pg_temp.act_as('del-her');

-- They come back and start again before the second step.
update profiles set display_name = 'Her again' where id = 'del-her';
select push_track(pg_temp.track('88888888-0000-0000-0000-000000000003', 'New start', 1));

reset role;
select set_config('request.jwt.claims', '{}', false);
select pg_temp.check(open_deletion_count() = 0, 'the second step is not due yet');
update data_deletions set requested_at = requested_at - interval '8 days' where profile_id = 'del-her';
select pg_temp.check(open_deletion_count() = 1, 'the second step is due after a week');
update data_deletions set requested_at = requested_at + interval '8 days' where profile_id = 'del-her';
select finish_deletion(id) from data_deletions where profile_id = 'del-her';
select pg_temp.check(not exists (select 1 from reports where reporter_id = 'del-her'), 'their reports no longer name them');
select pg_temp.check(not exists (select 1 from tracks where id = :'hers')
  and not exists (select 1 from entries where id in (:'e_hers', :'e_his_in_hers', :'e_hers_in_his'))
  and not exists (select 1 from track_members where track_id = :'hers' or (track_id = :'his' and user_id = 'del-her')),
  'the empty rows are gone');
select pg_temp.check(exists (select 1 from tracks where name = 'New start' and deleted_at is null)
  and (select display_name = 'Her again' from profiles where id = 'del-her'), 'a new start is left alone');
select pg_temp.check((select finished_at is not null from data_deletions where profile_id = 'del-her'), 'and it is on record');

select delete_account('del-her'), delete_account('del-him');
select finish_deletion(id) from data_deletions where finished_at is null;
select pg_temp.check(not exists (select 1 from tracks where owner_id in ('del-her', 'del-him')), 'an operator can delete accounts too');
delete from reports where profile_id = 'del-him';
select 'ALL TESTS PASSED' as result;
