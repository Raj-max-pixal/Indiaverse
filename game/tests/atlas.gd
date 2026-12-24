extends "res://tests/arrive.gd"
## The one map of India: states, capital, districts, places inside, 3D view. --script=atlas ; with --shots it saves pictures
func _ready() -> void:
	main = get_parent(); await secs(0.5); if "--shots" in OS.get_cmdline_user_args(): Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.view_chunks = 1; Settings.v.shadows = 0
	main.new_game("chennai"); while main.state != 2: await get_tree().process_frame
	P = main.player; await secs(1.0); var M = main.menu; GameState.pin = Vector2.INF; main.pause(); M.open("map"); await secs(1.6); await shot("india")
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--only="):
			M._open_city(q.get_slice("=", 1)); await secs(0.6)
			for i in 200:
				if M._peek.ready_ >= 9: break
				await get_tree().process_frame
			M._open_g = "Malls and cinemas"; M._list(); for i in 3: await get_tree().process_frame
			await shot("city_" + q.get_slice("=", 1)); get_tree().quit(); return
	check(Atlas.states()[0] == "Tamil Nadu" and Atlas.states().size() >= 28, "states in words, the south first", Atlas.states().size())
	var near := 0; for s in Atlas.states(): near += int(Atlas.districts(s).size() > 0)
	check(near >= 28, "districts for every state", near); var hits: Array = M._big._hits.filter(func(q): return q.size() > 3); check(hits.size() >= 12, "names on the map can be clicked", hits.size())
	for s in ["Tamil Nadu", "Kerala", "Karnataka", "Telangana"]: var c := Atlas.capital(s); check(c.size() == 3 and c[1] != "", "%s: capital %s is built" % [s, c[0]])
	var t := hits.filter(func(q): return q[1] == "Tamil Nadu"); if t.size() > 0: click(M._big, t[0][0]); await secs(1.0)
	check(M._state == "Tamil Nadu", "a click on Tamil Nadu opens it", M._state); await shot("state"); check(texts(M._side).any(func(x): return x.contains("Chennai")) and texts(M._side).any(func(x): return x.begins_with("Kany")), "its capital and districts are listed", texts(M._side).size())
	M._open_city("chennai"); await secs(1.2); check(texts(M._side).any(func(x): return x.contains("Shops")), "Chennai: list of what is inside", texts(M._side)); check(M._right.visible, "3D view on the right")
	for i in 60:
		if M._peek.ready_ >= M._peek.want_ and M._peek.want_ > 0: break
		await secs(0.25)
	check(M._peek.ready_ >= 9, "   nine blocks of real houses", M._peek.ready_); await secs(0.5); await shot("city")
	var g: Array = Atlas.inside("chennai").filter(func(q): return q[0] == "Malls and cinemas")[0][1]; M._spot(g[0][0], g[0][2]); await secs(4.0); check(Vector2(M._peek._mid.x - g[0][2].x, M._peek._mid.z - g[0][2].z).length() < 2.0, "a click on %s shows it in 3D" % g[0][0], M._peek._mid); await shot("spot")
	var t0 := Time.get_ticks_msec(); M._open_city("kochi")
	for i in 80:
		if M._peek.ready_ >= 9: break
		await secs(0.25)
	check(M._peek.ready_ >= 6, "another city shows in 3D without going there", "%d blocks, %d ms" % [M._peek.ready_, Time.get_ticks_msec() - t0]); check(World.P.id == "chennai", "   and you are still in Chennai"); await secs(0.5); await shot("kochi")
	M._open_state("Tamil Nadu"); M._district("Salem"); await secs(0.6); check(GameState.pin_name != "", "a district without a built place puts a pin on its main town", GameState.pin_name)
	M._open_city("kochi"); check(main.travel_pin(GameState.pin), "Go there"); await secs(0.2); while main.state != 2: await get_tree().process_frame
	check(World.P.id == "kochi", "   arrived in Kochi", World.P.id); print("ARRIVE atlas: %d passed, %d failed" % [good, bad_]); get_tree().quit()
func texts(n: Node) -> Array: return n.get_children().map(func(c): return str(c.text) if c is Button or c is Label else "")
func click(c: Control, p: Vector2) -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; c._gui_input(e)
func shot(n: String) -> void:
	if not "--shots" in OS.get_cmdline_user_args(): return
	await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/atlas_" + n + ".png")
