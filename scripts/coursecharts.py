#!/usr/bin/env python3
"""Draw progress.svg (every course's completion) and timeline.svg (XP since August) from the newest line of docs/courses.jsonl.
  DUKE_CHANNEL=chrome node scripts/snapshot.mjs && python3 scripts/coursecharts.py"""
import json
from datetime import date, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
d = json.loads((ROOT / "docs/courses.jsonl").read_text().splitlines()[-1])
when = datetime.fromisoformat(d["at"].replace("Z", "+00:00")).astimezone()
asof = f"{when:%b} {when.day}, {when.year}"
# Solid card: GitHub ignores the dark media query inside an <img>, so text must never sit on the page behind it.
STYLE = """<style>
text{font-family:-apple-system,system-ui,"Segoe UI",sans-serif;fill:#1d1d1f;font-size:12px}
.bg{fill:#fff}.h{font-size:17px;font-weight:700}.s{fill:#6e6e73}.n{font-variant-numeric:tabular-nums}
.t{fill:#ececf0}.m{fill:#e8691a}.l{stroke:#e8691a;fill:none;stroke-width:2;stroke-linejoin:round}.a{fill:#e8691a;opacity:.12}
.g{stroke:#e5e5ea}.r{fill:#e8691a;stroke:#fff;stroke-width:2}
@media (prefers-color-scheme:dark){text{fill:#f5f5f7}.bg{fill:#16161a}.s{fill:#a1a1a6}.t{fill:#2e2e34}.g{stroke:#2e2e34}.r{stroke:#16161a}}
</style>"""
def card(w, h, label, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" role="img" aria-label="{label}">\n'
            f'{STYLE}\n<rect class="bg" width="{w}" height="{h}" rx="16"/>\n{body}\n</svg>\n')

# progress.svg: one bar per course, most complete first, read down then across
cs = sorted((c for c in d["courses"] if c.get("total")), key=lambda c: (-c["passed"] / c["total"], c["title"]))
W, PAD, GAP, ROW, TOP = 760, 24, 32, 22, 92
half = -(-len(cs) // 2)
colw = (W - 2 * PAD - GAP) / 2
NAME, NUM = 112, 92
bar = colw - NAME - NUM
near = sum(c["passed"] / c["total"] >= .95 for c in cs)
out = [f'<text x="{PAD}" y="38" class="h">{near} of {len(cs)} Duolingo courses are past 95%</text>',
       f'<text x="{PAD}" y="60" class="s">Share of levels passed, and levels left. {asof}.</text>']
for i, c in enumerate(cs):
    x, y = PAD + (i // half) * (colw + GAP), TOP + (i % half) * ROW
    f = c["passed"] / c["total"]
    left = c["total"] - c["passed"]
    pct = int(f * 1000) / 10  # floor: 99.96 must not read as 100
    out.append(f'<g><title>{c["title"]}: {c["passed"]:,} of {c["total"]:,} levels, {c["xp"] or 0:,} XP</title>'
               f'<text x="{x:.1f}" y="{y + 4}">{c["title"].replace(" (Simplified)", "")}</text>'
               f'<rect class="t" x="{x + NAME:.1f}" y="{y - 4}" width="{bar:.1f}" height="8" rx="4"/>'
               f'<rect class="m" x="{x + NAME:.1f}" y="{y - 4}" width="{max(bar * f, 2):.1f}" height="8" rx="{min(4, max(bar * f, 2) / 2):.1f}"/>'
               f'<text x="{x + NAME + bar + 44:.1f}" y="{y + 4}" class="n" text-anchor="end">{pct:g}%</text>'
               f'<text x="{x + colw:.1f}" y="{y + 4}" class="s n" text-anchor="end">{left:,}</text></g>')
(ROOT / "progress.svg").write_text(card(W, TOP + half * ROW + 12, f"{near} of {len(cs)} Duolingo courses are past 95 percent", "\n".join(out)))

# timeline.svg: running XP total on top, XP per day below, one shared time axis
days = [(date.fromisoformat(k), v) for k, v in d["daily"]]
run = d["xp"] - sum(v for _, v in days)
start, total = run, []
for k, v in days:
    run += v
    total.append((k, run))
H, L, R = 400, 64, 24
t0, t1 = days[0][0], days[-1][0]
span = (t1 - t0).days
X = lambda k: L + (k - t0).days / span * (W - L - R)
T0, T1, B0, B1 = 92, 250, 294, 362
top = -(-d["xp"] // 500_000) * 500_000
dmax = max(v for _, v in days)
dtop = -(-dmax // 10_000) * 10_000
Y = lambda v: T1 - v / top * (T1 - T0)
best = max(days, key=lambda p: p[1])
out = [f'<text x="{PAD}" y="38" class="h">{d["xp"] / 1e6:.2f} million XP, {d["streak"]} day streak</text>',
       f'<text x="{PAD}" y="60" class="s">Total Duolingo XP since {t0:%b} {t0.day}, up from {start / 1000:.0f}k. {asof}.</text>']
for v in range(0, top + 1, 500_000):
    out.append(f'<line class="g" x1="{L}" x2="{W - R}" y1="{Y(v):.1f}" y2="{Y(v):.1f}"/><text x="{L - 10}" y="{Y(v) + 4:.1f}" class="s n" text-anchor="end">{f"{v / 1e6:g}M" if v else 0}</text>')
pts = " ".join(f"{X(k):.1f},{Y(v):.1f}" for k, v in total)
out.append(f'<polygon class="a" points="{L},{T1} {pts} {X(t1):.1f},{T1}"/><polyline class="l" points="{pts}"/>')
for mark in (500_000, 1_000_000, 1_500_000):
    hit = next((k for k, v in total if v >= mark), None)
    if hit and total[0][1] < mark:
        y = Y(dict(total)[hit])
        out.append(f'<circle class="r" cx="{X(hit):.1f}" cy="{y:.1f}" r="5"/><text x="{X(hit) - 10:.1f}" y="{y - 8:.1f}" text-anchor="end">{mark / 1e6:g}M on {hit:%b} {hit.day}</text>')
out.append(f'<text x="{PAD}" y="{B0 - 16}" class="s">XP per day, best {best[1]:,} on {best[0]:%b} {best[0].day}</text>')
out.append(f'<line class="g" x1="{L}" x2="{W - R}" y1="{B1}" y2="{B1}"/>')
bw = (W - L - R) / span - 1.5
for k, v in days:
    h = v / dtop * (B1 - B0)
    if v: out.append(f'<rect class="m" x="{min(max(X(k) - bw / 2, L), W - R - bw):.1f}" y="{B1 - h:.1f}" width="{bw:.1f}" height="{h:.1f}" rx="1"><title>{k}: {v:,} XP</title></rect>')
m = t0
while m <= t1:
    out.append(f'<text x="{X(m):.1f}" y="{B1 + 20}" class="s">{m:%b}</text>')
    m = date(m.year + m.month // 12, m.month % 12 + 1, 1)
(ROOT / "timeline.svg").write_text(card(W, H, f'Duolingo XP from {start:,} to {d["xp"]:,} since {t0}', "\n".join(out)))
print(near, len(cs), start, total[(date(2026, 10, 5) - t0).days], best, "levels left", sum(c["total"] - c["passed"] for c in cs))
