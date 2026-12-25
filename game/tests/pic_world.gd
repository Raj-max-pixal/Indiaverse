extends "res://tests/pic12.gd"
## Pictures of the map, the own places, flyovers, the garage and what is new on the street. --script=pic_world --part=map --out=folder
func snap(n: String) -> void:
	get_viewport().disable_3d = false; for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/nw_%s.png" % [arg("out", "user://"), n]); print("view ", n)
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
		used.append(q[2]); var a: Array = P.along(q[1], P.elen[q[1]] * 0.5); var nn: Vector3 = (a[1] as Vector3).cross(Vector3.UP).normalized(); var ends: Array = P.along(q[1], 12.0); print("view fly ", q[3], q[4]); P_at(Vector3(q[2].x, 0, q[2].z) + nn * 14.0); await w(4.0)
		for sd in [1.0, -1.0]: await look("%s_%d%s" % ["fly_" + id, c, "a" if sd > 0 else "b"], q[2] + nn * sd * 22.0 + (a[1] as Vector3) * 14.0 + Vector3.UP * 1.0, q[2] - Vector3.UP * 2.0, 62.0)
		await look("fly_%s_%dc" % [id, c], ends[0] + nn * 13.0 - ends[1] * 16.0 + Vector3.UP * 3.0, ends[0] + ends[1] * 12.0 - Vector3.UP * 1.0, 62.0); c += 1; if c >= 3: return
