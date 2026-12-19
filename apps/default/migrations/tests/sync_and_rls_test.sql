-- Exercises the migration's access rules and sync RPCs as real users.
-- Run with scripts/test_backend_db.sh (throwaway Postgres in Docker).
\set ON_ERROR_STOP on

create or replace function pg_temp.act_as(p_user text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_user)::text, false);
  execute 'set role daymark_client';
end $$;

create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin
  if not coalesce(cond, false) then raise exception 'FAILED: %', msg; end if;
  raise notice 'ok: %', msg;
end $$;

-- Profiles (each user writes their own row)
select pg_temp.act_as('peter');
insert into profiles (id, username, display_name) values ('peter', 'peter', 'Peter');
select pg_temp.act_as('john');
insert into profiles (id, username, display_name) values ('john', 'john', 'John');
select pg_temp.act_as('mary');
insert into profiles (id, username, display_name) values ('mary', 'mary', 'Mary');

do $$ begin
  begin
    insert into profiles (id, username) values ('mallory', 'x');
    raise exception 'FAILED: inserted a profile for someone else';
  exception when insufficient_privilege then raise notice 'ok: cannot create profile for another user';
  end;
end $$;

-- John owns a public running track and a personal blood pressure track
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '11111111-1111-1111-1111-111111111111', 'name', 'Running',
  'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()));
select push_track(jsonb_build_object('id', '22222222-2222-2222-2222-222222222222', 'name', 'Blood pressure',
  'value_type', 'number', 'unit', 'mmHg', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'average', 'version', 1, 'created_at', now(), 'updated_at', now()));

select pg_temp.check((select role from track_members
  where track_id = '11111111-1111-1111-1111-111111111111' and user_id = 'john') = 'owner',
  'owner membership created with the track');

-- Idempotent retry of the same entry
select push_entry(jsonb_build_object('id', 'aaaaaaaa-0000-0000-0000-000000000001',
  'track_id', '11111111-1111-1111-1111-111111111111', 'value', 5.2, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));
