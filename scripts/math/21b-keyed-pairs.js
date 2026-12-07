// Pair questions that carry their own answer key (Match Madness and friends): the
// blob lists every left_N / right_N tile and the grader accepts N__M pairs. A tile
// is known by its React id, else by its text or picture. Keep going after a match,
// because Match Madness replaces matched tiles. Returns null when there is no key or
// the board never moved, so the other pair solvers get a turn.
// Real ms on purpose, not the sleep knob: the board animates at its own pace.
window.__duo.keyedPairs = async function () {
  const b = this.curBlob(); if (!b || !/left_/.test(b.grading_function || '')) return null;
  const ID = /^(left|right)_\d+$/;
  const norm = s => { let t = this.ascii(s).replace(/\s/g, ''), m;
    while ((m = t.match(/^\\(?:mathbf|textbf|text|displaystyle)\{(.*)\}$/))) t = m[1];
    return t; };
  const items = [];
  (function walk(o) { if (!o || typeof o !== 'object') return;
    if (ID.test(o.id || '') && o.child) { items.push({ id: o.id, text: o.child.value ? norm(o.child.value) : null,
      pics: Object.values(o.child.resources || {}).filter(u => typeof u === 'string' && u.length > 8) }); return; }
    Object.values(o).forEach(walk); })(b.onesie);
  const ok = new Set([...b.grading_function.matchAll(/"(\d+)__(\d+)"/g)].map(m => m[1] + '__' + m[2]));
  if (!ok.size) for (const i of items) ok.add(i.id.split('_')[1] + '__' + i.id.split('_')[1]);
  const reactId = e => {
    let f = e[Object.keys(e).find(k => k.startsWith('__reactFiber$'))];
    for (let d = 0; f && d < 10; d++, f = f.return) {
      const found = new Set();
      (function look(o, n) { if (typeof o === 'string') { if (ID.test(o)) found.add(o); return; }
        if (!o || typeof o !== 'object' || n > 3 || o instanceof Node || o.$$typeof) return;
        for (const k in o) if (k !== '_owner') look(o[k], n + 1); })(f.memoizedProps, 0);
      if (ID.test(f.key || '')) found.add(f.key);
      if (found.size) return found.size === 1 ? [...found][0] : null;
    }
    return null;
  };
  const all = () => [...document.querySelectorAll('[data-test*="challenge-tap-token"]:not([data-test="challenge-tap-token-text"])')];
  const ids = e => {
    const r = reactId(e); if (r) return [r];
    const a = e.querySelector('annotation'), t = norm(a ? a.textContent : e.innerText);
    let html = e.innerHTML; for (const f of e.querySelectorAll('iframe')) { try { html += f.srcdoc + f.contentDocument.documentElement.outerHTML; } catch (x) {} }
    html = html.replace(/&amp;/g, '&');
    return items.filter(i => i.text !== null ? i.text === t : i.pics.some(u => html.includes(u))).map(i => i.id);
  };
  const fits = (x, y) => x.some(l => l[0] === 'l' && y.some(r => r[0] === 'r' && ok.has(l.slice(5) + '__' + r.slice(6))));
  const off = e => e.disabled || e.getAttribute('aria-disabled') === 'true';
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const madness = b.layout === 'matchMadness', recent = new Map(), t0 = Date.now();
  let n = 0, moved = 0, sig = null, movedAt = Date.now();
  while (Date.now() - t0 < 150e3) {
    const tiles = all(); if (tiles.length < 2) break;
    const T = tiles.map(e => ({ e, off: off(e), ids: ids(e), x: e.getBoundingClientRect().left }));
    const now = T.map(t => t.ids.join() + t.off).join('|');
    if (now !== sig) { if (sig !== null) moved++; sig = now; movedAt = Date.now(); }
    const open = T.filter(t => !t.off);
    if (!open.length && !madness) break;                 // an ordinary board is finished
    if (Date.now() - movedAt > 5000) break;              // nothing latches: let another solver try
    let hit = null;
    for (const x of open) for (const y of open) {
      if (hit || x.x >= y.x || !fits(x.ids, y.ids)) continue;   // left column first, right column second
      const k = x.ids + '|' + y.ids;
      if (Date.now() - (recent.get(k) || 0) > 1500) hit = [x.e, y.e, k];
    }
    if (!hit) { await wait(60); continue; }
    if (recent.has(hit[2])) {                            // a retry: a tile left selected would put every tap out of step
      const size = t => t.e.classList.length, low = Math.min(...open.map(size)), sel = open.filter(t => size(t) > low);
      if (sel.length === 1) { this.tap(sel[0].e); await wait(120); }
    }
    recent.set(hit[2], Date.now());
    this.tap(hit[0]); await wait(120);
    this.tap(hit[1]); await wait(250); n++;
  }
  return moved ? { pairs: n } : null;
};
;'__duo ready';
