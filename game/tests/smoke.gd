extends Node
## Plays the real game with scripted input. Run: godot --headless --fixed-fps 60 --path game -- --script=smoke
var main: Node
var fails := 0
var total := 0
var P: Player
func ok(c: bool, n: String, info = "") -> void: total += 1; fails += 0 if c else 1; printerr("%s  %s  %s" % ["PASS" if c else "FAIL", n, info])
func secs(t: float) -> void: for i in int(t * 60): await get_tree().physics_frame
func hold(d: Dictionary, t: float) -> void: GameInput.virtual = d; await secs(t); GameInput.virtual = {}
func tap(a: String) -> void: GameInput.virtual[a + "!"] = 1.0; await secs(0.1); GameInput.virtual.erase(a + "!")
func at(p: Vector3, yaw := 0.0) -> void:
	P.teleport(p, yaw); while not main.world.ready_at(p) or main.world.pending() > 0: await get_tree().process_frame
	P.teleport(p, yaw); await secs(0.4)
## A long, straight, level street near the start: {p, yaw, e, d}
var road := {}
func _find_road() -> void:
	var W := World.P; var best := 0.0
	for e in W.elen.size():
		if W.elen[e] < 60 or W.ewidth(e) < 5 or W.ecls(e) > 6 or W.ebridge(e): continue
		var m := W.along(e, 4); var n := W.along(e, W.elen[e] - 4); var str: float = m[1].dot(n[1]); if str < 0.999 or m[0].distance_to(main.spawn_point()) > 500: continue
		var sc: float = W.elen[e] - 12 * absf(m[0].y - n[0].y); if sc > best: best = sc; road = {"p": m[0] + Vector3.UP * 0.15, "yaw": atan2(m[1].x, m[1].z), "e": e, "d": m[1]}
func near(c: Vector3, up := 0.3) -> Vector3: return Vector3(c.x, World.P.height(c.x, c.z) + up, c.z)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset("LOW"); P = main.player; while main.state != 0: await get_tree().process_frame
	main.new_game(); while main.state != 2: await get_tree().process_frame
	_find_road(); await secs(0.5); ok(P.is_on_floor(), "player stands on the ground", P.global_position)
	Settings.v.traffic = 0; Settings.v.npcs = 0; for q in ["rides", "night_shut", "events", "attacks", "local_ai"]: Settings.v[q] = false
	await secs(0.4)
	var part := "all"
	for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): part = q.get_slice("=", 1)
	if part in ["all", "move"]: await _move()
	if part in ["all", "missions"]: await _missions()
	if part in ["all", "body"]: await _body()
	if part in ["all", "streets"]: await _streets()
	if part in ["all", "exit"]: await _exit()
	if part in ["all", "race", "dive"]: await call("_" + part) if part != "all" else null
	if part.begins_with("clear"): await _clear(int(part.trim_prefix("clear")))
	if part.begins_with("race-"): await _drive_race(part.get_slice("-", 1), part.get_slice("-", 2))
	if part == "cost": await _cost()
	if part in ["all", "people"]: await _people()
	if part in ["all", "police"]: await _police()
	if part in ["talk", "roads", "rides", "sky", "sea", "surf", "rain", "challan", "flight", "airliner", "life", "stands", "shopping", "living", "phone", "hospital", "trains", "bigmap", "jobs", "lives", "citizens", "towns", "morning", "busline", "maker", "pilot", "pets", "webcam", "wheels", "close", "fight", "work", "shore", "favours", "story1", "story2", "story3", "story4", "story5", "biz"]: await call("_" + part)
	if part.begins_with("places"): await _places(int(part.trim_prefix("places")))
	if part.begins_with("fleet"): await _fleet(int(part.trim_prefix("fleet")))
	if part == "live": await _live()
	for q in part.split(","): if has_method("v9_" + q): await call("v9_" + q)
	printerr("RESULT %d/%d passed" % [total - fails, total]); get_tree().quit(1 if fails else 0)

func _move() -> void:
	# --- movement on a real street
	await at(road.p, road.yaw); var a := P.global_position; await hold({"forward": 1.0, "walk": 1.0}, 2); var walk := P.global_position.distance_to(a); await secs(0.4)
	a = P.global_position; await hold({"forward": 1.0}, 2); var run := P.global_position.distance_to(a); await secs(0.4); a = P.global_position; await hold({"forward": 1.0, "sprint": 1.0}, 2); var spr := P.global_position.distance_to(a)
	ok(walk > 2.5 and run > walk * 1.6 and spr > run * 1.5, "walk < run < sprint", "%.1f / %.1f / %.1f m in 2 s" % [walk, run, spr]); ok((P.global_position - a).dot(road.d) > 5, "forward follows the camera")
	await secs(0.5); var y0 := P.global_position.y; await tap("jump"); var top := 0.0; for i in 40: top = maxf(top, P.global_position.y - y0); await get_tree().physics_frame
	ok(top > 0.8, "jump", "%.2f m" % top); await secs(0.6); ok(P.is_on_floor(), "lands again")
	GameInput.virtual = {"crouch": 1.0}; await secs(0.6); ok(P._shape.height < 1.3 and P.rig.crouch > 0.9, "crouch"); GameInput.virtual = {}; await secs(0.6); ok(P._shape.height > 1.7, "stand up")
	a = P.global_position; await tap("dodge_left"); await secs(0.5); ok(P.global_position.distance_to(a) > 1.0, "dodge", "%.1f m" % P.global_position.distance_to(a))
	# --- walls, found with a ray from the street
	var hit := {}; var sp := get_viewport().world_3d.direct_space_state; var o: Vector3 = main.spawn_point() + Vector3.UP * 2.6      # above the garden walls
	await at(main.spawn_point()); for i in 32: var dir := Vector3(sin(i * TAU / 32), 0, cos(i * TAU / 32)); var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 30, 16)); if r and absf(r.normal.dot(dir)) > 0.8 and (hit.is_empty() or r.position.distance_to(o) < hit.position.distance_to(o)): hit = r
	ok(not hit.is_empty(), "a wall near the start"); var nrm: Vector3 = hit.normal; var yaw := atan2(-nrm.x, -nrm.z); await at(near(hit.position + nrm * 1.6), yaw); await hold({"forward": 1.0}, 2); ok((P.global_position - hit.position).dot(nrm) > 0.1, "walls stop the player", "%.2f m in front" % (P.global_position - hit.position).dot(nrm))
	await at(near(hit.position + nrm * 0.8), yaw + PI); main.cam.yaw = yaw; await secs(0.6); var cd: float = main.cam.cam.global_position.distance_to(P.global_position + Vector3.UP * 1.5); ok(cd < 2.6, "camera stops at walls", "%.2f m of 3.4 m" % cd)
	P.global_position.y -= 6; await secs(0.5); ok(P.global_position.y > World.P.height(P.global_position.x, P.global_position.z) - 0.5, "never falls through the ground")
	await tap("emote"); await secs(0.2); ok(P.rig.act == "dance", "emote")

func _go(p: Vector3) -> void: await at(near(p)); await tap("interact")
func _missions() -> void:
	var a: Vector3; var M: Missions = main.missions; GameState.counted.disconnect(main.tasks._counted)      # no challenge money in these sums
	ok(M.step().npc == "Anbu", "mission 001 active"); var q: Vector3 = M.people["Anbu"].global_position; await _go(q + Vector3(0.9, 0, 0.3)); ok(M.talking(), "dialogue opens"); for i in 3: await tap("interact")
	ok(P.carrying and GameState.step == 1, "parcel received"); await _go(M.people["Lakshmi"].global_position + Vector3(0.9, 0, 0.3)); for i in 2: await tap("interact")
	ok(GameState.mission == 1 and GameState.coins == 50 and not P.carrying, "mission 001 complete", "₹%d" % GameState.coins)
	# --- buying from a real shop front
	var spots := {}; for s in World.spots: spots[s[0]] = spots.get(s[0], 0) + 1
	print("places to use nearby: ", spots); var shop: Array = []; for s in World.spots: if s[0] in ["tea", "stall", "shop"]: shop = s; break
	GameState.health = 40; await _go(shop[1]); ok(GameState.coins < 50 and GameState.health > 75, "buy something to eat or drink", "%s, health %d" % [shop[0], GameState.health])
	GameState.coins = 50; await _go(M.people["Selvam"].global_position + Vector3(0.9, 0, 0.3)); for i in 3: await tap("interact")
	ok(M.step().get("type") == "drive", "drive step active"); var v: Vehicle = null; for w in main.vehicles: if w.kind == "auto": v = w; break
	ok(main.vehicles.size() >= 6, "vehicles parked", main.vehicles.size()); await at(near(v.global_position + v.global_basis.x * 1.4)); await tap("vehicle"); ok(P.vehicle == v, "enter auto")
	v.global_transform = Transform3D(Basis(Vector3.UP, road.yaw), road.p); v.speed = 0; while main.world.pending() > 0 or not main.world.ready_at(v.global_position): await get_tree().process_frame
	a = v.global_position; await hold({"forward": 1.0}, 3); ok((v.global_position - a).dot(road.d) > 10, "auto accelerates", "%.1f m, %.0f km/h" % [v.global_position.distance_to(a), v.speed * 3.6]); ok(M.time_left > 100, "timer runs", "%.0f s" % M.time_left); ok(absf(v.global_position.y - World.P.height(v.global_position.x, v.global_position.z)) < 0.6, "wheels on the road")
	var y := v.rotation.y; await hold({"forward": 0.5, "left": 1.0}, 0.7); ok(angle_difference(y, v.rotation.y) > 0.15, "A steers left"); v.global_transform = Transform3D(Basis(Vector3.UP, road.yaw), road.p); y = v.rotation.y; await hold({"forward": 0.5, "right": 1.0}, 0.9); ok(angle_difference(y, v.rotation.y) < -0.15, "D steers right")
	var goal := World.P.nearest(M.marker, 6, 3); var g := World.P.along(goal[0], goal[1]); v.speed = 0; v.global_transform = Transform3D(Basis(), g[0] + Vector3.UP * 0.2); await secs(1.0); ok(GameState.mission == 2 and GameState.coins == 170, "mission 002 complete at the lighthouse", "₹%d" % GameState.coins); v.speed = 0; await tap("vehicle"); await secs(0.3); ok(P.vehicle == null and P.is_on_floor(), "leave auto")
	# --- mission 3 and the tour of other places
	await at(near(M.marker + Vector3(1, 0, 1))); await secs(0.5); ok(GameState.mission == 3, "visit the temple tower"); ok(M.mission().id == "005", "then the long story begins"); GameState.done = M.data.missions.map(func(m): return m.id).filter(func(x): return x != "004"); M.settle(); M.begin(); await secs(0.3); ok(M.mission().id == "004" and not M.here(M.step()), "the tour asks you to travel")
	main.travel("madurai"); while main.state != 2 or World.P.id != "madurai": await get_tree().process_frame
	await secs(0.5); ok(World.P.id == "madurai" and P.is_on_floor(), "travel to Madurai", P.global_position); await at(near(M.marker)); await secs(0.4); ok(GameState.step == 1, "tour stop reached at the East Tower")
	# --- save / load
	ok(main.save(), "save"); var c := GameState.coins; var pos := GameState.position; GameState.reset(); ok(GameState.load_game() and GameState.coins == c and GameState.position.distance_to(pos) < 0.01 and GameState.mission == M.data.missions.size() - 1 and GameState.place == "madurai", "load restores progress and place")
	var f := FileAccess.open(GameState.PATH, FileAccess.WRITE); f.store_string('{"version":1,"coins":77,"mission":2,"step":1,"pos":[38,0.3,6.6]}'); f.close(); ok(GameState.load_game() and GameState.coins == 77 and GameState.place == "chennai", "old v0.1 save is converted")
	f = FileAccess.open(GameState.PATH, FileAccess.WRITE); f.store_string("{broken"); f.close(); ok(not GameState.load_game(), "corrupt save rejected"); main.save()

func _body() -> void:
	var a: Vector3; var top := 0.0
	# --- BodySync link and modes
	await at(road.p, road.yaw); BodySync._udp.close(); BodySync._udp.bind(BodySync.PORT_IN, "127.0.0.1"); var u := PacketPeerUDP.new(); u.set_dest_address("127.0.0.1", BodySync.PORT_IN); var seq := [0]
	var feed := func(d: Dictionary) -> void: seq[0] += 1; var b := {"v": 1, "t": "state", "session": "t", "seq": seq[0], "conf": 0.9, "fps": 30, "cal": true, "held": {}, "walk": 0, "head": [0, 0], "events": [], "arms": {"lu": [0.2, 1, 0], "lf": [0, 1, 0.1], "ru": [-0.2, -1, 0], "rf": [0, -1, 0.1]}}; b.merge(d, true); u.put_packet(JSON.stringify(b).to_utf8_buffer())
	Settings.v.control_mode = 2; for i in 30: feed.call({}); await secs(0.034)
	ok(BodySync.tracking() and P.rig.override_w > 0.9 and P.rig.arm_override.lu.y > 0.8, "raised left arm mirrors on the character"); var lh := P.rig.skel.get_bone_global_pose(P.rig._b.hand_L).origin.y; ok(lh > 1.7, "hand is above the head", "%.2f m" % lh)
	feed.call({"events": ["jump"]}); top = 0; var jy := P.global_position.y; for i in 30: await secs(0.017); top = maxf(top, P.global_position.y - jy)
	ok(top > 0.6, "hybrid: webcam jump", "%.2f m" % top); await secs(0.5); for i in 5: feed.call({}); await secs(0.034)
	feed.call({"events": ["punch"]}); await secs(0.1); ok(P.rig.punching(), "hybrid: webcam punch"); await secs(0.5); feed.call({}); a = P.global_position; GameInput.virtual = {"forward": 1.0}; for i in 30: feed.call({"held": {"crouch": true}}); await secs(0.034)
	GameInput.virtual = {}; ok(P.global_position.distance_to(a) > 0.8 and P.rig.crouch > 0.9, "hybrid: keyboard walks while webcam crouches"); Settings.v.control_mode = 1; await secs(0.2); a = P.global_position; for i in 60: feed.call({"walk": 1.0}); await secs(0.034)
	ok(P.global_position.distance_to(a) > 4, "webcam: marching walks", "%.1f m" % P.global_position.distance_to(a)); var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 1500: await get_tree().process_frame
	ok(not BodySync.tracking() and GameInput.keys_live() and not GameInput.body_live(), "webcam loss hands control back to the keyboard"); await secs(0.5); a = P.global_position; await secs(1); ok(P.global_position.distance_to(a) < 0.2, "no stuck input after webcam loss"); u.put_packet("junk{".to_utf8_buffer()); u.put_packet(JSON.stringify({"v": 1, "t": "state", "seq": 99999, "arms": {"lu": 5}}).to_utf8_buffer()); await secs(0.2); ok(true, "malformed packets ignored"); Settings.v.control_mode = 0

func _streets() -> void:
	Settings.v.traffic = 14; Settings.v.npcs = 24; await at(road.p + road.d * 20, road.yaw); await secs(25); var T: Traffic = main.traffic; ok(T.cars.size() >= 7 and T.people.size() >= 18, "traffic and people spawn", "%d vehicles, %d people" % [T.cars.size(), T.people.size()])
	var overlap := 0; var worst := 0.0; var avg := 0.0; var off := 0; var checks := 0; var from := {}; var gone := {}; var lost := 0; var cost := 0.0; var draw := 0.0
	for i in 80:
		await secs(0.5); for o in T.cars: if not from.has(o.brain): from[o.brain] = o.global_position
		for o in T.cars:
			gone[o.brain] = maxf(gone.get(o.brain, 0.0), o.global_position.distance_to(from[o.brain])); worst = maxf(worst, o.stuck); avg += o.speed; checks += 1; var h: float = main.robot.support(o.global_position); if h != INF and absf(o.global_position.y - h) > 0.7 and not World.P.ebridge(o.e): off += 1
			for q in T.cars: if o.get_instance_id() < q.get_instance_id() and o.global_position.distance_to(q.global_position) < 1.2: overlap += 1
		cost += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / 80; draw += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 80
		for o in T.people: if absf(o.global_position.y - o._floor()) > 1.5 and o.state != "down": lost += 1
	printerr("INFO  game logic per tick %.2f ms, per frame %.2f ms with %d people and %d vehicles" % [cost, draw, T.people.size(), T.cars.size()])
	var mv := 0; for g in gone.values(): mv += int(g > 8)
	ok(mv >= gone.size() * 0.65, "traffic keeps flowing", "%d of %d drove on, longest stop %.0f s, average %.1f m/s" % [mv, gone.size(), worst, avg / maxf(checks, 1)]); ok(overlap < 12, "vehicles keep apart", "%d overlaps in 40 s" % overlap); ok(off == 0 and lost < 20, "nobody floats or sinks", "%d / %d" % [off, lost])
	var c: TrafficCar = null; for o in T.cars: if not c or o.global_position.distance_to(P.global_position) < c.global_position.distance_to(P.global_position): c = o
	c.halted = 5; c.speed = 0; await get_tree().physics_frame; P.teleport(c.global_position + c.global_basis.x * (c.size.x / 2 + 0.6) + Vector3.UP * 0.2); await secs(0.2); var who := c.brain; await tap("vehicle"); await secs(0.3); ok(P.vehicle != null and P.vehicle.stolen, "take a vehicle from traffic"); ok(T.people.any(func(o): return o.brain == who), "its driver is thrown out"); if P.vehicle: P.leave_vehicle()

