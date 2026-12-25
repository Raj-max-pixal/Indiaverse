class_name Mats
## Shared materials, created once per place. Vertex colour tints every surface.
static var _m := {}
const T := "res://assets/textures/"
const B := "res://assets/pbr/"
const GLASS := "shader_type spatial; global uniform float night; varying vec3 c; varying float s;
void vertex(){ c=COLOR.rgb; s=COLOR.a; }
void fragment(){ float v=0.5+0.5*UV.y; ALBEDO=c*mix(0.7,1.2,v); ROUGHNESS=0.12; SPECULAR=0.7; METALLIC=0.2; float on=step(0.55,s)*night; EMISSION=mix(vec3(1.0,0.72,0.38),vec3(0.75,0.9,1.0),step(0.85,s))*on*(0.55+0.5*v); }"
const GRASS := "shader_type spatial; render_mode cull_disabled, diffuse_burley; global uniform float dry; varying vec3 c; void vertex(){ c=COLOR.rgb; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float a=sin(TIME*1.7+w.x*0.9+w.z*0.6)+0.4*sin(TIME*4.3+w.x*3.0); VERTEX.xz+=vec2(0.7,0.5)*a*0.10*VERTEX.y; } void fragment(){ if(!FRONT_FACING) NORMAL=-NORMAL; vec3 a=c*c*2.3+c*0.16; ALBEDO=mix(a,vec3(dot(a,vec3(0.36,0.58,0.06)))*vec3(1.42,1.14,0.60),dry*0.75); ROUGHNESS=0.8; SPECULAR=0.2; BACKLIGHT=ALBEDO*0.9; }"
const GLOW := "shader_type spatial; global uniform float night; uniform vec3 col : source_color = vec3(1.0,0.8,0.5); uniform float day = 0.0; uniform float power = 1.2; varying vec3 c; void vertex(){ c=COLOR.rgb; }
void fragment(){ ALBEDO=c*0.85; ROUGHNESS=0.4; EMISSION=c*col*mix(day,power,night); }"
const SIGN := "shader_type spatial; render_mode cull_back; global uniform float night; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; void fragment(){ vec3 t=texture(tex,UV).rgb; ALBEDO=t*0.92; ROUGHNESS=0.55; EMISSION=t*night*0.55; }"
## Everything that shops sell. The alpha of a corner: 0..0.6 light of the shop on it, 0.75 polished steel, 1 a lamp.
const GOODS := "shader_type spatial; render_mode diffuse_burley; " + Shaders.LAMP + "global uniform float night; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; varying vec4 c; varying vec2 g; void vertex(){ c=COLOR; g=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){ vec3 t=texture(tex,UV).rgb*c.rgb; float steel=step(0.65,c.a)*step(c.a,0.85); float lamp=step(0.85,c.a); float l=(1.0-step(0.65,c.a))*c.a; ALBEDO=t; METALLIC=steel*0.75; ROUGHNESS=mix(0.62,0.28,steel); SPECULAR=0.4; EMISSION=t*(l*mix(vec3(0.42),vec3(1.75,1.55,1.22),night)+lamp*mix(0.9,2.6,night)+steel*mix(0.05,0.20,night)); if(night>0.02) EMISSION+=t*pool(g)*night*(1.0-l); }"
const GROUND_TINT := [Vector3(0.62, 0.57, 0.50), Vector3(0.36, 0.47, 0.22), Vector3(0.55, 0.60, 0.38), Vector3(0.30, 0.54, 0.16), Vector3(0.80, 1.02, 0.58), Vector3(1.05, 1.0, 0.92), Vector3(1.30, 1.15, 1.2), Vector3(1.25, 1.18, 1.08), Vector3(0.52, 0.52, 0.48), Vector3(0.58, 0.76, 0.48)]
const GROUND_TILE := [0.28, 0.40, 0.34, 0.45, 0.30, 0.30, 0.16, 0.34, 0.25, 0.22]
const OUTER := {"city": 0, "town": 1, "hill": 2, "village": 2, "ruins": 1}
static var mask: ImageTexture            # which chunks are loaded near the player
static var mask_img: Image

