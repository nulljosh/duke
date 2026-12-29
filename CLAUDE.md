# Working on this solver

## After any app/App/*.swift change: rebuild and relaunch

The menu bar app doesn't hot-reload — a source edit does nothing until a new
binary replaces the running one. A LaunchAgent
(`~/Library/LaunchAgents/com.nulljosh.cruise-status.plist`, RunAtLoad +
KeepAlive) keeps it running from `~/Applications/Duke.app`, a copy outside
`app/build` because disk cleanups wipe build dirs and the login agent then
points at nothing (that is how the runner died on 2026-10-22). Never launch
a copy from anywhere else, or you get two copies fighting for the same menu
bar slot. After editing anything under `app/App/`:

```bash
cd app && xcodegen generate
xcodebuild -scheme DukeStatus-macOS -configuration Debug \
  -derivedDataPath build build
ditto build/Build/Products/Debug/Duke.app ~/Applications/.Duke-new.app
mv ~/Applications/Duke.app ~/Applications/.Duke-old.app && mv ~/Applications/.Duke-new.app ~/Applications/Duke.app
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f ~/Applications/Duke.app
launchctl kickstart -k gui/$(id -u)/com.nulljosh.cruise-status
rm -rf ~/Applications/.Duke-old.app
```

Swap, register, kickstart. Copying over the running bundle, or `killall` right
after a swap, gets the first relaunch SIGKILLed ("Launch Constraint
Violation") and puts a "Duke quit unexpectedly" dialog on Joshua's screen
(2026-10-25). The Mac target signs with Developer ID, not ad-hoc, so macOS
keeps one identity across rebuilds and doesn't re-ask for Documents access.

Don't `open` the built .app yourself — that spawns a second, launchd-blind
process. Just kill the running one; the agent restarts it. Verify exactly
one is running after: `pgrep -fl "Duke.app/Contents/MacOS/Duke"`
should print one line.

Do this automatically at the end of a Swift-editing turn — don't wait to be
asked "restart the app." No new launchd/cron watcher for this rebuild step
itself (see `~/CLAUDE.md` "No background automation") — it's a manual step
folded into the edit, riding the LaunchAgent that already exists.

## Live track switch (2026-09-09)

`run.mjs`'s HTTP server (port 8737) takes `POST /switch?track=<x>` in
addition to `GET /state`/`GET /log`. It sets a `pendingTrack` module var;
the outer `while (true)` loop picks it up at the top, PATCHes
`currentCourseId` via the (now-extracted) `setCourse()` helper, flips the
mutable `track`/`isMath`/`isChessTrack` bindings, and lets the existing
`inject()` logic load the right script set on the next `openLesson()`. No
process restart — the Chromium/profile/cookies stay put. The status app's
icon row calls this. If you add a track, add it to the app's `tracks`
array too (`app/App/ContentView.swift`).

## Layout (2026-09-09 rewrite)

One Playwright runner, `scripts/run.mjs <track>`, replaces the three
overlapping loops (`boot.js` in-page, `langBoot.js` in-page, `chessRunner.mjs`
Playwright) plus the Chrome-extension injection path (`ext.js`,
`autostart.js`, `manifest.json`) and the plain-file server (`serve.py`). All
deleted — `run.mjs` owns the browser directly, so there is nothing left to
inject into.

- `scripts/solver.js` — the browser-side solver for language, chess, and
  music. Loaded via `page.addScriptTag`. Self-contained: does not depend on
  `math/`.
- `scripts/math/` — 52 ordered pieces of the old `math.js` (split 2026-10-28; `run.mjs` joins them back into one script), former `duo.js` / `math-legacy.js`, pruned 2026-09-09
  by an instrumented hit-trace: every function body got a `__hit(id)` call,
  a Playwright run drove `math` for real (autoLesson(), not the generic
  `run(15)` fallback — that one only hits the bail path), and every
  `const base = D.foo; D.foo = wrap(base)` wrapper layer whose body never
  fired got deleted (this is safe without touching anything else — each
  wrapper reads `window.__duo.foo` fresh, so removing a dead layer just
  makes the next surviving one capture its base one link further back; the
  final/active layer for every name is never deleted by this pass). 21,624
  lines -> 19,142. Grader-extraction + geometry pipeline (transformations,
  trig, statistics, widget-family solvers) mostly survived intact — the
  trace only exercised arithmetic-drill and token-slot-algebra content, so
  untouched families (geometry/SVG diagram reading, stats, trig,
  transformations) still have exactly one definition each, just unverified
  by this particular run. `compile()`'s hand-rolled LaTeX expression
  evaluator was replaced with `math.evaluate()`/`math.parse()` from
  `scripts/mathjs.min.js` (a local UMD bundle, copied from
  `curvely/node_modules/mathjs/lib/browser/math.js` — no network
  dependency); the LaTeX normaliser (`\frac`, `\sqrt`, `\pi`, `\cdot`,
  implicit multiplication) stays, it just hands `math/` a plain algebraic
  string instead of building one for `new Function()`. If you touch math
  logic, this is the file — the same "never stack another wrapper" rule
  below still applies inside it.
- `scripts/mathjs.min.js` — mathjs UMD bundle, math track only. Loaded
  before `math/` so `math` is defined at solver-script-eval time.
- `scripts/js-chess-engine.js` — bundled js-chess-engine 2.4.6, used for bot
  matches (`chal().match`) only, not puzzles.
- `scripts/solver.test.mjs` — pure-function tests (`node --test`), no
  browser: tile-text normalisation, `puzzleBest()`'s FEN-key lookup, chess
  board/promotion geometry.

## Math track: real mouse for drags, autoLesson() not run(15)

`run.mjs`'s math branch drives `__duo.autoLesson()` (12-min watchdog race,
mirroring the old `boot.js`), not `__duo.run(15)` — `run(15)` is a generic
fallback loop that halts `{stop:'manual'}` on the first widget it can't
click and never actually solves anything. When `autoLesson()` bails with
`needdrag`, `__duo.pendingDrag()` exposes the plan's `{from, to}` (page CSS
px — `plan()` already resolves iframe-local rects to page space) and
`run.mjs` performs a real held Playwright drag, then calls `autoLesson()`
again (up to 3 times). Synthetic pointer events (`dragSynth()`) never worked on
the token-bank/slider widgets, don't re-try them. Since 2026-12-06 `dragXY()`
calls `__realDrag`, Playwright's real mouse lent to the page by `run.mjs`, so
multi-token drags (`kind:'tokenslots'`) work from inside the solver. A failed
lesson saves the widget's data and a screenshot to `scripts/math-stuck/`. Read
that before writing a new solver.
Two failed lessons in a row and `run.mjs` hops to the next unfinished math topic
(`nextMathTopic()`, the "Jump here?" button, which is not a test). Every wait in
the solver goes through one speed knob, `sleep` in `math/01-*.js` (0.4 since
2026-12-06). It loads fresh each lesson, so `math/` edits need no restart. The one exception is
`keyedPairs()` (`math/21b-*.js`), which uses real milliseconds because the pair
board animates at its own pace: faster taps get dropped. With auto-switching off,
math is pinned (`mathPinned()`): no quest detours, and a stall starts another lap.

