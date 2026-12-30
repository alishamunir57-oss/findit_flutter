alter table public.notifications
  add column if not exists claim_id uuid
  references public.claims(id) on delete set null;

create table if not exists public.claim_messages (
  id uuid primary key default gen_random_uuid(),
  claim_id uuid not null references public.claims(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 4000),
  created_at timestamptz not null default now()
);

create index if not exists claim_messages_claim_id_created_at_idx
  on public.claim_messages (claim_id, created_at);

alter table public.claim_messages enable row level security;

revoke all on table public.claim_messages from anon, authenticated;
grant select, insert on table public.claim_messages to authenticated;

create or replace function public.is_approved_claim_participant(
  p_claim_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null
    and exists (
      select 1
      from public.claims as c
      join public.items as i on i.id = c.item_id
      where c.id = p_claim_id
        and c.status = 'approved'
        and auth.uid() in (c.claimant_id, i.user_id)
    );
$$;

revoke all on function public.is_approved_claim_participant(uuid)
  from public, anon;
grant execute on function public.is_approved_claim_participant(uuid)
  to authenticated;

drop policy if exists "Approved claim participants can read messages"
  on public.claim_messages;
create policy "Approved claim participants can read messages"
  on public.claim_messages
  for select
  to authenticated
  using (public.is_approved_claim_participant(claim_id));

drop policy if exists "Approved claim participants can send messages"
  on public.claim_messages;
create policy "Approved claim participants can send messages"
  on public.claim_messages
  for insert
  to authenticated
  with check (
    sender_id = auth.uid()
    and public.is_approved_claim_participant(claim_id)
  );

create or replace function public.get_approved_claim_for_item(
  p_item_id uuid
)
returns table (claim_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id
  from public.claims as c
  join public.items as i on i.id = c.item_id
  where i.id = p_item_id
    and c.status = 'approved'
    and auth.uid() is not null
    and auth.uid() in (c.claimant_id, i.user_id)
  order by c.created_at desc
  limit 1;
$$;

revoke all on function public.get_approved_claim_for_item(uuid)
  from public, anon;
grant execute on function public.get_approved_claim_for_item(uuid)
  to authenticated;

create or replace function public.get_claim_contact(p_claim_id uuid)
returns table (
  contact_user_id uuid,
  full_name text,
  phone text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    contact.id,
    coalesce(nullif(btrim(contact.full_name), ''), 'FindIT user'),
    coalesce(contact.phone, '')
  from public.claims as c
  join public.items as i on i.id = c.item_id
  join public.users as contact
    on contact.id = case
      when auth.uid() = i.user_id then c.claimant_id
      else i.user_id
    end
  where c.id = p_claim_id
    and c.status = 'approved'
    and auth.uid() is not null
    and auth.uid() in (c.claimant_id, i.user_id);
$$;

revoke all on function public.get_claim_contact(uuid)
  from public, anon;
grant execute on function public.get_claim_contact(uuid)
  to authenticated;

create or replace function public.notify_claim_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  recipient_id uuid;
  related_item_id uuid;
  related_item_title text;
begin
  select
    case
      when new.sender_id = i.user_id then c.claimant_id
      else i.user_id
    end,
    i.id,
    i.title
  into recipient_id, related_item_id, related_item_title
  from public.claims as c
  join public.items as i on i.id = c.item_id
  where c.id = new.claim_id
    and c.status = 'approved'
    and new.sender_id in (c.claimant_id, i.user_id);

  if recipient_id is null then
    raise exception 'Only approved claim participants can message.';
  end if;

  insert into public.notifications (
    user_id,
    item_id,
    claim_id,
    title,
    message,
    is_read
  )
  values (
    recipient_id,
    related_item_id,
    new.claim_id,
    'New message',
    'You have a new message about "' || related_item_title || '".',
    false
  );

  return new;
end;
$$;

drop trigger if exists on_claim_message_created on public.claim_messages;
create trigger on_claim_message_created
after insert on public.claim_messages
for each row
execute function public.notify_claim_message();

revoke all on function public.notify_claim_message()
  from public, anon, authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'claim_messages'
  ) then
    alter publication supabase_realtime
      add table public.claim_messages;
  end if;
end;
$$;
