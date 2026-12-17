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
select 'ALL TESTS PASSED' as result;
