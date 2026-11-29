#!/usr/bin/env python3
"""Duke plays Stardew Valley for real. The Duke Bridge mod writes the game's own state to ~/.config/Duke/stardew
(state.json 15 times a second, map.json once a second); this reads it and presses real keys. No cheats."""
import collections, json, os, subprocess, sys, time

D = os.path.expanduser("~/.config/Duke/stardew")
HERE = os.path.dirname(os.path.abspath(__file__))
KEY = {"up": 13, "down": 1, "left": 0, "right": 2, "use": 8, "check": 7, "menu": 14, "esc": 53, "y": 16}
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


def walk(keys, goal, adjacent=False, timeout=40):
    """Walk to goal (or next to it), re-planning from the live tile every step. Returns True when there."""
    end = time.time() + timeout
    rows = gamemap()["rows"]
    while time.time() < end:
        s = state()
        here = tuple(s["tile"])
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


def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


if __name__ == "__main__":
    k = Keys()
    s = state()
    log("at", s["location"], s["tile"], f'{s["season"]} {s["day"]} {s["time"]}', s["money"], "g")
    if len(sys.argv) > 2 and sys.argv[1] == "walk":
        print(walk(k, (int(sys.argv[2]), int(sys.argv[3]))))
    k.release()
