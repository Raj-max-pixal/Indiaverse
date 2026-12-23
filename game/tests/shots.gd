extends Node
## Dev tool: godot --path game -- --script=shots --out=DIR --only=a,b --preset=MEDIUM
var main: Node
const SHOTS := {
	"menu": [], "travel": ["travel"], "settings": ["settings"], "controls": ["controls"], "webcam": ["webcam"], "map": ["map"], "credits": ["credits"],
	# place, x, z, compass direction, pitch, hour
	"street": ["chennai", -291, 313, 270, -0.08, 9.5], "temple": ["chennai", -300, 290, 285, 0.12, 16.6], "marina": ["chennai", 560, -340, 60, 0.02, 17.4], "night": ["chennai", -268, 312, 270, -0.02, 19.8], "nightm": ["hyderabad", 6, 92, 175, 0.05, 20.5], "spawnv": ["visakhapatnam", 233, -122, 60, -0.02, 9.0], "spawna": ["alappuzha", 53, 15, 90, -0.03, 9.0], "bus": ["alappuzha", 168, 96, 330, 0.0, 9.0], "close": ["chennai", -262, 318, 270, 0.0, 10.5], "crowd": ["chennai", -262, 318, 270, -0.05, 10.5], "faces": ["chennai", -291, 313, 270, -0.05, 9.5], "drive": ["chennai", -291, 313, 270, -0.12, 9.0],
	"rcar": ["chennai", 0, 0, 0, -0.13, 9.5], "rbike": ["munnar", 0, 0, 0, -0.13, 9.0], "rauto": ["hyderabad", 0, 0, 0, -0.13, 16.5], "rsport": ["visakhapatnam", 0, 0, 0, -0.13, 17.0], "events": ["events"], "beach": ["kanyakumari", 0, 0, 0, -0.12, 9.5], "bboat": ["kanyakumari", 0, 0, 0, -0.14, 16.8], "bjet": ["visakhapatnam", 0, 0, 0, -0.14, 9.5], "bsurf": ["chennai", 0, 0, 0, -0.10, 9.0], "bwave": ["kozhikode", 0, 0, 0, -0.04, 16.6], "bhouse": ["alappuzha", 0, 0, 0, -0.16, 9.0], "bferry": ["kanyakumari", 0, 0, 0, -0.14, 10.5], "bunder": ["rameswaram", 0, 0, 0, -0.1, 11.0], "swim": ["visakhapatnam", 0, 0, 0, -0.35, 9.5], "say_ta": ["chennai", -291, 313, 90, -0.02, 9.3], "say_ml": ["kochi", 0, 0, 0, -0.02, 9.3], "say_kn": ["mysuru", 0, 0, 0, -0.02, 9.3], "say_te": ["hyderabad", 6, 92, 175, -0.02, 9.3], "wet1": ["chennai", -291, 313, 90, -0.12, 19.3], "wet2": ["hyderabad", 6, 92, 175, -0.14, 16.0], "wdrive": ["visakhapatnam", 0, 0, 0, -0.12, 19.0], "bigmap": ["map"],
	"sky1": ["kanyakumari", -60, 540, 20, -0.62, 16.5], "sky2": ["bengaluru", 0, 0, 300, -0.5, 9.5], "sky3": ["chennai", -291, 313, 60, -0.45, 9.0], "talk": ["chennai", -291, 313, 270, -0.06, 9.5], "junction": ["chennai", 0, 0, 0, -0.1, 9.5],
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
			var p := World.P.roadside(Vector3(q[1], 0, q[2]), 1.0) if n in ["street", "faces", "wet1", "wet2"] else Vector3(q[1], 0, q[2]); p.y = World.P.height(p.x, p.z) + 0.3; main.player.teleport(p); await get_tree().create_timer(0.3).timeout; main.player.teleport(p); GameState.hour = q[5]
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
			if n.begins_with("say"):
				Settings.v.local_talk = true; var L: Dictionary = Local.TALK[Local.lang()]; var c: Vector3 = main.player.global_position; var dir := Vector3(-sin(main.cam.yaw), 0, -cos(main.cam.yaw)); var sd := dir.cross(Vector3.UP); var i := 0
				for r in ["woman_sari", "man_shirt"]:
					var g := CharacterRig.make(r, {"skin": Npc.SKINS[i + 1], "top": Color(0.62, 0.16, 0.24) if i == 0 else Color(0.85, 0.85, 0.78), "bottom": Color(0.62, 0.16, 0.24) if i == 0 else Color(0.2, 0.2, 0.24)}); get_tree().root.add_child(g); var w := c + dir * 2.6 + sd * (1.5 if i else -1.5); w.y = World.P.height(w.x, w.z) + 0.1; g.global_position = w; g.rotation.y = atan2(sd.x, sd.z) + (PI if i else 0.0); g.act = "talk"; Bubble.on(g, 2.05).put(L.any[0][i], 99); i += 1
				main.hud._title.hide(); await get_tree().create_timer(1.5).timeout
			elif n.begins_with("wet"): Settings.v.weather = 2; main.weather.set_rain(true, true); main.sky.update(); await get_tree().create_timer(6.0).timeout
			elif n == "beach":
				var b: Boat = null; for v in main.vehicles: if v is Boat and v.kind == "boat" and v.route.is_empty(): b = v; break
				var o := Sea.out(b.global_position); var w := b.global_position - o * (Sea.shore(b.global_position) + 5.0) + o.cross(Vector3.UP) * 9.0; w.y = World.P.height(w.x, w.z) + 0.2; main.player.teleport(w); main.cam.yaw = atan2(-o.x, -o.z) + 0.75; await get_tree().create_timer(6.0).timeout
			elif n == "wdrive":
				Settings.v.weather = 2; main.weather.set_rain(true, true); main.sky.update(); var v: Vehicle = null; for w in main.vehicles: if w.kind == "sport": v = w
				main.player.enter_vehicle(v); main.traffic.fresh = 3; GameInput.virtual = {"forward": 0.35}; await get_tree().create_timer(5.0).timeout; main.cam.yaw = v.rotation.y + PI + 0.5; main.cam.pitch = q[4]; await get_tree().create_timer(0.3).timeout
			elif n == "bunder":
				var w := Fleet.berth(18, 30, 2.2, 4.0, [], 1.0); w.y = -1.6; main.player.teleport(w); GameInput.virtual = {"crouch": 1.0, "forward": 0.4}; var o := Sea.out(w); main.cam.yaw = atan2(o.x, o.z) + 0.5; await get_tree().create_timer(2.0).timeout
			elif n == "swim":
				var w := Fleet.berth(14, 40, 1.9, 4.0, [], 1.0); w.y = -0.6; main.player.teleport(w); var o := Sea.out(w); main.cam.yaw = atan2(o.x, o.z) + 2.4; GameInput.virtual = {"forward": 1.0}; await get_tree().create_timer(3.0).timeout
			elif n in ["bsurf", "bwave"]:
				main.to_sea("surf"); Sea.big = 1.0; var b: Boat = main.player.vehicle; var wait := 0.0
				for z in 3600:
					var o := Sea.out(b.global_position); var e := angle_difference(b.rotation.y, atan2(-o.x, -o.z) + (0.45 if b.riding else 0.0)); GameInput.virtual = {"forward": 1.0 if b.riding or Sea.slope(b.global_position).dot(o) > 0.03 else 0.2, "left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1)}; if b.riding: wait += 1
					main.cam.yaw = b.rotation.y + PI + (2.3 if n == "bwave" else 0.35); main.cam.pitch = q[4]; await get_tree().physics_frame; if wait > 150: break
			elif n in ["bboat", "bjet", "bhouse", "bferry"]:
				var k: String = {"bboat": "boat", "bjet": "jetski", "bhouse": "houseboat", "bferry": "ferry"}[n]
				if n == "bferry": 
					var f: Boat = null; for v in main.vehicles: if v is Boat and v.kind == k and (v.route.size() > 0 or f == null): f = v
					var sd := Vector3(cos(f.rotation.y), 0, -sin(f.rotation.y)); main.player.set_physics_process(false); main.player.global_position = f.global_position + sd * 17 + Vector3.UP * 3; main.cam.yaw = atan2(sd.x, sd.z) + 0.5; f.pause = 0
				else:
					main.to_sea(k); var b: Boat = main.player.vehicle; b.global_position = Fleet.berth(60, 130, 2, 9, [], 1.0) if n != "bhouse" else b.global_position; var o := Sea.out(b.global_position); b.rotation.y = atan2(o.x, o.z) + 1.2; b.reset_physics_interpolation(); GameInput.virtual = {"forward": 1.0, "left": 0.25}; main.cam._idle = -99
				await get_tree().create_timer(9.0).timeout; if n != "bferry": main.cam.yaw = main.player.vehicle.rotation.y + PI + 0.9
				main.cam.pitch = q[4]; await get_tree().create_timer(0.4).timeout
			elif n.begins_with("sky"):
				main.toggle_fly(); main.fly.yaw = -deg_to_rad(q[3]); main.fly.pitch = q[4]; main.fly._to = {"sky1": 330.0, "sky2": 420.0, "sky3": 70.0}[n]; main.fly.up = main.fly._to; await get_tree().create_timer(5.0).timeout
				while main.world.pending() > 0: await get_tree().process_frame
			elif n == "junction":
				var S: Signals = main.traffic._signals; var k: int = S.axis.keys()[0]; for z in S.axis: if World.P.npos[z].distance_to(main.spawn_point()) < World.P.npos[k].distance_to(main.spawn_point()): k = z
				var c: Vector3 = World.P.npos[k]; var d: Vector3 = S.axis[k]; var w := World.P.roadside(c + d * 24) + Vector3.UP * 0.2; main.player.teleport(w); await get_tree().create_timer(0.5).timeout
				while main.world.pending() > 0: await get_tree().process_frame
				main.player.teleport(w); main.cam.yaw = atan2(d.x, d.z); main.cam.pitch = -0.2; main.cam._want = 7.0; main.cam._height = 3.5; main.traffic.fresh = 3; await get_tree().create_timer(float(arg("wait", "1.5")) + 14).timeout
			elif n == "talk":
				var f: Npc = null; for o in main.traffic.people: if o.named == "" and o.brain.job != "police" and o.state == "act" and (f == null or o.global_position.distance_to(p) < f.global_position.distance_to(p)): f = o
				f._resume(); f._leave(); var fw := Vector3(sin(f._heading), 0, cos(f._heading)); main.player.teleport(f.global_position + fw * 1.4 + Vector3.UP * 0.1, f._heading + PI); f.interact(main.player); main.cam.yaw = f._heading + 0.9; main.cam.pitch = -0.08; main.hud._title.hide(); await get_tree().create_timer(1.5).timeout; GameInput.virtual["opt2!"] = 1.0; await get_tree().create_timer(0.7).timeout
			if n in ["crowd", "close"]:     # look at the nearest pair or group
				var T: Traffic = main.traffic; var g: Array = T.people.filter(func(o): return o.named == ""); g.sort_custom(func(a, b): return a.global_position.distance_to(p) < b.global_position.distance_to(p)); var k := g.slice(0, 7); for i in k.size(): var o: Npc = k[i]; o.state = "act"; o.action = "stand"; o._t = 99; o.spot = []; o.global_position = p + Vector3(sin(yaw), 0, cos(yaw)) * ((2.6 + 0.5 * (i % 2)) if n == "crowd" else 0.4) + Vector3(cos(yaw), 0, -sin(yaw)) * (i - 3) * (0.85 if n == "crowd" else 0.6); o._heading = yaw + PI; o.rig.act = ["call", "selfie", "talk", "wave", "pray", "drink", "laugh"][i]; o.rig.hold(["phone", "phone", "", "", "", "glass", ""][i])
				main.player.rig.visible = false; if n == "close": main.cam._want = 1.3; main.cam._height = 1.5
				await get_tree().create_timer(1.2).timeout
			get_viewport().disable_3d = false; await _frames(4); GameInput.virtual = {}
		get_viewport().get_texture().get_image().save_png("%s/g_%s.png" % [out, n]); var pf := Performance; print(n, " draws=", pf.get_monitor(pf.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", pf.get_monitor(pf.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " mem=", OS.get_static_memory_usage() / 1048576, "MB vram=", int(pf.get_monitor(pf.RENDER_VIDEO_MEM_USED) / 1048576), "MB fps=", Engine.get_frames_per_second())
	get_tree().quit()
func _frames(n: int) -> void: for i in n: await RenderingServer.frame_post_draw