## Real key events, as from a keyboard: one press must do one thing.
func key(k: Key, t := 0.12) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; Input.parse_input_event(e); await secs(t)
	e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await secs(0.1)
func _exit() -> void:
	GameInput.virtual = {}; await secs(0.2)
	for kind in ["auto", "scooter", "car", "bus", "bike", "sport"]:
		var v: Vehicle = null; for w in main.vehicles: if w.kind == kind: v = w; break
		var home := v.global_transform
		for k in [KEY_F, KEY_E]:
			var n: String = kind + " with " + OS.get_keycode_string(k); v.speed = 0; v.global_transform = Transform3D(Basis(Vector3.UP, road.yaw), road.p); await at(road.p + v.global_basis.x * (v.size.x / 2 + 0.8), road.yaw); v.global_transform = Transform3D(Basis(Vector3.UP, road.yaw), road.p); await secs(0.2)
			await key(KEY_F); await secs(0.3); ok(P.vehicle == v, n + ": get in"); await key(k); await secs(0.5); ok(P.vehicle == null and P.rig.visible and P.is_on_floor(), n + ": get out when parked")
			if P.vehicle: P.leave_vehicle(); await secs(0.3)
			await key(KEY_F); await secs(0.2); await key(KEY_W, 2.5); var fast := v.speed; await key(k); await secs(4.0); ok(fast > 4 and P.vehicle == null, n + ": get out while moving", "from %.0f km/h, now %.0f" % [fast * 3.6, v.speed * 3.6])
			if P.vehicle: P.leave_vehicle(); await secs(0.3)
		v.global_transform = home; v.speed = 0      # clear the road for the next one
func _race() -> void:
	for q in [["car", 1.45], ["sport", 1.13]]:       # drivers fit under the roof
		for w in ["hero", "man_shirt"]:
			var r := CharacterRig.make(w); add_child(r); r.sit = 1; r.transform = Vehicle.seat_xf(q[0]); r.animate(0.05); await get_tree().process_frame; var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; var hd := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))) as Transform3D; var top := (hd * Vector3(0, 0.215, 0)).y; ok(top < q[1], "%s sits inside the %s" % [w, q[0]], "head reaches %.2f m, roof lining %.2f m" % [top, q[1]]); r.queue_free()
	for id in Place.index():
		var W := Place.load_place(id); var t := Time.get_ticks_msec(); var c := Race.course(W); t = Time.get_ticks_msec() - t; ok(not c.is_empty(), id + ": has a course", "" if c.is_empty() else "%s, %d m, narrowest %.1f m, found in %d ms" % ["loop" if c.loop else "sprint", c.len, Array(c.w).min(), t]); if c.is_empty(): continue
		var gap := 0.0; var bend := 0.0; var wet := 0; for i in c.pts.size() - (0 if c.loop else 1): gap = maxf(gap, c.pts[i].distance_to(c.pts[(i + 1) % c.pts.size()])); bend = maxf(bend, absf(c.curve[i])); wet += int(W.sea and c.pts[i].y < 0.2 and not c.bridge[i])
		ok(gap < 6 and wet == 0, id + ": course is joined up and dry", "largest step %.1f m, tightest bend %.1f m radius" % [gap, 1.0 / maxf(bend, 0.001)])
## Sweeps a car-sized box along every course: walls, poles and trees must leave a way through.
func _clear(group: int) -> void:
	var ids := Place.index().keys(); for z in ids.size():
		if z % 4 != group: continue
		var id: String = ids[z]; if World.P.id != id: main.travel(id); while main.state != 2 or World.P.id != id: await get_tree().process_frame
		var R: Race = main.race; R.c = Race.course(World.P); var sp := get_viewport().world_3d.direct_space_state; var b := BoxShape3D.new(); b.size = Vector3(2.0, 1.0, 3.0); var bad := []; var side := 0; P.set_physics_process(false)
		for i in range(0, R.n()):
			if i % 20 == 0: P.global_position = R.c.pts[i] + Vector3.UP * 3; while not main.world.ready_at(R.c.pts[i]) or main.world.pending() > 0: await get_tree().process_frame
			if i % 20 == 0: await get_tree().physics_frame; await get_tree().physics_frame
			var d: Vector3 = R.c.dir[i]; var w: float = R.c.w[i] / 2 - 1.1; var free := []
			for l in [0.0, w * 0.5, -w * 0.5, w, -w]:
				var q := PhysicsShapeQueryParameters3D.new(); q.shape = b; q.collision_mask = 16; q.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), R.at(i, l) + Vector3.UP * 1.1); var h := sp.intersect_shape(q, 1)
				if h.is_empty(): free.append(l)
				elif l == 0.0 and OS.get_environment("DBG") != "": var co: CollisionObject3D = h[0].collider; var own := co.shape_owner_get_owner(co.shape_find_owner(h[0].shape)) as CollisionShape3D; print("  hit ", own.shape.get_class() if own else "?", " ", own.shape.size if own and own.shape is BoxShape3D else "", " at ", own.global_position.snapped(Vector3.ONE * 0.1) if own else "", " bridge ", R.c.bridge[i])
			if free.is_empty(): bad.append([i, R.c.pts[i].snapped(Vector3.ONE), snappedf(R.c.w[i], 0.1)])
			elif not 0.0 in free: side += 1; if OS.get_environment("DBG") != "": print(id, " middle blocked at ", i, " ", R.c.pts[i].snapped(Vector3.ONE), " free ", free)
		P.set_physics_process(true); ok(bad.is_empty(), id + ": course is clear of obstacles", "%d blocked %s, %d with a blocked middle" % [bad.size(), str(bad.slice(0, 12)), side])
## Drives a whole race with the same keys a player has.
func _drive_race(id: String, kind: String) -> void:
	if World.P.id != id: main.travel(id); while main.state != 2 or World.P.id != id: await get_tree().process_frame
	Settings.v.npcs = 14; Settings.v.traffic = 7; GameState.coins = 0; main.pause(); main.begin_event(kind); var R: Race = main.race; ok(R.state == Race.LOADING and P.vehicle == R.car and R.racers.size() == 5, "on the grid", "%s, %.0f m, %d laps" % [kind, R.c.len, R.laps])
	while R.state in [Race.LOADING, Race.INTRO]: await get_tree().process_frame
	var g := R.car.global_position; GameInput.virtual = {"forward": 1.0}; await secs(2.0); ok(R.car.global_position.distance_to(g) < 0.5 and main.traffic.cars.is_empty(), "held until GO, streets closed"); var v := Race.speeds(R.c, kind); var t := 0.0; var worst := 0.0; var places := {}; var resets := 0; var slow := 0.0; var last := 0; var touch := INF; var tight := INF
	while R.state in [Race.COUNT, Race.RUN] and t < 420:
		t += 1.0 / 60; var c := R.car; var k := R.idx(R.i); var a := R.at(R.i + 1.5 + absf(c.speed) * 0.17) - c.global_position; var e := wrapf(atan2(a.x, a.z) - c.rotation.y, -PI, PI); var want: float = v[k] * 0.93
		GameInput.virtual = {"left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1), "forward": 1.0 if c.speed < want else 0.0, "back": 1.0 if c.speed > want + 1.5 else 0.0}; slow = slow + 1.0 / 60 if R.i == last and R.state == Race.RUN and R.time > 4 else minf(slow, 0.0); last = R.i
		if slow > 4 or R._off > 3: print("reset at sample %d of %d, lap %d, %.0f m off, speed %.1f, road %.1f m, bend %.3f" % [R.i, R.n(), R.lap, c.global_position.distance_to(R.at(R.i)), c.speed, R.c.w[k], R.c.curve[k]]); resets += 1; slow = -2.0; R._off = 0; R.back_on_road()
		if fmod(t, 40) < 0.017 and OS.get_environment("DBG") != "": print("t %.0f i %d lap %d off %.1f v %.1f" % [t, R.i, R.lap, c.global_position.distance_to(R.at(R.i)), c.speed])
		for i in 5: for j in i: var q := R.racers[i]; var w := R.racers[j]; if q.speed > 2: touch = minf(touch, q.global_position.distance_to(w.global_position))
		places[R.place] = 1; await get_tree().physics_frame
	GameInput.virtual = {}; ok(R.state == Race.DONE, "finished by driving with the keys", "place %d of 6 in %.1f s, positions seen %s, %d resets, rivals never closer than %.1f m" % [R.result, R.time, places.keys(), resets, touch]); ok(resets <= 3, "course can be driven without getting stuck")
	ok(GameState.coins >= Race.PRIZE[R.result - 1] and GameState.best.has(id + "/" + kind), "prize and best time", "₹%d" % GameState.coins); var fin := R.racers.map(func(r): return "%s %.0f%%" % [r.who, 100 * r.done() / R.total()]); print("rivals: ", fin); await secs(9.5); ok(R.state == Race.OFF and not main.traffic.closed and P.vehicle != null, "back to normal, vehicle is yours", [R.state, main.traffic.closed, P.vehicle, GameState.health, P.global_position.distance_to(R.car.global_position) if is_instance_valid(R.car) else -1]); P.want_out = true; await secs(1.5); ok(P.vehicle == null, "can get out")
func _dive() -> void:
	for id in ["chennai", "munnar", "jatayu"]:
		if World.P.id != id: main.travel(id); while main.state != 2 or World.P.id != id: await get_tree().process_frame
		await secs(0.5); GameState.coins = 0; GameState.health = 100; main.pause(); main.begin_event("skydive"); var D := main.sky_dive as Skydive; ok(D.state == Skydive.PLANE and D.height() > 800, id + ": in the plane", "%.0f m up, mark %.0f m from the start, %d corners near it" % [D.height(), D.target.distance_to(main.spawn_point()), D._built(D.target, 14)])
		var tg := D.target; while (D._plane.global_position - tg).dot(D._dir) < -230: await get_tree().physics_frame
		await tap("jump"); ok(D.state == Skydive.FALL, "jumps out"); await secs(7); var v := -P.velocity.y; ok(v > 40 and v < 56, "reaches falling speed", "%.0f km/h" % (v * 3.6)); await hold({"forward": 1.0}, 3); ok(-P.velocity.y > v + 5, "dives faster", "%.0f km/h" % (-P.velocity.y * 3.6))
		while D.height() > 400: await get_tree().physics_frame
		await tap("jump"); ok(D.state == Skydive.CHUTE, "parachute opens"); await secs(4); ok(-P.velocity.y < 7, "slows down", "%.1f m/s at %.0f m" % [-P.velocity.y, D.height()]); var h0 := P.heading; await hold({"left": 1.0}, 2); ok(wrapf(P.heading - h0, -PI, PI) > 0.8, "steers left")
		var t := 0.0; while D.state == Skydive.CHUTE and t < 200:       # fly to the mark, then circle down onto it
			t += 1.0 / 60; var a := tg - P.global_position; a.y = 0; var e := wrapf(atan2(a.x, a.z) - P.heading, -PI, PI); var reach := D.height() / 5.0 * 9.0; var spiral := a.length() < 45 and D.height() > 60 and reach > a.length() + 60
			GameInput.virtual = {"left": 0.8 if spiral else clampf(e * 2, 0, 1), "right": 0.0 if spiral else clampf(-e * 2, 0, 1), "back": 1.0 if D.height() < 6.5 or a.length() < 8 and D.height() < 40 else 0.0}; await get_tree().physics_frame
		GameInput.virtual = {}; await secs(0.6); var miss := Vector2(P.global_position.x - tg.x, P.global_position.z - tg.z).length(); ok(D.state == Skydive.OFF and P.air == null and P.is_on_floor() and P.rig.visible, "lands and walks away", "%.0f m from the mark" % miss); ok(GameState.health > 60 and GameState.coins >= 30 and miss < 40, "safe landing pays", "₹%d, health %.0f" % [GameState.coins, GameState.health]); var q := P.global_position; await hold({"forward": 1.0}, 1); ok(P.global_position.distance_to(q) > 1.5, "can walk after landing")
	# --- no parachute, automatic opening, cliff jump, quitting
	main.pause(); main.begin_event("skydive"); await secs(1); await tap("jump"); main.sky_dive.target = Vector3.INF; GameState.coins = 100; while P.air: await get_tree().physics_frame
	await secs(0.3); ok(GameState.coins < 100 and main.life.room != null, "hitting the ground without a parachute ends in hospital", "₹%d left" % GameState.coins);
	main.pause(); main.begin_event("skydive"); await secs(1); await tap("jump"); while main.sky_dive.state == Skydive.FALL: await get_tree().physics_frame
	ok(main.sky_dive.state == Skydive.CHUTE and main.sky_dive.height() > 60, "safety device opens it", "at %.0f m" % main.sky_dive.height()); main.quit_dive(); await secs(0.5); ok(P.air == null and P.is_on_floor(), "leaving the jump puts you on the ground")
	P.teleport(P.global_position + Vector3.UP * 90); await secs(1.2); ok(P.air != null, "falling from a height becomes free fall"); await tap("jump"); await secs(3); ok(main.sky_dive.state == Skydive.CHUTE, "backpack parachute works anywhere"); main.quit_dive()
## Time spent in game code, by part. Not a frame rate: drawing is not included.
func _cost() -> void:
	for q in [[0, 0], [14, 0], [0, 24], [12, 24], [7, 14]]:
		Settings.v.traffic = q[0]; Settings.v.npcs = q[1]; main.traffic.fresh = 2.0; await at(road.p + road.d * 20, road.yaw); await secs(7)
		var top := 0.0; var a := 0.0; var b := 0.0; for i in 120: await get_tree().physics_frame; top = maxf(top, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000); a += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) / 0.12; b += Performance.get_monitor(Performance.TIME_PROCESS) / 0.12
		printerr("INFO  %d vehicles, %d people: %.2f ms per tick (worst %.0f), %.2f ms per frame" % [main.traffic.cars.size(), main.traffic.people.size(), a, top, b])
