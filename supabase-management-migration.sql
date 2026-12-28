-- Crispy Chicken management extension
-- Review this migration before running it in Supabase SQL Editor.
begin;
alter table public.orders add column if not exists assigned_agent_id uuid references auth.users(id) on delete set null;
alter table public.orders add column if not exists tracking_token text;
alter table public.orders add column if not exists status_history jsonb not null default '[]'::jsonb;
alter table public.orders add column if not exists eta text;
alter table public.orders add column if not exists reason text;
create index if not exists orders_assigned_agent_created_idx on public.orders(assigned_agent_id,created_at desc);
create unique index if not exists orders_tracking_token_uidx on public.orders(tracking_token) where tracking_token is not null;

-- Product catalogue, prices, photos and timed offers remain in the existing
-- public.menu_config row (id=1), which is shared by index.html and admin.html.
-- Do not create separate menu_items/promotions tables: they would become a
-- second, unsynchronised source of truth for the customer menu.
create table if not exists public.branches(
 id uuid primary key default gen_random_uuid(), name text not null, emirate text not null,
 service_areas text[] not null default '{}', active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
alter table public.branches enable row level security;
alter table public.orders enable row level security;

-- The customer and Admin pages already share this single JSON configuration row.
do $$
begin
 if to_regclass('public.menu_config') is null then
  raise exception 'public.menu_config must exist before applying the management migration';
 end if;
end $$;
alter table public.menu_config enable row level security;
revoke insert,update,delete on public.menu_config from anon;
grant select on public.menu_config to anon,authenticated;
grant insert,update on public.menu_config to authenticated;

-- Replace any older menu_config policies with the intended public-read/admin-write model.
do $$
declare p record;
begin
 for p in select policyname from pg_policies
  where schemaname='public' and tablename='menu_config'
 loop
  execute format('drop policy if exists %I on public.menu_config',p.policyname);
 end loop;
end $$;
create policy "public reads customer menu config" on public.menu_config
 for select to anon,authenticated using (true);
create policy "admin manages customer menu config" on public.menu_config
 for all to authenticated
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
declare
 current_history jsonb;
 current_status text;
 current_type text;
 allowed_next text;
begin
 if auth.uid() is null or (auth.jwt()->'app_metadata'->>'role')<>'agent' then
  raise exception 'Agent access required';
 end if;

 select status,order_type,coalesce(status_history,'[]'::jsonb)
 into current_status,current_type,current_history
 from public.orders
 where id=p_order_id and assigned_agent_id=auth.uid()
 for update;

 if not found then
  raise exception 'Order not assigned to this agent';
 end if;

 if current_status='new' then
  allowed_next:='received';
 elsif current_status in ('received','confirmed') then
  allowed_next:='preparing';
 elsif current_status='preparing' then
  allowed_next:='ready';
 elsif current_status='ready' and current_type='pickup' then
  allowed_next:='delivered';
 elsif current_status='ready' then
  allowed_next:='out';
 elsif current_status='out' then
  allowed_next:='delivered';
 else
  raise exception 'No further agent status changes are allowed';
 end if;

 if p_status<>allowed_next then
  raise exception 'Invalid status transition: % -> %',current_status,p_status;
 end if;

 update public.orders set status=p_status,
  status_history=current_history || jsonb_build_array(jsonb_build_array(p_status,(extract(epoch from now())*1000)::bigint)),
  eta=coalesce(nullif(p_eta,''),eta),updated_at=now()
 where id=p_order_id and assigned_agent_id=auth.uid();
end; $$;
revoke all on function public.agent_update_order_status(uuid,text,text) from public,anon;
grant execute on function public.agent_update_order_status(uuid,text,text) to authenticated;
grant select,insert,update,delete on public.branches to authenticated;

create or replace function public.track_order(p_token text)
returns table(
 order_number text,
 customer_name text,
 order_type text,
 total numeric,
 status text,
 status_history jsonb,
 eta text,
 reason text,
 language text
) language plpgsql security definer set search_path=public
as $$
begin
 if p_token is null or p_token !~ '^[a-f0-9]{64}$' then
  raise exception 'Invalid tracking token';
 end if;

 return query
 select o.order_number,o.customer_name,o.order_type,o.total,o.status,
        coalesce(o.status_history,'[]'::jsonb),o.eta,o.reason,o.language
 from public.orders o
 where o.tracking_token=p_token;
end;
$$;
revoke all on function public.track_order(text) from public;
grant execute on function public.track_order(text) to anon,authenticated;

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('menu-images','menu-images',true,15728640,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
 public=excluded.public,
 file_size_limit=excluded.file_size_limit,
 allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "public reads menu images" on storage.objects;
create policy "public reads menu images" on storage.objects
 for select to public using (bucket_id='menu-images');

drop policy if exists "admin uploads menu images" on storage.objects;
create policy "admin uploads menu images" on storage.objects
 for insert to authenticated
 with check (
  bucket_id='menu-images'
  and (auth.jwt()->'app_metadata'->>'role')='admin'
 );

drop policy if exists "admin updates menu images" on storage.objects;
create policy "admin updates menu images" on storage.objects
 for update to authenticated
 using (
  bucket_id='menu-images'
  and (auth.jwt()->'app_metadata'->>'role')='admin'
 )
 with check (
  bucket_id='menu-images'
  and (auth.jwt()->'app_metadata'->>'role')='admin'
 );

drop policy if exists "admin deletes menu images" on storage.objects;
create policy "admin deletes menu images" on storage.objects
 for delete to authenticated
 using (
  bucket_id='menu-images'
  and (auth.jwt()->'app_metadata'->>'role')='admin'
 );
commit;

-- IMPORTANT:
-- 1) Confirm existing orders policies still grant admin full access and anon INSERT only.
-- 2) Keep the service_role key out of all browser files.
-- 3) Set each agent's app_metadata.role='agent' using a trusted server/admin operation.
-- 4) This script does not create agent accounts or grant dashboard roles.
