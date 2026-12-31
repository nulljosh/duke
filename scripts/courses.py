#!/usr/bin/env python3
"""Fold the gitignored lesson ledgers into courses/<code>.jsonl: one line per unique question, kept in the repo.
  python3 scripts/courses.py"""
import json, re
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "courses"
OUT.mkdir(exist_ok=True)

# Some rows were saved under the wrong course. These letters belong to one course each, so they say where a row goes.
# Plain Hebrew letters can't: Hebrew and Yiddish share them. Yiddish marks its alefs and double yods, and Hebrew
# rows only do that in one word, where a he follows an alef marked with a qamats.
ALPHABETS = {"el": re.compile("[\u0370-\u03ff\u1f00-\u1fff]"), "hi": re.compile("[\u0900-\u097f]"),
             "tr": re.compile("[\u011e\u011f\u0130\u0131\u015e\u015f]"),
             "yi": re.compile("(?:\u05d0|\u05f2|\u05d9\u05d9)\u05b7|\u05d0\u05b8(?!\u05d4)|[\ufb1f\ufb2e]|\ufb2f(?!\u05d4)")}
def home(course, r):
    return next((c for c, letters in ALPHABETS.items() if letters.search(r["prompt"] + r["answer"])), course)

seen = {}
for f in sorted(OUT.glob("*.jsonl")):   # keep what earlier runs saved; the local ledgers rotate
    for line in f.open():
        r = json.loads(line); seen.setdefault(home(f.stem, r), {})[(r["type"], r["prompt"])] = r["answer"]
for name in ("lessons.archive.jsonl", "lessons.jsonl"):
    p = HERE / name
    if not p.exists(): continue
    for line in p.open():
        try: r = json.loads(line)
        except ValueError: continue
        if r.get("course") and r.get("prompt") and r.get("answer"):
            seen.setdefault(home(r["course"], r), {})[(r.get("type") or "", r["prompt"])] = r["answer"]

for course, rows in seen.items():
    with (OUT / f"{course}.jsonl").open("w") as f:
        for (t, prompt), answer in sorted(rows.items()):
            f.write(json.dumps({"type": t, "prompt": prompt, "answer": answer}, ensure_ascii=False) + "\n")
print(", ".join(f"{c} {len(r)}" for c, r in sorted(seen.items(), key=lambda x: -len(x[1]))))
