-- Crispy Chicken: management branches and secure delivery-agent workflow
-- Run after 20261228000100_order_security_and_storage.sql.
-- Idempotent: safe to re-run.

begin;

alter table public.orders
  add column if not exists assigned_agent_id uuid
  references auth.users(id) on delete set null;

create index if not exists orders_assigned_agent_created_idx
  on public.orders (assigned_agent_id, created_at desc);

create table if not exists public.branches (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  emirate text not null,
  service_areas text[] not null default '{}',
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.branches enable row level security;
revoke all on table public.branches from anon, authenticated;
grant select, insert, update, delete on table public.branches to authenticated;

drop policy if exists "admin manages branches" on public.branches;
create policy "admin manages branches"
  on public.branches for all
  to authenticated
  using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
  with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

-- The security migration already creates the agent-only SELECT policy:
-- "agents read assigned orders". Do not add a second permissive policy here.

create or replace function public.agent_update_order_status(
  p_order_id uuid,
  p_status text,
  p_eta text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  current_history jsonb;
  current_status text;
  current_type text;
  allowed_next text;
begin
  if auth.uid() is null
     or (auth.jwt() -> 'app_metadata' ->> 'role') <> 'agent' then
    raise exception 'Agent access required';
  end if;

  select o.status, o.order_type, coalesce(o.status_history, '[]'::jsonb)
    into current_status, current_type, current_history
  from public.orders as o
  where o.id = p_order_id
    and o.assigned_agent_id = auth.uid()
  for update;

  if not found then
    raise exception 'Order not assigned to this agent';
  end if;

  if current_status = 'new' then
    allowed_next := 'received';
  elsif current_status in ('received', 'confirmed') then
    allowed_next := 'preparing';
  elsif current_status = 'preparing' then
    allowed_next := 'ready';
  elsif current_status = 'ready' and current_type = 'pickup' then
    allowed_next := 'delivered';
  elsif current_status = 'ready' then
    allowed_next := 'out';
  elsif current_status = 'out' then
    allowed_next := 'delivered';
  else
    raise exception 'No further agent status changes are allowed';
  end if;

  if p_status is distinct from allowed_next then
    raise exception 'Invalid status transition: % -> %', current_status, p_status;
  end if;

  update public.orders as o
  set status = p_status,
      status_history = current_history || jsonb_build_array(
        jsonb_build_array(p_status, (extract(epoch from now()) * 1000)::bigint)
      ),
      eta = coalesce(nullif(p_eta, ''), o.eta),
      updated_at = now()
  where o.id = p_order_id
    and o.assigned_agent_id = auth.uid();
end;
$function$;

revoke all on function public.agent_update_order_status(uuid, text, text)
  from public, anon;
grant execute on function public.agent_update_order_status(uuid, text, text)
  to authenticated;

commit;

-- After running:
-- 1. Set each delivery agent's app_metadata.role = 'agent' through a trusted
--    Supabase administrative process.
-- 2. Assign orders by setting assigned_agent_id to that Auth user's UUID.
-- 3. Never grant agents general orders UPDATE privileges.
