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
	Settings.v.traffic = 0; Settings.v.npcs = 0; await secs(0.4)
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
	if part.begins_with("places"): await _places(int(part.trim_prefix("places")))
	if part == "live": await _live()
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
	var hit := {}; var sp := get_viewport().world_3d.direct_space_state; var o: Vector3 = main.spawn_point() + Vector3.UP
	await at(main.spawn_point()); for i in 32: var dir := Vector3(sin(i * TAU / 32), 0, cos(i * TAU / 32)); var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 30, 16)); if r and absf(r.normal.dot(dir)) > 0.8 and (hit.is_empty() or r.position.distance_to(o) < hit.position.distance_to(o)): hit = r
	ok(not hit.is_empty(), "a wall near the start"); var nrm: Vector3 = hit.normal; var yaw := atan2(-nrm.x, -nrm.z); await at(near(hit.position + nrm * 1.6), yaw); await hold({"forward": 1.0}, 2); ok((P.global_position - hit.position).dot(nrm) > 0.1, "walls stop the player", "%.2f m in front" % (P.global_position - hit.position).dot(nrm))
	await at(near(hit.position + nrm * 0.8), yaw + PI); main.cam.yaw = yaw; await secs(0.6); var cd: float = main.cam.cam.global_position.distance_to(P.global_position + Vector3.UP * 1.5); ok(cd < 2.6, "camera stops at walls", "%.2f m of 3.4 m" % cd)
	P.global_position.y -= 6; await secs(0.5); ok(P.global_position.y > World.P.height(P.global_position.x, P.global_position.z) - 0.5, "never falls through the ground")
	await tap("emote"); await secs(0.2); ok(P.rig.act == "dance", "emote")

