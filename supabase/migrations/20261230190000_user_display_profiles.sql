create or replace function public.get_item_display_profiles(
  p_user_ids uuid[]
)
returns table (
  user_id uuid,
  full_name text,
  avatar_path text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    profile.id,
    coalesce(nullif(btrim(profile.full_name), ''), 'FindIT user'),
    profile.avatar_path
  from public.users as profile
  where auth.uid() is not null
    and profile.id = any(coalesce(p_user_ids, array[]::uuid[]))
    and exists (
      select 1
      from public.items as item
      where item.user_id = profile.id
        and item.status = 'active'
    );
$$;

revoke all on function public.get_item_display_profiles(uuid[])
  from public, anon;
grant execute on function public.get_item_display_profiles(uuid[])
  to authenticated;

create or replace function public.get_claim_participant_profiles(
  p_claim_id uuid
)
returns table (
  user_id uuid,
  full_name text,
  avatar_path text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    profile.id,
    coalesce(nullif(btrim(profile.full_name), ''), 'FindIT user'),
    profile.avatar_path
  from public.claims as claim
  join public.items as item on item.id = claim.item_id
  join public.users as profile
    on profile.id in (claim.claimant_id, item.user_id)
  where claim.id = p_claim_id
    and claim.status = 'approved'
    and auth.uid() is not null
    and auth.uid() in (claim.claimant_id, item.user_id);
$$;

revoke all on function public.get_claim_participant_profiles(uuid)
  from public, anon;
grant execute on function public.get_claim_participant_profiles(uuid)
  to authenticated;

notify pgrst, 'reload schema';
