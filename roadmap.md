# Roadmap

> Priority tier 5 (2026-10-17): exploratory, this year. Order: live blockers, ship pushes, active features, portfolio, exploratory. See ~/Documents/Code/LOOP-HANDOFF.md.

## Papers, Please (active, 2026-10-27)

Second ending 2 on day 10 (the family starved from the slow early days), so the run restarted from day 2 with the fast bot; day 3 running. `day.py <day>` runs night, walk and booth; `--title` from the title screen (finds the day's newest save by text), `--resume` mid-booth. Rules in rules.py (tests run without the game), RULES.md has days 7 to 31.

- [ ] Booth: measure height against the wall lines (day 7 ID card penalty), work-until vs duration, the spoken purpose vs the permit.
- [ ] Day 9 on: RULES.md, one rule per day, each from a real citation. Hard days: 13 (ID supplement), 14 (wanted faces), 18 (denial reasons), 23 and 31 (attacks: aim and shoot).
- [ ] Target ending 20 on day 31: deny every EZIC task, burn both gifts, shoot the two attackers before the charge.

## Benchmarks: finishing Duolingo (measured 2026-10-02)
"Finished" means every course on the account at 100%, plus math and chess. Run
`node scripts/bench.mjs` for the live numbers; it reads `log.jsonl` only.

Where we are: 441k XP, 23 language courses tracked, 2 at 100% (Greek, Hindi),
Russian at 99%. Average course is 20%. Pace over the last 5 days is about 69
course-percent points a day and 16k XP a day. Finishing the 23 tracked courses
is roughly 1.8k points, about 570k more XP, so the end lands near 1M XP.

| Milestone | Gate | ETA from 10-02 |
|---|---|---|
| 500k XP | total XP | 4 days |
| Average course 25% | bench.mjs | 2 days |
| Russian, Polish, Arabic at 100% | the three furthest along | 1 week |
| Chess at 100% | 328 levels left at 85% | 1 week |
| Average course 50% | bench.mjs | 10 days |
| 750k XP | total XP | 3 weeks |
| Average course 75% | bench.mjs | 19 days |
| Math at 100% | about 98.5%, about 95 levels left at 2026-12-20 afternoon, about 35 levels an hour. Lessons that crashed on a stack overflow are fixed, and a grader search solves new puzzle types from their own grading function (18 of 21 saved failures solve offline). Not finished | around 6:15 pm today at this pace, if no new question type jams it |
| Every tracked course at 100% | bench.mjs | 27 days |
| 1M XP | total XP | about 5 weeks |

Rules for the ETAs: they assume no track sits stalled for a full day, and the
pace is a straight line, so the last courses will run slower than the early
ones. Re-run bench.mjs weekly and fix the dates here. The track list is the 23
the runner can see today; if Duolingo shows more courses on the account the
100% gate moves with them.

What can slip the dates, in order: speaking exercises (fixed 10-02, watch the
English and Russian yield), tracks that fail to open a lesson (ja, el),
a full disk (the runner now pauses under 2GB free), and Duolingo changing a
screen the solver reads.

## XP per hour by track (measured 2026-10-05, logs 09-25 to 10-05)
Languages earn more than twice what chess does. The runner sat on chess only
from 10-03 to 10-05 (a hand switch turns auto-switching off), which cut the day
from 18-29k XP to 7-12k. Switched to Polish 2026-10-05; the status app's start
track is now `pl` so a restart stays there.

| Track | XP per hour | Hours measured |
|---|---|---|
| Hindi (finished) | 1335 | 9.3 |
| Polish | 1307 | 13.3 |
| Korean | 1161 | 2.0 |
| Greek (finished) | 1152 | 36.5 |
| French | 1136 | 1.4 |
| Turkish | 690 | 0.8 |
| Chess | 522 | 51.3 |
| Japanese | 356 | 67.7 |
| Russian, Arabic | about 0 | under 1 |

At about 1,300 an hour, 500k XP is roughly a day from 468k and 1M is about
three weeks, against six on chess.

## Mobbin gap matrix (2026-10-26)
Compared against the App Store screens of Duolingo, Babbel, Busuu, Memrise, Drops, Speak, Brilliant, Chess.com, AnkiMobile and Mondly. Duke only shows what the runner earns, so lesson content, AI chat, community and paywalls are out. One row per minor version, every platform (Mac panel and window, iPhone, watch).

| Gap | Who has it | Size | Status |
|---|---|---|---|
| Daily goal ring: XP today against the account's goal | Busuu, Duolingo, Speak | S | done in 1.1 |
| Week strip: the last seven days, met or missed | Duolingo, Drops, Busuu | S | open |
| Today, streak and lifetime tiles side by side | Speak, Chess.com | S | open |
| 30 day XP chart | Chess.com, AnkiMobile | M | open |
| Course list with each course's progress, not just a name in a menu | Duolingo, Busuu, Memrise | M | open |
| Lesson finished card: XP gained and misses for that lesson | Busuu, Mondly | S | open |
| Achievements | Drops, Chess.com | L | open |

## Mobbin gap matrix 2 (2026-11-29, Games window and landing)
Against Apple Games, the Steam library, GOG Galaxy, OpenEmu and Playnite, from what they ship (screens not fetched this pass, usage cap). One row per minor version.

| Gap | Who has it | Size | Status |
|---|---|---|---|
| Status line under each game in the sidebar | Apple Games, Playnite, GOG Galaxy | S | done |
| Grid view with cover art next to the list | Steam, GOG Galaxy, OpenEmu, Apple Games | M | open |
| Progress bar per game (days, cubes, badges, % to goal) | Apple Games (achievements), Steam | M | open |
| Live screenshot of the running game in the detail view | Steam (recording), OBS-style apps | M | open |
| Play time and last played | Steam, GOG Galaxy, Playnite | S | open |

## Blocked on Joshua
- Run `sudo pmset -a autorestart 1` once at the Mac (needs the password). Without it the Mac stays off after a power cut and the runner with it. Asked 2026-10-05, he was away from the desk.

## Next games (ranked 2026-10-26, 142 owned on Steam)
Ranked for Duke: Mac native, state it can read (a mod or the save), turn-based or pausable, and a real ending.
1. Papers, Please (installed): days of read, compare, stamp; deterministic, a few hours, 20 endings.
2. Stardew Valley: SMAPI mods on Mac give full state, like SurfBridge did for FEZ; goal is the Community Center.
3. FTL: pausable, text events, a run is an hour; goal is beating the Flagship.
4. Plague Inc: Evolved: one decision screen, short games, clear win.
5. Oxygen Not Included (playing now): the Duke Bridge mod reads the colony; goal is Home Sweet Home or the Temporal Tear rocket.
6. Undertale: GameMaker, a short pacifist route; bullet hell is the hard part.
7. Civilization V: turn-based, long, needs a strategy brain.
8. Terraria: tModLoader on Mac, long, the Moon Lord is the end.
9. Cities: Skylines: sandbox, milestones only.
10. Don't Starve: survival, no ending; Adventure Mode is the goal.
Later or never: reflex platformers (Super Meat Boy, Cuphead, Hotline Miami, Geometry Dash, Super Hexagon, VVVVVV), story walks (Firewatch, Gone Home, Stanley Parable), multiplayer (Rust, Dota 2, Don't Starve Together), and the 47 games without a Mac build.

## Open
- [ ] Stardew Valley has no saved frame, so its landing card shows its tile. Save one to `web/shots/stardew.jpg` on the next run.
- [ ] Brand 2 (board on a breaking wave, 2026-10-26) is live on the landing and the Mac menu bar app. The iPhone and Watch apps need a new build to carry the new icon.
- [ ] Pokemon Sapphire: playing; Twitch pending.
- [ ] Oxygen Not Included (parked 2026-10-28): win Home Sweet Home (cycle 200, 12 dupes, Great Monument) or the Great Escape, headless through the Duke Bridge. Parked at colony 7, cycle 24; resume in docs/LOOP-HANDOFF.md, rules in games/oni/GUIDE.md. ETA a few days. Don't Starve after it (Steam marked it damaged on 2026-10-05; reinstall first).
- [ ] Nobody is told when the runner needs a human away from the Mac. A lost session shows an alert on the Mac only; the phone and watch apps just read stale. The session cookie runs to 2169, so this is rare.
- Disk: 4.2GB free on 2026-10-05, and the runner pauses under 2GB. The streak guard now plays through that pause down to 300MB, but XP stops. Free space before it gets there.
- [ ] Russian earns nothing: the last 1% is almost all speaking exercises (131 speak against 61 other challenges over 28 lessons) and they come back `unanswerable` with no skip button. Either the fake-mic path needs to work on that screen, or speaking exercises get turned off in the account settings (that changes the phone app too, so it is Joshua's call).
- [ ] Gift sender (2026-10-05): clicks `SEND GIFT` on `/quests`. No friends quest was active when built, so the label is unverified. When one starts, check `log.jsonl` for `gift-sent`; if absent, read the button list in `quest-visit` and fix `GIFT_RE`.
- [ ] Chest opener (2026-10-05): matches `[data-test*="chest"]` on `/learn`, but no chest nodes were on the chess or Spanish path when probed. Watch `log.jsonl` for `chest-open`; if chests show up under another name, fix the selector.
  showed the real gap was not tapComplete (44 misses) but translate (849, mostly ja):
  zero tiles and no text box on screen, so the keyboard fallback never ran. New
  `type:bare` branch opens keyboard mode and types the solution. If misses continue,
  the unknown-challenge log now carries a `dt` list of on-screen data-test ids.
- [ ] `run.mjs`'s browser-bound orchestration (drag retries, story loop,
  tree-walk fallback) still has no test coverage — most of it is
  `page.evaluate`-bound and needs a live browser, not a pure-function test.
  Pure orchestration functions (cycleDue, nextInRotation, courseIdFor, guards)
  are now fully tested.

## Won't fix
- Music track: not a solver gap. Verified live (2026-09-10) — this account's
  `/learn` page has zero mention of "music" anywhere in its DOM. Duolingo
  Music isn't served on desktop web at all here, so no course id or solver
  branch fixes it. `courseIdFor`'s `MUSIC_MU` entry and the `music` CLI arg
  stay wired up in case that ever changes account-side.

## Done
Finished items moved to docs/ROADMAP-DONE.md.

## Ingested 2026-10-25

## Ingested 2026-10-29

## Ingested 2026-10-30

## Ingested 2026-11-14

## Ingested 2026-11-18
- [ ] Has it been working? Duolingo seems to be racking up XP. Are we ingesting Duolingo info/data? What does Duke do aside from playing the game?
- [ ] Next game: 'that game that's like among something something, monsters, eight-bit'. We never played through it; Joshua wants to actually watch us play it. (Question: which game is this?)

## Ingested 2026-11-29
- [ ] Game ports to check: Bioshock 1+2 (see if Infinite ports), Borderlands, Cities Skylines, Cuphead, Towerfall, Spore, Limbo; Windows-only: GTA V (Rockstar account forgotten, any way around it?), Far Cry 3, Destroy All Humans, Skyrim (screenshots notes/attachments/2026-11-29/23502-*.png)
- [ ] Needs fresh GitHub release
- [ ] macOS UI needs simplification; better Steam integration
  - Answer from the Steam screenshot: BioShock Infinite is 32-bit, current macOS cannot run it (notes/attachments/2026-11-29/23502-1.png). Same for any other 32-bit title; check each before queueing.

## Ingested 2026-12-07
- [ ] Focus on Duolingo math and chess.

## Mac app gaps (compared with Flighty, Parcel, GameTrack, Timery, 2026-12-07)
- [ ] Games window: the empty space under the card could show recent lessons (M)
- [ ] Light mode and the new Appearance setting not checked by eye on a Mac yet (S)

## Ingested 2026-12-08

## Ingested 2026-12-13
- [ ] (Note "Duke": "Duolingo, remaining iOS") Math topics still short in the iPhone app's Topics tab, 2026-12-12: Arithmetic 2 11/17, Geometry 23/30, Algebra 13/23, Algebraic Graphing 21/36, Statistics 8/17. Done: Arithmetic 1 19/19, Measurement 5/5, Calculus 10/10. The list scrolls on below Calculus, so there may be more. Screenshot: `notes/attachments/2026-12-13/24081-1.png`. Question: does the web runner's math course count toward these, or are they iOS only?

## Ingested 2026-12-17
- [ ] (Notes "Duke", three of them) Point Duke at Duolingo until math is finished, driving the iPhone app through iPhone Mirroring, since the mobile app differs from the web one: compare the two. Then ingest it into Patois etc. Topics tab now: Arithmetic 1 19/19, Arithmetic 2 12/17, Geometry 28/30, Algebra 17/23, Algebraic Graphing 26/36, Statistics 12/17, Measurement 5/5, Calculus 10/10; the list continues below the screenshot. Supersedes the 2026-12-12 counts above. (notes/attachments/2026-12-17/24271-1.png)

## Ingested 2026-12-19
- [ ] (Note "Duke": "Duolingo iOS progress") Math Topics tab now: Arithmetic 1 19/19, Arithmetic 2 12/17, Geometry 28/30, Algebra 17/23, Algebraic Graphing 26/36, Statistics 13/17, Measurement 5/5, Calculus 10/10; the list continues below the screenshot. Since 2026-12-17 only Statistics moved, by one. (notes/attachments/2026-12-19/24360-1.png)

## Landing (mobbin pass vs joshuatree.jaybulb.com, 2026-12-20)

One row per release. Our tokens and brand, Joshua Tree's layout ideas.

- [ ] Hero as one framed, rounded panel (ink with the Great Wave art), headline left, the live demo (Solving Chess board) right, both above the fold. Joshua Tree runs its real desktop in the hero; ours sits below the fold. M
- [ ] Floating glass pill nav centred over the hero (mark, Games, How it works, GitHub, Watch it play), replacing the flat full-width bar. S
- [ ] Live numbers in the hero: the course Duke is on right now and its percent, from /state, like Joshua Tree's live clock. S
- [ ] Drop the floating game tiles from the hero (they compete with the demo once it moves up); keep them in the games grid. S
- [ ] Dark pass and mobile pass of all four rows side by side with Joshua Tree's, then the apple skill's checks. S
- [ ] Live demo on the landing does not show the live math data (Joshua says it is broken; /api/live returns it again since the cloudflared reinstall, 2026-12-20). Fix in the next landing pass, 4:43 pm. S
