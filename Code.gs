// ===== خُطى للحج والعمرة — الخلفية (Apps Script) =====
// الخطوات: افتح Google Sheet جديد > Extensions > Apps Script > الصق الملف ده
// غيّر OWNER_PASS تحت، ثم شغّل الدالة setup() مرة واحدة، ثم Deploy > New deployment > Web app
// (Execute as: Me — Who has access: Anyone)
const OWNER_USER = 'admin';
const OWNER_PASS = 'غيّر-كلمة-السر-دي-قبل-التشغيل';
const OWNER_NAME = 'المدير الرئيسي';
const NOTIFY_EMAIL = ''; // اختياري: إيميل يوصله تنبيه عند كل طلب جديد

const COLS = {
  Offers: ['id','title','category','priceFrom','price','details','hotel','stars','city','airline','duration','image','status','updatedBy','updatedAt'],
  Leads: ['id','time','name','phone','governorate','service','people','travelDate','payment','notes','status','account'],
  Users: ['username','name','role','salt','hash','active','created','phone','email'],
  Log: ['time','user','action','offerId','data'],
  Favs: ['username','ids'],
  Live: ['key','value'],
  Winners: ['اسم العميل','الفرع','المجموعه','تاريخ الاشتراك','المجاني','الجائزة']
};

function setup() {
  const ss = SpreadsheetApp.getActive();
  Object.keys(COLS).forEach(n => {
    let s = ss.getSheetByName(n) || ss.insertSheet(n);
    if (s.getLastRow() === 0) s.appendRow(COLS[n]);
    else { const h = s.getRange(1, 1, 1, s.getLastColumn()).getValues()[0]; COLS[n].filter(c => !h.includes(c)).forEach((c, i) => s.getRange(1, h.length + i + 1).setValue(c)); } // يضيف أي عمود جديد
  });
  // أعمدة نص: عشان أرقام الموبايل ما يتشالش منها الصفر اللي في الأول
  sh('Users').getRange('A:A').setNumberFormat('@');  // اسم المستخدم (إيميل أو موبايل)
  sh('Favs').getRange('A:A').setNumberFormat('@');
  sh('Leads').getRange('D:D').setNumberFormat('@');  // موبايل الطلبات
  sh('Leads').getRange('L:L').setNumberFormat('@');  // account
  CacheService.getScriptCache().removeAll(['h_Offers','h_Leads','h_Users','h_Log','h_Favs','h_Live','h_Winners']);
  if (!rows('Users').length) addUserRow(OWNER_USER, OWNER_NAME, 'owner', OWNER_PASS);
  if (!rows('Offers').length) seed();
}

// لو نسيت كلمة سر المدير أو غيّرت OWNER_PASS بعد setup(): غيّرها فوق ثم شغّل الدالة دي مرة واحدة
function resetOwnerPassword() {
  addUserRow(OWNER_USER, OWNER_NAME, 'owner', OWNER_PASS);
  CacheService.getScriptCache().remove('f_' + OWNER_USER); bustU(); // يفك قفل المحاولات الغلط
}

// ---------- أدوات (نسخة سريعة) ----------
const now = () => new Date().toISOString();
const SS = SpreadsheetApp.getActive(), CC = CacheService.getScriptCache(), _sh = {};
const sh = n => _sh[n] || (_sh[n] = SS.getSheetByName(n));
const TTL = 21600; // 6 ساعات — الكاش بيتمسح لوحده مع أي تعديل (bust) أو تعديل يدوي في الشيت (onEdit)

// كاش بيقسّم القيم الكبيرة (حد الكاش 100KB للقيمة) — عشان العروض ما تقعش في الشيت كل مرة
function cget(k) {
  const m = CC.get(k); if (m === null) return null;
  if (m.slice(0, 2) !== '#n') return m;
  const n = +m.slice(2), keys = []; for (let i = 0; i < n; i++) keys.push(k + '.' + i);
  const p = CC.getAll(keys); let s = '';
  for (let i = 0; i < n; i++) { const x = p[k + '.' + i]; if (x == null) return null; s += x; }
  return s;
}
function cput(k, v, t) {
  try {
    const L = 30000; if (v.length <= L) { CC.put(k, v, t); return; }
    const o = {}, n = Math.ceil(v.length / L); for (let i = 0; i < n; i++) o[k + '.' + i] = v.slice(i * L, (i + 1) * L);
    CC.putAll(o, t); CC.put(k, '#n' + n, t);
  } catch (x) {}
}
const bust = () => CC.removeAll(['pub']);   // يمسح كاش صفحة الزوار بعد أي تعديل
const bustU = () => CC.remove('uidx');      // يمسح كاش المستخدمين

