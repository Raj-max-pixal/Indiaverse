extends Node
## Pictures of shops as you see them from the road and from the pavement. --place= --hour=9.5 --n=4 --rain=0 --out= --tag= [--kind=tea] [--from=0]
## Views of each shop: m = middle of the road, p = pavement, f = far down the street.
var main: Node
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void: (go if arg("row", "") == "" else row).call_deferred()
## All trades side by side without the town, quick to look at: --row=shops or --row=water
func row() -> void:
	for c in main.get_children(): if c != self and (c is CanvasLayer or c is Node3D or c is Control): c.visible = false; c.process_mode = Node.PROCESS_MODE_DISABLED
	var R := Node3D.new(); add_child(R); var L := DirectionalLight3D.new(); L.rotation = Vector3(-0.9, 0.5, 0); L.shadow_enabled = true; L.light_energy = 1.1; R.add_child(L); var ng := float(arg("night", "0")); if ng > 0.5: L.light_energy = 0.03
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.62, 0.72, 0.82) * (1.0 - ng * 0.95); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.75, 0.80, 0.9); e.environment.ambient_light_energy = 0.5 - ng * 0.42; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; R.add_child(e)
	RenderingServer.global_shader_parameter_set("night", ng); var rn := float(arg("rain", "0")); RenderingServer.global_shader_parameter_set("rain", rn); var tex: String = arg("lang", "ta")
	for n in ["signs", "signs2"]: Mats._m[n] = Mats.shader(Mats.SIGN, {"tex": load("res://assets/textures/%s_%s.jpg" % [n, tex])})
	var F := MeshBuilder.new(); var N := MeshBuilder.new(); var T := [0, 0, 0]; F.box("flat", Vector3(75, -0.05, 4), Vector3(170, 0.1, 14), Color(0.36, 0.35, 0.34), "t")
	if arg("row", "") == "shops":
		for i in 32: var W: float = [4.6, 4.2, 3.4, 5.2][(i + int(arg("mix", "0"))) % 4]; F.xf = Transform3D(Basis(), Vector3(i * 5.0, 0, 0)); N.xf = F.xf; Shops.build(F, N, W, 1.5, 3.2, Shops.TRADE[i], Color(0.8, 0.75, 0.6).lerp(Color(0.5, 0.7, 0.7), (i % 5) / 5.0), i * 13 + 5 + int(arg("mix", "0")))
	else:
		WaterFx.fountain(N, Vector3(4, 0.2, 2), 1.7, 2.6); F.box("sandstone", Vector3(12, 1.5, 0), Vector3(4.6, 3, 0.5), Color(0.46, 0.44, 0.42), "fblrt"); WaterFx.cascade(N, Vector3(12, 0.05, 0.27), 4.2, 2.86); N.quad("pool", Vector3(9.5, 0.04, 2.6), Vector3(14.5, 0.04, 2.6), Vector3(14.5, 0.04, 0.2), Vector3(9.5, 0.04, 0.2), Color(0.1, 1, 0)); N.quad("pool", Vector3(1, 0.18, 4.5), Vector3(7, 0.18, 4.5), Vector3(7, 0.18, -0.5), Vector3(1, 0.18, -0.5), Color(0.1, 1, 0))
		F.box("plaster", Vector3(20, 2, -0.2), Vector3(6, 4, 0.4), Color(0.7, 0.6, 0.45), "fblrt"); F.box("concrete", Vector3(20, 2.9, 0.5), Vector3(6, 0.1, 1.0), Color(0.6, 0.6, 0.6), "ftdlr"); WaterFx.drip(N, Vector3(17, 2.85, 1.0), Vector3(23, 2.85, 1.0), 2.85); WaterFx.jet(N, Vector3(17.6, 3.6, 0.2), Vector3(0, 0, 0.75), 0.85, 0.035, 0.11, true); WaterFx.pool(N, Vector3(17.6, 0.02, 0.85), 0.42, 0.9, false, true)
		var t := WaterFx.tap(0.235); t.position = Vector3(28, 1.2, 1); R.add_child(t); F.box("gloss", Vector3(28, 0.93, 1), Vector3(0.5, 0.06, 0.4), Color(0.9, 0.9, 0.9), "ftlr"); F.box("rail", Vector3(27.95, 1.21, 1), Vector3(0.14, 0.02, 0.02), Color(0.8, 0.8, 0.8), "fblrtd"); F.box("tile", Vector3(28, 1.2, 0), Vector3(12, 2.4, 0.05), Color(0.55, 0.72, 0.76), "f")
		var sh := CPUParticles3D.new(); sh.position = Vector3(31, 2.08, 1); WaterFx.shower(sh, 2.05); R.add_child(sh); WaterFx.shower_on(sh, true); F.lathe("rail", Vector3(31, 2.08, 1), [Vector2(0, 0), Vector2(0.10, 0), Vector2(0.10, 0.02), Vector2(0.02, 0.05)], 18, Color(0.8, 0.8, 0.8)); var ms := WaterFx.mist(0.7); ms.position = Vector3(4, 0.6, 2); R.add_child(ms); var cr := WaterFx.crown(0.16); cr.position = Vector3(4, 2.6, 2); R.add_child(cr); var dr := WaterFx.drops(46, 0.55); dr.position = Vector3(37, 0.1, 2); dr.direction = Vector3(1, 0.75, -0.55); dr.emitting = true; dr.initial_velocity_min = 2; dr.initial_velocity_max = 5; R.add_child(dr)
	for b in [F, N]: var mi := MeshInstance3D.new(); mi.mesh = b.commit(); R.add_child(mi); T[0 if b == F else 1] = mi.mesh.get_faces().size() / 3
	print("shop triangles far %d near %d" % [T[0], T[1]]); if rn > 0: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = QuadMesh.new(); WaterFx.rain_mesh(mm); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = WaterFx.mat("rain"); mi.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800); R.add_child(mi)
	var c := Camera3D.new(); c.fov = 50; R.add_child(c); c.current = true; get_viewport().disable_3d = false; var V := []
	if arg("row", "") == "shops": for i in 8: V.append([Vector3(i * 20 + 7.5, 1.7, 9.6), Vector3(i * 20 + 7.5, 1.65, 0)])
	else: V = [[Vector3(4, 1.7, 9), Vector3(4, 1.4, 2)], [Vector3(12, 1.7, 7), Vector3(12, 1.4, 0)], [Vector3(19, 1.7, 5), Vector3(19.6, 1.6, 0)], [Vector3(28.25, 1.5, 1.8), Vector3(28, 1.08, 1)], [Vector3(31.4, 1.5, 4), Vector3(31, 1.1, 1)], [Vector3(38, 1.2, 6), Vector3(37.5, 0.6, 2)]]
	for i in V.size():
		if arg("only", "") != "" and not str(i) in arg("only", ""): continue
		c.position = V[i][0]; c.look_at(V[i][1]); for k in 10 if arg("row", "") != "shops" else 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [arg("out", "user://"), arg("tag", "row"), i], 0.9); print("shop pic %d ms" % Time.get_ticks_msec())
	get_tree().quit()
