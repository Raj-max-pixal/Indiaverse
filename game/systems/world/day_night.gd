class_name DayNight extends Node3D
## Sun, sky, haze and colour. On the Forward+ renderer (gaming or cloud PC) it also turns on global light, reflections and mist.
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky: ShaderMaterial
var running := true
static var under := false             # the camera is below the water
static var indoors := false
var _acc := 9.0
var _sky_h := -9.0
var _gloom := 0.0
## The day of the game: dark from 2 to 6, sunrise until 7, full daylight until 1 at night, sunset until 2. One hour is one real minute.
const DUSK := 2.0
const DAWN := 6.0
static func dark(h := GameState.hour) -> bool: return h >= DUSK and h < DAWN
## How far the sun has gone, as an angle: 0 at sunrise, PI at sunset.
static func sun_angle(h: float) -> float:
	var x := fposmod(h - DAWN, 24.0); if x > 20.0: return remap(x, 20.0, 24.0, PI + 0.13, TAU - 0.13)
	return remap(x, 0.0, 1.0, -0.13, 0.17) if x < 1.0 else (remap(x, 1.0, 19.0, 0.17, PI - 0.17) if x < 19.0 else remap(x, 19.0, 20.0, PI - 0.17, PI + 0.13))
static func rich() -> bool: return RenderingServer.get_current_rendering_method() == "forward_plus"
func attributes() -> CameraAttributesPractical: return _we.camera_attributes
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var B := "res://assets/pbr/"; sky = Mats.shader(Shaders.SKY, {"day_tex": load(B + "sky_day.jpg"), "eve_tex": load(B + "sky_eve.jpg")})
	var s := Sky.new(); s.sky_material = sky; s.radiance_size = Sky.RADIANCE_SIZE_128 if not rich() else Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL if not rich() else Sky.PROCESS_MODE_QUALITY; env.sky = s; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.26; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.30; env.adjustment_enabled = false; env.glow_intensity = 0.45; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.2
	var w := WorldEnvironment.new(); _we = w; w.environment = env; add_child(w); add_child(sun); sun.light_cull_mask = 0xFFFFF & ~TempleSite.LAYER; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.4; sun.light_angular_distance = 0.5; Settings.changed.connect(_opts); _opts(); update()
func _opts() -> void:
	var q: int = Settings.v.shadows; sun.shadow_enabled = q > 0; sun.directional_shadow_mode = [0, 1, 1, 2, 2][q]; sun.directional_shadow_max_distance = [30, 70, 110, 190, 320][q]; sun.directional_shadow_split_1 = 0.22; env.glow_enabled = Settings.v.glow
	env.tonemap_agx_contrast = 1.12; if q >= 3: env.ssao_enabled = true; env.ssao_radius = 1.2; env.ssao_intensity = 2.2
	if rich(): env.ssao_enabled = true; env.ssao_radius = 1.4; env.ssao_intensity = 1.8; env.ssil_enabled = true; env.ssr_enabled = true; env.sdfgi_enabled = q >= 3; env.sdfgi_use_occlusion = true; env.volumetric_fog_enabled = q >= 3; env.volumetric_fog_density = 0.0009 if q >= 4 else 0.0007; env.volumetric_fog_length = 220; env.volumetric_fog_anisotropy = 0.55; env.ssr_max_steps = 128 if q >= 4 else 64; env.ssr_fade_in = 0.08; env.sdfgi_cascades = 6 if q >= 4 else 4; env.sdfgi_min_cell_size = 0.15; env.sdfgi_bounce_feedback = 0.45; env.ssao_detail = 0.8; _lens(q >= 4)
	_sky_h = -9
## A real lens: the far end of the street goes slightly soft.
var _we: WorldEnvironment
func _lens(on: bool) -> void:
	if not on: _we.camera_attributes = null; return
	var a := CameraAttributesPractical.new(); a.dof_blur_far_enabled = true; a.dof_blur_far_distance = 140.0; a.dof_blur_far_transition = 420.0; a.dof_blur_amount = 0.045; _we.camera_attributes = a
func _process(dt: float) -> void:
	if running and not get_tree().paused: GameState.hour = fmod(GameState.hour + dt / 60.0, 24.0)
	_acc += dt; if _acc > 0.2: _acc = 0; update()
