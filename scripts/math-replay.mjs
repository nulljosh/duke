// Replay every saved math-stuck case through the grader search, offline.
//   node scripts/math-replay.mjs
// A case counts as solved when graderSearch finds an output its own grader accepts.
// Run it after a solver change to see what the change bought; new failures land in
// math-stuck/ on their own, so the corpus grows as Duke plays.
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const D = path.dirname(new URL(import.meta.url).pathname);
const S = createRequire(import.meta.url)('./math/53-grader-search.js');
const loadGrader = s => {
  try { const f = new Function('return (' + s + ')')(); if (typeof f === 'function') return f; } catch {}
  try { const f = new Function(s + '\n;return typeof grade === "function" ? grade : null;')(); if (typeof f === 'function') return f; } catch {}
  return null;
};
const gOk = r => Array.isArray(r) ? r[0] === true : !!(r && r.isCorrect === true);

const dir = path.join(D, 'math-stuck'), rows = [];
for (const f of fs.readdirSync(dir).filter(n => n.endsWith('.json')).sort()) {
  let d; try { d = JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')); } catch { continue; }
  const b = d.blob && typeof d.blob === 'object' ? d.blob : null;
  const out = d.out && typeof d.out === 'object' ? d.out : null;
  if (!b || !b.grading_function || !out || !Object.keys(out).length) { rows.push([f, 'n/a']); continue; }
  if (!/Interactive|onesie/.test(b.layout || '')) { rows.push([f, 'n/a']); continue; }   // typed and choice steps answer elsewhere
  // slot builds map tiles to output inside the widget; only the live page can search them
  if (Object.values(out).every(v => v === null || (Array.isArray(v) && (!v.length || v.every(x => x === null))))
      && /final_expression|finalFraction/.test(Object.keys(out).join())) { rows.push([f, 'live']); continue; }
  const grade = loadGrader(b.grading_function); if (!grade) { rows.push([f, 'no grader']); continue; }
  const t = Date.now(), win = S.graderSearch(out, o => gOk(grade(o)), b.grading_function);
  rows.push([f, win ? 'SOLVED' : 'miss', Date.now() - t, win ? JSON.stringify(win).slice(0, 80) : JSON.stringify(out).slice(0, 80)]);
}
for (const r of rows) console.log(r.join('  '));
const tried = rows.filter(r => r[1] === 'SOLVED' || r[1] === 'miss');
console.log(`\n${tried.filter(r => r[1] === 'SOLVED').length} of ${tried.length} searchable cases solved (${rows.length} files)`);
