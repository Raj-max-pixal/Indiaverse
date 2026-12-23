class_name Playtester extends Node
## The test robot. It plays the game by itself: travels to places, drives, rides, crosses bridges, walks up to doors and goes in,
## and watches every vehicle and person on the way. Each fault is written down with its place, position and measurements.
## It works by rules, needs no internet and sends nothing anywhere. The report is a file: user://robot/report.txt and .json
signal said(text: String)
signal done()
const DIR := "user://robot/"
const FLOAT := 0.55                  # metres of air under the wheels that count as flying
var main: Node
var P: Player
var busy := false
var stop_now := false
var quick := false                   # only this place
var places: Array = []
var bugs: Array = []                 # [{place, kind, what, x, y, z, lat, lon, n, fixed}]
var facts := {}                      # what was really tried, so that "no bugs" means something
var line := ""
var _air := {}                       # vehicle -> seconds in the air
var _was := {}
var _rng := RandomNumberGenerator.new()
var _watch := false
var _saved := {}

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; _rng.seed = 7
func say(t: String) -> void: line = t; said.emit(t)
func count(k: String, n := 1) -> void: facts[k] = facts.get(k, 0) + n
func bug(kind: String, what: String, p: Vector3, fixed := "") -> void:
	for b in bugs: if b.place == World.P.id and b.kind == kind and Vector3(b.x, b.y, b.z).distance_to(p) < 25: b.n += 1; return
	var ll := World.P.latlon(p); bugs.append({"place": World.P.id, "kind": kind, "what": what, "x": snappedf(p.x, 0.1), "y": snappedf(p.y, 0.1), "z": snappedf(p.z, 0.1), "lat": snappedf(ll.x, 0.00001), "lon": snappedf(ll.y, 0.00001), "near": World.place_name(p), "n": 1, "fixed": fixed}); say("Found: %s, %s" % [kind, what])

# --- eyes ------------------------------------------------------------------------
## Height of whatever holds p up: street, bridge deck or platform. INF where the street is not loaded.
func support(p: Vector3) -> float:
	if not main.world.ready_at(p): return INF
	var r: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p - Vector3.UP * 60.0, 1)); return r.position.y if r else World.ground(p)
func _physics_process(dt: float) -> void:
	if not _watch or main.state != 2: return
	var all: Array = []; all.append_array(main.traffic.cars); for v in main.vehicles: if is_instance_valid(v) and not v is Boat and not v is Aeroplane: all.append(v)
	for r in main.race.racers: all.append(r)
	for c in all:
		if c.global_position.distance_to(P.global_position) > 170: _air.erase(c); _was.erase(c); continue
		var y := support(c.global_position); if y == INF: continue
		var gap: float = c.global_position.y - y; var who := "%s%s" % ["your " if c is Vehicle else "", Vehicle.SPECS[c.kind].name]; count("vehicle checks")
		if gap > FLOAT: _air[c] = _air.get(c, 0.0) + dt
		else: _air.erase(c)
		if _air.get(c, 0.0) > 0.3: bug("flying vehicle", "%s %.1f m above the road%s" % [who, gap, _on(c)], c.global_position); _air[c] = -3.0
		if gap < -0.7: bug("sunk vehicle", "%s %.1f m under the road%s" % [who, -gap, _on(c)], c.global_position)
		if _was.has(c) and absf(c.speed) > 0.5: var d: Vector3 = c.global_position - _was[c]; if absf(d.y) > 0.45 and Vector2(d.x, d.z).length() < 3: bug("vehicle jumps", "%s moves %.1f m up or down at once%s" % [who, d.y, _on(c)], c.global_position)
		_was[c] = c.global_position
	for n in main.traffic.people:
		if n.state in ["down", "board"] or n.global_position.distance_to(P.global_position) > 60: continue
		var y := support(n.global_position); if y == INF: continue
		count("people checks"); var gap: float = n.global_position.y - y; if gap > 1.0 or gap < -0.8: _was[n] = _was.get(n, 0.0) + dt if _was.get(n) is float else dt; if _was[n] > 0.5: bug("floating person", "%.1f m off the ground, %s" % [gap, n.state + "/" + n.action], n.global_position); _was[n] = -9.0
	if P.global_position.y < World.ground(P.global_position) - 2 and not main.life.room: bug("fell through", "the player is under the ground", P.global_position)
func _on(c: Node) -> String: return "" if not c is TrafficCar else (" (street %d%s)" % [c.e, ", bridge" if World.P.ebridge(c.e) else ""])

