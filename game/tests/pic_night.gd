extends Node
## Pictures of the night's work. --part= --out=
var main: Node
var out := "user://"
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func shot(n: String) -> void: await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/n_%s.png" % [out, n]); print("view ", n)
func go() -> void:
	var part := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = a.substr(7)
	while main.state != 0: await get_tree().process_frame
	await call("p_" + part); get_tree().quit()
func p_menu() -> void:
	GameState.reset(); main.new_game(); while main.state != 2: await get_tree().process_frame
	main.pause(); await shot("pause"); main.menu.open("main"); await shot("main")
var C: Camera3D
func _start(place := "", hour := 10.0) -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; GameState.reset(); if place != "": GameState.place = place
	main.new_game(place if place != "" else "chennai"); while main.state != 2: await get_tree().process_frame
	print("IN ", Time.get_ticks_msec()); GameState.hour = hour; await get_tree().create_timer(3.0).timeout
func _look(from: Vector3, to: Vector3, fov := 60.0) -> void:
	if C == null: C = Camera3D.new(); add_child(C)
	C.fov = fov; C.global_position = from; C.look_at(to); C.make_current()
func p_auction() -> void:
	await _start(); var s: Fair.Site = main.fair.site("auction"); var o := s.global_position; print("A ", Time.get_ticks_msec()); main.player.teleport(o + Vector3(0, 0.3, -1.0), PI); await get_tree().create_timer(3.0).timeout; print("B ", Time.get_ticks_msec(), " ", Engine.get_frames_drawn())
	_look(o + Vector3(6, 2.6, 9), o + Vector3(0, 1.2, -1)); await shot("auction_a"); _look(o + Vector3(2.4, 1.9, 0.9), o + Vector3(-0.3, 1.2, -3)); await shot("auction_b")
func p_wild() -> void:
	await _start(); var P0 := World.P; var W: Pets = main.pets; var p: Vector3 = main.player.global_position; var f := Vector3(sin(main.player.heading), 0, cos(main.player.heading)); var k := 0
	for i in 400:
		if W.strays.any(func(b): return b.perch): break
		W._on_roof(p + Vector3(randf_range(-50, 50), 0, randf_range(-50, 50)))
	for b in W.strays: if b.perch: _look(b.global_position + (p - b.global_position).normalized() * 4 + Vector3.UP * 1.0, b.global_position + Vector3.UP * 0.2, 45); await shot("roof"); break
	var s: Fair.Site = main.fair.site("farm"); var o := s.global_position + Vector3(s.r + 8, 0, 0); o.y = P0.height(o.x, o.z); main.player.teleport(o + Vector3(0, 1, 9), PI)
	for q in [["deer", 0, 0], ["deer", 2, 1], ["peacock", -2, 2], ["pig", 4, -2], ["elephant", -6, -5], ["hen", 1, 3]]: var b := W.add_stray(q[0], o + Vector3(q[1], 0, q[2])); b.wild = true; b.wait = 60
	await get_tree().create_timer(0.8).timeout; _look(o + Vector3(1, 1.9, 9), o + Vector3(0, 0.8, 0), 55); await shot("wild")
