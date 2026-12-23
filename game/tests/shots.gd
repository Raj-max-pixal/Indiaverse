extends Node
## Dev tool: godot --path game -- --script=shots --out=DIR --only=a,b --preset=MEDIUM
var main: Node
const SHOTS := {
	"menu": [], "travel": ["travel"], "settings": ["settings"], "controls": ["controls"], "webcam": ["webcam"], "map": ["map"], "credits": ["credits"],
	# place, x, z, compass direction, pitch, hour
	"street": ["chennai", -291, 313, 270, -0.08, 9.5], "temple": ["chennai", -300, 290, 285, 0.12, 16.6], "marina": ["chennai", 560, -340, 60, 0.02, 17.4], "night": ["chennai", -268, 312, 270, -0.02, 19.8], "nightm": ["hyderabad", 6, 92, 175, 0.05, 20.5], "spawnv": ["visakhapatnam", 233, -122, 60, -0.02, 9.0], "spawna": ["alappuzha", 53, 15, 90, -0.03, 9.0], "bus": ["alappuzha", 168, 96, 330, 0.0, 9.0], "close": ["chennai", -262, 318, 270, 0.0, 10.5], "crowd": ["chennai", -262, 318, 270, -0.05, 10.5], "faces": ["chennai", -291, 313, 270, -0.05, 9.5], "drive": ["chennai", -291, 313, 270, -0.12, 9.0],
	"rcar": ["chennai", 0, 0, 0, -0.13, 9.5], "rbike": ["munnar", 0, 0, 0, -0.13, 9.0], "rauto": ["hyderabad", 0, 0, 0, -0.13, 16.5], "rsport": ["visakhapatnam", 0, 0, 0, -0.13, 17.0], "events": ["events"],
	"plane": ["munnar", 0, 0, 0, -0.2, 9.5], "fall": ["kanyakumari", 0, 0, 0, -0.5, 16.5], "chute": ["visakhapatnam", 0, 0, 0, -0.35, 9.5],
	"madurai": ["madurai", 172, -62, 285, 0.12, 16.5], "kanya": ["kanyakumari", -60, 540, 105, -0.02, 17.6], "munnar": ["munnar", 141, 49, 200, -0.02, 8.5], "jatayu": ["jatayu", -100, -118, 172, 0.02, 15.5], "alapp": ["alappuzha", 120, 30, 90, -0.03, 9.0], "hampi": ["hampi", -669, 63, 270, 0.05, 17.0], "mysuru": ["mysuru", 20, 90, 270, 0.05, 16.0], "charminar": ["hyderabad", 2, 85, 175, 0.08, 16.4], "vizag": ["visakhapatnam", 260, -122, 95, -0.02, 9.0],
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
			GameState.place = arg("place", "chennai"); main._load_then(main.open_menu); while main.state != 0: await get_tree().process_frame
			await get_tree().create_timer(0.4).timeout
			if q.size() == 1: main.menu.open(q[0])
			while main.world.pending() > 0: await get_tree().process_frame
			get_viewport().disable_3d = false; await _frames(4)
		else:
			GameState.reset(); GameState.mission = 99; GameState.place = q[0]; GameState.position = Vector3.ZERO; GameState.hour = q[5]; main._enter(); while main.state != 2 or World.P.id != q[0]: await get_tree().process_frame
			var p := World.P.roadside(Vector3(q[1], 0, q[2]), 1.0) if n in ["street", "faces"] else Vector3(q[1], 0, q[2]); p.y = World.P.height(p.x, p.z) + 0.3; main.player.teleport(p); await get_tree().create_timer(0.3).timeout; main.player.teleport(p); GameState.hour = q[5]
			while main.world.pending() > 0: await get_tree().process_frame
			var yaw := PI - deg_to_rad(q[3]); main.cam.yaw = yaw + PI; main.player.heading = yaw; main.cam.pitch = q[4]; main.cam.snap(); main.sky.running = false; main.sky.update()
			if n == "drive": var v: Vehicle = main.vehicles[0]; main.player.enter_vehicle(v); GameInput.virtual = {"forward": 1.0}; main.cam.yaw = v.rotation.y + PI
			elif n == "faces": main.player.heading = yaw + PI * 0.95; main.player.rig.head_look = Vector2.ZERO; main.cam._want = 1.0; main.cam._height = 1.6
			elif n == "street": GameInput.virtual = {"forward": 1.0}
			await get_tree().create_timer(float(arg("wait", "1.5"))).timeout
			if n in ["rcar", "rbike", "rauto", "rsport"]:
				main.begin_event({"rcar": "car", "rbike": "bike", "rauto": "auto", "rsport": "sport"}[n]); while main.race.state != Race.COUNT: await get_tree().process_frame
				while main.world.pending() > 0: await get_tree().process_frame
				main.cam.pitch = q[4]
				if arg("side", "") != "": main.cam.yaw = main.race.car.rotation.y + float(arg("side", "")); main.cam._want = 3.2; main.hud.visible = false; for z in 12: await get_tree().process_frame
				if arg("run", "") != "": while main.race.state != Race.RUN or main.race.time < float(arg("run", "")): GameInput.virtual = {"forward": 1.0}; await get_tree().process_frame
			elif n in ["plane", "fall", "chute"]:
				var D: Skydive = main.sky_dive; D.start(); await get_tree().create_timer(1.0).timeout
				if n != "plane": while (D._plane.global_position - D.target).dot(D._dir) < (-60 if n == "chute" else -330): await get_tree().physics_frame
				if n != "plane": D.jump(); await get_tree().create_timer(2.0 if n == "fall" else 9.0).timeout
				if n == "chute": D.deploy(); await get_tree().create_timer(6.0).timeout
				main.cam.pitch = q[4]; main.cam.yaw = main.player.heading + PI + (0.8 if n != "fall" else 0.6)
			if n in ["crowd", "close"]:     # look at the nearest pair or group
				var T: Traffic = main.traffic; var g: Array = T.people.filter(func(o): return o.named == ""); g.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p)); var k := g.slice(0, 7); for i in k.size(): var o: Npc = k[i]; o.state = "act"; o.action = "stand"; o._t = 99; o.spot = []; o.global_position = p + Vector3(sin(yaw), 0, cos(yaw)) * ((2.6 + 0.5 * (i % 2)) if n == "crowd" else 0.4) + Vector3(cos(yaw), 0, -sin(yaw)) * (i - 3) * (0.85 if n == "crowd" else 0.6); o._heading = yaw + PI; o.rig.act = ["call", "selfie", "talk", "wave", "pray", "drink", "laugh"][i]; o.rig.hold(["phone", "phone", "", "", "", "glass", ""][i])
				main.player.rig.visible = false; if n == "close": main.cam._want = 1.3; main.cam._height = 1.5
				await get_tree().create_timer(1.2).timeout
			get_viewport().disable_3d = false; await _frames(4); GameInput.virtual = {}
		get_viewport().get_texture().get_image().save_png("%s/g_%s.png" % [out, n]); var pf := Performance; print(n, " draws=", pf.get_monitor(pf.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", pf.get_monitor(pf.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " mem=", OS.get_static_memory_usage() / 1048576, "MB vram=", int(pf.get_monitor(pf.RENDER_VIDEO_MEM_USED) / 1048576), "MB fps=", Engine.get_frames_per_second())
	get_tree().quit()
func _frames(n: int) -> void: for i in n: await RenderingServer.frame_post_draw
