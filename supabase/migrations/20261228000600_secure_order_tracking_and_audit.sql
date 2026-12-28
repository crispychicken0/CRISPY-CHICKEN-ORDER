-- Crispy Chicken: hashed customer tracking capabilities + immutable status audit
-- Apply after 20261228000500_public_token_rpc_scope.sql.
-- Additive migration: existing raw-token tracking links remain valid during transition.

begin;

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

alter table public.orders
  add column if not exists tracking_token_hash text;

-- New customer orders must provide only a SHA-256 hash, never the raw bearer token.
create unique index if not exists orders_tracking_token_hash_unique
  on public.orders (tracking_token_hash)
  where tracking_token_hash is not null;

alter table public.orders
  drop constraint if exists orders_tracking_token_hash_format;
alter table public.orders
  add constraint orders_tracking_token_hash_format
  check (tracking_token_hash is null or tracking_token_hash ~ '^[a-f0-9]{64}$')
  not valid;

-- Keep old order records compatible; enforce the hash requirement for new anonymous inserts.
drop policy if exists "customers submit orders" on public.orders;
create policy "customers submit orders"
  on public.orders for insert
  to anon
  with check (
    nullif(trim(customer_name), '') is not null
    and nullif(trim(customer_phone), '') is not null
    and total >= 0
    and jsonb_typeof(items) = 'array'
    and tracking_token_hash ~ '^[a-f0-9]{64}$'
  );

-- Capability-token lookup accepts only a SHA-256 digest.
-- Raw tokens from pre-migration orders continue to use track_order(text).
create or replace function public.track_order_secure(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $function$
  select jsonb_build_object(
    'order_number', o.order_number,
    'customer_name', o.customer_name,
    'order_type', o.order_type,
    'total', o.total,
    'status', o.status,
    'status_history', o.status_history,
    'eta', o.eta,
    'reason', o.reason,
    'language', o.language
  )
  from public.orders as o
  where o.tracking_token_hash = encode(extensions.digest(convert_to(p_token, 'UTF8'), 'sha256'), 'hex')
    and p_token ~ '^[a-f0-9]{64}
  limit 1;
$function$;

revoke all on function public.track_order_secure(text) from public, anon, authenticated;
grant execute on function public.track_order_secure(text) to anon;

-- Separate audit trail: customer tracking does not expose actor identity or internal notes.
create table if not exists public.order_status_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  old_status text,
  new_status text not null,
  actor_id uuid,
  actor_role text not null default 'system',
  reason text,
  eta text,
  created_at timestamptz not null default now()
);

create index if not exists order_status_events_order_created_idx
  on public.order_status_events (order_id, created_at desc, id desc);

alter table public.order_status_events enable row level security;
revoke all on table public.order_status_events from public, anon, authenticated;
grant select on table public.order_status_events to authenticated;

drop policy if exists "admins read order status events" on public.order_status_events;
create policy "admins read order status events"
  on public.order_status_events
  for select to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

create or replace function public.capture_order_status_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor_role text;
begin
  if tg_op = 'INSERT' then
    v_actor_role := coalesce(auth.jwt() -> 'app_metadata' ->> 'role', 'customer');
    insert into public.order_status_events
      (order_id, old_status, new_status, actor_id, actor_role, reason, eta)
    values
      (new.id, null, new.status, auth.uid(), v_actor_role, new.reason, new.eta);
    return new;
  end if;

  if new.status is distinct from old.status then
    v_actor_role := coalesce(auth.jwt() -> 'app_metadata' ->> 'role', 'system');
    insert into public.order_status_events
      (order_id, old_status, new_status, actor_id, actor_role, reason, eta)
    values
      (new.id, old.status, new.status, auth.uid(), v_actor_role, new.reason, new.eta);
  end if;
  return new;
end;
$function$;

revoke all on function public.capture_order_status_event() from public, anon, authenticated;

drop trigger if exists orders_capture_status_event on public.orders;
create trigger orders_capture_status_event
  after insert or update of status on public.orders
  for each row execute function public.capture_order_status_event();

commit;

  limit 1;
$function$;

revoke all on function public.track_order_by_hash(text) from public, anon, authenticated;
grant execute on function public.track_order_by_hash(text) to anon;

-- Separate audit trail: customer tracking does not expose actor identity or internal notes.
create table if not exists public.order_status_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  old_status text,
  new_status text not null,
  actor_id uuid,
  actor_role text not null default 'system',
  reason text,
  eta text,
  created_at timestamptz not null default now()
);

create index if not exists order_status_events_order_created_idx
  on public.order_status_events (order_id, created_at desc, id desc);

alter table public.order_status_events enable row level security;
revoke all on table public.order_status_events from public, anon, authenticated;
grant select on table public.order_status_events to authenticated;

drop policy if exists "admins read order status events" on public.order_status_events;
create policy "admins read order status events"
  on public.order_status_events
  for select to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

create or replace function public.capture_order_status_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor_role text;
begin
  if tg_op = 'INSERT' then
    v_actor_role := coalesce(auth.jwt() -> 'app_metadata' ->> 'role', 'customer');
    insert into public.order_status_events
      (order_id, old_status, new_status, actor_id, actor_role, reason, eta)
    values
      (new.id, null, new.status, auth.uid(), v_actor_role, new.reason, new.eta);
    return new;
  end if;

  if new.status is distinct from old.status then
    v_actor_role := coalesce(auth.jwt() -> 'app_metadata' ->> 'role', 'system');
    insert into public.order_status_events
      (order_id, old_status, new_status, actor_id, actor_role, reason, eta)
    values
      (new.id, old.status, new.status, auth.uid(), v_actor_role, new.reason, new.eta);
  end if;
  return new;
end;
$function$;

revoke all on function public.capture_order_status_event() from public, anon, authenticated;

drop trigger if exists orders_capture_status_event on public.orders;
create trigger orders_capture_status_event
  after insert or update of status on public.orders
  for each row execute function public.capture_order_status_event();

commit;
