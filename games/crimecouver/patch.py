#!/usr/bin/env python3
"""Turn a COPY of Crimecouver into one Duke can play start to finish. Usage: patch.py <copy of crimecouver/godot>

The game ships a test bot that plays one job at a time with the hero's car made of steel and a teleport for when it is
wedged. This takes those away (story.gd gives help back on jobs that keep failing) and adds `--story`: one save, every job in the game's own order, talking to people to
start each one, driving to Vancouver, retrying what fails. Every edit must match exactly once, or it stops."""
import pathlib, sys

root = pathlib.Path(sys.argv[1]).resolve()
assert "Documents/Code" not in str(root), "work on a copy, never the repo"
def edit(name, pairs):
    f = root / name; s = f.read_text()
    for old, new in pairs:
        assert s.count(old) == 1, f"{name}: found {s.count(old)} times, wanted 1: {old[:90]!r}"
        s = s.replace(old, new)
    f.write_text(s)

edit("project.godot", [('config/name="', 'config/name="Duke plays '), ('custom_user_dir_name="godot/app_userdata/Vancouver Vice"', 'custom_user_dir_name="godot/app_userdata/Duke Crimecouver"'),
    ('custom_user_dir_name.macos="Godot/app_userdata/Vancouver Vice"', 'custom_user_dir_name.macos="Godot/app_userdata/Duke Crimecouver"')])  # its own saves, away from Joshua's and the QA runs'
edit("scripts/life.gd", [("or main.demo: return false", "or (main.demo and not main.story): return false")])
# the GPS also snaps to roads it has switched off, which leaves it with no route at all
edit("scripts/minimap.gd", [("for id in points_near(p, 120.0): near.append(", "for id in points_near(p, 120.0): if not astar.is_point_disabled(id): near.append(")])
edit("scripts/action.gd", [
    # dying plays out in full. The test shortcut respawns him mid way through climbing out, which puts him back at the wreck.
    ('var quick: bool = main.qa != "" and not (', 'var quick: bool = main.qa != "" and not main.story and not ('),
    ('if main.qa != "": start_mission(id)', 'if main.qa != "" and not main.story: start_mission(id)'),
    ('if auto.has("throttle") or D.own_scale <= 0.0', 'if D.own_scale <= 0.0'),  # a hard crash throws the bot out too
])
STORY = (pathlib.Path(__file__).parent / "story.gd").read_text()
edit("scripts/main.gd", [
    # the test harness wipes its save on every scene load, and crossing into another town is a scene load
    ('SAVE = "user://qa_save.json"; DirAccess.remove_absolute(SAVE); HANDOFF = "user://qa_handoff.json"',
     'SAVE = "user://qa_save.json"; HANDOFF = "user://qa_handoff.json"; if not "--resume" in args and not Engine.has_meta("duke"): DirAccess.remove_absolute(SAVE); Engine.set_meta("duke", true)'),
    ("var demo_t := -1.0", 'var demo_t := -1.0\nvar story := "--story" in OS.get_cmdline_user_args()'),
    ('return qa != "" or joined(h)', 'return (qa != "" and not story) or joined(h)'),
    ('func _next_contact() -> void:\n\tif qa != "": return', 'func _next_contact() -> void:\n\tif qa != "" and not story: return'),
    ('if hero_areas[h] == area or qa != "" else', 'if hero_areas[h] == area or (qa != "" and not story) else'),
    ('\tif demo_t < 0.0:\n\t\tvar as_who', '\tif demo_t < 0.0 and story: demo_t = 0.0; _story_begin(); return\n\tif demo_t < 0.0:\n\t\tvar as_who'),
    # nobody is pushed aside for him
    ('if get_meta("hold_t") > 0.7:', 'if get_meta("hold_t") > 0.7 and not story:'),
    # wedged in a car: story.gd's _story_unwedge drives out. No teleport.
    ('\t\tif get_meta("prog_t") > 6.0 and path.size() > 1:', '\t\tif story and get_meta("prog_t") > 6.0: set_meta("prog_t", 0.0)\n\t\tif get_meta("prog_t") > 6.0 and path.size() > 1:'),
    # a car he gave up on stays given up on
    ('if best != null and (not is_instance_valid(best) or A.D.wrecked(best)): best = null', 'if best != null and (not is_instance_valid(best) or A.D.wrecked(best) or _story_shuns(best)): best = null'),
    ('for c in A.cars: if is_instance_valid(c) and not A.D.wrecked(c) and c.global_position', 'for c in A.cars: if is_instance_valid(c) and not A.D.wrecked(c) and not _story_shuns(c) and c.global_position'),
    ('\t\t\tif not A.D.wrecked(c) and c.global_position.distance_to(player.global_position) < bd: bd =', '\t\t\tif not A.D.wrecked(c) and not _story_shuns(c) and c.global_position.distance_to(player.global_position) < bd: bd ='),
    # wedged on foot: sidestep and jump. No teleport.
    ('\t\tvar tgt := to; var me0 :=', '\t\tif story and _story_sidestep(dt): return Vector2(to.x - player.global_position.x, to.z - player.global_position.z).length()\n\t\tvar tgt := to; var me0 :='),
    ('\t\tif get_meta("fprog_t") > 3.0 and near:', '\t\tif story and get_meta("fprog_t") > 3.0: _story_foot_wedged()\n\t\telif get_meta("fprog_t") > 3.0 and near:'),
    ('var spree: bool = m.get("id", "") == "dads_drive"', 'var spree: bool = m.get("id", "") == "dads_drive" and not story'),
    ('\tif has_meta("after"): _after_pass(', '\tif story and _story(dt, follow, steer_to, run_to, stop, car_near, in_reach): return\n\tif has_meta("after"): _after_pass('),
    ('if not has_meta("done") and t > limit:', 'if not story and not has_meta("done") and t > limit:'),
])
with open(root / "scripts/main.gd", "a") as f: f.write("\n" + STORY)
print("patched", root)