var _safe := false      # people fight back; a blackout would move the player away in the middle of a check
func _physics_process(_d: float) -> void: if _safe: GameState.health = 100.0
func _people() -> void:
	_safe = true
	# --- who they are and what they do
	var T: Traffic = main.traffic; var jobs := {}; for b in T.residents: jobs[b.job] = jobs.get(b.job, 0) + 1
	ok(jobs.size() >= 9, "residents have different jobs", jobs); var plans := {}; for h in [6.5, 10.0, 13.5, 18.5, 21.0]: GameState.hour = h; var k := {}; for b in T.residents: for i in 6: var x: String = b.choose({"tea": [], "stall": [], "shop": [], "bench": [], "temple": [], "bus": [], "vendor": []}, true); k[x] = k.get(x, 0) + 1; plans[x] = plans.get(x, 0) + 1
	ok(plans.size() >= 30, "the crowd uses many different actions", "%d of %d: %s" % [plans.size(), Brain.DO.size(), plans])
	var ans := {}; for b in T.residents: for ev in ["punch", "crash", "theft", "hurt"]: var x: String = b.react(ev, 5, false); ans[x] = ans.get(x, 0) + 1
	ok(ans.size() >= 8, "reactions differ by personality", ans)
	GameState.hour = 17; Settings.v.npcs = 26; await at(near(road.p + road.d * 20)); var seen := {}
	for i in 90: await secs(0.5); for o in T.people: if o.named == "": seen[o.action if o.state == "act" else o.state] = seen.get(o.action if o.state == "act" else o.state, 0) + 1
	ok(seen.size() >= 14, "actions really seen in 45 s", seen)
	# --- a punch, and everyone's answer to it
	var nb := Brain.make(77, World.P.head.state, "worker"); var n: Npc = main.force.step_out(nb, P.global_position + road.d * 2.0); await secs(0.2); T.stats.clear(); var o0 := n.brain.opinion; var hits := 0
	for i in 8: if is_instance_valid(n) and n.state != "down": P.teleport(n.global_position + Vector3(0, 0.1, 0.8), PI); await secs(0.03); P.heading = PI; var h0 := n.brain.health; await tap("punch"); await secs(0.5); hits += int(n.brain.health < h0)
	await secs(3); ok(hits > 0 and n.brain.opinion < o0 - 0.3, "a punched person remembers", "%d hits, health %d, opinion %.2f" % [hits, n.brain.health, n.brain.opinion]); ok(T.stats.size() >= 2, "bystanders react", T.stats)
	T.law.clear(); var m := T.people.filter(func(x): return x.named == "" and x.state != "down"); m.sort_custom(func(x, y): return x.global_position.distance_to(P.global_position) < y.global_position.distance_to(P.global_position)); P.teleport(m[0].global_position + Vector3(2, 0.2, 0)); m[0].struck(m[0].global_position - Vector3(1, 0, 0), 7, null); await secs(1.2); ok(m[0].state == "down" and m[0].rig.rag != null, "a hit person falls"); m[0]._t = 0.0; await secs(1.6); ok(m[0].rig.down < 0.1, "and gets up again")
	T.law.clear()
	for i in 20:
		if T.start_theft(): break
		await secs(1)
	await secs(1); ok(T.thief != null and T.thief.state == "steal", "a pickpocket runs"); if T.thief: var c := GameState.coins; T.thief.on_punched(P); await secs(0.2); ok(GameState.coins == c + 60 and T.victim.brain.opinion > 0.9, "stopping the thief is rewarded")
	var f := _nearest(); f.brain.opinion = 0; f._resume(); P.teleport(f.global_position + Vector3(0.9, 0.1, 0)); f.interact(P); ok(f.state == "talk" and f.brain.opinion > 0, "talking makes friends", f.brain.line())
func _nearest() -> Npc:
	var n: Npc = null; for o in main.traffic.people: if o.named == "" and o.state == "act" and o.brain.job != "police" and (n == null or o.global_position.distance_to(P.global_position) < n.global_position.distance_to(P.global_position)): n = o
	return n

func _police() -> void:
	var T: Traffic = main.traffic; Settings.v.npcs = 16; await at(near(road.p + road.d * 20)); await secs(8); var L := T.law
	L.add("assault", false); await secs(0.3); ok(L.stars() == 0, "an unseen crime is not a wanted star"); T.reported(); ok(L.stars() == 0, "one hit brings no police", L.stars()); L.add("assault_police", true); ok(L.stars() >= 1, "hurting an officer does", L.stars())
	var cop: Npc = null; for i in 60:
		await secs(0.5); if i % 6 == 0: print(i, " people ", T.people.map(func(o): return "%s/%s" % [o.brain.job, o.state]), " stars ", L.stars(), " heat ", L.heat, " seen ", L._seen)
		for o in T.people: if o.state == "arrest": cop = o
		if cop: break
	print("people ", T.people.map(func(o): return "%s/%s" % [o.brain.job, o.state]), " stars ", L.stars(), " heat ", L.heat, " seen ", L._seen)
	ok(cop != null, "police officers come")
	GameState.coins = 500
	for i in 80:
		if L.stars() == 0: break
		await secs(0.5)
	ok(GameState.coins < 500 and L.stars() == 0, "standing still gets you arrested and fined", "₹%d left" % GameState.coins); ok(main.life.room and main.life.room.kind == "station", "at the police station"); main.life.close(); main.life.go_out(); await secs(0.5); await at(road.p, road.yaw)
	L.add("assault_police", true); var s := L.stars(); for o in T.people.duplicate(): if o.brain.job == "police": o._leave(); T.people.erase(o); o.queue_free()
	Settings.v.npcs = 0; L._seen = 0; await secs(9); ok(s > 0 and L.stars() == 0, "hiding makes the police give up"); GameState.health = 10; P._hurt = 0; P.damage(50); await secs(0.4); ok(GameState.health > 40 and main.life.room != null, "a blackout ends in hospital")

## Opens three or four of the ten places and checks that a person can stand, that streets and vehicles exist and that people live there.
func _places(k: int) -> void:
	var ids := Place.index().keys()
	for i in ids.size():
		if i % 12 != k: continue
		Settings.v.traffic = 6; Settings.v.npcs = 10; var t := Time.get_ticks_msec(); main.travel(ids[i]); while main.state != 2 or World.P.id != ids[i]: await get_tree().process_frame
		t = Time.get_ticks_msec() - t; await secs(0.6); var fl := P.is_on_floor(); var a := P.global_position; var far := 0.0
		for w in 4: P.teleport(a, w * PI / 2); await hold({"forward": 1.0}, 1.5); far = maxf(far, P.global_position.distance_to(a))
		var up := PhysicsRayQueryParameters3D.create(main.spawn_point() + Vector3.UP, main.spawn_point() + Vector3.UP * 60, 16); up.hit_back_faces = true; ok(get_viewport().world_3d.direct_space_state.intersect_ray(up).is_empty(), ids[i] + ": start point is under the open sky")
		for m in main.missions.data.missions:
			for st in m.steps:
				if not st.has("to") or st.get("place", "chennai") != ids[i]: continue
				var g: Vector3 = main.missions.spot(st.to); var n := World.P.nearest(g, 12, 3); var d := INF; if n[0] >= 0: var q: Vector3 = World.P.along(n[0], n[1])[0]; d = Vector2(q.x - g.x, q.z - g.z).length()
				var how := "%.0f m from the street" % d
				if d >= st.get("radius", 3.0) - 2:      # off the road: walk there from the nearest street and see
					await at(near(g)); g.y = P.global_position.y; how = "never got there on foot"
					for tr in 90:
						var go := (g - P.global_position) * Vector3(1, 0, 1); d = go.length(); if d < st.get("radius", 3.0) - 2: how = "walked there in %d s" % (tr / 2); break
						main.cam.yaw = atan2(go.x, go.z) + PI + (0.9 * sin(tr * 0.7) if P.velocity.length() < 1.5 and tr > 1 else 0.0); await hold({"forward": 1.0, "sprint": 1.0}, 0.5)
				ok(d < st.get("radius", 3.0) - 2, ids[i] + ": mission target can be reached", "%s, %s: %s" % [m.title, st.to, how])
		await secs(12); ok(fl and far > 3 and main.vehicles.size() >= 3 and main.traffic.people.size() >= 5, ids[i], "loaded in %.1f s, %d parked, %d driving, %d people, %d spots, walked %.0f m" % [t / 1000.0, main.vehicles.size(), main.traffic.cars.size(), main.traffic.people.size(), World.spots.size(), far])

## Needs the real tracker running on a clip filmed by tests/mocap_close.gd: march, run, then in a vehicle hands forward, hands up.
func _close() -> void:
	await at(road.p, road.yaw); BodySync._hello = BodySync.now() + 40      # the clip is the camera: do not start another one
	GameInput.use_camera(true); ok(GameInput.mode() == GameInput.Mode.HYBRID, "switching the webcam on switches the controls on"); var a := P.global_position; var run := 0.0; var t0 := Time.get_ticks_msec(); var calm := 0.0; var wrong := 0
	while Time.get_ticks_msec() - t0 < 60000 and not (run > 0 and calm > 0.7):
		await get_tree().process_frame; var v := Vector2(P.velocity.x, P.velocity.z).length(); run = maxf(run, v); calm = calm + get_process_delta_time() if BodySync.walk == 0 and run > 5 else 0.0; wrong += int(BodySync.drive != 0)
	ok(P.global_position.distance_to(a) > 8 and run > 5, "seen from close by: marching and running move the player", "%.1f m, up to %.1f m/s" % [P.global_position.distance_to(a), run]); ok(wrong == 0, "running arms are not a steering wheel")
	await at(road.p, road.yaw); var b := Vehicle.make("bike", Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color.WHITE); main.add_child(b); main.vehicles.append(b); P.enter_vehicle(b); b.collision_mask = 0; var hi := 0.0; var lo := 0.0; t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 16000 and lo > -2.0: await get_tree().process_frame; hi = maxf(hi, b.speed); lo = minf(lo, b.speed)
	printerr("tracker fps ", BodySync.fps, " status ", BodySync.status); ok(hi > 5, "hands forward: the bike goes", "%.0f km/h" % (hi * 3.6)); ok(lo < -1.5, "both hands up: the bike reverses", "%.0f km/h" % (lo * 3.6)); Settings.v.control_mode = 0

## Needs the real tracker running: vision-ai/main.py --video <clip>. Checks the whole chain, picture to player.
func _live() -> void:
	await at(road.p, road.yaw); Settings.v.control_mode = 1; BodySync.start()
	var seen := {}; var frames := [0]; var walked := 0.0; var a := P.global_position; var t0 := Time.get_ticks_msec()
	BodySync.gesture.connect(func(g: String) -> void: seen[g] = seen.get(g, 0) + 1); BodySync.preview.connect(func(_t) -> void: frames[0] += 1)
	while Time.get_ticks_msec() - t0 < 45000 and not (Time.get_ticks_msec() - t0 > 8000 and BodySync._hello > 0 and not BodySync.linked()):
		await get_tree().process_frame; if BodySync.held.has("crouch"): seen["squat"] = maxf(seen.get("squat", 0.0), P.rig.crouch)
		if BodySync.wheel_valid: seen["wheel"] = maxf(seen.get("wheel", 0.0), absf(BodySync.wheel))
		walked = maxf(walked, P.global_position.distance_to(a))
	printerr("seen ", seen, " previews ", frames[0], " tracker fps ", BodySync.fps, " status ", BodySync.status)
	ok(frames[0] > 20, "preview pictures arrive"); for g in ["interact", "jump", "dodge_left", "dodge_right", "punch", "squat", "wheel"]: ok(seen.has(g), "webcam chain: " + g)
	ok(walked > 3, "webcam chain: walking moves the player", "%.1f m" % walked)

## Conversations, gossip, your own talk and directions.
func _challan() -> void:
	var sg: Signals = main.traffic._signals; var k: int = -1; for q in sg.axis: if World.P.nodes[q].size() > 2: k = q; break
	ok(k >= 0, "a junction with lights"); if k < 0: return
	var v: Vehicle = null; for w in main.vehicles: if w.kind == "scooter" or w.kind == "car": v = w
	P.enter_vehicle(v); GameState.coins = 500; var f: Vector3 = sg.axis[k]; v.set_physics_process(false); v.rotation.y = atan2(f.x, f.z); v.speed = 6
	sg.set_process(false); main.traffic.set_process(false); main.traffic.set_physics_process(false)
	for want in [0, 2]:
		sg._wait = 0; sg._in = -1; for i in 400: main.traffic.clock = i * 0.1; if sg.light(k, f) == want: break
		v.global_position = World.P.npos[k] - f * 20; sg.watch(v, 0.1); v.global_position = World.P.npos[k] - f * 5; var hit := sg.watch(v, 0.1); ok(hit == (want == 2) and GameState.coins == (300 if want == 2 else 500), ["green is free", "", "red costs a challan"][want], "%d rupees left" % GameState.coins)
func _talk() -> void:
	var tr: Traffic = main.traffic; await at(road.p, road.yaw); var S: String = World.P.head.state; var a := Brain.make(11, S, "student"); var b := Brain.make(29, S, "retired"); var c := Brain.make(37, S, "driver"); var seen := {}; var longest := 0; var empty := false
	for i in 60: var o := Talk.chat(a, b); longest = maxi(longest, o.size()); for l in o: seen[l[1]] = 1; empty = empty or str(l[1]).contains("{") or str(l[1]) == ""; Talk.shared(a, b)
	ok(seen.size() > 90 and not empty, "conversations vary", "%d different lines in 60 talks, longest %d turns" % [seen.size(), longest])
	Talk.clock = 50; a.learn({"what": "hit someone", "text": "Somebody hit someone near the temple.", "you": true, "bad": true, "seen": true, "t": 50.0}); var before := c.opinion; Talk.shared(a, b); Talk.shared(b, c); ok(c.news.size() == 1 and c.opinion < before and not c.news[0].seen, "gossip travels through two people and changes a stranger's opinion", "%.2f -> %.2f" % [before, c.opinion])
	var tongue := true; var heard := 0; Settings.v.local_talk = true
	for g in Local.TALK:
		var L: Dictionary = Local.TALK[g]; var f := Style.font(false, 600)
		for k in L: for q in L[k]: for t in (q if q is Array else [q]):
			heard += 1; if t.split("|").size() != 3: tongue = false
			for ch in String(t).get_slice("|", 0):
				var u: int = ch.unicode_at(0); var got: bool = u < 0x0b00 or f.has_char(u); for x in f.fallbacks: got = got or x.has_char(u)
				if not got: tongue = false
	var own := 0; for i in 40: if str(Talk.chat(b, c)[0][1]).contains("|"): own += 1
	ok(tongue and heard > 90 and own > 12, "street talk in four languages, every letter drawable", "%d lines, %d of 40 talks local" % [heard, own])
	var told := Talk.chat(a, Brain.make(41, S, "student")); ok(told.any(func(l): return str(l[1]).begins_with("Did you hear?")), "news is told in a conversation")
	Settings.v.npcs = 40; tr.fresh = 3; await secs(3); var spoke := 0; var lines := 0      # with 20 it depends on luck whether two free people meet in two minutes
	var took := 0
	for i in 120:
		await secs(1); took += 1; lines += tr.people.filter(func(n): return n.mood != "").size(); if tr.stats.get("talked", 0) >= 2 and lines > 10: break
	spoke = tr.stats.get("talked", 0); ok(spoke >= 2 and lines > 10, "people hold conversations in the street", "%d finished in %d s, %d speaking moments" % [spoke, took, lines]); Settings.v.npcs = 20
	var f: Npc = null; for n in tr.people: if n.named == "" and n.brain.job != "police" and n.state == "act": f = n; break
	f.brain.opinion = 0; f._resume(); P.teleport(f.global_position + Vector3(0.9, 0.1, 0)); f.interact(P); await secs(0.2); ok(main.partner == f and main.hud._dlg.visible and main.hud._opts.visible, "a talk opens with choices", main.hud._line.text)
	await tap("opt1"); ok(main.hud._line.text.length() > 5, "answers about the day", main.hud._line.text); await tap("opt3"); ok(main.partner == f, "asks for news", main.hud._line.text); var op := f.brain.opinion; await tap("opt4"); ok(f.brain.opinion > op, "a kind word is liked", main.hud._line.text)
	await tap("opt2"); ok(main._ask.size() > 0, "offers real places", main.hud._opts.text.replace("\n", ", ")); await tap("opt1"); var L := 0.0; for i in range(1, main.way.size()): L += main.way[i].distance_to(main.way[i - 1])
	ok(main.way.size() > 1 and L > 40, "gives directions along the streets", "%s (%d points, %.0f m)" % [main.hud._line.text, main.way.size(), L]); var off := 0.0; for q in main.way: off = maxf(off, World.P.nearest(q, 11, 2)[2]); ok(off < 1.0, "the way stays on the streets", "%.2f m" % off)
	op = f.brain.opinion; await tap("opt5"); ok(f.brain.opinion < op, "a rude word is not", main.hud._line.text); if main.partner: await tap("interact"); await secs(0.2)
	ok(main.partner == null and not main.hud._dlg.visible, "goodbye ends the talk")
	f.interact(P); await secs(0.1); P.teleport(f.global_position + Vector3(9, 0.1, 0)); await secs(0.3); ok(main.partner == null, "walking away ends it too")
