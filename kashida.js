// كشيدة (تطويل الحروف) للعناوين فقط: بتضيف "ـ" بين الحروف المتصلة بشكل تلقائي.
// لإيقافها: ضيف data-kashida="off" على <body>. ولاستثناء عنصر: ضيف data-nok عليه.
(() => {
  if (document.body && document.body.dataset.kashida === 'off') return;
  const DUAL = 'بتثجحخسشصضطظعغفقكلمنهيئ';           // حروف بتتصل من الجهتين
  const AR = /[\u0621-\u064A]/, MARK = /[\u064B-\u065F\u0670]/;
  const SEL = '.hero2 .tl span,.hero2 .sub,.hero2 .kick,.hero2 .pp,.ph h1,.ph p,main h2,main section h3,.hmc h3,.cta2 h2,.app h2,.vd-t h2,.pn h2,.hgh h3,footer b';
  const NOK = '[data-nok],.in,.mask';
  function word(w) {
    if (MARK.test(w) || w.includes('ـ')) return w;
    const ch = [...w], n = ch.filter(c => AR.test(c)).length; if (n < 3 || ch.some(c => !AR.test(c))) return w;
    const c = [];
    for (let i = 0; i < ch.length - 1; i++) {
      if (!DUAL.includes(ch[i])) continue;
      if (ch[i] === 'ل' && 'اأإآ'.includes(ch[i + 1])) continue;       // مفيش تطويل جوه «لا»
      if (i === 0 && ch.length < 4) continue;
      c.push(i);
    }
    if (!c.length) return w;
    const mid = Math.max(0, (ch.length - 1) * .4), i = c.reduce((a, b) => Math.abs(b - mid) < Math.abs(a - mid) ? b : a);
    ch.splice(i + 1, 0, 'ـ'.repeat(n >= 5 ? 2 : 1)); return ch.join('');
  }
  function run(root) {
    root.querySelectorAll(SEL).forEach(el => {
      if (el.dataset.k || el.closest(NOK)) return; el.dataset.k = 1;
      const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT); const ts = []; while (w.nextNode()) ts.push(w.currentNode);
      if (/^H[1-6]$/.test(el.tagName) && !el.hasAttribute('aria-label')) el.setAttribute('aria-label', el.textContent.trim());
      ts.forEach(t => { t.nodeValue = t.nodeValue.replace(/[\u0621-\u064A\u064B-\u065F\u0670]+/g, word); });
    });
  }
  const go = () => run(document);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', go); else go();
})();