static func shader(code: String, p := {}) -> ShaderMaterial:
	var s := Shader.new(); s.code = code; var m := ShaderMaterial.new(); m.shader = s
	for k in p: m.set_shader_parameter(k, p[k])
	return m
static func with(m: ShaderMaterial, p: Dictionary) -> ShaderMaterial:
	var q: ShaderMaterial = m.duplicate(); for k in p: q.set_shader_parameter(k, p[k])
	return q
static func tex(n: String) -> Texture2D: return load(B + n)
## Materials that depend on the place: they read its height map, land classes and loaded-chunk mask.
static func use_place(p: Place) -> void:
	for n in ["terrain", "far_terrain", "road", "walk", "path", "water", "sea", "sea_far", "wall", "far_wall", "roof", "far_roof", "apron", "far_leaf_a", "far_leaf_b", "far_leaf_c", "far_palm", "far_palmbark", "signs", "signs2"]: _m.erase(n)
	var hm := ImageTexture.create_from_image(Image.create_from_data(p.N, p.N, false, Image.FORMAT_RF, p.h.to_byte_array())); var lm := ImageTexture.create_from_image(Image.create_from_data(p.N, p.N, false, Image.FORMAT_R8, p.land))
	mask_img = Image.create(p.nc, p.nc, false, Image.FORMAT_R8); mask = ImageTexture.create_from_image(mask_img); var pl := Vector3(p.R, p.G, p.N); var noise := tex("noise.png"); var oi := Image.new(); var of := FileAccess.get_file_as_bytes(Place.path_of(p.id, ".occ")); if of.is_empty() or oi.load_webp_from_buffer(of) != OK: oi = Image.create(4, 4, false, Image.FORMAT_RGB8)
	oi.convert(Image.FORMAT_RG8); oi.generate_mipmaps(); var oc := ImageTexture.create_from_image(oi); var ct := {"occ": oc, "hmap": hm, "place": pl, "noise": noise}; var far := {"is_far": true, "mask": mask, "half_size": p.R, "chunks": float(p.nc)}
	var tint := GROUND_TINT.duplicate(); if p.head.state == "Kerala": tint[0] = Vector3(0.64, 0.47, 0.36)      # laterite soil
	if p.id == "hampi": tint[0] = Vector3(0.80, 0.60, 0.44); tint[6] = Vector3(1.75, 1.42, 1.30)
	var g := shader(Shaders.GROUND, ct); for q in [["alb", load(B + "ground.jpg")], ["nrm", load(B + "ground_n.jpg")], ["land", lm], ["mask", mask], ["chunks", float(p.nc)], ["outer", OUTER[p.head.kind]], ["sea", p.sea], ["tint", PackedVector3Array(tint)], ["tile", PackedFloat32Array(GROUND_TILE)]]: g.set_shader_parameter(q[0], q[1])
	_m["terrain"] = g; _m["far_terrain"] = with(g, {"is_far": true})
	var rd := shader(Shaders.ROAD, ct); _m["road"] = with(rd, {"alb": tex("road.jpg"), "nrm": tex("road_n.jpg"), "tint": Color(0.77, 0.755, 0.74), "scale": 0.22, "lift": 0.045}); _m["walk"] = with(rd, {"alb": tex("walk.jpg"), "nrm": tex("walk_n.jpg"), "tint": Color(1.0, 0.95, 0.90), "scale": 0.35, "lift": 0.15, "patchy": 0.5, "slab": 1.65, "rough": 0.9})
	_m["apron"] = with(rd, {"alb": tex("road.jpg"), "nrm": tex("road_n.jpg"), "tint": Color(0.86, 0.86, 0.88), "scale": 0.10, "lift": 0.05})
	_m["path"] = with(rd, {"alb": tex("concrete.jpg") if p.head.kind == "city" else tex("rock.jpg"), "nrm": tex("concrete_n.jpg"), "tint": Color(0.85, 0.80, 0.74) if p.head.kind == "city" else Color(1.35, 1.25, 1.1), "scale": 0.3, "lift": 0.03})
	_m["water"] = shader(Shaders.WATER, ct.merged({"ocean": false, "deep": Color(0.03, 0.10, 0.08), "shallow": Color(0.13, 0.20, 0.13)}))
	if p.sea: var st := ct.merged({"shore": Sea.tex}); _m["sea"] = shader(Shaders.SEA.replace("//A", "ALPHA=FRONT_FACING?clamp(max(max(body,fr),foam),0.0,1.0):0.96;"), st); _m["sea_far"] = shader(Shaders.SEA, st.merged({"horizon": true}))
	var wl := shader(Shaders.WALL, {"plaster": tex("plaster.jpg"), "pnrm": tex("plaster_n.jpg"), "stone": tex("sandstone.jpg"), "noise": noise, "stripes": p.head.state == "Tamil Nadu"}); _m["wall"] = wl; _m["far_wall"] = with(wl, far); var rf := shader(Shaders.ROOF, {"alb": tex("concrete.jpg"), "nrm": tex("concrete_n.jpg"), "noise": noise}); _m["roof"] = rf; _m["far_roof"] = with(rf, far)
	for q in [["far_leaf_a", B + "tree_a.png"], ["far_leaf_b", B + "tree_b.png"], ["far_leaf_c", B + "tree_c.png"], ["far_palm", T + "leaf_palm.png"], ["far_palmbark", ""]]: _m[q[0]] = with(shader(Shaders.LEAF, {"cut": 0.33, "sway": 0.02, "bloom": 1.0 if q[0] == "far_leaf_b" else 0.0, "tint": Color(0.62, 0.66, 0.50) if q[0] == "far_palm" else Color(0.85, 0.88, 0.76)}), far.merged({"tex": load(q[1])} if q[1] != "" else {"tex": tex("palmbark.jpg")}))
	var tongue: String = {"Tamil Nadu": "ta", "Puducherry": "ta", "Kerala": "ml", "Karnataka": "kn", "Telangana": "te", "Andhra Pradesh": "te"}.get(p.head.state, "hi")
	for n in ["signs", "signs2"]: _m[n] = shader(SIGN, {"tex": load(T + "%s_%s.jpg" % [n, tongue])})