## Grader search (2026-12-20)

Every math challenge ships its `grading_function`, and the answer's numbers are usually written in it. `math/53-grader-search.js` takes the widget's output (`getOutputVariables()`), fills its number slots, empty lists and `{x,y}` points from the grader's own constants, small integers and multiples of pi, and keeps the first one `grade()` accepts; `solveInteractive` then forges it. Slot builds (`final_expression`) search token orders through the widget's own update subscribers or its `INPUT_VARIABLES` (`math/49.js`). `node scripts/math-replay.mjs` replays every saved `math-stuck/` case through the search: run it after any change, and add a strategy there before writing a per-widget solver. A typed, choice or dialogue step drops every drag plan (`math/33.js`), whatever graph sits above it.

## Math levels the web won't open (2026-12-20)

Some multistep lessons (`math_multistep_lesson`, unit 837 "Graph a polynomial using
multiplicity") come back from `POST /2023-05-23/sessions` with zero challenges, so the page
throws "No challenges present in session" and bounces to `/learn`, and every level after it
stays locked. `run.mjs` routes that request: when it is empty, it asks for a sibling skill in the
same unit (`skillId` swapped, `progressActionJson` kept) and hands the page that session. Finishing
it credits the stuck node. Its `math-ms-probe` log line shows each try. Closing an empty
session with a bare `PUT /sessions/{id}` returns 400, so don't retry that. A level that
won't open also makes the runner hop topics after two failed opens, and each failed open
logs the navigation trail and the session request.

## The one rule that matters: don't stack wrappers

This is exactly how `duo.js` (now `math/`) grew to 21k+ lines with
only a fraction actually live. If a fix "doesn't take", or two behaviours
both fire and undo each other, an OLDER version of that function is still in
the chain somewhere above your new one. **Delete the stale block. Never
layer another one on top of it.** This is a git repo — delete freely,
history is recoverable.

`solver.js` has no wrapper chains by design: one definition per function.
Keep it that way — edit the function in place, don't shadow it.

## Traps that keep costing time (language / chess / stories — solver.js)

- Choice `innerText` is doubled ("eștiești"). `strip()` removes a leading
  shortcut digit and compares by exact match — never `includes()` (a bare
  "e" false-matches inside "ești").
- Word-bank tiles in language challenges are real `<button>`s and DO take a
  native `.click()` — this is NOT true of Math's token bank (a different,
  synthetic-event-hostile widget in `math/`; `run.mjs` now drives its
  drags with a real Playwright mouse instead, see above). Don't port a fix
  from one to the other.
