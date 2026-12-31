// Keeps one complete copy of the app on the device so that it works offline.
//
// tool/make_service_worker.dart fills in VERSION and FILES after each build.
// A new version is downloaded in the background and checked in full before it
// replaces the old one, so files from two versions never mix. It's used the
// next time the app is opened.
'use strict';

const VERSION = '__VERSION__';
const FILES = __FILES__;

const PREFIX = 'witch-hunt-';
const CACHE = PREFIX + VERSION;
const HOME = new URL('./', self.location).href;

async function sha256(buffer) {
  const digest = await crypto.subtle.digest('SHA-256', buffer);
  return Array.from(new Uint8Array(digest), (byte) =>
    byte.toString(16).padStart(2, '0')
  ).join('');
}

async function download(cache, path, expected) {
  const response = await fetch(new Request(path, { cache: 'no-cache' }));
  if (!response.ok) throw new Error(`${path}: HTTP ${response.status}`);
  // While a new version is being published, the site can briefly serve files
  // from the old one. Stop here if so; the browser tries again later.
  if ((await sha256(await response.clone().arrayBuffer())) !== expected) {
    throw new Error(`${path}: not from version ${VERSION}`);
  }
  await cache.put(path === 'index.html' ? HOME : path, response);
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE);
      try {
        await Promise.all(
          Object.entries(FILES).map(([path, hash]) => download(cache, path, hash))
        );
      } catch (error) {
        await caches.delete(CACHE);
        throw error;
      }
      await self.skipWaiting();
    })()
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      for (const name of await caches.keys()) {
        if (name.startsWith(PREFIX) && name !== CACHE) await caches.delete(name);
      }
      await self.clients.claim();
    })()
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET' || !request.url.startsWith(HOME)) return;
  event.respondWith(
    (async () => {
      const cache = await caches.open(CACHE);
      const key = request.mode === 'navigate' ? HOME : request;
      return (await cache.match(key, { ignoreSearch: true })) ?? fetch(request);
    })()
  );
});
