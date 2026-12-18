-- Deleting data for good: one entry or track, a chosen part (delete_my_data),
-- or the whole account (delete_my_account, or delete_account by an operator for
-- someone who wrote in: docs/store/operator-deletion.md).
--
-- It takes two steps, because other phones hold copies. The first erases the
-- contents at once and leaves empty rows marked deleted, which is how those
-- phones learn to drop theirs. The second, after a week, removes an account's
-- empty rows and follows the removal of the location points, which are in
-- another service: scripts/finish_deletions.sh.

create table public.data_deletions (
  id uuid primary key default gen_random_uuid(),
  profile_id text not null,
  -- The entries whose location points must go; null for the whole account.
  entry_ids uuid[],
  requested_at timestamptz not null default now(),
  finished_at timestamptz
);
create index data_deletions_profile_idx on public.data_deletions (profile_id);
alter table public.data_deletions enable row level security;

create or replace function public.erase_places(p_entries uuid[]) returns void
language sql security definer set search_path = public, pg_temp as $$
  -- Emptied, not removed, so the person's other phones drop them too.
  update entry_places set country_code = null, town = null, captured_at = now()
  where entry_id = any (p_entries) and (country_code, town) is distinct from (null, null);
$$;

create or replace function public.erase_entries(p_entries uuid[]) returns void
language sql security definer set search_path = public, pg_temp as $$
  select erase_places(p_entries);
  -- An edit still waiting on a phone must not win, so the revision jumps.
  update entries set value = 0, note = null, updated_at = now(), deleted_at = coalesce(deleted_at, now()),
         revision = least(revision::bigint + 1000000, 2147483647)::integer
  where id = any (p_entries);
$$;

-- An entry an operator removed may still be erased, but nothing else.
create or replace function public.entries_takedown_guard() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if current_profile_id() is not null
     and not (new.deleted_at is not null and new.value = 0 and new.note is null)
     and exists (select 1 from entry_takedowns where entry_id = new.id) then
    raise exception 'this entry was removed' using errcode = '42501';
  end if;
  return new;
end $$;

-- A phone can send a place after its entry was deleted elsewhere.
create or replace function public.entry_places_erase_deleted() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if exists (select 1 from entries e join tracks t on t.id = e.track_id
             where e.id = new.entry_id and (e.deleted_at is not null or t.deleted_at is not null)) then
    new.country_code := null;
    new.town := null;
  end if;
  return new;
end $$;
create trigger entry_places_erase_deleted before insert or update on public.entry_places
  for each row execute function public.entry_places_erase_deleted();

-- Deleting an entry or a track in the app erases it, and does not only hide it.
-- What an operator removes is left to its author.
create or replace function public.entries_erase_deleted() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.deleted_at is not null and new.recorded_by = current_profile_id() then
    new.value := 0;
    new.note := null;
    -- On insert the id may be someone else's entry, which is refused later.
    if tg_op = 'UPDATE' and old.recorded_by = new.recorded_by then
      perform erase_places(array[new.id]);
    end if;
  end if;
  return new;
end $$;
create trigger entries_erase_deleted before insert or update on public.entries
  for each row execute function public.entries_erase_deleted();

create or replace function public.tracks_erase_deleted() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.deleted_at is not null and new.owner_id = current_profile_id() then
    new.name := 'Deleted';
    new.description := '';
    if tg_op = 'UPDATE' and old.owner_id = new.owner_id and old.deleted_at is null then
      perform erase_entries(array(select id from entries where track_id = new.id));
    end if;
  end if;
  return new;
end $$;
create trigger tracks_erase_deleted before insert or update on public.tracks
  for each row execute function public.tracks_erase_deleted();

-- Erases part of the caller's data: what ('entries', or 'places' to keep the
-- entries), track_id, recorded_from and recorded_to (exclusive); the last three
-- are optional. Returns how many entries it changed.
create or replace function public.delete_my_data(p jsonb) returns integer
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  me text := current_profile_id();
  what text := p->>'what';
  ids uuid[];
  changed integer;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  if what is null or what not in ('entries', 'places') then
    raise exception 'choose entries or places' using errcode = '22023';
  end if;

  select coalesce(array_agg(e.id), '{}'), count(*) filter (where e.deleted_at is null
           and (what = 'entries' or coalesce(ep.country_code, ep.town) is not null))
  into ids, changed
  from entries e left join entry_places ep on ep.entry_id = e.id
  where e.recorded_by = me
    and (p->>'track_id' is null or e.track_id = (p->>'track_id')::uuid)
    and (p->>'recorded_from' is null or e.recorded_at >= (p->>'recorded_from')::timestamptz)
    and (p->>'recorded_to' is null or e.recorded_at < (p->>'recorded_to')::timestamptz);
  if ids = '{}' then
    return 0;
  end if;

  if what = 'entries' then
    perform erase_entries(ids);
  else
    perform erase_places(ids);
  end if;
  -- Any of these may have a location point, even without a place.
  delete from data_deletions where profile_id = me and finished_at is null and entry_ids <@ ids;
  insert into data_deletions (profile_id, entry_ids) values (me, ids);
  return changed;
