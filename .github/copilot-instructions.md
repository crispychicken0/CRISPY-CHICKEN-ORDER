# Crispy Chicken repository instructions

## Project summary

- This is a static HTML/CSS/JavaScript site deployed by GitHub Pages from the repository root on `main`.
- There is no package manifest, generated build, or test runner. Do not introduce a framework or build step unless the task explicitly requires one.
- Supabase provides authentication and backend data. The browser-facing app uses the Supabase publishable/anon key only.
- Public, operations, and PWA pages are separate HTML entry points; preserve their existing browser behavior and shared data model.

## Repository map

- `index.html`: customer menu, cart/checkout, WhatsApp handoff, and secure tracking.
- `admin.html`: Supabase-authenticated order operations and single-source menu publishing.
- `management.html`: management overview, branch directory, and agent assignment.
- `agent.html`: delivery-agent portal and assignment-scoped order actions.
- `world.html`: Crispy World campaign and branch experience.
- `loyalty.html`: customer and protected staff loyalty flows.
- `reset-password.html`: Supabase password recovery callback.
- `preview.html`: visual preview page.
- `locations/`: independent locations PWA/leaflet assets.
- `assets/`: shared images and reusable browser assets.
- `menu-config.json`: fallback menu snapshot; it is not an additional catalogue authority.
- `supabase/migrations/`: ordered, versioned database migrations.
- `supabase/VERIFY_AFTER_MIGRATIONS.sql`: read-only post-migration privilege and RLS checks.
- `README.md`, `PROJECT-STRUCTURE.md`, `PWA-SETUP.md`, and `README_UPLOAD.txt`: architecture and release documentation.

## Working conventions

- Read the relevant README and project structure documentation before changing data, auth, routing, PWA, or release behavior.
- Prefer the smallest edit in the existing file. Most application logic is intentionally inline in HTML and small browser JavaScript files.
- Preserve existing bilingual Arabic/English UI and RTL behavior where a page already supports it. Do not accidentally reverse layout, labels, or validation messages.
- Keep IDs, DOM functions, and Supabase operation names consistent across pages unless intentionally changing the shared API contract.
- Use project-relative paths that work under the `/CRISPY-CHICKEN-ORDER/` GitHub Pages subpath.
- Do not rename or move deployed HTML entry points, PWA manifest/scope files, or public assets without updating every reference and cache rule.
- Keep comments rare and focused on security, cache, migration, or non-obvious fallback behavior.

## Supabase and security

- Never add a Supabase `service_role` key, `sb_secret_` key, database password, or any secret to browser code or documentation examples.
- Browser configuration may use only the project URL and publishable/anon key.
- Preserve RLS and least privilege:
  - anonymous users may insert orders but must not receive general order SELECT/UPDATE/DELETE access;
  - admins are authorized only by the trusted `app_metadata.role = "admin"` claim;
  - agents are authorized only by `app_metadata.role = "agent"` and assigned-order data;
  - status changes use `agent_update_order_status`, not broad browser-side updates.
- Never implement authorization using `user_metadata.role`; role claims must come from trusted `app_metadata`.
- `public.menu_config`, row `id = 1`, is the canonical customer catalogue for menu prices, visibility, add-ons, images, and promotions.
- `index.html` may fall back to `menu-config.json` only when database configuration is unavailable; do not create or maintain a second database catalogue.
- Preserve tracking-token and loyalty-token scope. Customer tracking/loyalty flows should return limited fields and use high-entropy capability tokens/RPCs rather than general table access.
- Do not change loyalty reward terms or calorie/nutrition presentation without explicit approval. Current calorie values are null and must not be published as approved estimates.
- Do not modify or fabricate historical order tokens or existing order/branch data.

## Database migrations

- Add schema changes as a new chronological file under `supabase/migrations/` instead of editing applied migration history.
- Preserve migration filename ordering and make migrations idempotent where the existing style already does so.
- Add or update matching RLS policies, grants, RPC privilege grants, and verification checks in the same change.
- Apply migrations in filename order in Supabase SQL Editor. After them, run `supabase/VERIFY_AFTER_MIGRATIONS.sql`.
- Treat `supabase-management-migration.sql` as obsolete; do not re-run or duplicate it.

## PWA and assets

- Keep public customer shell caching separate from Supabase and operational flows.
- `service-worker.js` must not cache:
  - any Supabase request or order/tracking response;
  - query-string routes;
  - `admin.html` or `reset-password.html`;
  - other operations pages unless an existing, documented cache boundary explicitly includes them.
- Cache static assets only when same-origin and public. Update the service-worker cache version when precached shell or offline behavior changes.
- Do not make offline order submission appear successful. The network failure path must remain explicit and safe.
- Store product images under `assets/products/` and drink images under `assets/drinks/`.
- Optimize and preserve web/image formats already used; update references and image fallbacks together.

## Validation

There is no automated test suite or package build. Use the narrowest applicable checks:

- Run `git diff --check` after edits.
- Preview static pages with a local HTTP server, for example `python3 -m http.server 4173`, and open the relevant URL at `http://localhost:4173/`.
- Verify browser console/network behavior and inspect the final GitHub Pages subpath rather than only filesystem rendering.
- For HTML-only changes, open or browser-test every changed entry point and the linked navigation/PWA assets.
- For menu/config changes, confirm `public.menu_config` behavior and the `menu-config.json` fallback, with no duplicate catalogue authority.
- For auth/RLS/RPC changes, run the relevant SQL migration and `supabase/VERIFY_AFTER_MIGRATIONS.sql`, then test anonymous checkout/tracking, admin access, agent assignment/status changes, and denied cross-role operations.
- For PWA changes, confirm HTTPS manifest loading, active service worker, install behavior, offline customer-shell fallback, and network-only behavior for operational/password pages.
- For release-facing changes, follow `README_UPLOAD.txt`; do not claim a live go-live state unless migration, browser, WhatsApp, PWA, and RLS acceptance checks have passed.
