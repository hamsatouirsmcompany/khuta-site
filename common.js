// ===== كود مشترك بين كل الصفحات =====
window.__API = window.__API || 'https://script.google.com/macros/s/AKfycbxRr2PYw2kkY9TiAGVT0MfswIBsxYPtrVuRBvXjzrOTVdr7ueGHOSLjHkUEZkshPmEOFg/exec';
const API = window.__API;
const WA = '201026666454';
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
let token = sessionStorage.getItem('t'), me = null;
try { me = JSON.parse(sessionStorage.getItem('me') || 'null'); } catch (e) {}
const waEl = $('#wa'); if (waEl) waEl.href = 'https://wa.me/' + WA + '?text=' + encodeURIComponent('السلام عليكم، أرغب في الاستفسار عن برامج خُطى للحج والعمرة');

async function api(action, data = {}) {
  const r = await (await fetch(API, { method: 'POST', body: JSON.stringify({ action, token, ...data }) })).json();
  if (r.error) { if (/سجّل الدخول/.test(r.error)) logout(); throw new Error(r.error); }
  return r;
}
function ui() {
  const l = $('#loginBtn'), a = $('#adminBtn');
  if (l) l.textContent = me ? 'خروج (' + me.name + ')' : 'تسجيل الدخول';
  if (a) { a.hidden = !me; a.textContent = me && me.role === 'visitor' ? 'حسابي' : 'لوحة التحكم'; }
  if (!me && typeof showAdmin === 'function') showAdmin(false);
}
function logout() { token = me = null; sessionStorage.clear(); if (window.onLogout) window.onLogout(); ui(); }
if ($('#loginBtn')) $('#loginBtn').onclick = () => me ? logout() : (location.href = 'login.html');
// الزر ده بيفتح لوحة التحكم/حسابي (في صفحة العروض بيتغيّر بكود الصفحة نفسها)
if ($('#adminBtn')) $('#adminBtn').onclick = () => { location.href = 'offers.html#admin'; };

// هيدر ثابت + حركة ظهور خفيفة للعناصر عند وصولها للشاشة
(() => {
  if (matchMedia('(prefers-reduced-motion:reduce)').matches || !('IntersectionObserver' in window)) return;
  const io = new IntersectionObserver(es => {
    es.filter(e => e.isIntersecting).sort((a, b) => a.boundingClientRect.top - b.boundingClientRect.top || b.boundingClientRect.right - a.boundingClientRect.right).forEach((e, i) => {
      const el = e.target, d = Math.min(i, 6) * 90; io.unobserve(el); el.style.transitionDelay = d + 'ms'; el.classList.add('in');
      setTimeout(() => { el.classList.add('done'); el.style.transitionDelay = ''; }, d + 950);
    });
  }, { threshold: .12, rootMargin: '0px 0px -40px 0px' });
  const sel = '.fc,.ty,.hj,.gi,.hc,.hgh,.bn,.pst li,.hmc,.vd-f,#contact form,#pay h2,#contact h2';
  function scan() { document.querySelectorAll(sel).forEach(el => { if (el.dataset.rv) return; el.dataset.rv = 1; el.classList.add('rv'); io.observe(el); }); }
  let _sq; scan(); new MutationObserver(() => { cancelAnimationFrame(_sq); _sq = requestAnimationFrame(scan); }).observe(document.body, { childList: true, subtree: true });
})();

// تسخين كاش العروض: في الصفحات اللي مش بتحمّلها (الرئيسية والصور) نجيبها وقت الفراغ، فصفحة العروض والفنادق تفتح فورًا
(() => {
  if (window.__op || /offers|hotels/.test(location.pathname)) return;
  const cn = navigator.connection || {}; if (cn.saveData || /^(slow-2g|2g)$/.test(cn.effectiveType || '')) return;
  const warm = () => fetch(API + '?action=offers').then(r => r.json()).then(j => { if (j && j.offers) localStorage.setItem('hm_offers', JSON.stringify(j.offers)); }).catch(() => {});
  addEventListener('load', () => window.requestIdleCallback ? requestIdleCallback(warm, { timeout: 4000 }) : setTimeout(warm, 1500));
})();

// شريط تقدم التمرير
(()=>{const s=document.createElement('div');s.className='sp';document.body.appendChild(s);const u=()=>{const h=document.documentElement;s.style.transform='scaleX('+(h.scrollTop/Math.max(1,h.scrollHeight-h.clientHeight))+')'};addEventListener('scroll',u,{passive:true});u()})();

