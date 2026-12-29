#!/usr/bin/env python3
"""native_events.py: one pass. Prints each new milestone of the ASSISTED native run once, shows it in the game chat, appends it to runs/events.log,
warns when no rocket part has been made for 5 minutes, and launches the rocket when it is ready. State: .world/events.json."""
import json, time
from pathlib import Path
import factorio_rcon as f

ROOT = Path(__file__).resolve().parent.parent
STATE, LOG = ROOT / ".world" / "events.json", ROOT / "runs" / "events.log"
c = f.RCONClient("127.0.0.1", 27000, "factorio", timeout=30)
run = lambda lua: c.send_command("/silent-command " + " ".join(lua.split("\n")))
st = json.loads(STATE.read_text()) if STATE.exists() else {"seen": [], "parts": 0, "since": time.time()}
parts, status, launched, won = run("""local F=game.forces.player local si=game.surfaces[1].find_entities_filtered{name='rocket-silo'}[1]
rcon.print(si.rocket_parts..' '..(si.rocket_silo_status==defines.rocket_silo_status.rocket_ready and 1 or 0)..' '..F.rockets_launched..' '..tostring(game.finished or game.finished_but_continuing))""").split()
parts, status, launched = int(parts), int(status), int(launched)


def shot(name):
    """A frame rendered by the connected real client, into its script-output/duke/ folder."""
    run("local p=game.connected_players[1] local si=game.surfaces[1].find_entities_filtered{name='rocket-silo'}[1] if p then game.take_screenshot{player=p,by_player=p,surface=si.surface,position=si.position,resolution={1920,1080},zoom=0.8,path='duke/%s.png',show_gui=false,daytime=0} end" % name)


def say(key, msg):
    if key in st["seen"]: return
    st["seen"].append(key)
    print(msg, flush=True)
    run("game.print(%s)" % json.dumps("[Claude] " + msg))
    LOG.parent.mkdir(exist_ok=True)
    with LOG.open("a") as h: h.write(time.strftime("%Y-%m-%d %H:%M:%S ") + msg + "\n")


for n in (5, 10, 25, 50, 75):
    if parts >= n and parts < n + 20: say(f"parts{n}", f"Achievement: {n} rocket parts")
if status: say("ready", "Achievement: the rocket is built and ready")
if parts != st["parts"]: st["parts"], st["since"] = parts, time.time(); st["seen"] = [k for k in st["seen"] if k != "stall"]
elif not status and not launched and time.time() - st["since"] > 300: say("stall", f"Stalled: no new rocket part for 5 minutes ({parts} done)")
if status and not launched:
    (ROOT / ".speed").write_text("1"); run("game.speed=1")
    run("""local s=game.surfaces[1] local p=game.connected_players[1] local si=s.find_entities_filtered{name='rocket-silo'}[1] local ch=p and p.character
    if not ch then for _,e in pairs(s.find_entities_filtered{type='character'}) do if not e.get_inventory(defines.inventory.character_guns).is_empty() then ch=e end end end
    if p and ch and not p.character then p.set_controller{type=defines.controllers.character,character=ch} end
    if ch then local q=s.find_non_colliding_position('character',{si.position.x-9,si.position.y+8},20,1) if q then ch.teleport(q) end end
    if p then p.zoom=0.6 end""")
    time.sleep(20)   # watchable launch: the character stands by the silo first
    r = run("local si=game.surfaces[1].find_entities_filtered{name='rocket-silo'}[1] rcon.print(tostring(si.launch_rocket()))")
    if r == "true":
        say("launch", "Checkpoint: rocket launching (assisted run)")
        for i, wait in enumerate((2, 6, 8, 8, 6, 6)): time.sleep(wait); shot("launch-%d" % i)
    else: say("nolaunch", f"Launch refused by the game: {r}")
if launched: say("launched", "Achievement: rocket launched (assisted run)")
if won == "true" and "won" not in st["seen"]:
    ledger = ROOT / "data" / "milestones.json"
    rows = json.loads(ledger.read_text()) if ledger.exists() else []
    rows.append({"date": time.strftime("%Y-%m-%d"), "version": (ROOT / "VERSION").read_text().strip(), "assisted": True, "note": "native server run: research restored, buildings placed by script, items moved remotely; the factory made the rocket parts itself"})
    ledger.write_text(json.dumps(rows, indent=1) + "\n")
if won == "true": say("won", "VICTORY: we beat the game (assisted run)")
STATE.write_text(json.dumps(st))
