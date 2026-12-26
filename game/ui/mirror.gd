class_name Mirror extends CanvasLayer
## The rear-view mirror: a real second picture looking back, small and only every third frame, because it costs graphics power. Off until you switch it on.
var main: Node
var _vp := SubViewport.new()
var _cam := Camera3D.new()
var _pic := TextureRect.new()
var _box := PanelContainer.new()
func _ready() -> void:
	layer = 2; _vp.size = Vector2i(360, 104); _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _vp.msaa_3d = Viewport.MSAA_DISABLED; _vp.positional_shadow_atlas_size = 0; add_child(_vp); _vp.add_child(_cam); _cam.fov = 38; _cam.far = 160
	_box.add_theme_stylebox_override("panel", Style.box(Color(0.03, 0.03, 0.035), 10, 5)); _pic.texture = _vp.get_texture(); _pic.flip_h = true; _box.add_child(_pic); add_child(_box); _box.anchor_left = 0.5; _box.anchor_right = 0.5; _box.offset_left = -185; _box.offset_top = 10; _box.hide()
## The two outside mirrors, only while you look through the driver's eyes and the mirror is switched on. The three pictures take turns.
var _side: Array = []              # [viewport, camera, box, side]
func _sides() -> void:
	for sd in [1.0, -1.0]:
		var vp := SubViewport.new(); vp.size = Vector2i(190, 124); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.positional_shadow_atlas_size = 0; add_child(vp); var c := Camera3D.new(); c.fov = 34; c.far = 120; vp.add_child(c)
		var bx := PanelContainer.new(); bx.add_theme_stylebox_override("panel", Style.box(Color(0.03, 0.03, 0.035), 16, 6)); var t := TextureRect.new(); t.texture = vp.get_texture(); t.flip_h = true; bx.add_child(t); add_child(bx); bx.anchor_top = 0.60; bx.anchor_bottom = 0.60; bx.anchor_left = 0.0 if sd > 0 else 1.0; bx.anchor_right = bx.anchor_left; bx.offset_left = 26 if sd > 0 else -230; bx.hide(); _side.append([vp, c, bx, sd])
func _beside(v: Vehicle) -> void:
	var yes: bool = v != null and on() and main.cam.view == 2 and v.size.x > 1.0; if yes and _side.is_empty(): _sides()
	for i in _side.size():
		var q: Array = _side[i]; q[2].visible = yes; if not yes or Engine.get_process_frames() % 6 != 1 + i * 3: continue
		var b := Basis(Vector3.UP, v.global_rotation.y); (q[1] as Camera3D).global_transform = Transform3D(b * Basis(Vector3.UP, q[3] * -0.17), v.global_position + b * Vector3(q[3] * (v.size.x * 0.5 + 0.18), v.size.y * 0.66, v.size.z * 0.16)); q[0].render_target_update_mode = SubViewport.UPDATE_ONCE
func on() -> bool: return bool(GameState.more.get("mirror", false))
func _process(_dt: float) -> void:
	var v: Vehicle = main.player.vehicle if main.state == main.PLAY else null; var yes: bool = (on() or main.cabin.reversing()) and v != null and not v is Boat and not v is Aeroplane and v.spec.engine != ""; _box.visible = yes; _beside(v if yes else null); if not yes: return
	if Engine.get_process_frames() % 3 == 0:
		var b := Basis(Vector3.UP, v.global_rotation.y); _cam.global_transform = Transform3D(b, v.global_position + b * Vector3(0, minf(v.size.y + 0.25, 2.6), -v.size.z * 0.5 - 0.05)); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
