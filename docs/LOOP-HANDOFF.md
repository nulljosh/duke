# Duke loop handoff (2026-12-07, 01:55)

## What the loop is
The loop is Stardew Valley, played headless on Duke toward the Community Center. Joshua's standing ask: finish each game in games/README.md to 100%, one at a time, overnight. Send Joshua a screenshot after each day or milestone (SendUserFile). Replies are one line.

Stardew is new on this Mac. The LaCie drive left on 2026-11-29 (with Joshua's dad), taking the Steam library, the Dolphin profile and the Pokemon and Pikmin ROMs. Games reinstall one at a time on the internal disk, only when their turn comes.

## Where things stand
- **Stardew Valley** day 1 is finished and saved. Duke Farm is on Spring 2 at 6am with 15 parsnips planted and watered. The game and Steam are closed. Installed from Steam, SMAPI 4.5.2, and our own mod, Duke Bridge, which writes the game's state and walkable map to ~/.config/Duke/stardew.
- `games/stardew/sv.py` walks by pathfinding on real keys, aims tools with the mouse cursor, clears menus every step, answers yes/no prompts with Y, and opens the front door with the action button. It recovers when stuck.
- Joshua's own saves (Hucka, Josh, Ketchup) are never touched. Only Duke Farm is ours to play.
- **Pikmin 2** is paused at the end of Day 7 (29 Pikmin, 5 of 201 treasures, 940 Poko). It waits until Joshua picks it up again, and its save is on the LaCie.
- **Papers, Please** days 1 to 14 done; day 15 waits on a reboot because the Mac's text reader (Vision OCR) broke machine-wide.
- **Pokemon Sapphire** is parked in Granite Cave (`states/parked.ss`). Its ROM was on the LaCie, so reinstall only when it comes up.
- **FEZ** is beaten; the New Game+ max-out is parked. **Oxygen Not Included** is parked at colony 7, cycle 24.

## Duolingo math on the iMac (2026-12-14, 00:59) - START HERE
- 6,045 of 6,259 levels, 214 left. The runner now lives on the shared iMac, signed in through `scripts/.pw-profile`. Claude stopped at 99% weekly usage (resets Dec 14, 11:00); the runner was left going.
- Start it: `cd scripts && DUKE_CHANNEL=chrome nohup caffeinate -is node run.mjs math >> run.out 2>&1 &`. `cycle.json` has `enabled: false`, which pins math.
- Sign in again: Google refuses Playwright windows. Open plain Chrome on the same profile with `--user-data-dir=<scripts/.pw-profile> --use-mock-keychain`, log in, quit it.
- 0 of the first 4 lessons passed. Two fixes are in but NOT seen working live: info slides no longer count as a loop (`math/11`), and several draggable points are placed from the grader's answer (`solveGraderPoints`, `math/49b`).
- Not looked at yet: `scripts/math-stuck/-and-.json`.
- The iMac was at load 50 to 100 from the Joshua Tree session. Lessons time out more when it is that busy.
- Charts: stop the runner, then `DUKE_CHANNEL=chrome node scripts/snapshot.mjs && python3 scripts/coursecharts.py`.

## Duolingo math on the Mac mini (2026-12-07, 01:55) - older notes
Joshua's ask: focus on math until it is done, then suggest what is next. Duke plays on his own, the session only watches and fixes.
- 5,478 of 6,259 levels at 01:57, 781 left. Both app windows show levels an hour and time left once he has run about 5 minutes. A 5 XP lesson is a replay and not a level, so `bench.mjs` overcounts. Every grade is done (721 of 721 units). What is left is the Topics tab, 66 of 148 done, which is what the phone shows. Phone and web are the same progress.
- Estimate: early to mid afternoon on 2026-12-07, later if new question types jam him.
- Tapered at 79% session usage (resets 06:10): hourly checks, no new solver work. The watcher is off. Amphetamine keeps the Mac awake, and Duke runs without Claude.
- **CHECK FIRST: the chest fix.** An unopened chest makes `/lesson` serve nothing, and one jammed him at 01:53 for 4 tries. `startMathNode()` in `run.mjs` left the page 2s after the click, the likely cause. Since about 01:58 it stays up to 14s until the next node says START and taps again if needed. Not seen on a real chest yet: look for `"ev":"math-chest","cleared":true` in `scripts/log.jsonl`. If `cleared` is false, see `scripts/open-fail-chest.png`.
- Match Madness nodes work: passed at 01:52 for 15 XP. Not checked whether that counted as a level. The intro screen costs about 10s and logs one harmless `math-start-fail`.
- Not seen live yet: going straight from a chest to the next lesson, and hops that start from the topic's own page (`mathSkip`).
- The Claude loop was stopped at 01:55 at 92% of the 5-hour limit. Duke keeps running without it.
- Open from the code review: a solver that throws skips the stuck dump and the hop count, a half-filled tile bank is never retried (`math/49.js`), the pair matcher can tap a tile that was just matched, and the streak detour can strand math on a language.
- After math, or when usage allows: the Mac app gaps at the end of `roadmap.md` (`/mobbin on the native app too. Until a+.`).
- Fixed and pushed tonight: match the pairs, text and picture tiles (`math/21b-keyed-pairs.js`, matches by React tile id); the wait after CHECK ends once the verdict shows (`sleep` in `math/01-*.js`); regular lessons went from about 54 to about 27 seconds.
- Math is pinned while auto-switching is off (`mathPinned()` in run.mjs): no quest detours, and a stall waits 2 minutes and starts another lap, six times, before it leaves.
- The app's start track was changed from `cs` to `math` (`defaults write com.nulljosh.cruise-status startTrack math`), because a reboot had put him back on Czech.
- When he gets stuck: read `scripts/math-stuck/<name>.json` and `.png`, write the solver in `scripts/math/`. Those edits load on the next lesson, no restart. The pre-commit hook caps a file at about 5,000 tokens.
- To restart the runner: kill the `node scripts/run.mjs` process, the status app brings it back in about 10 seconds.
- Usage rule: past about 80% of the session or the week, hourly checks only and no new solver work. Past about 90%, update this file, push and stop the loop.
- Few background tasks: one watcher, no stacked waiters, no extra agents.

## Next, in order
1. Duolingo math, Duke: watch it to 100%, fix whatever question type stops him. At 100%, turn auto-switching back on and set startTrack back to `cs`. Then chess (85%), then the Japanese `orderTapComplete` solver: 367 of 381 Japanese lessons since 12-05 earned nothing, and the log needs the values of tokens, displayTokens and exampleTokens first. Chinese is the same story (story loops and characterWrite).
2. Stardew day 2 onward on Duke Farm with `python3 -u sv.py play` in games/stardew: the day loop (water, harvest, replant, sleep), then work toward the Community Center bundles.
- Open: the Mac menu bar panel's word tiles overlap the XP line.
3. Undertale is next after Stardew. Reinstall it from Steam when Stardew is done or stuck.
4. After the usage reset, rerun /mobbin on the Games window and the landing, using the open rows of roadmap.md "Mobbin gap matrix 2" (screens were not fetched for it).
5. Pikmin 2, Papers, Please, Pokemon Sapphire and the rest of the queue wait for Joshua's say-so.

## Stardew how-to
- **Fresh farm only:** `games/stardew/start.sh`. Use it for a brand new farm, never on the existing Duke Farm save.
- **Existing Duke Farm save:** load it from the title screen, then run `python3 -u sv.py play` in `games/stardew`.
- **Mod:** the Duke Bridge source lives in the repo (uncompiled). Reads only. Its output is in ~/.config/Duke/stardew.
- **Logs and state** sit in ~/.config/Duke/stardew. Keep git commits to exact paths, and never commit anything copied from a Steam install.

## Git
Commit by exact path, and push. Keep games/ free of Steam files.

## CI
GitHub Actions has been stopped since 2026-10-26 by an account billing limit, which is Joshua's fix. Tests pass locally.

## Restart prompt
```
/loop play Stardew Valley on Duke toward the Community Center (new farm, never touch the Hucka/Josh/Ketchup saves) until session usage hits 80% or the game is completed. Resume with games/stardew/start.sh only for a brand new farm. For the existing Duke Farm save, load it from the title screen, then run python3 -u sv.py play in games/stardew.
```

Duolingo math restart prompt:
```
/loop check duke's Duolingo math and keep it moving until it is 100%. Read docs/LOOP-HANDOFF.md first. Taper off as usage runs out.
```
