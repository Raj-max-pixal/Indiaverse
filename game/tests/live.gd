extends Node
## Pictures of version 0.5: godot --path game -- --script=live --out=DIR --only=a,b --preset=LOW
var main: Node
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.trim_prefix("--%s=" % n)
	return d
func fr(n: int) -> void: for i in n: await get_tree().process_frame
func go(id: String, h: float) -> void:
	get_viewport().disable_3d = true; GameState.reset(); GameState.coins = 900; GameState.mission = 99; GameState.place = id; GameState.hour = h; main._enter(); while main.state != 2 or World.P.id != id: await get_tree().process_frame
	main.sky.running = false; GameState.hour = h; main.sky.update()
func look(p: Vector3, deg: float, pitch: float, want := 3.4) -> void:
	main.player.teleport(p, PI - deg_to_rad(deg)); await fr(3); while main.world.pending() > 0 or not main.world.ready_at(p): await get_tree().process_frame
	main.player.teleport(p, PI - deg_to_rad(deg)); main.cam.yaw = -deg_to_rad(deg); main.cam.pitch = pitch; main.cam._want = want; main.cam.snap(); await fr(20)
func shot(n: String, f := 8) -> void:
	get_viewport().disable_3d = false; for i in f: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/l_%s.png" % [arg("out", "user://"), n]); var p := Performance; print(n, " draws=", p.get_monitor(p.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", p.get_monitor(p.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " vram=", int(p.get_monitor(p.RENDER_VIDEO_MEM_USED) / 1048576), "MB"); get_viewport().disable_3d = true
