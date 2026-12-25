class_name WaterFx
## How falling water looks: rain with splashes, jets that break into drops, water running off roofs, falls over rock. All of it is drawn by shaders; nothing is simulated.
const HASH := "float h11(float p){ p=fract(p*0.1031); p*=p+33.33; p*=p+p; return fract(p); } float h21(vec2 p){ vec3 q=fract(vec3(p.xyx)*0.1031); q+=dot(q,q.yzx+33.33); return fract((q.x+q.y)*q.z); } "
## What stays dry: a small map of the roofs round the camera, and boxes under umbrellas and vehicles. Weather fills both in.
const DRY := "uniform sampler2D roofs : filter_nearest, repeat_enable; uniform vec4 drybox[8]; uniform vec4 dry_axis[8]; uniform int dries = 0; float roof_at(vec2 p){ return texelFetch(roofs,(ivec2(floor(p/1.25))%24+24)%24,0).r; }
float wet_at(vec3 p){ for(int i=0;i<dries;i++){ vec3 o=p-drybox[i].xyz; float u=dot(o.xz,dry_axis[i].xy); float w=dot(o.xz,vec2(dry_axis[i].y,-dry_axis[i].x)); if(abs(u)<dry_axis[i].z && abs(w)<drybox[i].w && o.y<dry_axis[i].w && o.y>-3.0) return 0.0; } return 1.0; } "
## Rain round the camera. Most pieces are single thin streaks; the last ones are wide curtains of very fine streaks, which give depth.
const RAIN := "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled; global uniform float night; global uniform float rain; varying float a; varying flat float sheet; varying flat float seed; varying vec3 wp; " + HASH + DRY + "
void vertex(){ vec3 r=MODEL_MATRIX[3].xyz; vec3 c=CAMERA_POSITION_WORLD; seed=fract(r.x*517.0+r.z*91.0); sheet=float(INSTANCE_ID>=SHEETS); float gust=0.10+0.10*sin(TIME*0.37)+0.06*sin(TIME*1.13+2.0); vec3 d=normalize(vec3(gust,-1.0,gust*0.45+(r.z-0.5)*0.05));
 if(sheet<0.5){ vec3 b=vec3(22.0,14.0,22.0); float v=7.5+3.0*fract(r.x*37.0); vec3 p=r*b*7.0+d*(TIME*v/0.99); p=c+mod(p-c,b)-b*0.5; vec3 e=p-c; float l=length(e); vec3 s=normalize(cross(d,e)); float w=0.0016+0.00085*l; p+=s*VERTEX.x*w+d*VERTEX.y*(0.20+0.028*v)*(0.7+0.6*seed); a=(1.0-smoothstep(7.0,11.0,l))*smoothstep(0.45,1.5,l)*step(fract(r.z*91.0),rain)*(0.45+0.55*seed)*clamp(0.0035/w,0.35,1.0)*step(roof_at(p.xz),p.y)*wet_at(p); wp=p; VERTEX=(VIEW_MATRIX*vec4(p,1.0)).xyz; }
 else { float an=(floor(r.x*16.0)+0.5*step(0.5,r.z))/16.0*TAU; float R=r.z>0.5?17.0:9.0; vec3 o=vec3(cos(an),0.0,sin(an)); vec3 s=vec3(-o.z,0.0,o.x); vec3 p=c+o*R+s*VERTEX.x*R*0.44-d*VERTEX.y*R*1.1; a=rain*smoothstep(0.25,0.9,rain); wp=p; if(r.z>0.5) wp.y+=5000.0; VERTEX=(VIEW_MATRIX*vec4(p,1.0)).xyz; }
 NORMAL=vec3(0.0,0.0,1.0); }
void fragment(){ float al; if(sheet>0.5&&wp.y<roof_at(wp.xz)) discard; if(sheet<0.5){ float y=UV.y; al=a*0.50*smoothstep(0.0,0.35,y)*smoothstep(1.0,0.72,y)*(1.0-abs(UV.x*2.0-1.0)); }
 else { al=0.0; for(int i=0;i<2;i++){ float k=i==0?74.0:127.0; float x=UV.x*k+seed*50.0; float ci=floor(x); float h=h11(ci+seed*913.0+float(i)*71.0); float y=(1.0-UV.y)*(2.2+h)-TIME*0.0+TIME*(1.5+0.9*h)*1.0+h*17.0; float row=floor(y); float h2=h21(vec2(ci,row+seed*31.0)); float f=fract(y); al+=step(h2,0.42)*smoothstep(0.30+0.4*h2,0.0,f)*smoothstep(0.0,0.03,f)*(1.0-abs(fract(x)*2.0-1.0)); } al*=a*0.115*smoothstep(0.0,0.12,UV.x)*smoothstep(1.0,0.88,UV.x)*smoothstep(0.0,0.2,UV.y)*smoothstep(1.0,0.8,UV.y); }
 ALBEDO=mix(vec3(0.80,0.85,0.89),vec3(0.34,0.36,0.41),night); ALPHA=al; }"
