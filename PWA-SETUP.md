# Crispy Chicken installable app (PWA)

The customer ordering page is installable from the existing GitHub Pages URL. This is an additive layer: the existing HTML ordering flow and Supabase backend remain in place.

## Files
- `manifest.webmanifest`: app name, standalone display, theme and project-relative URL scope.
- `service-worker.js`: offline shell/static-asset cache, including the public manifest and app icons.\n- `pwa-icon.svg` and `pwa-icon.webp`: the supplied Crispy Chicken chef image in vector-wrapper and raster WebP formats for browsers that support each icon format.
- `index.html`: PWA metadata, install prompt handling and service-worker registration.

## Safety boundaries
- The service worker caches only the public customer shell and same-origin static assets.
- Supabase requests, order submissions, tracking responses, admin pages and password-reset pages are not cached.
- URLs containing query parameters are never stored in the cache.
- Offline mode does not accept or queue orders; customers must reconnect before submitting an order.

## Install
- Android / desktop Chromium: open the customer website and use the browser's Install app option (or the in-page Install app button when offered).
- iPhone / iPad: open the website in Safari, tap Share, then Add to Home Screen. The page uses the manifest icon (there is deliberately no SVG `apple-touch-icon` override, which older iOS Safari versions may ignore). Verify the displayed icon on the target iPhone/iOS version during acceptance testing.

## Validation before release
1. Open the customer URL over HTTPS and confirm the manifest loads.
2. Confirm the service worker is active and the app can be installed.
3. Test the customer menu, Supabase order submission and tracking while online.
4. Go offline: the customer shell should open, but order submission must fail safely with the site's normal network error.
5. Confirm `admin.html` and `reset-password.html` remain network-only and are not cached.
6. Test install and display behavior on Android Chrome and iOS Safari.

The PWA changes should be reviewed in a pull request before merging to the live `main` branch.
