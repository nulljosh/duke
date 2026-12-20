
// "Select the volume" of a drawn cylinder/cone with pi-form numeric choices.
(function () {
  const prep = t => String(t)
    .replace(/\\(mathbf|textbf|text|emphasis|displaystyle)\b/g, '')
    .replace(/\\(cdot|times)/g, '*').replace(/\\left|\\right/g, '')
    .replace(/\\frac\{([^{}]*)\}\{([^{}]*)\}/g, '(($1)/($2))')
    .replace(/\\pi/g, '*1').replace(/[{}]/g, '').replace(/\s/g, '')
    .replace(/(^|[=(*+\-/])\*+/g, '$1')
    .replace(/(\d)\(/g, '$1*(').replace(/\)(\d|\()/g, ')*$1');
  const bt = window.__duo.solveTransformedValue;
  window.__duo.solveTransformedValue = function () {
    const ins = String(this.curInstruction() || '');
    const ch = [...document.querySelectorAll('[data-test="challenge-choice"]')];
    if (/\bvolume\b/i.test(ins) && ch.length) {
      const E = (this.labeledEdges() || []).filter(e => e.dist < 40);
      const h = E.filter(e => e.vertical).map(e => e.v);
      const r = E.filter(e => !e.vertical).map(e => e.v);
      const hay0 = (ins + ' ' + this.promptTitle()).toLowerCase();
      const val = e => {
        const a = e.querySelector('annotation');
        const g = this.compile(prep(a ? a.textContent : e.innerText));
        try { return g ? g(0) : null; } catch (x) { return null; }
      };
      // a sphere has one labelled radius and no height to separate out
      // The solid is often never named: one labelled edge (a radius) and no
      // second dimension means a sphere.
      if ((/sphere/.test(hay0) || E.length === 1) && E.length) {
        const vals = ch.map(val);
        for (const rr of [E[0].v, E[0].v / 2]) {
          const w = 4 / 3 * rr * rr * rr;
          const i = vals.findIndex(v => v !== null && Math.abs(v - w) < 1e-9);
          if (i >= 0) return { i };
        }
      }
      if (h.length === 1 && r.length) {
        const vals = ch.map(val);
        const hay = hay0;
        const thirds = /cone/.test(hay) ? [3] : /cylinder/.test(hay) ? [1] : [1, 3];
        for (const d of thirds)
          for (const rr of [r[0], r[0] / 2]) {
            const w = rr * rr * h[0] / d;
            const i = vals.findIndex(v => v !== null && Math.abs(v - w) < 1e-9);
            if (i >= 0) return { i };
          }
      }
    }
    return bt.call(this);
  };
})();
;'__duo ready';

// "Select the y-intercept" / "x-intercept" offered as coordinate pairs: the
// intercept must sit on the right axis AND inside the drawn axis range, which
// is usually enough to leave exactly one choice.
(function () {
  const axisRange = function () {
    const n = (this.diagramLabels() || [])
      .map(l => parseFloat(String(l.t).replace(/[−–—]/g, '-')))
      .filter(v => isFinite(v));
    return n.length ? Math.max(...n.map(Math.abs)) : null;
  };
  const bt = window.__duo.solveTransformedValue;
  window.__duo.solveTransformedValue = function () {
    const ins = String(this.curInstruction() || '');
    const m = ins.match(/\b([xy])\s*-?\s*intercept/i);
    if (m) {
      const ch = [...document.querySelectorAll('[data-test="challenge-choice"]')];
      const pairs = ch.map(e => {
        const t = this.half(e.innerText).replace(/[−–—]/g, '-').match(/\((-?[\d.]+),(-?[\d.]+)\)/);
        return t ? [parseFloat(t[1]), parseFloat(t[2])] : null;
      });
      if (pairs.some(Boolean)) {
        const zeroAt = m[1].toLowerCase() === 'y' ? 0 : 1;   // y-intercept has x=0
        const R = axisRange.call(this);
        const ok = pairs.map(p => p && Math.abs(p[zeroAt]) < 1e-9 &&
          (R === null || Math.abs(p[1 - zeroAt]) <= R + 1e-9));
        if (ok.filter(Boolean).length === 1) return { i: ok.indexOf(true) };
      }
    }
    return bt.call(this);
  };
})();
;'__duo ready';

// Sample the drawn curve in grid coordinates: the basis for reading roots,
// intercepts and turning points off a graph.
window.__duo.curveXY = function () {
  const g = this.grid2D(); if (!g) return null;
  const d = g.f.contentDocument, fr = g.f.getBoundingClientRect();
  let best = null, bl = 0;
  for (const p of d.querySelectorAll('svg path')) {
    if (!p.getTotalLength) continue;
    const L = p.getTotalLength();
    const b = p.getBBox ? p.getBBox() : null;
    if (!b || b.width < 40) continue;          // skip ticks, arrows, gridlines
    if (L > bl) { bl = L; best = p; }
  }
  if (!best) return null;
  const m = best.ownerSVGElement.getScreenCTM(); if (!m) return null;
  const out = [];
  const n = Math.min(400, Math.max(60, Math.round(bl / 3)));
  for (let i = 0; i <= n; i++) {
    const q = best.getPointAtLength(bl * i / n);
    const X = m.a * q.x + m.c * q.y + m.e + fr.left, Y = m.b * q.x + m.d * q.y + m.f + fr.top;
    out.push(g.toXY(X, Y));
  }
  return out;
};

// x-values where the drawn curve crosses y = 0.
window.__duo.curveRoots = function () {
  const pts = this.curveXY(); if (!pts || pts.length < 3) return null;
  const roots = [];
  for (let i = 1; i < pts.length; i++) {
    const [x0, y0] = pts[i - 1], [x1, y1] = pts[i];
    if (!isFinite(y0) || !isFinite(y1)) continue;
    if (y0 === 0) roots.push(x0);
    else if (y0 * y1 < 0) roots.push(x0 + (x1 - x0) * (-y0) / (y1 - y0));
  }
  // the sampled path may double back, so collapse near-duplicates
  roots.sort((a, b) => a - b);
  return roots.filter((r, i) => i === 0 || Math.abs(r - roots[i - 1]) > 0.25);
};



// "Match the pairs": eight tap tokens, four expressions and their four values.
// These are timed, so pair everything by value in one pass and click straight
// through instead of round-tripping per tile.
window.__duo.solveMatchPairs = async function () {
  const tiles = [...document.querySelectorAll('[data-test$="-token"]')]
    .filter(b => b.querySelector('annotation'));
  if (tiles.length < 4) return false;
  const prep = t => String(t)
    .replace(/\\(mathbf|textbf|text|emphasis|displaystyle)\b/g, '')
    .replace(/\\(cdot|times)/g, '*').replace(/\\left|\\right/g, '')
    .replace(/\\frac\{([^{}]*)\}\{([^{}]*)\}/g, '(($1)/($2))')
    .replace(/\\pi/g, '*1').replace(/[{}]/g, '').replace(/\s/g, '')
    .replace(/(^|[=(*+\-/])\*+/g, '$1');
  // Pairs are often symbolic (factored vs expanded), which is identical at
  // x=0, so fingerprint each tile over several sample points.
  const XS = [0.7314, 1.3121, -2.1137, 3.4271];
  const vals = tiles.map(b => {
    const g = this.compile(prep(b.querySelector('annotation').textContent));
    if (!g) return null;
    try {
      const v = XS.map(x => g(x));
      return v.every(n => isFinite(n)) ? v : null;
    } catch (e) { return null; }
  });
  const same = (a, b) => a && b && a.every((n, k) =>
    Math.abs(n - b[k]) <= 1e-7 * Math.max(1, Math.abs(n), Math.abs(b[k])));
  const used = new Array(tiles.length).fill(false);
  let clicked = 0;
  for (let i = 0; i < tiles.length; i++) {
    if (used[i] || vals[i] === null) continue;
    const j = vals.findIndex((v, k) => k > i && !used[k] && same(v, vals[i]));
    if (j < 0) continue;
    used[i] = used[j] = true;
    // React ignores el.click() on these; it needs the pointer sequence
    for (const el of [tiles[i], tiles[j]]) {
      const r = el.getBoundingClientRect();
      const o = { bubbles: true, cancelable: true, composed: true, view: window,
        clientX: r.left + r.width / 2, clientY: r.top + r.height / 2, button: 0 };
      el.dispatchEvent(new PointerEvent('pointerdown', Object.assign({ pointerId: 1, pointerType: 'mouse', isPrimary: true, buttons: 1 }, o)));
      el.dispatchEvent(new MouseEvent('mousedown', Object.assign({ buttons: 1 }, o)));
      el.dispatchEvent(new PointerEvent('pointerup', Object.assign({ pointerId: 1, pointerType: 'mouse', isPrimary: true, buttons: 0 }, o)));
      el.dispatchEvent(new MouseEvent('mouseup', Object.assign({ buttons: 0 }, o)));
      el.dispatchEvent(new MouseEvent('click', Object.assign({ buttons: 0 }, o)));
      await new Promise(r2 => setTimeout(r2, 60));
    }
    clicked++;
    await new Promise(r => setTimeout(r, 120));
  }
  return clicked > 0;
};
// expressionBuild: fill the slots from a tile bank ("Show the ratio of the parts").
// The grader lists the accepted orders as indices into the widget's own `tokens`
// array; the bank on screen is shuffled, so match tiles by their text.
// Factor trees ("Multiply to fill in the blanks") list a 1-based tree slot per
// token instead, 0 for a tile that stays in the bank.
window.__duo.solveExpressionBuild = async function () {
  const f = this.widgetFrame(), b = this.curBlob(); if (!f || !b) return false;
  const w = f.contentWindow, M = w.mathDiagram;
  if (!M || !M.entries || !M.cellElements || !M.tokenBank) return false;
  const orders = [...String(b.grading_function).matchAll(/JSON\.stringify\((\[[\d,\s]*\])\)/g)]
    .map(m => JSON.parse(m[1]));
  const tree = /tokenTreeIndices/.test(b.grading_function);
  let tokens = null; try { tokens = w.eval(tree ? 'originalTokens' : 'tokens'); } catch (e) {}   // some widgets keep it in a closure
  if (tree && !tokens) return false;
  if (!tokens) { const iv = this.inputVars(); if (iv) tokens = Object.values(iv).filter(Array.isArray).flat(); }   // the real token values
  let order = orders.find(o => o.length === (tree ? tokens : M.entries).length);
  // ponytail: graders that compare term objects ("Create the inverse relation") list
  // no indices, so try every ordered pick of tokens against the grader itself.
  // nPk with tokens <= 10, slots <= 5 is at most 30k calls; past that, add a smarter search.
  if (!order && !tree && tokens && tokens.length <= 10 && M.entries.length <= 5) {
    const grade = this.grader(), key = Object.keys(w.getOutputVariables() || {})[0], n = M.entries.length;
    const ok = pre => { try { return this.gOk(grade({ [key]: pre.map(k => tokens[k]) })); } catch (e) { return false; } };
    const go = pre => { if (pre.length === n) return ok(pre) ? pre : null;
      for (let k = 0; k < tokens.length; k++) if (!pre.includes(k)) { const r = go(pre.concat(k)); if (r) return r; } return null; };
    if (grade && key) order = go([]);
  }
  // Output not a token list ({finalFraction} from "20 / 1"): fill the model, let the
  // widget's own subscribers build the output, grade that, then clear it again.
  const subs = Array.isArray(M.updateSubscribers) ? M.updateSubscribers.filter(s => typeof s === 'function') : [];
  if (!order && !tree && subs.length && M.entries.length <= 5) {
    const tiles = [...M.tokenBank.tokenSlots].map(s => s.__token && s.__token.textContent).filter(Boolean), n = M.entries.length, grade = this.grader();
    const set = v => { v.forEach((x, i) => { M.entries[i] = x; }); subs.forEach(s => { try { s(M); } catch (e) {} }); };
    const ok = pre => { set(pre.map(k => tiles[k])); try { return this.gOk(grade(w.getOutputVariables())); } catch (e) { return false; } };
    const go = pre => { if (pre.length === n) return ok(pre) ? pre : null;
      for (let k = 0; k < tiles.length; k++) if (!pre.includes(k)) { const r = go(pre.concat(k)); if (r) return r; } return null; };
    if (grade && tiles.length <= 10) { order = go([]); tokens = tiles; }
    set(new Array(n).fill(null));
  }
  if (!order) return false;
  const drops = tree ? order.map((n, k) => [k, n - 1]).filter(d => d[1] >= 0) : order.map((k, i) => [k, i]);
  if (!drops.length || drops.some(d => M.entries[d[1]] !== null || !M.cellElements[d[1]])) return false;
  const norm = t => this.ascii(t).replace(/[\u2212\u2013]/g, '-').replace(/\s/g, '');
  // term tokens are {coefficient, variable, power}; the tile shows them as "3y2"
  const text = tok => { if (tok && typeof tok === 'object') { const c = tok.coefficient, v = tok.variable || '', p = tok.power;
      return norm((v && c === 1 ? '' : v && c === -1 ? '-' : String(c)) + v + (v && p !== 1 ? p : '')); }
    const el = document.createElement('div'); el.innerHTML = String(tok); return norm(el.textContent); };
  const centre = el => { const r = el.getBoundingClientRect(), fr = f.getBoundingClientRect();
    return [Math.round(fr.left + r.left + r.width / 2), Math.round(fr.top + r.top + r.height / 2)]; };
  const used = new Set();
  for (const [k, i] of drops) {
    const want = text(tokens[k]);
    const tile = [...M.tokenBank.tokenSlots].map(s => s.__token).find(t => t && !used.has(t) && norm(t.textContent) === want);
    if (!tile) return false;
    used.add(tile);
    await this.dragXY(tile, f, centre(tile), centre(M.cellElements[i]));
    // the model fills only after the drop animation
    for (let t = 0; t < 15 && M.entries[i] === null; t++) await new Promise(z => setTimeout(z, 100));
    if (M.entries[i] === null) return false;
  }
  return this.gOk(this.grader()(w.getOutputVariables()));
};
(function () {
  const base = window.__duo.autoDrag;
  window.__duo.autoDrag = async function () {
    if (await this.solveExpressionBuild()) return true;
    if (await this.solveGraderPoint()) return true;
    if (/match the pairs/i.test(this.curInstruction() || '') && await this.solveMatchPairs()) return true;
    return await base.call(this);
  };
})();
;'__duo ready';
