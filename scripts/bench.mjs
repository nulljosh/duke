// Progress report: where we are against the "finish every course" ladder in roadmap.md.
// Reads log.jsonl only. Rate = course-percent points gained per day over the logged window.
import fs from 'node:fs';
const L = fs.readFileSync(new URL('./log.jsonl', import.meta.url), 'utf8').split('\n').map(l => { try { return JSON.parse(l); } catch {} }).filter(Boolean);
const bal = L.filter(e => e.ev === 'balance-switch');
if (bal.length < 2) { console.log('not enough balance-switch events yet'); process.exit(0); }
const langs = e => Object.entries(e.pcts).filter(([k]) => k !== 'chess' && k !== 'math');
const pts = e => langs(e).reduce((a, [, v]) => a + v, 0);
const first = bal[0], last = bal.at(-1);
const days = (Date.parse(last.at) - Date.parse(first.at)) / 864e5;
// course-% points per day, over courses both snapshots have: the list changes, and a vanished course read as a loss
const rate = langs(last).reduce((a, [k, v]) => a + (k in first.pcts ? v - first.pcts[k] : 0), 0) / days;
const xps = L.filter(e => e.xp != null);
const xpRate = (xps.at(-1).xp - xps.find(e => e.at >= first.at).xp) / days;
const n = langs(last).length, now = pts(last);
console.log(`xp ${xps.at(-1).xp}  (${Math.round(xpRate)}/day)   courses ${n}, 100%: ${langs(last).filter(([, v]) => v >= 100).length}`);
console.log(`avg course ${(now / n).toFixed(1)}%   pace ${rate.toFixed(0)} pts/day over ${days.toFixed(1)}d   chess ${last.pcts.chess}%  math ${last.pcts.math}%`);
for (const pct of [25, 50, 75, 100]) {
  const need = n * pct - now;
  console.log(`avg ${pct}%: ` + (need <= 0 ? 'reached' : rate > 0 ? `${Math.ceil(need / rate)} days` : 'no pace yet'));
}
// Math: lessons in the last hour played, one lesson passed is one level. Counts left come from state.json.
const m = L.filter(e => e.ev === 'math' && e.res), recent = m.filter(e => Date.parse(e.at) > Date.parse(m.at(-1).at) - 36e5);
const S = JSON.parse(fs.readFileSync(new URL('./state.json', import.meta.url), 'utf8'));
if (recent.length > 2) {
  const hrs = (Date.parse(recent.at(-1).at) - Date.parse(recent[0].at)) / 36e5, won = recent.filter(e => e.res.ok), perHour = (won.length - 1) / hrs;
  const secs = won.map(e => (e.res.ms || 0) / 1000).sort((a, b) => a - b)[won.length >> 1];
  console.log(`math lessons: ${won.length} passed, ${recent.length - won.length} failed, median ${Math.round(secs)}s, ${perHour.toFixed(0)} levels/hour` +
    (S.track === 'math' && S.progress ? `   ${S.progress.passed} of ${S.progress.total}, ${(S.progress.remaining / perHour).toFixed(1)} hours left` : ''));
}
