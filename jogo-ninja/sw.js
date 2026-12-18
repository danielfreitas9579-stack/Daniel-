// Service worker: guarda os arquivos do jogo para abrir sem internet.
// Ao mudar qualquer arquivo do jogo, aumente a versão abaixo.
const CACHE = 'nevoa-azul-v1';
const FILES = [
  './', './index.html', './manifest.json', './css/style.css',
  './js/main.js', './js/config.js', './js/stats.js', './js/save.js', './js/world.js',
  './js/enemies.js', './js/missions.js', './js/hud.js', './js/input.js', './js/sfx.js',
  './icons/icon-192.png', './icons/icon-512.png',
];
self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(FILES)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener('fetch', (e) => {
  if (e.request.method !== 'GET') return;
  e.respondWith(
    caches.match(e.request).then((hit) => hit || fetch(e.request).then((res) => {
      if (res.ok && new URL(e.request.url).origin === location.origin) {
        const copy = res.clone();
        caches.open(CACHE).then((c) => c.put(e.request, copy));
      }
      return res;
    }).catch(() => caches.match('./index.html')))
  );
});
