// ===== خُطى PRO — تفاعلات وحركة =====
(() => {
  const rm = matchMedia('(prefers-reduced-motion:reduce)').matches, fine = matchMedia('(hover:hover) and (pointer:fine)').matches;
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  // هيدر ينكمش
  const h = document.querySelector('header'); if (h) { const f = () => h.classList.toggle('sc', scrollY > 30); addEventListener('scroll', f, { passive: true }); f(); }
  // انتقال ناعم بين الصفحات
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href]'); if (!a || e.defaultPrevented || e.metaKey || e.ctrlKey || e.shiftKey || a.target || a.hasAttribute('download')) return;
    const u = new URL(a.href, location.href); if (u.origin !== location.origin || u.pathname === location.pathname || /\.(apk|pdf|mp4)$/i.test(u.pathname)) return;
    e.preventDefault(); document.body.classList.add('leaving'); setTimeout(() => location.href = a.href, 240);
  });
  addEventListener('pageshow', e => { if (e.persisted) document.body.classList.remove('leaving'); });
  // ريبل على الأزرار
  document.addEventListener('pointerdown', e => {
    const b = e.target.closest('.btn,button'); if (!b || b.disabled || rm) return;
    const r = b.getBoundingClientRect(), s = Math.max(r.width, r.height) * 2, d = document.createElement('span'); d.className = 'rp';
    d.style.cssText = `width:${s}px;height:${s}px;left:${e.clientX - r.left - s / 2}px;top:${e.clientY - r.top - s / 2}px`; b.appendChild(d); setTimeout(() => d.remove(), 650);
  });
  // الصور تظهر بنعومة لما تتحمّل
  const fade = i => { if (i.complete) return; i.classList.add('ld'); i.addEventListener('load', () => i.classList.remove('ld'), { once: true }); i.addEventListener('error', () => i.classList.remove('ld'), { once: true }); };
  const imgs = () => $$('img:not([data-f])').forEach(i => { i.dataset.f = 1; fade(i); }); imgs(); new MutationObserver(imgs).observe(document.body, { childList: true, subtree: true });
  // ظهور العناصر عند التمرير — مراقب مستقل بيشتغل على أي عنصر .rv (حتى لو اتضاف بعد التحميل)
  const rio = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) { e.target.classList.add('in'); rio.unobserve(e.target); } }), { rootMargin: '0px 0px -6% 0px', threshold: .05 });
  const scanRv = () => $$('.rv:not(.in):not([data-ro])').forEach(el => { el.dataset.ro = 1; rio.observe(el); }); scanRv();
  new MutationObserver(scanRv).observe(document.body, { childList: true, subtree: true });
  addEventListener('load', () => setTimeout(() => $$('.rv:not(.in)').forEach(el => { const r = el.getBoundingClientRect(); if (r.top < innerHeight && r.bottom > 0) el.classList.add('in'); }), 1500));
  if (rm) return;
  // إمالة 3D + إضاءة تتبع المؤشر على الكروت
  if (fine) {
    const SEL = '.fc,.hc,.hmc,.ty,.hj,.gi,.vd-f';
    document.addEventListener('pointermove', e => {
      const c = e.target.closest && e.target.closest(SEL); if (!c) return;
      const r = c.getBoundingClientRect(), x = (e.clientX - r.left) / r.width, y = (e.clientY - r.top) / r.height;
      c.style.setProperty('--ry', ((x - .5) * 7).toFixed(2) + 'deg'); c.style.setProperty('--rx', ((.5 - y) * 6).toFixed(2) + 'deg');
      c.style.setProperty('--mx', x * 100 + '%'); c.style.setProperty('--my', y * 100 + '%');
    });
    document.addEventListener('pointerout', e => { const c = e.target.closest && e.target.closest(SEL); if (c && !c.contains(e.relatedTarget)) { c.style.setProperty('--rx', '0deg'); c.style.setProperty('--ry', '0deg'); } });
    // توهج المؤشر + أزرار مغناطيسية
    const g = document.createElement('div'); g.id = 'cg'; document.body.appendChild(g); let on = 0;
    addEventListener('pointermove', e => { g.style.transform = `translate3d(${e.clientX}px,${e.clientY}px,0)`; if (!on) { on = 1; g.style.opacity = 1; } }, { passive: true });
    document.addEventListener('pointermove', e => {
      $$('.btn.cta,.hero2 .cta,.cta2 .btn').forEach(b => { const r = b.getBoundingClientRect(), dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2);
        b.style.translate = Math.hypot(dx, dy) < 110 ? `${dx * .25}px ${dy * .35}px` : ''; });
    }, { passive: true });
  }
  // جسيمات ذهبية في الهيرو والعناوين
  $$('.hero2 .stage,.ph').forEach(s => { s.style.overflow = 'hidden'; for (let i = 0; i < 16; i++) { const p = document.createElement('i'), z = 3 + Math.random() * 7; p.className = 'pt';
    p.style.cssText = `left:${Math.random() * 100}%;width:${z}px;height:${z}px;--dx:${(Math.random() - .5) * 120}px;animation-duration:${9 + Math.random() * 12}s;animation-delay:${-Math.random() * 20}s`; s.appendChild(p); } });
  // عدّادات الأرقام + تفعيل خط العناوين
  const io = new IntersectionObserver(es => es.forEach(e => { if (!e.isIntersecting) return; const el = e.target; io.unobserve(el); el.classList.add('vw');
    if (el.dataset.count) { const to = +el.dataset.count, t0 = performance.now(), f = n => { const k = Math.min(1, (n - t0) / 1400); el.textContent = Math.round(to * (1 - Math.pow(1 - k, 3))).toLocaleString('en-US') + (el.dataset.sfx || ''); k < 1 && requestAnimationFrame(f); }; requestAnimationFrame(f); } }), { threshold: .4 });
  $$('main h2,[data-count]').forEach(el => io.observe(el));
})();
// زرار الرجوع لأعلى الصفحة
(() => { const u = document.createElement('button'); u.id = 'up'; u.type = 'button'; u.setAttribute('aria-label', 'أعلى الصفحة'); u.textContent = '↑';
  u.onclick = () => scrollTo({ top: 0, behavior: 'smooth' }); document.body.appendChild(u);
  addEventListener('scroll', () => u.classList.toggle('on', scrollY > 700), { passive: true }); })();
