#!/usr/bin/env python3
"""Duke plays Stardew Valley for real. The Duke Bridge mod writes the game's own state to ~/.config/Duke/stardew
(state.json 15 times a second, map.json once a second); this reads it and presses real keys. No cheats."""
import collections, json, os, re, subprocess, sys, time

D = os.path.expanduser("~/.config/Duke/stardew")
HERE = os.path.dirname(os.path.abspath(__file__))
KEY = {"1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "up": 13, "down": 1, "left": 0, "right": 2, "use": 8, "check": 7, "menu": 14, "esc": 53, "y": 16}
STEP = {"up": (0, -1), "down": (0, 1), "left": (-1, 0), "right": (1, 0)}
FACE = {0: "up", 1: "right", 2: "down", 3: "left"}


def read(name):
    for _ in range(40):
        try:
            with open(f"{D}/{name}.json") as f:
                return json.load(f)
        except (OSError, ValueError):
            time.sleep(0.05)
    raise RuntimeError(f"no {name}.json: is the game running with Duke Bridge?")


def state():
    return read("state")


def gamemap():
    return read("map")


class Keys:
    def __init__(self):
        self.p = subprocess.Popen([f"{HERE}/input", "serve"], stdin=subprocess.PIPE, text=True)
        self.held = None

    def send(self, line):
        self.p.stdin.write(line + "\n")
        self.p.stdin.flush()

    def hold(self, name):
        if self.held == name:
            return
        self.release()
        self.send(f"d {KEY[name]}")
        self.held = name

    def release(self):
        if self.held:
            self.send(f"u {KEY[self.held]}")
            self.held = None

    def aim(self, tile):
        """Put the cursor on a tile: Stardew aims tools and actions at the mouse, not the facing tile."""
        s = state()
        z = s.get("zoom", 1.0)
        self.send(f"m {(tile[0] * 64 + 32 - s['view'][0]) * z:.0f} {(tile[1] * 64 + 32 - s['view'][1]) * z:.0f}")
        time.sleep(0.08)

    def tap(self, name, ms=70):
        self.release()
        self.send(f"d {KEY[name]}")
        time.sleep(ms / 1000)
        self.send(f"u {KEY[name]}")
        time.sleep(0.12)


def path(rows, start, goal, adjacent=False):
    """BFS over walkable tiles. adjacent=True ends on a tile next to goal (goal itself may be blocked)."""
    h, w = len(rows), len(rows[0])
    ok = lambda x, y: 0 <= x < w and 0 <= y < h and rows[y][x] == "."
    done = (lambda t: abs(t[0] - goal[0]) + abs(t[1] - goal[1]) == 1) if adjacent else (lambda t: t == tuple(goal))
    prev, q = {tuple(start): None}, collections.deque([tuple(start)])
    while q:
        t = q.popleft()
        if done(t):
            out = []
            while t != tuple(start):
                out.append(t)
                t = prev[t]
            return out[::-1]
        for dx, dy in STEP.values():
            n = (t[0] + dx, t[1] + dy)
            if n not in prev and ok(*n):
                prev[n] = t
                q.append(n)
    return None


def clear(keys):
    """Close whatever menu is up (a dialogue box advances with check, anything else closes on Esc). Every move calls this first."""
    for _ in range(12):
        m = state()["menu"]
        if not m:
            return
        if m == "DialogueBox":
            keys.tap("y")  # a yes/no question (sleep, shop) only takes Y; plain text ignores it
            keys.tap("check")
        else:
            keys.tap("esc")
        time.sleep(0.35)


def walk(keys, goal, adjacent=False, timeout=40):
    """Walk to goal (or next to it), re-planning from the live tile every step. Returns True when there."""
    end = time.time() + timeout
    rows = gamemap()["rows"]
    last, since = None, time.time()
    while time.time() < end:
        s = state()
        if s["menu"]:
            keys.release()
            clear(keys)
            continue
        here = tuple(s["tile"])
        # Stuck watchdog: no pixel moved for a second while a key is held. Back off one step sideways, re-read the map, replan.
        if s["px"] != last:
            last, since = s["px"], time.time()
        elif keys.held and time.time() - since > 1.0:
            side = {"up": "left", "down": "right", "left": "down", "right": "up"}[keys.held]
            keys.release()
            keys.tap(side, 180)
            rows = gamemap()["rows"]
            since = time.time()
            continue
        p = path(rows, here, goal, adjacent)
        if p is None:
            keys.release()
            return False
        if not p:
            keys.release()
            return True
        nxt = p[0]
        d = next(k for k, v in STEP.items() if v == (nxt[0] - here[0], nxt[1] - here[1]))
        keys.hold(d)
        time.sleep(0.03)
    keys.release()
    return False


def face(keys, goal):
    s = state()
    dx, dy = goal[0] - s["tile"][0], goal[1] - s["tile"][1]
    d = ("right" if dx > 0 else "left") if abs(dx) >= abs(dy) else ("down" if dy > 0 else "up")
    if FACE[s["facing"]] != d:
        keys.tap(d, 30)
    return d


def leave(keys):
    """Walk onto this location's nearest warp and wait for the next location to load."""
    m, here = gamemap(), tuple(state()["tile"])
    w = min(m["warps"], key=lambda w: abs(w["X"] - here[0]) + abs(w["Y"] - here[1]))
    rows = m["rows"]
    inside = (min(w["X"], len(rows[0]) - 1), min(w["Y"], len(rows) - 1))
    walk(keys, inside)
    d = "down" if w["Y"] >= len(rows) - 1 else "up" if w["Y"] <= 0 else "left" if w["X"] <= 0 else "right"
    keys.hold(d)
    end = time.time() + 6
    while state()["location"] == m["location"] and time.time() < end:
        time.sleep(0.05)
    keys.release()
    time.sleep(1.5)
    return state()["location"]


def plot(near, n):
    """n open tiles in rows near a spot: walkable, nothing lying on them, no grass or tree."""
    m = gamemap()
    taken = {(o["x"], o["y"]) for o in m["objects"]} | {(f["x"], f["y"]) for f in m["features"]}
    rows, out = m["rows"], []
    for r in range(1, 12):
        for y in range(near[1] - r, near[1] + r + 1):
            for x in range(near[0] - r, near[0] + r + 1):
                t = (x, y)
                if 0 <= y < len(rows) and 0 <= x < len(rows[0]) and rows[y][x] == "." and t not in taken and t not in out:
                    out.append(t)
                    if len(out) == n:
                        return out
    return out


def act(keys, tiles, slot, button):
    """For each tile: walk next to it, face it, press the button with the hotbar slot selected."""
    clear(keys)
    keys.tap(slot)
    for t in tiles:
        clear(keys)
        if walk(keys, t, adjacent=True, timeout=20):
            face(keys, t)
            keys.aim(t)
            keys.tap(button)
            time.sleep(0.45)


def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


def go_home(keys):
    if state()["location"] == "FarmHouse":
        return
    walk(keys, (64, 15))
    face(keys, (64, 14))
    keys.aim((64, 14))
    keys.tap("check")  # the front door opens on the action button, not by walking into it
    keys.hold("up")
    end = time.time() + 5
    while state()["location"] != "FarmHouse" and time.time() < end:
        time.sleep(0.05)
    keys.release()
    time.sleep(1.5)


def sleep_night(keys):
    """Walk into bed; the game asks to sleep and clear() answers with the first choice, Yes. Wait for the new day."""
    day = state()["day"]
    go_home(keys)
    if state()["location"] != "FarmHouse":
        log("could not get home")
        return
    walk(keys, (9, 9))
    end = time.time() + 60
    while state()["day"] == day and time.time() < end:
        clear(keys)
        time.sleep(0.5)
    time.sleep(4)
    clear(keys)


PLOT = os.path.join(HERE, "plot.json")
SHOT = os.path.normpath(os.path.join(HERE, "..", "..", "web", "shots", "stardew.jpg"))  # the landing card's picture
PAGE = os.path.normpath(os.path.join(HERE, "..", "..", "web", "index.html"))


def shot():
    """Save Stardew's own window as the landing card's picture. By window, never the whole screen: the page is public."""
    w = subprocess.run([f"{HERE}/input", "window"], capture_output=True, text=True).stdout.strip()
    if not w.isdigit():
        log("no shot: no Stardew window (rebuild input.swift if the game is open)")
        return
    if subprocess.run(["screencapture", "-x", "-o", "-t", "jpg", "-l", w, SHOT]).returncode == 0:
        subprocess.run(["sips", "-Z", "960", SHOT], capture_output=True)   # ponytail: 960 wide is enough to read the HUD
        card()


def card():
    """Swap the landing card's tile for the saved picture. Does nothing once the picture is in."""
    with open(PAGE, encoding="utf-8") as f:
        html = f.read()
    img = ('<img class="g-shot" src="shots/stardew.jpg" alt="Stardew Valley, a frame from Duke&rsquo;s own run" '
           'width="720" height="480" loading="lazy" decoding="async">')
    new = re.sub(r'<span class="g-shot g-none".*?</svg></span>(?=.*<b>Stardew Valley</b>)', img, html)
    if new != html:
        with open(PAGE, "w", encoding="utf-8") as f:
            f.write(new)
        log("landing card now shows the picture: commit web/index.html and web/shots/stardew.jpg together")


def day(keys):
    """One farm day: water the plot, harvest anything ripe, replant, then bed. Each step re-reads the game."""
    clear(keys)
    plot = [tuple(t) for t in json.load(open(PLOT))]
    if state()["location"] == "FarmHouse":
        leave(keys)
    act(keys, plot, "3", "use")       # water
    act(keys, plot, "1", "check")     # harvest: check on a ripe crop picks it; on an unripe one it does nothing
    seeds = [i for i in state()["items"] if i["Name"].endswith("Seeds")]
    if seeds:
        act(keys, plot, "6", "check")  # replant empty dirt
    s = state()
    log("day done", s["season"], s["day"], s["time"], s["money"], "g", [f'{i["Name"]} x{i["Stack"]}' for i in s["items"][5:]])
    sleep_night(keys)


if __name__ == "__main__":
    k = Keys()
    s = state()
    log("at", s["location"], s["tile"], f'{s["season"]} {s["day"]} {s["time"]}', s["money"], "g")
    if len(sys.argv) > 1 and sys.argv[1] == "play":
        # ponytail: days run back to back with no planner beyond water, harvest, replant; next is selling and clearing.
        shot()
        while True:
            day(k)
    if len(sys.argv) > 2 and sys.argv[1] == "walk":
        print(walk(k, (int(sys.argv[2]), int(sys.argv[3]))))
    k.release()
