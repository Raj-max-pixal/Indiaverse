extends "res://tests/pic_night.gd"
func p_show() -> void:
	await _start("chennai", 10.0); GameState.coins = 900000; var q: Array = OwnPlaces.list(World.P).filter(func(x): return x.t == "garage"); main.player.teleport(Vector3(q[0].p[0], q[0].p[1] + 0.3, q[0].p[2]) + Vector3(sin(q[0].yaw), 0, cos(q[0].yaw)) * 6.0, 0.0)
	for i in 60: await get_tree().create_timer(0.25).timeout; if main.own.at.has("garage"): break
	await get_tree().create_timer(1.0).timeout; var s: Node3D = main.own.at.get("garage"); var v := Vehicle.make("sport", Transform3D(Basis(Vector3.UP, s.global_rotation.y + PI), s.to_global(Vector3(0, 0.2, 0))), Color(0.6, 0.05, 0.05)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); main.player.enter_vehicle(v); v.speed = 0.0; var G: GaragePage = main.garage_page; await get_tree().create_timer(2.5).timeout; if not G.on: main.own.drive.bay = v; G.open(main.own.drive); await get_tree().create_timer(1.0).timeout
	G.look_in(); G._in.up = 0.60; await get_tree().create_timer(0.3).timeout; await shot("show_a"); G._in.up = 1.0; await get_tree().create_timer(0.4).timeout; await shot("show_b")
func p_hire() -> void:
	await _start("chennai", 9.0); var s: Fair.Site = main.fair.site("cycles"); main.player.teleport(s.global_transform * Vector3(0.6, 0.4, 3.2), 0.0); await get_tree().create_timer(3.0).timeout; for c in main.get_children(): if c is CanvasLayer: c.hide()
	_look(s.global_transform * Vector3(3.5, 2.0, 7.5), s.global_transform * Vector3(0, 0.9, 0), 58); await shot("hire")
func p_wheel() -> void:
	await _start("chennai", 9.0); main.sky_wheel.open(); var W: SkyWheel = main.sky_wheel; W.set_process(false); for i in 240: W.roll(0.02, clampf(-W.lean * 3.0 - W.fall * 1.2, -1, 1), W.way > 4 and not W._planks.any(func(q): return W.way + 0.5 >= q[1] and W.way + 0.5 <= q[2]))
	W.lean = 0.25; W._cam.position = Vector3(1.5, 2.7, W.way - 4.2); W._process(0.016); W._process(0.016); await shot("wheel")
func p_globes() -> void:
	await _start("chennai", 9.0); main.pause(); main.menu.open("globes"); var g: Globes = main.menu.root.find_children("*", "SubViewportContainer", true, false)[0]
	for i in 200: await get_tree().create_timer(0.2).timeout; if g._g.values().filter(func(q): return q.st == 1).size() >= 3: break
	await shot("globes"); g.inside = 0.62; await get_tree().process_frame; await shot("globes_in")
func p_bus() -> void:
	await _start("chennai", 9.0); await _buses("bus")
	GameState.hour = 21.0; await get_tree().create_timer(1.5).timeout; await shot("bus_night")
func _buses(n: String) -> void:
	var P := World.P; var e := P.nearest(main.player.global_position, 6, 0); var a := P.along(e[0], e[1]); var d: Vector3 = a[1]; var o: Vector3 = a[0]; var sd := d.cross(Vector3.UP); var i := 0
	for t in [BusDress.BODY, Color.WHITE, Livery.BLUE]: var v := Vehicle.make("bus", Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) + 0.25), o + sd * (i * 3.6 - 3.6) - d * i * 1.5 + Vector3.UP * 0.1), t); main.add_child(v); v.set_physics_process(false); BusDress.tell(v._model, ["", "27B", "12"][i], ["Nagercoil - Kanyakumari", "Marina Beach", "Central Station"][i]); i += 1
	main.player.teleport(o - d * 25.0, 0.0); await get_tree().create_timer(2.0).timeout; for c in main.get_children(): if c is CanvasLayer: c.hide()
	_look(o + d * 11.0 - sd * 7.0 + Vector3.UP * 2.2, o + Vector3.UP * 1.3, 55); await shot(n)
## Quick look at models without a town: plain ground, sun, camera.
func p_studio() -> void:
	var r := Node3D.new(); add_child(r); r.position = Vector3(0, 600, 0); var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); g.mesh = pm; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.35, 0.35, 0.36); g.material_override = m; r.add_child(g); var i := 0
	for t in [BusDress.BODY, Color.WHITE, Livery.BLUE]: var v := Vehicle.model("bus", t); r.add_child(v); v.position = Vector3(i * 4.2 - 4.2, 0, -i * 1.5); v.rotation.y = 0.35; BusDress.tell(v, ["", "27B", "12"][i], ["Nagercoil - Kanyakumari", "Marina Beach", "Central Station"][i]); i += 1
	for c in main.get_children(): if c is CanvasLayer: c.hide()
	_look(r.position + Vector3(7.5, 2.6, 12.5), r.position + Vector3(0, 1.4, 1.0), 50); await get_tree().create_timer(1.0).timeout; await shot("studio_day"); RenderingServer.global_shader_parameter_set("night", 1.0); await shot("studio_night")