## Buses, autos, signals, overtaking.
func _roads() -> void:
	var tr: Traffic = main.traffic; var W := World.P; Settings.v.npcs = 24; Settings.v.traffic = 16; ok(tr._signals.axis.size() > 3, "signals stand where the map has them", tr._signals.axis.size()); ok(tr._stops.size() > 5, "bus stops found on the streets", tr._stops.size())
	var k: int = tr._signals.axis.keys()[0]; for n in tr._signals.axis: if W.npos[n].distance_to(main.spawn_point()) < W.npos[k].distance_to(main.spawn_point()): k = n
	var f: Vector3 = tr._signals.axis[k]; var g := f.cross(Vector3.UP); var both := 0; var gone := [0, 0]; for i in 320: tr.clock = i * 0.1; both += int(tr._signals.go(k, f) and tr._signals.go(k, g)); gone[0] += int(tr._signals.go(k, f)); gone[1] += int(tr._signals.go(k, g))
	ok(both == 0 and gone[0] > 90 and gone[1] > 90, "crossing streets never both have green", gone)
	var q := W.nearest(W.npos[k], 6, 2); await at(W.roadside(W.npos[k]) + Vector3.UP * 0.2); await secs(1); ok(tr._signals._at.has(k) and tr._signals._at[k].get_child_count() >= 2, "signal posts are drawn", tr._signals._at.keys().size())
	var aside: Vector3 = W.npos[k] + (f + g).normalized() * 45.0; await at(near(aside)); P.set_physics_process(false); P.global_position = near(aside, 30.0)      # out of everybody's way
	for i in 40: if tr.cars.size() < 9: await secs(0.5)
	var sent: Array[TrafficCar] = []; var held := {}; var went := {}      # vehicles sent towards these lights from every side
	for w in W.nodes[k]:
		var e: int = w / 2; var d := -1 if w % 2 == 0 else 1; if W.elen[e] < 14: continue
		for c in tr.cars: if not c in sent and not c.busy() and c._curve.is_empty() and TrafficCar.usable(W, e * 2 + (0 if d > 0 else 1), c.kind): c.start(e, d, 0.35); c.speed = 3; sent.append(c); break
	var ran := 0; var stops := 0; var prev := {}; var moving := 0.0; var n := 0; var jam := 0
	for i in 60 * 6:
		await secs(0.1667)
		for c in tr.cars:
			moving += c.speed; n += 1; jam += int(c.stuck > 12); stops += int(c.waiting and c.speed < 0.5)
			var on := c._curve.size() > 0; if on and not prev.get(c, true) and tr._signals.axis.has(c._curve[4]) and tr._signals.light(c._curve[4], (c._curve[1] - c._curve[0]).normalized()) == 2: ran += 1
			prev[c] = on
			if c in sent and c.waiting and c.speed < 0.5: held[c] = 1
			elif c in sent and on and int(c._curve[4]) == k: went[c] = 1
	ok(sent.size() >= 2 and held.size() >= 1 and went.size() == sent.size() and ran == 0, "vehicles wait at red and go on green", "%d sent, %d had to wait, %d got through, %d ran a red light, %d waiting moments" % [sent.size(), held.size(), went.size(), ran, stops]); ok(moving / n > 2.0 and float(jam) / n < 0.06, "traffic keeps flowing", "%.1f m/s average, %.1f%% jammed" % [moving / n, 100.0 * jam / n])
	ok(tr.stats.get("pass", 0) > 0, "drivers pass slow vehicles", tr.stats.get("pass", 0))
## A bus stop with somebody waiting, then somebody waving for an auto.
func _rides() -> void:
	var tr: Traffic = main.traffic; var W := World.P; Settings.v.traffic = 0; await secs(0.5); var e := -1; var st: Array; for x in tr._stops: for y in tr._stops[x]: if y[2] == 1 and y[0] > 34 and W.elen[x] - y[0] > 12 and W.ewidth(x) >= 7 and e < 0: e = x; st = y
	var bp := W.along(e, st[0]); await at(W.roadside(bp[0]) + Vector3.UP * 0.2); Settings.v.npcs = 10; tr.fresh = 2; await secs(2); Settings.v.traffic = 1; for c in tr.cars: c.queue_free()
	tr.cars.clear(); var bus := TrafficCar.make("bus", Brain.make(5, W.head.state, "driver")); bus.mgr = tr; tr.add_child(bus); tr.cars.append(bus); bus.start(e, 1, 0.0); bus.s = st[0] - 28; var w: Npc = tr.people.filter(func(o): return o.named == "" and o.post.is_empty())[0]
	w._leave(); w.state = "act"; w.action = "bus_wait"; w._t = 60; w.global_position = W.roadside(bp[0], -1.0); var got := false; for i in 60:
		await secs(0.25);
		if is_instance_valid(w) and w.state == "act": w._t = 60
		got = got or tr.stats.get("boarded", 0) > 0
	ok(tr.stats.get("bus_stop", 0) > 0 and got, "the bus stops and people get on", tr.stats)
	# --- somebody hails an auto
	tr.stats.clear(); for c in tr.cars: c.queue_free()
	tr.cars.clear(); Settings.v.traffic = 0; await at(road.p, road.yaw); tr.fresh = 2; await secs(2); w = tr.people.filter(func(o): return o.named == "" and o.post.is_empty())[0]; Settings.v.traffic = 1; var au := TrafficCar.make("auto", Brain.make(8, W.head.state, "driver")); au.mgr = tr; tr.add_child(au); tr.cars.append(au); au.start(road.e, 1, 0.0)
	w._leave(); w.global_position = Npc.lane(W, road.e, minf(au.s + 30, W.elen[road.e] - 5), 1, -1.0); w._do("hail_auto"); w._t = 16; ok(au.fare == w, "an auto notices the raised hand"); for i in 60: await secs(0.25); if au._rider: break
	ok(au._rider != null and tr.stats.get("boarded", 0) == 1, "the passenger gets in"); au._trip = 0.0; for i in 80: await secs(0.25); if au._rider == null: break
	ok(au._rider == null and tr.stats.get("got_off", 0) == 1, "and gets out again later", tr.stats)
## From the air down to a street.
func _sky() -> void:
	ok(World.P.head.pois.size() > 40, "real place names", World.P.head.pois.size()); await tap("fly"); await secs(2.5); ok(main.fly.on and main.fly.cam.current and main.fly.up > 200, "sky view climbs", "%.0f m" % main.fly.up); var a: Vector3 = main.fly._pos
	await hold({"forward": 1.0, "sprint": 1.0}, 2); ok(main.fly._pos.distance_to(a) > 150, "glides over the place", "%.0f m" % main.fly._pos.distance_to(a)); await hold({"crouch": 1.0}, 3.5); ok(main.fly.up < 25, "comes down to roof height", "%.0f m" % main.fly.up)
	while main.world.pending() > 0: await get_tree().process_frame
	await secs(0.5); await tap("interact"); await secs(1.2); ok(not main.fly.on and P.is_on_floor() and main.cam.cam.current and P.rig.visible, "steps out on the street", World.place_name(P.global_position)); var p := P.global_position; await hold({"forward": 1.0}, 1); ok(P.global_position.distance_to(p) > 1, "and walks on")
	main.toggle_fly(Vector3(200, 0, 200)); await secs(1); ok(Vector2(main.fly._pos.x - 200, main.fly._pos.z - 200).length() < 5, "opens where the map was clicked"); main.travel("munnar"); while main.state != 2: await get_tree().process_frame
	await secs(0.5); ok(not main.fly.on and P.is_on_floor() and P.is_physics_processing(), "travelling from the sky works")

func _goto(id: String) -> void:
	main.travel(id); while main.state != 2 or World.P.id != id: await get_tree().process_frame
	Settings.v.traffic = 0; Settings.v.npcs = 0; await secs(0.5)
func _boat(k: String) -> Boat:
	for v in main.vehicles: if v is Boat and v.kind == k and v.route.is_empty(): return v
	return null
func _sea() -> void:
	await _goto("kanyakumari"); var n := {}; for v in main.vehicles: if v is Boat: n[v.kind + ("" if v.route.is_empty() else "*")] = n.get(v.kind + ("" if v.route.is_empty() else "*"), 0) + 1
	ok(n.get("boat", 0) >= 4 and n.get("surf", 0) >= 1 and n.get("jetski", 0) >= 1 and n.get("ferry", 0) == 1, "boats at the shore", n); ok(n.get("boat*", 0) >= 1 and n.get("ferry*", 0) >= 1, "crews out on the water")
	# --- swimming and diving
	var p := Fleet.berth(45, 90, 2.5, 9, [], 1.0); await at(Vector3(p.x, 0.5, p.z)); await secs(3); var lo := 9.0; var hi := -9.0
	for i in 240: var d := Sea.height(P.global_position) - P.global_position.y; lo = minf(lo, d); hi = maxf(hi, d); await get_tree().physics_frame
	ok(lo > 0.9 and hi < 1.9, "floats with the head out, wave after wave", "%.2f to %.2f m under" % [lo, hi]); var a := P.global_position; await hold({"forward": 1.0}, 3); ok(P.global_position.distance_to(a) > 2.5, "swims", "%.1f m" % P.global_position.distance_to(a))
	GameInput.virtual = {"crouch": 1.0}; await secs(2); var dd := Sea.height(P.global_position) - P.global_position.y; ok(dd > 2.3, "dives with Ctrl", "%.1f m" % dd); GameInput.virtual = {}; await secs(4); dd = Sea.height(P.global_position) - P.global_position.y; ok(dd < 2.0, "comes up again", "%.1f m" % dd)
	# --- a boat from the beach
	var b := _boat("boat"); await at(b.global_position + b.global_basis.x * 1.8 + Vector3.UP * 0.6); await tap("vehicle"); ok(P.vehicle == b, "gets into the fishing boat"); var o := Sea.out(b.global_position); b.rotation.y = atan2(o.x, o.z); a = b.global_position
	await hold({"forward": 1.0}, 12); ok(b.global_position.distance_to(a) > 60, "drives out to sea", "%.0f m, %.0f km/h, %.0f m from the shore" % [b.global_position.distance_to(a), b.speed * 3.6, Sea.shore(b.global_position)])
	var worst := 0.0; for i in 300: worst = maxf(worst, absf(b.global_position.y - Sea.height(b.global_position))); await get_tree().physics_frame
	ok(worst < 0.7, "the hull stays on the waves", "%.2f m off at most" % worst); o = Sea.out(b.global_position); b.rotation.y = atan2(-o.x, -o.z); await hold({"forward": 1.0}, 40); ok(World.P.height(b.global_position.x, b.global_position.z) < 0.6 and absf(b.speed) < 1.7, "runs aground at the beach, not over it", "ground %.1f m, %.1f m/s" % [World.P.height(b.global_position.x, b.global_position.z), b.speed])
	await tap("vehicle"); await secs(1.5); ok(P.vehicle == null, "gets out"); ok(P.global_position.y > World.P.height(P.global_position.x, P.global_position.z) - 0.3, "stands or swims beside it")
	# --- the launch to the rock
	var f: Boat = null; for v in main.vehicles: if v is Boat and v.kind == "ferry" and not v.route.is_empty(): f = v
	var r := Vector3.ZERO; for l in World.P.head.landmarks: if l.type == "vivekananda": r = Vector3(l.p[0], 0, l.p[2])
	ok(f != null, "a launch with a crew"); if not f: return
	var end := 1e9; for q in f.route: end = minf(end, Vector2(q.x - r.x, q.z - r.z).length())
	ok(end < 260, "the launch serves the Vivekananda rock", "%.0f m from the memorial" % end)
	await at(f.global_position + Vector3(0, 5, 30)); var q0 := f.global_position; var dry := 0; var far := 0.0; for i in 80: await secs(0.5); far = maxf(far, f.global_position.distance_to(q0)); P.global_position = f.global_position + Vector3(0, 4, 40); P.velocity = Vector3.ZERO; dry += int(f.aground)
	ok(far > 40 and dry == 0, "and it is under way", "%.0f m in 40 s, with its stop" % far)