function heads(n) { // عناوين الأعمدة (كاش) — بتتأكد من عدد الأعمدة عشان لو اتضاف عمود
  const s = sh(n), lc = s.getLastColumn(), k = 'h_' + n, j = CC.get(k);
  if (j) { const h = JSON.parse(j); if (h.length === lc) return h; }
  const h = s.getRange(1, 1, 1, lc).getValues()[0]; CC.put(k, JSON.stringify(h), TTL); return h;
}
function table(n) { const s = sh(n), v = s.getDataRange().getValues(), h = v.shift(); return { s, h, v }; }
function rows(n, key, test) { // قراءة مرة واحدة، وفلترة قبل بناء الكائنات (أسرع بكتير)
  const s = sh(n), lr = s.getLastRow(), lc = s.getLastColumn(), res = [];
  if (lr < 2) return res;
  const v = s.getRange(1, 1, lr, lc).getValues(), h = v[0], ki = key ? h.indexOf(key) : -1;
  for (let i = 1; i < v.length; i++) {
    const r = v[i]; if (ki >= 0 && !test(r[ki])) continue;
    const o = {}; for (let c = 0; c < h.length; c++) o[h[c]] = r[c]; res.push(o);
  }
  return res;
}
function findRow(s, ki, val, lr) { // رقم الصف (من 1) أو 0 — بحث سريع بدل قراءة العمود كله
  if (lr < 2) return 0;
  const rg = s.getRange(2, ki + 1, lr - 1, 1), f = rg.createTextFinder(String(val)).matchEntireCell(true).matchCase(true).findNext();
  if (f) return f.getRow();
  const i = rg.getValues().findIndex(r => String(r[0]) === String(val)); return i >= 0 ? i + 2 : 0;
}
function upsert(n, key, o, fix) { // يقرأ الصف المطلوب بس، ويرجّع الصف القديم
  const s = sh(n), h = heads(n), lc = h.length, lr = s.getLastRow(), ki = h.indexOf(key);
  const at = findRow(s, ki, o[key], lr), cur = at ? s.getRange(at, 1, 1, lc).getValues()[0] : null;
  const old = cur ? Object.fromEntries(h.map((k, c) => [k, cur[c]])) : null;
  if (fix) fix(old, o);
  const row = h.map((k, c) => o[k] !== undefined ? o[k] : (cur ? cur[c] : ''));
  if (at) s.getRange(at, 1, 1, row.length).setValues([row]); else s.appendRow(row);
  return old;
}
function append(n, o) { const h = heads(n); sh(n).appendRow(h.map(k => o[k] !== undefined ? o[k] : '')); } // إضافة صف جديد من غير أي بحث
function log(user, action, offerId, data) { sh('Log').appendRow([now(), user, action, offerId || '', JSON.stringify(data || '')]); }
function hash(p, s) { return Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, s + p).map(b => ('0' + (b & 255).toString(16)).slice(-2)).join(''); }
function addUserRow(username, name, role, pass, phone, email) {
  const salt = Utilities.getUuid(), o = { username, name, role, salt, hash: hash(pass, salt), active: true };
  if (phone !== undefined) o.phone = phone ? "'" + phone : ''; // الأبوستروف عشان الشيت ما يشيلش الصفر من أول الرقم
  if (email !== undefined) o.email = email || '';
  upsert('Users', 'username', o, (old, n) => { n.created = old && old.created ? old.created : now(); }); // تاريخ التسجيل (بيتحفظ أول مرة بس)
  bustU();
}
const phoneKey = v => normId(String(v == null ? '' : v).replace(/[^\d+]/g, ''));
const out = o => ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);

// يوحّد المعرّف: إيميل -> حروف صغيرة، موبايل -> أرقام بس بصيغة 01xxxxxxxxx، غير كده يرجّعه زي ما هو (زي admin)
function normId(v) {
  v = String(v || '').trim();
  if (v.includes('@')) return v.toLowerCase();
  if (/^\+?[\d\s\-()]{8,20}$/.test(v)) {
    let d = v.replace(/\D/g, '');
    if (d.startsWith('0020')) d = '0' + d.slice(4);
    else if (d.startsWith('20') && d.length === 12) d = '0' + d.slice(2);
    else if (/^1[0125]\d{8}$/.test(d)) d = '0' + d;
    return d;
  }
  return v;
}

