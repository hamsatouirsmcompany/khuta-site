// خُطى — Service Worker: يخلّي الموقع يشتغل كتطبيق ويفتح بسرعة حتى مع نت ضعيف
const V='khuta-v3',SHELL=['./','index.html','offers.html','hotels.html','gallery.html','winners.html','live.html','login.html','style.css','theme.css','fonts.css','common.js','kashida.js','live.js','manifest.webmanifest','images/logo-header.webp','images/favicon.png','images/icon-192.png?v=2'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>Promise.allSettled(SHELL.map(u=>c.add(u)))).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==V).map(x=>caches.delete(x)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{
  const r=e.request,u=new URL(r.url);
  if(r.method!=='GET'||u.origin!==location.origin||/\.(mp4|webm)$/i.test(u.pathname)||r.headers.has('range'))return; // مش بنخزّن الفيديو ولا طلبات الـ API
  const page=r.mode==='navigate'||/\.(html|css|js)$/i.test(u.pathname);
  if(page){ // الصفحات والكود: الأحدث من النت الأول، ولو مفيش نت من الكاش
    e.respondWith(fetch(r).then(x=>{const c=x.clone();caches.open(V).then(h=>h.put(r,c));return x}).catch(()=>caches.match(r).then(x=>x||caches.match('index.html'))));
  }else{ // الصور والخطوط: من الكاش فورًا وبتتحدّث في الخلفية
    e.respondWith(caches.match(r).then(x=>{const n=fetch(r).then(y=>{if(y.ok){const c=y.clone();caches.open(V).then(h=>h.put(r,c))}return y}).catch(()=>x);return x||n}));
  }
});
