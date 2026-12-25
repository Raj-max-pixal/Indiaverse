extends "res://tests/new.gd"
## Pictures of what is new in 0.9: --script=look9 --out=DIR --show=rooms|fair|beasts|cars|hero
var out := ""
func snap(n: String) -> void:
	get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/l9_%s.png" % [out, n]); get_viewport().disable_3d = true; printerr("view ", n)
func eye(p: Vector3, to: Vector3, fov := 62.0) -> void:
	if not _c: _c = Camera3D.new(); main.add_child(_c)
	_c.fov = fov; _c.global_position = p; _c.look_at(to); _c.make_current()
var _c: Camera3D
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_viewport().disable_3d = true; Settings.use_preset("MEDIUM"); Settings.v.auto = false; P = main.player; while main.state != 0: await get_tree().process_frame
	main.new_game(); while main.state != 2: await get_tree().process_frame
	_find_road(); var show := ""
	for q in OS.get_cmdline_user_args(): if q.begins_with("--out="): out = q.get_slice("=", 1)
	for q in OS.get_cmdline_user_args(): if q.begins_with("--show="): show = q.get_slice("=", 1)
	Settings.v.traffic = 0; Settings.v.npcs = 8 if show in ["hero", "seg:npc"] else 0; for q in ["night_shut", "events", "attacks"]: Settings.v[q] = false
	GameState.hour = 11.0; await secs(0.5); main.hud.hide(); var w := show.split(":"); await call("s_" + w[0], w[1].split(",") if w.size() > 1 else PackedStringArray()); get_tree().quit()
func s_rooms(L: PackedStringArray) -> void:
	for t in L:
		if t in ["bus", "coach", "coachGEN", "plane"]: main.journey._begin(t.trim_suffix("GEN"), "Test", 100, 90.0, "GEN" if t == "coachGEN" else ("SL" if t == "coach" else ""), true, func(): pass)
		else: main.life.go_in(main.life.nearest(t, P.global_position))
		await secs(2.0); var R: Node3D = main.life.room; if not R: printerr("no room ", t); continue
		var c: Vector3 = R.position; var s: Vector3 = Interior.SIZE.get(R.kind, Vector3(8, 3, 8)); printerr(t, " ", R.kind, " ", s); eye(P.global_position + Vector3.UP * 1.65, c + Vector3(0, 1.0, -s.z * 0.2), 78); P.rig.visible = false; P.hide(); await secs(0.3); await snap(t)
		eye(c + Vector3(s.x * 0.44, 2.2, -s.z * 0.42), c + Vector3(-s.x * 0.2, 0.7, s.z * 0.25), 78); await snap(t + "_b"); P.show(); P.rig.visible = true
		if main.journey.on: main.journey.stop()
		main.life.go_out(); await secs(0.4)
func s_fair(L: PackedStringArray) -> void:
	for k in L:
		var s: Node3D = main.fair.site(k); if not s: continue
		await at(near(s.global_position + Vector3(0, 0, s.r * 0.9))); await secs(3.0); var g := near(s.global_position, 0); eye(g + Vector3(s.r * 0.75, 3.4, s.r * 0.95), g + Vector3(0, 0.6, 0), 66); await snap(k); eye(g + Vector3(-s.r * 0.35, 1.7, s.r * 0.45), g + Vector3(0.5, 1.1, -s.r * 0.2), 60); await snap(k + "_b")
func s_beasts(L: PackedStringArray) -> void:
	await at(road.p, road.yaw); var d: Vector3 = road.d; var r := d.cross(Vector3.UP)
	for i in L.size():
		var a := Animal.make(L[i], 3 + i); if not a: continue
		main.add_child(a); a.global_position = near(road.p + d * 4.0, 0.0); a.rotation.y = road.yaw + 0.9; a.speed = 0.0
		for j in 20: a.animate(1.0 / 60)
		var h: float = maxf(0.25, a.k.leg * 1.5); P.rig.visible = false; eye(a.global_position - d * h * 2.6 + Vector3.UP * h * 1.3, a.global_position + Vector3.UP * h * 0.62, 50); P.hide(); await snap(L[i]); a.queue_free(); await get_tree().process_frame
