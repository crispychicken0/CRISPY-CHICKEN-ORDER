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
Run these four SQL files in Supabase SQL Editor, in filename order:
1. supabase/migrations/20261223000100_menu_config_and_track_order.sql
   Creates shared menu configuration and the private order-tracking RPC.
2. supabase/migrations/20261228000100_order_security_and_storage.sql
   Adds order security policies, tracking fields, assigned-agent field, and menu-images storage.
3. supabase/migrations/20261228000200_order_tracking_columns.sql
   Ensures tracking fields, token index and RPC permissions are present.
4. supabase/migrations/20261228000300_management_and_agent_portal.sql
   Creates branch management and the server-validated agent status RPC.

The root file supabase-management-migration.sql is deprecated and now points to migration 4. Do not run the old unversioned script. After all four migrations, run supabase/VERIFY_AFTER_MIGRATIONS.sql and confirm the reported grants, policies, RPCs, columns and storage bucket.

IMPORTANT
- Migration 2 replaces all existing public.orders policies with an explicit access matrix: anonymous customers can INSERT only; admin users can SELECT/UPDATE/DELETE based on app_metadata.role=admin; delivery agents can SELECT only their assigned orders.
- Migration 4 adds the agent status RPC. Agents do not receive general UPDATE permission on orders.
- Verify the policy matrix and storage bucket after running the migrations.
- Never put service_role or sb_secret keys in browser files.
- SQL has not been executed in the Supabase project from this GitHub branch. Database changes require running the four SQL files in Supabase.
- Do not merge/publish until a real test order saves, its tracking link opens in a separate browser, admin login works, admin status updates persist, and the agent workflow is tested with a dedicated agent account.

IMPORTANT
- The security migration explicitly replaces legacy orders policies. Verify the policy matrix after running it: anon INSERT only; authenticated admin SELECT/UPDATE/DELETE only when app_metadata.role=admin; delivery agents can SELECT only their assigned orders.
- The tracking RPC must remain executable for anon/authenticated and return only the permitted tracking fields.
- Never put service_role or sb_secret keys in browser files.
- The Supabase migration has not been run by this GitHub change. Database changes require running the SQL in Supabase.
- Do not merge/publish until a real test order saves, its tracking link opens in a separate browser, admin login works, and admin status updates persist.
