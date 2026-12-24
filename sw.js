// خُطى — Service Worker: يخلّي الموقع يشتغل كتطبيق ويفتح بسرعة حتى مع نت ضعيف
const V='khuta-v5',SHELL=['./','index.html','offers.html','hotels.html','gallery.html','winners.html','live.html','login.html','style.css','theme.css','pro.css?v=3','pro.js?v=3','fonts.css','common.js','kashida.js','live.js','manifest.webmanifest','images/logo-header.webp','images/favicon.png','images/icon-192.png?v=2'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>Promise.allSettled(SHELL.map(u=>c.add(u)))).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==V).map(x=>caches.delete(x)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{
  const r=e.request,u=new URL(r.url);
  if(r.method!=='GET'||u.origin!==location.origin||/\.(mp4|webm|apk)$/i.test(u.pathname)||r.headers.has('range'))return; // مش بنخزّن الفيديو ولا طلبات الـ API
  e.respondWith(caches.match(r,{ignoreSearch:false}).then(x=>{const n=fetch(r).then(y=>{if(y&&y.ok){const c=y.clone();caches.open(V).then(h=>h.put(r,c))}return y}).catch(()=>x||(r.mode==='navigate'?caches.match('index.html'):undefined));return x||n}));
});
