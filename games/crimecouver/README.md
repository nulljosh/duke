# Crimecouver

Duke plays [Crimecouver](https://crimecouver.jaybulb.com), our own crime game, from a new game to the credits.

```bash
sh play.sh /tmp/cc            # new game
sh play.sh /tmp/cc --resume   # carry on from the last pass, after a fix
```

No window opens. It runs headless on a copy of the game, so the game's repo is never touched.

## How it plays

The game ships a test bot that plays one job at a time. `patch.py` edits the copy and `story.gd` strings the jobs into one story:

- One save. Every job in the game's order, started by walking up and talking to whoever has it.
- It switches heroes the way a player does. Rainy Day leaves Joshua in Vancouver, so nobody drives in.
- The hero's car takes damage, and witnesses call the police.
- No teleporting, except when a job needs help (below). Wedged in a car, he backs out, swings round or takes another one.

It is assisted: it reads positions straight from the game and aims from them. After two failed tries or 15 game minutes on a job (and always on Rainy Day and After Hours) Duke gets help: no damage to him or his car, no police, and drives, races and long walks skipped to their destination. The guide marks every job that needed it.

All 25 jobs passed on 2026-12-30: 16 without help and 9 with it. The 15 minute rule came in partway through, so a few early jobs ran longer than that with no help. After Hours was not really played: with the help on, he was set down at each step in turn.

Log lines that start with `STORY` say what happened: jobs, passes, retries, arrests, wedges and the ending.

## Found in the game while playing

- Auto drive (G) does not know about red lights. After 2.5 s behind a queued car it backs up and goes round it (`action.gd` `_autopilot`, which never looks at the `queued` flag in `traffic.gd`).
- The GPS never routes over Highway 1: `minimap.gd` `DRIVE` leaves out `motorway`.
- `docs/guide.md` covers 19 of the 25 jobs.
- Auto drive circles for ever on West 4th under the Granville Bridge: the GPS graph in `minimap.gd` is flat, so it snaps the car onto the bridge overhead and back. Duke's copy takes those bridge points off the map.
- Climbing into Dad's truck can leave him frozen half way for good: `driver.gd` `figure` logs missing-node errors and `entering` stays true. Seen in headless runs only. Duke stands him up after 20 seconds.
- A truck following the GPS kept wedging on the little streets off Charleson, around (-590, 1873).
