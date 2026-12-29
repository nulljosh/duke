#!/usr/bin/env python3
"""bench.py: snapshot of the run. Production history from the game's own statistics, rocket ETA by Monte Carlo, and a
Black-Scholes style closed form (lognormal N(d2)) as a cross-check. ASSISTED run. Writes runs/bench.json."""
import json, math, random, re, time
from pathlib import Path
import factorio_rcon as f

ROOT = Path(__file__).resolve().parent.parent
c = f.RCONClient("127.0.0.1", 27000, "factorio", timeout=60)
run = lambda lua: c.send_command("/silent-command " + " ".join(lua.split("\n")))
ITEMS = ["processing-unit", "low-density-structure", "rocket-fuel"]
LUA = """local s=game.surfaces[1] local F=game.forces.player local st=F.get_item_production_statistics(s) local si=s.find_entities_filtered{name='rocket-silo'}[1]
local o={tick=game.tick,played=game.ticks_played,speed=game.speed,parts=si.rocket_parts,prod=si.productivity_bonus,hist={},stock={}}
for _,n in pairs{'processing-unit','low-density-structure','rocket-fuel'} do local h={} for i=1,300 do h[i]=st.get_flow_count{name=n,category='input',precision_index=defines.flow_precision_index.one_hour,sample_index=i,count=true} end o.hist[n]=h
local k=0 for _,e in pairs(s.find_entities_filtered{type='container',force=F}) do k=k+e.get_inventory(defines.inventory.chest).get_item_count(n) end
local inv=si.get_inventory(defines.inventory.crafter_input) if inv then k=k+inv.get_item_count(n) end o.stock[n]=k end
rcon.print(helpers.table_to_json(o))"""
a = json.loads(run(LUA)); t0 = time.time(); time.sleep(10); b = int(run("rcon.print(game.tick)"))
ups = (b - a["tick"]) / (time.time() - t0)
# 300 samples of 12 game seconds each, newest first: 5 to a minute, oldest first
mins = {n: [sum(a["hist"][n][i:i + 5]) for i in range(0, 300, 5)][::-1] for n in ITEMS}
start = next((i for i in range(60) if any(mins[n][i] for n in ITEMS)), 59)
recent = {n: mins[n][max(start, 50):] for n in ITEMS}   # last 10 game minutes
crafts = max(0, math.ceil((100 - a["parts"]) / (1 + a["prod"])))
need = {n: max(0, 10 * crafts - a["stock"][n]) for n in ITEMS}
random.seed(1)
runs, limiter = [], {n: 0 for n in ITEMS}
for _ in range(20000):
    t = {}
    for n in ITEMS:
        rate = sum(random.choice(recent[n]) for _ in recent[n]) / len(recent[n])   # bootstrap the mean rate
        rate *= random.lognormvariate(0, 0.25)   # ponytail: flat 25% guess for breakdowns and fixes, not measured
        t[n] = need[n] / max(rate, 0.5)
    worst = max(t, key=t.get); limiter[worst] += 1; runs.append(t[worst])
runs.sort()
real = lambda gm: gm * 3600 / max(ups, 1) / 60
q = lambda p: runs[int(p * (len(runs) - 1))]
logs = [math.log(max(x, 1e-9)) for x in runs]; mu = sum(logs) / len(logs); sd = (sum((x - mu) ** 2 for x in logs) / len(logs)) ** 0.5 or 1e-9
under = lambda gm: 0.5 * (1 + math.erf((math.log(gm) - mu) / sd / 2 ** 0.5))
out = {"parts": a["parts"], "prod": a["prod"], "crafts_left": crafts, "stock": a["stock"], "need": need,
       "rate_per_game_min": {n: round(sum(recent[n]) / len(recent[n]), 1) for n in ITEMS},
       "ups": round(ups), "speed_set": a["speed"], "save_played_h": round(a["played"] / 216000, 1),
       "eta_real_min": {p: round(real(q(v))) for p, v in (("p10", .1), ("p50", .5), ("p90", .9))},
       "bs_prob_under": {f"{m}m": round(under(m * ups * 60 / 3600), 2) for m in (15, 30, 60, 120)},
       "limiter_pct": {n: round(100 * k / len(runs)) for n, k in limiter.items()},
       "history_per_min": [dict(minute=i - 59, **{n: mins[n][i] for n in ITEMS}) for i in range(start, 60)]}
(ROOT / "runs").mkdir(exist_ok=True); (ROOT / "runs" / "bench.json").write_text(json.dumps(out))
print(json.dumps({k: v for k, v in out.items() if k != "history_per_min"}))
print(json.dumps(out["history_per_min"]))