## Where the drops land: small crowns that jump up and a ring that runs outwards. The place's height map says where the ground is.
const LAND := "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform; " + Shaders.COMMON + "varying float a; varying flat float up; varying float t; varying flat float sd; " + HASH + DRY + "
void vertex(){ float id=float(INSTANCE_ID); float cyc=TIME*(2.3+h11(id)*1.0)+h11(id+7.0)*9.0; float k=floor(cyc); t=fract(cyc); sd=h21(vec2(id,k)); up=mod(id,2.0); vec2 b=vec2(17.0); vec3 c=CAMERA_POSITION_WORLD; vec2 q=vec2(h21(vec2(id,k+3.0)),h21(vec2(id+0.5,k+11.0)))*b; q=c.xz+mod(q+floor(vec2(id*3.1,k))-c.xz,b)-b*0.5; vec3 p=vec3(q.x,hgt(q)+0.055,q.y); float l=distance(p,c); a=(1.0-smoothstep(5.5,8.5,l))*step(sd,rain*1.1)*step(roof_at(p.xz)-0.6,p.y)*wet_at(p+vec3(0.0,0.1,0.0));
 if(up>0.5){ vec3 s=normalize(cross(vec3(0.0,1.0,0.0),c-p)); float z=0.035+0.055*sd; p+=s*VERTEX.x*z*2.2+vec3(0.0,1.0,0.0)*(VERTEX.y+0.5)*z*2.0; } else { float z=0.06+0.22*t; p+=vec3(VERTEX.x,0.0,VERTEX.y)*z; }
 VERTEX=(VIEW_MATRIX*vec4(p,1.0)).xyz; NORMAL=vec3(0.0,1.0,0.0); }
void fragment(){ float al; if(up>0.5){ vec2 q=vec2(UV.x*2.0-1.0,1.0-UV.y); al=0.0; for(int i=0;i<5;i++){ float h=h11(sd*77.0+float(i)*3.7); vec2 v=vec2((float(i)-2.0)*0.42+(h-0.5)*0.3,1.5+0.9*h); vec2 e=q-vec2(v.x*t*1.1,v.y*t-2.4*t*t); al+=1.0-smoothstep(0.02,0.11,length(e*vec2(1.0,0.7))); } al+=(1.0-smoothstep(0.0,0.35,abs(q.y-0.22*sin(t*3.1416))+abs(q.x)*0.7))*0.6*(1.0-t); al*=1.0-t*0.8; } else { float r=length(UV*2.0-1.0); al=smoothstep(0.62,0.85,r)*smoothstep(1.0,0.90,r)*(1.0-t)*0.65; }
 ALBEDO=mix(vec3(0.84,0.88,0.90),vec3(0.36,0.38,0.42),night); ALPHA=clamp(al,0.0,1.0)*a*0.62; }"
## A jet. VERTEX = middle line, NORMAL = its direction, UV = (side, seconds since the nozzle), COLOR = progress 0..1, half width / 0.6 m, only in rain, clear water.
const JET := "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; global uniform float rain; uniform float indoor=0.0; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec4 c; varying float sd;
void vertex(){ c=COLOR; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 d=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); vec3 s=normalize(cross(d,CAMERA_POSITION_WORLD-w)); float on=c.b>0.5?smoothstep(0.10,0.8,rain):1.0; float wd=c.g*0.6*(c.b>0.5?0.35+0.65*on:1.0)*step(0.001,on); s*=wd*(UV.x*2.0-1.0); VERTEX+=(inverse(MODEL_MATRIX)*vec4(s,0.0)).xyz; sd=fract(dot(NODE_POSITION_WORLD.xz,vec2(0.137,0.271))+float(VERTEX_ID/64)*0.37); }
void fragment(){ float x=UV.x*2.0-1.0; float y=UV.y-TIME; float n=texture(noise,vec2(UV.x*0.16+sd,y*0.55)).g*0.6+texture(noise,vec2(UV.x*0.43+sd*3.0,y*1.7+0.3)).r*0.4; float foam=smoothstep(0.15,0.85,c.r)*(1.0-c.a*0.75); float prof=1.0-x*x; float br=mix(0.10,0.50,smoothstep(0.25,1.0,c.r)*(1.0-c.a*0.8)); float body=smoothstep(br,br+0.16,n*(0.55+0.65*prof)); float rim=smoothstep(0.35,0.95,abs(x))*0.45; float gl=smoothstep(0.55,0.70,n)*0.6;
 float al=body*smoothstep(1.0,0.75,abs(x))*mix(0.34+rim+gl,0.78,foam)*(1.0-smoothstep(0.86,1.0,c.r)*(1.0-c.a)*0.8); vec3 col=mix(vec3(0.62,0.74,0.80),vec3(0.93,0.96,0.97),clamp(foam*0.8+gl+rim,0.0,1.0)); ALBEDO=col*mix(mix(0.98,0.26,night),0.92,indoor); ALPHA=al; }"
