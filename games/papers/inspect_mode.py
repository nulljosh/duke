"""Let the game judge what OCR can't: in inspect mode, click a field, then what it should match (the entrant's
face, the height lines on the wall, the scale); the game prints MATCHING DATA at the link's midpoint when they agree. Measured day 14 by hand:
description vs face and weight vs scale read "MATCHING DATA"; a mismatch reads "DISCREPANCY DETECTED" (day 14)."""
import re, sys, time

FACE, SCALE = (180, 345), (322, 630)
WALL = (12, 340)   # the 1.5 mark in the height lines' label column, clear of every shoulder; placed from web/shots/papers.jpg, not yet clicked in a live day


def _p(): return sys.modules.get("play") or sys.modules["__main__"]


def pairs(words):
    """The supplement or ID card fields worth a check before an approval: height against the wall lines,
    weight against the scale, description against the face."""
    desk = [w for w in words if w["x"] > 360 and w["y"] > 236]
    out = []
    ht = next((w for w in desk if re.fullmatch(r"\d{3}\s?CM", w["t"].upper())), None)
    if ht: out.append(("height", (ht["x"], ht["y"]), WALL))
    wt = next((w for w in desk if re.fullmatch(r"\d{2,3}\s?KG", w["t"].upper())), None)
    if wt: out.append(("weight", (wt["x"], wt["y"]), SCALE))
    d = next((w for w in desk if re.search(r"DES[CS]R", w["t"].upper())), None)
    val = d and next((w for w in desk if 10 < w["y"] - d["y"] < 40 and abs(w["x"] - d["x"]) < 80), None)
    if val: out.append(("description", (val["x"], val["y"]), FACE))
    return out


def check(words, day):
    """None when every pair matches, else the name of the first that didn't. Before day 13 only the ID card's height."""
    p, todo = _p(), [t for t in pairs(words) if day >= 13 or t[0] == "height"]
    if not todo: return None
    p.click(p.INSPECT); time.sleep(0.8)
    bad = None
    for name, a, b in todo:
        p.click(a); time.sleep(0.5); p.click(b); time.sleep(1.0)
        p.shot(); ws = p.ocr()
        if any(re.search(r"DISCREP|DETECTED", w["t"].upper()) and w["y"] < 630 for w in ws):   # the mismatch label; "MATCHING DATA" OCRs as METEHING / TATCHIHG, so key on this one. y < 630 skips the HIGHLIGHT DISCREPANCIES bar (cost a citation day 15)
            (p.HERE / "runs").mkdir(exist_ok=True); p.shot().save(p.HERE / "runs" / f"inspect-{name}-{time.strftime('%H%M%S')}.png")
            bad = name; print("inspect", name, [w["t"] for w in ws if 250 < w["y"] < 640 and 360 < w["x"] < 900][:8], flush=True)
            break
    p.click(p.INSPECT); time.sleep(0.8); p.shot()
    if any("HIGHLIGHT" in w["t"].upper() for w in p.ocr()): p.click(p.INSPECT); time.sleep(0.8)   # still in: one more toggle. A stale shot here toggled it back on and froze day 14
    return bad