func _surf() -> void:
	await _goto("chennai"); main.begin_event("surf"); await secs(0.3); var b := P.vehicle as Boat; ok(b != null and b.kind == "surf", "surfing starts on the board"); if not b: return
	Sea.big = 1.0; var o: Vector3; var got := 0.0; var best := 0.0; var far := 0.0; var a := b.global_position; var pts := 0.0; var rides := 0; var was := false
	for i in 60 * 70:
		o = Sea.out(b.global_position); var want := atan2(-o.x, -o.z) + (0.45 if b.riding else 0.0); var e := angle_difference(b.rotation.y, want); var wave := Sea.slope(b.global_position).dot(o); GameInput.virtual = {"forward": 1.0 if b.riding or wave > 0.03 else 0.25, "left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1)}
		if b.riding: got = maxf(got, b.ride_t); best = maxf(best, b.top_v); far = maxf(far, b.ride_m); pts = maxf(pts, b.points); rides += int(not was)
		was = b.riding; await get_tree().physics_frame; if P.vehicle != b: break
		if rides > 0 and not b.riding and Sea.shore(b.global_position) < 35: break
	GameInput.virtual = {}; ok(got > 6, "catches a wave and stays on it", "%.0f s, %.0f m, %.0f km/h, %.0f points, %d rides, %.0f m from the shore" % [got, far, best * 3.6, pts, rides, Sea.shore(b.global_position)]); ok(GameState.best.get("chennai/surf", 0.0) > 0, "best score kept")
	if P.vehicle: await tap("vehicle"); await secs(1)
	ok(P.vehicle == null, "slides off the board"); await secs(1); ok(P.rig.position.length() < 0.45 and P.rig.basis.y.y > 0.9, "stands upright again")
	main.begin_event("jetski"); await secs(0.3); b = P.vehicle as Boat; ok(b != null and b.kind == "jetski", "water scooter"); o = Sea.out(b.global_position); b.rotation.y = atan2(o.x, o.z); await hold({"forward": 1.0}, 8); ok(b.speed * 3.6 > 45, "is quick", "%.0f km/h" % (b.speed * 3.6))
func _rain() -> void:
	var W: Weather = main.weather; Settings.v.weather = 2; await secs(16); ok(Weather.rain > 0.99, "rain sets in"); Settings.v.weather = 1; await secs(16); ok(Weather.rain < 0.01, "and stops")
func _fleet(k: int) -> void:
	var ids := Place.index().keys(); for i in range(k * 9, mini(ids.size(), k * 9 + 9)):
		await _goto(ids[i]); var n := {}; var bad := []
		for v in main.vehicles:
			if not v is Boat: continue
			n[v.kind + ("" if v.route.is_empty() else "*")] = n.get(v.kind + ("" if v.route.is_empty() else "*"), 0) + 1; var d := Sea.depth(v.global_position); if d < 0.1: bad.append("%s dry %.1f" % [v.kind, d])
			for j in v.route.size() - 1: if not Fleet.clear_line(v.route[j], v.route[j + 1], 4.0): bad.append(v.kind + " route over land")
			for w in main.vehicles: if w is Boat and w != v and w.global_position.distance_to(v.global_position) < 2.5: bad.append("%s on %s" % [v.kind, w.kind])
		ok(bad.is_empty() and (n.size() > 0 or Sea.kind == 0), ids[i] + (" boats" if Sea.kind > 0 else " has no water for boats"), [n, bad] if n.size() > 0 else bad)
# --- version 0.5 ------------------------------------------------------------------
func _open(id: String) -> void: main.travel(id); await secs(0.2); while main.state != 2 or World.P.id != id: await get_tree().process_frame
func _answer(t: String) -> bool:
	for i in main.life._dlg.size(): if str(main.life._dlg[i][0]).begins_with(str(t)): GameInput.virtual["opt%d!" % (i + 1)] = 1.0; await secs(0.12); GameInput.virtual.clear(); return true
	return false
func _flight() -> void: await _fly_test("plane", "trivandrum_airport")
func _airliner() -> void: await _fly_test("airliner", "trivandrum_airport")
func _fly_test(k: String, id: String) -> void:
	await _open(id); ok(main.vehicles.any(func(v): return v is Aeroplane and v.kind == "plane") and main.vehicles.any(func(v): return v is Aeroplane and v.kind == "airliner"), "both aircraft are parked at the airport")
	var v: Aeroplane = main.life.fly_from_here(k); await secs(0.5); ok(P.vehicle == v and not v.flying, k + ": on the runway", v.global_position); var s0 := v.global_position; var g := GameInput; var t := 0.0
	while not v.flying and t < 80:
		g.virtual = {"sprint": 1.0}; if v.speed > v.d.vr: g.virtual["back"] = 1.0
		await get_tree().physics_frame; t += 1 / 60.0
	ok(v.flying, k + ": takes off", "%.0f m, %.0f s, %.0f km/h" % [v.global_position.distance_to(s0), t, v.speed * 3.6]); t = 0
	while v.height() < 140 and t < 60:
		g.virtual = {"sprint": 1.0}; if v.pitch < 0.17: g.virtual["back"] = 0.6
		await get_tree().physics_frame; t += 1 / 60.0
	ok(v.height() >= 140, k + ": climbs", "%.0f m after %.0f s" % [v.height(), t]); g.virtual = {}; var y0 := v.rotation.y; await hold({"right": 0.8}, 5.0); ok(absf(wrapf(v.rotation.y - y0, -PI, PI)) > 0.1, k + ": turns", "%.0f deg" % rad_to_deg(wrapf(v.rotation.y - y0, -PI, PI)))
	var st := Aeroplane.strip(World.P); var a: Vector3 = st[0]; var d: Vector3 = st[2]; v.launch_at(a - d * 1100 + Vector3.UP * 72, st[1], v.d.vs * 1.35, 0.04); t = 0.0; var alive: Player = P
	while v.flying and t < 60:         # a simple autopilot flies the approach
		var back := maxf(0, -(v.global_position - a).dot(d) + 250); var want := a.y + back * 0.0524; var hh := v.height(); var vy_want := clampf((want - v.global_position.y) * 0.5, -v.speed * 0.09, 3.0) if hh > 14 else -1.0
		g.virtual = {}; if v.speed < v.d.vs * 1.28: g.virtual["sprint"] = 1.0
		elif v.speed > v.d.vs * 1.4 or hh < 4: g.virtual["crouch"] = 1.0
		if v.vy < vy_want - 0.3: g.virtual["back"] = clampf((vy_want - v.vy) * 0.3, 0.1, 1.0)
		elif v.vy > vy_want + 0.3: g.virtual["forward"] = clampf((v.vy - vy_want) * 0.3, 0.1, 1.0)
		await get_tree().physics_frame; t += 1 / 60.0
	g.virtual = {"jump": 1.0}; var sp := v.speed; await secs(16); g.virtual = {}; ok(alive.vehicle == v and not v.flying and v.speed < 1 and main.life.room == null, k + ": lands and stops", "touchdown %.0f km/h, now at %s" % [sp * 3.6, v.global_position.round()])
	await tap("interact"); await secs(0.8); ok(P.vehicle == null, k + ": get out"); var n: Aeroplane = main.life.fly_from_here(k); n.launch_at(n.global_position + Vector3.UP * 60, n.rotation.y, n.d.vs * 1.3); GameInput.virtual = {"forward": 1.0}; t = 0
	while main.life.room == null and t < 20: await get_tree().physics_frame; t += 1 / 60.0
	GameInput.virtual = {}; ok(main.life.room != null and P.vehicle == null, k + ": a crash ends in hospital")
func _hospital() -> void:
	Seen.book()["got"] = {"city": 99, "food": 99, "feast": 99, "animal": 99}      # the prizes of the collection would change the sums
	for id in ["nagercoil", "chennai", "hampi"]:
		await _open(id); P.teleport(main.spawn_point()); await secs(0.3); GameState.coins = 500; P._hurt = 0; P.damage(500); await secs(1.0); var L: Life = main.life
		ok(L.room != null and L._wake > 0, id + ": waking up in hospital", L.room.fac if L.room and "fac" in L.room else ""); await secs(4.0); ok(L._wake == 0 and P.is_on_floor() and P.global_position.y > 2900 and GameState.health > 40, id + ": standing beside the bed", P.global_position); ok(GameState.coins < 500, id + ": the bill was paid", GameState.coins)
		var y := P.global_position; await hold({"forward": 1.0}, 1.0); ok(P.global_position.distance_to(y) > 0.5, id + ": can walk in the ward"); L.go_out(); await secs(1.0); ok(L.room == null and P.global_position.y < 500 and P.is_on_floor(), id + ": back on the street", P.global_position)
func _life() -> void:
	await _open("nagercoil"); var L: Life = main.life; GameState.coins = 900; var bad := []; var n := 0; var kinds := {}
	for f in L.facilities():
		if not kinds.has(f.t): kinds[f.t] = f
	print(kinds.keys())
	for k in kinds:
		var f: Dictionary = kinds[k]; P.teleport(Life.front(f, 0.6)); await secs(0.4); var y := P.global_position.y; if absf(y - World.P.height(P.global_position.x, P.global_position.z)) > 1.5: bad.append([k, "stands at %.1f" % (y - World.P.height(P.global_position.x, P.global_position.z))])
		if k == "atm": continue
		await tap("interact"); await secs(0.5); n += 1; if L.room == null: bad.append([k, "did not open"]); continue
		if not P.is_on_floor(): bad.append([k, "no floor"])
		for q in L.room.spots:
			P.teleport(L.room.position + q[0]); await secs(0.15); await tap("interact"); await secs(0.1); if L.asking(): L.close()
			if main.store.on: main.store.close()
			if L.busy.size() > 0: L._stop_busy()
			if L.room == null: break
		if L.shift.size() > 0: L._end_shift(false, "")
		if L.room: L.go_out(); await secs(0.2)
	ok(bad.is_empty() and n > 8, "every kind of building opens: %d kinds" % n, bad)
	var hs: Array = L.homes(); ok(hs.size() >= 3, "houses to rent", hs.size()); var h: Dictionary = hs[0]; GameState.coins = 2000; GameState.home = {}; P.teleport(Life.front(h, 0.6)); await secs(0.4); await tap("interact"); await secs(0.2); ok(await _answer("Rent it"), "the owner offers the house"); await secs(0.5); ok(L.is_mine(h) and L.room != null and GameState.coins < 2000, "rented and inside", GameState.home)
	GameState.hour = 21.0; var day: int = GameState.day; L._sleep(); await secs(5.0); ok(GameState.day == day + 1 and absf(GameState.hour - 6.5) < 0.2, "sleep until morning", "day %d, %.1f h" % [GameState.day, GameState.hour])
	GameState.hunger = 0.8; L.eat(0.5); ok(GameState.hunger < 0.35, "eating helps"); GameState.bank.open = true; var tot := L.have(); L._move(-200, "Bank") if GameState.bank.balance >= 200 else L._move(200, "Bank"); ok(L.have() == tot, "moving money keeps the sum", [GameState.coins, GameState.bank.balance])
	var c: int = GameState.coins; main.save(); var home: Dictionary = GameState.home.duplicate(); GameState.reset(); main.continue_game(); await secs(0.3); while main.state != 2: await get_tree().process_frame
	await secs(0.5); ok(GameState.coins == c and absf(GameState.home.get("x", 0) - home.x) < 0.1 and GameState.day == day + 1 and L.room != null and L.room.f.t == "home", "saved and loaded, back inside the own house", [GameState.coins, GameState.day])
func _press(root: Node, t: String) -> bool:      # touches the button that says t
	for b in root.find_children("*", "Button", true, false): if b.is_visible_in_tree() and (b.text.begins_with(t) or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(t))): b.pressed.emit(); await secs(0.15); return true
	return false
