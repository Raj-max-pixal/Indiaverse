extends "res://tests/pic12.gd"
## Pictures of the map, the own places, flyovers, the garage and what is new on the street. --script=pic_world --part=map --out=folder
## Starts in the place of the saved game, so that a small village is enough for most pictures.
func go() -> void:
	Settings.use_preset(arg("preset", "LOW")); Settings.v.adaptive = false; Settings.v.show_fps = false; Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.night_shut = false; Settings.apply(); get_viewport().disable_3d = true
	while main.state != 2 or World.P == null or World.P.id != GameState.place: await get_tree().process_frame
	var id: String = World.P.id; GameState.reset(); GameState.place = id; GameState.mission = 99; while main.world.pending() > 0: await get_tree().process_frame
	await w(1.0); await call(arg("part", "map")); get_tree().quit()
func snap(n: String) -> void:
	get_viewport().disable_3d = false; for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/nw_%s.png" % [arg("out", "user://"), n]); get_viewport().disable_3d = true; print("view ", n)
func P_at(p: Vector3) -> void: main.player.teleport(Vector3(p.x, World.ground(p + Vector3.UP * 0.2) + 0.2, p.z))
func look(n: String, from: Vector3, at_: Vector3, fov := 50.0, hud := false) -> void:
	main.hud.visible = hud; var c := Camera3D.new(); add_child(c); c.fov = fov; c.far = 3000; c.global_position = from; c.look_at(at_); c.current = true; await w(0.5); await snap(n); c.queue_free(); main.cam.cam.current = true
func near(k: String) -> Node3D:
	var q: Array = OwnPlaces.list(World.P).filter(func(x): return x.t == k); if q.is_empty(): print("view none ", k); return null
	P_at(Vector3(q[0].p[0], q[0].p[1], q[0].p[2]) + Vector3(sin(q[0].yaw), 0, cos(q[0].yaw)) * 5.0); for i in 40: await w(0.3); if main.own.at.has(k): break
	await w(1.5); return main.own.at.get(k)
func places() -> void:
	GameState.hour = 16.0; main.sky.update()
	for q in [["park", Vector3(6, 6, 17), Vector3(0, 0.5, 0)], ["lake", Vector3(-5, 5, 17), Vector3(0, 0.3, -1)], ["beach", Vector3(-7, 3.5, -11), Vector3(0, 1, 2)], ["garage", Vector3(3.5, 3.2, 20), Vector3(0, 2.6, 0)], ["vyard", Vector3(3.0, 4.5, 20), Vector3(0, 1.4, 0)], ["mall", Vector3(9, 3.0, 24), Vector3(0, 6, 0)], ["cinema", Vector3(-7, 2.4, 17), Vector3(0, 4.5, 0)]]:
		var s := await near(q[0]); if s: await look(q[0], s.to_global(q[1]), s.to_global(q[2]), 60.0)
func hall() -> void:
	GameState.coins = 500000; var s := await near("garage"); if s == null: return
	var v := Vehicle.make("hatch", s.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, 3)), Color(0.86, 0.86, 0.84)); main.add_child(v); main.vehicles.append(v); Garage.state(v).dirt = 0.6; Garage.state(v).body = 45.0; main.player.enter_vehicle(v); v.speed = 0; await w(1.0); main.hud.visible = true; await snap("hall0"); if not main.garage_page.on: main.own.drive.open(v)
	var G: GaragePage = main.garage_page; await w(1.0); await snap("hall1"); G.go(2); for q in ["all"]: G.pick(0); G.buy(); await w(1.0); await snap("hall2"); await w(1.6)
	for q in [["paint", 9], ["wheel", 2], ["spoiler", 3], ["bumper", 2], ["tint", 2], ["lamp", 3], ["plate", 1]]: G.go(0, q[0]); G.pick(q[1]); G.buy(); G.doing = 0.99; await w(0.4)
	G.go(0, "wheel"); G.pick(2); await w(6.0); await snap("hall3"); G.go(0, "spoiler"); await w(3.0); await snap("hall4"); G.go(1, "2"); G.pick(3); for i in 14: await w(0.4)
	await snap("hall5"); G.close(); await w(1.0)