// ---------- الدخول ----------
function users() { // فهرس المستخدمين في الكاش: بدل قراءة شيت Users في كل دخول/تسجيل/طلب
  const j = cget('uidx'); if (j) return JSON.parse(j);
  const l = rows('Users').map(x => ({ username: String(x.username), name: x.name, role: x.role, salt: x.salt, hash: x.hash, active: x.active === true,
    created: x.created ? String(x.created) : '', phone: x.phone ? phoneKey(x.phone) : '', email: x.email ? String(x.email).toLowerCase() : '' }));
  cput('uidx', JSON.stringify(l), TTL); return l;
}
function userOf(u) { const x = users().find(x => x.username === String(u) && x.active); return x ? { username: x.username, name: x.name, role: x.role } : null; }
function auth(token, ownerOnly, anyRole) {
  const u = token && CC.get('s_' + token);
  if (!u) throw new Error('سجّل الدخول من جديد');
  const user = userOf(u);
  if (!user) throw new Error('الحساب موقوف');
  if (!anyRole && user.role === 'visitor') throw new Error('غير مسموح');
  if (ownerOnly && user.role !== 'owner') throw new Error('الصلاحية للمدير الرئيسي فقط');
  return user;
}
function login(u, p) {
  u = normId(u); const k = 'f_' + u.toLowerCase(), lu = u.toLowerCase();
  if (Number(CC.get(k) || 0) >= 5) throw new Error('محاولات كتير. جرّب بعد 10 دقايق');
  const user = users().find(x => x.active && (x.username.toLowerCase() === lu || (x.phone && x.phone === u) || (x.email && x.email === lu)));
  if (!user || user.hash !== hash(p, user.salt)) { CC.put(k, String(Number(CC.get(k) || 0) + 1), 600); throw new Error('بيانات الدخول غلط'); }
  const token = Utilities.getUuid() + Utilities.getUuid();
  CC.put('s_' + token, user.username, 21600);
  return { token, name: user.name, role: user.role };
}

// ---------- أدوات الأداء ----------
function onEdit() { CC.removeAll(['pub', 'win', 'live', 'uidx']); } // أي تعديل يدوي في الشيت يمسح الكاش فيظهر فورًا
function warm() { // بيسخّن الكاش: العروض والفائزين والبث والمستخدمين
  doGet({ parameter: {} }); doGet({ parameter: { action: 'winners' } }); doGet({ parameter: { action: 'live' } }); users();
}
function installTriggers() { // شغّلها مرة واحدة: بتسخّن الكاش كل ساعة، فأول زائر ما يستناش
  ScriptApp.getProjectTriggers().filter(t => t.getHandlerFunction() === 'warm').forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('warm').timeBased().everyHours(1).create(); warm();
}


// ---------- إشعارات العروض الجديدة (Firebase Cloud Messaging) ----------
// الإعداد مرة واحدة: الصق محتوى ملف الـ Service Account (JSON) في Project Settings > Script properties باسم FCM_SA
function fcmToken_() {
  const c = CC.get('fcm_tok'); if (c) return c;
  const raw = PropertiesService.getScriptProperties().getProperty('FCM_SA'); if (!raw) return null;
  const sa = JSON.parse(raw), t = Math.floor(Date.now() / 1000), b = s => Utilities.base64EncodeWebSafe(s).replace(/=+$/, '');
  const head = b(JSON.stringify({ alg: 'RS256', typ: 'JWT' })), claim = b(JSON.stringify({ iss: sa.client_email, scope: 'https://www.googleapis.com/auth/firebase.messaging', aud: 'https://oauth2.googleapis.com/token', iat: t, exp: t + 3600 }));
  const sig = Utilities.base64EncodeWebSafe(Utilities.computeRsaSha256Signature(head + '.' + claim, sa.private_key)).replace(/=+$/, '');
  const r = UrlFetchApp.fetch('https://oauth2.googleapis.com/token', { method: 'post', muteHttpExceptions: true, payload: { grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: head + '.' + claim + '.' + sig } });
  const j = JSON.parse(r.getContentText()); if (!j.access_token) throw new Error('FCM auth: ' + r.getContentText().slice(0, 200));
  CC.put('fcm_tok', j.access_token, 3300); return j.access_token;
}
function pushOffer(o) { // بيبعت إشعار لكل اللي مثبّتين التطبيق — مرة واحدة بس لكل عرض
  try {
    if (!o || !o.id) return; const P = PropertiesService.getScriptProperties(), pk = 'p_' + o.id;
    if (P.getProperty(pk)) return;
    const tok = fcmToken_(); if (!tok) return;
    const pid = JSON.parse(P.getProperty('FCM_SA')).project_id, price = o.priceFrom || o.price;
    const body = String(o.title || 'عرض جديد').slice(0, 120) + (price ? ' — ' + price + (/^\d+$/.test(String(price)) ? ' ج.م' : '') : '');
    const res = UrlFetchApp.fetch('https://fcm.googleapis.com/v1/projects/' + pid + '/messages:send', { method: 'post', contentType: 'application/json', headers: { Authorization: 'Bearer ' + tok }, muteHttpExceptions: true,
      payload: JSON.stringify({ message: { topic: 'offers', notification: { title: 'عرض جديد من خُطى 🕋', body }, data: { type: 'offer', offerId: String(o.id) }, android: { priority: 'HIGH', notification: { channel_id: 'offers' } } } }) });
    if (res.getResponseCode() === 200) P.setProperty(pk, '1'); else log('system', 'push-fail', o.id, res.getContentText().slice(0, 300));
  } catch (e) { try { log('system', 'push-error', o && o.id, String(e).slice(0, 300)); } catch (x) {} }
}
function testPush() { pushOffer({ id: 'test-' + Date.now(), title: 'إشعار تجريبي من خُطى' }); } // شغّلها من المحرر عشان تجرّب

