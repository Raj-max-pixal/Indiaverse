extends SceneTree
## Films the game's own character acting out BodySync gestures, as a stand-in for a webcam.
## godot --path game --script res://tests/mocap.gd -- OUT_DIR [kind]
const FPS := 30
var rig: CharacterRig
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; root.size = Vector2i(640, 480); var kind := a[1] if a.size() > 1 else "man_shirt"
	var w := WorldEnvironment.new(); w.environment = Environment.new(); w.environment.background_mode = Environment.BG_COLOR; w.environment.background_color = Color(0.62, 0.60, 0.56); w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; w.environment.ambient_light_color = Color(0.7, 0.7, 0.72); root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.6, 0); root.add_child(l); var c := Camera3D.new(); c.fov = 48; root.add_child(c); c.look_at_from_position(Vector3(0, 1.25, 2.55), Vector3(0, 1.0, 0)); c.current = true
	rig = CharacterRig.make(kind, {"skin": Color(0.85, 0.69, 0.57), "top": Color(0.35, 0.55, 0.85), "bottom": Color(0.2, 0.2, 0.26)}); root.add_child(rig); var n := 0
	for i in int(26.5 * FPS):
		_pose(i / float(FPS)); rig.animate(1.0 / FPS); await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%05d.png" % [out, n]); n += 1
	quit()
func _w(t: float, a: float, b: float, r := 0.18) -> float: return smoothstep(a, a + r, t) * (1 - smoothstep(b - r, b, t))
func _pose(t: float) -> void:
	rig.position = Vector3.ZERO; rig.rotation = Vector3.ZERO; rig.crouch = 0; rig.stance = 0; rig.speed = 0; rig.airborne = 0; rig.arm_override = {}; rig.override_w = 0; rig.fist = {"l": 0.0, "r": 0.0}
	var up := func(s: String, w: float) -> void: var x := 1.0 if s == "l" else -1.0; rig.arm_override = {s + "u": Vector3(x * 0.17, -1, 0).normalized().slerp(Vector3(x * 0.30, 0.95, 0.1).normalized(), w), s + "f": Vector3(x * 0.07, -0.95, 0.2).normalized().slerp(Vector3(x * 0.05, 1, 0.1).normalized(), w)}; rig.override_w = 1
	if t > 3 and t < 4.6: up.call("r", _w(t, 3, 4.6, 0.35))
	if absf(t - 5.5) < 0.02: rig.punch("R")
	if absf(t - 6.7) < 0.02: rig.punch("L")
	var ln := _w(t, 8.2, 9.1, 0.25) - _w(t, 9.8, 10.7, 0.25); rig.rotation.z = -ln * 0.30
	rig.crouch = _w(t, 11.4, 12.8, 0.3)
	var j := (t - 13.8) / 0.5; if j > 0 and j < 1: rig.position.y = 4 * j * (1 - j) * 0.32; rig.airborne = 0.4
	rig.stance = _w(t, 15.2, 16.6, 0.25); if rig.stance > 0: rig.fist = {"l": 1.0, "r": 1.0}
	if t > 17.4 and t < 19.0: up.call("l", _w(t, 17.4, 19.0, 0.35))
	if t > 20 and t < 22.4: rig.speed = 1.5
	var wh := _w(t, 23.2, 26.2, 0.3)
	if wh > 0:
		var tl := sin((t - 23.5) * TAU / 2.6) * 0.42
		for s in ["l", "r"]: var x := 1.0 if s == "l" else -1.0; rig.arm_override[s + "u"] = Vector3(x * 0.17, -1, 0).normalized().slerp(Vector3(x * 0.22, -0.55, 0.62).normalized(), wh); rig.arm_override[s + "f"] = Vector3(x * 0.07, -0.95, 0.2).normalized().slerp(Vector3(-x * 0.1, 0.18 + x * tl, 1).normalized(), wh); rig.fist[s] = 1.0
		rig.override_w = 1
