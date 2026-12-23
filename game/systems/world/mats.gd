class_name Mats
## Shared materials, created once. Vertex colour tints every surface.
static var _m := {}
const T := "res://assets/textures/"
const LEAF := "shader_type spatial; render_mode cull_disabled, depth_prepass_alpha, diffuse_burley; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform float sway = 0.05; varying vec3 tint;
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float a=sin(TIME*1.3+w.x*0.6+w.z*0.8)+0.5*sin(TIME*3.1+w.y*2.0+w.x); VERTEX.xz+=a*sway*smoothstep(2.0,9.0,VERTEX.y); tint=COLOR.rgb; }
void fragment(){ vec4 t=texture(tex,UV); ALBEDO=t.rgb*tint; ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=0.42; ROUGHNESS=0.8; SPECULAR=0.15; if(!FRONT_FACING) NORMAL=-NORMAL; NORMAL=normalize(NORMAL); BACKLIGHT=vec3(0.16,0.2,0.05); }"
const GLASS := "shader_type spatial; global uniform float night; varying vec3 c; varying float s;
void vertex(){ c=COLOR.rgb; s=COLOR.a; }
void fragment(){ float v=0.5+0.5*UV.y; ALBEDO=c*mix(0.7,1.2,v); ROUGHNESS=0.12; SPECULAR=0.7; METALLIC=0.2; float on=step(0.55,s)*night; EMISSION=mix(vec3(1.0,0.72,0.38),vec3(0.75,0.9,1.0),step(0.85,s))*on*(0.55+0.5*v); }"
const GLOW := "shader_type spatial; global uniform float night; uniform vec3 col : source_color = vec3(1.0,0.8,0.5); uniform float day = 0.0; uniform float power = 2.4; varying vec3 c; void vertex(){ c=COLOR.rgb; }
void fragment(){ ALBEDO=c*0.85; ROUGHNESS=0.4; EMISSION=c*col*mix(day,power,night); }"
const SIGN := "shader_type spatial; render_mode cull_back; global uniform float night; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; void fragment(){ vec3 t=texture(tex,UV).rgb; ALBEDO=t; ROUGHNESS=0.55; EMISSION=t*night*0.55; }"
const SEA := "shader_type spatial; render_mode specular_schlick_ggx; varying vec3 w; global uniform float night;
float h(vec2 p){ return sin(p.x*0.35+TIME*1.1)*0.5+sin(p.x*0.21+p.y*0.27+TIME*0.8)*0.4+sin(p.y*0.6-p.x*0.5+TIME*1.7)*0.18; }
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; VERTEX.y+=h(w.xz)*0.16; }
void fragment(){ vec2 p=w.xz; float e=0.35; vec2 q=p*2.3; float d=length(CAMERA_POSITION_WORLD-w); float k=1.0/(1.0+d*0.02);
 vec3 n=normalize(vec3((h(p-vec2(e,0))-h(p+vec2(e,0)))*0.35+(h(q)-h(q+vec2(e,0)))*0.3*k,1.0,(h(p-vec2(0,e))-h(p+vec2(0,e)))*0.35+(h(q.yx)-h(q.yx+vec2(0,e)))*0.3*k)); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
 float shore=smoothstep(26.0,0.0,w.x-392.0); float foam=smoothstep(0.72,1.0,sin(w.x*0.45+TIME*0.9+sin(w.z*0.12)*2.0+sin(w.z*0.47)*0.5)*0.5+0.5)*shore; foam*=0.55+0.45*sin(w.x*3.1+w.z*2.7)*sin(w.z*4.3-w.x);
 ALBEDO=mix(mix(vec3(0.015,0.09,0.13),vec3(0.06,0.27,0.27),shore),vec3(0.85,0.9,0.9),clamp(foam,0.0,1.0)); ROUGHNESS=mix(0.12,0.7,clamp(foam,0.0,1.0)); SPECULAR=0.6; }"

static func shader(code: String, p := {}) -> ShaderMaterial:
	var s := Shader.new(); s.code = code; var m := ShaderMaterial.new(); m.shader = s
	for k in p: m.set_shader_parameter(k, p[k])
	return m
static func get_mat(n: String) -> Material:
	if _m.has(n): return _m[n]
	var r: Material
	match n:
		"leaf_neem", "leaf_rain", "leaf_palm", "leaf_bougain": r = shader(LEAF, {"tex": load(T + n + ".png"), "sway": 0.10 if n == "leaf_palm" else 0.045})
		"glass": r = shader(GLASS)
		"lamp": r = shader(GLOW, {"power": 2.6})
		"tail": r = shader(GLOW, {"col": Color(1, 0.3, 0.2), "power": 1.6})
		"bulb": r = shader(GLOW, {"power": 4.0})
		"interior": r = shader(GLOW, {"day": 0.10, "power": 0.75, "col": Color(1, 0.86, 0.66)})
		"signs": r = shader(SIGN, {"tex": load(T + "signs.png")})
		"sea": r = shader(SEA)
		_:
			var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.roughness = 0.9; r = s
			match n:
				"flat": s.roughness = 0.75
				"metal": s.roughness = 0.4; s.metallic = 0.6
				"gold": s.roughness = 0.3; s.metallic = 0.9; s.albedo_color = Color(1, 0.76, 0.3)
				"kolam", "wire": s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if n == "kolam" else BaseMaterial3D.TRANSPARENCY_DISABLED; s.cull_mode = BaseMaterial3D.CULL_DISABLED; if n == "kolam": s.albedo_texture = load(T + "kolam.png"); s.alpha_scissor_threshold = 0.3
				_: s.albedo_texture = load(T + n + ".jpg"); s.normal_enabled = true; s.normal_texture = load(T + n + "_n.jpg"); s.normal_scale = 0.9; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				
	_m[n] = r; return r
