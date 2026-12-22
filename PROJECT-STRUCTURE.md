# Crispy Chicken — management system review branch

Customer: index.html
Admin orders: admin.html
Agent portal: agent.html
Project management: management.html

## Security model
- Admin and agent sign in through Supabase Auth.
- Admin authorization checks the trusted app_metadata.role claim.
- Agent portal reads only rows assigned to auth.uid().
- Agent status changes go through the agent_update_order_status RPC, which checks role and assignment server-side.
- Menu, promotion and branch tables are admin-only through RLS.
- Never place a service_role/secret key in browser code.

## Required setup before testing the new pages
1. Review and run supabase-management-migration.sql in Supabase SQL Editor.
2. Create agent accounts in Supabase Auth using a trusted administrative process.
3. Set app_metadata.role to agent for each agent account. Do not use user_metadata for authorization.
4. Assign orders by setting orders.assigned_agent_id to the agent's Auth UUID from the management portal.
5. Confirm the existing orders RLS policies still allow anon INSERT only, admin SELECT/UPDATE, and agent SELECT only for assigned orders.

## Important integration note
The customer page currently uses menu-config.json. The new management portal stores managed menu records in public.menu_items. A controlled integration step is still required to make index.html read active menu_items and promotions instead of the static configuration. This branch intentionally does not alter the live customer checkout or the current admin order workflow before that integration is reviewed.