end $$;

create or replace function public.delete_account(p_profile text) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  owned uuid[] := array(select id from tracks where owner_id = p_profile);
begin
  if p_profile is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;

  perform erase_entries(array(select id from entries where recorded_by = p_profile or track_id = any (owned)));
  update entries set recorded_at = now() where recorded_by = p_profile or track_id = any (owned);
  update tracks set name = 'Deleted', description = '', unit = '', activity_id = null, in_rankings = false,
         updated_at = now(), deleted_at = now(),
         version = least(version::bigint + 1000000, 2147483647)::integer
  where id = any (owned);
  update track_members set deleted_at = now()
  where user_id = p_profile and not track_id = any (owned) and deleted_at is null;
  delete from track_invitations where invited_by = p_profile or track_id = any (owned);
  update activities set created_by = null where created_by = p_profile;
  update profiles set username = null, display_name = null, avatar_url = null, in_rankings = false
  where id = p_profile;

  -- What others decided about this person stays: deleting an account must not
  -- lift a suspension or someone else's block.
  delete from blocks where blocker_id = p_profile;
  -- The last day's reports count towards a limit; finish_deletion does them.
  update reports set reporter_id = 'deleted'
  where reporter_id = p_profile and created_at < now() - interval '1 day';

  delete from data_deletions where profile_id = p_profile and finished_at is null;
  insert into data_deletions (profile_id) values (p_profile);
end $$;

create or replace function public.delete_my_account() returns void
language sql security definer set search_path = public, pg_temp as $$
  select delete_account(current_profile_id());
$$;

-- The second step, once the location points are gone. Anything the person made
-- since, having come back, is newer than the request and stays.
create or replace function public.finish_deletion(p_id uuid) returns void
language plpgsql security definer set search_path = public, pg_temp as $$
declare
  r data_deletions;
  gone uuid[];
  erased uuid[];
begin
  select * into r from data_deletions where id = p_id;
  if not found then
    raise exception 'no such request' using errcode = 'P0002';
  end if;

  if r.entry_ids is not null then
    perform erase_places(r.entry_ids); -- sent late by another phone
  else
    gone := array(select id from tracks where owner_id = r.profile_id and deleted_at <= r.requested_at);
    erased := array(select id from entries where track_id = any (gone)
      or (recorded_by = r.profile_id and deleted_at <= r.requested_at));
    delete from entry_places where entry_id = any (erased);
    delete from entry_takedowns where entry_id = any (erased);
    delete from entries where id = any (erased);
    delete from track_takedowns where track_id = any (gone);
    delete from track_invitations where track_id = any (gone);
    update reports set reporter_id = 'deleted'
    where reporter_id = r.profile_id and created_at <= r.requested_at;
    delete from track_members where track_id = any (gone)
      or (user_id = r.profile_id and deleted_at <= r.requested_at);
    delete from tracks where id = any (gone);
    begin
      delete from profiles where id = r.profile_id and username is null and display_name is null;
    exception when foreign_key_violation then
      null; -- a suspension, someone's block or new tracks still need the id
    end;
  end if;
  -- The record that it was done does not need to say what it was.
  update data_deletions set finished_at = now(), entry_ids = case when entry_ids is not null then '{}'::uuid[] end
  where id = p_id;
end $$;

-- For the alert DaymarkDeletionsWaiting: requests whose second step is due.
create or replace function public.open_deletion_count() returns bigint
language sql stable security definer set search_path = public, pg_temp as $$
  select count(*) from data_deletions
  where finished_at is null and requested_at < now() - interval '7 days'
$$;

revoke execute on function public.erase_places(uuid[]), public.erase_entries(uuid[]),
  public.entries_erase_deleted(), public.entry_places_erase_deleted(), public.tracks_erase_deleted(), public.delete_my_data(jsonb),
  public.delete_account(text), public.delete_my_account(),
  public.finish_deletion(uuid), public.open_deletion_count() from public;
grant execute on function public.delete_my_account(), public.delete_my_data(jsonb) to daymark_client;
grant execute on function public.open_deletion_count() to pg_monitor;
