-- What a share link invites the caller to, so they can accept or not.
-- Refuses the same links as redeem_invitation, and says no more than the
-- track's name, its owner and what the caller would be able to do.
create or replace function public.preview_invitation(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public, pg_temp as $$
declare
  me text := current_profile_id();
  inv track_invitations;
  trk tracks;
  own profiles;
begin
  if me is null then
    raise exception 'not authenticated' using errcode = '42501';
  end if;
  select * into inv from track_invitations where invite_code = p_code;
  if not found or inv.revoked_at is not null
     or (inv.expires_at is not null and inv.expires_at < now()) then
    raise exception 'invitation is invalid or has expired' using errcode = 'P0002';
  end if;
  select * into trk from tracks where id = inv.track_id;
  if trk.deleted_at is not null or trk.visibility = 'personal' then
    raise exception 'this track is no longer shared' using errcode = 'P0002';
  end if;
  if trk.owner_id <> me
     and (blocked_between(trk.owner_id, me) or not track_allowed(trk.id, trk.owner_id)) then
    raise exception 'this track is not available' using errcode = '42501';
  end if;
  select * into own from profiles where id = trk.owner_id;
  return jsonb_build_object(
    'track_id', trk.id,
    'track_name', trk.name,
    'owner_id', trk.owner_id,
    'owner_name', coalesce(nullif(own.display_name, ''), own.username, ''),
    'owner_avatar_url', coalesce(own.avatar_url, ''),
    'role', inv.role,
    -- Nothing left to accept.
    'joined', exists (
      select 1 from track_members m
      where m.track_id = trk.id and m.user_id = me and m.deleted_at is null
        and (m.role <> 'follower' or (inv.role = 'follower' and m.joined_via <> 'follow'))));
end $$;

revoke execute on function public.preview_invitation(text) from public;
grant execute on function public.preview_invitation(text) to daymark_client;
