-- Activities: curated seed, creation, linking and merges.
-- Run with scripts/test_db.sh (throwaway Postgres in Docker).
\set ON_ERROR_STOP on

create or replace function pg_temp.act_as(p_user text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user, 'role', 'authenticated')::text, false);
  execute 'set role authenticated';
end $$;

create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin
  if not coalesce(cond, false) then raise exception 'FAILED: %', msg; end if;
  raise notice 'ok: %', msg;
end $$;

reset role;
insert into profiles (id, username) values ('ann', 'ann'), ('bob', 'bob');

select pg_temp.check((select count(*) from activities where status = 'curated') = 21,
  '21 curated activities seeded');
select pg_temp.check((select aggregations from activities where name = 'Weight')
  = array['last','average','min','max'], 'seed keeps aggregation order');

select pg_temp.act_as('ann');

select pg_temp.check((select (create_activity('Push ups', 'number', 'reps', array['sum'], 'higher')).id)
  = (select id from activities where name = 'Push-ups'),
  'create_activity returns the curated Push-ups on a name_key match');

do $$ begin
  begin
    perform create_activity('Push-ups', 'number', 'km', array['sum'], 'higher');
    raise exception 'FAILED: created Push-ups with a different unit';
  exception when sqlstate '22023' then raise notice 'ok: unit mismatch rejected';
  end;
  begin
    perform create_activity('Mood flag', 'boolean', '', array['sum'], 'higher');
    raise exception 'FAILED: boolean activity accepted sum';
  exception when sqlstate '22023' then raise notice 'ok: aggregation not allowed for value type rejected';
  end;
end $$;

select pg_temp.check(activity_name_key('Ушу тренировки') <> '', 'name key survives non-latin names');

select pg_temp.check((select (a).status = 'community' and (a).created_by = 'ann'
  from (select create_activity('Pushups x', 'number', 'reps', array['sum','min'], 'higher') a) s),
  'new activity is community and owned by creator');

select pg_temp.act_as('bob');
select pg_temp.check((select (create_activity('Pushups x', 'number', 'reps', array['sum'], 'higher')).created_by) is null,
  'create_activity hides another user''s created_by');
select pg_temp.act_as('ann');
select pg_temp.check((select (create_activity('Pushups x', 'number', 'reps', array['sum'], 'higher')).created_by) = 'ann',
  'creator still sees own created_by');

-- Linking through push_track
select push_track(jsonb_build_object('id', 'c0000000-0000-0000-0000-000000000003', 'name', 'My runs',
  'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'average', 'version', 1, 'created_at', now(), 'updated_at', now(),
  'activity_id', (select id from activities where name = 'Running')));
select pg_temp.check((select activity_id from tracks where id = 'c0000000-0000-0000-0000-000000000003')
  = (select id from activities where name = 'Running'), 'track linked to Running');

do $$ begin
  begin
    perform push_track(jsonb_build_object('id', 'c0000000-0000-0000-0000-000000000004', 'name', 'x',
      'value_type', 'number', 'unit', 'mi', 'frequency', 'daily', 'visibility', 'personal',
      'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now(),
      'activity_id', (select id from activities where name = 'Running')));
    raise exception 'FAILED: linked with wrong unit';
  exception when sqlstate '22023' then raise notice 'ok: unit mismatch on link rejected';
  end;
  begin
    perform push_track(jsonb_build_object('id', 'c0000000-0000-0000-0000-000000000004', 'name', 'x',
      'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'personal',
      'aggregation', 'last', 'version', 1, 'created_at', now(), 'updated_at', now(),
      'activity_id', (select id from activities where name = 'Running')));
    raise exception 'FAILED: linked with disallowed aggregation';
  exception when sqlstate '22023' then raise notice 'ok: aggregation mismatch on link rejected';
  end;
end $$;

-- A track on the community activity, to be merged
select push_track(jsonb_build_object('id', 'c0000000-0000-0000-0000-000000000005', 'name', 'Pushups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now(),
  'activity_id', (select id from activities where name = 'Pushups x')));

