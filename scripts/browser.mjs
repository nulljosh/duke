// The steps that need a live page, each taking the page as its first argument. run.mjs passes Duolingo's; browser.test.mjs passes
// a stand-in page in a clean browser, so the tests run the same code Duke does.
const sleep = ms => new Promise(r => setTimeout(r, ms));

export const realDrag = async (page, from, to) => {
  await page.mouse.move(from[0], from[1]); await page.mouse.down(); await sleep(120);
  await page.mouse.move(to[0], to[1], { steps: 15 }); await sleep(120); await page.mouse.up();
};

// Run a math lesson; each time it stops on 'needdrag', do the drag with the real mouse and run it again (3 drags at most).
export const dragRetries = async (page, runLesson, log = () => {}) => {
  let r = await runLesson();
  let drags = 0;
  while (r.ok && r.res && String(r.res.tail || '').includes('needdrag') && drags < 3) {
    const plan = await page.evaluate(() => (window.__duo.pendingDrag ? __duo.pendingDrag() : null)).catch(() => null);
    // 'tokenslots' is a sentinel (from/to both [0,0]) for a *multi*-token
    // drag sequence autoDrag drives internally via dragXY() — a single
    // external drag can't answer it, and dragXY is itself the same
    // synthetic-event path that never works on this widget (documented
    // dead end). Nothing to click here; go straight to skip/advance.
    if (!plan || (plan.from[0] === 0 && plan.from[1] === 0 && plan.to[0] === 0 && plan.to[1] === 0)) break;
    drags++;
    await realDrag(page, plan.from, plan.to);
    await sleep(800);
    log({ ev: 'math-drag', plan, attempt: drags });
    r = await runLesson();
  }
  return { r, drags };
};

// held click: instant down/up is ignored by the Rive chess board
const click = async (page, [x, y]) => { await page.mouse.move(x, y); await page.mouse.down(); await sleep(90); await page.mouse.up(); await sleep(550); };
export const fen = (page) => page.evaluate(() => { try { return __duo.liveFen(); } catch (e) { return null; } });
// a chess move: select + drop with a held click, drag as fallback, verify via live FEN change
export const chessMove = async (page, pts, log = () => {}) => {
  const [a, b, promo] = pts;
  const before = await fen(page);
  for (let attempt = 0; attempt < 3; attempt++) {
    // Drag first: since 2026-12-21 the held click-click misses on attempt 0 almost every move and the drag lands (3s saved a move).
    if (attempt % 2 === 0) {
      await page.mouse.move(a[0], a[1]); await page.mouse.down(); await sleep(120);
      await page.mouse.move(b[0], b[1], { steps: 12 }); await sleep(120); await page.mouse.up();
    } else { await click(page, a); await click(page, b); }
    await sleep(300);
    // ponytail: the drop alone may already auto-promote to queen (no picker shown) —
    // check before firing the extra promo click, which otherwise lands as a bogus
    // third click and gets read as an illegal follow-up move on the dropped piece.
    let changed = before === null; for (let i = 0; i < 4 && !changed; i++) { await sleep(250); changed = (await fen(page)) !== before; }
    if (changed) return true;
    if (promo) {
      await click(page, promo);
      for (let i = 0; i < 4 && !changed; i++) { await sleep(300); changed = (await fen(page)) !== before; }
    }
    if (changed) return true;
    log({ ev: 'move-retry', attempt, from: a, to: b, promo });
  }
  return false;
};

export const hasChallenge = (page) => page.evaluate(() => !!document.querySelector('[data-test^="challenge "], [data-test="stories-element"]'));