select push_entry(jsonb_build_object('id', 'aaaaaaaa-0000-0000-0000-000000000001',
  'track_id', '11111111-1111-1111-1111-111111111111', 'value', 5.2, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((select count(*) from entries) = 1, 'retried entry push is idempotent');

-- A stale revision never overwrites a newer one
select push_entry(jsonb_build_object('id', 'aaaaaaaa-0000-0000-0000-000000000001',
  'track_id', '11111111-1111-1111-1111-111111111111', 'value', 6.0, 'recorded_at', now(),
  'revision', 3, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((select (push_entry(jsonb_build_object('id', 'aaaaaaaa-0000-0000-0000-000000000001',
  'track_id', '11111111-1111-1111-1111-111111111111', 'value', 1.0, 'recorded_at', now(),
  'revision', 2, 'created_at', now(), 'updated_at', now()))).value) = 6.0,
  'stale revision is ignored and the server copy is returned');

select push_entry(jsonb_build_object('id', 'bbbbbbbb-0000-0000-0000-000000000001',
  'track_id', '22222222-2222-2222-2222-222222222222', 'value', 120, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));

-- A stale track version never overwrites a newer configuration
select push_track(jsonb_build_object('id', '11111111-1111-1111-1111-111111111111', 'name', 'Running v2',
  'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 2, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((push_track(jsonb_build_object('id', '11111111-1111-1111-1111-111111111111', 'name', 'Stale',
  'value_type', 'number', 'unit', 'km', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()))).name = 'Running v2',
  'stale track version is ignored');

-- Peter: sees public, not personal
select pg_temp.act_as('peter');
select pg_temp.check((select count(*) from tracks) = 1, 'stranger sees only the public track');
select pg_temp.check((select count(*) from entries) = 1, 'stranger sees only public entries');
select pg_temp.check((select count(*) from discover_tracks(null, 10)) = 1, 'discovery lists public tracks only');

-- Peter cannot write into John's track or edit John's track
do $$ begin
  begin
    perform push_entry(jsonb_build_object('id', 'cccccccc-0000-0000-0000-000000000001',
      'track_id', '11111111-1111-1111-1111-111111111111', 'value', 99, 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: follower wrote an entry';
  exception when insufficient_privilege then raise notice 'ok: non-contributor cannot record entries';
  end;
end $$;
update tracks set name = 'hijacked' where id = '11111111-1111-1111-1111-111111111111';
select pg_temp.act_as('john');
select pg_temp.check((select name from tracks where id = '11111111-1111-1111-1111-111111111111') = 'Running v2',
  'non-owner cannot edit a track');

-- Peter follows the public track and pulls its full history
select pg_temp.act_as('peter');
select follow_track('11111111-1111-1111-1111-111111111111');
select follow_track('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) from track_members where user_id = 'peter') = 1, 'follow is idempotent');
select pg_temp.check(jsonb_array_length((pull_changes(null))->'entries') = 1, 'first pull returns followed history');
select pg_temp.check(jsonb_array_length((pull_changes(null))->'tracks') = 1, 'first pull returns followed track');
select pg_temp.check(jsonb_array_length((pull_changes(clock_timestamp()))->'entries') = 0, 'pull from now is empty');

-- Peter cannot promote himself
do $$ begin
  begin
    update track_members set role = 'contributor' where user_id = 'peter';
    raise exception 'FAILED: follower promoted himself';
  exception when insufficient_privilege then raise notice 'ok: follower cannot change own role';
  end;
end $$;

-- Following a personal track is refused
do $$ begin
  begin
    perform follow_track('22222222-2222-2222-2222-222222222222');
    raise exception 'FAILED: followed a personal track';
  exception when insufficient_privilege then raise notice 'ok: cannot follow a personal track';
  end;
end $$;

-- Shared track + invitation link with contributor role (collaborative tracking)
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '33333333-3333-3333-3333-333333333333', 'name', 'Group push-ups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'shared',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()));
insert into track_invitations (id, track_id, invited_by, invite_code, role)
values ('dddddddd-0000-0000-0000-000000000001', '33333333-3333-3333-3333-333333333333', 'john', 'JOINPUSHUPS1', 'contributor');

select pg_temp.act_as('mary');
select set_config('test.before_join', clock_timestamp()::text, false);
select pg_temp.check((select count(*) from tracks where id = '33333333-3333-3333-3333-333333333333') = 0,
  'shared track hidden before joining');
select pg_temp.check((select count(*) from track_invitations) = 0, 'invitations are visible to owners only');
select redeem_invitation('JOINPUSHUPS1');
select pg_temp.check((select count(*) from tracks where id = '33333333-3333-3333-3333-333333333333') = 1,
  'shared track visible after redeeming the link');
select push_entry(jsonb_build_object('id', 'eeeeeeee-0000-0000-0000-000000000001',
  'track_id', '33333333-3333-3333-3333-333333333333', 'value', 30, 'recorded_at', now(),
  'revision', 1, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((select recorded_by from entries where id = 'eeeeeeee-0000-0000-0000-000000000001') = 'mary',
  'contributor records entries under her own id');

-- recorded_by is taken from the token, never from the payload
select push_entry(jsonb_build_object('id', 'eeeeeeee-0000-0000-0000-000000000002',
  'track_id', '33333333-3333-3333-3333-333333333333', 'recorded_by', 'john', 'value', 1,
  'recorded_at', now(), 'revision', 1, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((select recorded_by from entries where id = 'eeeeeeee-0000-0000-0000-000000000002') = 'mary',
  'cannot record on behalf of someone else');

-- Bad codes are rejected
do $$ begin
  begin
    perform redeem_invitation('NOPE12345');
    raise exception 'FAILED: redeemed a bad code';
  exception when no_data_found then raise notice 'ok: unknown code rejected';
  end;
end $$;

-- John learns who joined, including their profile
select pg_temp.act_as('john');
select pg_temp.check(
  (select bool_or(p->>'id' = 'mary') from jsonb_array_elements(
     (pull_changes(current_setting('test.before_join')::timestamptz))->'profiles') p),
  'a new member arrives with their profile');

-- Owner turns the shared track personal: Mary loses access and is told
select pg_temp.act_as('mary');
select set_config('test.before', clock_timestamp()::text, false);
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '33333333-3333-3333-3333-333333333333', 'name', 'Group push-ups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'sum', 'version', 2, 'created_at', now(), 'updated_at', now()));
select pg_temp.act_as('mary');
select pg_temp.check((select count(*) from entries where track_id = '33333333-3333-3333-3333-333333333333') = 0,
  'unshared track entries are hidden from former members');
select pg_temp.check((pull_changes(current_setting('test.before')::timestamptz))->'revoked'
  ? '33333333-3333-3333-3333-333333333333', 'pull reports the revoked track');
do $$ begin
  begin
    perform push_entry(jsonb_build_object('id', 'eeeeeeee-0000-0000-0000-000000000003',
      'track_id', '33333333-3333-3333-3333-333333333333', 'value', 5, 'recorded_at', now(),
      'revision', 1, 'created_at', now(), 'updated_at', now()));
    raise exception 'FAILED: wrote to an unshared track';
  exception when insufficient_privilege then raise notice 'ok: former contributor cannot write';
  end;
end $$;

-- Sharing it again starts with nobody: no old member, no old link
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '33333333-3333-3333-3333-333333333333', 'name', 'Group push-ups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'shared',
  'aggregation', 'sum', 'version', 3, 'created_at', now(), 'updated_at', now()));
select pg_temp.check((select count(*) from track_members where track_id = '33333333-3333-3333-3333-333333333333'
  and deleted_at is null) = 1, 'only the owner is left on a track that was personal');
select pg_temp.act_as('mary');
select pg_temp.check((select count(*) from tracks where id = '33333333-3333-3333-3333-333333333333') = 0,
  'sharing again does not bring former members back');
do $$ begin
  begin
    perform redeem_invitation('JOINPUSHUPS1');
    raise exception 'FAILED: an old link worked after the track was personal';
  exception when no_data_found then raise notice 'ok: links made before are revoked';
  end;
end $$;
select pg_temp.act_as('john');
insert into track_invitations (id, track_id, invited_by, invite_code, role)
values ('dddddddd-0000-0000-0000-000000000003', '33333333-3333-3333-3333-333333333333', 'john', 'JOINAGAIN001', 'follower');
select pg_temp.act_as('mary');
select redeem_invitation('JOINAGAIN001');
select pg_temp.check((select count(*) from entries where track_id = '33333333-3333-3333-3333-333333333333') > 0,
  'a new link lets a former member back in');
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '33333333-3333-3333-3333-333333333333', 'name', 'Group push-ups',
  'value_type', 'number', 'unit', 'reps', 'frequency', 'daily', 'visibility', 'personal',
  'aggregation', 'sum', 'version', 4, 'created_at', now(), 'updated_at', now()));

-- Peter unfollows (tombstone) and pull reports it
select pg_temp.act_as('peter');
select set_config('test.before', clock_timestamp()::text, false);
update track_members set deleted_at = now() where user_id = 'peter';
select pg_temp.check((pull_changes(current_setting('test.before')::timestamptz))->'revoked'
  ? '11111111-1111-1111-1111-111111111111', 'unfollow is reported as revoked');

-- ---------------------------------------------------------------------------
-- Membership restores and visibility changes

-- A public track Peter follows, and Mary joins by invitation
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '44444444-4444-4444-4444-444444444444', 'name', 'Steps',
  'value_type', 'number', 'unit', 'steps', 'frequency', 'daily', 'visibility', 'public',
  'aggregation', 'sum', 'version', 1, 'created_at', now(), 'updated_at', now()));
insert into track_invitations (id, track_id, invited_by, invite_code, role)
values ('dddddddd-0000-0000-0000-000000000002', '44444444-4444-4444-4444-444444444444', 'john', 'JOINSTEPS001', 'contributor');

select pg_temp.act_as('peter');
select follow_track('44444444-4444-4444-4444-444444444444');
select pg_temp.act_as('mary');
select follow_track('44444444-4444-4444-4444-444444444444');
select redeem_invitation('JOINSTEPS001');
select pg_temp.check((select role from track_members where track_id = '44444444-4444-4444-4444-444444444444'
  and user_id = 'mary') = 'contributor', 'an invitation promotes a follower to contributor');

-- Owner turns the public track shared: public followers lose access, invited members keep it
select pg_temp.act_as('peter');
select set_config('test.before', clock_timestamp()::text, false);
select pg_temp.act_as('john');
select push_track(jsonb_build_object('id', '44444444-4444-4444-4444-444444444444', 'name', 'Steps',
  'value_type', 'number', 'unit', 'steps', 'frequency', 'daily', 'visibility', 'shared',
  'aggregation', 'sum', 'version', 2, 'created_at', now(), 'updated_at', now()));
select pg_temp.act_as('peter');
select pg_temp.check((select count(*) from tracks where id = '44444444-4444-4444-4444-444444444444') = 0,
  'public followers lose access when a track becomes shared');
select pg_temp.check((pull_changes(current_setting('test.before')::timestamptz))->'revoked'
  ? '44444444-4444-4444-4444-444444444444', 'pull reports the track as revoked to public followers');
select pg_temp.act_as('mary');
select pg_temp.check((select count(*) from tracks where id = '44444444-4444-4444-4444-444444444444') = 1,
  'invited members keep access when a track becomes shared');

-- A dropped public follower cannot restore themselves
select pg_temp.act_as('peter');
do $$ begin
  begin
    perform follow_track('44444444-4444-4444-4444-444444444444');
    raise exception 'FAILED: re-followed a shared track';
  exception when insufficient_privilege then raise notice 'ok: cannot re-follow a track that is no longer public';
  end;
end $$;
do $$ begin
  begin
    update track_members set deleted_at = null
    where track_id = '44444444-4444-4444-4444-444444444444' and user_id = 'peter';
    if exists (select 1 from track_members where track_id = '44444444-4444-4444-4444-444444444444'
               and user_id = 'peter' and deleted_at is null) then
      raise exception 'FAILED: dropped follower restored their membership';
    end if;
    raise notice 'ok: dropped follower cannot restore their membership (row not visible)';
  exception when insufficient_privilege then raise notice 'ok: dropped follower cannot restore their membership';
  end;
end $$;

-- The owner removes Mary; she cannot put herself back
select pg_temp.act_as('john');
update track_members set deleted_at = now()
where track_id = '44444444-4444-4444-4444-444444444444' and user_id = 'mary';
select pg_temp.act_as('mary');
do $$ begin
  begin
    update track_members set deleted_at = null
    where track_id = '44444444-4444-4444-4444-444444444444' and user_id = 'mary';
    raise exception 'FAILED: removed member restored herself';
  exception when insufficient_privilege then raise notice 'ok: removed member cannot restore herself';
  end;
end $$;
do $$ begin
  begin
    perform follow_track('44444444-4444-4444-4444-444444444444');
    raise exception 'FAILED: removed member rejoined a shared track with follow_track';
  exception when insufficient_privilege then raise notice 'ok: removed member cannot rejoin with follow_track';
  end;
end $$;
select pg_temp.check((select count(*) from tracks where id = '44444444-4444-4444-4444-444444444444') = 0,
  'removed member has no access');

-- Leaving and re-following a public track still works, as a follower
select pg_temp.act_as('mary');
select follow_track('11111111-1111-1111-1111-111111111111');
update track_members set deleted_at = now()
where track_id = '11111111-1111-1111-1111-111111111111' and user_id = 'mary';
select follow_track('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select deleted_at is null and role = 'follower' from track_members
  where track_id = '11111111-1111-1111-1111-111111111111' and user_id = 'mary'),
  'a public track can be re-followed after leaving');

-- A follow that races the switch to shared can leave an active follow-only
-- membership behind; it must not grant access to a non-public track.
reset role;
select set_config('request.jwt.claims', '{}', false);
update track_members set deleted_at = null
where track_id = '44444444-4444-4444-4444-444444444444' and user_id = 'peter';
select pg_temp.act_as('peter');
select pg_temp.check((select count(*) from tracks where id = '44444444-4444-4444-4444-444444444444') = 0,
  'a follow-only membership grants nothing on a non-public track');
select pg_temp.check((pull_changes(null))->'revoked' ? '44444444-4444-4444-4444-444444444444',
  'pull reports a follow-only membership on a non-public track as revoked');

reset role;
select 'ALL TESTS PASSED' as result;