do $$ begin
  begin
    perform merge_activity((select id from activities where name = 'Pushups x'),
                           (select id from activities where name = 'Push-ups'));
    raise exception 'FAILED: authenticated merged activities';
  exception when insufficient_privilege then raise notice 'ok: authenticated cannot merge';
  end;
end $$;

reset role;
select (select id from activities where name = 'Pushups x') as from_id,
       (select id from activities where name = 'Push-ups') as to_id \gset
set role service_role;
select merge_activity(:'from_id', :'to_id');
reset role;

select pg_temp.check((select activity_id from tracks where id = 'c0000000-0000-0000-0000-000000000005')
  = (select id from activities where name = 'Push-ups'), 'merge repoints tracks');
select pg_temp.check((select version from tracks where id = 'c0000000-0000-0000-0000-000000000005') = 2,
  'merge bumps track version');
select pg_temp.check((select merged_into from activities where name = 'Pushups x')
  = (select id from activities where name = 'Push-ups'), 'merge sets merged_into');

select pg_temp.act_as('ann');
select push_track(jsonb_build_object('id', 'c0000000-0000-0000-0000-000000000006', 'name', 'More pushups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now(),
  'activity_id', (select id from activities where name = 'Pushups x')));
select pg_temp.check((select activity_id from tracks where id = 'c0000000-0000-0000-0000-000000000006')
  = (select id from activities where name = 'Push-ups'), 'push to a merged activity stores the target');

-- Direct table writes cannot bypass activity validation
select pg_temp.act_as('ann');
do $$ begin
  begin
    update tracks set activity_id = (select id from activities where name = 'Running'), unit = 'mi'
    where id = 'c0000000-0000-0000-0000-000000000003';
    raise exception 'FAILED: direct update bypassed the activity shape check';
  exception when sqlstate '22023' then raise notice 'ok: direct update with wrong unit rejected';
  end;
end $$;
update tracks set activity_id = (select id from activities where name = 'Pushups x'), unit = 'reps'
where id = 'c0000000-0000-0000-0000-000000000006';
select pg_temp.check((select activity_id from tracks where id = 'c0000000-0000-0000-0000-000000000006')
  = (select id from activities where name = 'Push-ups'), 'direct update to a merged activity stores the target');

-- created_by is hidden
do $$ begin
  begin
    perform created_by from activities;
    raise exception 'FAILED: created_by readable';
  exception when insufficient_privilege then raise notice 'ok: created_by not readable';
  end;
end $$;
select pg_temp.check((select count(*) from (select id, name from activities) s) >= 22, 'id and name readable');

reset role;
set role anon;
do $$ begin
  begin
    perform id from activities;
    raise exception 'FAILED: anon read activities';
  exception when insufficient_privilege then raise notice 'ok: anon cannot read activities';
  end;
end $$;
select pg_temp.act_as('ann');

reset role;
select pg_temp.check((select aggregations from activities where name = 'Push-ups')
  = array['sum','average','max','min'], 'merge unions aggregations into the target, target order first');

-- ---------------------------------------------------------------------------
-- Entry places: private to the recorder.
reset role;
insert into profiles (id, username) values ('jo', 'jo'), ('ma', 'ma');

