CRISPY CHICKEN — SECURE ORDERING & TRACKING

LIVE CUSTOMER WEBSITE (current main deployment)
https://crispychicken0.github.io/CRISPY-CHICKEN-ORDER/

PAGES
- index.html: customer menu, checkout and token-based tracking.
- admin.html: Supabase Auth-protected order operations and menu publishing.
- agent.html: delivery-agent portal.
- management.html: management overview.
- reset-password.html: Supabase password recovery callback.

SECURITY MODEL
- Customer browser inserts an order only; it cannot SELECT, UPDATE or DELETE orders.
- Admin order access is based on trusted app_metadata.role=admin and RLS.
- Agents can read assigned orders and change status only through the restricted RPC.
- Never put service_role or sb_secret keys in browser files.
- New checkout creates a random 256-bit tracking capability in the browser, sends only its SHA-256 hash to the database, and keeps the raw token only in the customer tracking URL / WhatsApp message.
- New hashed tracking lookup is exposed through track_order_by_hash(text) to anon only. The legacy track_order(text) endpoint remains available for old links during migration.
- Internal order status events are written by a database trigger. Only admins can read the audit table; customers cannot read it or write events directly.

TRACKING BEHAVIOUR
- New orders store tracking_token_hash, not the raw tracking token.
- Old links remain compatible through the legacy tracking RPC.
- Customer tracking shows order number, current status, timeline, ETA/reason where applicable, total and order type. It does not expose the internal audit actor or staff identity.
- WhatsApp tracking copy remains: «لمتابعة طلبك، اضغط هنا 👇» on one line, then the URL on the next line.

SUPABASE MIGRATIONS — ALREADY APPLIED TO CONNECTED PROJECT THROUGH MIGRATION 005
1. supabase/migrations/20261223000100_menu_config_and_track_order.sql
2. supabase/migrations/20261228000100_order_security_and_storage.sql
3. supabase/migrations/20261228000200_order_tracking_columns.sql
4. supabase/migrations/20261228000300_management_and_agent_portal.sql
5. supabase/migrations/20261228000400_order_access_hardening.sql
6. supabase/migrations/20261228000500_public_token_rpc_scope.sql

PROPOSED NEXT MIGRATION — NOT YET APPLIED TO THE LIVE DATABASE
7. supabase/migrations/20261228000600_secure_order_tracking_and_audit.sql

Migration 006 enables pgcrypto, adds a unique SHA-256 tracking hash column and anon-only tracking RPC that hashes the raw token inside Postgres; it keeps legacy raw-token lookup available for existing customer links. It also adds an admin-readable, customer-inaccessible order_status_events audit table, with a database trigger that records initial order creation and subsequent status transitions. Existing order records are preserved.

VERIFICATION
- Existing checks: supabase/VERIFY_AFTER_MIGRATIONS.sql
- New read-only checks for migration 006: supabase/VERIFY_SECURE_TRACKING.sql
- The migration and customer-page code are on the feature branch; they have not been applied to Supabase production or deployed to GitHub Pages.
- Do not run migration 006 until the matching feature branch is reviewed and approved. After applying it, run VERIFY_SECURE_TRACKING.sql and test both a newly created hashed-token order and an older tracking link.
- Still required before release: real browser checkout, customer tracking, admin login/status update/WhatsApp handoff, and assigned-agent session tests. No agent Auth account has been provisioned as part of this change.
