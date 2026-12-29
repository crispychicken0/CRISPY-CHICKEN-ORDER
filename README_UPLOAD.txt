CRISPY CHICKEN ORDER — RELEASE AND UPLOAD GUIDE
Last reviewed: 28 December 2026

LIVE CUSTOMER SITE
https://crispychicken0.github.io/CRISPY-CHICKEN-ORDER/

PUBLISHED PAGES
- index.html — customer menu, checkout and secure order tracking.
- world.html — Crispy World.
- loyalty.html — customer points lookup and protected staff loyalty controls.
- admin.html — Supabase Auth-protected order management and menu publishing.
- management.html — management dashboard, branch directory and agent assignment.
- agent.html — delivery-agent portal; assigned orders only.
- reset-password.html — Supabase password recovery callback.

GITHUB PAGES
- Repository: crispychicken0/CRISPY-CHICKEN-ORDER
- Production branch: main
- Publishing source: repository root
- A successful Pages build/deployment is required after each main-branch update.

SUPABASE
- Project ref: fqekkciiqjjqleaymqer
- Project status at last review: ACTIVE_HEALTHY
- Applied migrations:
  1. 20261223000100_menu_config_and_track_order
  2. 20261228000100_order_security_and_storage
  3. 20261228000200_order_tracking_columns
  4. 20261228000300_management_and_agent_portal
  5. crispy_order_access_and_lint_hardening
  6. crispy_public_token_rpc_scope
- Do not re-run the obsolete root file supabase-management-migration.sql.

CURRENT DATABASE STATE AT LAST REVIEW
- 58 existing orders; preserve all.
- 57 orders have tracking tokens; one older order has no token. Do not invent a token for an old order unless a replacement tracking link is deliberately issued.
- public.branches contains 12 active branches and Ajman as one upcoming inactive branch.
- Branch service-area arrays are still empty; do not claim automatic branch routing is configured.
- No delivery-agent Auth accounts have been created or assigned yet.
- public.menu_config is the single published source for prices, visibility, images, add-ons and offers.

SECURITY MODEL
- Customer role: INSERT orders only; no direct SELECT, UPDATE or DELETE.
- Admin role: Supabase Auth app_metadata.role = admin; admin-only order/menu/branch actions.
- Agent role: app_metadata.role = agent; SELECT only assigned orders; status changes through the guarded agent_update_order_status RPC.
- Tracking and loyalty lookup use high-entropy tracking tokens and return limited fields.
- Never expose service_role or sb_secret keys in browser files. Only the publishable key may be used client-side.

LOYALTY — NOT YET APPROVED FOR CUSTOMER LAUNCH
- The current database configuration is enabled, but the reward wording is a placeholder.
- Existing values (1 AED per point, 200-point reward threshold, 500-point cap, AED 5 delivery-fee deduction) must not be treated as approved business terms until management confirms them.
- Points are currently credited by a database trigger when an order becomes delivered; cancellation/reversal and earning calculations require final business approval and review.
- Do not change loyalty settings or functions without approval.

CALORIES — NOT READY TO PUBLISH
- The customer catalogue currently contains 123 calorie fields and all 123 are null.
- The nutrition workbook contains 93 recipe codes and 754 component rows, but does not include full approved recipe cards, complete nutrition declarations, branch identifiers, yields, serving weights or measured oil uptake.
- Do not display estimated or partial calorie totals as approved nutrition values.
- Complete ingredient/supplier nutrition data, recipe cards, portion/yield and cooking/oil measurements, branch verification and qualified nutrition review first.

REMAINING GO-LIVE CHECKS
1. Confirm service areas for all 12 operating branches and map delivery areas to responsible branches.
2. Create and authorize delivery-agent Auth accounts, then assign orders to them.
3. Confirm loyalty reward wording and commercial rules before activation for customers.
4. Complete and approve nutrition data before showing calories.
5. Perform browser end-to-end tests for customer checkout, WhatsApp handoff, tracking, admin login/status changes, loyalty earning/redemption, branch assignment and agent status updates.
6. Enable Supabase leaked-password protection in Authentication > Password Security.

UPDATE PROCESS
- Edit the required HTML/asset files in this repository and commit to main.
- Confirm the latest GitHub Pages build/deployment succeeds.
- Apply any new Supabase schema changes as a reviewed migration and verify RLS afterwards.
- Keep this file updated when the production configuration changes.