static func set_loaded(c: Vector2i, on: bool) -> void: mask_img.set_pixel(c.x, c.y, Color(1, 0, 0) if on else Color(0, 0, 0)); mask.update(mask_img)

## Car body paint with a clear lacquer coat, and dark window glass you can see through.
static func car(n: String, tint := Color.WHITE) -> Material:
	var k := "car_" + n + (tint.to_html() if n == "paint" else ""); if _m.has(k): return _m[k]
	if n == "glass": _m[k] = shader("shader_type spatial; render_mode cull_disabled, depth_draw_never, specular_schlick_ggx; void fragment(){ float f=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.0); ALBEDO=vec3(0.020,0.028,0.030); ROUGHNESS=0.04; METALLIC=0.0; SPECULAR=0.75; ALPHA=mix(0.42,0.92,f); }")
	else: var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.albedo_color = tint; s.roughness = 0.34; s.metallic = 0.25; s.clearcoat_enabled = true; s.clearcoat = 1.0; s.clearcoat_roughness = 0.05; _m[k] = s
	return _m[k]
static func get_mat(n: String) -> Material:
	if _m.has(n): return _m[n]
	var r: Material
	match n:
		"jet", "drip", "fall", "pool", "tap": return WaterFx.mat(n)
		"leaf_a", "leaf_b", "leaf_c": r = shader(Shaders.LEAF, {"tex": tex(n + ".png"), "sway": 0.04, "cut": 0.38, "tint": Color(0.80, 0.84, 0.72), "bloom": 1.0 if n == "leaf_b" else 0.0})
		"leaf_palm", "leaf_bougain": r = shader(Shaders.LEAF, {"tex": load(T + n + ".png"), "sway": 0.10 if n == "leaf_palm" else 0.03, "tint": Color(0.62, 0.66, 0.50) if n == "leaf_palm" else Color(1.35, 0.62, 1.05)})
		"leaf_solid": r = shader(Shaders.LEAF.replace("ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=cut;", "").replace("ALPHA=min(", "float zz=min(").replace("depth_prepass_alpha, ", ""), {"tex": tex("leaf_a.png"), "sway": 0.0, "tint": Color(0.75, 0.95, 0.50)})
		"goods": r = shader(GOODS, {"tex": load(T + "goods.jpg")})
		"glass": r = shader(GLASS)
		"grass": r = shader(GRASS)
		"lamp": r = shader(GLOW, {"power": 2.6})
		"tail": r = shader(GLOW, {"col": Color(1, 0.3, 0.2), "power": 1.6})
		"trainwin": r = shader("shader_type spatial; global uniform float night; void fragment(){ ALBEDO=vec3(0.035,0.045,0.05); ROUGHNESS=0.10; SPECULAR=0.8; EMISSION=vec3(1.0,0.86,0.62)*night*0.55; }")
		"carglass": r = shader("shader_type spatial; void fragment(){ ALBEDO=vec3(0.02,0.026,0.03); ROUGHNESS=0.06; SPECULAR=0.8; }")
		"signpaint": r = shader("shader_type spatial; global uniform float night; varying vec3 c; void vertex(){ c=COLOR.rgb; } void fragment(){ vec3 k=c*c*0.7+c*0.3; ALBEDO=k; ROUGHNESS=0.5; EMISSION=k*night*0.45; }")
		"beacon": r = shader("shader_type spatial; render_mode unshaded; global uniform float night; varying vec3 c; void vertex(){ c=COLOR.rgb; float d=length((MODELVIEW_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz); VERTEX*=1.0+night*clamp(d/160.0,0.0,6.0); } void fragment(){ ALBEDO=c*mix(0.55,2.2,night); }")
		"lampw": r = shader(GLOW, {"power": 3.0, "day": 0.25})
		"lampr": r = shader(GLOW, {"col": Color(1, 0.06, 0.04), "power": 1.6, "day": 0.05})
		"daylight": r = shader("shader_type spatial; render_mode unshaded; global uniform float night; varying vec3 c; void vertex(){ c=COLOR.rgb; } void fragment(){ ALBEDO=c*mix(1.5,0.05,night)*(0.75+0.25*UV.y); }")
		"screen": r = shader("shader_type spatial; render_mode unshaded; varying vec3 c; void vertex(){ c=COLOR.rgb; } void fragment(){ float l=step(0.35,fract(UV.y*9.0))*step(fract(floor(UV.y*9.0)*0.37)*0.5+0.35,1.0-UV.x*0.8); ALBEDO=mix(c*0.35,c*1.1+0.1,l); }")
		"room_light": r = shader("shader_type spatial; render_mode unshaded; varying vec3 c; void vertex(){ c=COLOR.rgb; } void fragment(){ ALBEDO=c*1.35; }")
		"blob": r = shader("shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled; void fragment(){ vec2 q=abs(UV*2.0-1.0); float d=max(q.x,q.y); float e=length(max(q-0.45,0.0))/0.55; float a=(1.0-smoothstep(0.0,1.0,e))*0.62; ALBEDO=vec3(0.0); ALPHA=a; }")
		"hole": r = shader(Holes.CODE, {"noise": _m["road"].get_shader_parameter("noise"), "alb": tex("road.jpg")})
		"lines": r = shader("shader_type spatial; render_mode diffuse_burley; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec3 c; varying highp vec3 w; void vertex(){ c=COLOR.rgb; w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0); } void fragment(){ float d=length(CAMERA_POSITION_WORLD-w); vec2 a=texture(noise,w.xz*0.43).rg; float b=texture(noise,w.xz*0.019+0.2).r; float worn=smoothstep(0.52,0.66,a.r*0.62+a.g*0.18+b*0.28); if(worn>0.62&&d<45.0) discard; ALBEDO=c*c*mix(0.92,0.50,worn)*(0.85+0.25*a.g); ROUGHNESS=0.7; }", {"noise": _m["road"].get_shader_parameter("noise")})
		"bulb": r = shader(GLOW, {"power": 4.0})
		"interior": r = shader(GLOW, {"day": 0.10, "power": 0.75, "col": Color(1, 0.86, 0.66)})
		_:
			var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.roughness = 0.9; r = s
			match n:
				"flat", "paint": s.roughness = 0.75
				"metal": s.roughness = 0.4; s.metallic = 0.6
				"gold": s.roughness = 0.28; s.metallic = 0.95; s.albedo_color = Color(1, 0.72, 0.28)
				"runpaint": s.roughness = 0.8; s.albedo_color = Color(0.86, 0.86, 0.84); s.render_priority = 1
				"cloth": s.roughness = 0.95
				"marble": s.albedo_texture = tex("plaster.jpg"); s.albedo_color = Color(1.06, 1.05, 1.03); s.roughness = 0.42
				"rail": s.roughness = 0.35; s.metallic = 0.7
				"trimgrey": s.roughness = 0.5
				"gloss": s.roughness = 0.22
				"ballast": s.albedo_texture = tex("rock.jpg"); s.normal_enabled = true; s.normal_texture = tex("rock_n.jpg"); s.normal_scale = 1.6; s.albedo_color = Color(1.15, 1.10, 1.05)
				"tile": s.albedo_texture = load(T + "slab.jpg"); s.albedo_color = Color(1.12, 1.12, 1.12); s.roughness = 0.16; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				"wood": s.albedo_texture = load(T + "veneer.jpg"); s.albedo_color = Color(1.2, 1.18, 1.15); s.roughness = 0.38
				"linen": s.albedo_texture = load(T + "linen.jpg"); s.albedo_color = Color(1.12, 1.12, 1.12); s.roughness = 0.95; s.normal_enabled = true; s.normal_texture = load(T + "linen_n.jpg"); s.normal_scale = 1.2
				"hide": s.albedo_texture = load(T + "hide.jpg"); s.albedo_color = Color(1.2, 1.2, 1.2); s.roughness = 0.42
				"wallpaint": s.albedo_texture = load(T + "wallpaint.jpg"); s.albedo_color = Color(1.12, 1.12, 1.12); s.roughness = 0.82
				"pane": s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = 0.04; s.metallic_specular = 0.7
				"mirror": s.roughness = 0.12; s.metallic = 0.85
				"frost": s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = 0.5; s.cull_mode = BaseMaterial3D.CULL_DISABLED
				"wire": s.cull_mode = BaseMaterial3D.CULL_DISABLED
				"kolam": s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.albedo_texture = load(T + "kolam.png"); s.alpha_scissor_threshold = 0.3
				_:
					var f: String = {"asphalt": B + "road", "paving": B + "paving", "plaster": B + "plaster", "concrete": B + "concrete", "rooftile": B + "rooftile", "tin": B + "tin", "granite": B + "granite", "sandstone": B + "sandstone", "bark": B + "bark", "palmbark": B + "palmbark", "rock": B + "rock", "dirt": B + "plaster", "straw": B + "palmbark", "brick": B + "stonewall", "ground": B + "ground"}.get(n, T + n)
					s.albedo_texture = load(f + ".jpg"); s.normal_enabled = true; s.normal_texture = load(f + "_n.jpg"); s.normal_scale = 0.9; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; if n in ["plaster", "concrete"]: s.albedo_color = Color(1.18, 1.18, 1.18) if n == "plaster" else Color(1.35, 1.35, 1.35)
	_m[n] = r; return r
