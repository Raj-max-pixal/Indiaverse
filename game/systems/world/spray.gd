class_name Spray extends Node3D
## Water thrown up by the wheels on a wet road: for your own vehicle and the nearest moving ones. Nothing runs while the road is dry.
const MANY := 4
var main: Node
var jets: Array = []               # [emitter, vehicle or null]
var _t := 0.0
func _ready() -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = _soft(); var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55); q.material = m; var g := Gradient.new(); g.colors = PackedColorArray([Color(0.80, 0.84, 0.88, 0.0), Color(0.80, 0.84, 0.88, 0.30), Color(0.80, 0.84, 0.88, 0.0)]); g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	var c := Curve.new(); c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(1, 1.0))
	for i in MANY:
		var p := CPUParticles3D.new(); p.emitting = false; p.amount = 34 if i == 0 else 18; p.lifetime = 0.75; p.mesh = q; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.spread = 24; p.gravity = Vector3(0, -3.2, 0); p.scale_amount_min = 0.6; p.scale_amount_max = 1.5; p.scale_amount_curve = c; p.color_ramp = g; add_child(p); jets.append([p, null])
static func _soft() -> Texture2D: var g := GradientTexture2D.new(); g.width = 32; g.height = 32; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); var r := Gradient.new(); r.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); g.gradient = r; return g
static func strength(v: Node3D) -> float: return clampf((absf(v.speed) - 4.0) / 14.0, 0.0, 1.0) * clampf((Weather.rain - 0.12) * 1.8, 0.0, 1.0)
func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.5; var L: Array = []; if World.P != null and main.state == main.PLAY and Weather.rain > 0.12 and not DayNight.indoors:
			var me: Vehicle = main.player.vehicle; if me and me.is_on_street(): L.append(me)
			var p: Vector3 = main.player.global_position; var near: Array = main.traffic.cars.filter(func(c): return is_instance_valid(c) and c.speed > 5.0 and c.global_position.distance_squared_to(p) < 2000.0); near.sort_custom(func(a, b): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p)); L.append_array(near.slice(0, MANY - L.size() if Settings.v.shadows >= 1 else 1))
		for i in MANY: jets[i][1] = L[i] if i < L.size() else null
	for j in jets:
		var e: CPUParticles3D = j[0]; var v = j[1]; if v == null or not is_instance_valid(v): e.emitting = false; continue
		var k := strength(v); e.emitting = k > 0.02; if not e.emitting: continue
		var S: Vector3 = v.spec.size if v is Vehicle else Vehicle.SPECS[v.kind].size; var b := Basis(Vector3.UP, v.global_rotation.y); e.global_transform = Transform3D(b, v.global_position + b * Vector3(0, 0.12, -S.z * 0.38 * (1.0 if v.speed >= 0 else -1.0))); e.emission_box_extents = Vector3(S.x * 0.42, 0.05, 0.12); e.direction = Vector3(0, 0.75, -1.0); e.initial_velocity_min = 1.0 + k * 2.0; e.initial_velocity_max = 2.0 + k * 4.5
