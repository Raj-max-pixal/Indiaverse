extends "res://tests/look9.gd"
## What the graphics chip has to do in a street, per preset, and what each feature costs. Times come from the software renderer: compare them with each other only.
func _ready() -> void:
	P = main.player; while main.state != 0: await get_tree().process_frame
	var preset := "LOW"; var pl := "chennai"; for q in OS.get_cmdline_user_args():
		if q.begins_with("--preset="): preset = q.get_slice("=", 1)
		if q.begins_with("--place="): pl = q.get_slice("=", 1)
	Settings.use_preset(preset); Settings.v.auto = false; Settings.v.adaptive = false; get_viewport().disable_3d = true; main.new_game(pl); while main.state != 2: await get_tree().process_frame
	await secs(3.0); get_viewport().disable_3d = false; GameState.hour = 11.0; await line(preset + " day")
	var env: Environment = main.sky.env; var sun: DirectionalLight3D = main.sky.sun
	sun.shadow_enabled = false; await line(" no shadow"); sun.shadow_enabled = true
	env.glow_enabled = false; await line(" no glow"); env.glow_enabled = Settings.v.glow
	Settings.v.film = false; Settings.changed.emit(); await line(" no film look"); Settings.v.film = true; Settings.changed.emit()
	var g := []; for k in main.world.chunks: for m in main.world.chunks[k].get_children(): if m is MultiMeshInstance3D: g.append(m)
	for m in g: m.visible = false
	await line(" no props"); for m in g: m.visible = true
	main.world.cover.visible = false; await line(" no weeds"); main.world.cover.visible = true
	var h := []; for m in get_tree().get_nodes_in_group("npc"): m.visible = false; h.append(m)
	await line(" no people"); for m in h: if is_instance_valid(m): m.visible = true
	for k in main.world._far: main.world._far[k].visible = false
	await line(" no skyline"); for k in main.world._far: main.world._far[k].visible = true
	get_viewport().scaling_3d_scale *= 0.5; await line(" half size"); get_tree().quit()
func line(n: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec(); for i in 3: await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t) / 3000.0; var R := RenderingServer; print("%-16s %6.0f ms   draws %5d   triangles %7d   objects %5d   video %d MB" % [n, ms, R.get_rendering_info(R.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), R.get_rendering_info(R.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
