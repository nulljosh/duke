# Duke loop handoff (2026-12-06, evening)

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

## Duolingo math (Duke, 2026-12-06)
- Duke was looping on Japanese for no XP, so it was switched to math. Auto-switching is off, so it stays on math until Joshua turns it back on.
- Math is at 5,404 of 6,259 levels, 855 left, as of 21:30. 87 topics were unfinished at the last map read, all open at once. The 27 hour estimate (31.9 levels an hour) only holds once the blocker below is fixed. The 10 hour target is not met. Tonight: 12 lessons passed, 28 failed. A clean lesson takes about 45 seconds.
- Topic hopping landed on "Greatest common factor with fractions", and two lessons in a row passed after it.
- Fixed and pushed: multi-tile drags use a real mouse, tile-slot questions and factor trees get solved, waits are shorter, and after two failed lessons it hops to the next topic. The picture-choice fix for ratio questions is pushed but NOT yet proven live.
- Blocker: "match the pairs" questions stop Duke in topic after topic (stuck:mathChallengeBlob), so expect almost no progress until there is a solver. Data is saved in scripts/math-stuck/match-the-pairs.json and .png, on this Mac only. No timer is running, the session was closed.
- There is no skip. The "Jump here?" button only opens the next topic.

## Next, in order
1. Duolingo math, Duke: write a solver for "match the pairs" from scripts/math-stuck/match-the-pairs.json and .png. Check math-stuck/ for other new question types and add solvers. Confirm the picture-choice fix live. When math hits 100%, turn auto-switch back on.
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
/loop fix duke's match-the-pairs blocker (scripts/math-stuck/match-the-pairs.json), make sure he is on the math track with auto-switching off, then keep Duolingo math moving until it is 100%. Read docs/LOOP-HANDOFF.md first.
```
