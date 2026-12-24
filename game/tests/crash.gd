extends "res://tests/arrive.gd"
## Crashes at walking, town and full speed against posts, trees, walls, other cars; bikes; rain. --script=crash --part=chennai
var V: Vehicle
func _ready() -> void:
	main = get_parent(); await secs(0.5); Settings.v.npcs = 0; Settings.v.traffic = 0; main.new_game("chennai"); while main.state != 2: await get_tree().process_frame
	P = main.player; await secs(1.0); var W: Wreck = main.wreck
	var part := "a"; for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): part = q.get_slice("=", 1)
	for kind in ({"a": ["lamp", "pole"], "b": ["palm", "neem"]}.get(part, []) as Array):
		for v in ([4.0, 9.0, 22.0] if kind == "lamp" else [6.0, 20.0]):
			var f := _find(kind); if f.is_empty(): print("  (no ", kind, " here)"); break
			var r := await ram(f[0], "car", v, f[1]); if r.is_empty(): check(false, "%s at %.0f: never touched" % [kind, v]); continue
			var q := W.find(f[0])
			if kind == "lamp" and v > 15: check(r.broke and W._live.size() > 0 and q.is_empty(), "lamp post at %.0f m/s: it falls" % v, r); check(V.speed > 8.0, "   and the car goes on, slower", V.speed); var b = W._live.filter(func(x): return is_instance_valid(x) and x.mass > 50).back(); await secs(3.0); check(is_instance_valid(b) and absf(b.global_basis.y.y) < 0.35, "   and lies on the ground", b.global_basis.y.y)
			elif kind == "lamp": check(not r.broke and (v < 6 or Wreck.stats.get("bent", 0) > 0), "lamp post at %.0f m/s: %s" % [v, "holds" if v < 6 else "bends"], r)
			else: check(not r.broke, "%s at %.0f m/s holds" % [kind, v], r); check(r.back < 2.5, "   the car does not fly back", r.back)
			if kind == "palm" and v > 15: check(Wreck.stats.get("coconut", 0) > 0, "   coconuts fall", Wreck.stats.get("coconut", 0))
	for v: float in ([3.0, 10.0, 24.0] if part == "b" else []):
		var w := _wall_spot(); if w.is_empty(): check(false, "no wall found"); break
		var c0 := W._cracks.size(); var r := await ram(w[0], "car", v, w[1]); if r.is_empty(): check(false, "wall at %.0f: never touched" % v); continue
		check(r.back < 2.5, "wall at %.0f m/s: stops, thrown back at %.1f m/s" % [v, r.back]); check((W._cracks.size() > c0) == (v > 4), "   %s" % ("a crack stays" if v > 4 else "no crack"), W._cracks.size() - c0)
	if part in ["a", "b"] and part != "a": fin(); return
	if part == "a": await keeps(); fin(); return
	# two cars
	for q in [["car", "bus"], ["bus", "hatch"], ["car", "car"]]:
		var r2 := await two(q[0], q[1], 14.0); print("        ", q, " ", r2); check(r2.size() > 0 and r2.back < 3.0, "%s into a standing %s: no flying back" % q, r2)
		if q[0] == "bus" and r2.size() > 0: check(r2.other > 8.0 and r2.own > 8.0, "   the heavy one pushes the light one along", r2)
		if q[1] == "bus" and r2.size() > 0: check(r2.other < 3.0, "   the bus hardly moves", r2)
	# bike
	var w2 := _wall_spot(); var a := P.global_position; await ram(w2[0], "bike", 13.0, w2[1]); check(P.vehicle == null and P.rig.rag != null, "the rider comes off the bike at 13 m/s"); await secs(5.0)
	# braking, dry and wet
	var dry := await brake_(); Weather.rain = 1.0; var wet := await brake_(); Weather.rain = 0.0; check(dry > 5.0 and wet > dry * 1.2, "rain makes the way to stop longer", "%.1f m dry, %.1f m wet" % [dry, wet])
	fin()
func fin() -> void:
	print("ARRIVE crash: %d passed, %d failed  %s" % [good, bad_, Wreck.stats]); get_tree().quit()
func keeps() -> void:
	var W: Wreck = main.wreck
	# it stays broken after leaving and coming back, and in the save
	var L: Array = GameState.more.broken.chennai; check(L.any(func(q): return q[0] == "lamp" and q[4] == 0.0), "the broken post is remembered", L.size()); var l: Array = L.filter(func(q): return q[0] == "lamp" and q[4] == 0.0)[0]; var at := Vector3(l[1], World.P.height(l[1], l[2]), l[2])
	main.world._drop(World.P.chunk_of(at)); main.world.focus = P; P.teleport(at + Vector3(4, 0.5, 0)); await secs(4.0); check(main.world.ready_at(at) and W.find(at).is_empty(), "street built again: the post is still gone"); GameState.day += 3; main.world._drop(World.P.chunk_of(at)); await secs(4.0); check(not W.find(at).is_empty(), "three days later it has been repaired")
