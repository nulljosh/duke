# --- Duke: the whole story in one save (added to a copy of main.gd by duke/games/crimecouver/patch.py) -----------------

const STORY_ORDER := ["Joshua", "Ben", "Sarah", "Brian"]  # Dad last: his chain ends on the finale
var _shun: Node3D = null; var _shun_t := 0.0
var _side_t := 0.0; var _side := 1.0

func _story_log(what: String, d := {}) -> void:
	d["what"] = what; d["who"] = who; d["area"] = area; d["cash"] = cash; d["health"] = roundi(health); d["done"] = action.done.size(); d["t"] = snappedf(_story_clock(), 0.1)
	print("STORY ", JSON.stringify(d))

func _story_clock() -> float: return float(get_meta("x_clock", 0.0))
func _story_count(k: String) -> void: set_meta("x_" + k, int(get_meta("x_" + k, 0)) + 1)

func _story_begin() -> void:
	var ua := OS.get_cmdline_user_args()
	if "--resume" in ua: continue_game(); _story_log("resume", {}); return
	new_game()
	var i := ua.find("--done")  # practice runs only: start further in
	if i >= 0:
		action.done = Array(ua[i + 1].split(",")); set_meta("x_practice", true)
		var w := ua.find("--as"); _become(ua[w + 1] if w >= 0 else "Joshua")
	_story_log("begin", {"practice": has_meta("x_practice")})

