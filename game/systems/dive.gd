class_name Dive extends Node3D
## After the start and after travel the camera begins high in the clouds, sees the town, comes down between the houses and stops behind the player. Any key skips it.
const LONG := 5.2
var main: Node
var t := -1.0
var _cam := Camera3D.new()
var _veil := ColorRect.new()
var _l := CanvasLayer.new()
var _top := Vector3.ZERO
var _mid := Vector3.ZERO
var _puffs: Array[Sprite3D] = []
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_priority = 20; _cam.far = 6000; _cam.near = 0.2; add_child(_cam); add_child(_l); _l.layer = 3; _l.add_child(_veil); _veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; _veil.hide()
	for i in 14: var s := Sprite3D.new(); s.texture = Arms._dot(); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.pixel_size = 1.0; s.modulate = Color(1, 1, 1, 0.30); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.top_level = true; add_child(s); s.hide(); _puffs.append(s)
func begin() -> void:
	var p: Vector3 = main.player.global_position; var f := Vector3(sin(main.player.heading), 0, cos(main.player.heading)); _top = p + Vector3.UP * 560.0 - f * 330.0; _mid = p + Vector3.UP * 95.0 - f * 26.0; t = 0.0; main.cam.snap(); _cam.fov = main.cam.cam.fov; _cam.current = true; main.hud.hide(); GameInput.enabled = false;
	var r := RandomNumberGenerator.new(); r.seed = 7; for i in _puffs.size(): var k := i / 14.0; _puffs[i].global_position = _top.lerp(_mid, 0.10 + 0.35 * k) + Vector3(r.randf_range(-70, 70), r.randf_range(-30, 30), r.randf_range(-70, 70)); var sz := r.randf_range(60, 130) / _puffs[i].texture.get_width(); _puffs[i].scale = Vector3.ONE * sz; _puffs[i].show()
	_veil.show(); _step()
func stop() -> void:
	if t < 0: return
	t = -1.0; _veil.hide(); for s in _puffs: s.hide()
	main.cam.cam.current = true; main.hud.show(); if main.state == main.PLAY: GameInput.enabled = true
func _input(e: InputEvent) -> void:
	if t > 0.3 and (e is InputEventKey and e.pressed and not e.echo or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed): stop(); get_viewport().set_input_as_handled()
func _process(dt: float) -> void:
	if t < 0: return
	if main.state != main.PLAY: stop(); return
	t += minf(dt, 0.08); if t >= LONG: stop()
	else: _step()
func _step() -> void:
	var u := clampf(t / LONG, 0, 1); var end: Transform3D = main.cam.cam.global_transform; var k := smoothstep(0.0, 1.0, u); k = lerpf(k, 1.0 - pow(1.0 - u, 3.0), 0.55); var a := _top.lerp(_mid, k); var b := _mid.lerp(end.origin, k); var p := a.lerp(b, k); var eye: Vector3 = main.player.global_position + Vector3.UP * 1.4
	var look := Transform3D(Basis(), p); if p.distance_to(eye) > 0.5: look = look.looking_at(eye + (eye - p) * Vector3(1, 0, 1) * 0.02, Vector3.UP if absf((eye - p).normalized().y) < 0.995 else Vector3.FORWARD)
	_cam.global_transform = Transform3D(look.basis.orthonormalized().slerp(end.basis.orthonormalized(), smoothstep(0.80, 1.0, u)), p); var c := Color(0.90, 0.93, 0.96).lerp(Color(0.10, 0.11, 0.16), World.night).lerp(Color(0.62, 0.66, 0.70), Weather.rain * (1 - World.night)); _veil.color = Color(c, 1.0 - smoothstep(0.02, 0.20, u)); for s in _puffs: s.modulate = Color(c, 0.30 * (1 - smoothstep(0.35, 0.6, u)))