# --- hands ------------------------------------------------------------------------
func secs(t: float) -> void: for i in int(t * 60): if not stop_now: await get_tree().physics_frame
func at(p: Vector3, yaw := 0.0) -> void:
	if P.vehicle: P.leave_vehicle()
	P.teleport(p, yaw); main.traffic.fresh = 1.5; var t := Time.get_ticks_msec(); while (not main.world.ready_at(p) or main.world.pending() > 0) and Time.get_ticks_msec() - t < 20000: await get_tree().process_frame
	P.teleport(p, yaw); _was.clear(); _air.clear(); await secs(0.4)
func street(e: int, s: float, d := 1) -> Transform3D:
	var a := World.P.along(e, s, d); var w := World.P.ewidth(e); var q: Vector3 = a[0] + Vector3.UP.cross(a[1]).normalized() * (0.0 if World.P.eoneway(e) or w < 5 else w * 0.22); q.y = a[0].y if World.P.ebridge(e) else World.ground(q); return Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), q + Vector3.UP * 0.1)
## Drives along points until the time is up. Returns the metres driven.
func drive(k: String, xf: Transform3D, pts: PackedVector3Array, t: float, top := 14.0) -> float:
	await at(xf.origin + Vector3.UP * 0.2, xf.basis.get_euler().y); for c in main.traffic.cars.duplicate(): if c.global_position.distance_to(xf.origin) < 12: main.traffic.cars.erase(c); c.queue_free()
	var v := Vehicle.make(k, xf, Color(0.9, 0.3, 0.05)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); P.cam.yaw = v.rotation.y + PI; P.cam.snap(); var i := 0; var went := 0.0; var still := 0.0; var old := v.global_position; var back := 0.0; var tries := 0; var n := int(t * 60)
	while n > 0 and i < pts.size() and not stop_now and P.vehicle == v:
		n -= 1; var p := v.global_position; while i < pts.size() - 1 and Vector2(pts[i].x - p.x, pts[i].z - p.z).length() < 5.0 + absf(v.speed) * 0.25: i += 1
		var to := pts[i] - p; to.y = 0; if i == pts.size() - 1 and to.length() < 5: break
		var e := angle_difference(v.rotation.y, atan2(to.x, to.z)); var want := top if absf(e) < 0.25 else (6.0 if absf(e) < 0.8 else 3.0); want = minf(want, maxf(2.0, main.traffic.gap_ahead(v, Vector3(sin(v.rotation.y), 0, cos(v.rotation.y))) * 1.2)); back -= 1 / 60.0
		if back > 0: GameInput.virtual = {"back": 1.0, "left" if e < 0 else "right": 0.8}
		else: GameInput.virtual = {"left": clampf(e * 2.5, 0, 1), "right": clampf(-e * 2.5, 0, 1), "forward": 1.0 if v.speed < want else 0.0, "back": 1.0 if v.speed > want + 2 else 0.0}
		await get_tree().physics_frame; var m := v.global_position.distance_to(old); went += m; old = v.global_position; still = still + 1 / 60.0 if m < 0.012 else 0.0
		if still > 3.0:
			still = 0; tries += 1; back = 1.4; if tries == 3: bug("blocked street", "%s cannot get through (street %d): %s" % [Vehicle.SPECS[k].name, World.P.nearest(p, 9, 1)[0], _what(v)], p); break
	GameInput.virtual = {}; count("metres driven", int(went)); if P.vehicle: P.leave_vehicle()
	main.vehicles.erase(v); if is_instance_valid(v): v.queue_free()
	await secs(0.1); return went

## What a vehicle is pressed against.
func _what(v: Vehicle) -> String:
	var o := PackedStringArray(); for i in v.get_slide_collision_count(): var c := v.get_slide_collision(i); var g: Object = c.get_collider(); var n: String = "nothing" if not g else (Vehicle.SPECS[g.kind].name if "kind" in g and Vehicle.SPECS.has(g.kind) else ("person" if g is Npc else "%s layer %d" % [g.name, g.collision_layer if "collision_layer" in g else 0])); var d := c.get_position() - v.global_position; o.append("%s at %.1f ahead, %.1f up" % [n, d.dot(Vector3(sin(v.rotation.y), 0, cos(v.rotation.y))), d.y])
	return "; ".join(o) if o.size() > 0 else "nothing touched"

