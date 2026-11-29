# Stardew Valley on Duke

Goal: the Community Center, played for real. A SMAPI mod reads the game's own state and writes it to a file; Duke reads that file and presses keys. No cheats, no edited saves. Steam app 413150, installed on the internal disk (the LaCie is gone).

Research from a Haiku pass on 2026-11-29. Anything marked unverified needs checking before we rely on it.

## Install
- SMAPI 4.5.2 was the latest seen (github.com/Pathoschild/SMAPI/releases). It needs game 1.6.14 or later. Check the release page for the current version first.
- Extract the zip outside the game folder and run `install on macOS.command`. If Gatekeeper blocks it, allow it in System Settings, Privacy and Security.
- The wiki's "M1 Mac" note (.NET 5.0.11) is almost certainly out of date. Not found: a current Apple Silicon guide.
- Build a mod with `Pathoschild.Stardew.ModBuildConfig` (4.4.0 seen). It finds the game path itself, or set `<GamePath>` in the csproj or in `~/stardewvalley.targets`. It copies the built mod into `Mods/`. The .NET SDK version is unverified.

## What a mod can read
- `Game1.player`, `Game1.currentLocation`, `Game1.locations`, `Game1.player.items` (inventory), `location.characters` (NPCs and monsters).
- `helper.Events.GameLoop.UpdateTicked` runs about 60 times a second. `DayStarted` and `InventoryChanged` also exist. Keep work on the game thread; write state to a JSON file every few ticks.
- Unverified: warp, movement, tool use and menu control calls, and where the bundle flags live (save data). Read the decompiled game or the wiki's APIs pages.

## Community Center
Six rooms, 30 bundles: Crafts Room (bridge to the Quarry), Pantry (greenhouse), Fish Tank, Boiler Room, Bulletin Board, Vault (2,500g, 5,000g, 10,000g, 25,000g). Unlock counts and every item list are unverified, and the wiki pages would not load for the research pass. Pull the bundle lists from the game's own data (`Data/Bundles`) through the mod instead of trusting a guide. A rough order: Crafts Room, Pantry, Fish Tank, Boiler Room, Bulletin Board, Vault.

## Worth reading
- Pathoschild/SMAPI, asweigart/Farmtronics (programmable in-game bots), Nexus 8167 Water Bot, Nexus 4755 Starbot, ParadoxiKat/stardew-access (reads the screen for blind players, so it already finds menus and tiles).
- Not found: an open-source agent that plays the whole game through SMAPI. We would be first.

## Rules
Back up `~/.config/StardewValley/Saves` before the first run and play only in our own save. Never commit anything copied from the Steam install.
