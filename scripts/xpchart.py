#!/usr/bin/env python3
"""Draw web/xp.svg, Duolingo XP over time, from milestones.jsonl. deploy.sh runs it so the landing chart is never stale.
Duke's own theme: orange line on the card, system text colours that flip in dark mode.
A fresh checkout without XP history gets a placeholder rather than failing the deploy."""
import json, os
from datetime import datetime

here = os.path.dirname(os.path.abspath(__file__))
output = os.path.join(here, "..", "web", "xp.svg")
pts = []
try:
    with open(os.path.join(here, "milestones.jsonl")) as milestones:
        for line in milestones:
            d = json.loads(line)
            if d.get("kind") == "xp":
                pts.append((datetime.fromisoformat(d["at"].replace("Z", "+00:00")).timestamp(), d["value"]))
except FileNotFoundError:
    pass
try:  # the live total, not just the last 10k milestone
    st = json.load(open(os.path.join(here, "state.json")))
    pts.append((datetime.fromisoformat(st["at"].replace("Z", "+00:00")).timestamp(), st["xp"]))
except (OSError, KeyError, ValueError):
    pass
if not pts:
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 340" role="img" aria-label="No Duolingo XP data available">
<style>
text{font-family:"Duke Sans",-apple-system,system-ui,sans-serif;fill:#1d1d1f}
.s{font-size:12px;fill:rgba(29,29,31,.6)}
@media (prefers-color-scheme:dark){text{fill:#f5f5f7}.s{fill:rgba(245,245,247,.6)}}
</style>
<text x="56" y="34" style="font-size:15px;font-weight:700">Duolingo XP</text>
<text x="56" y="58" class="s">No XP data available yet</text>
</svg>
'''
    open(output, "w").write(svg)
    print("web/xp.svg: no XP data available; wrote placeholder")
    raise SystemExit(0)
pts.sort()
W, H, L, R, T, B = 720, 340, 56, 24, 84, 36
t0, t1 = pts[0][0], pts[-1][0]
top = ((pts[-1][1] // 500000) + 1) * 500000
X = lambda t: L + (t - t0) / (t1 - t0) * (W - L - R)
Y = lambda v: H - B - v / top * (H - B - T)
week = [p for p in pts if p[0] >= t1 - 7 * 86400]
per_day = (week[-1][1] - week[0][1]) / ((week[-1][0] - week[0][0]) / 86400)
line = " ".join(f"{X(t):.1f},{Y(v):.1f}" for t, v in pts)
area = f"{L},{H - B} {line} {X(t1):.1f},{H - B}"
grid = "".join(
    f'<line x1="{L}" x2="{W - R}" y1="{Y(v):.1f}" y2="{Y(v):.1f}" class="g"/><text x="{L - 10}" y="{Y(v) + 4:.1f}" class="s" text-anchor="end">{v / 1e6:g}M</text>'
    for v in range(0, top + 1, 500000) if v
)
months = ""
for m in (10, 11):
    t = datetime(2026, m, 1).astimezone().timestamp()
    if t0 <= t <= t1:
        months += f'<text x="{X(t):.1f}" y="{H - 12}" class="s" text-anchor="middle">{datetime.fromtimestamp(t):%b 1}</text>'
months += f'<text x="{L}" y="{H - 12}" class="s">{datetime.fromtimestamp(t0):%b %-d}</text><text x="{W - R}" y="{H - 12}" class="s" text-anchor="end">{datetime.fromtimestamp(t1):%b %-d}</text>'
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" role="img" aria-label="Duolingo XP climbing from {pts[0][1] / 1000:.0f}k to {pts[-1][1] / 1e6:.2f}M">
<style>
text{{font-family:"Duke Sans",-apple-system,system-ui,sans-serif;fill:#1d1d1f}}
.s{{font-size:12px;fill:rgba(29,29,31,.6)}}.g{{stroke:rgba(0,0,0,.1)}}
@media (prefers-color-scheme:dark){{text{{fill:#f5f5f7}}.s{{fill:rgba(245,245,247,.6)}}.g{{stroke:rgba(255,255,255,.12)}}}}
</style>
<defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e8691a" stop-opacity=".28"/><stop offset="1" stop-color="#e8691a" stop-opacity="0"/></linearGradient></defs>
<text x="{L}" y="34" style="font-size:15px;font-weight:700">Duolingo XP</text>
<text x="{L}" y="58" class="s">+{per_day / 1000:.0f}k a day this week</text>
<text x="{W - R}" y="48" text-anchor="end" style="font-size:34px;font-weight:700;fill:#e8691a">{pts[-1][1] / 1e6:.2f}M</text>
{grid}
<polygon points="{area}" fill="url(#a)"/>
<polyline points="{line}" fill="none" stroke="#e8691a" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>
<circle cx="{X(t1):.1f}" cy="{Y(pts[-1][1]):.1f}" r="5" fill="#e8691a"/>
{months}
</svg>
'''
open(output, "w").write(svg)
print(f"web/xp.svg: {len(pts)} points, {pts[-1][1]} XP, {per_day:.0f}/day")