// ---------- البث المباشر (ورقة Live: cfg عام، whip سري) ----------
const liveKV = k => { if (!sh('Live')) return ''; const r = rows('Live').find(x => x.key === k); return r ? String(r.value) : ''; };
function liveCfg() { try { return JSON.parse(liveKV('cfg') || '{}'); } catch (e) { return {}; } }

// ---------- الواجهة العامة ----------
function doGet(e) {
  const act = e && e.parameter && e.parameter.action, J = s => ContentService.createTextOutput(s).setMimeType(ContentService.MimeType.JSON);
  if (act === 'winners') { // فائزو التيسير (ورقة Winners)
    let w = cget('win');
    if (!w) {
      const list = !sh('Winners') ? [] : rows('Winners').filter(r => r['اسم العميل']).map(r => ({ 'اسم العميل': r['اسم العميل'], 'المجموعه': r['المجموعه'], 'المجاني': r['المجاني'], 'الجائزة': r['الجائزة'] }));
      w = JSON.stringify({ winners: list }); cput('win', w, TTL);
    }
    return J(w);
  }
  if (act === 'live') { // بيانات البث (بدون الـ WHIP السري)
    let l = cget('live'); if (!l) { l = JSON.stringify({ live: liveCfg() }); cput('live', l, 60); }
    return J(l);
  }
  let j = cget('pub');
  if (!j) { j = JSON.stringify({ offers: rows('Offers', 'status', v => v === 'active').map(o => { delete o.updatedBy; return o; }) }); cput('pub', j, TTL); }
  return J(j);
}

