create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.users (
    id,
    full_name,
    email,
    phone,
    role,
    created_at
  )
  values (
    new.id,
    coalesce(
      nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''),
      nullif(btrim(new.raw_user_meta_data ->> 'name'), ''),
      nullif(btrim(new.raw_user_meta_data ->> 'user_name'), ''),
      nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
      'FindIT User'
    ),
    coalesce(new.email, new.raw_user_meta_data ->> 'email', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    'student',
    coalesce(new.created_at, now())
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

insert into public.users (
  id,
  full_name,
  email,
  phone,
  role,
  created_at
)
select
  auth_user.id,
  coalesce(
    nullif(btrim(auth_user.raw_user_meta_data ->> 'full_name'), ''),
    nullif(btrim(auth_user.raw_user_meta_data ->> 'name'), ''),
    nullif(btrim(auth_user.raw_user_meta_data ->> 'user_name'), ''),
    nullif(split_part(coalesce(auth_user.email, ''), '@', 1), ''),
    'FindIT User'
  ),
  coalesce(auth_user.email, auth_user.raw_user_meta_data ->> 'email', ''),
  coalesce(auth_user.raw_user_meta_data ->> 'phone', ''),
  'student',
  coalesce(auth_user.created_at, now())
from auth.users as auth_user
on conflict (id) do nothing;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
after insert on auth.users
for each row
execute function public.handle_new_auth_user();