## The edge of an awning or a roof in the rain: drops gather, let go and fall faster and faster. UV = metres along the edge, and down from it.
const DRIP := "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; global uniform float rain; varying vec2 u; varying float d; " + HASH + "
void vertex(){ u=UV; vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; d=distance(w,CAMERA_POSITION_WORLD); if(rain<0.06) VERTEX=vec3(0.0,-900.0,0.0); }
void fragment(){ float al=0.0; for(int i=0;i<2;i++){ float k=i==0?0.075:0.128; float x=u.x/k+float(i)*0.37; float ci=floor(x); float h=h21(vec2(ci,float(i)*17.0+COLOR.r*255.0)); float ph=TIME*(0.95+0.5*h)+h*13.0; float n=floor(ph); float t=fract(ph)*0.95; float y=4.9*t*t; float len=0.035+0.55*t*0.12; float dx=(fract(x)-0.5+(h21(vec2(ci,n))-0.5)*0.35)*k; float w=0.0035+0.0006*d; float e=(u.y-y)/len; al+=step(h21(vec2(ci+3.0,n)),0.25+0.65*rain)*(1.0-smoothstep(w*0.4,w,abs(dx)))*smoothstep(1.0,0.0,abs(e))*(i==0?1.0:0.8); }
 ALBEDO=mix(vec3(0.86,0.91,0.94),vec3(0.42,0.44,0.48),night); ALPHA=clamp(al,0.0,1.0)*0.72*(1.0-smoothstep(16.0,34.0,d))*rain; }"
## Water over rock. UV = (0..1 across, seconds since the edge): it is clear at the lip and white below, and tears open at the sides.
const FALL := "shader_type spatial; render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_burley; global uniform float night; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec4 c;
void vertex(){ c=COLOR; float a=sin(TIME*2.1+UV.x*9.0+UV.y*3.0)+0.6*sin(TIME*3.7-UV.x*17.0); VERTEX+=NORMAL*a*0.035*c.r; }
void fragment(){ float y=UV.y-TIME*c.b; float x=UV.x*c.g*4.0; float n=texture(noise,vec2(x*0.55+c.b,y*0.10)).g*0.42+texture(noise,vec2(x*1.35+0.3,y*0.17+0.2)).r*0.33+texture(noise,vec2(x*3.1,y*0.34)).b*0.25; float ed=smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x); float br=mix(0.30,0.47,c.r)+0.24*(1.0-ed); float foam=smoothstep(br-0.02,br+0.14,n); float th=smoothstep(0.02,0.25,ed);
 vec3 col=mix(vec3(0.16,0.24,0.25),vec3(0.90,0.94,0.95),clamp(foam*(0.40+0.65*c.r)+0.04,0.0,1.0)); float st=texture(noise,vec2(x*2.7+0.1,y*0.20)).r*0.6+texture(noise,vec2(x*6.1,y*0.42)).g*0.4; col*=mix(1.0,smoothstep(0.25,0.68,st)*0.62+0.44,0.9); ALBEDO=col; ROUGHNESS=mix(0.12,0.7,foam); SPECULAR=0.5; EMISSION=col*0.10*(1.0-night); ALPHA=clamp(th*mix(0.42,0.95,foam)*smoothstep(br-0.14,br+0.05,n+0.25*(1.0-c.r)),0.0,1.0)*c.a; NORMAL_MAP=vec3(0.5+(n-0.5)*0.8,0.5,1.0); }"
