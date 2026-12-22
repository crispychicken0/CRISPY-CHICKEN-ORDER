-- Crispy Chicken management extension
-- Review this migration before running it in Supabase SQL Editor.
begin;
alter table public.orders add column if not exists assigned_agent_id uuid references auth.users(id) on delete set null;
create index if not exists orders_assigned_agent_created_idx on public.orders(assigned_agent_id,created_at desc);

create table if not exists public.menu_items(
 id uuid primary key default gen_random_uuid(), name text not null, category text not null,
 description text not null default '', price numeric(10,2) not null check(price>=0),
 image_url text, active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.promotions(
 id uuid primary key default gen_random_uuid(), name text not null, item_name text not null default '',
 price numeric(10,2) not null check(price>=0), starts_at timestamptz not null, ends_at timestamptz not null,
 active boolean not null default true, created_at timestamptz not null default now(),
 constraint promotions_valid_window check(ends_at>starts_at)
);
create table if not exists public.branches(
 id uuid primary key default gen_random_uuid(), name text not null, emirate text not null,
 service_areas text[] not null default '{}', active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
alter table public.menu_items enable row level security;
alter table public.promotions enable row level security;
alter table public.branches enable row level security;
alter table public.orders enable row level security;

drop policy if exists "admin manages menu items" on public.menu_items;
create policy "admin manages menu items" on public.menu_items for all to authenticated
 using ((auth.jwt()->'app_metadata'->>'role')='admin')
 with check ((auth.jwt()->'app_metadata'->>'role')='admin');
drop policy if exists "admin manages promotions" on public.promotions;
create policy "admin manages promotions" on public.promotions for all to authenticated
 using ((auth.jwt()->'app_metadata'->>'role')='admin')
 with check ((auth.jwt()->'app_metadata'->>'role')='admin');
drop policy if exists "admin manages branches" on public.branches;
create policy "admin manages branches" on public.branches for all to authenticated
 using ((auth.jwt()->'app_metadata'->>'role')='admin')
 with check ((auth.jwt()->'app_metadata'->>'role')='admin');

drop policy if exists "agent reads assigned orders" on public.orders;
create policy "agent reads assigned orders" on public.orders for select to authenticated
 using ((auth.jwt()->'app_metadata'->>'role')='agent' and assigned_agent_id=auth.uid());

create or replace function public.agent_update_order_status(p_order_id uuid,p_status text,p_eta text default null)
returns void language plpgsql security definer set search_path=public
as $$
declare current_history jsonb;
begin
 if auth.uid() is null or (auth.jwt()->'app_metadata'->>'role')<>'agent' then
  raise exception 'Agent access required';
 end if;
 if p_status not in ('received','preparing','ready','out_for_delivery','delivered') then
  raise exception 'Invalid status';
 end if;
 select coalesce(status_history,'[]'::jsonb) into current_history from public.orders
 where id=p_order_id and assigned_agent_id=auth.uid() for update;
 if not found then raise exception 'Order not assigned to this agent'; end if;
 update public.orders set status=p_status,
  status_history=current_history || jsonb_build_array(jsonb_build_array(p_status,(extract(epoch from now())*1000)::bigint)),
  eta=coalesce(nullif(p_eta,''),eta),updated_at=now()
 where id=p_order_id and assigned_agent_id=auth.uid();
end; $$;
revoke all on function public.agent_update_order_status(uuid,text,text) from public,anon;
grant execute on function public.agent_update_order_status(uuid,text,text) to authenticated;
grant select,insert,update,delete on public.menu_items,public.promotions,public.branches to authenticated;
commit;

-- IMPORTANT:
-- 1) Confirm existing orders policies still grant admin full access and anon INSERT only.
-- 2) Keep the service_role key out of all browser files.
-- 3) Set each agent's app_metadata.role='agent' using a trusted server/admin operation.
-- 4) This script does not create agent accounts or grant dashboard roles.