select pg_temp.act_as('jo');
select push_track(jsonb_build_object('id', 'd0000000-0000-0000-0000-000000000001', 'name', 'Jo runs',
  'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()));
select push_entry(jsonb_build_object('id', 'd0000000-0000-0000-0000-0000000000e1',
  'track_id', 'd0000000-0000-0000-0000-000000000001', 'value', 5, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));
select pg_temp.act_as('ma');
select follow_track('d0000000-0000-0000-0000-000000000001');

select pg_temp.act_as('jo');
select push_entry_place(jsonb_build_object('entry_id', 'd0000000-0000-0000-0000-0000000000e1',
  'country_code', 'ke', 'town', '  Nairobi ', 'captured_at', now()));
select pg_temp.check((select country_code || '/' || town from entry_places) = 'KE/Nairobi',
  'place stores uppercased country and trimmed town');
select push_entry_place(jsonb_build_object('entry_id', 'd0000000-0000-0000-0000-0000000000e1',
  'country_code', '', 'town', '   ', 'captured_at', now()));
select pg_temp.check((select country_code is null and town is null from entry_places), 'empty place fields become null');
select push_entry_place(jsonb_build_object('entry_id', 'd0000000-0000-0000-0000-0000000000e1',
  'country_code', 'ke', 'town', 'Nairobi', 'captured_at', now()));
select pg_temp.check((select count(*) from entry_places) = 1, 'recorder sees own place, upsert keeps one row');
select pg_temp.check(jsonb_array_length(pull_changes(null)->'entry_places') = 1, 'pull returns own place');

select pg_temp.act_as('ma');
select pg_temp.check((select count(*) from entry_places) = 0, 'track member cannot read others places');
select pg_temp.check(jsonb_array_length(pull_changes(null)->'entry_places') = 0, 'pull hides others places');
select pg_temp.check(jsonb_array_length(pull_changes(null)->'entries') = 1, 'member still pulls the entry');
do $$ begin
  begin
    perform push_entry_place(jsonb_build_object('entry_id', 'd0000000-0000-0000-0000-0000000000e1',
      'country_code', 'UG', 'captured_at', now()));
    raise exception 'FAILED: wrote a place for another recorders entry';
  exception when sqlstate '42501' then raise notice 'ok: foreign entry place rejected';
  end;
  begin
    perform push_entry_place(jsonb_build_object('entry_id', 'd0000000-0000-0000-0000-0000000000ff',
      'country_code', 'UG', 'captured_at', now()));
    raise exception 'FAILED: place for unknown entry accepted';
  exception when sqlstate 'P0002' then raise notice 'ok: unknown entry raises P0002';
  end;
  begin
    insert into entry_places (entry_id, profile_id, captured_at)
    values ('d0000000-0000-0000-0000-0000000000e1', 'ma', now());
    raise exception 'FAILED: direct insert allowed';
  exception when insufficient_privilege then raise notice 'ok: direct insert denied';
  end;
end $$;

select pg_temp.check(jsonb_array_length(pull_changes(null)->'activities') >= 21, 'pull returns activities');
select pg_temp.check(not exists (select 1 from jsonb_array_elements(pull_changes(null)->'activities') a
  where a ? 'created_by'), 'pulled activities carry no created_by');
select pg_temp.check(jsonb_array_length(pull_changes(now() + interval '1 hour')->'activities') = 0,
  'activities honour since');

reset role;
set role anon;
do $$ begin
  begin
    perform 1 from entry_places;
    raise exception 'FAILED: anon read entry_places';
  exception when insufficient_privilege then raise notice 'ok: anon cannot read entry_places';
  end;
end $$;
reset role;

-- Later test files count rows in shared tables; remove this section's data.
delete from entry_places where profile_id in ('jo', 'ma');
delete from entries where track_id = 'd0000000-0000-0000-0000-000000000001';
delete from track_members where track_id = 'd0000000-0000-0000-0000-000000000001';
delete from tracks where id = 'd0000000-0000-0000-0000-000000000001';
delete from profiles where id in ('jo', 'ma');

-- ---------------------------------------------------------------------------
-- Rankings: anonymous, thresholded on other participants, rounded,
-- following merges.
reset role;
insert into profiles (id, username) values
  ('r1', 'r1'), ('r2', 'r2'), ('r3', 'r3'), ('r4', 'r4'), ('r5', 'r5'), ('r6', 'r6');
insert into profiles (id, username)
select 'p' || lpad(i::text, 2, '0'), 'p' || lpad(i::text, 2, '0') from generate_series(1, 25) i;

create or replace function pg_temp.wk(h int) returns timestamptz language sql as $$
  select (date_trunc('week', now() at time zone 'utc') at time zone 'utc') + make_interval(hours => h)
$$;
create or replace function pg_temp.rank_as(p_user text, p_activity text, p_agg text,
  p_period text default 'week') returns jsonb language plpgsql as $$
declare
  r jsonb;
begin
  perform pg_temp.act_as(p_user);
  r := activity_ranking((select id from activities where name = p_activity), p_period,
                        (now() at time zone 'utc')::date, p_agg);
  reset role;
  return r;
end $$;
create or replace function pg_temp.hidden(p_name text, p_n int) returns jsonb language sql as $$
  select jsonb_build_object('name', p_name, 'participants', p_n, 'my_value', null, 'my_rank', null,
                            'top_value', null, 'median', null, 'below_share', null)
$$;

insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation,
                    created_at, updated_at, activity_id, in_rankings)
select v.id::uuid, o, 'Rank track ' || v.id, vt, u, 'daily', 'personal', ag, now(), now(),
       (select id from activities where name = act), inr
from (values
  ('f1000000-0000-0000-0000-000000000001', 'r1', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000002', 'r2', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000003', 'r3', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000004', 'r4', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000005', 'r5', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000006', 'r6', 'number', 'km', 'sum', 'Running', true),
  ('f1000000-0000-0000-0000-000000000007', 'r1', 'number', 'kg', 'last', 'Weight', true),
  ('f1000000-0000-0000-0000-000000000008', 'r1', 'number', 'km', 'sum', 'Running', false),
  ('f1000000-0000-0000-0000-000000000010', 'p01', 'number', 'steps', 'sum', 'Steps', true),
  ('f1000000-0000-0000-0000-000000000011', 'p01', 'duration', '', 'sum', 'Screen time', true))
  as v(id, o, vt, u, ag, act, inr);
insert into tracks (id, owner_id, name, value_type, unit, frequency, visibility, aggregation,
                    created_at, updated_at, deleted_at, activity_id)
values ('f1000000-0000-0000-0000-000000000009', 'r2', 'Deleted runs', 'number', 'km', 'daily',
        'personal', 'sum', now(), now(), now(), (select id from activities where name = 'Running'));

insert into entries (id, track_id, recorded_by, value, recorded_at, created_at, updated_at, deleted_at)
select ('f2000000-0000-0000-0000-0000000000' || e)::uuid,
       ('f1000000-0000-0000-0000-00000000000' || t)::uuid, who, val, rec, now(), now(),
       case when del then now() end
from (values
  -- Running: sums r5 20, r2 16, r4 15, r1 12, r3 8, r6 3; maxes 20, 10, 10, 8, 5, 3
  ('01', 1, 'r1', 10, pg_temp.wk(1), false), ('02', 1, 'r1', 2, pg_temp.wk(2), false),
  ('03', 2, 'r2', 10, pg_temp.wk(1), false), ('04', 2, 'r2', 6, pg_temp.wk(2), false),
  ('05', 3, 'r3', 8, pg_temp.wk(1), false),
  ('06', 4, 'r4', 5, pg_temp.wk(1), false), ('07', 4, 'r4', 5, pg_temp.wk(2), false),
  ('08', 4, 'r4', 5, pg_temp.wk(3), false),
  ('09', 5, 'r5', 20, pg_temp.wk(1), false),
  ('10', 6, 'r6', 3, pg_temp.wk(1), false),
  -- excluded: deleted entry, last week, opted-out track, deleted track
  ('11', 1, 'r1', 100, pg_temp.wk(3), true),
  ('12', 1, 'r1', 50, pg_temp.wk(-24), false),
  ('13', 8, 'r1', 1000, pg_temp.wk(1), false),
  ('14', 9, 'r2', 1000, pg_temp.wk(1), false),
  ('15', 9, 'r1', 1, pg_temp.wk(1), false),
  -- Weight, one shared track: last per person r1 72, r2 60, r3 65, r4 80, r5 90, r6 55
  ('21', 7, 'r1', 70, pg_temp.wk(1), false), ('22', 7, 'r1', 72, pg_temp.wk(2), false),
  ('23', 7, 'r2', 60, pg_temp.wk(1), false), ('24', 7, 'r3', 65, pg_temp.wk(1), false),
  ('25', 7, 'r4', 80, pg_temp.wk(1), false), ('26', 7, 'r5', 90, pg_temp.wk(1), false),
  ('27', 7, 'r6', 55, pg_temp.wk(1), false)
) as v(e, t, who, val, rec, del);

-- 25 people on Steps and Screen time, values 100 * i + 34 (134 .. 2534), no places.
insert into entries (id, track_id, recorded_by, value, recorded_at, created_at, updated_at)
select ('f3000000-0000-0000-0000-0000000000' || lpad(i::text, 2, '0'))::uuid,
       'f1000000-0000-0000-0000-000000000010'::uuid, 'p' || lpad(i::text, 2, '0'), 100 * i + 34,
       pg_temp.wk(1), now(), now()
from generate_series(1, 25) i
union all
select ('f4000000-0000-0000-0000-0000000000' || lpad(i::text, 2, '0'))::uuid,
       'f1000000-0000-0000-0000-000000000011'::uuid, 'p' || lpad(i::text, 2, '0'), 100 * i + 34,
       pg_temp.wk(1), now(), now()
from generate_series(1, 25) i;

-- Places: Nairobi, KE except r6 in Mombasa. r1 has one of each; the later
-- capture (Nairobi) wins the tie. r3's only place is on a Weight entry, so
-- it comes from another activity. r4's third entry has no place. r1's later
-- Mombasa places on a deleted entry (11) and on a deleted track (15) must be
-- ignored; either one counted would make Mombasa win.
insert into entry_places (entry_id, profile_id, country_code, town, captured_at)
select ('f2000000-0000-0000-0000-0000000000' || e)::uuid, who, 'KE', town, pg_temp.wk(h)
from (values ('01', 'r1', 'Mombasa', 1), ('02', 'r1', 'Nairobi', 2), ('03', 'r2', 'Nairobi', 1),
             ('04', 'r2', 'Nairobi', 2), ('24', 'r3', 'Nairobi', 1), ('06', 'r4', 'Nairobi', 1),
             ('07', 'r4', 'Nairobi', 2), ('09', 'r5', 'Nairobi', 1), ('10', 'r6', 'Mombasa', 1),
             ('11', 'r1', 'Mombasa', 3), ('15', 'r1', 'Mombasa', 3))
  as v(e, who, town, h);

select pg_temp.check(round_sig2(1234) = 1200 and round_sig2(13.5) = 14 and round_sig2(0.0347) = 0.035
  and round_sig2(0) = 0 and round_sig2(99.96) = 100 and round_sig2(-1234) = -1200,
  'round_sig2 keeps 2 significant figures');
select pg_temp.check(round_sig2('NaN') is null and round_sig2('Infinity') is null
  and round_sig2('-Infinity') is null, 'round_sig2 returns null for non-finite input');

select pg_temp.act_as('r1');
do $$ begin
  begin
    perform push_entry(jsonb_build_object('id', 'f2000000-0000-0000-0000-000000000090',
      'track_id', 'f1000000-0000-0000-0000-000000000001', 'value', 'NaN', 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: NaN entry accepted';
  exception when check_violation then raise notice 'ok: NaN entry value rejected';
  end;
  begin
    perform push_entry(jsonb_build_object('id', 'f2000000-0000-0000-0000-000000000091',
      'track_id', 'f1000000-0000-0000-0000-000000000001', 'value', 'Infinity', 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: Infinity entry accepted';
  exception when check_violation then raise notice 'ok: Infinity entry value rejected';
  end;
  begin
    perform push_entry(jsonb_build_object('id', 'f2000000-0000-0000-0000-000000000092',
      'track_id', 'f1000000-0000-0000-0000-000000000001', 'value', '-Infinity', 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: -Infinity entry accepted';
  exception when check_violation then raise notice 'ok: -Infinity entry value rejected';
  end;
  begin
    perform push_entry(jsonb_build_object('id', 'f2000000-0000-0000-0000-000000000093',
      'track_id', 'f1000000-0000-0000-0000-000000000001', 'value', 1e13, 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: 1e13 entry accepted';
  exception when check_violation then raise notice 'ok: entry value beyond 1e12 rejected';
  end;
end $$;
reset role;
select pg_temp.act_as('r1');
select pg_temp.check((push_entry(jsonb_build_object('id', 'f2000000-0000-0000-0000-000000000094',
  'track_id', 'f1000000-0000-0000-0000-000000000001', 'value', 1e12, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()))).value = 1e12, 'entry value of 1e12 accepted');
reset role;
delete from entries where id = 'f2000000-0000-0000-0000-000000000094';

select pg_temp.rank_as('r1', 'Running', 'sum') as r \gset
select pg_temp.check((:'r'::jsonb->>'period_start')::timestamptz = pg_temp.wk(0)
  and (:'r'::jsonb->>'period_end')::timestamptz = pg_temp.wk(24 * 7), 'week bounds are UTC Monday to Monday');
select pg_temp.check(:'r'::jsonb->>'aggregation' = 'sum' and :'r'::jsonb->>'better' = 'higher',
  'result carries aggregation and better');
select pg_temp.check((select array_agg(k order by k) from jsonb_object_keys(:'r'::jsonb->'world') k)
  = array['below_share','median','my_rank','my_value','name','participants','top_value'],
  'scope carries exactly the documented fields');
select pg_temp.check(:'r'::jsonb->'world' = '{"name": null, "participants": 6, "my_value": 12,
  "my_rank": 4, "top_value": null, "median": 14, "below_share": 0.35}'::jsonb,
  'world sum, 5 others: exact value and rank, rounded median and share, no top below 20 others');
select pg_temp.check(:'r'::jsonb->'country'->>'name' = 'KE'
  and (:'r'::jsonb->'country'->>'participants')::int = 6
  and (:'r'::jsonb->'country'->>'my_rank')::int = 4, 'country: KE has 6 participants');
select pg_temp.check(:'r'::jsonb->'town' = pg_temp.hidden('Nairobi', 5),
  'town: Nairobi has 5 participants but only 4 others, so it is hidden');
select pg_temp.check(:'r'::jsonb->'town'->>'name' = 'Nairobi',
  'places on a deleted entry and on a deleted track are ignored');
select pg_temp.check(:'r'::jsonb::text not like '%r1%' and :'r'::jsonb::text not like '%r2%',
  'no profile ids leak');

select pg_temp.check((pg_temp.rank_as('r1', 'Running', 'max')->'world'->>'my_rank')::int = 2
  and (pg_temp.rank_as('r2', 'Running', 'max')->'world'->>'my_rank')::int = 2
  and (pg_temp.rank_as('r3', 'Running', 'max')->'world'->>'my_rank')::int = 4
  and (pg_temp.rank_as('r5', 'Running', 'max')->'world'->>'my_rank')::int = 1,
  'world max: competition ranks 1, 2, 2, 4');
select pg_temp.check((pg_temp.rank_as('r1', 'Running', 'average')->'world'->>'my_value')::float = 6,
  'average aggregation');

select pg_temp.check((pg_temp.rank_as('r1', 'Running', 'sum', 'day')->>'period_start')::timestamptz
    = date_trunc('day', now() at time zone 'utc') at time zone 'utc'
  and (pg_temp.rank_as('r1', 'Running', 'sum', 'day')->>'period_end')::timestamptz
    = (date_trunc('day', now() at time zone 'utc') + interval '1 day') at time zone 'utc',
  'day bounds are UTC midnight to midnight');
select pg_temp.check((pg_temp.rank_as('r1', 'Running', 'sum', 'month')->>'period_start')::timestamptz
    = date_trunc('month', now() at time zone 'utc') at time zone 'utc'
  and (pg_temp.rank_as('r1', 'Running', 'sum', 'month')->>'period_end')::timestamptz
    = (date_trunc('month', now() at time zone 'utc') + interval '1 month') at time zone 'utc',
  'month bounds are the UTC calendar month');

select pg_temp.rank_as('r6', 'Running', 'sum') as r6 \gset
select pg_temp.check(:'r6'::jsonb->'town' = pg_temp.hidden('Mombasa', 1),
  'small group: Mombasa shows only name and participants');
select pg_temp.check((:'r6'::jsonb->'country'->>'my_value')::float = 3
  and (:'r6'::jsonb->'country'->>'my_rank')::int = 6, 'r6 still ranked in KE');

-- 24 others: top_value appears, rounded.
select pg_temp.rank_as('p01', 'Steps', 'sum') as s1 \gset
select pg_temp.check(:'s1'::jsonb->'world' = '{"name": null, "participants": 25, "my_value": 134,
  "my_rank": 25, "top_value": 2500, "median": 1300, "below_share": 0}'::jsonb,
  'world with 24 others: top shown, top and median rounded to 2 significant figures');
select pg_temp.check(:'s1'::jsonb->'country' = 'null'::jsonb and :'s1'::jsonb->'town' = 'null'::jsonb,
  'no place for the period: country and town null');
select pg_temp.check(:'s1'::jsonb::text not like '%p0%', 'no generated profile ids leak');
select pg_temp.check((pg_temp.rank_as('p13', 'Steps', 'sum')->'world'->>'my_rank')::int = 13
  and (pg_temp.rank_as('p13', 'Steps', 'sum')->'world'->>'below_share')::float = 0.5,
  'below share rounds 0.48 to 0.5');
select pg_temp.check((pg_temp.rank_as('p01', 'Screen time', 'sum')->'world'->>'my_rank')::int = 1
  and (pg_temp.rank_as('p25', 'Screen time', 'sum')->'world'->>'my_rank')::int = 25
  and (pg_temp.rank_as('p01', 'Screen time', 'sum')->'world'->>'top_value')::float = 130,
  'better lower: smallest value ranks first and is the top');

-- top_value boundary: 20 others shows it, 19 hides it.
update profiles set in_rankings = false where id in ('p22', 'p23', 'p24', 'p25');
select pg_temp.check((pg_temp.rank_as('p01', 'Steps', 'sum')->'world'->>'top_value')::float = 2100,
  '20 others: top shown');
update profiles set in_rankings = false where id = 'p21';
select pg_temp.check(pg_temp.rank_as('p01', 'Steps', 'sum')->'world'->'top_value' = 'null'::jsonb
  and (pg_temp.rank_as('p01', 'Steps', 'sum')->'world'->>'median')::float = 1100,
  '19 others: top hidden, median still shown');
update profiles set in_rankings = true where id ~ '^p2[1-5]$';

do $$ begin
  begin
    perform pg_temp.rank_as('r1', 'Running', 'count');
    raise exception 'FAILED: disallowed aggregation accepted';
  exception when sqlstate '22023' then raise notice 'ok: aggregation not allowed for the activity rejected';
  end;
  begin
    perform pg_temp.rank_as('r1', 'Running', 'sum', 'decade');
    raise exception 'FAILED: unknown period accepted';
  exception when sqlstate '22023' then raise notice 'ok: unknown period rejected';
  end;
  begin
    perform pg_temp.act_as('r1');
    perform activity_ranking((select id from activities where name = 'Running'), 'week',
                             current_date - 400, 'sum');
    raise exception 'FAILED: old anchor accepted';
  exception when sqlstate '22023' then raise notice 'ok: anchor more than a year back rejected';
  end;
  begin
    perform pg_temp.act_as('r1');
    perform activity_person_values((select id from activities where name = 'Running'),
                                   now() - interval '1 day', now(), 'sum');
    raise exception 'FAILED: authenticated called activity_person_values';
  exception when insufficient_privilege then raise notice 'ok: activity_person_values not callable by authenticated';
  end;
  begin
    perform pg_temp.act_as('r1');
    perform period_places(array['r2'], now() - interval '1 day', now());
    raise exception 'FAILED: authenticated called period_places';
  exception when insufficient_privilege then raise notice 'ok: period_places not callable by authenticated';
  end;
  begin
    perform set_config('request.jwt.claims', '{"role": "authenticated"}', false);
    perform activity_ranking((select id from activities where name = 'Running'), 'week',
                             current_date, 'sum');
    raise exception 'FAILED: ranking without a profile';
  exception when insufficient_privilege then raise notice 'ok: ranking needs a profile';
  end;
end $$;
reset role;
set role anon;
do $$ begin
  begin
    perform activity_ranking((select id from activities where name = 'Running'), 'week', current_date, 'sum');
    raise exception 'FAILED: anon called activity_ranking';
  exception when insufficient_privilege then raise notice 'ok: anon cannot rank';
  end;
end $$;
reset role;

update profiles set in_rankings = false where id = 'r2';
select pg_temp.check(pg_temp.rank_as('r1', 'Running', 'sum')->'world' = pg_temp.hidden(null, 5),
  'switch off: r2 opted out leaves 5 participants, 4 others for r1, so hidden');
select pg_temp.check(pg_temp.rank_as('r2', 'Running', 'sum')->'world' = '{"name": null,
  "participants": 5, "my_value": null, "my_rank": null, "top_value": null, "median": 12,
  "below_share": null}'::jsonb,
  'opted-out caller has no value but sees figures for 5 others');
update profiles set in_rankings = true where id = 'r2';

select pg_temp.rank_as('r1', 'Weight', 'last') as w \gset
select pg_temp.check(:'w'::jsonb->>'better' = 'none'
  and :'w'::jsonb->'world' = '{"name": null, "participants": 6, "my_value": 72, "my_rank": null,
  "top_value": null, "median": 69, "below_share": 0.5}'::jsonb,
  'better none: last value, null rank and top, median and below share shown');
select pg_temp.check((:'w'::jsonb->'country'->>'participants')::int = 6
  and :'w'::jsonb->'town' = pg_temp.hidden('Nairobi', 5),
  'place for the period comes from entries on any activity');

select pg_temp.rank_as('r1', 'Swimming', 'sum') as sw \gset
select pg_temp.check(:'sw'::jsonb->'world' = pg_temp.hidden(null, 0)
  and :'sw'::jsonb->'country' = pg_temp.hidden('KE', 0)
  and :'sw'::jsonb->'town' = pg_temp.hidden('Nairobi', 0),
  'empty activity: 0 participants, everything else null');

-- Membership follows merges, on both the requested and the track side.
select pg_temp.act_as('r3');
select create_activity('Jog rank', 'number', 'km', array['sum'], 'higher');
reset role;
select (select id from activities where name = 'Jog rank') as jog_id,
       (select id from activities where name = 'Running') as run_id \gset
set role service_role;
select merge_activity(:'jog_id', :'run_id');
reset role;
alter table tracks disable trigger tracks_activity_guard;
update tracks set activity_id = :'jog_id' where id = 'f1000000-0000-0000-0000-000000000003';
alter table tracks enable trigger tracks_activity_guard;
select pg_temp.check((pg_temp.rank_as('r3', 'Running', 'sum')->'world'->>'participants')::int = 6
  and (pg_temp.rank_as('r3', 'Running', 'sum')->'world'->>'my_value')::float = 8,
  'a track still on a merged activity counts for the target');
select pg_temp.check((pg_temp.rank_as('r1', 'Jog rank', 'sum')->'world'->>'participants')::int = 6,
  'ranking a merged activity ranks its target');

-- Later test files count rows in shared tables; remove this section's data.
delete from entry_places where profile_id in ('r1', 'r2', 'r3', 'r4', 'r5', 'r6');
delete from entries where track_id::text like 'f1000000-%';
delete from track_members where track_id::text like 'f1000000-%';
delete from tracks where id::text like 'f1000000-%';
delete from activities where name = 'Jog rank';
delete from profiles where id in ('r1', 'r2', 'r3', 'r4', 'r5', 'r6') or id ~ '^p[0-9]{2}$';

select 'ALL TESTS PASSED' as result;