## Every regional front side by side on plain houses, without loading a city.
func p_fronts() -> void:
	main.menu.root.hide(); Settings.v.detail_range = 200.0; Settings.v.shadows = 2; for c in main.get_children(): if c is CanvasLayer: c.hide()
	var W := Node3D.new(); add_child(W); var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.85, 0.75, 0); sun.free(); var E := WorldEnvironment.new(); E.environment = Environment.new(); E.environment.background_mode = Environment.BG_COLOR; E.environment.background_color = Color(0.55, 0.70, 0.88); E.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.environment.ambient_light_color = Color(0.72, 0.78, 0.90); E.environment.ambient_light_energy = 0.6; W.add_child(E)
	C = Camera3D.new(); add_child(C); C.fov = 50; C.make_current(); var states := Regional.WAY.keys(); var only := OS.get_environment("STATE"); if only != "": states = Array(only.split(","))
	for st in states:
		var cb := ChunkBuilder.new(); cb.P = Place.new(); cb.P.head = {"state": st, "kind": "town"}; var x := 0.0; var pal: Array = ChunkBuilder.PAL.get(st, ChunkBuilder.NORTH)
		for i in 7:
			var L := [7.0, 9.5, 6.2, 11.0, 7.6, 8.5, 6.8][i] as float; var fl := [2, 3, 1, 2, 1, 3, 2][i] as int; var style := 1 if i in [2, 4] else 0; var sd := 7 + i * 13 + i * i; var col: Color = pal[sd % pal.size()]; var gy := col.get_luminance(); col = col.lerp(Color(gy, gy, gy), 0.3); var lin := col.srgb_to_linear(); lin.a = 0.3; var top := fl * 3.2; var a := Vector3(x, 0, 0); var b := Vector3(x + L, 0, 0); var ctr := Vector2.ZERO
			var par := 0.86 if style == 0 else 0.0; cb._wall(cb.walls, a, b, -0.5, top + par, 0.0, lin, style, ctr); cb._wall(cb.walls, b, b + Vector3(0, 0, -8), -0.5, top + par, 0, lin, style, ctr); cb._wall(cb.walls, a + Vector3(0, 0, -8), a, -0.5, top + par, 0, lin, style, ctr); cb._front(a, b, L, 0.0, top, 1, false, style, col, sd, 4.0, [])
			var poly := PackedVector2Array([Vector2(x, 0), Vector2(x + L, 0), Vector2(x + L, -8), Vector2(x, -8)]); if style == 1: cb._pitched(cb._obb(poly), top, 1, sd, true, ctr)
			else: cb._roof(poly, top, Color(0.8, 0.77, 0.72), ctr)
			x += L + 1.2
		var n := Node3D.new(); W.add_child(n); var wm := ArrayMesh.new(); World._surf(wm, cb.walls, "wall", false); World._surf(wm, cb.roofs, "roof", false)
		for m in [wm, cb.base.commit(), cb.detail.commit()]: if m: var mi := MeshInstance3D.new(); mi.mesh = m; n.add_child(mi)
		var fm := MeshBuilder.new(); fm.box("concrete", Vector3(x / 2, -0.55, 6), Vector3(x + 20, 0.1, 30), Color(0.7, 0.68, 0.64), "t"); var f := MeshInstance3D.new(); f.mesh = fm.commit(); n.add_child(f); print(st, " tris ", cb.base.tris() if cb.base.has_method("tris") else 0)
		_look(Vector3(x * 0.30, 3.6, 19), Vector3(x * 0.27, 3.2, 0)); await shot("f_" + String(st).replace(" ", "") + "_a"); _look(Vector3(x * 0.76, 3.6, 19), Vector3(x * 0.73, 3.2, 0)); await shot("f_" + String(st).replace(" ", "") + "_b"); n.queue_free()
func p_hall() -> void:
	await _start("chennai", 16.5); var s: Fair.Site = main.fair.site("palace"); var n: Palace; for c in s.get_children(): if c is Palace: n = c
	main.player.teleport(n.global_transform * Vector3(0, 0.5, 24), n.global_rotation.y + PI); await get_tree().create_timer(3.0).timeout; var at := func(x: float, y: float, z: float) -> Vector3: return n.global_transform * Vector3(x, y, z)
	_look(at.call(9, 3.2, 38), at.call(0, 7.5, -5), 62); await shot("hall_a"); _look(at.call(-10, 2.0, 9), at.call(6, 6, -6), 66); await shot("hall_b")
func p_kochi() -> void: await _street("kochi")
func p_jaipur() -> void: await _street("jaipur")
func p_madurai() -> void: await _street("madurai")
func _street(id: String) -> void:
	await _start(id, 9.5); var P := World.P; var p: Vector3 = main.player.global_position; var e := P.nearest(p, 4, 0); var a := P.along(e[0], e[1]); var d: Vector3 = a[1]; var o: Vector3 = a[0]; await get_tree().create_timer(3.0).timeout; var y := World.ground(o)
	_look(Vector3(o.x, y + 2.2, o.z), Vector3(o.x, y + 3.0, o.z) + d * 20.0, 66); await shot("st_%s_a" % id); _look(Vector3(o.x, y + 2.2, o.z), Vector3(o.x, y + 3.2, o.z) - d * 20.0, 66); await shot("st_%s_b" % id)