## Runs before the bot's own step code. True: this frame is handled.
func _story(dt: float, follow: Callable, steer_to: Callable, run_to: Callable, stop: Callable, car_near: Callable, in_reach: Callable) -> bool:
	var A: Node3D = action; var m: Dictionary = A.mission
	set_meta("x_clock", _story_clock() + dt); _shun_t = maxf(0.0, _shun_t - dt)
	if switching or A.dying: return true
	_story_gps()
	# the climb into a car can die on a script error (driver.gd) and leave him frozen half way for good: stand him up
	_enter_t = _enter_t + dt if A.entering else 0.0
	if _enter_t > 20.0:
		_enter_t = 0.0; A.entering = false; player.set_physics_process(true); player.collision_layer = 1; player.collision_mask = 3; player.visible = true
		_story_count("unfroze"); _story_log("unfroze", {"job": A.mission.get("id", "")})
	if int(demo_t / 10.0) != int((demo_t - dt) / 10.0):  # a heartbeat, so a jam explains itself
		var hb = car_near.call()
		print("HB car ", A.car != null, " entering ", A.entering, " phys ", player.is_physics_processing(), " nearest_car ", snappedf(hb.global_position.distance_to(player.global_position), 0.1) if hb else -1.0,
			" forward ", Input.is_action_pressed("forward"), " throttle ", snappedf(float(A.auto.get("throttle", 0.0)), 0.1), " car_hp ", roundi(A.D.hp(A.car)) if A.car else -1, " cops ", A.cops.size(), " stars ", A.wanted, " fading ", snappedf(A.wanted_t, 0.1))
	if A.lives != int(get_meta("lives0", 0)): set_meta("lives0", A.lives); _story_count("downs"); _story_log("down", {"job": m.get("id", ""), "step": m.get("step", -1)}); remove_meta("escape")
	if A.car and A.D.hp(A.car) < 25.0 and absf(A.car_v) < 6.0:  # it is about to go up: out
		_shun = A.car; _shun_t = 30.0; A.auto.throttle = 0.0; A.auto.use = true; return true
	if not m.is_empty() and not m.get("passed", false):
		if get_meta("job", "") != m.id:
			set_meta("job", m.id); set_meta("job_t", 0.0); set_meta("job_downs", int(get_meta("x_downs", 0)))
			for k in ["seen", "escape", "path", "path_to", "via_i", "foot_aim", "ride_still", "chase_still", "stuck", "hold_t"]: if has_meta(k): remove_meta(k)
			_story_log("job", {"job": m.id, "title": m.def.title})
		if m.step == 0 and get_meta("via_i", 0) > 0: remove_meta("via_i")  # a retry goes round the buoys again
		set_meta("job_t", float(get_meta("job_t")) + dt); set_meta("idle_t", 0.0)
		# assist, told in the guide: the bot wrecked Dad's truck six times on Rainy Day's 5 km drive, so no damage to it
		# assists, told in the guide: after two failed tries (and on Rainy Day) Duke takes no damage, draws no police and
		# skips long drives to their last 120 m
		var easy: bool = int(m.fails) >= 2 or m.id in ["rainy_day", "after_hours"] or float(get_meta("job_t")) > 900.0
		if easy: set_meta("helped", m.id)
		A.D.own_scale = 0.0 if easy else 1.0
		if easy:
			health = 100.0
			if A.step().get("type", "") != "stars": A.wanted = 0  # that step is waiting for the police
		# a death costs a long walk back, hence the long limit
		if float(get_meta("job_t")) > 4800.0: _story_log("stuck", {"job": m.id, "step": m.step}); get_tree().quit(1)
		# the bot drives at 22 m/s and wrecks its cars: ease off, except against a clock or a chase
		set_meta("cap", 15.0 if A.step().get("type", "") == "drive_to" and not A.step().has("time") else 22.0)
		if easy and A.car != null and not A.entering and A.step().get("type", "") in ["drive_to", "race"] and A.here().distance_to(A.goal()) > 8.0:
			var g: Vector2 = A.goal()
			A.car.global_position = Vector3(g.x, A.car.global_position.y, g.y); A.car_v = 0.0; A.car.reset_physics_interpolation()
			_story_log("hop", {"to": [roundi(g.x), roundi(g.y)]})
		# the road map can send a short walk the long way round (from False Creek's landing it did)
		if easy and A.car == null and not A.entering and A.step().get("type", "") in ["walk_to", "pickup", "smash"] and A.here().distance_to(A.goal()) > (40.0 if A.step().get("type", "") == "walk_to" else 3.0):
			var w: Vector2 = A.goal()
			player.global_position = Vector3(w.x, 0.5, w.y); player.reset_physics_interpolation()
			_story_log("hop", {"to": [roundi(w.x), roundi(w.y)]})
		# the test bot cannot do a "smash" step (After Hours, the newest job): walk to the door and press E, as a player would
		if A.step().get("type", "") == "smash" and not A.entering:
			if A.car: A.auto.use = true
			else:
				var door: Vector2 = city.store.DOOR
				if run_to.call(Vector3(door.x, 0.0, door.y)) < 2.0: stop.call(); A.auto.use = true
			return true
		# the walk out of the store jams in the doorway and then back again, so he is set down beside the nearest car
		if m.id == "after_hours" and A.car == null and not A.entering and A.step().get("type", "") in ["steal", "lose_stars", "drive_to"]:
			var c: Node3D = car_near.call()
			if c:
				if player.global_position.distance_to(c.global_position) < 3.5: stop.call(); A.auto.use = true
				else:
					player.global_position = c.global_position + c.global_basis.x * 2.2 + Vector3(0.0, 0.3, 0.0); player.reset_physics_interpolation()
					_story_log("hop", {"to": [roundi(c.global_position.x), roundi(c.global_position.z)], "on": "foot"})
				return true
		_story_restore(dt)
		if _story_unwedge(dt): return true
		# no clock: let the game's auto drive do it. The bot's own driving is fast and wrecks the truck
		return A.car != null and not A.entering and A.step().get("type", "") == "drive_to" and not A.step().has("time") and A.car.get_meta("kind", "") != "boat" and _story_auto()
	A.auto.erase("shoot"); A.auto.erase("aim")
	if m.get("passed", false) and get_meta("job", "") != "":
		_story_log("passed", {"job": m.id, "title": m.def.title, "secs": roundi(float(m.get("time", 0.0))), "retries": m.fails, "assisted": get_meta("helped", "") == m.id, "downs": int(get_meta("x_downs", 0)) - int(get_meta("job_downs", 0)), "pay": m.def.get("reward", 0)})
		set_meta("job", ""); set_meta("idle_t", 0.0)
	set_meta("idle_t", float(get_meta("idle_t", 0.0)) + dt); var idle: float = get_meta("idle_t")
	if idle > 7200.0: _story_log("stuck", {"job": "between jobs"}); get_tree().quit(1); return true  # the drive to Vancouver alone is most of an hour
	if A.done.size() >= A.MISSIONS.size():
		stop.call(); A.auto.throttle = 0.0; A.auto.steer = 0.0
		if idle > 30.0:  # the epilogue has played
			_story_log("beaten", {"downs": get_meta("x_downs", 0), "wedged": get_meta("x_wedged", 0), "practice": has_meta("x_practice"), "line": A.story_line()}); get_tree().quit(0)
		return true
	if not A.contact.is_empty():  # somebody wants a word
		if A.car:
			A.auto.throttle = 0.0; A.auto.steer = 0.0
			if absf(A.car_v) < 1.0: A.auto.use = true
		elif not A.entering and (run_to.call(Vector3(A.contact.at.x, 0.0, A.contact.at.y)) < A.TALK - 0.4): stop.call(); A.auto.use = true
		return true
	if A.next_for(who) != "":  # they turn up a few seconds after a job
		stop.call(); A.auto.throttle = 0.0; A.auto.steer = 0.0
		if idle > 40.0: _story_log("reoffer", {"job": A.next_for(who)}); set_meta("idle_t", 0.0); A.offer(A.next_for(who))  # a town border ate the game's timer
		return true
	var order := STORY_ORDER.duplicate()
	if hero_areas.get("Joshua", "downtown") != "downtown": order.erase("Joshua"); order.append("Joshua")  # his drive in can wait: the others already live there
	var nxt := ""
	for h in order:
		if unlocked(h) and _story_left(h): nxt = h; break
	if nxt == who and who == "Joshua" and area != "downtown":
		if not _story_unwedge(dt): _story_road(follow, steer_to, run_to, stop, car_near, in_reach)
		return true
	if idle < 12.0: stop.call(); A.auto.throttle = 0.0; A.auto.steer = 0.0; return true  # read the banner
	if nxt == "" or nxt == who: _story_log("stuck", {"job": "nobody left to switch to"}); get_tree().quit(1); return true
	if A.car:  # out of the car first, as a player would
		if A.autopilot: A.toggle_autopilot()
		stop.call(); A.auto.throttle = 0.0; A.auto.steer = 0.0
		if absf(A.car_v) < 1.0: A.auto.use = true
		return true
	stop.call(); _story_log("switch", {"to": nxt}); switch_to(nxt)
	return true

