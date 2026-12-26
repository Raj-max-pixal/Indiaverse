class_name Storm extends Node3D
## Heavy rain brings lightning: a bolt far over the town, the whole street white for a moment, and the thunder as much later as the sound needs. When the rain goes by day, a rainbow stands opposite the sun. Dry summer days in Rajasthan and Delhi have dust wind.
const SOUND := 340.0
var main: Node
var strikes := 0
var bow := 0.0                     # how clearly the rainbow is seen
var dust := 0.0
var _next := 9.0
var _late: Array = []              # [seconds left, near, how loud]
var _flash := 0.0
var _bolt := MeshInstance3D.new()
var _arc := MeshInstance3D.new()
var _wind := CPUParticles3D.new()
var _wet := 0.0                    # how much it has rained lately
var _dust_day := -1
var _gust := 0.0
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; top_level = true; for q in [_bolt, _arc]: add_child(q); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.hide()
	_bolt.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled; void fragment(){ ALBEDO = vec3(0.86,0.90,1.0) * 3.0; }")
	_arc.material_override = Mats.shader("shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled; uniform float k = 0.0; void fragment(){ float h = UV.y; float g = (1.0 - h) * 0.8; vec3 c = clamp(vec3(abs(g*6.0-3.0)-1.0, 2.0-abs(g*6.0-2.0), 2.0-abs(g*6.0-4.0)), 0.0, 1.0); c = mix(vec3(dot(c, vec3(0.33))), c, 0.75); ALBEDO = c * smoothstep(0.0,0.18,h) * smoothstep(1.0,0.82,h) * k * smoothstep(0.0,0.10,UV.x) * smoothstep(1.0,0.90,UV.x); }", {}); _arc.mesh = _band()
	var q := QuadMesh.new(); q.size = Vector2(2.6, 1.3); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = Spray._soft(); q.material = m; var g := Gradient.new(); g.colors = PackedColorArray([Color(0.74, 0.58, 0.40, 0.0), Color(0.74, 0.58, 0.40, 0.16), Color(0.74, 0.58, 0.40, 0.0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_wind.mesh = q; _wind.emitting = false; _wind.amount = 46; _wind.lifetime = 2.6; _wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _wind.emission_box_extents = Vector3(16, 1.1, 16); _wind.direction = Vector3(1, 0.05, 0.35); _wind.spread = 8; _wind.gravity = Vector3.ZERO; _wind.initial_velocity_min = 5.0; _wind.initial_velocity_max = 10.0; _wind.color_ramp = g; _wind.scale_amount_min = 0.7; _wind.scale_amount_max = 2.2; add_child(_wind)
static func _band() -> ArrayMesh:      # an upright half ring, 1 unit wide at radius 1
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40
	for i in n + 1: var a := PI * i / n; for r in 2: st.set_uv(Vector2(float(i) / n, r)); st.add_vertex(Vector3(cos(a), sin(a), 0) * (0.94 + 0.06 * r))
	for i in n: var k := i * 2; for q in [k, k + 1, k + 2, k + 1, k + 3, k + 2]: st.add_index(q)
	return st.commit()
## A bolt of light with two or three arms, from the cloud to the ground.
static func _zigzag(r: RandomNumberGenerator, h: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var todo := [[Vector3(0, h, 0), 2.6, 0.0]]
	while todo.size() > 0:
		var q: Array = todo.pop_back(); var p: Vector3 = q[0]; var w: float = q[1]
		while p.y > 0.0 and w > 0.25:
			var to := p + Vector3(r.randf_range(-1, 1) * 22.0 + q[2] * 16.0, -r.randf_range(14, 34), 0); var s := Vector3(w * 0.5, 0, 0)
			for v in [p - s, p + s, to + s * 0.9, p - s, to + s * 0.9, to - s * 0.9]: st.add_vertex(v)
			p = to; w *= 0.93 if q[2] == 0.0 else 0.74; if q[2] == 0.0 and r.randf() < 0.22 and todo.size() < 3: todo.append([p, w * 0.6, 1.0 if r.randf() < 0.5 else -1.0])
	return st.commit()
func strike(far := -1.0) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	var r := RandomNumberGenerator.new(); r.randomize(); var d := far if far > 0.0 else r.randf_range(280.0, 1500.0); var a := atan2(-c.global_basis.z.x, -c.global_basis.z.z) + r.randf_range(-1.0, 1.0); strikes += 1; _flash = 0.34
	_bolt.mesh = _zigzag(r, 380.0); _bolt.global_position = Vector3(c.global_position.x + sin(a) * d, 0, c.global_position.z + cos(a) * d); _bolt.rotation = Vector3(0, a + PI, 0); _bolt.visible = true; _late.append([d / SOUND, d < 650.0, clampf(1.0 - d / 2200.0, 0.25, 1.0)])
func dusty() -> bool: return World.P != null and World.P.head.state in ["Rajasthan", "Delhi", "Gujarat"] and Season.now() == 1 and Weather.rain < 0.05 and not World.P.sea
func _process(dt: float) -> void:
	var out: bool = main.state == main.PLAY and World.P != null and not DayNight.indoors and not DayNight.under; var rain := Weather.rain
	if out and rain > 0.72: _next -= dt; if _next <= 0.0: _next = randf_range(9.0, 26.0) / rain; strike()
	for i in range(_late.size() - 1, -1, -1):
		var q: Array = _late[i]; q[0] -= dt; if q[0] <= 0.0: Sfx.play("thunder_near" if q[1] else "thunder_far", linear_to_db(q[2]) - (6.0 if out else 16.0), randf_range(0.88, 1.1)); _late.remove_at(i)
	if _flash > 0.0:      # twice, as lightning does
		_flash -= dt; var on := _flash > 0.24 or _flash < 0.16 and _flash > 0.06; _bolt.visible = _flash > 0.0 and out and on; main.sky.update(); if on and out: main.sky.env.ambient_light_energy *= 2.6; main.sky.env.background_energy_multiplier = 2.2
		else: main.sky.env.background_energy_multiplier = 1.0
		if _flash <= 0.0: main.sky.env.background_energy_multiplier = 1.0; main.sky.update(); _bolt.hide()
	_wet = maxf(_wet - dt / 150.0, rain); var sun := DayNight.sun_angle(GameState.hour); var want := 1.0 if out and _wet > 0.35 and rain < 0.25 and sin(sun) > 0.12 and sin(sun) < 0.93 else 0.0; bow = move_toward(bow, want, dt * 0.12); _arc.visible = bow > 0.01
	if _arc.visible:
		var c := get_viewport().get_camera_3d(); if c: var s := Vector3(cos(sun), sin(sun), 0.42).normalized(); var away := -s; _arc.global_transform = Transform3D(Basis(Vector3.UP, atan2(away.x, away.z)).scaled(Vector3.ONE * 620.0), Vector3(c.global_position.x, c.global_position.y - 620.0 * maxf(0.05, s.y) * 0.75, c.global_position.z) + Vector3(away.x, 0, away.z).normalized() * 720.0); (_arc.material_override as ShaderMaterial).set_shader_parameter("k", bow * 0.20)
	if out and dusty(): _gust -= dt; if _gust < -40.0: _gust = randf_range(14.0, 30.0)
	else: _gust = 0.0
	dust = move_toward(dust, 1.0 if _gust > 0.0 else 0.0, dt * 0.4); _wind.emitting = dust > 0.1 and out; if _wind.emitting: var c := get_viewport().get_camera_3d(); if c: _wind.global_position = c.global_position + Vector3(-9, -0.4, -3)
