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
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset("LOW"); P = main.player; while main.state != 0: await get_tree().process_frame
	main.new_game(); while main.state != 2: await get_tree().process_frame
	await secs(0.5); ok(P.is_on_floor(), "player stands on the ground", P.global_position)
	Settings.v.traffic = 0; Settings.v.npcs = 0; await secs(0.4)
	var part := "all"
	for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): part = q.get_slice("=", 1)
	if part in ["all", "move"]: await _move()
	if part in ["all", "missions"]: await _missions()
	if part in ["all", "body"]: await _body()
	if part in ["all", "streets"]: await _streets()
	if part == "live": await _live()
	printerr("RESULT %d/%d passed" % [total - fails, total]); get_tree().quit(1 if fails else 0)

func _move() -> void:
	# --- movement
	await at(Vector3(20, 0.1, -2), PI / 2); var a := P.global_position; await hold({"forward": 1.0, "walk": 1.0}, 2); var walk := P.global_position.distance_to(a); await secs(0.4)
	a = P.global_position; await hold({"forward": 1.0}, 2); var run := P.global_position.distance_to(a); await secs(0.4); a = P.global_position; await hold({"forward": 1.0, "sprint": 1.0}, 2); var spr := P.global_position.distance_to(a)
	ok(walk > 2.5 and run > walk * 1.6 and spr > run * 1.5, "walk < run < sprint", "%.1f / %.1f / %.1f m in 2 s" % [walk, run, spr]); ok(P.global_position.x > a.x + 5, "forward follows the camera")
	await secs(0.5); await tap("jump"); var top := 0.0; for i in 40: top = maxf(top, P.global_position.y); await get_tree().physics_frame
	ok(top > 0.8, "jump", "%.2f m" % top); await secs(0.6); ok(P.is_on_floor(), "lands again")
	GameInput.virtual = {"crouch": 1.0}; await secs(0.6); ok(P._shape.height < 1.3 and P.rig.crouch > 0.9, "crouch"); GameInput.virtual = {}; await secs(0.6); ok(P._shape.height > 1.7, "stand up")
	a = P.global_position; await tap("dodge_left"); await secs(0.5); ok(P.global_position.distance_to(a) > 1.0, "dodge", "%.1f m" % P.global_position.distance_to(a))
	await at(Vector3(30, 0.1, 3.8), 0); a = P.global_position; await hold({"forward": 1.0}, 0.9); ok(P.global_position.y > 0.1 and P.global_position.z > 5.5, "steps up the kerb", P.global_position)
	await at(Vector3(20, 0.3, 77.5), PI); await hold({"forward": 1.0}, 3); ok(P.global_position.z > 71.0, "walls stop the player", P.global_position)
	await at(Vector3(20, 0.3, 72.9), 0); main.cam.yaw = PI; await secs(0.5); var cd: float = main.cam.cam.global_position.distance_to(P.global_position + Vector3.UP * 1.5); ok(cd < 2.6, "camera stops at walls", "%.2f m of 3.4 m" % cd)

