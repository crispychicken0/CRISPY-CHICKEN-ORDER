# Crispy Chicken — two-agent account setup

## Scope

This project uses **two agent accounts only** for the current operating setup. Both accounts use the same agent portal:

- Portal: `https://crispychicken0.github.io/CRISPY-CHICKEN-ORDER/agent.html`
- Each agent signs in with their own Supabase Auth email and password.
- Both accounts have the same agent role and the same permitted status-transition workflow.
- The portal displays only orders assigned to the signed-in agent's Auth user ID.

This is an account/setup convention. The existing database schema does not itself enforce a maximum of two agent-role users.

## Provision the two accounts securely

Create exactly two users in Supabase Auth using a trusted administrative process. Do not create agent accounts from browser code, and never expose a service-role key in this repository.

For each account:

1. Create or invite the user in Supabase Auth.
2. Set the trusted user `app_metadata.role` value to `agent`. Do not use `user_metadata` for authorization.
3. Record the Auth user's UUID.
4. Give the user the shared portal URL and their own login credentials through a secure channel.

Suggested labels for internal operations are **Agent 1** and **Agent 2**. These labels do not replace the Supabase UUID or role claim.

## Database prerequisite

The agent portal depends on the existing migration:

`supabase/migrations/20261228000300_management_and_agent_portal.sql`

That migration adds `orders.assigned_agent_id`, the agent status RPC and branch-management table. It must be applied in Supabase after its documented prerequisite migration. Run `supabase/VERIFY_AFTER_MIGRATIONS.sql` and inspect the results before operational use.

Do not assume that a migration has been applied merely because its SQL file exists in GitHub. Confirm it in the target Supabase project.

## Assign orders

A manager signs in to `management.html`, opens **الوكلاء**, enters the selected agent's Supabase Auth UUID and the order number, then assigns the order.

- Assign an order to Agent 1's UUID for it to appear in Agent 1's portal.
- Assign an order to Agent 2's UUID for it to appear in Agent 2's portal.
- An unassigned order does not appear in either agent portal.
- An order assigned to one agent does not appear in the other agent's portal.

The manager must verify the UUID before assignment. The current management screen accepts a UUID manually; it does not provide a browsable Supabase Auth user directory.

## Equal permissions and safeguards

Both agent accounts use the same `app_metadata.role = agent` authorization and the same server-side `agent_update_order_status` RPC. The RPC verifies that the signed-in user is the assigned agent and permits only the defined next status.

Agents must not receive general table-level order UPDATE privileges. Customer access must remain insert-only, and agent visibility must remain restricted by RLS to assigned orders.

## Acceptance checklist before production use

- [ ] Exactly two agent accounts exist in Supabase Auth.
- [ ] Both accounts have `app_metadata.role = agent`.
- [ ] The two Auth UUIDs have been independently verified.
- [ ] The required migrations are applied and the verification SQL has been reviewed.
- [ ] An order assigned to Agent 1 appears only in Agent 1's session.
- [ ] An order assigned to Agent 2 appears only in Agent 2's session.
- [ ] An unassigned order is not visible to either agent.
- [ ] Agent 1 cannot read or update Agent 2's assigned order, and vice versa.
- [ ] Both agents can perform only the allowed next status transition.
- [ ] The customer and admin flows still pass their existing acceptance tests.

## Explicitly not performed by this change

This document does not create Supabase Auth users, change live database state, apply SQL, publish GitHub Pages, or merge a pull request. Those steps require separate operational action and verification.
