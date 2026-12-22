CRISPY CHICKEN — CUSTOMER WEBSITE FIX

FILES
- index.html: customer ordering page only.
- menu-config.json: public menu override file; currently empty so built-in menu data remains active.
- assets/product-photos.js: optional product photo overrides.

UPLOAD
Upload these three files/folders to the ROOT of the GitHub Pages repository for:
https://crispychicken0.github.io/CRISPY-CHICKEN-ORDER/
Do not upload this customer file as admin.html. Keep the staff dashboard separate.

FIXES INCLUDED
1. Customer tracking token is converted into a direct #track=... link.
2. The link is shown on the successful order screen with a copy button.
3. The link is included in the WhatsApp order message, using the approved Arabic wording on one line and the URL on the next.
4. Removed the customer page's request to the absent public.menu_config table. It now reads menu-config.json and falls back to the built-in menu.
5. Customer page still submits orders only; it does not read or update the orders table directly.

IMPORTANT VERIFICATION REQUIRED BEFORE LIVE USE
- The Supabase RPC public.track_order(p_token) must exist and return only the permitted tracking fields. This source file cannot create or verify the RPC or its database grants/RLS.
- Confirm the Supabase publishable/anon key in CFG matches the active project. Never place service_role or sb_secret keys in this page.
- Confirm delivery fee AED 5 is still approved; it remains unchanged from the source file.
- This package does not include or modify admin.html, Supabase SQL, product prices, or the approved product catalogue.
- Do not publish until a test order is saved successfully and its tracking URL loads from a separate browser/device.
