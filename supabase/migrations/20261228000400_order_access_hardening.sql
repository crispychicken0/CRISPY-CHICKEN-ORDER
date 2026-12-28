-- Crispy Chicken: final order write-scope and lint hardening
-- Applied to the connected project as crispy_order_access_and_lint_hardening.
-- Customers insert orders; admins manage existing orders; agents use the guarded RPC.

begin;

drop policy if exists "admins create orders" on public.orders;
revoke insert on table public.orders from authenticated;

drop policy if exists "agents read assigned orders" on public.orders;
create policy "agents read assigned orders"
  on public.orders for select
  to authenticated
  using (
    (select auth.jwt() -> 'app_metadata' ->> 'role') = 'agent'
    and assigned_agent_id = (select auth.uid())
  );

drop policy if exists "admins read all orders" on public.orders;
create policy "admins read all orders"
  on public.orders for select
  to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "admins update orders" on public.orders;
create policy "admins update orders"
  on public.orders for update
  to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
  with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "admins delete orders" on public.orders;
create policy "admins delete orders"
  on public.orders for delete
  to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "admin manages branches" on public.branches;
create policy "admin manages branches"
  on public.branches for all
  to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
  with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "Admins can insert published menu" on public.menu_config;
create policy "Admins can insert published menu"
  on public.menu_config for insert
  to authenticated
  with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1);

drop policy if exists "Admins can update published menu" on public.menu_config;
create policy "Admins can update published menu"
  on public.menu_config for update
  to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1)
  with check ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin' and id = 1);

revoke all on function public.rls_auto_enable() from public, anon, authenticated;

drop index if exists public.orders_created_at_desc_idx;

commit;
