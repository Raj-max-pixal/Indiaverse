extends Node
## Dev tool: godot --path game -- --script=shots --out=DIR --only=a,b --preset=MEDIUM
var main: Node
const SHOTS := {
	"menu": [], "loadmenu": ["settings"], "controls": ["controls"], "webcam": ["webcam"],
	"street": [Vector3(38, 0.3, 6.6), -PI / 2, -0.10, 9.5], "shops": [Vector3(30, 0.3, 3.0), PI * 0.93, -0.02, 9.5], "homes": [Vector3(3, 0.3, 40), 0.35, 0.02, 15.5],
	"temple": [Vector3(38, 0.3, -76), 0.0, 0.16, 16.3], "court": [Vector3(47, 0.3, -97), 0.25, 0.05, 10.0], "beach": [Vector3(332, 0.3, -8), -PI * 0.42, -0.05, 17.4], "night": [Vector3(38, 0.3, 6.6), -PI / 2, -0.08, 20.0], "face": [Vector3(24, 0.3, 5.0), PI * 0.8, -0.05, 9.5], "drive": [Vector3(47, 0.3, 4), -PI / 2, -0.15, 9.0], "top": [Vector3(38, 0.3, 6.6), -PI / 2, -0.6, 11.0], "btop": [Vector3(350, 0.3, -20), -PI * 0.5, -1.1, 11.0], "autos": [Vector3(43, 0.3, 1.5), -PI * 0.62, -0.1, 9.5], "faces": [Vector3(24, 0.3, 5.0), PI * 0.8, -0.05, 9.5], "park": [Vector3(190, 0.3, 90), PI * 0.8, -0.05, 8.0],
}
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.get_slice("=", 1)
	return d
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.apply()
	get_viewport().disable_3d = true
	while main.state != 0: await get_tree().process_frame
	var only := arg("only", "").split(",", false); var out := arg("out", "user://")
	for n in SHOTS:
		if only.size() > 0 and not n in only: continue
		var q: Array = SHOTS[n]; get_viewport().disable_3d = true
		if q.size() < 2:
			if main.state != 0: main.open_menu()
			await get_tree().create_timer(0.4).timeout
			if q.size() == 1: main.menu.open(q[0])
			while main.world.pending() > 0: await get_tree().process_frame
			get_viewport().disable_3d = false; await _frames(4)
		else:
			GameState.reset(); GameState.position = q[0]; GameState.hour = q[3]; main._enter(); while main.state != 2: await get_tree().process_frame
			while main.world.pending() > 0: await get_tree().process_frame
			main.cam.yaw = q[1]; main.cam.pitch = q[2]; main.cam.snap(); main.sky.running = false; main.sky.update()
			if n == "drive": main.player.enter_vehicle(main.vehicles[0]); GameInput.virtual = {"forward": 1.0}; main.cam.yaw = q[1]
			elif n == "faces": main.player.heading = PI * 1.75; main.player.rig.head_look = Vector2.ZERO; main.cam._want = 1.0; main.cam._height = 1.6; main.cam.yaw = PI * 1.8
			elif n == "street": GameInput.virtual = {"forward": 1.0}
			await get_tree().create_timer(float(arg("wait", "1.5"))).timeout; get_viewport().disable_3d = false; await _frames(4); GameInput.virtual = {}
		get_viewport().get_texture().get_image().save_png("%s/g_%s.png" % [out, n]); var pf := Performance; print(n, " draws=", pf.get_monitor(pf.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", pf.get_monitor(pf.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " mem=", OS.get_static_memory_usage() / 1048576, "MB vram=", int(pf.get_monitor(pf.RENDER_VIDEO_MEM_USED) / 1048576), "MB fps=", Engine.get_frames_per_second())
	get_tree().quit()
func _frames(n: int) -> void: for i in n: await RenderingServer.frame_post_draw