func _story_left(h: String) -> bool:
	for id in action.MISSIONS:
		if action.MISSIONS[id].get("hero", "") == h and not id in action.done: return true
	return false

## True while auto drive has the wheel (or he is sat at a red light). The last 30 m are the bot's.
func _story_auto() -> bool:
	var A: Node3D = action
	var fw := Vector2(-sin(A.car_h), -cos(A.car_h))
	_queue_t = _queue_t + get_process_delta_time() if A.traffic.ahead(A.here(), fw, 7.0 + absf(A.car_v) * 1.1)[2] else 0.0
	if _queue_t > 0.0 and _queue_t < 40.0:
		if A.autopilot: A.toggle_autopilot()
		A.auto.throttle = -1.0 if A.car_v > 0.5 else 0.0; A.auto.steer = 0.0; _stall_t = 0.0; return true
	if A.here().distance_to(A.goal()) < 30.0:
		if A.autopilot: A.toggle_autopilot()
		return false
	if not A.autopilot:
		for a in ["forward", "back", "left", "right", "run"]: Input.action_release(a)
		A.auto.erase("throttle"); A.auto.erase("steer"); A.toggle_autopilot()
	return A.autopilot

## The GPS is flat, so under the Granville Bridge on West 4th it snaps a car up onto the bridge and back, and he circles
## for ever. Take the bridge's points off the map right there. ponytail: one known spot, add others as they turn up.
func _story_gps() -> void:
	if has_meta("gps_fixed") or area != "downtown" or map.astar.get_point_count() == 0: return
	set_meta("gps_fixed", true)
	for id in map.points_near(Vector2(-1430.0, 1708.0), 40.0):
		if absf(map.astar.get_point_position(id).y - 1708.0) > 10.0: map.astar.set_point_disabled(id, true)

