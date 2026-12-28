-- Crispy Chicken: shared menu publishing + private order tracking RPC
-- Apply in Supabase SQL Editor or through the project's migration workflow.

begin;

-- The tracking RPC below references these fields. Add them before the function
-- is parsed so a clean migration run succeeds even on the original orders schema.
alter table public.orders
  add column if not exists tracking_token text,
  add column if not exists status_history jsonb not null default '[]'::jsonb,
  add column if not exists eta text,
  add column if not exists reason text,
  add column if not exists confirmed_at timestamptz,
  add column if not exists assigned_agent_id uuid references auth.users(id) on delete set null;

create unique index if not exists orders_tracking_token_unique
  on public.orders (tracking_token)
  where tracking_token is not null;

-- One shared published menu document. Customers may read it; only admins may write it.
create table if not exists public.menu_config (
  id integer primary key,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  constraint menu_config_singleton_id check (id = 1)
);

alter table public.menu_config enable row level security;
revoke all on table public.menu_config from anon, authenticated;
grant select on table public.menu_config to anon, authenticated;
grant insert, update on table public.menu_config to authenticated;

drop policy if exists "Public can read published menu" on public.menu_config;
create policy "Public can read published menu"
  on public.menu_config for select
  to anon, authenticated
  using (id = 1);

drop policy if exists "Admins can insert published menu" on public.menu_config;
create policy "Admins can insert published menu"
  on public.menu_config for insert
  to authenticated
  with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1);

drop policy if exists "Admins can update published menu" on public.menu_config;
create policy "Admins can update published menu"
  on public.menu_config for update
  to authenticated
  using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1)
  with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1);

insert into public.menu_config (id, data)
values (1, '{}'::jsonb)
on conflict (id) do nothing;

-- The browser calls this RPC with a high-entropy 256-bit tracking token.
-- It returns only the fields currently consumed by the customer tracking view.
create or replace function public.track_order(p_token text)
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
  where o.tracking_token = p_token
    and p_token ~ '^[a-f0-9]{64}$'
  limit 1;
$function$;

revoke all on function public.track_order(text) from public;
grant execute on function public.track_order(text) to anon, authenticated;

commit;
