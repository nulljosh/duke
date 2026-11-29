using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using StardewModdingAPI;
using StardewModdingAPI.Events;
using StardewValley;

namespace DukeBridge;

// Read-only first slice: writes the game's own state to ~/Library/Application Support/Duke/stardew/state.json
// a few times a second. Duke reads that file. Nothing here writes to the game.
// ponytail: not compiled yet (needs SMAPI installed), so the bundle fields are the least certain lines.
public class ModEntry : Mod
{
    string path = "";

    public override void Entry(IModHelper helper)
    {
        var dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Duke", "stardew");
        Directory.CreateDirectory(dir);
        path = Path.Combine(dir, "state.json");
        helper.Events.GameLoop.UpdateTicked += OnTick;
    }

    void OnTick(object? sender, UpdateTickedEventArgs e)
    {
        if (!e.IsMultipleOf(15) || !Context.IsWorldReady) return; // 4 times a second
        try
        {
            var p = Game1.player;
            var state = new Dictionary<string, object?>
            {
                ["at"] = DateTime.UtcNow.ToString("o"),
                ["player"] = p.Name,
                ["location"] = Game1.currentLocation?.NameOrUniqueName,
                ["tile"] = new[] { p.TilePoint.X, p.TilePoint.Y },
                ["year"] = Game1.year, ["season"] = Game1.currentSeason, ["day"] = Game1.dayOfMonth, ["time"] = Game1.timeOfDay,
                ["money"] = p.Money, ["health"] = p.health, ["stamina"] = p.Stamina, ["maxStamina"] = p.MaxStamina,
                ["tool"] = p.CurrentTool?.Name,
                ["menu"] = Game1.activeClickableMenu?.GetType().Name,
                ["items"] = p.Items.Where(i => i != null).Select(i => new { i.Name, i.Stack, i.Quality }).ToList(),
                ["bundles"] = Game1.netWorldState.Value.Bundles.Pairs.ToDictionary(kv => kv.Key.ToString(), kv => kv.Value.ToArray()),
            };
            var tmp = path + ".tmp";
            File.WriteAllText(tmp, JsonSerializer.Serialize(state));
            File.Move(tmp, path, true); // never leave Duke a half-written file
        }
        catch (Exception ex)
        {
            Monitor.LogOnce($"state write failed: {ex.Message}", LogLevel.Warn);
        }
    }
}
