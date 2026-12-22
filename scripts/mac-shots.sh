#!/bin/bash
# Pictures of the Mac app's Games window and Settings, light and dark: scripts/mac-shots.sh <Duke.app> <out folder>
# Only for a Mac nobody is using (GitHub's runner): it takes over the screen and changes the system theme.
set -u
[ -n "${CI:-}" ] || { echo "this takes over the screen; it only runs on GitHub"; exit 1; }
cd "$(dirname "$0")/.."; APP=$1; mkdir -p "$2"; OUT=$(cd "$2" && pwd); FAIL=0
mkdir -p ~/Documents/Code && ln -sfn "$PWD" ~/Documents/Code/duke   # where the app looks for games.json
python3 - <<'P' &
# A stand-in for the runner: /state and /log with a few lessons, one finished course and one old finish that must not show.
import json, datetime as d
from http.server import BaseHTTPRequestHandler, HTTPServer
def iso(m): return (d.datetime.now(d.timezone.utc) - d.timedelta(minutes=m)).strftime('%Y-%m-%dT%H:%M:%S.000Z')
def log():
    e = [dict(at=iso(9), track='ro', ev='lesson-end', xp=1000, gainedXp=True), dict(at=iso(8), track='ro', ev='lesson-end', xp=1015, gainedXp=True),
         dict(at=iso(7), track='ro', ev='lesson-end', xp=1055, gainedXp=True), dict(at=iso(6), track='ro', ev='track-complete'),
         dict(at=iso(5), track='sw', ev='track-complete', already=True), dict(at=iso(4), track='ht', ev='lesson-end', xp=1055, gainedXp=False),
         dict(at=iso(3), track='fi', ev='lesson-end', xp=1070, gainedXp=True), dict(at=iso(1), track='fi', ev='lesson-end', xp=1085, gainedXp=True)]
    return e
def state(): return dict(at=iso(0), started=iso(95), track='fi', paused=False, voiceOn=False, streak=257, xpGoal=10, xpGoalMetToday=True, hearts=5, maxHearts=5,
    league=9, lessons=24, puzzles=0, matches=0, misses=0, xp0=1000, xp=1719498, xpToday=8451, last='fi',
    progress=dict(passed=218, total=224, unitsDone=35, unitsTotal=36, pct=97.3, remaining=6, levelsPerHour=31.0, etaHours=0.2))
class H(BaseHTTPRequestHandler):
    def do_GET(s):
        b = open('web/shots/duolingo.jpg', 'rb').read() if s.path.startswith('/screenshot') else json.dumps(state() if s.path == '/state' else log()).encode(); s.send_response(200); s.end_headers(); s.wfile.write(b)
    do_POST = do_GET
    def log_message(s, *a): pass
HTTPServer(('127.0.0.1', 8737), H).serve_forever()
P
MOCK=$!
cat > "$RUNNER_TEMP/win.swift" <<'S'
import CoreGraphics
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
let panel = CommandLine.arguments.contains("panel")   // the menu bar dropdown floats above layer 0; the tall one is it, not the title
for w in all where w["kCGWindowOwnerName"] as? String == "Duke" && (w["kCGWindowLayer"] as? Int == 0) != panel {
    let h = (w["kCGWindowBounds"] as? [String: Any])?["Height"] as? Double ?? 0
    if !panel || h > 100 { print(w["kCGWindowNumber"] as? Int ?? 0) }
}
S
swiftc -O "$RUNNER_TEMP/win.swift" -o "$RUNNER_TEMP/win" || exit 1
snap() { local id; id=$("$RUNNER_TEMP/win" ${2:-} | head -1); if [ -n "$id" ] && screencapture -x -o -l"$id" "$OUT/$1.png"; then echo "PASS $1"; else echo "FAIL $1: no window"; FAIL=1; fi; }
for T in light dark; do
  osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $([ $T = dark ] && echo true || echo false)"
  "$APP/Contents/MacOS/Duke" > "$OUT/duke-$T.log" 2>&1 & PID=$!
  sleep 9; osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $PID) to true"; sleep 3
  kill -0 $PID 2>/dev/null || { echo "FAIL $T: the app quit"; FAIL=1; cat "$OUT/duke-$T.log"; }
  snap "games-$T"
  osascript -e 'tell application "System Events" to keystroke "," using command down'; sleep 3
  snap "settings-$T"
  osascript -e "tell application \"System Events\" to tell (first process whose unix id is $PID) to click menu bar item 1 of menu bar 2"; sleep 4
  snap "panel-$T" panel
  kill $PID 2>/dev/null; wait $PID 2>/dev/null
  for G in papers covers; do   # a game with a goal and a bar, then the grid
    "$APP/Contents/MacOS/Duke" -game $G >> "$OUT/duke-$T.log" 2>&1 & PID=$!
    sleep 12; snap "$G-$T"
    kill $PID 2>/dev/null; wait $PID 2>/dev/null
  done
done
kill $MOCK 2>/dev/null
exit $FAIL
