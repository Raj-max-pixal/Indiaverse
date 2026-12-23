extends SceneTree
## Films the game's own character sitting-close style, as a laptop webcam sees it: head to waist, no legs.
## godot --path game --script res://tests/mocap_close.gd -- OUT_DIR [kind] [distance]
const FPS := 30
var rig: CharacterRig
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args(); root.size = Vector2i(640, 480); var kind := a[1] if a.size() > 1 else "man_shirt"; var far := float(a[2]) if a.size() > 2 else 1.25
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.62, 0.60, 0.56); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.8, 0.85); e.ambient_light_energy = 0.7; w.environment = e; root.add_child(w)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 0.6, 0); root.add_child(l); var c := Camera3D.new(); c.fov = 48; root.add_child(c); c.look_at_from_position(Vector3(0, 1.38, far), Vector3(0, 1.32, 0)); c.current = true
	rig = CharacterRig.make(kind, {"skin": Color(0.85, 0.69, 0.57), "top": Color(0.35, 0.55, 0.85), "bottom": Color(0.2, 0.2, 0.26)}); root.add_child(rig)
	for i in 23 * FPS: _pose(i / float(FPS)); rig.animate(1.0 / FPS); await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%05d.png" % [a[0], i])
	quit()
func _w(t: float, a: float, b: float, r := 0.25) -> float: return smoothstep(a, a + r, t) * (1 - smoothstep(b - r, b, t))
func _pose(t: float) -> void:
	rig.speed = 1.5 if t > 4 and t < 7 else (5.0 if t > 8 and t < 11 else 0.0); rig.arm_override = {}; rig.override_w = 0; rig.fist = {"l": 0.0, "r": 0.0}
	var wh := _w(t, 13, 16); var up := _w(t, 17.5, 21)
	for s in ["l", "r"]:
		var x := 1.0 if s == "l" else -1.0; var u := Vector3(x * 0.17, -1, 0).normalized(); var f := Vector3(x * 0.07, -0.95, 0.2).normalized()
		if wh > 0: rig.arm_override[s + "u"] = u.slerp(Vector3(x * 0.22, -0.55, 0.62).normalized(), wh); rig.arm_override[s + "f"] = f.slerp(Vector3(-x * 0.1, 0.15, 0.95).normalized(), wh); rig.override_w = 1
		if up > 0: rig.arm_override[s + "u"] = u.slerp(Vector3(x * 0.9, -0.25, 0.25).normalized(), up); rig.arm_override[s + "f"] = f.slerp(Vector3(x * 0.15, 0.97, 0.15).normalized(), up); rig.override_w = 1
