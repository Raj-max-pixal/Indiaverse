extends Node3D
## Dev camera for the world alone: godot --path game res://tests/view.tscn -- --out=DIR --preset=MEDIUM --v=name:place@x,up,z,yaw,pitch,hour;...   ("spawn" uses the place's own start view)
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.trim_prefix("--%s=" % n)
	return d
func _ready() -> void:
	Place.index(); Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.apply(); get_viewport().disable_3d = true
	var w := World.new(); add_child(w); var sky := DayNight.new(); add_child(sky); sky.running = false; var cam := Camera3D.new(); cam.fov = float(arg("fov", "65")); cam.far = 6000; add_child(cam); cam.current = true; w.focus = cam
	for q in arg("v", "a:chennai@spawn").split(";", false):
		var n := q.get_slice(":", 0); var r := q.get_slice(":", 1); var id := r.get_slice("@", 0); var c := r.get_slice("@", 1); var t0 := Time.get_ticks_msec(); w.open(id); var t1 := Time.get_ticks_msec(); var P := World.P; GameState.hour = 9.5
		if c.begins_with("spawn"):
			var s: Array = P.head.spawn; cam.position = Vector3(s[0], P.height(s[0], s[1] if s.size() == 2 else s[2]) + 1.7, s[1] if s.size() == 2 else s[2]); cam.rotation = Vector3(0.02, -deg_to_rad(float(P.head.look)), 0)
			if "," in c: GameState.hour = float(c.get_slice(",", 1))
		else: var f := c.split_floats(","); cam.position = Vector3(f[0], P.height(f[0], f[2]) + f[1], f[2]); cam.rotation = Vector3(deg_to_rad(f[4]), deg_to_rad(-f[3]), 0); GameState.hour = f[5]
		sky.update(); w._tick = 0; await get_tree().process_frame; await get_tree().process_frame
		while w.pending() > 0 or w.loading() < 1 or w.cover._job.size() > 0: await get_tree().process_frame
		var t2 := Time.get_ticks_msec(); get_viewport().disable_3d = false; for i in int(arg("frames", "5")): await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/v_%s.png" % [arg("out", "user://"), n]); var p := Performance; print(n, " ", id, " at ", cam.position.round(), " open=", t1 - t0, "ms stream=", t2 - t1, "ms draws=", p.get_monitor(p.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", p.get_monitor(p.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " vram=", int(p.get_monitor(p.RENDER_VIDEO_MEM_USED) / 1048576), "MB ram=", OS.get_static_memory_usage() / 1048576, "MB"); get_viewport().disable_3d = true
	get_tree().quit()
