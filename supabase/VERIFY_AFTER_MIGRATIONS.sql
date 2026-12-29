-- Crispy Chicken post-migration verification
-- Run after all four versioned migrations in Supabase SQL Editor.
-- These are read-only checks. Review the returned rows.

-- 1) Expected order table privileges.
select
  role_name,
  has_table_privilege(role_name, 'public.orders', 'SELECT') as can_select,
  has_table_privilege(role_name, 'public.orders', 'INSERT') as can_insert,
  has_table_privilege(role_name, 'public.orders', 'UPDATE') as can_update,
  has_table_privilege(role_name, 'public.orders', 'DELETE') as can_delete
from (values ('anon'), ('authenticated')) as roles(role_name);

-- Expected:
-- anon: false, true, false, false
-- authenticated: true, false, true, true
-- Note: authenticated admin actions are additionally restricted by RLS.
-- Agents get SELECT only for assigned rows; they update status via the RPC.

-- 2) Current orders row-level security policies.
select policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname = 'public' and tablename = 'orders'
order by policyname;

-- Expected policy names:
-- customers submit orders
-- admins read all orders
-- admins update orders
-- admins delete orders
-- agents read assigned orders
-- admins create orders (policy exists; authenticated INSERT privilege is intentionally not granted).

-- 3) Required order columns.
select column_name, data_type, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'orders'
  and column_name in (
    'tracking_token', 'status_history', 'eta', 'reason',
    'confirmed_at', 'assigned_agent_id'
  )
order by column_name;

-- 4) Tracking and agent RPCs.
select
  to_regprocedure('public.track_order(text)') as tracking_rpc,
  to_regprocedure('public.agent_update_order_status(uuid,text,text)') as agent_status_rpc;

-- 5) Shared menu configuration access.
select
  has_table_privilege('anon', 'public.menu_config', 'SELECT') as anon_can_read_menu,
  has_table_privilege('anon', 'public.menu_config', 'UPDATE') as anon_can_update_menu,
  has_table_privilege('authenticated', 'public.menu_config', 'UPDATE') as authenticated_has_update_grant;

-- Authenticated UPDATE is further restricted by the admin-only RLS policy.

-- 6) Public menu image bucket.
select id, name, public, file_size_limit, allowed_mime_types
from storage.buckets
where id = 'menu-images';

-- Expected: one row; public=true; max file size=15728640 bytes.
