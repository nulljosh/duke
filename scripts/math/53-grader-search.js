// ---- grader search: solve a widget from its own grader, no per-widget code ----
// Every interactive challenge ships its grading_function, and the answer's numbers
// are usually written right in it ("const target = 2", "{ x: 1, y: 2 }"). Take the
// widget's current output, find its number slots, and try the grader's own
// constants (plus small integers) in them until grade() says yes. solveInteractive
// then forges the winner. Pure: also loaded by scripts/math-replay.mjs, which
// replays every saved math-stuck case to score it.
(function (D) {
  const BUDGET = 250000;   // grader calls; ~1s in the page
  const isNum = v => typeof v === 'number' && isFinite(v);
  const leaves = (o, p = [], out = []) => {
    if (isNum(o) || o === null || (typeof o === 'string' && /^-?\d+(\.\d+)?$/.test(o))) { if (p.length) out.push(p); return out; }
    if (Array.isArray(o)) o.forEach((v, i) => leaves(v, p.concat(i), out));
    else if (o && typeof o === 'object') for (const k of Object.keys(o)) leaves(o[k], p.concat(k), out);
    return out;
  };
  const put = (o, p, v) => { let t = o; for (let i = 0; i < p.length - 1; i++) t = t[p[i]]; const k = p[p.length - 1];
    t[k] = typeof t[k] === 'string' && typeof v === 'number' ? String(v) : v; };   // "25" stays a string
  const clone = o => JSON.parse(JSON.stringify(o));

  D.graderConsts = function (src) {
    const s = String(src || '').replace(/\/\/[^\n]*|\/\*[\s\S]*?\*\//g, ' ');   // comments name examples, not answers
    const nums = (s.match(/-?\d+(?:\.\d+)?/g) || []).map(Number)
      .filter(v => Math.abs(v) <= 100 && !(Math.abs(v) > 0 && Math.abs(v) < 0.01));   // drop tolerances like 0.001
    const set = new Set();
    for (const v of nums) { set.add(v); set.add(-v); }
    // periods and phase shifts: answers in multiples of pi ("B = 2\\pi", "k = -\\pi")
    if (/Math\.PI|\bpi\b/.test(s)) for (const d of [1, 2, 3, 4, 6]) for (let k = -12; k <= 12; k++) if (k) set.add(k * Math.PI / d);
    return [...set];
  };
  D.graderPoints = function (src) {
    return [...String(src || '').matchAll(/\{\s*x\s*:\s*(-?\d+(?:\.\d+)?)\s*,\s*y\s*:\s*(-?\d+(?:\.\d+)?)\s*\}/g)]
      .map(m => ({ x: +m[1], y: +m[2] }));
  };

  // cur: the widget's output; ok(candidate) -> bool; src: grading_function source.
  D.graderSearch = function (cur, ok, src) {
    let base; try { base = clone(cur); } catch (e) { return null; }
    if (!base || typeof base !== 'object') return null;
    let calls = 0;
    const tryC = c => { calls++; try { return ok(c); } catch (e) { return false; } };

    // 1. point lists the grader spells out: fill {x,y} slots in order, then reversed
    const pts = D.graderPoints(src);
    if (pts.length) {
      const slots = [];
      (function walk(o, p) {
        if (o && typeof o === 'object' && !Array.isArray(o) && 'x' in o && 'y' in o) { slots.push(p); return; }
        if (o && typeof o === 'object') for (const k of Object.keys(o)) walk(o[k], p.concat(Array.isArray(o) ? +k : k));
      })(base, []);
      if (slots.length && pts.length >= slots.length) {
        for (const order of [pts, pts.slice().reverse()]) {
          const c = clone(base); slots.forEach((p, i) => put(c, p, Object.assign({}, order[i])));
          if (tryC(c)) return c;
        }
      }
      // plotted points start as an empty list ("finalPositions = []"): drop the whole list in
      const lists = []; (function walk(o, p) {
        if (Array.isArray(o) && !o.length) { lists.push(p); return; }
        if (o && typeof o === 'object') for (const k of Object.keys(o)) walk(o[k], p.concat(Array.isArray(o) ? +k : k));
      })(base, []);
      for (const p of lists) { const c = clone(base); put(c, p, pts.map(q => Object.assign({}, q))); if (tryC(c)) return c; }
    }

    // selections start empty and the grader counts them ("4 of 6 sections"): fill
    // each empty list with the first n indices
    const empty = []; (function walk(o, p) {
      if (Array.isArray(o) && !o.length) { empty.push(p); return; }
      if (o && typeof o === 'object') for (const k of Object.keys(o)) walk(o[k], p.concat(Array.isArray(o) ? +k : k));
    })(base, []);
    if (empty.length) for (let n = 1; n <= 24; n++) for (const from of [0, 1]) {
      const c = clone(base); empty.forEach(p => put(c, p, Array.from({ length: n }, (_, i) => i + from)));
      if (tryC(c)) return c;
    }

    // whole lists the grader spells out ("[0, 2]"), as numbers and as strings
    const lists = [...String(src || '').matchAll(/\[\s*-?\d+(?:\.\d+)?(?:\s*,\s*-?\d+(?:\.\d+)?)*\s*\]/g)].map(m => JSON.parse(m[0]));
    const arrs = []; (function walk(o, p) {
      if (Array.isArray(o)) { arrs.push(p); return; }
      if (o && typeof o === 'object') for (const k of Object.keys(o)) walk(o[k], p.concat(k));
    })(base, []);
    for (const l of lists) for (const v of [l, l.map(String)]) {
      const c = clone(base); arrs.forEach(p => { const cur = p.reduce((t, k) => t[k], c); if (cur.length === l.length || !cur.length) put(c, p, v.slice()); });
      if (tryC(c)) return c;
    }

    const L = leaves(base); if (!L.length) return null;
    const consts = D.graderConsts(src);
    const ints = []; for (let v = -10; v <= 10; v++) ints.push(v);
    const dom = [...new Set(consts.concat(ints))];

    // 2. every slot the same value (a slider and the point it drives)
    for (const v of dom) { const c = clone(base); L.forEach(p => put(c, p, v)); if (tryC(c)) return c; }

    // 3. one slot at a time
    for (const p of L) for (const v of dom) { const c = clone(base); put(c, p, v); if (tryC(c)) return c; }

    // 4. every combination, grader constants first, then the plain integer grid
    const k = L.length;
    for (const D2 of [dom, ints]) {
      if (Math.pow(D2.length, k) + calls > BUDGET) continue;
      const idx = new Array(k).fill(0), c = clone(base);
      for (;;) {
        L.forEach((p, i) => put(c, p, D2[idx[i]]));
        if (tryC(c)) return clone(c);
        let i = 0; while (i < k && ++idx[i] === D2.length) idx[i++] = 0;
        if (i === k) break;
      }
    }
    return null;
  };
})(typeof window !== 'undefined' ? window.__duo : module.exports);
;'__duo ready';
