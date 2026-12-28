-- Crispy Chicken: repair customer order + secure tracking schema
-- Apply once to an existing Supabase project. Safe to re-run.

begin;

alter table public.orders
  add column if not exists tracking_token text,
  add column if not exists status_history jsonb not null default '[]'::jsonb,
  add column if not exists eta text,
  add column if not exists reason text,
  add column if not exists confirmed_at timestamptz;

create unique index if not exists orders_tracking_token_unique
  on public.orders (tracking_token)
  where tracking_token is not null;

-- Keep the existing order RLS policies intact. Expected access matrix:
-- anon: INSERT only; authenticated admin: SELECT/UPDATE/DELETE by app_metadata.role=admin.
-- This migration deliberately does not drop or weaken any existing order policies.
revoke all on table public.orders from public, anon, authenticated;
grant insert on table public.orders to anon;
grant select, update, delete on table public.orders to authenticated;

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