function doPost(e) {
  try {
    const d = JSON.parse(e.postData.contents);
    switch (d.action) {
      case 'login': return out(login(d.u, d.p));
      case 'register': {
        const c = CacheService.getScriptCache(), n = Number(c.get('reg') || 0);
        if (n >= 120) throw new Error('حاول مرة تانية بعد شوية');
        const name = String(d.name || '').trim().slice(0, 60), username = String(d.username || '').trim().toLowerCase();
        const phone = phoneKey(d.phone), email = String(d.email || '').trim().toLowerCase();
        if (name.length < 2) throw new Error('اكتب اسمك');
        if (!/^(?=.*[a-z])[a-z0-9_.]{3,20}$/.test(username)) throw new Error('اليوزر نيم: من 3 لـ 20 حرف إنجليزي أو أرقام أو _ أو .');
        if (!/^\d{8,15}$/.test(phone)) throw new Error('اكتب رقم موبايل صحيح');
        if (email && !(/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email) && email.length <= 80)) throw new Error('الإيميل مش بصيغة صحيحة');
        if (String(d.password || '').length < 8) throw new Error('كلمة السر 8 حروف أو أكتر');
        users().forEach(x => {
          const un = x.username.toLowerCase();
          if (un === username) throw new Error('اليوزر نيم ده مستخدم، اختار غيره');
          if (un === phone || x.phone === phone) throw new Error('الرقم ده مسجّل قبل كده. سجّل دخول');
          if (email && (un === email || x.email === email)) throw new Error('الإيميل ده مسجّل قبل كده');
        });
        c.put('reg', String(n + 1), 3600);
        addUserRow(username, name, 'visitor', d.password, phone, email);
        if (NOTIFY_EMAIL) try { MailApp.sendEmail(NOTIFY_EMAIL, 'حساب زائر جديد على الموقع', name + ' — ' + phone + (email ? ' — ' + email : '')); } catch (x) {}
        return out({ ok: true });
      }
      case 'favs': case 'toggleFav': {
        const u = auth(d.token, false, true), fk = 'fv_' + u.username; let cs = CC.get(fk), set;
        if (cs !== null) set = new Set(cs ? cs.split(',') : []);
        else { const r0 = rows('Favs', 'username', v => String(v) === u.username)[0]; set = new Set(r0 && r0.ids ? String(r0.ids).split(',') : []); CC.put(fk, [...set].join(','), TTL); }
        if (d.action === 'toggleFav') { const id = String(d.id || '').replace(/[^\w-]/g, '').slice(0, 40); if (id) { set.has(id) ? set.delete(id) : set.add(id); } const s = [...set].slice(0, 100).join(','); upsert('Favs', 'username', { username: u.username, ids: s }); CC.put(fk, s, TTL); }
        return out({ ids: [...set] });
      }
      case 'myLeads': { const u = auth(d.token, false, true); return out({ leads: rows('Leads', 'account', v => String(v) === u.username).map(x => ({ time: x.time, service: x.service, status: x.status })).reverse() }); }
      case 'lead': {
        if (d.website) return out({ ok: true }); // فخ للروبوتات
        let acc = ''; try { if (d.token) acc = auth(d.token, false, true).username; } catch (x) {}
        const name = String(d.name || '').trim().slice(0, 100), phone = String(d.phone || '').replace(/[^\d+]/g, '').slice(0, 20);
        if (name.length < 2 || phone.length < 8) throw new Error('اكتب الاسم ورقم الموبايل صح');
        const L = o => String(o || '').slice(0, 300);
        append('Leads', { id: Utilities.getUuid(), time: now(), name, phone, governorate: L(d.governorate), service: L(d.service), people: L(d.people), travelDate: L(d.travelDate), payment: L(d.payment), notes: L(d.notes), status: 'جديد', account: acc });
        if (NOTIFY_EMAIL) try { MailApp.sendEmail(NOTIFY_EMAIL, 'طلب جديد من الموقع', name + ' — ' + phone + ' — ' + L(d.service)); } catch (x) {}
        return out({ ok: true });
      }
      case 'allOffers': auth(d.token); return out({ offers: rows('Offers') });
      case 'saveOffer': {
        const u = auth(d.token), o = d.offer;
        if (!String(o.title || '').trim()) throw new Error('اكتب عنوان العرض');
        o.id = o.id || Utilities.getUuid(); o.updatedBy = u.username; o.updatedAt = now();
        const old = upsert('Offers', 'id', o, (old, n) => { if (u.role !== 'owner') n.status = old ? old.status : 'active'; }); // الموظف ما يغيّرش الإخفاء
        bust(); log(u.username, old ? 'edit' : 'add', o.id, { before: old, after: o });
        if (!old && o.status === 'active') pushOffer(o); // عرض جديد ظاهر → إشعار
        return out({ ok: true, id: o.id });
      }
      case 'patchOffers': { // تعديل/إخفاء عدة عروض دفعة واحدة (قراءة وكتابة واحدة بس)
        const u = auth(d.token), items = (d.items || []).slice(0, 60), OK = ['title', 'category', 'priceFrom', 'price', 'details', 'hotel', 'stars', 'city', 'airline', 'duration', 'image', 'status'];
        if (items.some(it => it.status !== undefined) && u.role !== 'owner') throw new Error('الصلاحية للمدير الرئيسي فقط');
        const lock = LockService.getScriptLock(); lock.waitLock(15000);
        try {
          const t = table('Offers'), ix = k => t.h.indexOf(k), pos = {}; let n = 0;
          t.v.forEach((r, i) => pos[String(r[ix('id')])] = i);
          items.forEach(it => {
            const i = pos[String(it.id)]; if (i === undefined) return;
            OK.forEach(k => { if (it[k] === undefined) return; if (k === 'status' && it[k] !== 'active' && it[k] !== 'hidden') return; t.v[i][ix(k)] = it[k]; });
            t.v[i][ix('updatedBy')] = u.username; t.v[i][ix('updatedAt')] = now(); n++;
          });
          if (n) t.s.getRange(2, 1, t.v.length, t.h.length).setValues(t.v);
          bust(); log(u.username, 'patch', '', JSON.stringify(items).slice(0, 4000));
          return out({ ok: true, n });
        } finally { lock.releaseLock(); }
      }
      case 'deleteOffers': { // حذف نهائي (المدير الرئيسي بس) — بيتسجّل في Log بكل بيانات العرض المحذوف
        const u = auth(d.token, true), ids = (d.ids || []).slice(0, 60).map(String);
        if (!ids.length) throw new Error('مفيش عروض محددة');
        const lock = LockService.getScriptLock(); lock.waitLock(15000);
        try {
          const t = table('Offers'), ix = t.h.indexOf('id'), del = [];
          t.v.forEach((r, i) => { if (ids.includes(String(r[ix]))) del.push(i); });
          const gone = del.map(i => Object.fromEntries(t.h.map((k, c) => [k, t.v[i][c]])));
          del.reverse().forEach(i => t.s.deleteRow(i + 2));
          bust(); log(u.username, 'delete', '', JSON.stringify(gone).slice(0, 40000));
          return out({ ok: true, n: del.length });
        } finally { lock.releaseLock(); }
      }
      case 'setStatus': {
        const u = auth(d.token, true);
        const was = upsert('Offers', 'id', { id: d.id, status: d.status, updatedBy: u.username, updatedAt: now() }); bust();
        if (d.status === 'active' && was && was.status !== 'active') pushOffer(was); // عرض كان مخفي واتنشر → إشعار (مرة واحدة بس)
        log(u.username, d.status === 'active' ? 'show' : 'hide', d.id); return out({ ok: true });
      }
      case 'leads': auth(d.token); return out({ leads: rows('Leads').reverse() });
      case 'leadStatus': auth(d.token); upsert('Leads', 'id', { id: d.id, status: d.status }); return out({ ok: true });
      case 'users': auth(d.token, true); return out({ users: users().filter(u => u.role !== 'visitor').map(u => ({ username: u.username, name: u.name, role: u.role, active: u.active })) });
      case 'visitors': auth(d.token, true); return out({ visitors: users().filter(u => u.role === 'visitor').map(u => ({ username: u.username, name: u.name, active: u.active, created: u.created || '' })).reverse() }); // الأحدث الأول
      case 'addUser': {
        const u = auth(d.token, true);
        if (!/^[a-zA-Z0-9_.@-]{3,40}$/.test(d.username) || String(d.password).length < 8) throw new Error('اسم المستخدم 3 حروف إنجليزي أو أكتر، وكلمة السر 8 أو أكتر');
        if (users().some(x => x.username === d.username)) throw new Error('اسم المستخدم موجود');
        addUserRow(d.username, d.name, 'staff', d.password); log(u.username, 'addUser', '', d.username); return out({ ok: true });
      }
      case 'setActive': {
        const u = auth(d.token, true);
        if (d.username === u.username) throw new Error('مينفعش توقف حسابك');
        upsert('Users', 'username', { username: d.username, active: !!d.active }); bustU(); log(u.username, 'setActive', '', d); return out({ ok: true });
      }
      case 'liveGet': auth(d.token); return out({ live: liveCfg(), whip: liveKV('whip') });
      case 'liveSave': {
        const u = auth(d.token), v = d.live || {}, S = (x, n) => String(x || '').trim().slice(0, n);
        const cfg = { status: ['off', 'soon', 'live', 'ended'].includes(v.status) ? v.status : 'off', url: S(v.url, 600), title: S(v.title, 100), desc: S(v.desc, 200), when: S(v.when, 80), note: S(v.note, 200), updatedAt: now() };
        if (cfg.url && !/^https:\/\//i.test(cfg.url.replace(/^[^h]*(?=https)/i, ''))) throw new Error('اللينك لازم يبدأ بـ https');
        upsert('Live', 'key', { key: 'cfg', value: JSON.stringify(cfg) });
        if (d.whip !== undefined) upsert('Live', 'key', { key: 'whip', value: S(d.whip, 500) });
        CC.remove('live'); log(u.username, 'live', '', { status: cfg.status, title: cfg.title }); return out({ ok: true });
      }
      default: throw new Error('طلب غير معروف');
    }
  } catch (err) { return out({ error: err.message }); }
}

