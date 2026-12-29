#!/usr/bin/env python3
"""graph.py: runs/progress.png, the rocket parts so far with the forecast fan, and ingredient rates. Needs runs/bench.json (bench.py)."""
import json, time, datetime as dt
from pathlib import Path
import factorio_rcon as f
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt, matplotlib.dates as md

ROOT = Path(__file__).resolve().parent.parent
b = json.loads((ROOT / "runs" / "bench.json").read_text())
c = f.RCONClient("127.0.0.1", 27000, "factorio", timeout=30)
parts = int(c.send_command("/silent-command rcon.print(game.surfaces[1].find_entities_filtered{name='rocket-silo'}[1].rocket_parts)"))
now = dt.datetime.now(); day = now.date()
at = lambda s: dt.datetime.combine(day, dt.time.fromisoformat(s))
seen = [("23:00:43", 0), ("23:02:44", 1), ("23:03:44", 3), ("23:07:53", 5), ("23:11:29", 10), ("23:13:30", 25), ("23:18:08", 50), ("23:20:44", 68)]
x, y = [at(s) for s, _ in seen] + [now], [n for _, n in seen] + [parts]
made = at("23:20:44"); ends = {k: made + dt.timedelta(minutes=v) for k, v in b["eta_real_min"].items()}
plt.style.use("dark_background")
fig, (a, r) = plt.subplots(2, 1, figsize=(9.6, 10.8), dpi=100)
a.plot(x, y, color="#ff8a3d", lw=3, marker="o", label="rocket parts (actual)")
for k, style, name in (("p10", ":", "fast"), ("p50", "--", "median"), ("p90", ":", "slow")):
    a.plot([now, max(ends[k], now + dt.timedelta(seconds=30))], [parts, 100], style, color="#6cc8ff", lw=2, label=f"{name} forecast, {ends[k]:%H:%M}")
a.axhline(100, color="#777", lw=1); a.set_ylim(0, 108); a.xaxis.set_major_formatter(md.DateFormatter("%H:%M"))
a.set_title(f"Factorio, assisted run: {parts} of 100 rocket parts at {now:%H:%M}", fontsize=15); a.legend(loc="upper left")
h = b["history_per_min"]
for key, col in (("processing-unit", "#6cc8ff"), ("low-density-structure", "#ffd166"), ("rocket-fuel", "#ff8a3d")):
    v = [p[key] for p in h]; sm = [sum(v[max(0, i - 3):i + 1]) / len(v[max(0, i - 3):i + 1]) for i in range(len(v))]
    r.plot([p["minute"] for p in h], sm, color=col, lw=2.5, label=key.replace("-", " "))
r.set_title("Made per game minute (the jump is the fixes landing)", fontsize=13); r.set_xlabel("game minutes before the forecast"); r.legend(loc="upper left")
for ax in (a, r): ax.grid(alpha=.15)
fig.tight_layout(); fig.savefig(ROOT / "runs" / "progress.png"); print("parts", parts)
