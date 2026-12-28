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

SUPABASE MIGRATION
Run this file in Supabase SQL Editor for an existing project:
supabase/migrations/20261228000200_order_tracking_columns.sql

The earlier migration
supabase/migrations/20261223000100_menu_config_and_track_order.sql
was also updated so a fresh project receives the required columns before the tracking RPC is created.

IMPORTANT
- The forward migration preserves existing orders RLS policies. Verify the policy matrix after running it: anon INSERT only; authenticated admin SELECT/UPDATE/DELETE only when app_metadata.role=admin.
- The tracking RPC must remain executable for anon/authenticated and return only the permitted tracking fields.
- Never put service_role or sb_secret keys in browser files.
- The Supabase migration has not been run by this GitHub change. Database changes require running the SQL in Supabase.
- Do not merge/publish until a real test order saves, its tracking link opens in a separate browser, admin login works, and admin status updates persist.