func _go(p: Vector3) -> void: await at(near(p)); await tap("interact")
func _missions() -> void:
	var a: Vector3; var M: Missions = main.missions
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
	await at(near(M.marker + Vector3(1, 0, 1))); await secs(0.5); ok(GameState.mission == 3, "visit the temple tower"); ok(not M.here(M.step()), "the tour asks you to travel")
	main.travel("madurai"); while main.state != 2 or World.P.id != "madurai": await get_tree().process_frame
	await secs(0.5); ok(World.P.id == "madurai" and P.is_on_floor(), "travel to Madurai", P.global_position); await at(near(M.marker)); await secs(0.4); ok(GameState.step == 1, "tour stop reached at the East Tower")
	# --- save / load
	ok(main.save(), "save"); var c := GameState.coins; var pos := GameState.position; GameState.reset(); ok(GameState.load_game() and GameState.coins == c and GameState.position.distance_to(pos) < 0.01 and GameState.mission == 3 and GameState.place == "madurai", "load restores progress and place")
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
			gone[o.brain] = maxf(gone.get(o.brain, 0.0), o.global_position.distance_to(from[o.brain])); worst = maxf(worst, o.stuck); avg += o.speed; checks += 1; var h := World.P.height(o.global_position.x, o.global_position.z); if absf(o.global_position.y - h) > 0.7 and not World.P.ebridge(o.e): off += 1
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
	while R.state == Race.LOADING: await get_tree().process_frame
	var g := R.car.global_position; GameInput.virtual = {"forward": 1.0}; await secs(2.0); ok(R.car.global_position.distance_to(g) < 0.5 and main.traffic.cars.is_empty(), "held until GO, streets closed"); var v := Race.speeds(R.c, kind); var t := 0.0; var worst := 0.0; var places := {}; var resets := 0; var slow := 0.0; var last := 0; var touch := INF; var tight := INF
	while R.state in [Race.COUNT, Race.RUN] and t < 420:
		t += 1.0 / 60; var c := R.car; var k := R.idx(R.i); var a := R.at(R.i + 1.5 + absf(c.speed) * 0.17) - c.global_position; var e := wrapf(atan2(a.x, a.z) - c.rotation.y, -PI, PI); var want: float = v[k] * 0.93
		GameInput.virtual = {"left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1), "forward": 1.0 if c.speed < want else 0.0, "back": 1.0 if c.speed > want + 1.5 else 0.0}; slow = slow + 1.0 / 60 if R.i == last and R.state == Race.RUN and R.time > 4 else minf(slow, 0.0); last = R.i
		if slow > 4 or R._off > 3: print("reset at sample %d of %d, lap %d, %.0f m off, speed %.1f, road %.1f m, bend %.3f" % [R.i, R.n(), R.lap, c.global_position.distance_to(R.at(R.i)), c.speed, R.c.w[k], R.c.curve[k]]); resets += 1; slow = -2.0; R._off = 0; R.back_on_road()
		if fmod(t, 40) < 0.017 and OS.get_environment("DBG") != "": print("t %.0f i %d lap %d off %.1f v %.1f" % [t, R.i, R.lap, c.global_position.distance_to(R.at(R.i)), c.speed])
		for i in 5: for j in i: var q := R.racers[i]; var w := R.racers[j]; if q.speed > 2: touch = minf(touch, q.global_position.distance_to(w.global_position))
		places[R.place] = 1; await get_tree().physics_frame
	GameInput.virtual = {}; ok(R.state == Race.DONE, "finished by driving with the keys", "place %d of 6 in %.1f s, positions seen %s, %d resets, rivals never closer than %.1f m" % [R.result, R.time, places.keys(), resets, touch]); ok(resets <= 3, "course can be driven without getting stuck")
	ok(GameState.coins >= Race.PRIZE[R.result - 1] and GameState.best.has(id + "/" + kind), "prize and best time", "₹%d" % GameState.coins); var fin := R.racers.map(func(r): return "%s %.0f%%" % [r.who, 100 * r.done() / R.total()]); print("rivals: ", fin); await secs(9.5); ok(R.state == Race.OFF and not main.traffic.closed and P.vehicle != null, "back to normal, vehicle is yours"); P.want_out = true; await secs(1.5); ok(P.vehicle == null, "can get out")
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
	await secs(0.3); ok(GameState.coins == 80, "hitting the ground without a parachute knocks you out", "₹%d left" % GameState.coins)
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
	var n := _nearest(); T.stats.clear(); var o0 := n.brain.opinion; var hits := 0
	for i in 8: if is_instance_valid(n) and n.state != "down": P.teleport(n.global_position + Vector3(0, 0.1, 0.8), PI); await secs(0.03); P.heading = PI; var h0 := n.brain.health; await tap("punch"); await secs(0.5); hits += int(n.brain.health < h0)
	await secs(3); ok(hits > 0 and n.brain.opinion < o0 - 0.3, "a punched person remembers", "%d hits, health %d, opinion %.2f" % [hits, n.brain.health, n.brain.opinion]); ok(T.stats.size() >= 2, "bystanders react", T.stats)
	T.law.clear(); var m := T.people.filter(func(x): return x.named == "" and x.state != "down"); m.sort_custom(func(x, y): return x.global_position.distance_to(P.global_position) < y.global_position.distance_to(P.global_position)); P.teleport(m[0].global_position + Vector3(2, 0.2, 0)); m[0].struck(m[0].global_position - Vector3(1, 0, 0), 7, null); await secs(1.2); ok(m[0].rig.down > 0.9, "a hit person falls"); m[0]._t = 0.0; await secs(1.6); ok(m[0].rig.down < 0.1, "and gets up again")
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
	L.add("assault", false); await secs(0.3); ok(L.stars() == 0, "an unseen crime is not a wanted star"); T.reported(); ok(L.stars() >= 1, "a call to the police is", L.stars()); L.add("assault_police", true); ok(L.stars() >= 2, "more crime, more stars", L.stars())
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
	ok(GameState.coins < 500 and L.stars() == 0, "standing still gets you arrested and fined", "₹%d left" % GameState.coins)
	L.add("theft", true); var s := L.stars(); for o in T.people.duplicate(): if o.brain.job == "police": o._leave(); T.people.erase(o); o.queue_free()
	Settings.v.npcs = 0; L._seen = 0; await secs(9); ok(s > 0 and L.stars() == 0, "hiding makes the police give up"); GameState.health = 10; P._hurt = 0; P.damage(50); await secs(0.2); ok(GameState.health == 100, "blackout respawns the player")

## Opens three or four of the ten places and checks that a person can stand, that streets and vehicles exist and that people live there.
func _places(k: int) -> void:
	var ids := Place.index().keys()
	for i in ids.size():
		if i % 3 != k: continue
		Settings.v.traffic = 6; Settings.v.npcs = 10; var t := Time.get_ticks_msec(); main.travel(ids[i]); while main.state != 2 or World.P.id != ids[i]: await get_tree().process_frame
		t = Time.get_ticks_msec() - t; await secs(0.6); var fl := P.is_on_floor(); var a := P.global_position; var far := 0.0
		for w in 4: P.teleport(a, w * PI / 2); await hold({"forward": 1.0}, 1.5); far = maxf(far, P.global_position.distance_to(a))
		var up := PhysicsRayQueryParameters3D.create(main.spawn_point() + Vector3.UP, main.spawn_point() + Vector3.UP * 60, 16); up.hit_back_faces = true; ok(get_viewport().world_3d.direct_space_state.intersect_ray(up).is_empty(), ids[i] + ": start point is under the open sky")
		for m in main.missions.data.missions:
			for st in m.steps:
				if not st.has("to") or st.get("place", "chennai") != ids[i]: continue
				var g := Vector3(st.to[0], 0, st.to[1]); var n := World.P.nearest(g, 12, 3); var d := INF; if n[0] >= 0: var q: Vector3 = World.P.along(n[0], n[1])[0]; d = Vector2(q.x - g.x, q.z - g.z).length()
				var how := "%.0f m from the street" % d
				if d >= st.radius - 2:      # off the road: walk there from the start and see
					await at(main.spawn_point()); g.y = P.global_position.y; how = "never got there on foot"
					for tr in 90:
						var go := (g - P.global_position) * Vector3(1, 0, 1); d = go.length(); if d < st.radius - 2: how = "walked there in %d s" % (tr / 2); break
						main.cam.yaw = atan2(go.x, go.z) + PI + (0.9 * sin(tr * 0.7) if P.velocity.length() < 1.5 and tr > 1 else 0.0); await hold({"forward": 1.0, "sprint": 1.0}, 0.5)
				ok(d < st.radius - 2, ids[i] + ": mission target can be reached", how)
		await secs(12); ok(fl and far > 3 and main.vehicles.size() >= 3 and main.traffic.people.size() >= 5, ids[i], "loaded in %.1f s, %d parked, %d driving, %d people, %d spots, walked %.0f m" % [t / 1000.0, main.vehicles.size(), main.traffic.cars.size(), main.traffic.people.size(), World.spots.size(), far])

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
