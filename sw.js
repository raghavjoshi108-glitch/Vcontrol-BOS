const CACHE_VERSION = 'vcontrol-bos-v6.8-2026-12-guiding';
const STATIC_ASSETS = ['./','./index.html','./manifest.json','./icon/icon-192.png','./icon/icon-512.png','./icon/maskable-512.png'];
const CDN_HOSTS = ['cdn.jsdelivr.net','fonts.googleapis.com','fonts.gstatic.com'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE_VERSION).then(c => Promise.allSettled(STATIC_ASSETS.map(u => c.add(u)))));
  self.skipWaiting();
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE_VERSION).map(k => caches.delete(k)))));
  self.clients.claim();
});
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.hostname.endsWith('.supabase.co')) return;
  if (url.origin !== self.location.origin && !CDN_HOSTS.includes(url.hostname)) return;
  e.respondWith(
    fetch(req).then(res => {
      if (res && (res.status === 200 || res.type === 'opaque')) {
        const cp = res.clone();
        caches.open(CACHE_VERSION).then(c => c.put(req, cp));
      }
      return res;
    }).catch(() => caches.match(req).then(hit => hit || (req.mode === 'navigate' ? caches.match('./index.html') : new Response('Offline', { status: 503 }))))
  );
});