func map() -> void:
	await w(1.0); main.hud.visible = true; await snap("minimap"); main.pause(); main.menu.open("map"); await w(1.2); await snap("map1"); main.menu._search("shopping mall"); await w(0.6); await snap("map2"); main.menu._f_own.button_pressed = true; main.menu._f_city.select(5); main.menu._filter(); await w(0.6); await snap("map3")
func fly() -> void: await _fly("chennai")
func fly2() -> void: await _fly("delhi")
func _fly(id: String) -> void:
	if World.P.id != id: main.travel(id); await w(6.0); while main.state == main.LOADING: await w(1.0)
	GameState.hour = 15.0; var P := World.P; var L := []
	for e in P.elen.size():
		if not P.ebridge(e) or P.ecls(e) >= 9: continue
		var n := {"wall": 0, "pier": 0, "gate": 0}; var o := P.ei[e * 8 + 2]; var run := 0.0; var mid := Vector3.ZERO; var hi := 0.0
		for i in range(o, o + P.ei[e * 8 + 3] - 1): for q in Flyover.under(P, e, P.ep[i], P.ep[i + 1], run): n[q[0]] += 1
		for i in range(o, o + P.ei[e * 8 + 3]): var g := P.ep[i].y - P.height(P.ep[i].x, P.ep[i].z); if g > hi and g < 9: hi = g; mid = P.ep[i]
		L.append([n.wall + n.pier * 4 + n.gate * 4, e, mid, hi, n])
	L.sort_custom(func(a, b): return a[0] > b[0]); var used := []; var c := 0
	for q in L:
		if used.any(func(u): return u.distance_to(q[2]) < 120): continue
		used.append(q[2]); var a: Array = P.along(q[1], P.elen[q[1]] * 0.5); var nn: Vector3 = (a[1] as Vector3).cross(Vector3.UP).normalized(); var ends: Array = P.along(q[1], 1.0); print("view fly ", q[3], q[4]); P_at(Vector3(q[2].x, 0, q[2].z) + nn * 14.0); await w(3.0); while main.world.pending() > 0: await w(0.2)
		await look("%s_%da" % ["fly_" + id, c], q[2] + nn * 34.0 + (a[1] as Vector3) * 22.0 + Vector3.UP * 11.0, q[2] - Vector3.UP * 1.5, 62.0); await look("%s_%db" % ["fly_" + id, c], q[2] - nn * 13.0 + (a[1] as Vector3) * 12.0 - Vector3.UP * (float(q[3]) - 1.8), q[2] - Vector3.UP * 1.5, 70.0)
		await look("fly_%s_%dc" % [id, c], ends[0] + nn * 11.0 - ends[1] * 22.0 + Vector3.UP * 6.0, ends[0] + ends[1] * 14.0, 62.0); c += 1; if c >= 3: return
func metro() -> void:
	if World.P.id != "delhi": main.travel("delhi"); await w(4.0); while main.state == main.LOADING: await w(1.0)
	GameState.hour = 15.0; main.sky.update(); GameState.coins = 900; var M: Metro = main.journey.metro; var F: Array = main.life.facilities("metro").filter(func(f): return f.n != ""); var a: Dictionary = F[0]; var b: Dictionary = {}; for f in F: if f.n == "Seva Teerth": b = f
	M.token = {"from": a, "to": b, "fare": 30}; M.board(); main.hud.visible = true; M._came = true; await w(1.0); main.cam.yaw = 0.35; main.cam.snap(); await w(0.2); await snap("metro_in"); main.cam.yaw = 0.0; main.player.teleport(main.life.room.position + Vector3(0.7, 0.05, 2.0), PI / 2); main.cam.yaw = PI / 2; main.cam._want = 2.0; main.cam.snap(); await w(0.2); await snap("metro_door")
	main.player.teleport(main.life.room.position + Vector3(0.0, 0.05, 3.0), PI); var seat: Array = main.life.room.spots.filter(func(q): return q[1] == "metro_seat" and q[3][0].x > 0)[0]; M.use(seat); M.u = Metro.HOLD - 1.0; await w(8.5); await snap("metro_sit"); M.order(); await w(3.0); await snap("metro_order"); main.life.close(); M._ask_for(Metro.MENU[0]); await w(5.0); await snap("metro_coffee")
	M.u = M.long - 3.0; await w(4.6); await snap("metro_stop"); main.life.busy.left = 0.0; await w(0.4); M.u = Metro.HOLD - 1.0; await w(9.0); var k: Array = main.life.room.spots.filter(func(q): return q[1] == "metro_look")[1]; M.use(k); await w(0.6); await snap("metro_look")
