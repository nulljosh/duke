#!/bin/sh
# Fresh farm to the first night: gift box, a verified 15-tile parsnip plot, then hand over to `sv.py play`.
cd "$(dirname "$0")"
pkill -f StardewModdingAPI; sleep 4; open steam://run/413150; sleep 40; ./newgame.sh; sleep 15
python3 -I -u - <<'P'
import sys, time, json; sys.path.insert(0, '.'); import sv
k = sv.Keys(); sv.clear(k)
box = (sv.gamemap()['objects'][0]['x'], sv.gamemap()['objects'][0]['y'])
sv.walk(k, box, adjacent=True); sv.face(k, box); k.aim(box); k.tap('check'); time.sleep(1); sv.clear(k)
sv.leave(k)
dirt = lambda: {(f['x'], f['y']) for f in sv.gamemap()['features'] if f['name'] == 'HoeDirt'}
k.tap('2'); good = []
for t in sv.plot((62, 22), 40):
    if len(good) >= 15: break
    if sv.walk(k, t, adjacent=True, timeout=15):
        sv.face(k, t); k.aim(t); k.tap('use'); time.sleep(1.2)
        if t in dirt(): good.append(t)
sv.log('tilled', len(good), good)
json.dump(good, open(sv.PLOT, 'w'))
sv.act(k, good, '6', 'check'); sv.act(k, good, '3', 'use')
s = sv.state(); sv.log('planted, seeds left', [i['Stack'] for i in s['items'] if 'Seed' in i['Name']], 'time', s['time'])
sv.sleep_night(k); k.release()
P
exec python3 -I -u sv.py play
