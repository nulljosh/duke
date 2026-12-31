# Games

Every game Duke plays, and the queue. Duke plays for real: it reads the game's state (a mod, the save, the screen) and presses keys. No cheats, no finished saves.

`games.json` is the list the Duke Mac app reads (menu bar, Games). Add a game there and it shows up with its status, Steam install and play buttons.

Give it a `goal` and it gets a progress bar: `{ "of": 201, "unit": "treasures", "key": "treasures" }`. `key` is read from the last row of the game's `progress.jsonl`, so the bar moves by itself. A game without that log uses `"have": 32` instead, changed by hand. When a run is lost, drop its rows from the log.

## Playing

| Game | Folder | Status |
|---|---|---|
| Duolingo (languages, math, chess, music) | `../scripts` | Runs around the clock |
| Factorio | `factorio/` | Beaten again 2026-12-28 on the game's own server, watched live (assisted) |
| Game Dev Tycoon | `gdt/` | Playing in slot 5 |
| FEZ | `fez/` | Beaten 2026-10-26 (32 of 32 cubes, Star Gate ending). New Game+ max-out parked at 18 gold, 15 anti, 2 bits |
| Papers, Please | `papers/` | Days 1 to 14 of 31 done, parked at day 15 |
| Oxygen Not Included | `oni/` | Parked at colony 7, cycle 24; the win is Home Sweet Home ([VICTORY.md](oni/VICTORY.md)) |
| Pokemon Sapphire | `pokemon/` | Playing as Stitch with Treecko; headless libmgba player, stream to Twitch pending |
| Stardew Valley | `stardew/` | Playing since 2026-11-29: Duke Farm, read through the Duke Bridge SMAPI mod. Goal: the Community Center |
| Mirage (Joshua Tree's platformer) | `mirage/` | Played by the Joshua Tree loop |
| Crimecouver (our own) | `crimecouver/` | Beaten: all 25 jobs, headless, 9 with help |

## Queue

The LaCie drive and its Steam library are gone (2026-11-29), so each game is reinstalled only when its turn comes. Stardew first, then Undertale. Ranked for Duke from the Steam library (142 games, 2026-10-26): Mac native, readable state, turn-based or pausable, and a real ending. Papers, Please and Oxygen Not Included have moved up to Playing.

2. FTL: Faster Than Light. Pausable, an hour a run; the goal is the Flagship.
3. Plague Inc: Evolved. One decision screen, short games.
4. Undertale. A short pacifist route; the bullet hell is the hard part.
5. Civilization V. Turn-based and long.
6. Terraria. tModLoader on Mac; the Moon Lord ends it.
7. Cities: Skylines. A sandbox, milestones only.
8. Don't Starve. Survival; Adventure Mode is the goal.

Emulator games, on the same headless libmgba player as Sapphire (`pokemon/gba.c`, which already has the GB core). Each needs Joshua's own ROM. Games with a public decompilation come first, because the memory map is read from source instead of guessed:

1. Pokemon Emerald (pret/pokeemerald). The same engine as Sapphire, so most of `pokemon/` carries over.
2. Pokemon FireRed (pret/pokefirered). Same generation, Kanto map.
3. Fire Emblem: The Sacred Stones (FireEmblemUniverse/fireemblem8u). Turn-based, so it plays perfectly.
4. Pokemon Crystal and Red (pret/pokecrystal, pokered). Game Boy disassemblies.
5. Zelda: The Minish Cap (zeldaret/tmc). A work-in-progress decomp, and real-time combat makes it harder.

GameCube, on Dolphin with Joshua's own disc dumps (about 1.4 GB each, kept on the LaCie):

1. Super Smash Bros. Melee. libmelee reads live state from Slippi Dolphin and drives a virtual pad; the goal is Classic, Adventure and All-Star with every character, then every unlock.
2. Pikmin. Fully decompiled (projectPiki/pikmin, 100% in July 2026), and it plays like a strategy game; the goal is all 30 ship parts inside the 30 days.
3. The Legend of Zelda: The Wind Waker. About 56 to 60% decompiled (zeldaret/tww), a real-time 3D adventure.
4. Super Mario Sunshine. About 25% decompiled (doldecomp/sms), and 3D platforming is the hardest kind for a bot.

Later or never: reflex platformers (Super Meat Boy, Cuphead, Hotline Miami, Geometry Dash, Super Hexagon), story walks (Firewatch, Gone Home, The Stanley Parable), multiplayer (Rust, Dota 2, Don't Starve Together), and the 47 games with no Mac build.
