extends "res://tests/smoke.gd"
## A crowd near the player: how many different people, does anybody near repeat, what does it cost. --script=crowd --out=DIR [--n=40]
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func cost() -> Array:
	for i in 6: await get_tree().process_frame
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, OS.get_static_memory_usage() / 1048576.0]
func _ready() -> void: go.call_deferred()
func go() -> void:
	for c in main.get_children(): if c is CanvasLayer: c.visible = false
	Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.apply()
	RenderingServer.global_shader_parameter_set("night", 0.0); var root := Node3D.new(); add_child(root); root.position = Vector3(0, 500, 0); var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.62, 0.66, 0.70); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.6, 0.65, 0.75); v.ambient_light_energy = 0.7; v.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment = v; root.add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.5, 0); s.light_energy = 1.7; s.shadow_enabled = true; root.add_child(s); var c := Camera3D.new(); root.add_child(c); c.fov = 40; c.current = true; c.look_at_from_position(root.position + Vector3(0, 2.6, 8.5), root.position + Vector3(0, 0.9, 0)); var a := await cost()
	var n := int(arg("n", "40")); var t0 := Time.get_ticks_usec(); var worst := 0; var L := []
	for i in n:
		var t1 := Time.get_ticks_usec(); var p := Npc.make(Brain.make(7000 + i * 13, arg("state", "Tamil Nadu"))); worst = maxi(worst, Time.get_ticks_usec() - t1); root.add_child(p); p.set_process(false); p.set_physics_process(false); p.position = Vector3((i % 10 - 4.5) * 0.85, 0, 1.6 - int(i / 10) * 1.5); L.append(p); for k in 12: p.rig.animate(0.03)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0; var b := await cost(); print("== crowd %d people: %.0f ms to build, worst %.1f ms, draws +%d, triangles +%d, buffers +%.1f MB, textures +%.1f MB, memory +%.1f MB" % [n, ms, worst / 1000.0, b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3], b[4] - a[4]])
	var combos := {}; var faces := {}; var twins := 0; var same := 0
	for i in n:
		var t: Dictionary = L[i].rig.tints; combos[People.sign_(t)] = 1; faces["%s %s %s %s" % [t.who.f, t.who.p, t.who.h, t.who.m]] = 1; if People.dress(Brain.make(7000 + i * 13, arg("state", "Tamil Nadu"))).who.f >= 0 and CharacterRig.make(L[i].brain.look, L[i].rig.tints).tints.who == t.who: same += 1
		for j in i: if People.clash(L[j].rig.tints, t): twins += 1
	for q in ["head", "hair", "ink", "lite"]:      # what the first of a kind costs
		var t1 := Time.get_ticks_usec()
		for f in 6:
			match q:
				"head": People._heads.clear(); People.head("man_tee", 1 + f, false)
				"hair": People._hair.clear(); People.hair("man_tee", "short01")
				"ink": People._inks.clear(); People._ink("check", Color(0.1 * f, 0.2, 0.3))
				"lite": Lite._ps.clear(); CharacterRig.make("man_tee", L[0].rig.tints.duplicate()).free()
		print("== one %s: %.1f ms" % [q, (Time.get_ticks_usec() - t1) / 6000.0])
	print("%s people: %d of %d combinations differ, %d of %d heads differ, %d pairs look alike, %d keep their look when copied" % ["ok  " if combos.size() == n and faces.size() == n and twins == 0 and same == n else "FAIL", combos.size(), n, faces.size(), n, twins, same])
	var out := arg("out", ""); if out != "": get_viewport().get_texture().get_image().save_png(out + "/crowd.png"); for k in 4: c.fov = 11; c.look_at_from_position(root.position + Vector3(0, 3.0, 9.5), root.position + Vector3(-3.0 + k * 2.0, 1.35, 1.0)); await cost(); get_viewport().get_texture().get_image().save_png(out + "/crowd%d.png" % k)
	get_tree().quit()
