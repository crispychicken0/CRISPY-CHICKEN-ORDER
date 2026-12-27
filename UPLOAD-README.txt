CRISPY CHICKEN – UPLOAD PACKAGE
================================

Files
-----
1. world.html
   Crispy World customer-facing page.

2. loyalty.html
   Loyalty balance page and admin controls.

Upload location
---------------
Upload both HTML files to the ROOT of the existing website hosting folder
(the same level as the current index.html), without renaming either file.

After upload, the expected page paths are:
- https://YOUR-DOMAIN/world.html
- https://YOUR-DOMAIN/loyalty.html

Important prerequisites
-----------------------
- The loyalty SQL schema/functions must be installed in the intended Supabase
  project before loyalty.html can work.
- Keep Supabase Row Level Security and function permissions enabled.
- The publishable Supabase key in loyalty.html is intended for browser use;
  never put a service_role key or admin password in this file.
- Do not enable the loyalty programme until its earning, redemption, refund/
  reversal, and delivery-fee calculations have been tested.
- world.html loads the Cairo font from Google Fonts; it may use a fallback
  font if that external host is unavailable.
- This package does not include or replace index.html, admin.html, assets,
  Supabase SQL, or any other existing website files.

Deployment caution
------------------
These are the two files supplied for packaging. Uploading them does not
automatically configure Supabase, change the homepage, or publish a new
website build. Test the two URLs after upload.
