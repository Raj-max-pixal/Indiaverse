extends "res://tests/rooms.gd"
## Pictures of a lived-in home: --script=homepic --only=lived --out=folder
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.apply(); get_viewport().disable_3d = true
	while main.state != 0: await get_tree().process_frame
	GameState.reset(); GameState.mission = 99; GameState.place = "chennai"; GameState.hour = 13; main._enter(); while main.state != 2: await get_tree().process_frame
	var cam := Camera3D.new(); cam.fov = 66; cam.far = 80; add_child(cam); main.hud.hide(); var L: Life = main.life; var H: House = main.house; var f: Dictionary = L.homes()[0]; GameState.home = {"place": World.P.id, "x": f.p[0], "z": f.p[2], "rent": 0, "owned": true, "due": 99}
	var B := House.book(); B.hung = 6; B.dry_at = 999.0; B.sheet = 1; L.go_in(f); await _w(20); var R: Interior = L.room; main.player.rig.visible = false; H.shade(0, true); House.of(f).open["1"] = true; H._come_in({"who": "Nila", "look": "woman_kurta", "kind": "friend", "more": {}})
	if arg("only", "") == "tv": await _tv(cam); get_tree().quit(); return
	if arg("only", "") == "kinds": await _kinds(cam, f); get_tree().quit(); return
	for q in [["hall", Vector3(1.6, 1.7, 4.6), Vector3(-5.5, 0.8, 1.6)], ["win", Vector3(-1.2, 1.7, 2.6), Vector3(-5.0, 1.2, 5.0)], ["bed", Vector3(-1.0, 1.75, -0.7), Vector3(-4.6, 0.6, -4.0)], ["rack", Vector3(3.6, 1.7, -0.6), Vector3(5.6, 0.7, -3.4)], ["iron", Vector3(-3.6, 1.7, -1.2), Vector3(-1.7, 0.6, -4.8)], ["door", Vector3(-1.2, 1.6, 2.6), Vector3(0.1, 1.3, 5.2)]]:
		_cam(cam, R.position + q[1], R.position + q[2]); await _shot("l_" + q[0], 260 if q[0] == "hall" else 20)
	GameState.hour = DayNight.DUSK + 1.0; H._all_off(House.of(f)); _cam(cam, R.position + Vector3(1.6, 1.7, 4.6), R.position + Vector3(-5.5, 0.8, 1.6)); await _shot("l_dark", 60)
	L.go_out(); GameState.hour = 13; var i := 0; for n in HouseKit.PLANTS: H._no_pots(); break
	B.pots[Dwell.key(f)] = HouseKit.PLANTS.keys().map(func(k): return {"k": k, "g": 1.0, "wet": GameState.day, "day": 0}); H._no_pots(); main.player.teleport(Life.front(f, 2.0) + Vector3.UP * 0.2, float(f.yaw)); while main.world.pending() > 0: await get_tree().process_frame
	await _w(60); var o := Life.front(f, 0.0); var a := Vector3(sin(f.yaw), 0, cos(f.yaw)); _cam(cam, o + a * 3.4 + Vector3.UP * 1.7, o + Vector3.UP * 0.6); await _shot("l_pots", 30); get_tree().quit()
func _w(n: int) -> void: for i in n: await get_tree().physics_frame
func _cam(c: Camera3D, p: Vector3, t: Vector3) -> void: c.global_transform = Transform3D(Basis(), p).looking_at(t); c.current = true
func _kinds(cam: Camera3D, f: Dictionary) -> void:
	var L: Life = main.life; var H: House = main.house; H.ring("Nila", "woman_kurta", "friend"); await _w(90); main.hud.show(); H._at_the_door(); H._peep(); cam.current = true; await _shot("l_peep", 40); L.close(); H._no_bell(); main.hud.hide()
	for u in ["ac", "cam"]: House.book().up[u] = true
	for q in [["flat", Vector3(2.8, 1.8, 3.4), Vector3(-2.0, 0.8, -0.5)], ["flat", Vector3(-0.5, 1.8, -0.4), Vector3(-3.0, 0.8, -3.4)], ["villa", Vector3(0.6, 2.0, 6.0), Vector3(-6.0, 1.2, 0.0)], ["villa", Vector3(1.0, 5.0, -2.6), Vector3(-6.0, 3.8, -5.0)], ["pent", Vector3(6.5, 1.9, 5.0), Vector3(-3.0, 0.8, 0.0)], ["pent", Vector3(0.5, 1.8, -1.4), Vector3(-5.0, 0.8, -4.4)]]:
		if L.room == null or L.room.kind != q[0]: L.go_out(); await _w(5); L.go_in({"t": "home", "n": "", "p": f.p, "yaw": f.yaw, "rk": q[0]}); await _w(20); main.player.rig.visible = false; H._come_in({"who": "Nila", "look": "woman_kurta", "kind": "friend", "more": {}}); House.of(L.room.f).ac = true; _cam(cam, L.room.position + q[1], L.room.position + q[2]); await _w(700)
		_cam(cam, L.room.position + q[1], L.room.position + q[2]); await _shot("k_%s%d" % [q[0], int(q[1].z < 0)], 20)
func _tv(cam: Camera3D) -> void:
	var L: Life = main.life
	var R: Interior = L.room; for c in [4, 5, 6]: R.tvs[0].show_channel(c); _cam(cam, R.position + Vector3(-5.2, 1.3, 2.75), R.position + Vector3(-6.7, 1.25, 2.75)); await _shot("tv%d" % c, 30)
	L.go_out(); await _w(5); var g: Dictionary = L.homes()[0]; L.go_in({"t": "home", "n": "", "p": g.p, "yaw": g.yaw, "rk": "pent"}); await _w(20); _cam(cam, L.room.position + Vector3(6.5, 1.9, 5.0), L.room.position + Vector3(-3.0, 0.8, 0.0)); await _shot("k_pent0", 20)
	_cam(cam, L.room.position + Vector3(0.5, 1.8, -1.4), L.room.position + Vector3(-5.0, 0.8, -4.4)); await _shot("k_pent1", 20)
