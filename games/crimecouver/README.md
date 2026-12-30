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
- No teleporting, except on Rainy Day (below). Wedged in a car, he backs out, swings round or takes another one.

It is assisted: it reads positions straight from the game and aims from them. On one job, Rainy Day, damage to its own truck is off and its drives are skipped to their last 120 m: Duke could not get the truck across town. On Burrard Bridge, the "lose the cops" step clears the stars, because he kept getting arrested.

Log lines that start with `STORY` say what happened: jobs, passes, retries, arrests, wedges and the ending.

## Found in the game while playing

- Auto drive (G) does not know about red lights. After 2.5 s behind a queued car it backs up and goes round it (`action.gd` `_autopilot`, which never looks at the `queued` flag in `traffic.gd`).
- The GPS never routes over Highway 1: `minimap.gd` `DRIVE` leaves out `motorway`.
- `docs/guide.md` covers 19 of the 24 jobs.
- Auto drive circles for ever on West 4th under the Granville Bridge: the GPS graph in `minimap.gd` is flat, so it snaps the car onto the bridge overhead and back. Duke's copy takes those bridge points off the map.
- `minimap.gd` `nearest()` can return a switched-off point, which gives no route.
- Climbing into a truck as it is wrecked can leave the hero frozen for good: `driver.gd` `figure` throws, the climb never ends and `entering` stays true. Duke stands him up after 20 seconds.
