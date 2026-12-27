Duke plays Oxygen Not Included headless and for real: no debug tools, nothing built before it's researched.

- `bridge/`: the Duke Bridge mod. `dotnet build` installs it into ONI's local mods. It serves the colony on 127.0.0.1:8741 and takes orders such as dig, build, link, research, print, priority, deconstruct, camera and a HUD toggle.
- `oni.py`: talks to the bridge and launches, restarts or starts a new game.
- `play.py`: runs a colony from a build plan. Each cycle it saves a screenshot and a row in `progress.jsonl`.
- `preflight.py`: checks the plan's pumps against the game's rule before a new colony unpauses.
- `graph.py`: colonies side by side, with dupes and food by cycle.
- `wallpaper.py`: the live base as an iPhone wallpaper, written to the top of iCloud Drive.

The game rules the bot relies on, and what killed each colony, are in [GUIDE.md](GUIDE.md). How the base game is won is in [VICTORY.md](VICTORY.md).

## Running it

- Launch through Steam (`python3 oni.py launch`), never the binary, because the game quits when the Steam API can't reach Steam. If every launch logs `ipcserver GetSteamPath failed`, kill Steam's leftover `ipcserver` and try again.
- ONI's hardened runtime refuses `DYLD_INSERT_LIBRARIES`, so the mod sets `runInBackground` instead of using the Papers headless dylib.
- A new game: `python3 oni.py newgame`, then `python3 preflight.py` while it's paused, then `python3 play.py 250`.
- The intro alert sometimes stays up after a new game. Reloading the first autosave clears it (`python3 oni.py restart`).

## Now

Parked 2026-10-28 at colony 7 ("The Hapless Beyond", cycle 24), the first colony whose pump worked from day one. Its last row in `progress.jsonl` has 4 dupes, 1,400 kcal of food and no clean water within reach, so water comes first.

To resume:

1. Reinstall the game through Steam in the default library, since `bridge/DukeBridge.csproj` looks for it there. Back up the save folder before the first run.
2. Run `dotnet build` in `bridge/`, then `python3 oni.py restart` in this folder. It launches the game and loads the latest save. Check that it is colony 7.
3. Run `python3 play.py 250`. It carries on from the save and stops after cycle 250, or when everyone is dead.
4. If colony 7 is lost or its save is gone, raise `COLONY` in `play.py` to 8 and follow the new game steps above.

`play.py` can't reach Home Sweet Home yet:

- It stops taking new dupes at four (`printables`), and the win needs 12. Its plan has three beds and one oxygen diffuser, so add beds, oxygen, food and water before raising that limit.
- Its plan has no Metal Refinery for the steel and no Great Monument.