// walk the tree and pick the next non-radio level by URL (0-based tree, 1-based URL),
// advancing localStorage.treeCursor each call so repeated calls rotate through levels
export const pickTreeTarget = (page) => page.evaluate(() => {
  const units = [...document.querySelectorAll('[data-test^="skill-path-unit-"]')]; if (!units.length) return null;
  const uo = units.some(u => u.dataset.test.endsWith('-0')) ? 1 : 0;
  const cur = JSON.parse(localStorage.treeCursor || '0');
  const list = [];
  for (const u of units) for (const l of u.querySelectorAll('[data-test^="skill-path-level-"]')) {
    const m = l.dataset.test.match(/skill-path-level-(\d+) skill-path-level-(\w+)/);
    if (m && m[2] !== 'duo_radio') list.push([+u.dataset.test.replace('skill-path-unit-', '') + uo, +m[1] + 1]);
  }
  if (!list.length) return null;
  const i = cur % list.length; localStorage.treeCursor = String(cur + 1);
  return list[i];
});

// buttons with no data-test: end-of-lesson upsells (Legendary, streak, quests)
export const clickByText = (page) => page.evaluate(() => {
  const live = (b) => b && !b.disabled && b.getAttribute('aria-disabled') !== 'true';
  const pn = document.querySelector('[data-test="player-next"]');
  const n = (live(pn) ? pn : null) ||
    // aria-disabled, not just .disabled — Duolingo disables buttons that way,
    // and clicking a dead one reports success to the caller. Same class of bug
    // that cost a whole overnight run.
    [...document.querySelectorAll('button')].find(b => live(b) && /^START \+\d+ XP$/i.test(b.innerText.trim())) ||
    [...document.querySelectorAll('button')].find(b => live(b) && /^(CONTINUE|NO THANKS|GOT IT|CLAIM|KEEP LEARNING)$/i.test(b.innerText.trim()));
  if (n) { n.click(); return n.innerText.trim(); }
  return null;
});

// The START (or OPEN, on a chest) tip floats over the node on the path; the node itself is 77px below it.
export const clickStartTip = async (page) => {
  const tip = page.getByText(/^(start|open)$/i).filter({ visible: true }).first();
  await tip.waitFor({ timeout: 8000 });
  await tip.evaluate(e => e.scrollIntoView({ block: 'center' })); await sleep(600);
  const b = await tip.boundingBox(), chest = /open/i.test(await tip.innerText());
  await page.mouse.click(b.x + b.width / 2, b.y + b.height / 2 + 77);
  return { b, chest };
};
export const clickStartPopup = async (page) => {
  // The visible one: a hidden popup from another node stays in the DOM, and clicking it does nothing (2026-12-20).
  const go = page.getByText(/^start \+\d+ xp$/i).filter({ visible: true }).first();
  await go.waitFor({ timeout: 4000 }); await sleep(500);   // a click mid pop-in animation is dropped
  await go.evaluate(e => (e.closest('a,button') || e).click());   // a mouse click times out on Match Madness nodes
};

// Step a story until it leaves the screen (10 minutes at most). One that nothing can answer for `maxIdle` half seconds is closed,
// and `dump` says what shape it was: log it, don't guess it.
export const playStory = async (page, { maxIdle = 120, maxMs = 10 * 60e3 } = {}) => {
  let idle = 0; const t0 = Date.now();
  while (Date.now() - t0 < maxMs) {
    const s = await page.evaluate(() => __duo.storyStep()).catch(e => 'ERR:' + e);
    if (!s) {
      if (++idle > maxIdle) {
        await page.evaluate(() => { const q = document.querySelector('[data-test="close-button-stories"], [data-test="quit-button"]'); q && q.click(); });
        await sleep(1000); await clickByText(page);
        return { aborted: true, dump: await page.evaluate(() => { const e = __duo.storyEl() || {}; return { type: e.type, keys: Object.keys(e).slice(0, 40) }; }).catch(() => null) };
      }
      await sleep(500); continue;
    }
    idle = 0;
    if (!await page.evaluate(() => !!document.querySelector('[data-test="stories-player-continue"], [data-test="stories-player-done"], [data-test="stories-element"]'))) break;
  }
  return { aborted: false };
};
