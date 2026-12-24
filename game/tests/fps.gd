extends Node
## Measures real frame rates on the PC it runs on: standing, walking and driving in three places at LOW and MEDIUM, one minute each.
## Windows: double-click "Measure FPS.bat". By hand: INDIAVERSE.exe -- --script=fps [--places=chennai,nagercoil] [--presets=LOW] [--seconds=60] [--out=folder]
## It plays with its own empty save file and never writes the player's save or settings. The report is written again after every run.
const MODES := ["standing", "walking", "driving"]
var main: Node
var P: Player
var W: RefCounted
var out := ""
var secs := 60.0
var rows: Array = []
var T := PackedFloat64Array()        # milliseconds of every picture of the running measurement
var rec := false
var last := 0
var notes: Array = []
var went := 0.0
var path := PackedVector3Array()
var car: Vehicle
var _rng := RandomNumberGenerator.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.trim_prefix("--" + k + "=")
	return d
func wait(t: float) -> void:
	var e := Time.get_ticks_msec() + int(t * 1000); while Time.get_ticks_msec() < e: await get_tree().process_frame
func note(t: String) -> void: if rec and not t in notes: notes.append(t)
func _notification(w: int) -> void: if w == NOTIFICATION_APPLICATION_FOCUS_OUT: note("window lost focus")
func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec()
	if rec: T.append((t - last) / 1000.0); if get_tree().paused: note("paused")
	last = t

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; P = main.player
	DirAccess.make_dir_recursive_absolute("user://fps"); GameState.PATH = "user://fps/save.json"
	secs = maxf(1.0, float(arg("seconds", "60"))); out = arg("out", ProjectSettings.globalize_path("user://fps")).trim_suffix("/").trim_suffix("\\"); DirAccess.make_dir_recursive_absolute(out)
	while main.state != main.MENU: await get_tree().process_frame
	var presets := arg("presets", "LOW,MEDIUM").split(","); var places := arg("places", "chennai,kanyakumari,nagercoil").split(",")
	for p in presets: if not Settings.PRESETS.has(p): printerr("FPS unknown preset ", p); get_tree().quit(2); return
	for p in places: if not Place.index().has(p): printerr("FPS unknown place ", p); get_tree().quit(2); return
	if DisplayServer.get_name() != "headless" and "--window" not in OS.get_cmdline_user_args(): get_window().mode = Window.MODE_FULLSCREEN; get_window().grab_focus()
	await wait(1.0)
	for id in places:
		_preset(presets[0]); main.new_game(id); GameState.mission = 99; GameState.more["tips"] = true
		while main.state != main.PLAY or World.P.id != id: await get_tree().process_frame
		W = World.P; _clear_way(id)
		for p in presets:
			_preset(p)
			for m in MODES: await _run(id, p, m)
	print("FPS finished: ", out.path_join("INDIAVERSE-FPS.txt")); GameInput.virtual = {}; get_tree().quit()

## The preset exactly as the player gets it, without the helpers that would hide a slow picture.
func _preset(p: String) -> void:
	Settings.use_preset(p); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.v.show_fps = true; Settings.v.attacks = false; Settings.apply()