func update() -> void:
	var h := GameState.hour; var a := sun_angle(h); var el := sin(a); var day := smoothstep(-0.12, 0.16, el); var warm := (1 - smoothstep(0.06, 0.46, absf(el))) * smoothstep(-0.22, 0.0, el); World.night = 1 - day; RenderingServer.global_shader_parameter_set("night", World.night)
	var up := el > -0.03; var dir := Vector3(cos(a), maxf(el, 0.09), 0.42) if up else Vector3(-0.4, 0.62, 0.55); dir = dir.normalized(); sun.look_at_from_position(dir * 50, Vector3.ZERO); sun.light_energy = 2.05 * smoothstep(-0.03, 0.22, el) * (1.0 if rich() else 1.12) if up else 0.34; sun.light_color = Color(1, 0.945, 0.86).lerp(Color(1, 0.56, 0.27), warm) if up else Color(0.55, 0.66, 1.0)
	var hor := Color(0.085, 0.092, 0.150).lerp(Color(0.66, 0.74, 0.82), day).lerp(Color(0.92, 0.62, 0.42), warm * 0.75)
	var R := Weather.rain; hor = hor.lerp(Color(0.46, 0.50, 0.54) * lerpf(0.16, 1.0, day), R * 0.85); sun.light_energy *= 1.0 - 0.72 * R * day; hor += Color(0.10, 0.075, 0.055) * R * (1.0 - day)
	if absf(h - _sky_h) > 0.05 or absf(R - _gloom) > 0.06:       # the sky image and its ambient light refresh a few times a minute, not every frame
		_sky_h = h; _gloom = R; for q in [["gloom", R], ["day", day], ["warm", warm], ["sun_dir", Vector3(cos(a), el, 0.42).normalized()], ["horizon", hor], ["haze", 0.55]]: sky.set_shader_parameter(q[0], q[1])
		var az := atan2(dir.x, -dir.z) / TAU; sky.set_shader_parameter("ru", 0.604 - az); sky.set_shader_parameter("eu", 0.582 - az)
	if rich() and up: sun.light_energy *= 1.45      # bounced light is computed here, so the direct sun can be stronger
	var eye := get_viewport().get_camera_3d(); var thin := 1.0 if not eye or not World.P else lerpf(1.0, 0.42, smoothstep(60.0, 450.0, eye.global_position.y - World.P.height(eye.global_position.x, eye.global_position.z)))      # clearer air from high up
	env.fog_light_color = hor; env.fog_light_energy = 1.0; env.glow_intensity = lerpf(0.55, 0.45, day); env.fog_sun_scatter = 0.10 * day; env.fog_density = (0.00042 if not World.P or World.P.head.kind != "hill" else 0.00036) * thin; env.ambient_light_energy = lerpf(1.9, 4.3 if not rich() else 1.3, day); env.ambient_light_sky_contribution = lerpf(0.35, 0.80, day); env.ambient_light_color = Color(0.27, 0.31, 0.46).lerp(Color(0.62, 0.62, 0.64), day)
	var mist := Season.fog(h); env.fog_density = env.fog_density * (1.0 + 3.2 * R) + 0.011 * mist * thin; if mist > 0.01: env.fog_light_color = hor.lerp(Color(0.72, 0.75, 0.78) * lerpf(0.2, 1.0, day), mist * 0.8); sun.light_energy *= 1.0 - 0.45 * mist
	env.fog_sky_affect = 0.0; env.ambient_light_energy *= lerpf(1.0 + 0.9 * R, 1.0 - 0.18 * R, day)
	if under: env.fog_light_color = Color(0.03, 0.30, 0.36) * lerpf(0.12, 1.0, day); env.fog_density = 0.085; env.fog_sky_affect = 1.0; env.fog_sun_scatter = 0.0; env.fog_aerial_perspective = 0.0
	else: env.fog_aerial_perspective = 0.30
	sun.visible = not indoors
	if indoors: env.fog_density = 0.0; env.ambient_light_energy = House.glow; env.ambient_light_sky_contribution = 0.0; env.ambient_light_color = Color(0.62, 0.60, 0.57)
