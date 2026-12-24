extends Node
## Films the running game for the README: every fifth step at 60 steps a second is saved, so the film has 12 pictures a second.
## godot --fixed-fps 60 --path . -- --script=film --scene=race:munnar:bike --out=/folder ; tools/readme_gifs.sh makes GIFs of the pictures.
var main: Node
var P: Node
var dir := ""
var n := 0
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.trim_prefix("--" + k + "=")
	return d
func say(t: String) -> void: printerr("film ", Time.get_ticks_msec() / 1000, " s ", t)
func steps(k: int) -> void: for i in k: await get_tree().physics_frame
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; P = main.player; Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.v.show_fps = false; Settings.apply(); dark(true)
	while main.state != 0: await get_tree().process_frame
	say("menu")
	var q := arg("scene", "walk:chennai").split(":"); dir = arg("out", "user://film") + "/" + "_".join(q); DirAccess.make_dir_recursive_absolute(dir)
	GameState.reset(); GameState.mission = 99; GameState.place = q[1]; main._enter(); while main.state != 2: await get_tree().process_frame
	say("in the place"); GameState.more["tips"] = true; main.hud.visible = true; await call("f_" + q[0], q); print("FILM ", dir, " ", n); get_tree().quit()
func dark(on: bool) -> void: RenderingServer.render_loop_enabled = not on      # draws nothing between two pictures
func ready_here() -> void: while main.world.pending() > 0: await get_tree().process_frame
func roll(pictures: int, each := Callable()) -> void:
	for i in pictures:
		for k in 5: if each.is_valid(): each.call()
		if get_tree().paused: await get_tree().process_frame
		else: await steps(4)
		dark(false); await get_tree().process_frame; await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dir, n], 0.93); n += 1; dark(true); if n % 10 == 1: say(str(n))
func f_race(q: PackedStringArray) -> void:
	GameState.hour = float(q[3]) if q.size() > 3 else 16.0; main.pause(); main.begin_event(q[2]); var R: Race = main.race; while R.state in [Race.LOADING, Race.INTRO]: await get_tree().process_frame
	var v := Race.speeds(R.c, q[2]); var hold := func() -> void:
		var c := R.car; var a := R.at(R.i + 1.5 + absf(c.speed) * 0.17) - c.global_position; var e := wrapf(atan2(a.x, a.z) - c.rotation.y, -PI, PI); var want: float = v[R.idx(R.i)] * 0.95
		GameInput.virtual = {"left": clampf(e * 3, 0, 1), "right": clampf(-e * 3, 0, 1), "forward": 1.0 if c.speed < want else 0.0, "back": 1.0 if c.speed > want + 1.5 else 0.0}
	say("grid")
	while R.state != Race.RUN: hold.call(); await get_tree().physics_frame
	for i in 330: hold.call(); await get_tree().physics_frame
	await roll(66, hold)
func f_dive(_q: PackedStringArray) -> void:
	GameState.hour = 9.5; main.begin_event("skydive"); await steps(200); await ready_here(); Input.action_press("jump") if InputMap.has_action("jump") else null; GameInput.virtual = {"jump": 1.0}; await steps(20); GameInput.virtual = {}; await steps(60)
	await roll(30); GameInput.virtual = {"jump": 1.0}; await roll(3); GameInput.virtual = {"left": 0.4}; await roll(33)
func f_sea(q: PackedStringArray) -> void:
	GameState.hour = 9.0; main.begin_event(q[2]); await steps(200); await ready_here(); GameInput.virtual = {"forward": 1.0}; await steps(200); var i := [0]; await roll(60, func() -> void: i[0] += 1; GameInput.virtual = {"forward": 1.0, "left": 0.5 if i[0] % 200 < 90 else 0.0, "right": 0.5 if i[0] % 200 > 120 else 0.0})
func f_walk(q: PackedStringArray) -> void:
	GameState.hour = float(q[2]) if q.size() > 2 else 10.0; if q.size() > 3: GameState.day = int(q[3])
	await ready_here(); await steps(240); GameInput.virtual = {"forward": 1.0}; await steps(30); await roll(60); GameInput.virtual = {}
func f_map(_q: PackedStringArray) -> void:
	main.pause(); main.menu.open("map"); for i in 20: await get_tree().process_frame
	var m: BigMap = main.menu._big; m.at = Vector2(0, 0); m.zoom_by(0.0001); m.at = m.from(m.size / 2); var a := m.at; var z0 := m.z; var b := m.here()
	for g in 70: var t := smoothstep(0.05, 0.9, g / 69.0); m.z = z0 * pow(140.0 / z0, t); m.at = b + (a - b) * z0 / m.z * (1.0 - t); m._sync(); await get_tree().process_frame; await roll(1)
func f_day(_q: PackedStringArray) -> void:
	GameState.hour = 5.6; await ready_here(); await steps(200); await roll(72, func() -> void: GameState.hour = fmod(GameState.hour + 18.0 / 360.0, 24.0); main.sky.update())
