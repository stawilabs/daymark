-- Making a track personal ends everyone's access for good: sharing it again
-- starts with nobody, and links made before stop working. Leaving public for
-- shared still drops only the people who followed it without an invitation.
create or replace function public.drop_public_followers() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if new.visibility = 'personal' and old.visibility <> 'personal' then
    update track_members set deleted_at = now()
    where track_id = new.id and role <> 'owner' and deleted_at is null;
    update track_invitations set revoked_at = now()
    where track_id = new.id and revoked_at is null;
  elsif old.visibility = 'public' and new.visibility <> 'public' then
    update track_members set deleted_at = now()
    where track_id = new.id and joined_via = 'follow' and deleted_at is null;
  end if;
  return null;
end $$;

-- Tracks that were made personal before this migration.
update public.track_members m set deleted_at = now()
from public.tracks t
where t.id = m.track_id and t.visibility = 'personal'
  and m.role <> 'owner' and m.deleted_at is null;
update public.track_invitations i set revoked_at = now()
from public.tracks t
where t.id = i.track_id and t.visibility = 'personal' and i.revoked_at is null;