# --- the plan -----------------------------------------------------------------------
func start(ids: Array) -> void:
	if busy: stop_now = true; return
	busy = true; stop_now = false; places = ids; bugs.clear(); facts = {}; P = main.player; DirAccess.make_dir_recursive_absolute(DIR); var t0 := Time.get_ticks_msec(); _saved = {"coins": GameState.coins, "health": GameState.health, "place": GameState.place, "position": GameState.position}
	for id in ids:
		if stop_now: break
		await _place(id)
	_watch = false; GameInput.virtual = {}; GameState.coins = _saved.coins; GameState.health = 100; facts["seconds"] = (Time.get_ticks_msec() - t0) / 1000; _write(); busy = false; say("Finished: %d place%s, %d problem%s. Report saved." % [facts.get("places", 0), "" if facts.get("places", 0) == 1 else "s", bugs.size(), "" if bugs.size() == 1 else "s"]); done.emit()
func _place(id: String) -> void:
	say("Going to %s" % Place.index()[id].name); var t := Time.get_ticks_msec()
	if World.P.id != id or main.state != 2:
		main.travel(id); await get_tree().process_frame
		while main.state != 2 or World.P.id != id:
			await get_tree().process_frame; if Time.get_ticks_msec() - t > 90000: bug("does not open", "%s took longer than 90 s" % id, Vector3.ZERO); return
	count("places"); GameState.health = 100; await secs(0.8); _watch = true; if not P.is_on_floor(): bug("bad start", "the player does not stand on the ground", P.global_position)
	var steps := [_streets, _bridges, _doors, _sights, _runway]
	for s in steps: if not stop_now: GameState.health = 100; GameState.energy = 1.0; GameState.hunger = 0.0; await s.call()
	_watch = false; if main.life.room: main.life.go_out()
	if P.vehicle: P.leave_vehicle()
func _streets() -> void:
	var W := World.P; var E := range(W.elen.size()).filter(func(e): return W.ecls(e) <= 6 and W.ewidth(e) >= 4.5 and W.elen[e] > 25)
	for k in ["car", "bike", "auto"]:
		if E.is_empty() or stop_now: return
		var e: int = E[_rng.randi() % E.size()]; var a := street(e, 6); var pts := PackedVector3Array(); var far := W.along(e, W.elen[e])[0] as Vector3; var cur := e; var dir := 1        # wander: at each crossing the straightest way on
		for step in 30:
			var o: int = W.ei[cur * 8 + 2]; var n: int = W.ei[cur * 8 + 3]; for i in range(0, ceili(W.elen[cur] / 8.0) + 1): pts.append(street(cur, i * 8.0, dir).origin)
			var node := W.enode(cur, 1 if dir > 0 else 0); var t: Vector3 = W.along(cur, W.elen[cur], dir)[1]; var best := -1; var bd := -0.6
			for q in W.nodes[node]: if q / 2 != cur and W.ecls(q / 2) <= 6 and W.ewidth(q / 2) >= 4.0 and not (W.eoneway(q / 2) and q % 2 == 1): var d: float = (W.along(q / 2, 0, 1 if q % 2 == 0 else -1)[1] as Vector3).dot(t) + _rng.randf() * 0.5; if d > bd: bd = d; best = q
			if best < 0: break
			cur = best / 2; dir = 1 if best % 2 == 0 else -1
		say("%s: driving the %s" % [W.head.name, Vehicle.SPECS[k].name]); await drive(k, a, pts, 16.0, 18.0); count("drives")
func _bridges() -> void:
	var W := World.P; var E := range(W.elen.size()).filter(func(e): return W.ebridge(e) and W.ecls(e) <= 8 and W.ewidth(e) >= 3.5); E.shuffle.call() if false else null
	E.sort_custom(func(a, b): return W.elen[a] > W.elen[b]); var n := 0
	for e in E:
		if n >= 4 or stop_now: return
		var o: int = W.ei[e * 8 + 2]; var c: Vector3 = W.ep[o]; if absf(c.x) > W.R - 60 or absf(c.z) > W.R - 60: continue
		n += 1; count("bridges"); say("%s: crossing a bridge, %s" % [W.head.name, W.ename(e)]); var pts := PackedVector3Array(); var lead := -1; for q in W.nodes[W.enode(e, 0)]: if q / 2 != e and W.ecls(q / 2) <= 8: lead = q
		var from := street(e, 1.0); if lead >= 0: var L: float = minf(W.elen[lead / 2], 30.0); from = street(lead / 2, L if lead % 2 == 0 else W.elen[lead / 2] - L, 1); var a0: Vector3 = W.along(e, 0)[0] - from.origin; from.basis = Basis(Vector3.UP, atan2(a0.x, a0.z)); pts.append(W.along(e, 0)[0])
		for i in range(0, ceili(W.elen[e] / 8.0) + 1): pts.append(W.along(e, i * 8.0)[0])
		for q in W.nodes[W.enode(e, 1)]: if q / 2 != e and W.ecls(q / 2) <= 8: for i in 4: pts.append(W.along(q / 2, i * 8.0, 1 if q % 2 == 0 else -1)[0]); 
		await drive("car", from, pts, 14.0, 15.0)
