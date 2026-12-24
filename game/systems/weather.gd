class_name Weather extends Node3D
## Rain that comes and goes: falling streaks, wet shining streets with puddles, a grey sky, and the view under water.
static var rain := 0.0
var target := 0.0
var sky: DayNight
var _next := 150.0
var _mm := MultiMeshInstance3D.new()
var _r := RandomNumberGenerator.new()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = q; m.instance_count = 1500
	for i in 1500: m.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf())))
	m.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); _mm.multimesh = m; _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mm.top_level = true; add_child(_mm); _mm.hide()
	_mm.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform; global uniform float night; global uniform float rain; varying float a; void vertex(){ vec3 r=MODEL_MATRIX[3].xyz; vec3 c=CAMERA_POSITION_WORLD; vec3 b=vec3(26.0,16.0,26.0); vec3 p=r*b*7.0+vec3(TIME*1.4,-TIME*(13.0+4.0*fract(r.x*37.0)),TIME*0.6); p=c+mod(p-c,b)-b*0.5; vec3 d=normalize(vec3(0.10,-1.0,0.045)); vec3 e=p-c; vec3 s=normalize(cross(d,e)); float l=length(e); p+=s*VERTEX.x*(0.006+0.0011*l)+d*VERTEX.y*0.62; a=(1.0-smoothstep(8.0,14.0,l))*smoothstep(0.5,1.6,l)*step(fract(r.z*91.0),rain); VERTEX=(VIEW_MATRIX*vec4(p,1.0)).xyz; NORMAL=vec3(0.0,0.0,1.0); } void fragment(){ ALBEDO=mix(vec3(0.72,0.78,0.84),vec3(0.42,0.44,0.50),night); ALPHA=a*0.34*(1.0-abs(UV.y*2.0-1.0)); }")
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
