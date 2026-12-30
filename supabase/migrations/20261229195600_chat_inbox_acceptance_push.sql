alter table public.claim_messages
  add column if not exists read_at timestamptz;

create table if not exists public.claim_conversations (
  claim_id uuid primary key references public.claims(id) on delete cascade,
  initiated_by uuid not null references auth.users(id) on delete cascade,
  initial_message_count integer not null default 0
    check (initial_message_count between 0 and 2),
  accepted_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists claim_messages_claim_id_created_at_idx
  on public.claim_messages (claim_id, created_at);

create table if not exists public.user_push_tokens (
  token text primary key check (char_length(token) between 50 and 4096),
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists user_push_tokens_user_id_idx
  on public.user_push_tokens (user_id);

alter table public.claim_messages enable row level security;
alter table public.claim_conversations enable row level security;
alter table public.user_push_tokens enable row level security;

revoke all on table public.claim_messages from anon, authenticated;
grant select, insert on table public.claim_messages to authenticated;
grant select on table public.claim_messages to service_role;

revoke all on table public.claim_conversations from anon, authenticated;
grant select on table public.claim_conversations to authenticated;

revoke all on table public.user_push_tokens from anon, authenticated;
grant select, delete on table public.user_push_tokens to service_role;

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

drop policy if exists "Restrict claim message reads to approved participants"
  on public.claim_messages;
create policy "Restrict claim message reads to approved participants"
  on public.claim_messages
  as restrictive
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

drop policy if exists "Restrict claim message inserts to approved participants"
  on public.claim_messages;
create policy "Restrict claim message inserts to approved participants"
  on public.claim_messages
  as restrictive
  for insert
  to authenticated
  with check (
    sender_id = auth.uid()
    and public.is_approved_claim_participant(claim_id)
  );

drop policy if exists "Approved claim participants can read conversations"
  on public.claim_conversations;
create policy "Approved claim participants can read conversations"
  on public.claim_conversations
  for select
  to authenticated
  using (public.is_approved_claim_participant(claim_id));

create or replace function public.enforce_claim_chat_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  conversation_initiator uuid;
  conversation_accepted_at timestamptz;
  sent_initial_messages integer;
begin
  if auth.uid() is null or new.sender_id <> auth.uid() then
    raise exception 'Messages must be sent by the authenticated user.';
  end if;

  if not public.is_approved_claim_participant(new.claim_id) then
    raise exception 'Only approved claim participants can message.';
  end if;

  insert into public.claim_conversations (
    claim_id,
    initiated_by
  )
  values (
    new.claim_id,
    new.sender_id
  )
  on conflict (claim_id) do nothing;

  select initiated_by, accepted_at, initial_message_count
  into conversation_initiator, conversation_accepted_at,
       sent_initial_messages
  from public.claim_conversations
  where claim_id = new.claim_id
  for update;

  if conversation_accepted_at is null then
    if new.sender_id <> conversation_initiator then
      raise exception 'Accept the chat request before replying.';
    end if;

    if sent_initial_messages >= 2 then
      raise exception 'The receiver must accept the chat request before more messages can be sent.';
    end if;

    update public.claim_conversations
    set initial_message_count = sent_initial_messages + 1
    where claim_id = new.claim_id;
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_claim_chat_request()
  from public, anon, authenticated;

drop trigger if exists enforce_claim_chat_request
  on public.claim_messages;
create trigger enforce_claim_chat_request
before insert on public.claim_messages
for each row
execute function public.enforce_claim_chat_request();

create or replace function public.get_claim_chat_state(
  p_claim_id uuid
)
returns table (
  initiated_by uuid,
  accepted_at timestamptz,
  initial_message_count integer,
  can_send boolean,
  can_accept boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    conversation.initiated_by,
    conversation.accepted_at,
    coalesce(conversation.initial_message_count, 0),
    conversation.accepted_at is not null
      or conversation.initiated_by is null
      or (
        conversation.initiated_by = auth.uid()
        and conversation.initial_message_count < 2
      ),
    conversation.initiated_by is not null
      and conversation.accepted_at is null
      and conversation.initiated_by <> auth.uid()
  from public.claims as c
  join public.items as i on i.id = c.item_id
  left join public.claim_conversations as conversation
    on conversation.claim_id = c.id
  where c.id = p_claim_id
    and c.status = 'approved'
    and auth.uid() is not null
    and auth.uid() in (c.claimant_id, i.user_id);
$$;

revoke all on function public.get_claim_chat_state(uuid)
  from public, anon;
grant execute on function public.get_claim_chat_state(uuid)
  to authenticated;

create or replace function public.get_my_claim_conversations()
returns table (
  claim_id uuid,
  other_user_name text,
  item_title text,
  latest_message text,
  last_message_at timestamptz,
  unread_count bigint,
  can_accept boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    c.id,
    coalesce(nullif(btrim(other_user.full_name), ''), 'FindIT user'),
    coalesce(i.title, 'Claim conversation'),
    latest.body,
    latest.created_at,
    coalesce(unread.count, 0),
    conversation.accepted_at is null
      and conversation.initiated_by <> auth.uid()
  from public.claim_conversations as conversation
  join public.claims as c on c.id = conversation.claim_id
  join public.items as i on i.id = c.item_id
  join public.users as other_user
    on other_user.id = case
      when auth.uid() = i.user_id then c.claimant_id
      else i.user_id
    end
  left join lateral (
    select m.body, m.created_at
    from public.claim_messages as m
    where m.claim_id = c.id
    order by m.created_at desc, m.id desc
    limit 1
  ) as latest on true
  left join lateral (
    select count(*)::bigint as count
    from public.claim_messages as m
    where m.claim_id = c.id
      and m.sender_id <> auth.uid()
      and m.read_at is null
  ) as unread on true
  where c.status = 'approved'
    and auth.uid() is not null
    and auth.uid() in (c.claimant_id, i.user_id)
  order by latest.created_at desc nulls last, conversation.created_at desc;
$$;

revoke all on function public.get_my_claim_conversations()
  from public, anon;
grant execute on function public.get_my_claim_conversations()
  to authenticated;

drop function if exists public.accept_claim_chat(uuid);

create or replace function public.accept_claim_chat(p_claim_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  conversation_initiator uuid;
  conversation_accepted_at timestamptz;
begin
  if not public.is_approved_claim_participant(p_claim_id) then
    raise exception 'Only approved claim participants can accept this chat.';
  end if;

  select initiated_by, accepted_at
  into conversation_initiator, conversation_accepted_at
  from public.claim_conversations
  where claim_id = p_claim_id
  for update;

  if not found then
    raise exception 'There is no chat request to accept.';
  end if;

  if conversation_accepted_at is not null then
    return;
  end if;

  if conversation_initiator = auth.uid() then
    raise exception 'Only the receiver can accept this chat request.';
  end if;

  update public.claim_conversations
  set accepted_at = now()
  where claim_id = p_claim_id;
end;
$$;

revoke all on function public.accept_claim_chat(uuid)
  from public, anon;
grant execute on function public.accept_claim_chat(uuid)
  to authenticated;

create or replace function public.mark_claim_messages_read(
  p_claim_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_approved_claim_participant(p_claim_id) then
    raise exception 'Only approved claim participants can read this chat.';
  end if;

  update public.claim_messages
  set read_at = now()
  where claim_id = p_claim_id
    and sender_id <> auth.uid()
    and read_at is null;
end;
$$;

revoke all on function public.mark_claim_messages_read(uuid)
  from public, anon;
grant execute on function public.mark_claim_messages_read(uuid)
  to authenticated;

create or replace function public.register_my_push_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Authentication is required to register a device.';
  end if;

  if p_token is null or char_length(p_token) not between 50 and 4096 then
    raise exception 'Invalid push notification token.';
  end if;

  insert into public.user_push_tokens as existing_token (token, user_id)
  values (p_token, auth.uid())
  on conflict (token) do update
    set updated_at = now()
    where existing_token.user_id = auth.uid();

  if not exists (
    select 1
    from public.user_push_tokens
    where token = p_token
      and user_id = auth.uid()
  ) then
    raise exception 'This push token is registered to another account.';
  end if;
end;
$$;

revoke all on function public.register_my_push_token(text)
  from public, anon;
grant execute on function public.register_my_push_token(text)
  to authenticated;

create or replace function public.unregister_my_push_token(p_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.user_push_tokens
  where token = p_token
    and user_id = auth.uid();
$$;

revoke all on function public.unregister_my_push_token(text)
  from public, anon;
grant execute on function public.unregister_my_push_token(text)
  to authenticated;

with first_messages as (
  select distinct on (claim_id)
    claim_id,
    sender_id
  from public.claim_messages
  order by claim_id, created_at, id
)
insert into public.claim_conversations (
  claim_id,
  initiated_by,
  initial_message_count,
  accepted_at
)
select
  claim_id,
  sender_id,
  0,
  now()
from first_messages
on conflict (claim_id) do nothing;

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

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'claim_conversations'
  ) then
    alter publication supabase_realtime
      add table public.claim_conversations;
  end if;
end;
$$;

notify pgrst, 'reload schema';