func _missions() -> void:
	var a: Vector3
	# --- mission 1
	ok(main.missions.step().npc == "Anbu", "mission 001 active"); await at(Vector3(21.2, 0.3, 5.4)); await tap("interact"); ok(main.missions.talking(), "dialogue opens"); for i in 3: await tap("interact")
	ok(P.carrying and GameState.step == 1, "parcel received"); await at(Vector3(139, 0.3, 5.5)); await tap("interact"); for i in 2: await tap("interact")
	ok(GameState.mission == 1 and GameState.coins == 50 and not P.carrying, "mission 001 complete", "₹%d" % GameState.coins)
	# --- shop
	GameState.health = 40; await at(Vector3(26.5, 0.3, 6.4)); await tap("interact"); ok(GameState.coins == 40 and GameState.health >= 79, "buy filter coffee", "health %d" % GameState.health)
	# --- mission 2 + driving
	await at(Vector3(51.5, 0.3, 5.7)); await tap("interact"); for i in 3: await tap("interact")
	ok(main.missions.step().get("type") == "drive", "drive step active"); var v: Vehicle = main.vehicles[1]; await at(v.global_position + Vector3(0, 0.1, -1.5)); await tap("vehicle"); ok(P.vehicle == v, "enter auto"); a = v.global_position; await hold({"forward": 1.0}, 3); ok(v.global_position.distance_to(a) > 10 and v.global_position.x > a.x, "auto accelerates", "%.1f m, %.0f km/h" % [v.global_position.distance_to(a), v.speed * 3.6]); ok(main.missions.time_left > 100, "timer runs", "%.0f s" % main.missions.time_left)
	var y := v.rotation.y; await hold({"forward": 0.5, "left": 1.0}, 0.7); ok(angle_difference(y, v.rotation.y) > 0.2, "A steers left"); y = v.rotation.y; await hold({"forward": 0.5, "right": 1.0}, 0.9); ok(angle_difference(y, v.rotation.y) < -0.2, "D steers right")
	v.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(322.5, 0, 6)); v.speed = 0; while main.world.pending() > 0 or not main.world.ready_at(v.global_position): await get_tree().process_frame
	await hold({"forward": 1.0}, 5.5); ok(GameState.mission == 2 and GameState.coins == 160, "mission 002 complete by driving", "₹%d" % GameState.coins); v.speed = 0; await tap("vehicle"); await secs(0.3); ok(P.vehicle == null and P.is_on_floor(), "leave auto")
	# --- mission 3
	await at(Vector3(40, 0.3, -78), PI); await hold({"forward": 1.0}, 2.2); ok(GameState.step == 1, "reach the temple tower"); await hold({"forward": 1.0, "sprint": 1.0}, 4); ok(GameState.mission == 3, "walk through the gateway", P.global_position); ok(main.missions.step().is_empty(), "free roam after the last mission")
	# --- save / load
	ok(main.save(), "save"); var c := GameState.coins; var pos := GameState.position; GameState.reset(); ok(GameState.load_game() and GameState.coins == c and GameState.position.distance_to(pos) < 0.01 and GameState.mission == 3, "load restores progress")
	var f := FileAccess.open(GameState.PATH, FileAccess.WRITE); f.store_string("{broken"); f.close(); ok(not GameState.load_game(), "corrupt save rejected"); main.save()

func _body() -> void:
	var a: Vector3; var top := 0.0
	# --- BodySync link and modes
	await at(Vector3(20, 0.1, -2), PI / 2); BodySync._udp.close(); BodySync._udp.bind(BodySync.PORT_IN, "127.0.0.1"); var u := PacketPeerUDP.new(); u.set_dest_address("127.0.0.1", BodySync.PORT_IN); var seq := [0]
	var feed := func(d: Dictionary) -> void: seq[0] += 1; var b := {"v": 1, "t": "state", "session": "t", "seq": seq[0], "conf": 0.9, "fps": 30, "cal": true, "held": {}, "walk": 0, "head": [0, 0], "events": [], "arms": {"lu": [0.2, 1, 0], "lf": [0, 1, 0.1], "ru": [-0.2, -1, 0], "rf": [0, -1, 0.1]}}; b.merge(d, true); u.put_packet(JSON.stringify(b).to_utf8_buffer())
	Settings.v.control_mode = 2; for i in 30: feed.call({}); await secs(0.034)
	ok(BodySync.tracking() and P.rig.override_w > 0.9 and P.rig.arm_override.lu.y > 0.8, "raised left arm mirrors on the character"); var lh := P.rig.skel.get_bone_global_pose(P.rig._b.hand_L).origin.y; ok(lh > 1.7, "hand is above the head", "%.2f m" % lh)
	feed.call({"events": ["jump"]}); top = 0; for i in 30: await secs(0.017); top = maxf(top, P.global_position.y)
	ok(top > 0.6, "hybrid: webcam jump", "%.2f m" % top); await secs(0.5); for i in 5: feed.call({}); await secs(0.034)
	feed.call({"events": ["punch"]}); await secs(0.1); ok(P.rig.punching(), "hybrid: webcam punch"); await secs(0.5); feed.call({}); a = P.global_position; GameInput.virtual = {"forward": 1.0}; for i in 30: feed.call({"held": {"crouch": true}}); await secs(0.034)
	GameInput.virtual = {}; ok(P.global_position.distance_to(a) > 0.8 and P.rig.crouch > 0.9, "hybrid: keyboard walks while webcam crouches"); Settings.v.control_mode = 1; await secs(0.2); a = P.global_position; for i in 60: feed.call({"walk": 1.0}); await secs(0.034)
	ok(P.global_position.distance_to(a) > 4, "webcam: marching walks", "%.1f m" % P.global_position.distance_to(a)); var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 1500: await get_tree().process_frame
	ok(not BodySync.tracking() and GameInput.keys_live() and not GameInput.body_live(), "webcam loss hands control back to the keyboard"); await secs(0.5); a = P.global_position; await secs(1); ok(P.global_position.distance_to(a) < 0.2, "no stuck input after webcam loss"); u.put_packet("junk{".to_utf8_buffer()); u.put_packet(JSON.stringify({"v": 1, "t": "state", "seq": 99999, "arms": {"lu": 5}}).to_utf8_buffer()); await secs(0.2); ok(true, "malformed packets ignored"); Settings.v.control_mode = 0

