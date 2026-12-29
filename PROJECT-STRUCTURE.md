# Crispy Chicken — management system review branch

## Pages
- `index.html`: customer menu, checkout, order tracking.
- `admin.html`: order operations and the shared menu, prices, images, add-ons and timed promotions.
- `agent.html`: agent portal for orders assigned to the signed-in agent.
- `management.html`: management overview, branches, agent assignment and operational summaries. Menu and promotion editing opens `admin.html` so the project has one catalogue source.

## Shared menu source
- `public.menu_config`, row `id = 1`, stores the customer-visible menu configuration as JSON.
- `admin.html` edits and publishes this configuration.
- `index.html` reads the same row and falls back to `menu-config.json` only when the database configuration is unavailable.
- Do not use a second `menu_items` or `promotions` catalogue for customer products; it would become unsynchronised.
- Product image assets live under `assets/`. `assets/product-photos.js` contains a reusable supplied-campaign-derived chicken sandwich image; beverage product images are under `assets/drinks/`.

## Security model
- Admin and agent sign in through Supabase Auth.
- Admin authorization checks the trusted `app_metadata.role = admin` claim.
- Agent portal reads only orders assigned to `auth.uid()`.
- Agent status changes use `agent_update_order_status`, which checks role, assignment and allowed statuses server-side.
- Customer checkout inserts orders and uses the tracking RPC; it must not receive general order SELECT or UPDATE permissions.
- Never put a `service_role` or secret key in browser code.

## Required setup before testing
1. Review `supabase-management-migration.sql` before running it in Supabase SQL Editor.
2. Confirm `public.menu_config` exists with `id`, `data` and `updated_at` columns; the migration adds customer-read and admin-write access to this shared configuration.
3. Apply the migration to install the tracking RPC and order fields, and to create the public-read `menu-images` bucket with admin-only writes.
4. Confirm existing `orders` policies still allow anonymous INSERT only, admin read/update, and agent SELECT only for assigned orders.
5. Create agent accounts through a trusted Supabase Auth administrative process and set `app_metadata.role = agent`; do not use `user_metadata` for authorization.
6. Assign orders by setting `orders.assigned_agent_id` to the agent's Auth UUID from the management portal.

## Review status
- `main` is configured for GitHub Pages at the project URL.
- Run the versioned migrations in chronological order before opening the live customer flow.
- Do not publish database-dependent changes until browser flow, WhatsApp messaging, storage access and RLS tests have passed.
