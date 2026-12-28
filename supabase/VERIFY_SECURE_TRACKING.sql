-- Crispy Chicken secure tracking + order audit verification
-- Read-only checks. Run only after migration 20261228000600 is applied.

-- 1) Token schema and uniqueness.
select
  column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public' and table_name='orders'
  and column_name in ('tracking_token','tracking_token_hash')
order by column_name;

select indexname, indexdef
from pg_indexes
where schemaname='public' and tablename='orders'
  and indexname in ('orders_tracking_token_unique','orders_tracking_token_hash_unique');

-- 2) New hashed-token RPC: anon only; authenticated and PUBLIC must not execute.
select
  has_function_privilege('anon','public.track_order_by_hash(text)','EXECUTE') as anon_can_track_by_hash,
  has_function_privilege('authenticated','public.track_order_by_hash(text)','EXECUTE') as authenticated_can_track_by_hash,
  exists (
    select 1
    from pg_proc p
    cross join lateral aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
    where p.oid = 'public.track_order_by_hash(text)'::regprocedure
      and a.grantee = 0
      and a.privilege_type = 'EXECUTE'
  ) as public_can_track_by_hash;

-- 3) Status audit table: admin read only, no customer access.
select
  has_table_privilege('anon','public.order_status_events','SELECT') as anon_can_read_events,
  has_table_privilege('authenticated','public.order_status_events','SELECT') as authenticated_has_select_grant,
  has_table_privilege('authenticated','public.order_status_events','INSERT') as authenticated_can_insert_events,
  has_table_privilege('authenticated','public.order_status_events','UPDATE') as authenticated_can_update_events;

select policyname,cmd,roles,qual,with_check
from pg_policies
where schemaname='public' and tablename='order_status_events';

-- 4) Trigger and function presence.
select
  to_regclass('public.order_status_events') as audit_table,
  to_regprocedure('public.track_order_by_hash(text)') as hashed_tracking_rpc,
  to_regprocedure('public.capture_order_status_event()') as audit_trigger_function,
  exists (
    select 1 from pg_trigger
    where tgrelid='public.orders'::regclass
      and tgname='orders_capture_status_event'
      and not tgisinternal
  ) as status_audit_trigger_enabled;

-- 5) Aggregate audit coverage without exposing customer data.
select
  count(*) as status_event_rows,
  count(distinct order_id) as orders_with_audit_events,
  max(created_at) as latest_event_at
from public.order_status_events;