func _run(id: String, preset: String, mode: String) -> void:
	_rng.seed = hash(id); notes = []; went = 0.0; GameInput.virtual = {}; if P.vehicle: P.leave_vehicle()
	GameState.hour = 10.0; GameState.health = 100.0; GameState.energy = 1.0; GameState.hunger = 0.0; Weather.rain = 0.0
	var at := _start(); path = _wander(at.e)
	await _place(at.x); main.traffic.fresh = 2.5
	if mode == "driving": await _car(at.x)
	await wait(5.0)                                  # streets, people and shaders settle
	T.clear(); rec = true; last = Time.get_ticks_usec(); var t0 := last; var old: Vector3 = P.global_position; var i := 0; var still := 0.0; var back := 0.0; var tries := 0; var was := last
	while Time.get_ticks_usec() - t0 < secs * 1e6:
		await get_tree().physics_frame
		var now := Time.get_ticks_usec(); var dt := (now - was) / 1e6; was = now; GameState.health = 100.0
		if mode == "standing": continue
		if mode == "driving" and P.vehicle != car: note("left the vehicle"); break
		var body: Node3D = car if mode == "driving" else P; var p := body.global_position; var speed: float = car.speed if mode == "driving" else 0.0
		var m := p.distance_to(old); old = p; went += m; still = still + dt if m < 0.4 * dt else maxf(0.0, still - dt); back -= dt
		while i < path.size() - 1 and Vector2(path[i].x - p.x, path[i].z - p.z).length() < (5.0 + absf(speed) * 0.25 if mode == "driving" else 2.5): i += 1
		if i >= path.size() - 1: path = _wander(W.nearest(p, 9, 3)[0]); i = 0; note("route ended, new route")
		var to := path[i] - p; to.y = 0
		if still > 2.0:
			still = 0.0; tries += 1; back = 1.2
			if tries % 4 == 0: i = mini(i + 4, path.size() - 1); note("stuck, put back on the street"); _put(path[i], mode); old = body.global_position; back = 0.0
		if mode == "driving": _steer(to, back)
		else: P.cam.yaw = atan2(to.x, to.z) + PI; GameInput.virtual = {"forward": 1.0} if back <= 0 else {"forward": 0.6, "left" if tries % 2 == 0 else "right": 1.0}
	await get_tree().process_frame; await get_tree().process_frame; rec = false; GameInput.virtual = {}      # a stall at the very end counts too
	if mode == "driving": if P.vehicle: P.leave_vehicle(); main.vehicles.erase(car); if is_instance_valid(car): car.queue_free()
	_row(id, preset, mode); _write(); await wait(0.5)

func _steer(to: Vector3, back: float) -> void:
	var e := angle_difference(car.rotation.y, atan2(to.x, to.z)); var f := Vector3(sin(car.rotation.y), 0, cos(car.rotation.y)); var want := 14.0 if absf(e) < 0.25 else (6.0 if absf(e) < 0.8 else 3.0)
	want = minf(want, maxf(2.0, main.traffic.gap_ahead(car, f) * 1.2))
	if back > 0: GameInput.virtual = {"back": 1.0, "left" if e < 0 else "right": 0.8}
	else: GameInput.virtual = {"left": clampf(e * 2.5, 0, 1), "right": clampf(-e * 2.5, 0, 1), "forward": 1.0 if car.speed < want else 0.0, "back": 1.0 if car.speed > want + 2 else 0.0}

# --- where ---------------------------------------------------------------------------
func _ok(e: int) -> bool: return W.ecls(e) <= 6 and W.ewidth(e) >= 4.5
func _lane(e: int, s: float, d := 1) -> Vector3:
	var a: Array = W.along(e, s, d); var w: float = W.ewidth(e); var q: Vector3 = a[0] + Vector3.UP.cross(a[1]).normalized() * (0.0 if W.eoneway(e) or w < 5 else w * 0.22); q.y = a[0].y if W.ebridge(e) else World.ground(q); return q
## The street nearest to where a new game starts, so every run of a place begins at the same spot.
func _start() -> Dictionary:
	var c: Vector3 = main.spawn_point(); var best := -1; var bd := INF
	for e in W.elen.size(): if _ok(e) and W.elen[e] > 25 and not W.ebridge(e): var d: float = (W.along(e, 6)[0] as Vector3).distance_to(c); if d < bd: bd = d; best = e
	var t: Vector3 = W.along(best, 6)[1]; return {"e": best, "x": Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), _lane(best, 6) + Vector3.UP * 0.1)}
## Points along the streets: at each crossing one of the straighter ways on, away from the edge of the place.
func _wander(e: int) -> PackedVector3Array:
	var o := PackedVector3Array(); var cur := e; var dir := 1
	for step in 60:
		for i in range(1, ceili(W.elen[cur] / 8.0) + 1): o.append(_lane(cur, minf(i * 8.0, W.elen[cur]), dir))
		var t: Vector3 = W.along(cur, W.elen[cur], dir)[1]; var best := -1; var bd := -0.6
		for q in W.nodes[W.enode(cur, 1 if dir > 0 else 0)]:
			if q / 2 == cur or not _ok(q / 2) or W.eoneway(q / 2) and q % 2 == 1: continue
			var u := W.along(q / 2, W.elen[q / 2], 1 if q % 2 == 0 else -1)[0] as Vector3; if maxf(absf(u.x), absf(u.z)) > W.R - 80: continue
			var d: float = (W.along(q / 2, 0, 1 if q % 2 == 0 else -1)[1] as Vector3).dot(t) + _rng.randf() * 0.5; if d > bd: bd = d; best = q
		if best < 0: break
		cur = best / 2; dir = 1 if best % 2 == 0 else -1
	return o
