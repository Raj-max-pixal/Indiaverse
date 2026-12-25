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
