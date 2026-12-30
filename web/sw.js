'use strict';

// Offline support for the PWA. Flutter's own service worker is deprecated (the
// generated one just unregisters itself), so this one caches the app itself.
//
// - install: precache everything in precache_manifest.json except the canvaskit/
//   renderer variants (six of them, ~30 MB). Only the two normal ones are kept:
//   canvaskit/ (Safari, Firefox) and canvaskit/chromium/ (Chrome, Edge, Android).
//   The first visit loads the renderer before this worker controls the page, so
//   it has to be precached rather than cached on demand.
// - fetch: cache-first; anything else that is missing is fetched once and cached.
// - BUILD_ID is stamped by the Build workflow, so every release is a new cache
//   and a new service worker. The old cache is removed when the new one takes
//   over, which happens after all app windows were closed, or when the user taps
//   "Update" (never on its own: a running session must not lose its files).
const BUILD_ID = '__BUILD_ID__';
const PREFIX = 'mucki-';
const CACHE = PREFIX + BUILD_ID;
const CANVASKIT = new Set([
  'canvaskit/canvaskit.js',
  'canvaskit/canvaskit.wasm',
  'canvaskit/chromium/canvaskit.js',
  'canvaskit/chromium/canvaskit.wasm',
]);
const INDEX = new URL('index.html', self.registration.scope).href;

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const manifest = await (await fetch(new Request('precache_manifest.json', { cache: 'reload' }))).json();
      const urls = manifest.entries.map((e) => e.url).filter((u) => !u.startsWith('canvaskit/') || CANVASKIT.has(u));
      const cache = await caches.open(CACHE);
      await Promise.all(urls.map((u) => cache.add(new Request(u, { cache: 'reload' }))));
    })(),
  );
});

// The "Update" button in the app (backup_bridge.js). Only the user triggers this.
self.addEventListener('message', (event) => {
  if (event.data === 'skipWaiting') self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      for (const key of await caches.keys()) {
        if (key.startsWith(PREFIX) && key !== CACHE) await caches.delete(key);
      }
      await self.clients.claim();
    })(),
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (!url.href.startsWith(self.registration.scope)) return; // other origins: untouched
  if (url.pathname.endsWith('/sw.js') || url.pathname.endsWith('/precache_manifest.json')) return;
  event.respondWith(respond(req));
});

async function respond(req) {
  const cache = await caches.open(CACHE);
  const navigate = req.mode === 'navigate';
  const hit = await cache.match(navigate ? INDEX : req, { ignoreSearch: true });
  if (hit) return hit;
  const res = await fetch(req);
  if (res.status === 200 && !navigate) await cache.put(req, res.clone());
  return res;
}

// Backup reminder. The page keeps its reminder settings in the cache 'backup-state' (a
// service worker cannot read localStorage). Browsers that support periodic background sync
// (installed PWAs on Chromium) wake us up now and then; everywhere else the app shows the
// reminder when it is opened. The cache name has no PREFIX, so builds never delete it.
const WEEK = 7 * 24 * 60 * 60 * 1000;
const DAY = 24 * 60 * 60 * 1000;
const STATE = new URL('backup-state.json', self.registration.scope).href;

self.addEventListener('periodicsync', (event) => {
  if (event.tag === 'backup-reminder') event.waitUntil(remind());
});

async function remind() {
  const cache = await caches.open('backup-state');
  const hit = await cache.match(STATE);
  if (!hit) return;
  const state = await hit.json();
  if (!state.enabled) return;
  const now = Date.now();
  const since = Math.max(state.lastExport || 0, state.baseline || 0);
  if (now - since < WEEK || now - (state.lastNotified || 0) < DAY) return;
  await self.registration.showNotification('Time to back up your data', {
    body: 'Your Mucki Mädels data only lives on this device. Open the app and tap Export.',
    tag: 'backup-reminder',
    icon: 'icons/Icon-192.png',
  });
  state.lastNotified = now;
  await cache.put(STATE, new Response(JSON.stringify(state)));
}

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    (async () => {
      const all = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
      if (all.length) return all[0].focus();
      return self.clients.openWindow(self.registration.scope);
    })(),
  );
});
