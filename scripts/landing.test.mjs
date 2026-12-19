// The landing's demo, without a browser: the typed command has to be the thing the card is playing, and it has to work.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import { spawnSync } from 'node:child_process';

const root = new URL('..', import.meta.url);
const read = (p) => fs.readFileSync(new URL(p, root), 'utf8');
const games = JSON.parse(read('games/games.json'));
const html = read('web/index.html');

const window = {};
vm.runInNewContext(read('web/demo.js'), { window, document: { getElementById: () => null }, matchMedia: () => ({ matches: true }), setTimeout });
const demo = window.DUKE_DEMO;

test('every demo step names the command for the game it shows', () => {
  assert.ok(demo.length > 5);
  for (const step of demo) {
    const [, id, arg] = step.cmd.match(/^duke play (\w+)(?: (\w+))?$/) ?? [];
    const game = games.find((g) => g.id === id);
    assert.ok(game, `${step.cmd}: not in games.json`);
    assert.ok(step.out, `${step.cmd}: no result line`);
    if (step.type === 'game') assert.equal(step.game.slice(0, 7), game.name.slice(0, 7), step.cmd);
    else assert.ok(id === 'duolingo' && arg, `${step.cmd}: Duolingo needs a track`);
  }
});

test('bin/duke can start every game in the demo', () => {
  const sh = read('bin/duke');
  for (const id of new Set(demo.map((s) => s.cmd.split(' ')[2]))) {
    const direct = new RegExp(`^  ${id}[|)]`, 'm').test(sh);
    assert.ok(direct || games.find((g) => g.id === id).play, `duke play ${id} does nothing`);
  }
  const unknown = spawnSync('sh', [new URL('bin/duke', root).pathname, 'play', 'nosuchgame'], { encoding: 'utf8' });
  assert.equal(unknown.status, 2);
  assert.match(unknown.stderr, /no game called nosuchgame/);
});

test('the game list sits under the right heading and its frames exist', () => {
  const heads = { 'Playing now': 'playing', Beaten: 'beaten', Paused: 'parked' };
  let seen = 0;
  for (const [, head, list] of html.matchAll(/<h2 class="g-head">(.*?)<\/h2>\s*<ul[^>]*>([\s\S]*?)<\/ul>/g)) {
    for (const [, id] of list.matchAll(/--game: var\(--g-(\w+)\)/g)) {
      seen++;
      assert.equal(games.find((g) => g.id === id).status, heads[head], id);
    }
  }
  assert.equal(seen, games.filter((g) => g.status !== 'queue').length);
  for (const [, src] of html.matchAll(/src="(shots\/[^"]+)"/g)) assert.ok(fs.existsSync(new URL('web/' + src, root)), src);
});

test('progress in games.json has a goal and agrees with the line', () => {
  const counted = games.filter((g) => 'done' in g || 'goal' in g);
  assert.ok(counted.length);
  for (const g of counted) {
    assert.ok(g.unit && g.goal > 0 && g.done >= 0 && g.done <= g.goal, g.id);
    const said = g.done === 1 ? /\bone\b|\b1\b/ : new RegExp(`\\b${g.done}\\b`);
    assert.match(g.line, said, `${g.id}: the line does not say ${g.done}`);
    if (g.status === 'beaten') assert.equal(g.done, g.goal, g.id);
  }
});