func road() -> void:
	GameState.hour = 16.0; main.sky.update(); GameState.coins = 900; var T: Petrol = main.petrol; if T.stands.is_empty(): main.travel("nagercoil"); await w(4.0); while main.state == main.LOADING: await w(1.0)
	var s: Dictionary = T.stands[0]; var f := Vector3(sin(s.yaw), 0, cos(s.yaw)); var t := Vector3.UP.cross(f); P_at(s.p + f * 1.6); await w(3.0); while main.world.pending() > 0: await w(0.2)
	var v := Vehicle.make("rani", Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), s.p + f * 3.4 + Vector3.UP * 0.3), Color(0.70, 0.05, 0.06)); main.add_child(v); main.vehicles.append(v); await w(1.5); Cabin.st(v).fuel = 0.4; T.start(s, v); await w(2.5); main.hud.visible = true; await look("petrol", s.p + f * 5.2 + t * 3.4 + Vector3.UP * 1.9, s.p + Vector3.UP * 1.1 + f * 1.4, 55.0, true); await look("petrol2", s.p + f * 2.3 + t * 0.9 + Vector3.UP * 1.6, s.p + Vector3.UP * 1.2, 55.0); T.stop()
func hole() -> void:
	GameState.hour = 16.0; main.sky.update()
	var P := World.P; var hole: Array = []; for e in P.elen.size(): for q in Potholes.of(P, e): if q[3] and hole.is_empty() and P.ewidth(e) > 4.0: hole = [q, e]
	print("view hole ", hole); if hole.size() > 0: var c: Vector3 = hole[0][0]; P_at(c + Vector3(3, 0, 3)); await w(3.0); while main.world.pending() > 0: await w(0.2)
	if hole.size() > 0: var c: Vector3 = hole[0][0]; await look("hole", c + Vector3(2.6, 1.7, 2.6), c, 60.0)
func ride() -> void:
	Settings.v.npcs = 14; GameState.hour = 9.5; main.sky.update(); var P := World.P; var best := 0; for e in P.elen.size(): if P.elen[e] > P.elen[best] and P.ecls(e) in [2, 3, 4] and not P.ebridge(e): best = e
	var a: Array = P.along(best, P.elen[best] * 0.35); var o: Vector3 = a[0]; var d: Vector3 = a[1]; var n := Vector3.UP.cross(d); P_at(o); await w(4.0); while main.world.pending() > 0: await w(0.2)
	await w(6.0); await look("kerb", o + Vector3.UP * 2.6 - d * 9.0, o + d * 14.0, 62.0); var v := Vehicle.make("bike", Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), o + Vector3.UP * 0.2), Color(0.1, 0.2, 0.5)); main.add_child(v); main.vehicles.append(v); main.player.enter_vehicle(v); await w(0.6); GameInput.virtual = {"forward": 1.0}; await w(1.5)
	main.cam.yaw = v.rotation.y + PI / 2 + 0.5; main.cam.snap(); await snap("bike"); GameInput.virtual = {"forward": 1.0, "dodge_left": 1.0}; await w(0.5); main.cam.yaw = v.rotation.y + PI / 2 + 0.3; await snap("wheelie"); GameInput.virtual = {}; await w(1.5); main.player.leave_vehicle(); v.queue_free(); main.vehicles.erase(v)
	v = Vehicle.make("digger", Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), o + Vector3.UP * 0.3), Color(0.95, 0.70, 0.05)); main.add_child(v); main.vehicles.append(v); P_at(o + n * 3.0); await w(0.6); main.player.enter_vehicle(v); await w(1.0); GameInput.virtual = {"stance!": 1.0}; await w(0.1); GameInput.virtual = {}; await w(0.2); GameInput.virtual = {"kick!": 1.0}; await w(0.1); GameInput.virtual = {}; await w(4.5); await look("digger", v.global_position + n * 7.0 - d * 7.0 + Vector3.UP * 2.6, v.global_position - d * 1.5 + Vector3.UP * 1.0, 60.0)
