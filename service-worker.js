/* Crispy Chicken PWA service worker.
   Cache only public customer shell/static assets. Never cache Supabase,
   order/tracking responses, admin pages, or URLs carrying query parameters. */
const CACHE_NAME = "crispy-chicken-shell-v1";
const APP_ROOT = new URL("./", self.registration.scope).href;
const STATIC_PREFIX = new URL("./assets/", self.registration.scope).pathname;
const FAVICON_PATH = new URL("./favicon.svg", self.registration.scope).pathname;

self.addEventListener("install", event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    const urls = ["./", "./favicon.svg", "./assets/product-photos.js"];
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

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname.includes("/admin.html") || url.pathname.includes("/reset-password.html")) return;

  if (request.mode === "navigate") {
    const customerPath = new URL("./", self.registration.scope).pathname;
    if (url.pathname !== customerPath && !url.pathname.endsWith("/index.html")) return;
    event.respondWith((async () => {
      try {
        const response = await fetch(request);
        if (response.ok && !url.search && (url.pathname === new URL("./", self.registration.scope).pathname || url.pathname.endsWith("/index.html"))) {
          const cache = await caches.open(CACHE_NAME);
          await cache.put(APP_ROOT, response.clone());
        }
        return response;
      } catch (_) {
        const cache = await caches.open(CACHE_NAME);
        return (await cache.match(APP_ROOT)) || Response.error();
      }
    })());
    return;
  }

  const isPublicStatic = url.pathname.startsWith(STATIC_PREFIX) || url.pathname === FAVICON_PATH;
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
