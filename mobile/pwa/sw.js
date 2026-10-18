// Minimal service worker — only for the PWA installability criterion.
// Deliberately does NOT cache anything: the protocol/crypto must always load
// fresh; silently swapping in a cached version here is not acceptable.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => event.waitUntil(self.clients.claim()));
self.addEventListener("fetch", (event) => {
  event.respondWith(fetch(event.request));
});
