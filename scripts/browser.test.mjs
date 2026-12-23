// browser.mjs against a stand-in page in a clean, throwaway browser. Never the runner's own profile (.pw-profile).
import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { chromium } from 'playwright';
import * as B from './browser.mjs';

let browser, page;
const show = async (body) => {
  await page.unrouteAll();
  await page.route('http://duke.test/', r => r.fulfill({ contentType: 'text/html; charset=utf-8', body: `<!doctype html><body style="margin:0">${body}</body>` }));
  await page.goto('http://duke.test/');
};
before(async () => { browser = await chromium.launch(); });
after(() => browser?.close());
beforeEach(async () => { await page?.context().close(); page = await browser.newPage({ viewport: { width: 1400, height: 900 } }); });

test('the START node is opened from its floating tip, then its visible popup', async () => {
  // Far down the page, with a dead popup from another node earlier in it: both have cost real runs.
  await show(`<button style="display:none" onclick="window.wrong=1">START +10 XP</button><div style="height:1500px"></div>
    <div style="position:relative;height:600px"><div style="position:absolute;left:300px;top:0;width:80px;height:40px;line-height:40px">START</div>
    <button style="position:absolute;left:305px;top:62px;width:70px;height:70px" onclick="setTimeout(() => pop.hidden = false, 300)">node</button>
    <a id="pop" hidden style="position:absolute;left:250px;top:150px" onclick="window.opened=1">START +15 XP</a></div>`);
  assert.equal((await B.clickStartTip(page)).chest, false);
  await B.clickStartPopup(page);
  assert.deepEqual(await page.evaluate(() => [window.opened, window.wrong]), [1, undefined]);
});

test('an OPEN tip is a chest', async () => {
  await show('<div style="position:absolute;left:300px;top:200px">OPEN</div>');
  assert.equal((await B.clickStartTip(page)).chest, true);
});

test('the tree walk rotates through levels and never picks radio', async () => {
  await show(`<div data-test="skill-path-unit-0"><i data-test="skill-path-level-0 skill-path-level-skill"></i><i data-test="skill-path-level-1 skill-path-level-duo_radio"></i></div>
    <div data-test="skill-path-unit-1"><i data-test="skill-path-level-0 skill-path-level-story"></i></div>`);
  const got = []; for (let i = 0; i < 3; i++) got.push(await B.pickTreeTarget(page));
  assert.deepEqual(got, [[1, 1], [2, 1], [1, 1]]);
  await show('<p>no path here</p>');
  assert.equal(await B.pickTreeTarget(page), null);
});

test('end screens: a dead button is never reported as clicked', async () => {
  await show(`<button data-test="player-next" aria-disabled="true" onclick="window.dead=1">CHECK</button><button onclick="window.ok=1">No thanks</button>`);
  assert.equal(await B.clickByText(page), 'No thanks');
  assert.deepEqual(await page.evaluate(() => [window.dead, window.ok]), [undefined, 1]);
  await show('<button aria-disabled="true">CONTINUE</button>');
  assert.equal(await B.clickByText(page), null);
});

test('a question on screen is seen, an empty path is not', async () => {
  await show('<div data-test="challenge challenge-translate"></div>'); assert.equal(await B.hasChallenge(page), true);
  await show('<div data-test="skill-path-unit-0"></div>'); assert.equal(await B.hasChallenge(page), false);
});

// A board that only takes the move on the nth try, the way Duolingo's does.
const board = (takes) => `<script>let n = 0, down = null; window.__duo = { liveFen: () => n >= ${takes} ? 'after' : 'before' };
  addEventListener('mousedown', e => down = [e.clientX, e.clientY]);
  addEventListener('mouseup', e => { if (e.clientX === 300 && e.clientY === 300) n++; });</script>`;
test('a chess move is tried again until the board changes', async () => {
  const log = [];
  await show(board(1)); assert.equal(await B.chessMove(page, [[100, 100], [300, 300]], e => log.push(e)), true);
  assert.equal(log.length, 0);
  await show(board(2)); assert.equal(await B.chessMove(page, [[100, 100], [300, 300]], e => log.push(e)), true);
  assert.equal(log.length, 1);
  await show(board(99)); assert.equal(await B.chessMove(page, [[100, 100], [300, 300]], e => log.push(e)), false);
  assert.equal(log.length, 4);
});

test('a drag moves in steps and lets go on the target', async () => {
  await show(`<script>window.ev = []; for (const t of ['mousedown', 'mousemove', 'mouseup']) addEventListener(t, e => ev.push([t, e.clientX, e.clientY, e.buttons]));</script>`);
  await B.realDrag(page, [50, 60], [250, 160]);
  const ev = await page.evaluate(() => window.ev);
  assert.deepEqual(ev.find(e => e[0] === 'mousedown').slice(1, 3), [50, 60]);
  assert.ok(ev.filter(e => e[0] === 'mousemove' && e[3] === 1).length >= 10);
  assert.deepEqual(ev.at(-1).slice(0, 3), ['mouseup', 250, 160]);
});

test('a math drag is tried again until the lesson moves on, three times at most', async () => {
  // The stand-in lesson asks for a drag until one has been let go on the target `takes` times.
  const widget = (takes, to = [300, 200]) => `<script>window.n = 0; addEventListener('mouseup', e => { if (e.clientX === 300 && e.clientY === 200) n++; });
    window.__duo = { pendingDrag: () => ({ from: ${to[0] ? '[100, 100]' : '[0, 0]'}, to: ${JSON.stringify(to)} }) };
    window.tail = () => n >= ${takes} ? 'done' : 'needdrag';</script>`;
  const run = async () => ({ ok: true, res: { tail: await page.evaluate(() => tail()) } });
  const log = [];
  await show(widget(2));
  assert.deepEqual(await B.dragRetries(page, run, e => log.push(e)), { r: { ok: true, res: { tail: 'done' } }, drags: 2 });
  assert.deepEqual(log.map(e => [e.ev, e.attempt]), [['math-drag', 1], ['math-drag', 2]]);
  await show(widget(99));
  assert.equal((await B.dragRetries(page, run)).drags, 3);
  await show(widget(99, [0, 0]));   // the multi-token marker: nothing one drag can answer
  assert.equal((await B.dragRetries(page, run)).drags, 0);
  assert.equal(await page.evaluate(() => window.n), 0);
  assert.deepEqual(await B.dragRetries(page, async () => ({ ok: false, err: 'x' })), { r: { ok: false, err: 'x' }, drags: 0 });
});

test('a story plays to its end, and one nothing can answer is closed and described', async () => {
  await show(`<div data-test="stories-element"></div><script>let k = 0; window.__duo = { storyStep: async () => { if (++k === 3) document.querySelector('div').remove(); return 'cont'; } };</script>`);
  assert.deepEqual(await B.playStory(page), { aborted: false });
  await show(`<div data-test="stories-element"></div><button data-test="close-button-stories" onclick="window.shut=1">x</button>
    <script>window.__duo = { storyStep: async () => null, storyEl: () => ({ type: 'NEW_KIND', a: 1 }) };</script>`);
  assert.deepEqual(await B.playStory(page, { maxIdle: 1 }), { aborted: true, dump: { type: 'NEW_KIND', keys: ['type', 'a'] } });
  assert.equal(await page.evaluate(() => window.shut), 1);
});