## Away from the thing, looking back at it.
func face(at: Vector3, yaw: float, d: float, up := 0.2, side := 0.0, pitch := -0.03, want := 3.4) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw)); var p := at + f * d + f.cross(Vector3.UP) * side; p.y = World.P.height(p.x, p.z) + up; var t := at - p; await look(p, fposmod(rad_to_deg(atan2(t.x, -t.z)), 360), pitch, want)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset(arg("preset", "LOW")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.apply(); get_viewport().disable_3d = true
	while main.state != 0: await get_tree().process_frame
	for n in arg("only", "").split(",", false): await call("_" + n)
	get_tree().quit()
func _map() -> void:
	await go("nagercoil", 10.0); main.pause(); main.menu.open("map"); await get_tree().create_timer(1.6).timeout; await shot("map_district"); var b: BigMap = main.menu._big
	b.set_pin(Geo.km(8.0844, 77.5495), "Kanyakumari"); await fr(4); b.look_at_km(b.here(), 300.0); await get_tree().create_timer(1.4).timeout; await shot("map_near"); b.look_at_km(b.here(), 1400.0); await get_tree().create_timer(1.4).timeout; await shot("map_street"); b.india(); await get_tree().create_timer(1.6).timeout; await shot("map_india")
	b.set_pin(Geo.km(9.45, 77.8), "Rajapalayam"); await fr(3); await shot("map_pin")
func _plane() -> void:
	await go("trivandrum_airport", 9.0); var v: Aeroplane = main.life.fly_from_here("plane"); await fr(10); main.cam.yaw = v.rotation.y + PI - 0.7; main.cam.snap(); await fr(30); await shot("plane_ground")
	GameInput.virtual = {"sprint": 1.0}; await get_tree().create_timer(14.0).timeout; GameInput.virtual = {"sprint": 1.0, "back": 0.7}; await get_tree().create_timer(9.0).timeout; print(v.flying, v.speed, " ", v.height()); await shot("plane_air")
func _liner() -> void:
	await go("trivandrum_airport", 17.2); var v: Aeroplane = main.life.fly_from_here("airliner"); await fr(10); main.cam.yaw = v.rotation.y + 0.75; main.cam.pitch = -0.08; main.cam.snap(); await fr(30); await shot("liner")
	v.launch_at(v.global_position + Vector3.UP * 260 - v.forward() * 1500, v.rotation.y, 85, 0.03); await get_tree().create_timer(2.0).timeout; main.cam._idle = 0; main.cam.yaw = v.rotation.y + PI - 0.3; main.cam.snap(); await shot("liner_air")
func _apron() -> void:
	await go("trivandrum_airport", 9.0); for v in main.vehicles: if v is Aeroplane and v.kind == "airliner": await face(v.global_position, v.rotation.y, 34, 0.3, 18, 0.0); await shot("apron"); return
func _station() -> void:
	await go("nagercoil", 8.6); var f: Dictionary = main.life.nearest("rail", Vector3(-1500, 0, -1700)); print(f); await face(Life.at(f), f.yaw, 16, 0.3); await shot("station_door"); if f.has("halt"): await look(f.halt + Vector3(0, 0.1, 0), 40, -0.06); await shot("platform"); await look(f.halt + Vector3(0, 0.1, 0), 220, -0.06); await shot("platform2")
func _train() -> void:
	await go("nagercoil", 8.6); main.hubs._wait = 0; await fr(6)
	for t: Train in main.hubs.trains:
		if t.L.halts.is_empty(): continue
		var h: Dictionary = t.L.halts[0]; t.s = t._along(h.s) + minf(t.total, h.len) / 2 - 12; t.speed = 5; t._place(); var q := Hubs.at(t.L, h.s); var d: Vector3 = q[1]
		await look(h.f.halt + Vector3(0, 0.1, 0), fposmod(rad_to_deg(atan2(d.x, -d.z)), 360), -0.04); await get_tree().create_timer(5.0).timeout; print(t.at_halt.size(), " doors ", t.doors, " near ", t.near(main.player.global_position)); await shot("train"); return
func _metro() -> void:
	await go(OS.get_environment("CITY"), 9.0); for f in main.life.facilities("metro"): if f.has("halt"): print(f.n); await look(f.halt + Vector3(0, 0.1, 0), 30, -0.05); await shot("metro"); await face(Vector3(f.c[0], World.ground(Vector3(f.c[0], 0, f.c[1])), f.c[1]), f.yaw, 45, 0.3, 0, 0.1); await shot("metro_street"); return
func _india() -> void:
	await go("delhi", 9.0); await shot("delhi"); await go("mumbai", 17.0); await shot("mumbai"); await go("agra", 7.0); await shot("agra")
func _front(id: String, h: float, n: String) -> void:
	await go(id, h); await look(main.spawn_point(), World.P.head.look, 0.10); main.hud.visible = false; await shot(n); main.hud.visible = true
func _taj() -> void: await _front("agra", 8.0, "taj")
func _gate() -> void: await _front("delhi", 16.0, "gate")
func _gateway() -> void: await _front("mumbai", 16.2, "gateway")
func _signs() -> void:
	await go("nagercoil", 9.5); for t in ["hospital", "school", "bank"]: var f: Dictionary = main.life.nearest(t, main.spawn_point()); await face(Life.at(f), f.yaw, 7, 0.3, 2.5); await shot("sign_" + t)
func _home() -> void: await go("nagercoil", 9.5); var h: Array = main.life.homes(); print(h.size()); await face(Life.at(h[0]), h[0].yaw, 6, 0.3, 1); await shot("house")
func _rooms1() -> void: await _rooms(["ward", "home", "shop"])
func _rooms2() -> void: await _rooms(["bank", "office", "class"])
func _rooms3() -> void: await _rooms(["food", "hall", "wake"])
func _rooms(l: Array) -> void:
	await go("nagercoil", 9.5); for k in l:
		if k == "wake": main.player.global_position = main.spawn_point(); main.life.hospital("You were hit by a bus."); await get_tree().create_timer(1.0).timeout; await shot("wake"); continue
		var t: String = {"ward": "hospital", "home": "home", "shop": "grocery", "bank": "bank", "office": "govt", "class": "school", "food": "food", "hall": "rail"}[k]; var f: Dictionary = main.life.homes()[0] if t == "home" else main.life.nearest(t, main.spawn_point()); main.life.go_in(f); await get_tree().create_timer(1.2).timeout; main.cam.pitch = -0.16; main.cam.yaw = 0.0; main.cam.snap(); await fr(4); await shot("room_" + k)

func _race1() -> void: await _race("chennai", "sport", 9.0)
func _race2() -> void: await _race("munnar", "bike", 16.6)
func _race3() -> void: await _race("kochi", "auto", 17.0)
func _race(id: String, k: String, h: float) -> void:
	await go(id, h); main.resume(); main.begin_event(k); var R: Race = main.race; while R.state == Race.LOADING: await get_tree().process_frame
	GameState.hour = h; main.sky.update(); for q in [[0.35, "a"], [0.8, "b"]]: while R._t < 4.2 * q[0] and R.state == Race.INTRO: await get_tree().process_frame
	await shot(k + "_intro", 2); while R.state != Race.RUN: await get_tree().process_frame
	var v := Race.speeds(R.c, k); var t := 0.0; var i := 0
	while R.state == Race.RUN and t < 26:
		t += 1.0 / 60; var c := R.car; var a := R.at(R.i + 1.5 + absf(c.speed) * 0.17) - c.global_position; var e := wrapf(atan2(a.x, a.z) - c.rotation.y, -PI, PI); GameInput.virtual = {"left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1), "forward": 1.0 if c.speed < v[R.idx(R.i)] * 0.97 else 0.0, "sprint": 1.0 if t > 6 and t < 9 else 0.0}
		if t > [99.0, 14.0, 99.0][i]: i += 1; await shot("%s_%d" % [k, i], 4)
		await get_tree().physics_frame
	R._done(main); await get_tree().create_timer(2.0).timeout; await shot(k + "_end", 4)
func _petpics() -> void:
	await go("nagercoil", 9.2); var W: Pets = main.pets; main.life.leave_place(); await get_tree().create_timer(1.0).timeout; var p: Player = main.player; var f := Vector3(sin(p.heading), 0, cos(p.heading)); var s := f.cross(Vector3.UP); var L := [["dog", 1.6, 0.5, 0, "sit"], ["cow", 3.6, -1.9, 0, ""], ["goat", 2.6, 1.7, 0, "graze"], ["cat", 1.3, -0.5, 0, "sit"], ["dog", 4.2, 0.6, 2, "lie"]]
	for q in L: var b := W.add_stray(q[0], p.global_position + f * q[1] + s * q[2]); b.wait = 99; b.act = q[4]; b.rotation.y = p.heading + PI + 0.7 * signf(q[2])
	var k := W.add_stray("parrot", p.global_position + s); k.trust = 1; W.adopt(k); await get_tree().create_timer(4.0).timeout; main.cam.yaw = p.heading + PI + 0.5; main.cam.pitch = -0.22; main.cam.snap(); await shot("pets1"); main.cam.yaw = p.heading - 0.6; main.cam.pitch = -0.1; main.cam._want = 2.0; main.cam.snap(); await shot("pets2")

## Only the finish of a race, among houses.
func _finish() -> void:
	await go("munnar", 16.6); main.resume(); main.begin_event("bike"); var R: Race = main.race; while R.state == Race.LOADING: await get_tree().process_frame
	while R.state == Race.INTRO and R._t < 1.6: await get_tree().process_frame
	await shot("intro", 2); while R.state != Race.RUN: await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout; R._done(main); await get_tree().create_timer(2.0).timeout; await shot("finish", 3)