## All new places of one town in one go: loading a town takes longest.
func p_new4() -> void:
	await _start("chennai", 9.0); var W := func(t: float) -> void: await get_tree().create_timer(t).timeout
	for k in ["terminus", "bazaar", "broker"]:
		var s: Fair.Site = main.fair.site(k); if s == null: print("NONE ", k); continue
		var n: Node3D = s; for c in s.get_children(): if c is Terminus or c is Bazaar: n = c
		var g := func(x: float, y: float, z: float) -> Vector3: return n.global_transform * Vector3(x, y, z)
		var o: Vector3 = g.call(0, 0, 13); main.player.teleport(Vector3(o.x, World.ground(o) + 0.5, o.z), n.global_rotation.y + PI); await W.call(2.5); main.player.hide(); main.hud.hide()
		match k:
			"terminus": _look(g.call(16, 5.5, 24), g.call(-3, 2.5, -4), 62); await shot("term_a"); _look(g.call(-4.0, 2.4, -7.0), g.call(14, 2.2, -8.4), 68); await shot("term_b"); main.weather.set_rain(true, true); await W.call(1.5); _look(g.call(9, 2.3, 12.5), g.call(-9, 3.4, -3), 66); await shot("term_c"); main.weather.set_rain(false, true)
			"bazaar": _look(g.call(0.3, 1.8, 17.5), g.call(-0.1, 1.8, 0), 64); await shot("baz_a"); _look(g.call(-1.2, 1.75, 3.5), g.call(2.4, 1.2, -1.5), 68); await shot("baz_b"); _look(g.call(1.3, 1.75, 2), g.call(-2.4, 1.3, -3.5), 68); await shot("baz_c")
			"broker": _look(g.call(2.6, 2.0, 6.5), g.call(-0.2, 1.6, -2), 60); await shot("broker")
	var D := 0; for d in range(1, 90): if D == 0 and Fair.festival(d) == "Republic Day": D = d
	main.sky.running = false; GameState.day = D; GameState.hour = 10.0; main.player.teleport(main.spawn_point() + Vector3.UP, 0.0); await W.call(4.0); var f: FlagDay = main.flagday; print("FLAG ", f.on()); if not f.on(): return
	main.player.teleport(f._on(-2.0, f.wide / 2 + 3.5) + Vector3.UP * 0.4, 0.0); await W.call(22.0); f._raise(1.0); _look(f._on(-HALF_, 0.9) + Vector3.UP * 2.0, f._on(2.0, -1.0) + Vector3.UP * 1.9, 60); await shot("flag_a"); _look(f._on(9.0, 1.5) + Vector3.UP * 1.9, f._on(-6, -f.wide / 2) + Vector3.UP * 2.6, 66); await shot("flag_b")
const HALF_ := 13.0
## The trees side by side, near and from far away, without loading a city.
func p_trees() -> void:
	main.menu.root.hide(); for c in main.get_children(): if c is CanvasLayer: c.hide()
	var W := Node3D.new(); add_child(W); var L := DirectionalLight3D.new(); L.rotation = Vector3(-0.8, 0.7, 0); L.shadow_enabled = true; L.light_energy = 1.3; W.add_child(L); var E := WorldEnvironment.new(); E.environment = Environment.new(); E.environment.background_mode = Environment.BG_COLOR; E.environment.background_color = Color(0.55, 0.70, 0.88); E.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.environment.ambient_light_color = Color(0.62, 0.70, 0.80); E.environment.ambient_light_energy = 0.7; E.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; W.add_child(E)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.45, 0.42, 0.34); g.material_override = gm; W.add_child(g); var x := 0.0
	for n in ["neem", "rain", "jack", "oak", "bougain"]: var m := MeshInstance3D.new(); m.mesh = Props.mesh(n); m.position = Vector3(x, 0, 0); W.add_child(m); x += 8.5
	C = Camera3D.new(); add_child(C); C.make_current(); _look(Vector3(8, 1.7, 13), Vector3(8, 3.6, 0), 62); await shot("tree_a"); _look(Vector3(22, 1.7, 14), Vector3(24, 4.6, 0), 60); await shot("tree_b"); _look(Vector3(17, 3, 60), Vector3(17, 4, 0), 40); await shot("tree_c")
func p_flowers() -> void:
	main.menu.root.hide(); for c in main.get_children(): if c is CanvasLayer: c.hide()
	var W := Node3D.new(); add_child(W); var L := DirectionalLight3D.new(); L.rotation = Vector3(-0.8, 0.7, 0); L.shadow_enabled = true; L.light_energy = 1.3; W.add_child(L); var E := WorldEnvironment.new(); E.environment = Environment.new(); E.environment.background_mode = Environment.BG_COLOR; E.environment.background_color = Color(0.55, 0.70, 0.88); E.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.environment.ambient_light_color = Color(0.62, 0.70, 0.80); E.environment.ambient_light_energy = 0.7; E.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; W.add_child(E)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.45, 0.42, 0.34); g.material_override = gm; W.add_child(g); var x := 0.0
	for n in ["rain", "rain", "rain", "rain", "rain", "rain", "rain", "rain", "rain", "rain"]: var m := MeshInstance3D.new(); m.mesh = Props.mesh(n); m.position = Vector3(x + 0.37 * W.get_child_count(), 0, 0); W.add_child(m); x += 8.5
	C = Camera3D.new(); add_child(C); C.make_current(); _look(Vector3(22, 1.7, 26), Vector3(26, 4.2, 0), 74); await shot("flow_a"); _look(Vector3(60, 1.7, 26), Vector3(62, 4.2, 0), 74); await shot("flow_b")