func _doors() -> void:
	var F: Array = main.life.facilities(); var seen := {}
	for f in F:
		if stop_now: return
		if seen.get(f.t, 0) >= 1: continue
		seen[f.t] = 1; var p := Life.front(f); say("%s: door of %s" % [World.P.head.name, Life.title(f)]); await at(p, f.yaw + PI); count("doors"); if not P.is_on_floor(): await secs(0.6)
		if not P.is_on_floor(): bug("bad door", "nothing to stand on at the door of the %s" % f.t, p); continue
		if Vector2(P.global_position.x - p.x, P.global_position.z - p.z).length() > 2.5: bug("bad door", "pushed %.1f m away from the door of the %s" % [P.global_position.distance_to(p), f.t], p)
		var c := CapsuleShape3D.new(); c.radius = 0.25; c.height = 1.5; var q := PhysicsShapeQueryParameters3D.new(); q.shape = c; q.transform.origin = P.global_position + Vector3.UP * 0.95; q.collision_mask = 16; if not main.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): bug("bad door", "a wall stands in the doorway of the %s" % f.t, p)
		main.life.go_in(f); await secs(0.5); if not main.life.room: bug("room does not open", f.t, p); continue
		if not P.is_on_floor(): bug("bad room", "no floor in the %s" % f.t, p)
		var a := P.global_position; P.cam.yaw = P.heading + PI; GameInput.virtual = {"forward": 1.0}; await secs(0.7); GameInput.virtual = {}; if P.global_position.distance_to(a) < 0.3: bug("stuck in a room", f.t, p)
		main.life.close(); main.life.go_out(); await secs(0.5); if not P.is_on_floor() and P.global_position.y > World.ground(P.global_position) + 0.6: bug("bad door", "leaving the %s ends in the air" % f.t, p)
func _sights() -> void:
	var o := []; for l in World.P.head.landmarks: o.append([l.type, Vector3(l.p[0] + l.clear + 4, 0, l.p[2])])
	for f in main.life.facilities(): if f.has("halt"): o.append(["platform " + f.n, f.halt + Vector3.UP * 0.2])
	for q in o.slice(0, 10):
		if stop_now: return
		var p: Vector3 = q[1]; if p.y == 0: p.y = maxf(World.ground(p), World.water_level()) + 0.3
		if World.P.clamp_pos(p) != p: continue
		say("%s: looking at %s" % [World.P.head.name, q[0]]); await at(p); await secs(0.5); count("sights"); if not P.is_on_floor() and P._swim < 0.1: bug("bad ground", "cannot stand near %s" % q[0], p)
		var a := P.global_position; var far := 0.0; for w in 4: P.cam.yaw = w * PI / 2; GameInput.virtual = {"forward": 1.0}; await secs(0.6); far = maxf(far, P.global_position.distance_to(a))
		GameInput.virtual = {}; if far < 0.5: bug("player stuck", "cannot walk away near %s" % q[0], p)
func _runway() -> void:
	var s := Aeroplane.strip(World.P); if s.is_empty(): return
	say("%s: rolling down the runway" % World.P.head.name); var a: Vector3 = s[0]; var d: Vector3 = s[2]; var pts := PackedVector3Array(); for i in 30: pts.append(a + d * i * 15.0); await drive("sport", Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), a + Vector3.UP * 0.1), pts, 12.0, 38.0); count("runways")

# --- the report ----------------------------------------------------------------------
func text() -> String:
	var o := PackedStringArray(["INDIAVERSE test robot, version %s, %s" % [ProjectSettings.get_setting("application/config/version"), Time.get_datetime_string_from_system(false, true)], "Renderer: %s, %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()], "Tried: " + ", ".join(facts.keys().map(func(k): return "%s %s" % [k, facts[k]])), "Problems: %d" % bugs.size(), ""])
	for b in bugs: o.append("%-18s %-20s %s  at %.1f %.1f %.1f  (%.5f, %.5f, %s)%s" % [b.place, b.kind, b.what, b.x, b.y, b.z, b.lat, b.lon, b.near, "  seen %d times" % b.n if b.n > 1 else ""])
	return "\n".join(o)
func _write() -> void:
	var f := FileAccess.open(DIR + "report.txt", FileAccess.WRITE); if f: f.store_string(text())
	f = FileAccess.open(DIR + "report.json", FileAccess.WRITE); if f: f.store_string(JSON.stringify({"facts": facts, "bugs": bugs}, " "))