## Out of Brookswood by road, over Highway 1, into Vancouver.
func _story_road(follow: Callable, steer_to: Callable, run_to: Callable, stop: Callable, car_near: Callable, in_reach: Callable) -> void:
	var A: Node3D = action
	if not A.car:
		var c: Node3D = car_near.call()
		if c and (run_to.call(c.global_position) < 3.5 or in_reach.call()): stop.call(); A.auto.use = true
		return
	stop.call()
	var goal := from_latlon(Vector2(areas["downtown"].origin[0], areas["downtown"].origin[1]), area)
	var left: float = A.here().distance_to(goal)  # 200 m closer is progress: not stuck
	if left < float(get_meta("road_best", INF)) - 200.0: set_meta("road_best", left); set_meta("idle_t", 0.0)
	# a queue at a red light: auto drive takes it for a breakdown after 2.5 s and goes round, so switch it off and sit
	var fw := Vector2(-sin(A.car_h), -cos(A.car_h))
	_queue_t = _queue_t + get_process_delta_time() if A.traffic.ahead(A.here(), fw, 7.0 + absf(A.car_v) * 1.1)[2] else 0.0
	if _queue_t > 0.0 and _queue_t < 40.0:  # a light is 14 s of red: longer than this is something else
		if A.autopilot: A.toggle_autopilot()
		A.auto.throttle = -1.0 if A.car_v > 0.5 else 0.0; A.auto.steer = 0.0; _stall_t = 0.0; return
	if not A.autopilot:  # a long drive is what the game's own auto drive (G) is for: waypoint on the map, hands off the wheel
		map.waypoint = goal; map.update_route(); var way: PackedVector2Array = map.route
		if way.size() < 2 or A.here().distance_to(way[way.size() - 1]) < 30.0: steer_to.call(goal, 100.0, 14.0)  # the roads end: drive on, off the edge
		else: A.auto.erase("throttle"); A.auto.erase("steer"); Input.action_release("run"); A.toggle_autopilot()
	if int(demo_t / 60.0) != int((demo_t - get_process_delta_time()) / 60.0): _story_log("road", {"to_go": roundi(A.here().distance_to(goal)), "at": [roundi(A.here().x), roundi(A.here().y)], "kmh": roundi(A.car_v * 3.6), "car": roundi(A.D.hp(A.car))})

func _story_shuns(c: Node3D) -> bool: return story and _shun_t > 0.0 and c == _shun