## Basins and the wet ring under a stream: ripples and foam run out from the middle. COLOR.r = how much foam, COLOR.g = it is a pool with its own colour, COLOR.b = only in rain.
const POOL := "shader_type spatial; render_mode depth_draw_never, shadows_disabled, specular_schlick_ggx; global uniform float night; global uniform float rain; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec4 c; varying vec2 w;
void vertex(){ c=COLOR; w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; if(c.b>0.5&&rain<0.1) VERTEX=vec3(0.0,-900.0,0.0); }
void fragment(){ vec2 q=UV*2.0-1.0; float r=length(q); float n=texture(noise,w*0.31+vec2(TIME*0.11,-TIME*0.07)).g*0.6+texture(noise,w*0.83-vec2(TIME*0.13,TIME*0.16)).r*0.4; float ring=0.0; for(int i=0;i<3;i++){ float t=fract(TIME*0.9+float(i)/3.0); ring+=(1.0-smoothstep(0.0,0.07,abs(r-t+0.05*(n-0.5))))*(1.0-t); } float foam=clamp(c.r*(smoothstep(0.55,0.10,r+0.7*(n-0.45))+ring*0.45),0.0,1.0); vec3 g=normalize(vec3((n-0.5)*0.12+q.x*ring*0.22,1.0,(n-0.5)*0.12+q.y*ring*0.25)); NORMAL=normalize((VIEW_MATRIX*vec4(g,0.0)).xyz);
 ALBEDO=mix(mix(vec3(0.16,0.17,0.17),vec3(0.05,0.17,0.19),c.g),vec3(0.90,0.94,0.95),foam); ROUGHNESS=mix(0.06,0.7,foam); SPECULAR=0.6; ALPHA=mix(clamp(foam*0.75+0.10*smoothstep(1.0,0.5,r),0.0,1.0),max(0.80,foam),c.g)*(c.g>0.5?1.0:smoothstep(1.0,0.72,r))*(c.b>0.5?rain:1.0); }"
const STREAKS := 1500
const SHEETS := 32
static var _m := {}
static func mat(n: String) -> ShaderMaterial:
	if not _m.has(n): _m[n] = Mats.shader({"rain": RAIN.replace("SHEETS", str(STREAKS)), "jet": JET, "drip": DRIP, "fall": FALL, "pool": POOL, "tap": JET, "land": LAND}[n], {"noise": Mats.tex("noise.png")} if n in ["jet", "fall", "pool", "tap"] else ({"indoor": 1.0} if n == "x" else {})); if n == "tap": _m[n].set_shader_parameter("indoor", 1.0)
	return _m[n]

# --- shapes, safe on worker threads ----------------------------------------------------
const G := 9.8
## Water that leaves p with speed v and flies t seconds.
static func jet(b: MeshBuilder, p: Vector3, v: Vector3, t: float, w0: float, w1: float, rainy := false, clear := false, m := "jet") -> void:
	var s := b.surf(m); var n := clampi(int(t * 14.0), 4, 14); var k := s.v.size()
	for i in n + 1:
		var u := t * i / n; var q := p + v * u + Vector3.DOWN * G * 0.5 * u * u; var d := (v + Vector3.DOWN * G * u).normalized()
		for j in 2: s.v.append(b.xf * q); s.n.append((b.xf.basis * d).normalized()); s.t.append_array([1.0, 0.0, 0.0, 1.0]); s.u.append(Vector2(j, u)); s.c.append(Color(float(i) / n, lerpf(w0, w1, float(i) / n) / 0.6, 1.0 if rainy else 0.0, 1.0 if clear else 0.0))
	for i in n: var e := k + i * 2; s.i.append_array([e, e + 1, e + 2, e + 1, e + 3, e + 2])
## A flat round place on the ground or in a basin.
static func pool(b: MeshBuilder, c: Vector3, r: float, foam: float, own := false, rainy := false) -> void: b.quad("pool", c + Vector3(-r, 0, r), c + Vector3(r, 0, r), c + Vector3(r, 0, -r), c + Vector3(-r, 0, -r), Color(foam, 1.0 if own else 0.0, 1.0 if rainy else 0.0), Color(0, 0, 0, 0), Rect2(0, 0, 1, 1))
static func drip(b: MeshBuilder, p: Vector3, q: Vector3, h: float, seed_ := 0.0) -> void: b.quad("drip", p + Vector3.DOWN * h, q + Vector3.DOWN * h, q, p, Color(seed_, 0, 0), Color(0, 0, 0, 0), Rect2(0, 0, p.distance_to(q), h))
static func node(b: MeshBuilder, far_ := 60.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = b.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = far_; mi.extra_cull_margin = 0.6; return mi

# --- rain ---------------------------------------------------------------------------------
static func rain_mesh(mm: MultiMesh) -> void:
	mm.instance_count = STREAKS + SHEETS; for i in STREAKS: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf())))
	for i in SHEETS: mm.set_instance_transform(STREAKS + i, Transform3D(Basis(), Vector3((i % 16 + 0.5) / 16.0, randf(), 0.25 if i < 16 else 0.75)))
