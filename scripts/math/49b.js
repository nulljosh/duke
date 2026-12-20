
// "Select the input when f(x) = 2" — the inverse read: find x on the drawn
// curve where y hits the stated output. (And the forward read, f(a) = ?)


// "Select the match" against a polynomial: the choices name its degree, or its
// family (linear / quadratic / cubic / rational).
(function () {
  const NAMED = { constant: 0, linear: 1, quadratic: 2, cubic: 3, quartic: 4 };
  const degreeOf = function (tex) {
    const s = String(tex).replace(/\\(mathbf|textbf|text|displaystyle)\b/g, '')
      .replace(/[{}\s]/g, '');
    if (/\\frac\{?[^}]*[a-z]/.test(String(tex)) || /\/[a-z]/.test(s)) return null; // rational
    let d = 0;
    for (const m of s.matchAll(/[a-z](\^(-?\d+))?/g)) d = Math.max(d, m[2] ? parseInt(m[2]) : 1);
    return d;
  };
  const bt = window.__duo.solveTransformedValue;
  window.__duo.solveTransformedValue = function () {
    const ins = String(this.curInstruction() || '');
    const ch = [...document.querySelectorAll('[data-test="challenge-choice"]')];
    if (/select the match|degree/i.test(ins) && ch.length) {
      const texts = ch.map(e => this.half(e.innerText).toLowerCase());
      const tex = this.promptLatex().filter(l => !/textbf\{Select/i.test(l)).pop();
      // "Select the degree" offers bare numbers; "select the match" spells
      // out "degree 3" or names the family.
      const bare = /\bdegree\b/i.test(ins) && texts.every(t => /^-?\d+$/.test(t));
      if (tex && (bare || texts.every(t => /^degree-?\d+$/.test(t) || t in NAMED))) {
        const d = degreeOf(tex);
        if (d !== null) {
          const i = texts.findIndex(t => {
            const m = t.match(/^degree(-?\d+)$/) || t.match(/^(-?\d+)$/);
            return m ? parseInt(m[1]) === d : NAMED[t] === d;
          });
          if (i >= 0) return { i };
        }
      }
    }
    return bt.call(this);
  };
})();
;'__duo ready';

// Plotted points that aren't draggable live in the static-points group, so
// gridPoints() never sees them.
window.__duo.staticPoints = function () {
  const g = this.grid2D(); if (!g) return null;
  const d = g.f.contentDocument, fr = g.f.getBoundingClientRect();
  const out = [];
  for (const grp of d.querySelectorAll('.static-points > *')) {
    const r = grp.getBoundingClientRect();
    if (!r.width && !r.height) continue;
    out.push(g.toXY(fr.left + r.left + r.width / 2, fr.top + r.top + r.height / 2)
      .map(v => Math.abs(v - Math.round(v)) < 0.2 ? Math.round(v) : v));
  }
  return out.length ? out : null;
};

// "Find the run/rise from the left point to the right point": read both plotted
// points and subtract, always left-to-right so the run stays positive.


// "Select the equation using the slope and y-intercept": fit the line through
// the two plotted points, then keep the choice that agrees at sample x values.
(function () {
  const prep = t => String(t)
    .replace(/\\(mathbf|textbf|text|emphasis|displaystyle)\b/g, '')
    .replace(/\\(cdot|times)/g, '*').replace(/\\left|\\right/g, '')
    .replace(/\\frac\{([^{}]*)\}\{([^{}]*)\}/g, '(($1)/($2))')
    .replace(/[{}]/g, '').replace(/\s/g, '').replace(/[−–—]/g, '-')
    .replace(/^[a-z]\(x\)=|^y=/i, '');
  const bt = window.__duo.solveTransformedValue;
  window.__duo.solveTransformedValue = function () {
    const ins = String(this.curInstruction() || '');
    const ch = [...document.querySelectorAll('[data-test="challenge-choice"]')];
    if (/equation/i.test(ins) && ch.length) {
      let pts = (this.gridPoints() || []).map(p => Array.isArray(p) ? p : [p.x, p.y]);
      if (pts.length < 2) pts = this.staticPoints() || [];
      pts = pts.filter(p => isFinite(p[0]) && isFinite(p[1])).sort((a, b) => a[0] - b[0]);
      if (pts.length >= 2) {
        const A = pts[0], B = pts[pts.length - 1];
        if (B[0] !== A[0]) {
          const m = (B[1] - A[1]) / (B[0] - A[0]), b = A[1] - m * A[0];
          const XS = [-1.7, 0.6, 2.3];
          const i = ch.findIndex(e => {
            const a = e.querySelector('annotation');
            const g = this.compile(prep(a ? a.textContent : e.innerText));
            if (!g) return false;
            try { return XS.every(x => Math.abs(g(x) - (m * x + b)) < 1e-6); } catch (x) { return false; }
          });
          if (i >= 0) return { i };
        }
      }
    }
    return bt.call(this);
  };
})();
;'__duo ready';

// Classify a function given only a value table: constant first differences are
// linear, constant second differences quadratic, constant ratios exponential.
window.__duo.tablePairs = function () {
  const labs = (this.diagramLabels() || []).map(l => String(l.t).replace(/[−–—]/g, '-'));
  const head = labs.findIndex(t => /^f\(x\)$|^y$/i.test(t));
  if (head < 1) return null;
  const nums = labs.slice(head + 1).map(parseFloat);
  if (nums.length < 4 || nums.some(n => !isFinite(n))) return null;
  const pts = [];
  for (let i = 0; i + 1 < nums.length; i += 2) pts.push([nums[i], nums[i + 1]]);
  return pts.length >= 3 ? pts : null;
};
window.__duo.tableFamily = function () {
  const P = this.tablePairs(); if (!P) return null;
  const y = P.map(p => p[1]);
  const d1 = y.slice(1).map((v, i) => v - y[i]);
  const near = a => a.every(v => Math.abs(v - a[0]) < 1e-6 * Math.max(1, Math.abs(a[0])));
  if (near(d1)) return 'linear';
  const d2 = d1.slice(1).map((v, i) => v - d1[i]);
  if (d2.length && near(d2)) return 'quadratic';
  if (y.every(v => v !== 0)) {
    const r = y.slice(1).map((v, i) => v / y[i]);
    if (near(r)) return 'exponential';
  }
  return null;
};
(function () {
  const bt = window.__duo.solveTransformedValue;
  window.__duo.solveTransformedValue = function () {
    const ch = [...document.querySelectorAll('[data-test="challenge-choice"]')];
    if (ch.length && /select the match|which (function|type)/i.test(this.curInstruction() || '')) {
      const fam = this.tableFamily();
      if (fam) {
        const i = ch.findIndex(e => this.half(e.innerText).toLowerCase().startsWith(fam));
        if (i >= 0) return { i };
      }
    }
    return bt.call(this);
  };
})();
;'__duo ready';

// "Select the x-values of the x-intercepts" is MULTI-select, and on guided
// table lessons the intercepts come from the table's zero rows, not a graph.


// \duoblank{n} carries the expected value as its argument. The equation solver
// is preferred, but two-unknown steps ("4 = \duoblank{-4} a") can't be solved
// numerically, and this reads straight off the prompt.
(function () {
  const base = window.__duo.solveOutputAt;
  window.__duo.solveOutputAt = function () {
    const r = base.call(this);
    if (r !== null && r !== undefined) return r;
    const line = this.promptLatex().filter(l => /duoblank/.test(l)).pop();
    if (line) {
      const m = line.match(/\\duoblank\{(-?\d+(?:\.\d+)?)\}/);
      if (m) return parseFloat(m[1]);
    }
    return r;
  };
})();
;'__duo ready';

// "x-intercepts: 2 and 4" -> pick the factored form that vanishes at both.
// Runs ahead of the generic expression solvers, which otherwise grab this.


// Duolingo has lost completed progress before, so keep an independent local
// record of every level this run finishes. Survives page reloads.
window.__duo.ledgerKey = 'duoLedger';
window.__duo.ledgerNote = function (unit, level, xp) {
  try {
    const L = JSON.parse(localStorage.getItem(this.ledgerKey) || '{}');
    const k = 'u' + unit + 'l' + level;
    L[k] = { at: new Date().toISOString(), xp: xp || 0 };
    localStorage.setItem(this.ledgerKey, JSON.stringify(L));
    return Object.keys(L).length;
  } catch (e) { return null; }
};
window.__duo.ledgerDump = function () {
  try { return localStorage.getItem(this.ledgerKey) || '{}'; } catch (e) { return '{}'; }
};
(function () {
  const base = window.__duo.autoLesson;
  window.__duo.autoLesson = async function () {
    window.__waits = {}; const t0 = Date.now();
    const r = await base.call(this);
    if (r) { r.ms = Date.now() - t0; r.waits = window.__waits; }   // where a lesson's time goes
    if (r && r.ok) {
      const m = location.pathname.match(/unit\/(\d+)\/level\/(\d+)/);
      if (m) this.ledgerNote(m[1], m[2], this.S && this.S.xp);
    }
    return r;
  };
})();
;'__duo ready';