## Parked vehicles that stand on the test route go away once, before the first run of a place: every run then sees the same streets.
func _clear_way(id: String) -> void:
	_rng.seed = hash(id); var way := _wander(_start().e).slice(0, 120)
	for v in main.vehicles.duplicate():
		if not is_instance_valid(v) or v is Boat or v is Aeroplane: continue
		for q in way: if Vector2(q.x - v.global_position.x, q.z - v.global_position.z).length() < 5.0: main.vehicles.erase(v); v.queue_free(); break
func _place(x: Transform3D) -> void:
	var yaw := x.basis.get_euler().y; P.teleport(x.origin + Vector3.UP * 0.2, yaw); P.cam.yaw = yaw + PI; P.cam.snap(); var t := Time.get_ticks_msec()
	await wait(0.5); while (not main.world.ready_at(x.origin) or main.world.pending() > 0) and Time.get_ticks_msec() - t < 60000: await get_tree().process_frame
	P.teleport(x.origin + Vector3.UP * 0.2, yaw); P.cam.yaw = yaw + PI; P.cam.snap()
func _car(x: Transform3D) -> void:
	for c in main.traffic.cars.duplicate(): if c.global_position.distance_to(x.origin) < 12: main.traffic.cars.erase(c); c.queue_free()
	car = Vehicle.make("car", x, Color(0.9, 0.3, 0.05)); car.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(car); main.vehicles.append(car); P.enter_vehicle(car); P.cam.yaw = car.rotation.y + PI; P.cam.snap(); await get_tree().physics_frame
func _put(q: Vector3, mode: String) -> void:
	if mode == "driving": car.global_position = q + Vector3.UP * 0.3; car.speed = 0.0; car.reset_physics_interpolation()
	else: P.teleport(q + Vector3.UP * 0.3, P.heading)

# --- the report ------------------------------------------------------------------------
func _row(id: String, preset: String, mode: String) -> void:
	var S := T.duplicate(); S.sort(); var sum := 0.0; for x in S: sum += x
	var n := maxi(1, S.size() / 100); var slow := 0.0; for k in n: slow += S[S.size() - 1 - k]
	var low := INF; var acc := 0.0; var c := 0
	for x in T: acc += x; c += 1; if acc >= 1000.0: low = minf(low, c * 1000.0 / acc); acc = 0.0; c = 0
	var fps := S.size() * 1000.0 / sum
	rows.append({"place": id, "preset": preset, "mode": mode, "fps": fps, "low": low if low < INF else fps, "low1": n * 1000.0 / slow, "worst": S[-1], "s": sum / 1000.0, "m": went, "notes": ", ".join(notes)})
	print("FPS ", rows[-1])
func text() -> String:
	var s := DisplayServer.screen_get_size(); var w := get_window().size
	var o := PackedStringArray(["INDIAVERSE frame rates, version %s, %s" % [ProjectSettings.get_setting("application/config/version"), Time.get_datetime_string_from_system(false, true)],
		"Processor: %s, %d threads, %.1f GB memory" % [OS.get_processor_name(), OS.get_processor_count(), OS.get_memory_info().physical / 1073741824.0], "Graphics: %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()],
		"System: %s %s. Screen %dx%d, picture %dx%d" % [OS.get_name(), OS.get_version(), s.x, s.y, w.x, w.y], "Adaptive resolution, automatic quality and V-Sync off. 10 in the morning, no rain. Runs done: %d" % rows.size(), "",
		"| Place | Preset | Mode | Average FPS | Slowest second | 1% low | Longest picture (ms) | Seconds | Metres | Notes |", "|---|---|---|---:|---:|---:|---:|---:|---:|---|"])
	for r in rows: o.append("| %s | %s | %s | %.1f | %.1f | %.1f | %.0f | %.0f | %.0f | %s |" % [r.place, r.preset, r.mode, r.fps, r.low, r.low1, r.worst, r.s, r.m, r.notes])
	return "\r\n".join(o) + "\r\n"
func _write() -> void:
	var f := FileAccess.open(out.path_join("INDIAVERSE-FPS.txt"), FileAccess.WRITE)
	if f == null: out = ProjectSettings.globalize_path("user://fps"); f = FileAccess.open(out.path_join("INDIAVERSE-FPS.txt"), FileAccess.WRITE)
	if f: f.store_string(text())