// ---------- بيانات مبدئية من الصفحات القديمة ----------
function seed() {
  const note = '\nالأسعار للنصف الأول من شهر 9 حسب معامل ريال 13.4 جنيه — اسأل عن الطيران والإضافات.';
  const O = (title, category, priceFrom, price, details, hotel, stars, city, airline, duration) =>
    upsert('Offers', 'id', { id: Utilities.getUuid(), title, category, priceFrom, price, details, hotel, stars, city, airline, duration, image: '', status: 'active', updatedBy: 'seed', updatedAt: now() });
  const city = 'مكة والمدينة', madina = 'المدينة: نسك المدينة / درة الإيمان / طيبة هيلز — 3 ليالي\n';
  octoberOffers();
  [[1000, 24], [1250, 24], [1500, 24], [2000, 12], [2500, 12], [3000, 12], [4000, 12, 'جولد'], [5000, 12, 'بلاتينيوم']].forEach(a => {
    const f = n => n.toLocaleString('en-US');
    O('عمرة التيسير' + (a[2] ? ' ' + a[2] : '') + ' — ' + f(a[0]) + ' شهريًا', 'tayseer', a[0] * a[1], f(a[0]) + ' ج.م شهريًا × ' + a[1] + ' شهر', 'الإجمالي: ' + f(a[0] * a[1]) + ' ج.م\nبدون مقدم وبدون فوائد وبدون مصاريف إدارية\nقرعة كل 3 شهور: ' + (a[1] === 24 ? '8 قرعات' : '4 قرعات') + ' خلال المدة، واسمك بيطلع في واحدة منها\nتختار الوقت والبرنامج وتدفع الفرق بين إجمالي أقساطك وسعر البرنامج\nالسفر بسعر الموسم كاش وقتها\nكل المشتركين يدخلون سحب عمرة مجانية', '', '', city, '', '7 أو 10 أو 15 يوم');
  });
  O('تيسير شعبان ورمضان', 'tayseer', 42000, '3,500 ج.م شهريًا × 12 شهر', 'الإجمالي: 42,000 ج.م', '', '', city, '', '');
  O('تثبيت سعر رمضان', 'tayseer', 45000, '45,000 ج.م (بدون تذاكر الطيران)', 'سعر ثابت لرمضان', '', '', city, '', '');
  O('الحج السياحي', 'hajj', 395000, 'من 395,000 إلى 650,000 ج.م', 'عدة مستويات وبرامج بتفاصيل مختلفة للإقامة والقرب من الحرم. (حدّث التفاصيل من لوحة التحكم)', '', '', city, '', '');
  O('الحج الميسر', 'hajj', 0, 'اسأل عن السعر', 'برنامج حج ميسر بخدمات متكاملة وخيارات متعددة. (حدّث الأسعار من لوحة التحكم)', '', '', city, '', '');
  O('الحج الميسر بالتقسيط', 'hajj', 0, 'تقسيط حتى 120,000 ج.م', 'قسّط جزءًا من سعر أي برنامج حج على 24 شهرًا بواقع 5,000 ج.م شهريًا، وادفع باقي السعر مقدمًا.', '', '', city, '', '');
}