var _used := []
func _find(kind: String) -> Array:      # [where it stands, direction with a free run-up]
	var sp := P.get_world_3d().direct_space_state
	for k in main.world.chunks:
		var n: Node3D = main.world.chunks[k]
		for m in n.get_children():
			if not m is MultiMeshInstance3D or m.get_meta("tree", "") != kind or not m.has_meta("at"): continue
			for q in m.get_meta("at"):
				if q.y < -500: continue
				var p: Vector3 = n.position + q; if _used.has(p): continue
				for i in 16:
					var d := Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)); var ok := true
					for x: float in [-1.0, 0.0, 1.0]:
						var s := d.cross(Vector3.UP) * x; for h: float in [0.5, 1.2]:
							var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p - d * 13.0 + s + Vector3.UP * h, p - d * 0.7 + s + Vector3.UP * h, 1 | 8 | 16)); if not r.is_empty(): ok = false
					if ok: _used.append(p); return [p, d]
	return []
func _wall_spot() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = 3 + _used.size(); var sp := P.get_world_3d().direct_space_state; var g := P.global_position
	for i in 4000:
		var e := r.randi() % World.P.elen.size(); var a := World.P.along(e, World.P.elen[e] * r.randf()); var o: Vector3 = a[0]; if o.distance_to(g) > 220 or not main.world.ready_at(o): continue
		o.y = World.P.height(o.x, o.z) + 0.6; var an := r.randf() * TAU; var d := Vector3(cos(an), 0, sin(an)); var ok := true; var hit := Vector3.INF
		for x: float in [-1.0, 0.0, 1.0]:
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + d.cross(Vector3.UP) * x, o + d.cross(Vector3.UP) * x + d * 40.0, 1 | 8 | 16)); if h.is_empty() or h.position.distance_to(o) < 13 or h.normal.dot(-d) < 0.94 or not h.collider.get_parent().has_meta("body") or Nav.at(World.P, h.position + d * 0.5) < 0: ok = false; break
			if x == 0: hit = h.position
		if ok: _used.append(hit); hit.y -= 0.6; return [hit, d]
	return []
func ride(at: Vector3, kind: String, d: Vector3) -> void:
	GameState.health = 100; P._hurt = 0; if P.vehicle: P.leave_vehicle()
	if V and is_instance_valid(V): main.vehicles.erase(V); V.queue_free()
	main.world.focus = P; at.y = gy(at); V = Vehicle.make(kind, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), at)); main.add_child(V); V.process_mode = Node.PROCESS_MODE_PAUSABLE; P.teleport(at + Vector3.UP, 0); P.enter_vehicle(V); await get_tree().physics_frame
func ram(p: Vector3, kind: String, v: float, d: Vector3) -> Dictionary:
	await ride(p - d * 11.0, kind, d); V.last_hit = {}
	for i in 60 * 5:
		if not V.last_hit.is_empty() or P.vehicle != V: break
		V.speed = v; await get_tree().physics_frame
	GameState.health = 100; return V.last_hit
func two(a: String, b: String, v: float) -> Dictionary:
	var road := _road(); await ride(road[0], a, road[1]); var q: Vector3 = road[0] + road[1] * 16.0; q.y = gy(q); var o := Vehicle.make(b, Transform3D(Basis(Vector3.UP, atan2(road[1].x, road[1].z)), q)); main.add_child(o); await get_tree().physics_frame; V.last_hit = {}; var h := {}
	for i in 60 * 4:
		if not V.last_hit.is_empty(): h = V.last_hit.duplicate(); h["other"] = (Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)) * o.speed + o.push).length(); h["own"] = V.speed; break
		V.speed = v; await get_tree().physics_frame
	o.queue_free(); GameState.health = 100; return h
func _road() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = 11; var sp := P.get_world_3d().direct_space_state
	for i in 4000:
		var e := r.randi() % World.P.elen.size(); if World.P.elen[e] < 60 or World.P.ewidth(e) < 7: continue
		var a := World.P.along(e, 10.0); var b := World.P.along(e, 50.0); if a[0].distance_to(P.global_position) > 260 or not main.world.ready_at(a[0]) or a[1].dot(b[1]) < 0.999: continue
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(a[0] + Vector3.UP * 0.9, b[0] + Vector3.UP * 0.9, 25)).is_empty(): return [a[0], a[1]]
	return [P.global_position, Vector3.FORWARD]
func brake_() -> float:
	var road := _road(); await ride(road[0], "car", road[1]); V.speed = 17.0; await get_tree().physics_frame; V.speed = 17.0; var a := V.global_position; GameInput.virtual = {"back": 1.0}
	for i in 400: await get_tree().physics_frame; if V.speed <= 0.1: break
	GameInput.virtual = {}; return V.global_position.distance_to(a)
func gy(p: Vector3) -> float: var h := World.ground(p); var g := World.surface(Vector3(p.x, h, p.z), 1.5, 4.0); return (g if g != INF else h) + 0.05