// ===== تثبيت الموقع كتطبيق (PWA) =====
(() => {
  if ('serviceWorker' in navigator) addEventListener('load', () => navigator.serviceWorker.register('sw.js').catch(() => {}));
  const standalone = matchMedia('(display-mode:standalone)').matches || navigator.standalone;
  if (standalone) return;
  const ios = /iphone|ipad|ipod/i.test(navigator.userAgent) && !/crios|fxios/i.test(navigator.userAgent);
  let ev = null;
  const hid = () => { try { return Date.now() - Number(localStorage.getItem('hm_ia') || 0) < 7 * 864e5; } catch (e) { return false; } };
  function show() {
    if (hid() || document.getElementById('ia')) return;
    const d = document.createElement('div'); d.id = 'ia'; d.setAttribute('role', 'dialog'); d.setAttribute('aria-label', 'تثبيت التطبيق');
    d.innerHTML = '<img src="images/icon-192.png?v=2" alt="" width="48" height="48"><div class="it"><b>ثبّت تطبيق خُطى</b><small>' + (ios && !ev ? 'اضغط زر المشاركة ثم «إضافة إلى الشاشة الرئيسية»' : 'افتح الموقع كتطبيق من شاشة موبايلك، بدون متجر') + '</small></div>' + (ev ? '<button type="button" class="ib">تثبيت</button>' : '') + '<button type="button" class="ix" aria-label="إغلاق">✕</button>';
    document.body.appendChild(d); requestAnimationFrame(() => d.classList.add('on'));
    d.querySelector('.ix').onclick = () => { try { localStorage.setItem('hm_ia', Date.now()); } catch (e) {} d.remove(); };
    const b = d.querySelector('.ib'); if (b) b.onclick = async () => { ev.prompt(); await ev.userChoice.catch(() => {}); ev = null; d.remove(); };
  }
  addEventListener('beforeinstallprompt', e => { e.preventDefault(); ev = e; setTimeout(show, 3500); });
  addEventListener('appinstalled', () => { const d = document.getElementById('ia'); if (d) d.remove(); });
  if (ios) setTimeout(show, 5000);
})();

// ===== زر تحميل التطبيق =====
// ملف الأندرويد: ارفع khuta.apk جنب index.html. لو مش موجود، الزر بيثبّت التطبيق من المتصفح (PWA).
const APK_FILE = 'khuta.apk';
(() => {
  const b = document.getElementById('dl'); if (!b) return;
  const b2 = document.getElementById('dl2'), m = document.getElementById('dlm');
  const ua = navigator.userAgent, android = /android/i.test(ua), ios = /iphone|ipad|ipod/i.test(ua);
  const done = matchMedia('(display-mode:standalone)').matches || navigator.standalone;
  let ev = null, apk = false;
  const say = t => { m.textContent = t; m.hidden = !t; };
  const set = t => { b.textContent = t; };
  if (done) { set('التطبيق مثبّت عندك ✓'); b.disabled = true; return; }
  addEventListener('beforeinstallprompt', e => { ev = e; if (android && apk && b2) b2.hidden = false; if (!android) set('ثبّت التطبيق'); });
  if (android) { set('تحميل التطبيق لأندرويد'); fetch(APK_FILE, { method: 'HEAD' }).then(r => { apk = r.ok && Number(r.headers.get('content-length')) > 1000000; if (apk && ev && b2) b2.hidden = false; }).catch(() => {}); }
  else if (ios) set('تثبيت على آيفون');
  else set('ثبّت التطبيق');
  async function pwa() {
    if (ev) { ev.prompt(); await ev.userChoice.catch(() => {}); ev = null; return; }
    if (ios) say('من سفاري: اضغط زر المشاركة (المربع والسهم) ثم «إضافة إلى الشاشة الرئيسية».');
    else say('افتح الموقع من متصفح كروم على موبايلك، وهتلاقي خيار «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية» من قايمة المتصفح.');
  }
  b.onclick = () => {
    if (android && apk) {
      const a = document.createElement('a'); a.href = APK_FILE; a.download = 'khuta.apk'; document.body.appendChild(a); a.click(); a.remove();
      say('بعد التحميل افتح الملف واضغط «تثبيت». لو ظهرت رسالة أمان، اسمح بالتثبيت من هذا المصدر (إعدادات ← السماح بالتثبيت من هذا المتصفح).');
    } else pwa();
  };
  if (b2) b2.onclick = pwa;
})();

// القايمة على الموبايل: بنوصّل الصفحة الحالية لنص الشاشة عشان ما تبقاش مقصوصة
(() => { const a = document.querySelector('.nv a[aria-current]'), n = document.querySelector('.nv'); if (a && n && n.scrollWidth > n.clientWidth) n.scrollLeft = a.offsetLeft - (n.clientWidth - a.offsetWidth) / 2; })();
