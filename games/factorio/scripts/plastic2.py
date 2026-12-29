#!/usr/bin/env python3
"""plastic2.py: a second plastic plant on the gas line. One plant tops out at 120 a minute; low density structures and red circuits want about 180.
Same shape as the first in oil.py: gas port under it, coal and output chests on the east. Site freezes in .world/plastic2.json, idempotent replay.
fuelsupply.py keeps every plastic plant's coal chest full."""
import json
from pathlib import Path
from blocks import Site

SITE = Path(__file__).resolve().parent.parent / ".world" / "plastic2.json"
s = Site(timeout=120)
if SITE.exists(): site = json.loads(SITE.read_text())
else:
    spot = s.free_spot(7, 6, (-40, -16))
    if spot == "none": raise SystemExit("no free spot for a second plastic plant")
    X, Y = map(float, spot.split(","))
    site = {"x": X + 2.5, "y": Y + 2.5}
    SITE.write_text(json.dumps(site))
x, y = site["x"], site["y"]
print(site, s.run("""local x,y=%g,%g
put('chemical-plant',x,y,d.south,'plastic-bar') put('pipe',x-1,y+2)
put('wooden-chest',x+3,y) put('fast-inserter',x+2,y,d.east) put('wooden-chest',x+3,y-1) put('fast-inserter',x+2,y-1,d.west)
power(x,y-2) rcon.print(table.concat(out,' | '))""" % (x, y)))
print("power", s.bridge(x, y - 2))
print("gas pipes placed:", s.pipe((x - 1, y + 2), (-36.5, -6.5)))
