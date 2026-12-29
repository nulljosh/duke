#!/usr/bin/env python3
"""hunt.py [seconds]: the character walks into the nearest biter nest and clears it with his own gun, ammo and grenades, at 3x, so the factory keeps moving.
The connected player rides along in the character, so the real game shows the fight. ASSISTED: he is dropped within gun range of the nest (walking in got stuck on terrain) and can't be
hurt while hunting (the feed scripts use his bag, so a death would stall the factory). Prints one line per event, then takes him home."""
import sys, time
from pathlib import Path
import factorio_rcon as f

SPEED = Path(__file__).resolve().parent.parent / ".speed"
c = f.RCONClient("127.0.0.1", 27000, "factorio", timeout=30)
run = lambda lua: c.send_command("/silent-command " + " ".join(lua.split("\n")))
# the armed body, wherever it is: a second, unarmed one stands in for the scripts
ME = """local s=game.surfaces[1] local p=game.connected_players[1] local ch=p and p.character
if not ch then for _,e in pairs(s.find_entities_filtered{type='character'}) do if not e.get_inventory(defines.inventory.character_guns).is_empty() then ch=e end end end """
KILLS = "local k=0 for n,v in pairs(game.forces.player.get_kill_count_statistics(s).input_counts) do if n:find('biter') or n:find('spitter') or n:find('worm') then k=k+v end end "
START = ME + """if not ch then rcon.print('NO BODY') return end
local h=ch.position local best,bd for _,e in pairs(s.find_entities_filtered{type='unit-spawner'}) do local d=(e.position.x-h.x)^2+(e.position.y-h.y)^2 if not bd or d<bd then best,bd=e,d end end
if not best then rcon.print('NO NEST') return end
local t=best.position local dx,dy=h.x-t.x,h.y-t.y local d=math.sqrt(dx*dx+dy*dy)
if p and not p.character then p.set_controller{type=defines.controllers.character,character=ch} end
if d>16 then local q=s.find_non_colliding_position('character',{t.x+dx/d*16,t.y+dy/d*16},20,1) if q then ch.teleport(q) end end
ch.destructible=false ch.selected_gun_index=2 if p then p.zoom=0.8 end """ + KILLS + """
rcon.print(h.x..' '..h.y..' '..t.x..' '..t.y..' '..k)"""
# shoot what is closest, throw a grenade when it is in range, walk at the nest until the last spawner within 40 tiles is gone
TICK = ME + """if not ch then rcon.print('NO BODY') return end local nest={x=%f,y=%f} local me=ch.position
local near=s.find_nearest_enemy{position=me,max_distance=24,force='player'}
local goal,gd for _,e in pairs(s.find_entities_filtered{type={'unit-spawner','turret'},force='enemy',position=nest,radius=40}) do local d=(e.position.x-me.x)^2+(e.position.y-me.y)^2 if not gd or d<gd then goal,gd=e,d end end
if near then ch.shooting_state={state=defines.shooting.shooting_enemies,position=near.position} else ch.shooting_state={state=defines.shooting.not_shooting,position=me} end
local to=goal or near if %d==1 and near then local bag=ch.get_main_inventory() local t=(goal and gd<14*14) and goal or near local d=math.sqrt((t.position.x-me.x)^2+(t.position.y-me.y)^2)
  if d<15 and bag.remove{name='grenade',count=1}>0 then s.create_entity{name='grenade',position=me,target=t.position,speed=0.4,source=ch,force='player'} end end
if to then local dx,dy=to.position.x-me.x,to.position.y-me.y local d=math.sqrt(dx*dx+dy*dy) local a=math.atan2(dx,-dy)+%f
  ch.walking_state={walking=d>7,direction=math.floor(a/(math.pi/8)+0.5)%%16} end """ + KILLS + """
rcon.print((goal and 1 or 0)..' '..(near and 1 or 0)..' '..k..' '..me.x..' '..me.y..' '..#s.find_entities_filtered{type='unit-spawner',position=nest,radius=40})"""
END = ME + """if ch then ch.shooting_state={state=defines.shooting.not_shooting,position=ch.position} ch.walking_state={walking=false,direction=0}
local q=s.find_non_colliding_position('character',{%f,%f},20,1) if q then ch.teleport(q) end ch.destructible=true end rcon.print('home')"""


def main(limit):
    old = SPEED.read_text() if SPEED.exists() else None
    SPEED.write_text("3"); run("game.speed=3")
    r = run(START)
    try:
        hx, hy, nx, ny, k0 = map(float, r.split())
    except ValueError:
        print("hunt could not start:", r); return
    print(f"hunt: nest at {nx:.0f},{ny:.0f}", flush=True)
    t0, i, turn, last, nests, said = time.time(), 0, 0.0, None, None, 0
    try:
        while time.time() - t0 < limit:
            r = run(TICK % (nx, ny, i % 12 == 0, turn)).split()
            if len(r) != 6: print("hunt stopped:", " ".join(r)); break
            goal, near, k, x, y, n = int(r[0]), int(r[1]), float(r[2]) - k0, float(r[3]), float(r[4]), int(r[5])
            if nests is not None and n < nests: print(f"nest destroyed, {n} left here, {k:.0f} kills", flush=True)
            if k >= said + 10: said = k; print(f"{k:.0f} kills", flush=True)
            nests = n
            if not goal and not near: print("nest cleared", flush=True); break
            if i % 15 == 0:   # stuck on a rock or water: sidestep for a second
                turn = 1.2 if last and not near and abs(x - last[0]) + abs(y - last[1]) < 0.5 and not turn else 0.0
                last = (x, y)
            i += 1; time.sleep(0.06)
        print(f"hunt over: {k:.0f} kills in {time.time() - t0:.0f} s", flush=True)
    finally:
        run(END % (hx, hy))
        SPEED.write_text(old) if old else SPEED.unlink(missing_ok=True)
        run("game.speed=%g" % float(old or 6))


if __name__ == "__main__":
    main(float(sys.argv[1]) if len(sys.argv) > 1 else 150)