// ---------- عروض أكتوبر (من الفلايرات) ----------
// لو شغّلت setup() قبل كده: شغّل octoberOffers() مرة واحدة بس، وأخفي العروض القديمة من لوحة التحكم
function octoberOffers() {
  const ex = {}; rows('Offers').forEach(o => ex[o.title] = o.id);
  const mk = 'مكة: قصر العليان أو أبراج القصواء أو النخبة 1 — 11 ليلة', md = 'المدينة: نسك المدينة أو وردة الريان أو طيبة هيلز — 3 ليالي';
  const T = (d, img, air, flight, p, mkt) => ({
    title: 'رحلة ' + d + ' أكتوبر — ' + air, category: 'cash', priceFrom: p[0], price: 'تبدأ من ' + p[0].toLocaleString('en-US') + ' ج.م',
    details: ['الطيران: ' + air + ' (' + flight + ')', 'مستوى ريع بخش (اقتصادي بالمواصلات)', mkt || mk, md, 'رباعي: ' + p[0], 'ثلاثي: ' + p[1], 'ثنائي: ' + p[2], 'سينجل: ' + p[3], 'طفل: ' + p[4], 'رضيع: ' + p[5]].join('\n'),
    airline: air, duration: '14 يوم', image: 'images/' + img + '.jpg' });
  [T(9, 'oct-9', 'الطيران السعودي', 'مكة أولًا: برج - جدة - برج', [40600, 43600, 49200, 64200, 31600, 17500], 'مكة: قصر العليان — 11 ليلة'),
   T(17, 'oct-17', 'إير كايرو', 'مدينة مباشر: برج - مدينة - جدة - برج', [41900, 44900, 50900, 65500, 32900, 17500]),
   T(26, 'oct-26', 'الطيران السعودي', 'مكة أولًا: برج - جدة - برج', [40600, 43600, 49200, 64200, 31600, 17500]),
   T(31, 'oct-31', 'إير كايرو', 'مدينة أولًا: برج - جدة - برج', [39900, 42900, 48500, 63500, 30900, 17500])
  ].forEach(o => {
    if (ex[o.title]) upsert('Offers', 'id', Object.assign({ id: ex[o.title], updatedBy: 'seed', updatedAt: now() }, o)); // يحدّث العرض الموجود (التفاصيل والصورة) من غير ما يغيّر الإخفاء
    else upsert('Offers', 'id', Object.assign({ id: Utilities.getUuid(), hotel: '', stars: '', city: 'مكة والمدينة', status: 'active', updatedBy: 'seed', updatedAt: now() }, o));
  });
  bust();
}

