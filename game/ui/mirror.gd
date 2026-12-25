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
func on() -> bool: return bool(GameState.more.get("mirror", false))
func _process(_dt: float) -> void:
	var v: Vehicle = main.player.vehicle if main.state == main.PLAY else null; var yes: bool = (on() or main.cabin.reversing()) and v != null and not v is Boat and not v is Aeroplane and v.spec.engine != ""; _box.visible = yes; if not yes: return
	if Engine.get_process_frames() % 3 == 0:
		var b := Basis(Vector3.UP, v.global_rotation.y); _cam.global_transform = Transform3D(b, v.global_position + b * Vector3(0, minf(v.size.y + 0.25, 2.6), -v.size.z * 0.5 - 0.05)); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
