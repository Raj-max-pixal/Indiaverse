class_name Weather extends Node3D
## Rain that comes and goes: falling streaks, wet shining streets with puddles, a grey sky, and the view under water.
static var rain := 0.0
var target := 0.0
var sky: DayNight
var _next := 150.0
var _mm := MultiMeshInstance3D.new()
var _r := RandomNumberGenerator.new()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = q; WaterFx.rain_mesh(m)
	m.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); _mm.multimesh = m; _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mm.top_level = true; add_child(_mm); _mm.hide()
	_mm.material_override = WaterFx.mat("rain"); _mm.add_child(WaterFx.landing())
func set_rain(on: bool, now := false) -> void: target = 1.0 if on else 0.0; if now: rain = target; _push()
func _process(dt: float) -> void:
	match int(Settings.v.weather):
		1: target = 0.0
		2: target = 1.0
		_:
			if Settings.persist: _next -= dt; if _next <= 0: target = 1.0 if target < 0.5 and _r.randf() < Season.WET[Season.now()] else 0.0; _next = _r.randf_range(110, 200) if target > 0 else _r.randf_range(180, 420)
	if rain != target: rain = move_toward(rain, target, dt / 14.0); _push()
	var c := get_viewport().get_camera_3d(); if not c: return
	_mm.visible = rain > 0.02 and not DayNight.under; _mm.global_position = Vector3.ZERO; _mm.custom_aabb = AABB(c.global_position - Vector3.ONE * 20, Vector3.ONE * 40)
	var w: bool = Sea.kind > 0 and c.global_position.y < Sea.height(c.global_position) - 0.05 and Sea.shore(c.global_position) > 0.5
	if w != DayNight.under: DayNight.under = w; sky.update()
func _push() -> void: RenderingServer.global_shader_parameter_set("rain", rain)