func s_cars(L: PackedStringArray) -> void:
	await at(road.p, road.yaw); P.rig.visible = false; var d: Vector3 = road.d
	for k in L:
		var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, road.yaw + PI - 0.7), road.p + d * 9), Color(0.55, 0.07, 0.07)); main.add_child(v); main.vehicles.append(v); await secs(0.8); var z: float = v.spec.size.length(); eye(v.global_position - d * z * 0.95 + Vector3.UP * z * 0.36, v.global_position + Vector3.UP * v.spec.size.y * 0.45, 52); await snap(k)
		if k in ["hatch", "suv"]: for n in ["door_fl", "door_fr", "door_rl", "door_rr", "hood", "boot"]: main.garage.toggle(v, n)
		if k in ["hatch", "suv"]: await secs(1.2); await snap(k + "_open"); main.garage.dent(v, 16); Garage.state(v).glass = 20; Garage.state(v).dirt = 0.9; main.garage.close_all(v); main.garage.look(v); await secs(1.0); await snap(k + "_hurt")
		main.vehicles.erase(v); v.queue_free(); await get_tree().process_frame
func s_hero(L: PackedStringArray) -> void:
	await at(road.p, road.yaw + PI); GameState.coins = 90000; var B := Body.book(); var h := P.rig
	for q in [["clean", 0.0, 0.1, ""], ["beard", 1.0, 0.9, ""], ["pistol", 0.4, 0.2, "pistol"], ["rifle", 0.0, 0.2, "rifle"], ["aim", 0.0, 0.2, "pistol"]]:
		B.beard = q[1]; B.hair = q[2]; main.body._seen = ""; if q[3] != "": Goods.give(q[3]); main.arms.take(q[3]); main.arms._show = 99.0
		await secs(1.2); var f := Vector3(sin(P.heading), 0, cos(P.heading)); var c := P.global_position + Vector3.UP * 1.62; if q[3] == "": eye(c + f * 0.75 + Vector3.UP * 0.03 + f.cross(Vector3.UP) * 0.2, c, 40)
		else: eye(P.global_position + f * 1.9 + Vector3.UP * 1.6 + f.cross(Vector3.UP) * 1.5, P.global_position + Vector3.UP * 1.1, 55)
		await snap("hero_" + q[0])
	main.arms.take(""); main.hud.show(); main.player.cam.cam.make_current(); for x in ["f_mdosa", "vest", "glucose_b", "rodline", "lathi"]: Goods.give(x)
	main.bag.open(); await secs(0.5); await snap("bag"); main.bag.close(); var n := npc(P.global_position + Vector3(sin(P.heading), 0, cos(P.heading)) * 1.5, "clerk"); await secs(0.3); n.interact(P); await secs(1.0); main.tell("What is your dream?"); await secs(0.6); await snap("talk"); main.typing.open(func(_t): pass); await secs(0.3); await snap("typing"); main.typing.close(); main.end_talk(); main.phone.open(); for a in ["", "wall", "news", "me", "call"]: main.phone.show_app(a); await secs(0.5); await snap("phone" + a)
func s_seg(L: PackedStringArray) -> void:
	await at(road.p, road.yaw + PI); GameState.coins = 90000; main.hud.show(); main.player.cam.cam.make_current(); if L.has("bag"): main.bag.open(); await secs(0.5); await snap("s0"); main.bag.close(); await snap("s1")
	if L.has("npc"): var n := npc(P.global_position + Vector3(sin(P.heading), 0, cos(P.heading)) * 1.5, "clerk"); await secs(0.3); await snap("s2"); n.interact(P); await secs(1.0); await snap("s3"); main.tell("What is your dream?"); await secs(0.6); await snap("talk"); main.typing.open(func(_t): pass); await secs(0.3); await snap("typing"); main.typing.close(); main.end_talk()
	if L.has("phone"): main.phone.open(); for a in ["", "wall", "news", "me", "call"]: main.phone.show_app(a); await secs(0.5); await snap("phone" + a)
