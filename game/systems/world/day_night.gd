class_name DayNight extends Node3D
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ProceduralSkyMaterial.new()
var running := true
var _acc := 9.0
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var s := Sky.new(); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_64; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.sky = s; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 1.6; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.02; env.adjustment_contrast = 1.05; env.glow_intensity = 0.5; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.0
	sky.sky_cover = load("res://assets/textures/clouds.jpg"); sky.sun_angle_max = 6; sky.sun_curve = 0.1
	var w := WorldEnvironment.new(); w.environment = env; add_child(w); add_child(sun); sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.6; Settings.changed.connect(_opts); _opts(); update()
func _opts() -> void:
	var q: int = Settings.v.shadows; sun.shadow_enabled = q > 0; sun.directional_shadow_mode = [0, 0, 1, 2][q]; sun.directional_shadow_max_distance = [30, 45, 80, 120][q]; env.glow_enabled = Settings.v.glow
	var far: float = Settings.v.view_chunks * 80.0; env.fog_depth_begin = far * 0.30; env.fog_depth_end = far * 1.05 + 30; env.fog_depth_curve = 1.5
func _process(dt: float) -> void:
	if running: GameState.hour = fposmod(GameState.hour + dt / 60.0, 24)   # one game hour per real minute
	_acc += dt; if _acc > 0.2: _acc = 0; update()
func update() -> void:
	var h := GameState.hour; var a := (h - 6.0) / 12.0 * PI; var el := sin(a); var day := smoothstep(-0.10, 0.22, el); var warm := (1 - smoothstep(0.0, 0.42, absf(el))) * smoothstep(-0.2, 0.0, el); World.night = 1 - day; RenderingServer.global_shader_parameter_set("night", World.night)
	var up := el > -0.03; var dir := Vector3(cos(a), maxf(el, 0.09), 0.45) if up else Vector3(-0.4, 0.8, 0.5); sun.look_at_from_position(dir.normalized() * 50, Vector3.ZERO); sun.light_energy = 1.08 * smoothstep(-0.03, 0.20, el) if up else 0.16; sun.light_color = Color(1, 0.96, 0.88).lerp(Color(1, 0.60, 0.32), warm) if up else Color(0.55, 0.66, 1.0)
	var top := Color(0.02, 0.03, 0.08).lerp(Color(0.33, 0.50, 0.70), day).lerp(Color(0.24, 0.28, 0.50), warm * 0.6); var hor := Color(0.07, 0.08, 0.14).lerp(Color(0.84, 0.87, 0.86), day).lerp(Color(1.0, 0.60, 0.36), warm * 0.8)
	sky.sky_top_color = top; sky.sky_horizon_color = hor; sky.ground_horizon_color = hor; sky.ground_bottom_color = hor.darkened(0.4); sky.sky_curve = 0.12; sky.sky_cover_modulate = Color(1, 1, 1).lerp(Color(1, 0.72, 0.55), warm) * lerpf(0.06, 0.75, day)
	env.fog_light_color = hor; env.fog_light_energy = 1.0; env.fog_sun_scatter = 0.12 * day; env.ambient_light_energy = lerpf(1.5, 1.05, day); env.ambient_light_sky_contribution = lerpf(0.4, 0.45, day); env.ambient_light_color = Color(0.32, 0.36, 0.52).lerp(Color(0.80, 0.74, 0.66), day)