## Photographs of the near trees from two sides, for the far ones: --part=fartrees, then tools/far_trees.py puts them together.
func p_fartrees() -> void:
	var V := SubViewport.new(); V.own_world_3d = true; V.transparent_bg = true; V.msaa_3d = Viewport.MSAA_4X; add_child(V); var E := WorldEnvironment.new(); E.environment = Environment.new(); E.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.environment.ambient_light_color = Color.WHITE; E.environment.ambient_light_energy = 0.9; V.add_child(E); var L := DirectionalLight3D.new(); L.rotation = Vector3(-1.2, 0.4, 0); L.light_energy = 0.5; V.add_child(L)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; V.add_child(c); c.current = true; V.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for q in [["oak", 2.6, 14.5, 0.11]]:
		var w: float = q[1]; var H: float = q[2]; var y0: float = -H * q[3]; V.size = Vector2i(int(1024 * 2 * w / H), 1024); c.size = H; var m := MeshInstance3D.new(); m.mesh = Props.mesh(q[0]); V.add_child(m)
		for i in 2:
			m.rotation.y = i * PI / 2; c.position = Vector3(0, y0 + H / 2, 30); c.far = 60
			for k in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw; V.get_texture().get_image().save_png("%s/far_%s_%d.png" % [out, q[0], i])
		m.queue_free(); await get_tree().process_frame
	print("view far")
## One town as it looks now: the street, a corner with name plates, a direction board.
func p_look() -> void:
	var id := OS.get_environment("TOWN") if OS.get_environment("TOWN") != "" else "nagercoil"; var h := float(OS.get_environment("HOUR")) if OS.get_environment("HOUR") != "" else 9.0
	await _start(id, h); var P := World.P; var p: Vector3 = main.player.global_position; var e := P.nearest(p, 5, 0); var a := P.along(e[0], e[1]); var d: Vector3 = a[1]; var o: Vector3 = a[0]; await get_tree().create_timer(5.0).timeout; var y := World.ground(o)
	_look(Vector3(o.x, y + 1.9, o.z), Vector3(o.x, y + 2.7, o.z) + d * 20.0, 66); await shot("look_a"); _look(Vector3(o.x, y + 1.9, o.z), Vector3(o.x, y + 2.7, o.z) - d * 20.0, 66); await shot("look_b"); var G: Signposts = main.signposts; var k := 0; var g := 0
	for n in G.up: for m in G.up[n].get_children():
		var f: Vector3 = m.global_basis.z
		if m.has_meta("lines") and k == 0: k = 1; _look(m.global_position + f * 9 + Vector3.UP * 1.7, m.global_position + Vector3.UP * 2.6, 60); await shot("look_c")
		elif not m.has_meta("sign") and not m.has_meta("lines") and g == 0: g = 1; _look(m.global_position + (P.npos[n] - m.global_position).normalized() * 5 + Vector3.UP * 1.7, m.global_position + Vector3.UP * 2.2, 60); await shot("look_d")
## A pothole from near, dry and wet, and a street with potholes.
func p_holes() -> void:
	await _start("nagercoil", 9.0); var P := World.P; var p: Vector3 = main.player.global_position; var best := []
	for e in P.elen.size(): for h in Holes.list(e): var q: Vector3 = P.along(e, h[0])[0]; var d := q.distance_to(p); if h[2] > 0.45 and (best.is_empty() or d < best[0]): best = [d, e, h]
	var a := P.along(best[1], best[2][0]); var c: Vector3 = a[0] + a[1].cross(Vector3.UP).normalized() * best[2][1]; main.player.teleport(c + a[1] * 6.0 + Vector3.UP * 0.4, 0.0); await get_tree().create_timer(5.0).timeout; c.y = World.ground(c)
	_look(c - a[1] * 2.6 + Vector3.UP * 1.5, c, 60); await shot("hole_a"); _look(c - a[1] * 9.0 + Vector3.UP * 1.7, c + a[1] * 6.0 + Vector3.UP * 0.8, 62); await shot("hole_b")
