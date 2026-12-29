# Crispy Chicken Ordering

Static customer and operations site for the Crispy Chicken online ordering system.

## Public pages

- `index.html` — customer menu, checkout and order tracking
- `world.html` — Crispy World campaign and branch experience
- `preview.html` — visual preview page

## Operations pages

- `admin.html` — authenticated order and menu management
- `management.html` — branch, agent and operational overview
- `agent.html` — delivery-agent portal
- `reset-password.html` — Supabase password recovery callback
- `loyalty.html` — loyalty interface

## Supabase setup

The browser uses the publishable key only. Never add a Supabase service-role or secret key to an HTML or JavaScript file.

Apply the SQL files in `supabase/migrations/` in filename order in the Supabase SQL Editor. Then run `supabase/VERIFY_AFTER_MIGRATIONS.sql` and complete the live browser acceptance tests documented in `README_UPLOAD.txt`.

GitHub Pages serves this repository's `main` branch from the repository root.