- The chess board is a Rive **canvas**. Synthetic pointer events do nothing.
  A click needs a real held mouse-down (90ms) then up, and two clicks need
  ~550ms between them or the second is swallowed.
- `chal().match.boardFen` and `challengeState.guess.moveHistory` both lag the
  bot's actual reply. `liveFen()` (a `useRef` found by walking fiber
  `memoizedState` a few frames above the board canvas) is the only live
  position — always plan from it, never from those two.
- `computer`/Playwright-mouse coordinates from `chessPlan()`/`chessSquares()`
  are in **screenshot space** (1568px wide), not CSS px — scale by
  `1568/innerWidth` going in, and back by the inverse before calling
  `page.mouse`. `run.mjs` already does this; don't double-apply it.
- Promotion picker geometry (`promo()`) is inset from the board rect by
  measured constants (9.75%/10%/80% for the board, 0.8s/2.2s for the queen
  icon) — if Duolingo resizes the board these need re-measuring against a
  screenshot, not guessed.
- `solveLang()` returns `null` on any shape it doesn't recognise —
  `run.mjs` then skips via `player-skip` and logs the challenge's
  `correct*`/`solution*`/`choices`/`pairs` keys to `log.jsonl`. Check that
  log before writing a new branch, don't guess the shape.

## Testing a change

```bash
node --check scripts/solver.js && node --check scripts/run.mjs && for f in scripts/math/*.js; do node --check $f; done
node --test scripts/solver.test.mjs
node scripts/math-replay.mjs   # replays every saved math-stuck case through the grader search
```

For a live check, run `node run.mjs <track>` — it launches its own Chromium,
no separate reload step needed (edit the file, Ctrl-C, rerun).

## Recovery checkpoint (2026-09-18)

Romanized word-bank tiles must use their `*-challenge-tap-token` label, not innerText. The runner now bounds repeated challenge attempts across feedback screens and counts lessons only when XP rises. All 52 tests pass; changes pushed. Sustained live XP recovery still needs confirmation. A profile backup is at `/tmp/duke-profile-backup-20260918`.

## The loop

The live `/loop` (Pikmin 2 to the end, streamed to twitch.tv/nulljosh1 with sound) is handed off in `docs/LOOP-HANDOFF.md`. Read it before resuming, and keep its restart prompt current.

## Games (merged 2026-10-25)

Duke is the one autopilot for games and software. Duolingo lives in `scripts/` and `app/`. Conveyer was folded in on 2026-10-25 as a clean copy (its history stays in the archived `nulljosh/conveyer`): `games/factorio/` (Factorio via FLE, its own CLAUDE.md and docs/LOOP-HANDOFF.md still apply), `games/gdt/` (Game Dev Tycoon bridge mod and driver), `games/fez/`. `games/mirage/` (2026-10-26) plays Mirage, our own platformer inside Joshua Tree, from the state lines the game prints; its route feeds joshuatree's checks. Ignored local state (`.env`, `.fle`, `models`, `.gdt-save-backup`, `runs`) moved with them and stays gitignored.

Hard rules that came along:
- Never touch Game Dev Tycoon save slot 3, it is Joshua's real 2014 save. Our studio plays in slot 5.
- On an FLE (Docker) server, never let Factorio autosave and never join with the real client: either one crashes it and rolls the world back. The native server (`games/factorio/scripts/native.sh`) does both safely.
- Never commit sprites copied from a Steam install.
- Back up a game's save folder before the first run, and play only in an empty slot.

## The iPhone has its own math course (2026-12-21)
Duolingo serves a different `MATH_BT` tree by user agent. The web one read 100% while Joshua's phone still had 136 lessons open, so math now always plays and counts the phone's: `phoneMath()` in `run.mjs` fetches it with `PHONE_UA` and swaps it into the page's account request and every `/courses/MATH_BT` read. An old version number in that agent gets an old tree, so if the counts drift from the phone's Topics tab, raise it to the current App Store version. "Daily Refresh" is dropped, since it resets every day. `asLessons()` turns the four phone-only kinds (Math Coach talks, life skills, stories, and newer Match Madness, which answers the web with a 500) into a normal lesson from the same unit that still credits their own node. It has to happen in the tree: swapping the `/sessions` reply instead crashes the page. When Joshua says the phone shows something open, believe the phone.

## Never open .pw-profile in Chrome (2026-12-21)
The runner's profile belongs to Playwright's bundled Chromium. Opening it with `channel: 'chrome'` can't decrypt Chromium's cookies, so Chrome drops them and the runner is signed out (it happened once, from a probe). Probes on that profile take the runner's own launch options, with the runner stopped first. To sign back in, `node scripts/login.mjs` opens a window.