static func landing() -> Landing: return Landing.new()
## Splashes on the ground round the camera; hangs under the rain, so it is hidden whenever the rain is.
class Landing extends MultiMeshInstance3D:
	var _for: Place = null
	func _init() -> void:
		var q := QuadMesh.new(); q.size = Vector2.ONE; var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = q; m.instance_count = 420; multimesh = m; for i in 420: m.set_instance_transform(i, Transform3D()); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000); material_override = WaterFx.mat("land"); top_level = true; name = "landing"
	func _process(_dt: float) -> void:
		if not is_visible_in_tree(): return
		multimesh.visible_instance_count = [150, 240, 340, 420, 420][clampi(Settings.v.shadows, 0, 4)]
		if World.P == _for or World.P == null: return
		_for = World.P; var road: ShaderMaterial = Mats.get_mat("road"); for k in ["hmap", "place", "occ"]: (material_override as ShaderMaterial).set_shader_parameter(k, road.get_shader_parameter(k))

# --- rooms: shower and tap ----------------------------------------------------------------------
## A shower: thin bright threads that fan out, drops on the floor and a little steam.
static func shower(p: CPUParticles3D, h: float) -> void:
	p.amount = 260; p.lifetime = 0.42; p.direction = Vector3.DOWN; p.spread = 7; p.initial_velocity_min = 3.6; p.initial_velocity_max = 4.4; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.075; p.scale_amount_min = 0.7; p.scale_amount_max = 1.3
	var q := QuadMesh.new(); q.size = Vector2(0.011, 0.19); q.material = _thread(); p.mesh = q; p.particle_flag_align_y = true
	var foot := CPUParticles3D.new(); foot.name = "foot"; foot.emitting = false; foot.amount = 70; foot.lifetime = 0.28; foot.position = Vector3(0, -h + 0.05, 0); foot.direction = Vector3.UP; foot.spread = 62; foot.initial_velocity_min = 0.5; foot.initial_velocity_max = 1.3; foot.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; foot.emission_box_extents = Vector3(0.26, 0.01, 0.26); var d := QuadMesh.new(); d.size = Vector2(0.012, 0.012); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.92, 0.97, 1.0, 0.7); m.albedo_texture = Boat._dot(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; d.material = m; foot.mesh = d; p.add_child(foot)
	var mist := VehicleFx.puff(9, 1.6, 0.25, 0.7, Color(0.92, 0.96, 1.0, 0.10)); mist.name = "mist"; mist.position = Vector3(0, -h * 0.75, 0); mist.gravity = Vector3(0, 0.25, 0); p.add_child(mist)
	var b := MeshBuilder.new(); pool(b, Vector3(0, -h + 0.035, 0), 0.42, 0.8); var f := node(b); f.name = "wet"; f.hide(); p.add_child(f)
static func shower_on(p: CPUParticles3D, on: bool) -> void:
	p.emitting = on; for n in ["foot", "mist"]: if p.has_node(n): p.get_node(n).emitting = on
	if p.has_node("wet"): p.get_node("wet").visible = on
static var _th: ShaderMaterial
static func _thread() -> ShaderMaterial:
	if not _th: _th = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; varying float s; void vertex(){ vec3 d=normalize(MODEL_MATRIX[1].xyz); vec3 o=MODEL_MATRIX[3].xyz; vec3 r=normalize(cross(d,CAMERA_POSITION_WORLD-o)); vec3 w=o+r*VERTEX.x+d*VERTEX.y; s=fract(o.x*91.0+o.z*37.0); VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz; } void fragment(){ float x=abs(UV.x*2.0-1.0); float y=UV.y; ALBEDO=mix(vec3(0.72,0.84,0.92),vec3(1.0),smoothstep(0.5,0.0,x)); ALPHA=(1.0-x*x)*smoothstep(0.0,0.3,y)*smoothstep(1.0,0.6,y)*(0.35+0.4*s); }")
	return _th
## A tap that runs: a clear thin stream and a ring where it lands.
static func tap(h: float, r := 0.007) -> MeshInstance3D: var b := MeshBuilder.new(); jet(b, Vector3.ZERO, Vector3(0, -0.7, 0), (sqrt(0.49 + 2 * G * h) - 0.7) / G, r, r * 0.62, false, true, "tap"); pool(b, Vector3(0, -h + 0.006, 0), 0.085, 0.55); return node(b, 12)

# --- splashes, fountains ---------------------------------------------------------------------------
## Flying drops that stretch along their way.
static func drops(n: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; p.emitting = false; p.spread = 26; p.gravity = Vector3(0, -9.8, 0); p.initial_velocity_min = 1.5; p.initial_velocity_max = 4.0; p.scale_amount_min = 0.5; p.scale_amount_max = 1.5; p.particle_flag_align_y = true
	var q := QuadMesh.new(); q.size = Vector2(0.022, 0.11); q.material = _thread(); p.mesh = q; return p
static var _img: Image
## Is there a puddle at p? The same picture and rule as in the road shader.
static func puddle(p: Vector3) -> bool:
	if not _img: _img = Mats.tex("noise.png").get_image(); if _img.is_compressed(): _img.decompress()
	var u := Vector2(p.x, p.z) * 0.047 + Vector2(0.6, 0.6); var c := _img.get_pixel(int(fposmod(u.x, 1.0) * _img.get_width()) % _img.get_width(), int(fposmod(u.y, 1.0) * _img.get_height()) % _img.get_height()); return c.r * 0.7 + 0.15 > 0.52
## A fountain in a basin: one high jet that falls back all round, a ring of arcs, foam and mist where they land.
static func fountain(b: MeshBuilder, c: Vector3, r: float, h: float) -> void:
	var v := sqrt(2 * G * h); for i in 7: var a := i * TAU / 7; var o := Vector3(cos(a), 0, sin(a)) * (0.10 + 0.05 * (i % 3)); jet(b, c + o * 0.2, Vector3(o.x * r * 0.9, v * (1.0 - 0.09 * (i % 4)), o.z * r * 0.9), 2 * v / G * (1.0 - 0.09 * (i % 4)) * 0.98, 0.030, 0.15)
	var u := sqrt(2 * G * h * 0.38); var t := 2 * u / G; for i in 12: var a := i * TAU / 12; var o := Vector3(cos(a), 0, sin(a)); jet(b, c + o * r * 0.88, Vector3(-o.x * r * 0.62 / t, u, -o.z * r * 0.62 / t), t * 0.98, 0.022, 0.09)
	pool(b, c + Vector3(0, 0.012, 0), r * 0.55, 1.0)
## The crown of a high jet: it tears into drops that rain down round it.
static func crown(r: float, n := 70) -> CPUParticles3D: var p := drops(n, 0.72); p.direction = Vector3.UP; p.spread = 70; p.initial_velocity_min = 0.6; p.initial_velocity_max = 2.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = r; p.set_deferred("emitting", true); p.visibility_range_end = 60; return p
static func mist(r: float, n := 14, a := 0.10) -> CPUParticles3D: var p := VehicleFx.puff(n, 1.8, 0.4, 1.9, Color(0.93, 0.96, 0.98, a)); p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = r; p.set_deferred("emitting", true); p.visibility_range_end = 70; return p
## A sheet of water that runs down a wall of height h and width w, facing +z.
static func cascade(b: MeshBuilder, c: Vector3, w: float, h: float) -> void:
	var s := b.surf("fall"); var n := 8; var m := 6; var k := s.v.size()
	for j in n + 1: for i in m + 1: var y := h * j / n; var t := sqrt(2 * y / G) * 1.6; s.v.append(b.xf * (c + Vector3((float(i) / m - 0.5) * w, h - y, 0.06 + 0.10 * t))); s.n.append((b.xf.basis * Vector3(0, 0.15, 1)).normalized()); s.t.append_array([1.0, 0.0, 0.0, 1.0]); s.u.append(Vector2(float(i) / m, t)); s.c.append(Color(clampf(float(j) / n * 1.2, 0, 1), minf(w / 4.0, 1.0), 0.8, 1.0))
	for j in n: for i in m: var e := k + j * (m + 1) + i; s.i.append_array([e, e + m + 1, e + 1, e + 1, e + m + 1, e + m + 2])
	for i in 3: pool(b, c + Vector3((i - 1) * w * 0.32, 0.015, 0.34), w * 0.24, 1.0)