func settle() -> void:
	for i in 12: await get_tree().process_frame
	while main.world.pending() > 0: await get_tree().process_frame
func shoot(eye: Vector3, to: Vector3, n: String) -> void:
	var c: Camera3D = get_node_or_null("eye"); if not c: c = Camera3D.new(); c.name = "eye"; c.fov = 62; c.far = 3000; add_child(c)
	GameState.hour = float(arg("hour", "9.5")); c.current = true; c.global_position = eye; c.look_at(to); main.sky.running = false; main.sky.update(); main.hud.visible = false; get_viewport().disable_3d = false
	for i in 5: await get_tree().process_frame
	print("view %s tris %d calls %d" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [arg("out", "user://"), arg("tag", "shop"), n], 0.88); get_viewport().disable_3d = true
func go() -> void:
	Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.show_fps = false; Settings.v.npcs = int(arg("npcs", "0")); Settings.v.traffic = 0; Settings.v.view_chunks = int(arg("chunks", "1")); Settings.v.auto = false; Settings.v.weather = 2 if arg("rain", "0") != "0" else 1; Settings.apply(); var id := arg("place", "chennai")
	GameState.reset(); GameState.mission = 99; GameState.place = id; GameState.position = Vector3.ZERO; GameState.hour = float(arg("hour", "9.5")); get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != id: await get_tree().process_frame
	print("shop town after %d ms" % Time.get_ticks_msec()); await settle(); print("shop ready after %d ms" % Time.get_ticks_msec()); if arg("rain", "0") != "0": main.weather.set_rain(true, true)
	if arg("eye", "") != "":      # --eye="x,z,height,lookx,lookz,lookheight;..."
		var j := 0
		for a in arg("eye", "").split(";"): var q := a.split_floats(","); var e := Vector3(q[0], World.P.height(q[0], q[1]) + q[2], q[1]); main.player.teleport(e + Vector3(0, 0.3 - q[2], 0)); await settle(); await shoot(e, Vector3(q[3], World.P.height(q[3], q[4]) + q[5], q[4]), "e%d" % j); j += 1
		get_tree().quit(); return
	var L := []; var here: Vector3 = main.player.global_position; var kind := arg("kind", "")
	if kind == "":
		for q in World.spots: if q[0] == "shop": L.append([q[1], Vector3(sin(q[2]), 0, cos(q[2])) * -1.0, "street", q])
	else: for f in main.life.facilities(): if kind == "all" and Life.SHOP.has(f.t) or f.t == kind: L.append([Life.at(f), Vector3(sin(f.yaw), 0, cos(f.yaw)), f.t, f])
	L.sort_custom(func(a, b): return a[0].distance_squared_to(here) < b[0].distance_squared_to(here)); var got := []; var n := 0
	for q in L:
		if got.any(func(g): return g.distance_to(q[0]) < 14.0): continue
		got.append(q[0]); if got.size() <= int(arg("from", "0")): continue
		if n >= int(arg("n", "4")): break
		var p: Vector3 = q[0]; var o: Vector3 = q[1]; var s := o.cross(Vector3.UP); var e: Array = World.P.nearest(p, 26, 5); var w := 11.0; if e[0] >= 0: var m: Vector3 = World.P.along(e[0], e[1])[0]; w = clampf((m - p).dot(o), 6.0, 16.0)
		main.player.teleport(p + o * 1.5 + s * 9.0 + Vector3.UP * 0.4); await settle(); var sh := ""; for z in q[3].slice(3) if q[3] is Array else []: sh += str(z) + " "
		print("shop %d %s at %.0f,%.0f road %.1f %s" % [n, q[2], p.x, p.z, w, sh]); var m2 := p + o * w + s * 5.0; m2.y = World.P.height(m2.x, m2.z) + 1.5; await shoot(m2, p + Vector3.UP * 1.7 - s * 1.5, "%dm" % n)
		if "p" in arg("views", "mpf"): var a := p + o * 3.2 + s * 1.6; a.y = World.P.height(a.x, a.z) + 1.65; await shoot(a, p + Vector3.UP * 1.45 - s * 0.6 - o, "%dp" % n)
		if "f" in arg("views", "mpf"):
			var a := p + o * (w * 0.8) + s * 55.0; if e[0] >= 0: var d: Vector3 = World.P.along(e[0], e[1])[1]; a = p + o * (w * 0.8) + d * 55.0 * (1.0 if d.dot(s) > 0 else -1.0)
			a.y = World.P.height(a.x, a.z) + 1.7; await shoot(a, p + Vector3.UP * 1.8, "%df" % n)
		n += 1
	get_tree().quit()
