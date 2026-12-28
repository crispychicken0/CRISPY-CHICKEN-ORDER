CRISPY CHICKEN — ORDERING INTEGRATION FIX

LIVE CUSTOMER WEBSITE
https://crispychicken0.github.io/CRISPY-CHICKEN-ORDER/

PAGES
- index.html: customer menu, checkout and secure order tracking.
- admin.html: Supabase Auth-protected order operations and menu publishing.
- agent.html: delivery-agent portal.
- management.html: management overview.
- reset-password.html: Supabase password recovery callback.

ORDERING FLOW
1. Customer selects products and submits checkout.
2. The customer page inserts one order row using the Supabase publishable key.
3. Customer browser has no direct order SELECT, UPDATE or DELETE permission.
4. A random 256-bit tracking token is saved with the order.
5. The WhatsApp order message contains the approved tracking wording on one line and the tracking URL on the next.
6. The customer success screen also provides a direct tracking link.
7. Admin status updates are protected by Supabase Auth + app_metadata.role=admin.
8. When status becomes Confirmed, confirmed_at is recorded.

SUPABASE MIGRATIONS — RUN IN THIS ORDER
In Supabase SQL Editor, run each migration once, in filename order. If the 2026-12-23 migration has already been applied successfully, do not rerun it unless you have checked the existing schema first.
1. supabase/migrations/20261223000100_menu_config_and_track_order.sql — shared menu configuration and secure tracking RPC.
2. supabase/migrations/20261228000100_order_security_and_storage.sql — order RLS policies, tracking columns, and menu-images bucket/policies.
3. supabase/migrations/20261228000200_order_tracking_columns.sql — final tracking fields, token index, and RPC permissions.

The SQL files are idempotent for the schema objects they create, but review the current RLS policy set before applying the security migration because it replaces existing orders policies with the explicit customer/admin/agent access matrix.

IMPORTANT
- The security migration explicitly replaces legacy orders policies. Verify the policy matrix after running it: anon INSERT only; authenticated admin SELECT/UPDATE/DELETE only when app_metadata.role=admin; delivery agents can SELECT only their assigned orders.
- The tracking RPC must remain executable for anon/authenticated and return only the permitted tracking fields.
- Never put service_role or sb_secret keys in browser files.
- The Supabase migration has not been run by this GitHub change. Database changes require running the SQL in Supabase.
- Do not merge/publish until a real test order saves, its tracking link opens in a separate browser, admin login works, and admin status updates persist.