// ===== برامج الحج لموسم 1448هـ =====
// شغّل الدالة دي مرة واحدة من المحرّر (Run). آمنة لو اتشغّلت تاني: بتحدّث نفس العروض (بنفس الـ id) ومابتكررهاش، ومابتغيّرش حالة الإخفاء.
function hajj1448Offers() {
  const ex = {}; rows('Offers').forEach(o => ex[o.id] = 1);
  const B = 'إفطار + عشاء', OB = 'إفطار + عشاء — أوبن بوفيه', F = 'إفطار + غداء + عشاء + مشروبات + فاكهة + عصائر';
  const MED = 'المدينة المنورة: نسك المدينة أو ما يماثله (المنطقة المركزية)', AZ = 'مكة المكرمة: عمارات فندقية فاخرة (العزيزية أو ما يماثلها)';
  const MN = 'المناسك: مخيمات فاخرة بعرفات ومنى', MNA = 'المناسك: مخيمات مكيفة فاخرة بعرفات ومنى';
  const ZM = 'مكة المكرمة: أنجم أو بولمان زمزم على بلاط الحرم', RAIL = 'الانتقال من مكة إلى المدينة بقطار الحرمين السريع أو العكس';
  const S = (place, d, meal) => place + ' — ' + d + ' (' + meal + ')';
  const P = (n, title, price, fee, land, lines, hotel) => ({
    id: 'hajj1448-' + n, title: 'حج 1448هـ — ' + title, category: 'hajj', priceFrom: price, price: price.toLocaleString('en-US') + ' ج.م للفرد',
    details: ['موسم الحج: 1448 هجريًا'].concat(lines, [
      'السعر للفرد في الغرفة الرباعية أو الخماسية ولا يشمل تذكرة ' + (land ? 'العبّارة' : 'الطيران'),
      'مبلغ جدية الحجز: ' + fee + ' جنيه + 150 جنيه رسوم إلكترونية لوزارة السياحة']).join('\n'),
    airline: land ? 'حج بري' : '', hotel: hotel || '', stars: '', city: 'مكة والمدينة', duration: 'حج 1448هـ', image: ''
  });
  [P(1, 'الحج البري · أقل فترة إقامة بالعزيزية (بدون تحسين)', 230000, '50,150', true, [
      S(MED, 'من 2 إلى 6 ذو الحجة', B), S(AZ, 'من 6 إلى 17 ذو الحجة', B), S(MN, 'من 8 إلى 13 ذو الحجة', F)]),
   P(2, 'الحج البري تحسين', 247000, '50,150', true, [
      S(MED, 'من 2 إلى 6 ذو الحجة', B), S(AZ, 'من 6 إلى 8 ذو الحجة', B), S(MN, 'من 8 إلى 13 ذو الحجة', F), S(ZM, 'من 15 إلى 21 ذو الحجة', 'إفطار فقط')]),
   P(3, 'حج اقتصادي · أقل فترة إقامة بالعزيزية (بدون تحسين)', 270000, '80,150', false, [
      S(MED, 'من 2 إلى 6 ذو الحجة', B), S(AZ, 'من 6 إلى 17 ذو الحجة', B), S(MN, 'من 8 إلى 13 ذو الحجة', F), RAIL]),
   P(4, 'حج اقتصادي · أقل فترة بالعزيزية وأطول فترة تحسين بعد الحج', 287000, '80,150', false, [
      S(MED, 'من 2 إلى 6 ذو الحجة', B), S(AZ, 'من 6 إلى 8 ذو الحجة', B), S(MN, 'من 8 إلى 13 ذو الحجة', F), S(ZM, 'من 15 إلى 21 ذو الحجة', 'إفطار فقط'), RAIL]),
   P(5, 'حج اقتصادي · أطول فترة تحسين (حج سياحي)', 287000, '80,150', false, [
      S('مكة المكرمة: بولمان زمزم أو أنجم أو ما يماثلها', 'من 25 ذو القعدة إلى 4 ذو الحجة', B), S(AZ, 'من 4 إلى 8 ذو الحجة', B),
      S(MNA, 'من 8 إلى 13 ذو الحجة', F), S(MED, 'من 14 إلى 17 ذو الحجة', B), RAIL]),
   P(6, 'حج اقتصادي · موسم كامل بمكة', 290000, '80,150', false, [
      S('مكة المكرمة: فندق أبراج القصواء أو ما يماثله', 'من 1 إلى 14 ذو الحجة', B), S(MN, 'من 8 إلى 13 ذو الحجة', F),
      S(MED, 'من 14 إلى 17 ذو الحجة', B), 'يشمل النقل للحرم والعودة', RAIL], 'أبراج القصواء أو ما يماثله'),
   P(7, 'حج سياحي مستوى ج', 395000, '120,150', false, [
      S('المدينة المنورة: أعمار رويال أو ما يماثله (المنطقة المركزية)', 'من 4 إلى 7 ذو الحجة', B), S('مكة المكرمة: فندق بالعزيزية قريب من المناسك', 'من 7 إلى 14 ذو الحجة', B),
      S(MNA, 'من 8 إلى 13 ذو الحجة', B), S('مكة المكرمة: بولمان زمزم أو أنجم أو ما يماثله', 'من 14 إلى 17 ذو الحجة', B), RAIL]),
   P(8, 'حج سياحي مستوى ب (يبعد 250 – 1250 متر عن الحرم)', 545000, '120,150', false, [
      S('المدينة المنورة: أعمار رويال أو ما يماثله (المنطقة المركزية)', 'من 1 إلى 4 ذو الحجة', OB), S('مكة المكرمة: فندق الشهداء أو رويال ماجستيك أو ما يماثله', 'من 4 إلى 14 ذو الحجة', OB),
      S(MNA, 'من 8 إلى 13 ذو الحجة', F), RAIL], 'الشهداء أو رويال ماجستيك'),
   P(9, 'حج سياحي مستوى أ (يبعد 50 – 250 متر عن الحرم)', 650000, '120,150', false, [
      S('المدينة المنورة: الحارثية أو ما يماثلها (المنطقة المركزية)', 'من 1 إلى 4 ذو الحجة', OB), S('مكة المكرمة: فندق الصفوة أو بولمان زمزم أو ما يماثله', 'من 4 إلى 14 ذو الحجة', OB),
      S(MNA, 'من 8 إلى 13 ذو الحجة', F), RAIL], 'الصفوة أو بولمان زمزم')
  ].forEach(o => {
    if (ex[o.id]) upsert('Offers', 'id', Object.assign({ updatedBy: 'seed', updatedAt: now() }, o));
    else upsert('Offers', 'id', Object.assign({ status: 'active', updatedBy: 'seed', updatedAt: now() }, o));
  });
  // يخفي عروض الحج القديمة (من seed) عشان ما تظهرش جنب برامج 1448. بتتخفي بس، مش بتتحذف، وتقدر تظهرها تاني من لوحة التحكم.
  const OLD = ['الحج السياحي', 'الحج الميسر', 'الحج الميسر بالتقسيط'];
  rows('Offers').filter(o => OLD.includes(String(o.title).trim()) && o.status === 'active').forEach(o =>
    upsert('Offers', 'id', { id: o.id, status: 'hidden', updatedBy: 'seed', updatedAt: now() }));
  bust();
}