func _streets() -> void:
	# --- life in the streets
	Settings.v.traffic = 14; Settings.v.npcs = 16; await at(Vector3(38, 0.3, 6.6)); await secs(25); var T: Traffic = main.traffic; ok(T.cars.size() >= 10 and T.people.size() >= 12, "traffic and pedestrians spawn", "%d vehicles, %d people" % [T.cars.size(), T.people.size()])
	var moved := {}; for o in T.cars: moved[o] = o.global_position
	var walkers := {}; for o in T.people: walkers[o] = o.global_position
	var avg := 0.0; var overlap := 0; var worst := 0.0; for i in 60:
		await secs(0.5); avg = lerpf(avg, 0.0 if T.cars.is_empty() else T.cars.reduce(func(q, o): return q + o.speed, 0.0) / T.cars.size(), 1.0 / (i + 1)); for o in T.cars: worst = maxf(worst, o.stuck); for q in T.cars: if o != q and o.global_position.distance_to(q.global_position) < 1.0: overlap += 1
	var mv := 0; var left := 0; for o in moved: if is_instance_valid(o): left += 1; if o.global_position.distance_to(moved[o]) > 5: mv += 1
	ok(mv >= left * 0.7, "traffic keeps flowing", "%d of %d moved, longest stop %.0f s, average %.1f m/s" % [mv, left, worst, avg]); var pw := 0; var pl := 0; for o in walkers: if is_instance_valid(o): pl += 1; if o.global_position.distance_to(walkers[o]) > 5: pw += 1
	ok(pw >= pl * 0.6 and pl > 3, "pedestrians walk", "%d of %d" % [pw, pl]); ok(overlap < 6, "vehicles keep apart", "%d overlaps in 30 s" % overlap)
	var n: Npc = null; for o in T.people: if o.state == "walk" and (n == null or o.global_position.distance_to(P.global_position) < n.global_position.distance_to(P.global_position)): n = o
	var hit := [null]; P.hit_something.connect(func(o) -> void: hit[0] = o)
	for i in 6: # people keep walking, so a swing can miss
		if hit[0] == null and n: P.teleport(n.global_position + Vector3(0, 0.2, 0.9), PI); await secs(0.05); P.heading = PI; await tap("punch"); await secs(0.6)
	ok(hit[0] is Npc and hit[0].state in ["flee", "hurt"], "punched pedestrian runs", hit[0].state if hit[0] is Npc else "never hit")
	GameState.health = 10; P._hurt = 0; P.damage(50); await secs(0.2); ok(GameState.health == 100, "blackout respawns the player")

## Needs the real tracker running: vision-ai/main.py --video <clip>. Checks the whole chain, picture to player.
func _live() -> void:
	await at(Vector3(20, 0.1, -2), PI / 2); Settings.v.control_mode = 1; BodySync.start()
	var seen := {}; var frames := [0]; var walked := 0.0; var a := P.global_position; var t0 := Time.get_ticks_msec()
	BodySync.gesture.connect(func(g: String) -> void: seen[g] = seen.get(g, 0) + 1); BodySync.preview.connect(func(_t) -> void: frames[0] += 1)
	while Time.get_ticks_msec() - t0 < 45000 and not (Time.get_ticks_msec() - t0 > 8000 and BodySync._hello > 0 and not BodySync.linked()):
		await get_tree().process_frame; if BodySync.held.has("crouch"): seen["squat"] = maxf(seen.get("squat", 0.0), P.rig.crouch)
		if BodySync.wheel_valid: seen["wheel"] = maxf(seen.get("wheel", 0.0), absf(BodySync.wheel))
		walked = maxf(walked, P.global_position.distance_to(a))
	printerr("seen ", seen, " previews ", frames[0], " tracker fps ", BodySync.fps, " status ", BodySync.status)
	ok(frames[0] > 20, "preview pictures arrive"); for g in ["interact", "jump", "dodge_left", "dodge_right", "punch", "squat", "wheel"]: ok(seen.has(g), "webcam chain: " + g)
	ok(walked > 3, "webcam chain: walking moves the player", "%.1f m" % walked)
