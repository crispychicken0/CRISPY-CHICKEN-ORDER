/* Crispy Chicken PWA service worker.
   Cache only the public customer shell and same-origin static assets.
   Never cache Supabase, order/tracking responses, admin pages, or query URLs. */
const CACHE_NAME = "crispy-chicken-shell-v5";
const CUSTOMER_ROOT = new URL("./", self.registration.scope);
const CUSTOMER_INDEX = new URL("./index.html", self.registration.scope);
const APP_ROOT = CUSTOMER_ROOT.href;
const STATIC_PREFIX = new URL("./assets/", self.registration.scope).pathname;
const FAVICON_PATH = new URL("./favicon.svg", self.registration.scope).pathname;
const APP_STATIC_PATHS = new Set([
  new URL("./manifest.webmanifest", self.registration.scope).pathname,
  new URL("./pwa-icon.svg", self.registration.scope).pathname,
  new URL("./pwa-icon.webp", self.registration.scope).pathname,
  FAVICON_PATH
]);

self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    const urls = ["./", "./manifest.webmanifest", "./favicon.svg", "./pwa-icon.svg", "./pwa-icon.webp", "./assets/product-photos.js"];
    await Promise.allSettled(urls.map(url => cache.add(url)));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", event => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(key => key.startsWith("crispy-chicken-shell-") && key !== CACHE_NAME).map(key => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener("fetch", event => {
  const request = event.request;
  if (request.method !== "GET") return;
  // Video is streamed in byte ranges, which the cache cannot store.
  if (request.headers.has("range") || request.url.endsWith(".mp4")) return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname === new URL("./admin.html", self.registration.scope).pathname ||
      url.pathname === new URL("./reset-password.html", self.registration.scope).pathname) return;

  if (request.mode === "navigate") {
    const isCustomerDocument = url.pathname === CUSTOMER_ROOT.pathname || url.pathname === CUSTOMER_INDEX.pathname;
    if (!isCustomerDocument) return;

    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response.ok && !url.search) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put(APP_ROOT, response.clone());
        }
        return response;
      } catch (_) {
        // Query-string routes (including order tracking) must never fall back
        // to the cached menu shell, because that would hide the requested route.
        if (url.search) return Response.error();
        const cache = await caches.open(CACHE_NAME);
        return (await cache.match(APP_ROOT)) || Response.error();
      }
    })());
    return;
  }

  const isPublicStatic = url.pathname.startsWith(STATIC_PREFIX) || APP_STATIC_PATHS.has(url.pathname);
  if (!isPublicStatic || url.search) return;

  event.respondWith((async () => {
    const cache = await caches.open(CACHE_NAME);
    const cached = await cache.match(request);
    if (cached) return cached;
    try {
      const response = await fetch(request);
      if (response.ok && response.type === "basic") await cache.put(request, response.clone());
      return response;
    } catch (_) {
      return Response.error();
    }
  })());
});
