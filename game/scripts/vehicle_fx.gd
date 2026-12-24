class_name VehicleFx extends Node3D
## Tyre smoke, black marks on the road, road dust and the flame of the boost.
const MARKS := 420
var v: Vehicle
var _smoke: Array[CPUParticles3D] = []
var _fire: CPUParticles3D
var _wet: Array = []                 # drops and mist that the wheels throw up on a wet road
var _marks := MultiMeshInstance3D.new()
var _i := 0
var _last := [Vector3.INF, Vector3.INF]
static var _tex: GradientTexture2D
static func puff(n: int, life: float, s0: float, s1: float, c: Color, add := false) -> CPUParticles3D:
	if not _tex: _tex = GradientTexture2D.new(); _tex.fill = GradientTexture2D.FILL_RADIAL; _tex.fill_from = Vector2(0.5, 0.5); _tex.fill_to = Vector2(1.0, 0.5); _tex.width = 64; _tex.height = 64; var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, 0.45, 1]); _tex.gradient = g
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; p.emitting = false; var q := QuadMesh.new(); q.size = Vector2.ONE; var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _tex; m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.proximity_fade_enabled = DayNight.rich(); if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m; p.mesh = q; p.direction = Vector3.UP; p.spread = 35; p.gravity = Vector3(0, 0.6, 0); p.initial_velocity_min = 0.4; p.initial_velocity_max = 1.3; p.scale_amount_min = s1 * 0.8; p.scale_amount_max = s1 * 1.2; var k := Curve.new(); k.add_point(Vector2(0, s0 / s1)); k.add_point(Vector2(1, 1)); p.scale_amount_curve = k; var g2 := Gradient.new(); g2.set_color(0, c); g2.set_color(1, Color(c, 0)); p.color_ramp = g2; return p
func _ready() -> void:
	for x in [1, -1]: var p := puff(26, 1.3, 0.35, 2.0, Color(0.80, 0.80, 0.80, 0.34)); p.position = Vector3(v.size.x * 0.42 * x, 0.12, -v.size.z * 0.36); add_child(p); _smoke.append(p)
	_fire = puff(30, 0.22, 0.42, 0.10, Color(0.35, 0.60, 1.0, 0.85), true); _fire.direction = Vector3.BACK * -1; _fire.spread = 6; _fire.initial_velocity_min = 6; _fire.initial_velocity_max = 10; _fire.local_coords = true; _fire.position = Vector3(v.size.x * 0.22, 0.35, -v.size.z * 0.5); add_child(_fire)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := PlaneMesh.new(); q.size = Vector2(1, 1); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.02, 0.02, 0.02, 0.42); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.7; m.render_priority = 2; q.material = m; mm.mesh = q; mm.instance_count = MARKS; for i in MARKS: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	_marks.multimesh = mm; _marks.top_level = true; _marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _marks.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000); add_child(_marks)
## Wet road: fine mist behind the wheels, and sheets of drops to the sides when a puddle comes.
func _splash() -> void:
	var s := absf(v.speed); var on: bool = Weather.rain > 0.25 and s > 5.0 and World.P.on_road(v.global_position, 0.5); if not on and _wet.is_empty(): return
	if _wet.is_empty():
		for x in [1, -1]: var p := WaterFx.drops(46, 0.55); p.position = Vector3(v.size.x * 0.46 * x, 0.08, -v.size.z * 0.30); p.direction = Vector3(x * 1.0, 0.75, -0.55); add_child(p); var m := puff(22, 0.8, 0.25, 1.5, Color(0.80, 0.84, 0.87, 0.16)); m.position = Vector3(v.size.x * 0.40 * x, 0.15, -v.size.z * 0.46); add_child(m); _wet.append([p, m])
	var d := v.global_transform.basis.z; for q in _wet: var c: Vector3 = q[0].global_position; var pud := on and WaterFx.puddle(c); q[0].emitting = pud; q[1].emitting = on; if pud: q[0].initial_velocity_min = 1.0 + s * 0.10; q[0].initial_velocity_max = 2.0 + s * 0.24
func tick(_dt: float, rub: bool, flame: bool) -> void:
	_splash()
	rub = rub and World.P.on_road(v.global_position, 0.5) if rub else false; for p in _smoke: p.emitting = rub
	_fire.emitting = flame
	for k in 2:
		var p := v.global_transform * Vector3(v.size.x * 0.42 * (1 if k == 0 else -1), 0, -v.size.z * 0.36); var g := World.surface(p, 0.8, 2.0); if not rub or g == INF: _last[k] = Vector3.INF; continue
		p.y = g + 0.075; var o: Vector3 = _last[k]; if o == Vector3.INF: _last[k] = p; continue
		var d := p - o; var L := d.length(); if L < 0.28: continue
		if L < 3: var z := d / L; var x := Vector3.UP.cross(z).normalized(); _marks.multimesh.set_instance_transform(_i, Transform3D(Basis(x * 0.17, z.cross(x), z * (L + 0.05)), (o + p) / 2)); _i = (_i + 1) % MARKS
		_last[k] = p