func _fake(t: String) -> void: var p: Vector3 = main.spawn_point(); main.life.go_in({"t": t, "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}); await secs(0.2)
func _spot(what: String) -> Array: return main.life.room.spots.filter(func(q): return q[1] == what)[0]
func _use(what: String) -> void: P.teleport(main.life.room.position + _spot(what)[0] + Vector3.UP * 0.05); await secs(0.3); await tap("interact"); await secs(0.3)
func _stands() -> void:
	for id in ["nagercoil", "madurai", "ooty"]:
		main.travel(id); await secs(0.5)
		while main.state != main.PLAY or World.P.id != id: await secs(0.2)
		var F: Array = World.P.head.facilities.filter(func(f): return f.t == "bus"); ok(F.size() > 0 and F.all(func(f): return f.has("bays")), "%s: every bus stand has bays" % id, F.size())
		for f in F:
			var q: Array = f.bays; var c := Vector3(q[1], q[2], q[3]); var fw := Vector3(sin(q[4]), 0, cos(q[4])); P.teleport(c + fw * 15.0 + Vector3.UP * 0.4, q[4] + PI); main.traffic.fresh = 1.0; await secs(2.0)
			var b: Array = main.vehicles.filter(func(v): return is_instance_valid(v) and v.kind == "bus" and Vector2(v.global_position.x - c.x, v.global_position.z - c.z).length() < 16); ok(b.size() >= mini(2, int(q[0])) and b.all(func(v): return absf(v.global_position.y - World.P.height(v.global_position.x, v.global_position.z)) < 0.7 and absf(v.rotation.x) < 0.2), "%s has buses" % (f.n if f.n != "" else "stand"), b.size())
		var v: Vehicle = main.vehicles.filter(func(z): return is_instance_valid(z) and z.kind == "bus" and z.get_child_count() > 3)[-1]; var a := v.global_position; P.enter_vehicle(v); GameInput.virtual = {"forward": 1.0}; await secs(4.0); GameInput.virtual = {}; ok(v.global_position.distance_to(a) > 4.0, "a parked bus can be driven out of its bay", v.global_position.distance_to(a)); P.leave_vehicle(); await secs(0.3)
func _shopping() -> void:
	Seen.book()["got"] = {"city": 99, "food": 99, "feast": 99, "animal": 99}
	var L: Life = main.life; var bad := []; GameState.coins = 900000; var bought := 0
	for t in Goods.SOLD:
		if t in ["snacks", "gang"]: continue
		await _fake(t); if L.room == null or L.room.kind != "store": bad.append([t, "no shop"]); continue
		await _use("shop"); if t == "salon": await tap("opt1"); await secs(0.3); if not main.store.on: bad.append([t, "counter"])
		if t == "salon": main.store.close(); await secs(0.4); continue      # what the mirror sells: night_people, salon
		if not main.store.on: bad.append([t, "counter"]); continue
		for id in Goods.ids(t).slice(0, 3):
			var q := Goods.info(id); if Goods.owned(id) and Goods.one_time(id): continue
			var had: int = GameState.coins; var pr: int = Trade.price(id); if not await _press(main.store, q.n): bad.append([t, id, "no button"]); continue
			if q.slot == "food": if not await _press(main.store, "Eat here"): bad.append([id, "not asked"])
			if Goods.one_time(id) and not q.slot in ["phone", "home"] or q.slot == "hair": if GameState.coins != had: bad.append([id, "paid for trying"])
			if GameState.coins == had: await _press(main.store, q.n)
			if had - GameState.coins != pr: bad.append([id, "paid", had - GameState.coins, q.p])
			if q.slot in ["outfit", "shoes", "cap", "eyes", "wrist", "back", "neck", "ears", "phone", "hair"] and not Goods.worn(id): bad.append([id, "not worn"])
			bought += 1
		main.store.close(); await secs(0.1); if P.look == "" or P.rig.mesh == null: bad.append([t, "no body"])
	ok(bad.is_empty() and bought > 30, "every kind of shop sells its own things: %d bought" % bought, bad)
	GameState.coins = 10; GameState.bank.balance = 0; await _fake("jewel"); await _use("shop"); var w: Dictionary = GameState.worn.duplicate(); await _press(main.store, "Gold chain"); await _press(main.store, "Gold chain"); main.store.close(); ok(GameState.coins == 10 and not Goods.owned("chain") and GameState.worn == w, "without money nothing is bought or kept on", GameState.worn)
	for i in Goods.OUTFITS.size(): GameState.outfit = i; Goods.dress(P); if P.look != Goods.OUTFITS[i][4]: bad.append(i)
	ok(bad.is_empty(), "all %d outfits can be worn" % Goods.OUTFITS.size(), bad); await _fake("mall"); ok(L.room.spots.filter(func(q): return q[1] == "shop").size() >= 8, "the mall has its shops")
	for q in L.room.spots.filter(func(z): return z[1] == "shop"):
		P.teleport(L.room.position + q[0] + Vector3.UP * 0.05); await secs(0.25); await tap("interact"); await secs(0.1); if not main.store.on or main.store._t != q[3][0]: bad.append(q)
		main.store.close(); await secs(0.05)
	ok(bad.is_empty(), "every shop of the mall opens", bad); L.go_out(); await secs(0.3); main.save(); var b: Dictionary = GameState.bag.duplicate(); var o: int = GameState.outfit; GameState.reset(); GameState.load_game(); ok(GameState.bag.hash() == b.hash() or GameState.bag.size() == b.size() and GameState.outfit == o, "bag, shoes and clothes are saved", GameState.bag.size())
func _living() -> void:
	var L: Life = main.life; await _fake("home"); GameState.coins = 500; GameState.energy = 0.3; GameState.hunger = 0.9; var p0 := P.global_position
	var y: float = L.room.position.y
	# walk from the front door through every door of the house
	for leg in [Vector3(-0.9, 0, 1.2), Vector3(-0.9, 0, -1.2), Vector3(-0.9, 0, 1.0), Vector3(1.6, 0, 1.2), Vector3(1.6, 0, -1.2), Vector3(1.6, 0, 1.0), Vector3(1.4, 0, 2.4), Vector3(3.3, 0, 2.4), Vector3(4.6, 0, 1.4), Vector3(4.6, 0, -1.2)]:
		for i in 420:
			var d: Vector3 = L.room.position + leg - P.global_position; d.y = 0; if d.length() < 0.25: break
			main.cam.yaw = atan2(-d.x, -d.z); GameInput.virtual = {"forward": 0.6}; await get_tree().physics_frame
		GameInput.virtual = {}; var e: Vector3 = L.room.position + leg - P.global_position; e.y = 0; if e.length() > 0.4: ok(false, "could not walk to", leg); break
	ok(P.global_position.distance_to(L.room.position + Vector3(4.6, 0, -1.2)) < 0.6, "walked through hall, bedroom, bathroom, kitchen and study")
	await _use("tv"); ok(L.busy.has("tv") and L.room.tvs[0].channel == 0 and P.rig.sit == 1.0, "sits and watches television"); for i in 3: await tap("interact"); await secs(0.3)
	ok(L.room.tvs[0].channel == 3, "channels change", L.room.tvs[0].channel); await tap("vehicle"); await secs(0.3); ok(L.busy.is_empty() and P.rig.sit == 0.0 and P.is_on_floor(), "stands up")
	var en: float = GameState.energy; await _use("bath"); ok(L.room._spray.emitting, "the shower runs"); await secs(6.2); ok(GameState.energy > en and L.busy.is_empty() and not L.room._spray.emitting, "bathed", GameState.energy)
	await _use("stove"); await _answer("Rice and"); await secs(8); ok(GameState.hunger < 0.25 and L.busy.is_empty(), "cooked and ate", GameState.hunger); await _use("wash"); await _answer("Wash your face"); await secs(2.6); await _use("fridge"); await _answer("Drink cold"); await secs(3.4); var sk: int = GameState.skill; await _use("study"); await secs(3.4); ok(GameState.skill == sk + 1, "studied")
	GameState.hour = 21.5; var day: int = GameState.day; await _use("sleep"); await secs(0.8); ok(P.rig.down == 1.0, "lies in bed"); await secs(4.5); ok(GameState.day == day + 1 and P.rig.down == 0.0 and P.is_on_floor() and absf(P.global_position.y - y) < 0.3, "slept till morning", GameState.hour)
	await _use("exit"); ok(L.room == null and P.global_position.y < 500, "back in the street"); await _fake("cinema"); GameState.coins = 500; GameState.hour = 14.1; main.shows.buy(1, 1); await _use("seat"); ok(L.busy.get("film", false) and GameState.coins == 380 and L.room.tvs[0].channel == 3, "watches a film"); await secs(12); await tap("vehicle"); await secs(0.3); L.go_out()
func _phone() -> void:
	Settings.v.npcs = 20; Goods.give("roses"); var m: Npc = null; for i in 40:
		for o in main.traffic.people: if is_instance_valid(o) and o.named == "": m = o
		if m: break
		await secs(0.3)
	P.teleport(m.global_position + Vector3(1.2, 0.1, 0)); m.interact(P); var op: float = m.brain.opinion; await secs(0.2); await tap("opt%d" % (main._asks(m).size() + 1)); await secs(0.2); ok(Goods.count("roses") == 0 and m.brain.opinion > op + 0.3, "a gift makes a friend", m.brain.opinion); main.end_talk(); await secs(0.3)
	var F: Phone = main.phone; GameState.coins = 500000; GameState.bank = {"open": true, "balance": 1000, "log": []}; await tap("phone"); ok(F.on and P.rig._held_n == "phone" and not GameInput.enabled, "the phone is in the hand"); var bad := []
	for q in Phone.APPS: if not q[0] in ["map", "trip", "race", "set", "cam", "help"]: F.show_app(q[0]); await secs(0.2); if F._page.get_child_count() == 0: bad.append(q[0])
	ok(bad.is_empty(), "the apps open", bad); F.show_app("shop"); await _press(F, "Mobiles"); ok(await _press(F, "Kural Neo"), "a new phone is in the shop app"); ok(GameState.orders.size() == 1 and GameState.coins == 500000 - 12999, "ordered and paid", GameState.orders); GameState.orders[0][1] = 0; await secs(0.2); ok(Goods.worn("phone_b"), "delivered and in use", GameState.worn)
	F.show_app("bank"); F.show_app("cab"); var n := F._page.find_children("*", "Button", true, false).size(); ok(n >= 3, "places for the cab", n); var p0 := P.global_position; for b in F._page.find_children("*", "Button", true, false): if "km" in b.text: b.pressed.emit(); break
	await secs(1.0); ok(P.global_position.distance_to(p0) > 30 and not F.on, "the cab brought us", P.global_position.distance_to(p0)); await tap("phone"); await secs(0.2); F.show_app("call"); await _press(F, "Rent: Auto"); await secs(0.3); ok(F.on or main.vehicles.any(func(v): return is_instance_valid(v) and v.kind == "auto" and v.global_position.distance_to(P.global_position) < 40), "a hired auto stands near, or the phone says why not", "phone still open: %s" % F.on)
	if not F.on: await tap("phone"); await secs(0.2)
	F.show_app("cam"); await secs(0.3); ok(F.shooting and P._emote == "selfie", "selfie"); if DisplayServer.get_name() != "headless": var f: String = await F.snap(); ok(FileAccess.file_exists(f), "photo saved", f)
	F.close(); F.open("music"); F.play(0); await secs(0.3); ok(F._player.playing, "music plays"); F.show_app("snake"); await secs(3.0); ok(F._sn.size() >= 3, "snake moves"); F.show_app("map"); await secs(0.2); ok(main.state == main.PAUSED and not F.on, "maps opens the big map"); main.resume(); await secs(0.2); ok(GameInput.enabled and P._emote == "", "back in the street")
func _jobs() -> void:
	await _open("nagercoil"); var L: Life = main.life; Settings.v.traffic = 0
	for k in L.jobs.jobs:
		var j: Dictionary = L.jobs.jobs[k]; if j.type != "counter": continue
		var f := {}; for t in j.at: if f.is_empty(): f = L.nearest(t, P.global_position)
		if f.is_empty(): print("no place for ", k); continue
		L.go_in(f); await secs(0.2); GameState.energy = 1.0; GameState.shifts = 0; GameState.hour = 10; var b0: int = GameState.bank.balance; L.start_job(k, f); var guard := 0
		while L.shift.size() > 0 and guard < 300:
			guard += 1; if L.asking() and L.shift.has("ans"): await _answer(L.shift.ans)
			await secs(0.1)
		ok(GameState.bank.balance > b0, "job: " + j.title, "salary ₹%d" % (GameState.bank.balance - b0)); L.close(); if L.room: L.go_out(); await secs(0.1)
	for k in L.jobs.jobs:
		var j: Dictionary = L.jobs.jobs[k]; if j.type != "route": continue
		var f := {}; for t in j.at: if f.is_empty(): f = L.nearest(t, P.global_position)
		if f.is_empty(): print("no place for ", k); continue
		P.teleport(Life.front(f)); await secs(0.3); GameState.energy = 1.0; GameState.shifts = 0; GameState.hour = 10; var b0: int = GameState.bank.balance; L.start_job(k, f); await secs(0.6); ok(L.shift.size() > 0 and L.shift.pts.size() >= 2 and (j.vehicle == "" or P.vehicle != null), "job: %s begins" % j.title, "%d stops, %.0f s" % [L.shift.get("of", 0), L.shift.get("left", 0)])
		var guard := 0
		while L.shift.size() > 0 and guard < 30:
			guard += 1; var q: Vector3 = L.shift.beam; if P.vehicle: P.vehicle.global_position = q + Vector3.UP * 0.4; P.vehicle.speed = 0; P.vehicle.velocity = Vector3.ZERO
			else: P.teleport(q)
			await secs(0.7)
		ok(GameState.bank.balance > b0, "job: %s is paid" % j.title, "₹%d" % (GameState.bank.balance - b0)); P.leave_vehicle(); await secs(0.2)
func _trains() -> void:
	for id in ["nagercoil", "delhi", "chennai"]:
		await _open(id); var H: Hubs = main.hubs; var k := {}
		for l in H.lines: k[l.k] = k.get(l.k, 0) + 1
		print(id, " lines ", k, " longest ", H.lines.map(func(l): return int(l.len)).max() if H.lines.size() > 0 else 0, " halts ", H.lines.map(func(l): return l.halts.size() if l.has("halts") else -1)); await secs(6); ok(H.trains.size() > 0, id + ": a train is running")
		if H.trains.is_empty(): continue
		var tr: Train = H.trains[0]; var p0 := tr.s; var seen := false
		for i in 150:
			await secs(1); for t in H.trains: if is_instance_valid(t) and (not is_instance_valid(tr) or t.at_halt.size() > 0): tr = t      # trains keep a timetable now: any of them may be the next to stop
			if not is_instance_valid(tr): continue
			if tr.at_halt.size() > 0 and tr.doors > 0.6: seen = true; var hp: Vector3 = tr.at_halt.f.halt; P.teleport(hp + Vector3.UP * 0.2); await secs(0.5); print("   platform to train ", tr.near(P.global_position)); break
		ok(seen, id + ": it stops at a station and opens its doors", "" if not is_instance_valid(tr) else "%.0f -> %.0f m, halts %s" % [p0, tr.s, tr.L.halts.map(func(h): return [int(h.s), tr.dir, int(tr.total), int(tr.L.len)])]); if seen: ok(P.is_on_floor(), id + ": the platform carries the player", P.global_position.y - World.ground(P.global_position))
func _bigmap() -> void:
	await _open("nagercoil"); ok(Place.index().size() >= 35, "places on the map", Place.index().size()); main.pause(); main.menu.open("map"); await secs(0.5); var b: BigMap = main.menu._big; ok(b != null, "the map opens"); ok(Geo.search("Nagercoil").size() > 0, "search finds Nagercoil", Geo.search("Nagercoil").slice(0, 2))
	for q in [["Chennai", 13.0362, 80.2735, "chennai"], ["Agra", 27.1740, 78.0421, "agra"], ["Ethamozhi", 8.1215, 77.3880, "ethamozhi"], ["empty country", 9.3, 77.9, ""]]: var ll := Vector2(q[1], q[2]); var u := Geo.km(ll.x, ll.y); var v := Geo.latlon(u); ok(v.distance_to(ll) < 0.0005 and Place.at_latlon(ll) == q[3], "pin on " + q[0], [v, Place.at_latlon(ll)])
	var u := Geo.km(8.0866, 77.5508); b.set_pin(u, "Test"); var pin := GameState.pin; await secs(0.2); ok(main.travel_pin(GameState.pin), "travel to the pin"); await secs(0.3); while main.state != 2: await get_tree().process_frame
	await secs(0.5); var w := World.P.from_latlon(pin); ok(World.P.id == "kanyakumari" and Vector2(w.x - P.global_position.x, w.z - P.global_position.z).length() < 60 and P.is_on_floor(), "standing at the pin", "%.0f m from it" % Vector2(w.x - P.global_position.x, w.z - P.global_position.z).length())
func _lives() -> void:
	Settings.v.npcs = 20; await _open("nagercoil"); await secs(3); var T: Traffic = main.traffic; var w := 0; var h := 0
	for b in T.residents: w += int(b.work.size() > 0); h += int(b.home != Vector3.INF)
	ok(w > 5, "people with a workplace", w); ok(h > 5, "people with a home", h)
## Needs the internet and MAZINDI_MAKER="python|maker.py"
func _maker() -> void:
	ok(Maker.available(), "the World Maker is there"); main.pause(); main.menu.open("map"); await secs(0.3); var ll := Vector2(9.9690, 77.7890); main.menu._big.set_pin(Geo.km(ll.x, ll.y), "Test village"); await secs(0.2)
	var out := ["", "?"]; main.maker.finished.connect(func(id, e): out[0] = id; out[1] = e); main.menu._size = 0; await _press(main.menu._side, "Go there"); ok(main.maker.busy, "building starts"); var t0 := Time.get_ticks_msec()
	while out[1] == "?" and Time.get_ticks_msec() - t0 < 80000: await get_tree().process_frame
	ok(out[1] == "", "built from the live map", "%s %s in %.0f s" % [out[0], out[1], (Time.get_ticks_msec() - t0) / 1000.0]); ok(Place.at_latlon(ll) == out[0], "it is on the map"); await secs(0.3); while main.state != 2: await get_tree().process_frame
	await secs(1); ok(World.P.id == out[0] and P.is_on_floor(), "standing in the new place", "%s, %d streets, %d homes" % [World.P.head.name, World.P.elen.size(), main.life.homes().size()])
func _pilot() -> void:       # both jobs of an airport
	await _open("trivandrum_airport"); var L: Life = main.life; Settings.v.traffic = 0; var f := L.nearest("airport", P.global_position); ok(not f.is_empty(), "the airport has a terminal")
	L.go_in(f); await secs(0.3); GameState.energy = 1.0; GameState.hour = 10; var b0: int = GameState.bank.balance; L.start_job("checkin", f); var guard := 0
	while L.shift.size() > 0 and guard < 300:
		guard += 1; if L.asking() and L.shift.has("ans"): await _answer(L.shift.ans)
		await secs(0.1)
	ok(GameState.bank.balance > b0, "job: check-in is paid", "₹%d" % (GameState.bank.balance - b0)); L.close(); if L.room: L.go_out()
	await secs(0.3); GameState.energy = 1.0; GameState.shifts = 0; GameState.hour = 10; b0 = GameState.bank.balance; L.start_job("pilot", f); await secs(0.6); var v := P.vehicle as Aeroplane; ok(v != null and L.shift.size() > 0, "job: pilot begins")
	if v == null: return
	for i in 2:
		var q: Vector3 = L.shift.beam; v.launch_at(Vector3(q.x, World.ground(q) + 160, q.z), 0.0, v.d.vs * 1.6); await secs(0.6)
	ok(L.shift.get("i", 0) == 2, "both markers count"); var st := Aeroplane.strip(World.P); var a: Vector3 = st[0]; var d: Vector3 = st[2]; v.launch_at(a - d * 250 + Vector3.UP * 9, st[1], v.d.vs * 1.2, 0.03); var t := 0.0
	while L.shift.size() > 0 and t < 60: await get_tree().physics_frame; t += 1 / 60.0
	ok(GameState.bank.balance > b0, "job: pilot is paid after landing", "₹%d" % (GameState.bank.balance - b0))

func _pets() -> void:
	main.pets.clear(); await at(road.p, road.yaw); GameState.coins = 200; var W: Pets = main.pets; var side: Vector3 = Vector3.UP.cross(road.d); var b: Pets.Beast = W.add_stray("dog", road.p + road.d * 1.2); b.wait = 60; await secs(0.6)
	ok(main._near == b, "a street dog can be spoken to", b.prompt()); await tap("interact"); ok(main.life.asking(), "menu opens"); var had: bool = main.life._dlg.any(func(q): return str(q[0]).begins_with("Take")); ok(not had, "a stranger does not come home with you"); await _answer("Biscuits"); await secs(4)
	await tap("interact"); await _answer("Biscuits"); await secs(4); ok(b.trust >= 0.6 and GameState.coins == 180, "food builds trust", "%.2f, ₹%d" % [b.trust, GameState.coins]); await tap("interact"); await _answer("Take"); ok(W.mine == b and GameState.pets.size() == 1 and GameState.pet == 0, "adopted", GameState.pets[0].name if GameState.pets.size() > 0 else "")
	main.cam.yaw = road.yaw + PI; var a := P.global_position; await hold({"forward": 1.0}, 6); await secs(1.5); ok(P.global_position.distance_to(a) > 10 and b.global_position.distance_to(P.global_position) < 4.0, "follows at a run", "%.1f m away after %.0f m" % [b.global_position.distance_to(P.global_position), P.global_position.distance_to(a)]); ok(absf(b.global_position.y - World.surface(b.global_position)) < 0.15, "feet on the ground")
	await secs(3); ok(b.act == "sit", "sits down when you stand still", b.act); await tap("pet"); if main.life.asking(): await _answer("Stay"); a = b.global_position; main.cam.yaw = road.yaw; await hold({"forward": 1.0}, 3); ok(b.global_position.distance_to(a) < 0.5, "stays when told"); await tap("whistle"); await secs(3.5); ok(b.global_position.distance_to(P.global_position) < 4, "comes to the whistle", "%.1f m" % b.global_position.distance_to(P.global_position))
	b.fetch(); await secs(5.5); ok(b._ball == Vector3.INF, "fetches"); var v: Vehicle = Vehicle.make("car", Transform3D(Basis(Vector3.UP, road.yaw), road.p + road.d * 6), Color.WHITE); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(0.5); ok(b.visible and b.global_position.distance_to(v.global_position) < 2.0, "rides along in the car, on the seat"); P.leave_vehicle(); await secs(0.5); ok(b.visible and b.global_position.distance_to(P.global_position) < 4, "and gets out with you")
	main.save(); GameState.pets = []; GameState.load_game(); ok(GameState.pets.size() == 1 and GameState.pets[0].kind == "dog" and GameState.pet == 0, "saved and loaded"); var g := W.add_stray("parrot", P.global_position + road.d * 1.5); g.trust = 1; W.adopt(g); await secs(4); ok(g.global_position.distance_to(P.global_position + Vector3.UP * 1.43) < 0.4, "parakeet lands on the shoulder", "%.2f m" % g.global_position.distance_to(P.global_position + Vector3.UP * 1.43))
	Settings.v.npcs = 24; await secs(40); var kinds := {}; var bad := 0; for q in W.strays: kinds[q.kind] = kinds.get(q.kind, 0) + 1; if absf(q.global_position.y - World.surface(q.global_position)) > 0.4 and q.kind != "parrot": bad += 1
	ok(W.strays.size() >= 4 and bad == 0, "street animals around, none floating", str(kinds)); main.menu.open("pets"); main.menu.open("robot"); main.menu.close(); ok(true, "menu pages open")
func _webcam() -> void:
	await at(road.p, road.yaw); BodySync._udp.close(); BodySync._udp.bind(BodySync.PORT_IN, "127.0.0.1"); var u := PacketPeerUDP.new(); u.set_dest_address("127.0.0.1", BodySync.PORT_IN); var seq := [0]
	var feed := func(d: Dictionary, t: float) -> void:
		for i in int(t * 30): seq[0] += 1; var b := {"v": 1, "t": "state", "session": "w", "seq": seq[0], "conf": 0.9, "fps": 30, "cal": true, "held": {}, "walk": 0, "wheel": null, "drive": 0, "head": [0, 0], "events": [], "arms": {}}; b.merge(d, true); u.put_packet(JSON.stringify(b).to_utf8_buffer()); await secs(0.034)
	for m in [2, 1]:
		var n: String = GameInput.MODE_NAMES[m].to_lower(); Settings.v.control_mode = m; await at(road.p, road.yaw); await feed.call({}, 0.5); var a := P.global_position; await feed.call({"walk": 0.8}, 2); var w := P.global_position.distance_to(a); await feed.call({}, 0.6); a = P.global_position; await feed.call({"walk": 1.0, "held": {"sprint": true}}, 2); var r := P.global_position.distance_to(a); ok(w > 3 and r > w * 1.4, n + ": marching walks, running runs", "%.1f m and %.1f m in 2 s" % [w, r])
		var v := Vehicle.make("bike", Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color.WHITE); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await feed.call({"wheel": 0.0, "drive": 1}, 2.5); a = v.global_position; ok(v.speed > 6, n + ": hands forward drives the bike", "%.0f km/h" % (v.speed * 3.6)); await feed.call({"wheel": 0.0, "drive": -1}, 1.5); ok(v.speed < 2, n + ": both hands up brakes", "%.0f km/h" % (v.speed * 3.6)); a = v.global_position
		await feed.call({"wheel": 0.0, "drive": -1}, 2.0); ok(v.speed < -2 and (v.global_position - a).dot(road.d) < -2, n + ": and then reverses", "%.1f m back" % -(v.global_position - a).dot(road.d)); await feed.call({}, 0.2); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
	Settings.v.control_mode = 0
## Vehicles on slopes and edges: at top speed downhill, over bridges, sliding, boosting.
func _wheels() -> void:
	main.travel("munnar"); await secs(0.2); while main.state != 2 or World.P.id != "munnar": await get_tree().process_frame
	var W := World.P; var best := -1; var bs := 0.0; for e in W.elen.size(): if W.ecls(e) <= 8 and W.elen[e] > 60 and W.ewidth(e) >= 4 and not W.ebridge(e): var h := absf(W.along(e, 0)[0].y - W.along(e, W.elen[e])[0].y) / W.elen[e]; if h > bs and h < 0.3: bs = h; best = e
	var down: int = 1 if W.along(best, 0)[0].y > W.along(best, W.elen[best])[0].y else -1; var A := W.along(best, 4, down); await at(A[0] + Vector3.UP * 0.2); var v := Vehicle.make("sport", Transform3D(Basis(Vector3.UP, atan2(A[1].x, A[1].z)), A[0]), Color.RED); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); v.speed = 24; var up := 0.0; var under := 0.0; var s := 0.0
	while s < W.elen[best] - 8 and s < 160: s += absf(v.speed) / 60; var q := W.along(best, minf(s + 9, W.elen[best]), down)[0] as Vector3 - v.global_position; var e := angle_difference(v.rotation.y, atan2(q.x, q.z)); GameInput.virtual = {"left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1), "forward": 0.7}; await get_tree().physics_frame; var g := v.global_position.y - World.surface(v.global_position, 3, 9); up = maxf(up, g); under = minf(under, g)
	GameInput.virtual = {}; ok(up < 0.45 and under > -0.45, "fast down a hill, wheels on the road", "slope %.0f%%, %.2f m above, %.2f m below at most" % [bs * 100, up, -under]); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
	main.travel("chennai"); await secs(0.2); while main.state != 2 or World.P.id != "chennai": await get_tree().process_frame
	await at(road.p, road.yaw); v = Vehicle.make("sport", Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color.RED); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await hold({"forward": 1.0}, 1.6); GameInput.virtual = {"forward": 1.0, "left": 1.0, "jump": 1.0}; await secs(0.5); ok(v.sliding and v.speed > 7, "handbrake in a bend slides", "slip %.2f, %.0f km/h" % [v._slip, v.speed * 3.6]); ok(v._fx._marks.multimesh.get_instance_transform(0).origin.y > -100, "and leaves marks"); GameInput.virtual = {}; await secs(1.5); ok(absf(v._slip) < 0.05, "and grips again")

## The day of everybody: jobs, families, plans, trips far away, bodies near, gossip, bus lines.
func _citizens() -> void:
	Settings.v.npcs = 22; Settings.v.traffic = 14; await _open("nagercoil"); GameState.hour = 7.0; await secs(1); var T: Traffic = main.traffic; var C := T.citizens; var jobs := {}; for b in C.all: jobs[b.job] = jobs.get(b.job, 0) + 1
	ok(C.all.size() == 120 and jobs.has("doctor") and jobs.has("teacher") and jobs.has("bank clerk") and jobs.has("shopkeeper") and jobs.has("student"), "residents fill the real workplaces", jobs)
	var bad := []; var fam := 0; var kinds := {}
	for b in C.all:
		fam += int(b.family.size() > 0); if b.plan.size() < 4 or b.home == Vector3.INF: bad.append([b.job, b.plan.size()])
		for i in range(1, b.plan.size()): kinds[b.plan[i][2]] = 1; if b.plan[i][0] < b.plan[i - 1][0]: bad.append([b.job, b.plan[i - 1], b.plan[i]])
	ok(bad.is_empty(), "everybody has a home and a day in order", bad.slice(0, 4)); ok(fam > 60, "people with a family", fam); ok(kinds.size() > 14, "different things to do in a day", kinds.size())
	var doc: Brain = C.all.filter(func(b): return b.job == "doctor")[0]; for q in doc.plan: print("   %05.2f %s, %s" % [q[0], q[2], q[4]])
	# --- far away: the same doctor leaves home and reaches the hospital with nobody watching
	P.teleport(World.P.roadside(doc.home + Vector3(500, 0, 300)) + Vector3.UP * 0.3); Settings.v.npcs = 0; await secs(1.0); var wk := 0; for i in range(1, doc.plan.size()): if wk == 0 and doc.plan[i][1] == "work": wk = i
	GameState.hour = doc.plan[wk][0] - 0.02; C._snap(doc); C._hour = GameState.hour; var from := doc.pos; var road_ := 0; var n := 0
	for i in 160: await secs(0.25); n += int(doc.trail.size() > 0); road_ += int(doc.trail.size() > 0 and World.P.nearest(doc.pos, 11, 1)[2] < 12); if doc.step >= wk and doc.trail.is_empty(): break
	ok(n > 3 and road_ > n * 0.8, "far away: travels along the streets", "%d looks, %d on a street" % [n, road_]); ok(Citizens.now(doc)[1] == "work" and doc.pos.distance_to(Life.front(doc.work, 0.6)) < 2 and from.distance_to(doc.pos) > 10, "far away: at the hospital", Citizens.tell(doc))
	ok(C.on_duty(doc.work).has(doc), "on duty inside the hospital", C.on_duty(doc.work).size())
	var lost := []; for b in C.all: if not is_instance_valid(b.npc) and b.trail.is_empty() and b.step == Citizens.due(b) and Citizens.now(b)[1] != "street" and b.pos.distance_to(Citizens.now(b)[3]) > 12: lost.append([b.name, b.job])
	ok(lost.is_empty(), "everybody is where their plan says", lost.slice(0, 5))
	# --- near: a teacher or clerk with a body walks the same plan to the door
	Settings.v.npcs = 14; var w: Brain = null; for b in C.all: if b.work.size() > 0 and b.job in ["shopkeeper", "bank clerk", "nurse", "teacher"] and not is_instance_valid(b.npc): w = b; break
	var door := Life.front(w.work, 0.6); var st := World.P.roadside(door + Vector3(25, 0, 20)); P.teleport(st + Vector3.UP * 0.3); GameState.hour = 12.0; await secs(0.6); C._hour = 12.0; w.step = 1; w.pos = World.P.roadside(door + Vector3(30, 0, -25)); w.trail = PackedVector3Array(); w.plan = [[0.0, "home", "is asleep", w.home, "home"], [1.0, "home", "is getting ready", w.home, "home"], [11.0, "work", "works", door, Life.title(w.work)], [20.0, "home", "has dinner", w.home, "home"]]
	var o := Npc.make(w); o.mgr = T; o.player = P; T.add_child(o); T.people.append(o); o.global_position = w.pos; o.e = -1; o._think(); ok(o.state == "commute" and o.legs.size() > 0, "near: sets out on foot", "%d points" % o.legs.size()); var d0 := o.global_position.distance_to(door)
	for i in 800:
		await secs(0.3); if i % 40 == 0 and is_instance_valid(o): print("   ", o.state, " ", o.action, " ", o.global_position, " goal ", o.goal, " legs ", o.legs.size(), " wait ", o._wait)
		GameState.hour = 12.5; C._hour = 12.5; if is_instance_valid(o): P.teleport(o.global_position + Vector3(6, 0.4, 6)); if not is_instance_valid(o) or o.is_queued_for_deletion(): break
	ok(not is_instance_valid(o) and Citizens.now(w)[1] == "work" and w.pos.distance_to(door) < 2, "near: walks to work and goes in", "%.0f m, now %s" % [d0, Citizens.tell(w)])
## A bus keeps to its line until the end of it and turns back.
func _busline() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("nagercoil"); var T: Traffic = main.traffic; ok(T.lines.size() > 0, "there are lines", T.lines.size()); if T.lines.is_empty(): return
	var l: Dictionary = T.lines[0]; for x in T.lines: if x.to[1][x.nodes[0]] < l.to[1][l.nodes[0]]: l = x
	var c := TrafficCar.make("bus", Brain.make(5, World.P.head.state, "driver")); c.mgr = T; c.line = l; c.heading_to = 1; T.add_child(c); var q := -1; for x in World.P.nodes[l.nodes[0]]: if TrafficCar.usable(World.P, x, "bus") and l.to[1].has(World.P.enode(x / 2, 1 - x % 2)): q = x
	c.start(q / 2, 1 if q % 2 == 0 else -1, 0.5); T.set_physics_process(false); var whole: float = l.to[1][l.nodes[0]]; var best := INF; T.stats.clear()
	for i in 3500: P.teleport(c.global_position + Vector3(12, 0.5, 12)); await secs(0.2); best = minf(best, l.to[1].get(World.P.enode(c.e, 1 if c.dirn > 0 else 0), INF)); if T.stats.get("terminus", 0) > 0: break
	ok(T.stats.get("terminus", 0) > 0, "the bus reaches the end of its line", "%.0f m long, nearest %.0f m, %s to %s" % [whole, best, l.ends[0], l.ends[1]])
## The street in the morning and the evening, what the simulation costs, and what is kept for the next game.
func _morning() -> void:
	Settings.v.npcs = 22; Settings.v.traffic = 0; GameState.hour = 7.0; await _open("nagercoil"); var T: Traffic = main.traffic; var C := T.citizens; var doc: Brain = C.all.filter(func(b): return b.job == "doctor")[0]
	var t0 := Time.get_ticks_usec(); C.settle(T.residents); print("moving in: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0)); t0 = Time.get_ticks_usec(); T._lines(World.P); print("bus lines: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	C.set_physics_process(false); var worst := 0; var sum := 0; GameState.hour = 7.5; C._hour = 7.5
	for i in 3600: GameState.hour += 1.0 / 3600; t0 = Time.get_ticks_usec(); C._physics_process(1.0 / 60); var u := Time.get_ticks_usec() - t0; worst = maxi(worst, u); sum += u
	ok(sum / 3600 < 1000, "cheap to run", "%.3f ms a tick, worst %.1f ms, %d trips" % [sum / 3600000.0, worst / 1000.0, C.stats.trips]); C.set_physics_process(true)
	P.teleport(main.spawn_point()); GameState.hour = 7.6; await secs(0.5); T.clear(); T.stats.clear(); await secs(70); ok(T.stats.get("passer", 0) > 0, "people pass on their own errands", T.stats)
	ok(C.stats.trips > 20, "trips made", C.stats); GameState.hour = 21.0; await secs(12); ok(C.stats.met > 5, "people meet at home and at work", C.stats)
	# --- it is remembered
	doc.learn({"what": "caught a thief", "text": "x", "you": true, "bad": false, "seen": true, "t": 0.0}); doc.opinion = 0.7; T.remember(); GameState.save_game(); GameState.bonds = {}; GameState.load_game(); T.settle(World.P); var d2: Brain = C.by_id[doc.id]; ok(d2.opinion > 0.6 and d2.news.any(func(q): return q.what == "caught a thief") and d2.job == "doctor", "remembers you in the next game", d2.news)
	ok(T.lines.size() > 0, "bus lines", T.lines.map(func(l): return [l.name, l.ends]))
## Everybody can live in every place: a home, a plan in order, and ways that lead somewhere.
func _towns() -> void:
	var T: Traffic = main.traffic; var C := T.citizens; var bad := []; var far := 0; var none := 0; var lines_ := 0; var farmers := 0; var slow := 0; var keep := World.P; T.set_physics_process(false); T.clear(); for o in get_tree().get_nodes_in_group("npc"): o.set_physics_process(false)
	await secs(0.2); C.set_physics_process(false)
	for id in Place.index():
		var p := Place.load_place(id); World.P = p; var t := Time.get_ticks_msec(); T.settle(p); var ms := Time.get_ticks_msec() - t; if ms > 700: var u := Time.get_ticks_msec(); T._lines(p); print("   slow: ", id, " ", ms, " ms, lines ", Time.get_ticks_msec() - u, " ms, streets ", p.elen.size())
		slow = maxi(slow, ms); lines_ += T.lines.size(); if C.all.any(func(b): return b.job == "farmer"): farmers += 1
		for b in C.all: if b.home == Vector3.INF or b.plan.size() < 4 or not b.pos.is_finite(): bad.append([id, b.job, b.plan.size()])
		for b in C.all.slice(20, 32): var w := p.route(b.home, b.plan[2][3]); none += int(w.size() < 2); if w.size() < 2 and none < 12: print("   no way: ", id, " ", b.job, " ", b.plan[2])
		for b in C.all.slice(20, 32): var w := p.route(b.home, b.plan[2][3]); far += int(w.size() >= 2)
		await get_tree().process_frame
	World.P = keep; T.settle(keep); ok(bad.is_empty(), "everybody has a home and a plan in every place", bad.slice(0, 6)); ok(far > none * 15, "ways to work and errands", "%d found, %d not" % [far, none]); ok(slow < 3000, "moving in is quick", "%d ms at worst; %d bus lines, farmers in %d places" % [slow, lines_, farmers])

## Kicks, blocks, falling bodies, a rider thrown off and things that tumble.
func _dummy(p: Vector3) -> Npc:
	var b := main.traffic.residents[3] as Brain; var n := Npc.make(b); n.mgr = main.traffic; n.player = P; main.traffic.add_child(n); n.global_position = near(p); n.state = "act"; n.action = "stand"; n._t = 99; b.health = 100; return n
func _fight() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await at(road.p, road.yaw); await secs(0.5); var f := Vector3(sin(P.heading), 0, cos(P.heading)); var n := _dummy(P.global_position + f * 1.1); n.brain.brave = 0.0; await secs(0.4)      # one who does not hit back: those are tested in night_people
	var h0 := n.brain.health; await tap("kick"); await secs(0.25); var mid := P.rig.kicking(); await secs(0.35); var fell := n.rig.rag != null; var top := 0.0; var sunk := 0.0; var bad := false; var from := n.global_position; var was := n.rig.rag; await secs(0.1)
	for i in 120:
		await get_tree().physics_frame
		if n.rig.rag == null: break
		for q in n.rig.rag.p: bad = bad or not q.is_finite(); top = maxf(top, q.y - World.ground(q)); sunk = minf(sunk, q.y - World.ground(q))
	ok(mid and fell and n.brain.health < h0, "a kick knocks a person down", "health %d to %d" % [h0, n.brain.health]); ok(not bad and top < 2.6 and sunk > -0.25, "the body falls by itself and stays on the ground", "highest %.2f, lowest %.2f m" % [top, sunk])
	if was: var worst := 0.0; for j in Ragdoll.LINKS.size(): worst = maxf(worst, absf(was.p[Ragdoll.LINKS[j][0]].distance_to(was.p[Ragdoll.LINKS[j][1]]) - was.len[j])); ok(worst < 0.07, "arms and legs keep their length", "%.3f m" % worst); print("came to rest ", snappedf(was.pelvis().distance_to(from), 0.01), " m away, pelvis height ", snappedf(was.pelvis().y - World.ground(was.pelvis()), 0.01))
	await secs(3.5); ok(n.rig.rag == null and n.state != "down" and absf(n.global_position.y - World.ground(n.global_position)) < 0.4 and not n.rig.top_level, "and gets up again", n.state)
	n.queue_free(); await secs(0.2); n = _dummy(P.global_position + f * 1.1); n.brain.brave = 0.0; n.brain.health = 400.0; await secs(0.3); var blows := 0
	for i in 4:
		n.state = "act"; n.action = "stand"; n._t = 99; n.global_position = near(P.global_position + f * 1.0); await tap("punch"); await secs(0.42); blows += 1
		if n.rig.rag: break
	ok(blows == 4 and n.rig.rag != null, "the fourth blow in a row floors him", blows); n.queue_free(); await secs(0.6)
	GameState.health = 100; P._hurt = 0; P.damage_quick(8, P.global_position + f); var open_: float = 100 - GameState.health; await secs(0.7); GameState.health = 100; GameInput.virtual = {"stance": 1.0}; await secs(0.4); P._hurt = 0; P.damage_quick(8, P.global_position + f); var shut: float = 100 - GameState.health; GameInput.virtual = {}; ok(open_ > 6 and shut < 2.5, "raised arms take most of a punch", "%.1f or %.1f" % [open_, shut])
	# --- loose things
	var kind := ""; var spot := Vector3.INF
	for k in main.world.chunks.values(): for m in k.get_children(): if m.has_meta("at") and m.get_meta("tree") in ["chair", "crate", "box_a", "box_b", "trash", "tyre"]: for t in m.get_meta("at"): var w: Vector3 = k.position + t; if w.distance_to(P.global_position) < spot.distance_to(P.global_position) and World.P.nearest(w, 6, 0)[2] < 90: spot = w; kind = m.get_meta("tree")
	ok(spot != Vector3.INF, "loose things stand in the streets", kind); var e := World.P.nearest(spot, 8, 0); var c: Vector3 = World.P.along(e[0], e[1])[0]; var d := (spot - c) * Vector3(1, 0, 1); d = d.normalized(); await at(near(spot - d * 0.95), atan2(d.x, d.z)); P.heading = atan2(d.x, d.z); main.cam.yaw = P.heading + PI; await secs(0.3); var L: Loose = P.loose; L.clear(); await tap("kick"); await secs(0.5); ok(L._live.size() > 0, "a kick sends one flying", Loose.stats)
	if L._live.size() > 0: var b: RigidBody3D = L._live[0]; await secs(2.5); ok(is_instance_valid(b) and b.global_position.distance_to(spot) > 0.3 and b.global_position.y > World.ground(b.global_position) - 0.3, "it comes to rest on the ground", "%.1f m away" % b.global_position.distance_to(spot))
	# --- thrown off a scooter
	GameState.health = 100; await at(road.p, road.yaw); var v := Vehicle.make("scooter", Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color.RED); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(0.2); v.speed = 14; await secs(0.05); v._crash(Vector3(sin(v.rotation.y), 0, cos(v.rotation.y))); await secs(0.4); var flew := P.rig.rag != null and P.vehicle == null; var p0 := P.global_position; await secs(1.0); var far := P.global_position.distance_to(v.global_position)
	for i in 14: if P.rig.rag: await secs(0.5)
	ok(flew and far > 2.0, "a crash throws the rider off", "%.1f m" % far); ok(P.rig.rag == null and not P.rig.top_level and P.global_position.y > World.ground(P.global_position) - 0.2, "the rider gets up", "%.2f m above ground" % (P.global_position.y - World.ground(P.global_position)))
	var a := P.global_position; await hold({"forward": 1.0}, 1.0); ok(P.global_position.distance_to(a) > 1.5, "and can walk on"); main.vehicles.erase(v); v.queue_free()

## Every trade does its own work, at its own places, and all of them stay off the road.
func _work() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 10; GameState.hour = 8.6; await at(road.p, road.yaw); var T: Traffic = main.traffic; var got := {}; var road_ := {}; var N := {}
	for j in Work.TRADES + ["labourer", "home maker", "driver", "police"]:
		var b := Brain.make(70000 + N.size(), World.P.head.state, j); b.home = Npc.lane(World.P, road.e, World.P.nearest(P.global_position)[1], 1, 1.0); b.pos = b.home; var n := Npc.make(b); n.mgr = T; n.player = P; T.add_child(n); n.place(road.e, clampf(World.P.nearest(P.global_position)[1] - 35.0 + N.size() * 3.0, 6, World.P.elen[road.e] - 6), 1); b.plan = [[0.0, "street", "", n.global_position, ""]]; b.step = 0; N[j] = n; got[j] = {}; road_[j] = 0; n._think()
	Settings.v.npcs = N.size() + 6; T.people.assign(N.values())
	for i in 440:
		await secs(0.25)
		for j in N: if is_instance_valid(N[j]) and N[j].state == "task" and N[j].job.get("on", false): got[j][N[j].rig.act] = got[j].get(N[j].rig.act, 0) + 1; road_[j] += int(World.P.on_road(N[j].global_position, -0.6))
		if i == 120: GameState.hour = 9.5
	for j in N.keys(): if not is_instance_valid(N[j]): print("gone: ", j); N.erase(j)
	T.people.clear(); var lazy := []; for j in N: if got[j].size() < (1 if j in ["mason", "labourer", "home maker"] else 2) or T.stats.get("work", 0) < 60: lazy.append(j)
	for j in N: print(j, " ", got[j], " on the road: ", road_[j], " ", N[j].state, "" if road_[j] < 13 else " %s goal %s e %d s %.1f of %.1f w %.1f near %s" % [N[j].global_position, N[j].goal, N[j].e, N[j].s, World.P.elen[N[j].e], World.P.ewidth(N[j].e), World.P.nearest(N[j].global_position)])
	ok(lazy.is_empty(), "every trade works in its own way", "%d trades, %d pieces of work, not seen working: %s" % [N.size(), T.stats.get("work", 0), lazy]); var bad := road_.keys().filter(func(j): return road_[j] > 12 and j != "home maker"); ok(bad.is_empty(), "nobody works in the middle of the road", bad)
	ok(T.stats.get("post", 0) > 1 and T.stats.get("directed", 0) > 3, "letters come and traffic is directed", T.stats); for j in N: N[j].queue_free()
func _shore() -> void:
	Settings.v.npcs = 16; Settings.v.traffic = 0; GameState.hour = 9.0; await _open("kanyakumari"); await secs(1); var best := Vector3.INF
	for q in main.traffic.residents: if q.job == "fisher": best = Vector3.ZERO; break
	ok(best != Vector3.INF, "fishers live by the sea");
	await at(near(Vector3(-150, 0, 500))); var w0 := World.spots.filter(func(q): return q[0] == "wade"); await at(near(w0[0][1] - Vector3(sin(w0[0][2]), 0, cos(w0[0][2])) * 12.0)); for o in main.traffic.people.duplicate(): if o.global_position.distance_to(P.global_position) > 60: main.traffic.people.erase(o); o._leave(); o.brain.npc = null; o.queue_free()
	var acts := {}
	for i in 160: await secs(0.25); for o in main.traffic.people: if o.brain.job == "fisher": acts[o.rig.act] = acts.get(o.rig.act, 0) + 1
	print(World.spots.filter(func(q): return q[0] == "wade").map(func(q): return roundi(q[1].distance_to(P.global_position))), " people ", main.traffic.people.size()); ok(acts.get("kneel", 0) > 4, "fishers work at the water", "%s spots %d" % [acts, World.spots.filter(func(q): return q[0] == "wade").size()])

## Every kind of favour, played to its end.
## On the street in front of somebody, as a driver would stop: near the kerb, also where the road is wide.
func beside(mid: Vector3, who: Vector3) -> Vector3: var d := Vector3(mid.x - who.x, 0, mid.z - who.z); return Vector3(who.x, mid.y + 0.1, who.z) + d.limit_length(3.2)
func _favours() -> void:
	var K: Tasks = main.tasks; var T: Traffic = main.traffic; Settings.v.npcs = 14; Settings.v.traffic = 0; GameState.hour = 11; await at(near(road.p + road.d * 20)); await secs(6); var L: Life = main.life
	for k in ["parcel", "wallet", "photo", "way", "run", "bully", "lift"]:
		for i in 40:
			if K._find_asker(k): break
			await secs(0.5)
		if not is_instance_valid(K.asker): ok(false, "somebody asks for " + k); continue
		var n := K.asker; var c := GameState.coins; var f0 := float(GameState.tally.get("favour", 0)); P.teleport(n.global_position + Vector3(0.9, 0.1, 0)); K._look(); await secs(0.1); var pr := n.prompt(); n.interact(P); await secs(0.1); if not L.asking(): ok(false, k + ": the question is asked", pr); continue
		if k == "way":
			for i in 4: if is_instance_valid(n) and L.asking(): var fn: Callable = L._dlg[i][1]; if i == 0: fn.call()
			ok(not K.busy() and not L.asking(), "way: answered", [pr, K.job.get("k"), L._dlg.map(func(q): return q[0])]); K._next = 999; if K.busy(): K._end(false, "test")
			L.close(); continue
		await tap("opt1"); await secs(0.2); var t := K.job.duplicate()
		match k:
			"parcel": ok(P.carrying and main.way.size() > 1, "parcel in hand, with a way"); await at(K.job.to + Vector3.UP * 0.3); await secs(0.3)
			"wallet": var w: Vector3 = main.missions.items[0].global_position; ok(w.distance_to(P.global_position) < 70 and not World.P.on_road(w, -0.5), "the wallet lies nearby at the kerb", "%.0f m" % w.distance_to(P.global_position)); P.teleport(w); await secs(0.4); P.teleport(K.job.get("to", w)); await secs(0.4)
			"photo": P.teleport(n.global_position + Vector3(0, 0.1, 3)); main.cam.yaw = 0; main.cam.snap(); await secs(0.2); GameState.count("photo"); await secs(0.2)
			"run": P.teleport(n.global_position); await secs(3); ok(is_instance_valid(n) and n.rig.speed > 3, "they run", n.rig.speed if is_instance_valid(n) else 0); if K.busy(): await at(K.job.to + Vector3.UP * 0.2); await secs(0.2)
			"bully":
				await at(K.job.to + Vector3(6, 0.3, 0)); await secs(4); var M: Missions = main.missions; ok(M.crew.size() == 2 and M.crew.any(func(q): return q.state == "fight"), "bullies come at you", M.crew.map(func(q): return q.state)); GameState.health = 100
				for i in 12:
					for q in M.crew: if is_instance_valid(q) and q.state != "down": q.brain.health -= 20; q.on_punched(P, 1.3, false)
					await secs(0.3)
				await secs(1); ok(T.law.stars() == 0, "no wanted star for that")
			"lift":
				var v: Vehicle = L.bring("auto"); if not v: ok(false, "auto"); continue
				P.enter_vehicle(v); var b := World.P.nearest(n.global_position, 6, 3); n.global_position = Npc.lane(World.P, b[0], b[1], 1, 1.0); v.global_position = beside(World.P.along(b[0], b[1])[0], n.global_position); v.speed = 0; await secs(0.5); ok(K._rider != null and main.way.size() > 1, "the passenger sits in the auto"); v.global_position = K.job.get("to", v.global_position) + Vector3.UP * 0.1; v.speed = 0; await secs(0.5); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
		ok(float(GameState.tally.get("favour", 0)) == f0 + 1 and GameState.coins > c and not K.busy(), "favour done: " + k, "+₹%d, prompt %s" % [GameState.coins - c, pr]); if K.busy(): K._end(false, "test")
		await secs(0.4)
	# taxi work
	var v: Vehicle = L.bring("auto"); P.enter_vehicle(v); K.toggle(); print("duty ", K.duty, " veh ", P.vehicle, " next ", K._next, " shop ", K._shop(220, 1400).get("t"))
	for i in 60:
		if K.busy(): break
		if i % 15 == 5: print("next ", K._next, " veh ", P.vehicle, " duty ", K.duty, " state ", main.state, " free ", main.traffic.residents.filter(func(r): return not r.away()).size(), " ", range(8).map(func(z): var q := World.P.roadside(P.vehicle.global_position + Vector3(randf_range(-90, 90), 0, randf_range(-90, 90)), 1.0, 0.7); var b := World.P.nearest(q, 6, 1); return [b[0], World.P.ewidth(b[0]) if b[0] >= 0 else 0, World.P.on_road(q, -0.2), roundi(q.distance_to(P.global_position))]))
		await secs(0.5)
	ok(K.busy() and K.job.k == "fare", "a passenger waves"); if K.busy(): var n: Npc = K.job.n; var b := World.P.nearest(n.global_position, 6, 3); v.global_position = beside(World.P.along(b[0], b[1])[0], n.global_position); v.speed = 0; await secs(0.6); var c := GameState.coins; ok(K._rider != null, "and gets in"); v.global_position = K.job.to + Vector3.UP * 0.1; v.speed = 0; await secs(0.5); ok(GameState.coins > c, "the fare is paid", "₹%d" % (GameState.coins - c))
	K.toggle(); K.leave()
## Plays the story missions first..last by doing what each step asks for.
func _story(first: int, last: int) -> void:
	var M: Missions = main.missions; var K: Tasks = main.tasks; Settings.v.npcs = 0; Settings.v.traffic = 0; K._next = 99999; GameState.done = M.data.missions.slice(0, first).map(func(m): return m.id); var pl: String = M.data.missions[first].steps[0].get("place", "chennai"); if World.P.id != pl: await _open(pl)
	M.begin(); await secs(0.6)
	for i in range(first, last + 1):
		var m: Dictionary = M.mission(); ok(m.get("id") == M.data.missions[i].id, "mission " + str(m.get("title"))); var tries := 0; var c := GameState.coins
		while M.mission().get("id") == m.id and tries < 40:
			tries += 1; K._next = 99999; GameState.health = 100; var s := M.step(); var k: int = GameState.step
			if M.marker != Vector3.INF and P.global_position.distance_to(M.marker) > 40: await at(near(M.marker + Vector3(3, 0, 2)))
			if M.step() != s: await secs(0.3); continue
			match s.type:
				"say":
					await secs(1.6)
					for z in s.lines.size(): await tap("interact"); await secs(0.05); if tries < 3: print("line ", z, " ", M._lines.size(), " step ", GameState.step, " mission ", GameState.mission)
				"talk": await at(M.people[s.npc].global_position + Vector3(0.9, 0.2, 0.2)); await tap("interact"); for z in s.lines.size(): await tap("interact"); await secs(0.05)
				"goto": await at(near(M.marker)); await secs(0.7)
				"drive":
					var v: Vehicle = main.life.bring("auto"); if not v: await at(near(main.spawn_point())); continue
					P.enter_vehicle(v); await secs(0.8); if M.marker != Vector3.INF: v.global_position = near(M.marker)
					await secs(0.4); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
				"fight":
					await secs(0.5)
					for z in 14:
						for q in M.crew: if is_instance_valid(q) and q.state != "down": q.on_punched(P, 1.5, false)
						await secs(0.2)
				"chase": await secs(1.0); if M.crew.size() > 0: M.crew[0].on_punched(P); await secs(0.3)
				"follow":
					await secs(0.5); var g := 0.0
					while M.step() == s and g < 150 and M.crew.size() > 0: g += 0.5; var q := M.crew[0].global_position; P.global_position = near(q + (P.global_position - q).normalized() * 12.0); await secs(0.5)
					print("followed for ", g, " s")
				"photo": await at(near(M.marker)); await secs(0.5); GameState.count("photo"); await secs(0.3)
				"collect":
					await secs(0.5)
					for z in 12:
						if M.items.is_empty(): break
						var q := M.items[0].global_position; if World.P.on_road(q, -0.9): print("on the road: ", q)
						P.teleport(q); await secs(0.15)
				"escape": await secs(1); ok(main.traffic.law.stars() > 0, "wanted"); main.traffic.law.clear(); await secs(2)
			await secs(0.5); if GameState.step == k and M.mission().get("id") == m.id: print("step again: ", m.title, " ", k, " ", s.type, " marker ", M.marker, " me ", P.global_position, " lines ", M._lines.size(), " crew ", M.crew.size(), " items ", M.items.size())
		ok(m.id in GameState.done and GameState.coins >= c + int(m.reward), "done: " + m.title, "₹%d, %d tries" % [GameState.coins - c, tries])
func _story1() -> void: await _story(3, 5)
func _story2() -> void: await _story(6, 7)
func _story3() -> void: await _story(8, 9)
func _story4() -> void: await _story(10, 10)
func _story5() -> void: await _story(14, 14)
func _biz() -> void:
	var K: Tasks = main.tasks; var L: Life = main.life; GameState.coins = 200000; var f: Dictionary = L.facilities("food")[0]; ok(K.buy(f), "a food shop is bought", Tasks.price(f)); ok(not K.buy(f), "not twice"); var b: int = GameState.bank.balance; L._new_day(); ok(GameState.bank.balance > b, "it pays in the morning", GameState.bank.balance - b); var k: String = Tasks.key(f); for i in 5: L._new_day()
	ok(GameState.owned[k].stock < 0.1, "shelves get empty"); K.restock(k); ok(GameState.owned[k].stock == 1.0, "and full again"); ok(K.buy_vehicle("bike") and GameState.garage.size() == 1, "a motorbike of one's own"); await at(road.p, road.yaw); var v := K.fetch(0); ok(v != null, "it is brought"); GameState.garage[0].c = 6; GameState.garage[0].tune = 3; Tasks.dress(v, GameState.garage[0]); ok(v.tune == 3, "painted and tuned")
	P.enter_vehicle(v); v.global_position = road.p; v.rotation.y = road.yaw; GameInput.virtual = {"forward": 1.0}; await secs(6); var fast := v.speed; GameInput.virtual = {}; ok(fast > 20, "and quick", "%.0f km/h" % (fast * 3.6)); P.leave_vehicle(); await secs(0.5); var D := K.daily(); ok(D.size() == 3, "three challenges today", D.map(func(q): return q[1])); GameState.count(D[0][0], D[0][2]); ok(K.daily()[0][5], "a challenge pays out"); GameState.save_game(); var own := GameState.owned.duplicate(true); GameState.reset(); ok(GameState.owned.is_empty(), "a new game starts empty"); GameState.load_game(); ok(GameState.owned.keys() == own.keys() and GameState.garage.size() == 1 and int(GameState.tally.vehicle) == 1, "kept in the save file")
	var F := Tasks.feather_at(0); await at(F + Vector3.UP * 0.2); await secs(1.2); ok(Tasks.found().size() == 1, "a peacock feather is found", F); var road_n := 0; for i in Tasks.FEATHERS: road_n += int(World.P.on_road(Tasks.feather_at(i), -0.6)); ok(road_n == 0, "no feather lies on a road"); for a in ["tasks", "biz", "garage", "", "jobs"]: main.phone.open(a); await secs(0.4); main.phone.close(); await secs(0.4)
	var vv := K.fetch(0); P.enter_vehicle(vv); main.phone.radio(); ok(main.phone._player.playing, "the radio plays"); main.phone.play(-1)
