using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using StardewModdingAPI;
using StardewModdingAPI.Events;
using StardewValley;
using Microsoft.Xna.Framework;

namespace DukeBridge;

// Read-only first slice: writes the game's own state to ~/Library/Application Support/Duke/stardew/state.json
// a few times a second. Duke reads that file. Nothing here writes to the game.
// ponytail: not compiled yet (needs SMAPI installed), so the bundle fields are the least certain lines.
public class ModEntry : Mod
{
    string path = "", mapPath = "";

    public override void Entry(IModHelper helper)
    {
        var dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Duke", "stardew");
        Directory.CreateDirectory(dir);
        path = Path.Combine(dir, "state.json");
        mapPath = Path.Combine(dir, "map.json");
        helper.Events.GameLoop.UpdateTicked += OnTick;
    }

    void OnTick(object? sender, UpdateTickedEventArgs e)
    {
        if (!Context.IsWorldReady) return;
        if (e.IsMultipleOf(60)) WriteMap(); // once a second: what is walkable and what is lying where
        if (!e.IsMultipleOf(4)) return; // state 15 times a second, so walking can stop on the right tile
        try
        {
            var p = Game1.player;
            var state = new Dictionary<string, object?>
            {
                ["at"] = DateTime.UtcNow.ToString("o"),
                ["player"] = p.Name,
                ["location"] = Game1.currentLocation?.NameOrUniqueName,
                ["tile"] = new[] { p.TilePoint.X, p.TilePoint.Y }, ["facing"] = p.FacingDirection,
                ["px"] = new[] { (int)p.Position.X, (int)p.Position.Y }, ["moving"] = p.isMoving(),
                ["year"] = Game1.year, ["season"] = Game1.currentSeason, ["day"] = Game1.dayOfMonth, ["time"] = Game1.timeOfDay,
                ["money"] = p.Money, ["health"] = p.health, ["stamina"] = p.Stamina, ["maxStamina"] = p.MaxStamina,
                ["tool"] = p.CurrentTool?.Name,
                ["menu"] = Game1.activeClickableMenu?.GetType().Name,
                ["view"] = new[] { Game1.viewport.X, Game1.viewport.Y }, ["zoom"] = Game1.options.zoomLevel,
                ["items"] = p.Items.Where(i => i != null).Select(i => new { i.Name, i.Stack, i.Quality }).ToList(),
                ["bundles"] = Game1.netWorldState.Value.Bundles.Pairs.ToDictionary(kv => kv.Key.ToString(), kv => kv.Value.ToArray()),
            };
            Save(path, state);
        }
        catch (Exception ex)
        {
            Monitor.LogOnce($"state write failed: {ex.Message}", LogLevel.Warn);
        }
    }

    static void Save(string file, object data)
    {
        var tmp = file + ".tmp";
        File.WriteAllText(tmp, JsonSerializer.Serialize(data));
        File.Move(tmp, file, true); // never leave Duke a half-written file
    }

    // The farmer's own collision test on every tile, so Duke's path is the game's idea of walkable, not a guess.
    // ponytail: whole map once a second; the Farm is about 5k tiles, fine until it isn't.
    void WriteMap()
    {
        try
        {
            var loc = Game1.currentLocation; if (loc == null) return;
            var layer = loc.map.Layers[0];
            var rows = new List<string>();
            for (int y = 0; y < layer.LayerHeight; y++)
            {
                var row = new char[layer.LayerWidth];
                for (int x = 0; x < layer.LayerWidth; x++)
                    row[x] = loc.isCollidingPosition(new Rectangle(x * 64 + 8, y * 64 + 8, 48, 48), Game1.viewport, true, 0, false, Game1.player) ? '#' : '.';
                rows.Add(new string(row));
            }
            Save(mapPath, new Dictionary<string, object?>
            {
                ["location"] = loc.NameOrUniqueName,
                ["rows"] = rows,
                ["warps"] = loc.warps.Select(w => new { w.X, w.Y, w.TargetName, w.TargetX, w.TargetY }).ToList(),
                ["objects"] = loc.Objects.Pairs.Select(kv => new { x = (int)kv.Key.X, y = (int)kv.Key.Y, name = kv.Value.Name }).ToList(),
                ["features"] = loc.terrainFeatures.Pairs.Select(kv => new { x = (int)kv.Key.X, y = (int)kv.Key.Y, name = kv.Value.GetType().Name }).ToList(),
                ["clumps"] = loc.resourceClumps.Select(c => new { x = (int)c.Tile.X, y = (int)c.Tile.Y, id = c.parentSheetIndex.Value }).ToList(),
                ["npcs"] = loc.characters.Select(c => new { name = c.Name, x = c.TilePoint.X, y = c.TilePoint.Y }).ToList(),
            });
        }
        catch (Exception ex) { Monitor.LogOnce($"map write failed: {ex.Message}", LogLevel.Warn); }
    }
}
