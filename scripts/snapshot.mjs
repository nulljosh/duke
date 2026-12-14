// Read-only: pull every course's XP and level counts from the signed-in profile.
//   DUKE_CHANNEL=chrome node scripts/snapshot.mjs
// Appends one line to docs/courses.jsonl, which scripts/coursecharts.py draws. Needs the runner stopped (one browser per profile).
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';
import { summarizePath } from './guards.mjs';

const D = path.dirname(new URL(import.meta.url).pathname);
const ctx = await chromium.launchPersistentContext(path.join(D, '.pw-profile'), { headless: true, channel: process.env.DUKE_CHANNEL || undefined });
try {
  const jwt = (await ctx.cookies('https://www.duolingo.com')).find(c => c.name === 'jwt_token')?.value;
  if (!jwt) throw new Error('No Duolingo session: run scripts/login.mjs');
  const uid = JSON.parse(Buffer.from(jwt.split('.')[1], 'base64').toString()).sub;
  const page = ctx.pages()[0] || await ctx.newPage();
  await page.goto('https://www.duolingo.com/learn', { waitUntil: 'domcontentloaded' });
  const get = p => page.evaluate(async u => { const r = await fetch(u); return r.ok ? r.json() : { httpError: r.status }; }, `/2017-06-30/users/${uid}${p}`);
  const me = await get('?fields=username,totalXp,streak,creationDate,currentCourseId,courses');
  if (me.httpError) throw new Error(`profile: HTTP ${me.httpError}`);
  const ids = [...new Set([...me.courses.map(c => c.id), 'MATH_BT', 'CHESS_CH', 'MUSIC_MU'])];
  const courses = [];
  for (const id of ids) {
    const j = await get(`/courses/${id}`);
    const s = summarizePath(j.pathSectioned || []);
    const c = me.courses.find(x => x.id === id) || {};
    courses.push({ id, title: { MATH_BT: 'Math', CHESS_CH: 'Chess', MUSIC_MU: 'Music' }[id] || c.title || id, xp: c.xp ?? j.xp ?? null, ...(s || { error: j.httpError || 'no path' }) });
  }
  const days = await get(`/xp_summaries?startDate=2026-08-01&endDate=${new Date().toISOString().slice(0, 10)}`);
  const daily = (days.summaries || []).map(d => [new Date(d.date * 1000).toISOString().slice(0, 10), d.gainedXp || 0]).sort();
  const row = { at: new Date().toISOString(), xp: me.totalXp, streak: me.streak, current: me.currentCourseId, courses, daily };
  const out = path.join(D, '../docs/courses.jsonl');
  fs.appendFileSync(out, JSON.stringify(row) + '\n');
  console.log(`@${me.username}  ${me.totalXp} XP  streak ${me.streak}  on ${me.currentCourseId}  ${daily.length} days of XP`);
  for (const c of courses.sort((a, b) => (b.passed / b.total || 0) - (a.passed / a.total || 0)))
    console.log(`${c.title.padEnd(22)} ${c.total ? (100 * c.passed / c.total).toFixed(1).padStart(5) + '%' : '    ?'}  ${c.passed ?? ''}/${c.total ?? ''}  units ${c.unitsDone ?? ''}/${c.unitsTotal ?? ''}  ${c.xp ?? ''} XP ${c.error ?? ''}`);
} finally { await ctx.close(); }