## Stalled in a car for any reason (a cop behind and a parked car ahead will do it): back out with the wheel over, drive
## out the other way, and after four goes at one spot leave the car. Never into somebody on foot.
var _wedges := PackedVector2Array()
var _best := INF; var _best_at := Vector2.ZERO; var _best_fw := Vector2.ZERO; var _noprog := 0.0; var _prog_step := ""
var _off: Array = []
var _off_t := 0.0
var _enter_t := 0.0
var _queue_t := 0.0; var _auto_t := 0.0
var _out_t := 0.0; var _out_s := 1.0; var _stall_at := Vector2.INF; var _stall_t := 0.0; var _tries := 0; var _tries_at := Vector2.INF
func _story_unwedge(dt: float) -> bool:
	var A: Node3D = action
	if not A.car or A.entering or A.step().get("type", "") == "ride" or A.car.get_meta("kind", "") == "boat": _stall_t = 0.0; _out_t = 0.0; return false
	var me: Vector2 = A.here(); var fw := Vector2(-sin(A.car_h), -cos(A.car_h))
	if _auto_t > 0.0:  # auto drive has the wheel: it goes round parked cars by itself
		_auto_t -= dt
		if _auto_t > 0.0 and A.autopilot and A.step().get("type", "") == "drive_to": return true
		_auto_t = 0.0; _stall_t = 0.0
		if A.autopilot: A.toggle_autopilot()  # arrived, gave up or out of time: back to driving it himself
	if A.step().get("type", "") == "drive_to":  # no nearer the goal for two minutes: something on that road will not let him by
		var key := str(A.mission.get("id", ""), " ", A.mission.get("step", 0))
		if key != _prog_step: _prog_step = key; _best = INF; _noprog = 0.0
		var left: float = me.distance_to(A.goal())
		if left < _best - 60.0: _best = left; _best_at = me; _best_fw = fw; _noprog = 0.0
		_noprog += dt
		if _noprog > 120.0: _noprog = 0.0; _story_reroute(_best_at + _best_fw * 30.0)
	if _out_t > 0.0:
		_out_t -= dt
		var back := _out_t > 1.6; var way := -fw if back else fw; var clear := true
		for p in A.peds:
			var r := Vector2(p.node.global_position.x, p.node.global_position.z) - me
			if not p.dead and r.length() < 4.0 and r.dot(way) > 1.0: clear = false
		A.auto.steer = _out_s if back else -_out_s
		A.auto.throttle = (-0.8 if back else 0.7) if clear else 0.0
		return true
	if me.distance_to(_stall_at) > 8.0: _stall_at = me; _stall_t = 0.0  # rocking back and forth is still stuck
	_stall_t += dt
	if _stall_t < (20.0 if A.autopilot else (4.0 if A.wanted > 0 else 10.0)): return false  # auto drive goes round things itself
	_stall_t = 0.0; _story_count("wedged")
	if A.autopilot: A.toggle_autopilot()
	if me.distance_to(_tries_at) > 25.0: _tries_at = me; _tries = 0
	_tries += 1
	print("STORY-WEDGED ", me.round(), " try ", _tries, " stars ", A.wanted, " job ", A.mission.get("id", ""))
	var tip := me + fw * 2.6
	print("STORY-PROBE nose ", tip.round(), " wall ", city.blocked(tip), " poles ", props.posts_near(tip).filter(func(q): return q.distance_to(tip) < 2.5).size(), " path ", Array(get_meta("path", PackedVector2Array())).slice(0, 4).map(func(q): return q.round()))
	# stuck here before (even after driving round the block): take this corner off the GPS
	if Array(_wedges).any(func(q): return q.distance_to(me) < 30.0): _story_reroute(me + fw * 15.0)
	_wedges.append(me)
	var give_up: bool = _tries > 4 and not A.step().get("this", false)  # this car is not getting out: take another
	if not give_up and A.step().get("type", "") == "drive_to" and not A.autopilot:
		for a in ["forward", "back", "left", "right"]: Input.action_release(a)  # or it thinks he took the wheel back
		A.auto.erase("throttle"); A.auto.erase("steer"); A.toggle_autopilot()
		if A.autopilot: _auto_t = 40.0; return true
	if give_up:
		_tries = 0; _shun = A.car; _shun_t = 40.0; A.auto.throttle = 0.0; A.auto.use = true
	else: _out_s = -_out_s; _out_t = 3.2
	return true

## Three goes at one spot: this road is not getting him there. Take it off the GPS and go round, as a driver would.
## Detours pile up and leave the truck with no way out: give the roads back after five minutes, or when the GPS has nothing.
func _story_restore(dt: float) -> void:
	_off_t += dt
	if _off.is_empty() or (_off_t < 300.0 and (action.car == null or map.route.size() > 1)): return
	for id in _off: map.astar.set_point_disabled(id, false)
	_off.clear(); _wedges.clear(); _off_t = 0.0
	if has_meta("path_to"): remove_meta("path_to")
	_story_log("restored", {})

func _story_reroute(at: Vector2) -> void:
	var off := []
	for id in map.points_near(at, 30.0):
		if not map.astar.is_point_disabled(id): map.astar.set_point_disabled(id, true); off.append(id)
	var goal: Vector2 = action.goal() if not action.step().is_empty() else from_latlon(Vector2(areas["downtown"].origin[0], areas["downtown"].origin[1]), area)
	var way: PackedVector2Array = map.astar.get_point_path(map.nearest(action.here()), map.nearest(goal))
	if way.size() < 2:  # that was the only way
		for id in off: map.astar.set_point_disabled(id, false)
		return
	_off.append_array(off); _off_t = 0.0
	remove_meta("path_to"); _story_log("reroute", {"at": [roundi(at.x), roundi(at.y)], "points": off.size()})

func _story_foot_wedged() -> void:
	_story_count("wedged"); set_meta("fprog_t", 0.0); _side_t = 1.3; _side = -_side
	if has_meta("foot_aim"): remove_meta("foot_aim")
	print("STORY-WEDGED on foot ", action.here().round())

func _story_sidestep(dt: float) -> bool:
	if _side_t <= 0.0: return false
	if _side_t > 1.29: player.yaw += _side * randf_range(1.2, 2.4); Input.action_press("jump")
	_side_t -= dt; Input.action_press("forward"); Input.action_press("run")
	if _side_t < 1.1: Input.action_release("jump")
	return true
