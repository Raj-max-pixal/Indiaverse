extends "res://tests/look.gd"
## Pictures of the things of the town, by kind. --script=city_pic --place=chennai --kinds=toilet,news --hour=9.5
func go() -> void:
	Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.show_fps = false; Settings.v.traffic = 4; Settings.v.npcs = 4; Settings.apply(); var id := arg("place", "chennai")
	GameState.reset(); GameState.mission = 99; GameState.place = id; GameState.position = Vector3.ZERO; GameState.hour = float(arg("hour", "9.5")); GameState.day = int(arg("day", "0")); get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != id: await get_tree().process_frame
	var cam := Camera3D.new(); add_child(cam); cam.fov = 60; cam.far = 900
	for k in arg("kinds", "toilet").split(","):
		var q := k.split(":"); var L: Array = main.civic.things.filter(func(t): return t.kind == q[0]); if L.is_empty(): continue
		var t: Dictionary = L[int(q[1]) if q.size() > 1 else 0]; var W: float = Civic.KINDS[t.kind][0] if Civic.KINDS.has(t.kind) else 2.6; var B := Basis(Vector3.UP, t.yaw); get_viewport().disable_3d = true
		var both: bool = t.kind in ["bridge", "toll", "subway"]; var f: Vector3 = t.p + B * (Vector3(W * 0.55, 0, maxf(3.4, W * 1.05)) if not both else (Vector3(-17, 0, 4) if t.kind != "subway" else Vector3(-7, 0, t.b[6] - 1.0))); main.player.teleport(t.p + B * Vector3(-W / 2 - 2.0, 0.4, 1.5 if not both else 3.0)); await get_tree().create_timer(0.3).timeout
		while main.world.pending() > 0: await get_tree().process_frame
		for i in 40: await get_tree().physics_frame
		while t.n == null: await get_tree().physics_frame
		await get_tree().create_timer(float(arg("wait", "1.5"))).timeout; f.y = World.P.height(f.x, f.z) + (2.3 if W < 7 else 4.2) + float(arg("up", "0")); cam.global_position = f; cam.look_at(t.p + (B * Vector3(0, 0, t.b[6] - 1.0) if t.kind == "subway" else Vector3.ZERO) + Vector3.UP * (1.1 if W < 7 else (3.4 if both else 2.0))); cam.current = true
		main.sky.running = false; main.sky.update(); main.hud.visible = false; get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
		cam.current = true; await get_tree().process_frame; await get_tree().process_frame; get_viewport().get_texture().get_image().save_png("%s/city_%s%s.png" % [arg("out", "user://"), q[0], arg("tag", "")]); print("view ", k)
	get_tree().quit()
