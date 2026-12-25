class_name Holes
## Potholes. Where they are follows from the street itself, so that the picture and the wheels always agree: many in villages, fewer in towns, few on main roads.
const GAP := {"village": 38.0, "town": 80.0, "city": 150.0}
static var _of := {}
static var _for := ""
## All holes of one street: [metres along it, metres beside its middle, radius, deep with water]
static func list(e: int) -> Array:
	var P := World.P; if _for != P.id: _for = P.id; _of = {}
	if _of.has(e): return _of[e]
	var o := []; var c := P.ecls(e); var L: float = P.elen[e]; var w := P.ewidth(e)
	if c <= 7 and not P.ebridge(e) and L > 24 and w > 3.0:
		var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + e * 7919; var g: float = GAP.get(P.head.kind, 80.0) * (3.5 if c <= 2 else 1.0); var s := 11.0 + r.randf() * g
		while s < L - 11.0:
			var off := (r.randf() - 0.5) * (w - 1.8); for i in r.randi_range(1, 3): o.append([clampf(s + r.randf_range(-1.2, 1.2) * i, 9.0, L - 9.0), clampf(off + r.randf_range(-0.9, 0.9) * i, 0.8 - w / 2, w / 2 - 0.8), r.randf_range(0.26, 0.62), r.randf() < 0.35])
			s += g * r.randf_range(0.5, 1.6)
	_of[e] = o; return o
## How deep the road is under p, 0 on whole tar. e: the street and the metres along it, from Place.nearest.
static func depth(e: int, p: Vector3) -> float:
	var d := 0.0
	for h in list(e): var a := World.P.along(e, h[0]); var n: Vector3 = a[1].cross(Vector3.UP).normalized(); var q: Vector3 = a[0] + n * h[1]; var x: float = Vector2(q.x - p.x, q.z - p.z).length() / (float(h[2]) + 0.10); if x < 1.0: d = maxf(d, (1.0 - x * x) * (0.055 + 0.09 * float(h[2])))
	return d
static func wet(e: int, p: Vector3) -> bool:
	for h in list(e): if h[3] or Weather.rain > 0.3: var a := World.P.along(e, h[0]); var q: Vector3 = a[0] + a[1].cross(Vector3.UP).normalized() * h[1]; if Vector2(q.x - p.x, q.z - p.z).length() < h[2] + 0.2: return true
	return false
static func draw(b: ChunkBuilder, e: int) -> void:
	for h in list(e):
		var a := World.P.along(e, h[0]); var t: Vector3 = a[1]; var n := t.cross(Vector3.UP).normalized(); var c: Vector3 = a[0] + n * h[1]; if not b._in(c - b.O): continue
		var k: float = h[2] * 1.75; var q := [c + n * k - t * k, c - n * k - t * k, c - n * k + t * k, c + n * k + t * k]; for i in 4: q[i] -= b.O; q[i].y = b.H(q[i].x, q[i].z) + 0.066
		b.base.quad("hole", q[0], q[1], q[2], q[3], Color(1.0 if h[3] else 0.0, fposmod(h[0] * 0.37, 1.0), h[2]))
const CODE := "shader_type spatial; render_mode diffuse_burley; global uniform float rain; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; varying vec3 c; varying highp vec3 w;
float edge(vec2 u,vec2 s){ vec2 n=texture(noise,s+u*0.10).rg; return length(u)*(1.0+0.75*(n.x-0.5)+0.45*(n.y-0.5)); }
void vertex(){ c=COLOR.rgb; w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 u=(UV*2.0-1.0)*1.75; vec2 s=vec2(c.g,c.g*3.7); vec3 v=normalize(CAMERA_POSITION_WORLD-w); vec3 r=normalize((INV_VIEW_MATRIX*vec4(TANGENT,0.0)).xyz); vec3 f=normalize((INV_VIEW_MATRIX*vec4(BINORMAL,0.0)).xyz); vec2 sl=vec2(dot(v,r),dot(v,f))/max(v.y,0.22);
 float e0=edge(u,s); if(e0>1.18) discard; vec2 k=u-sl*0.16*(1.0-smoothstep(0.75,1.0,e0)); float e=edge(k,s); float d=1.0-smoothstep(0.55,1.0,e); vec3 st=texture(alb,w.xz*1.3+k*0.1).rgb; vec4 n=texture(noise,w.xz*1.7);
 vec3 a=mix(st*vec3(0.62,0.58,0.54),vec3(0.30,0.24,0.18)*(0.45+0.9*n.r),d); a*=mix(1.0,0.50,smoothstep(0.80,0.98,e)*step(e0,1.0)*smoothstep(-0.1,0.5,e-e0+0.12)); a=mix(a,st*vec3(1.05,1.0,0.94),smoothstep(0.98,1.10,e0));
 float rough=0.95; float wt=max(step(0.5,c.r),smoothstep(0.2,0.5,rain))*smoothstep(0.86,0.74,e); a=mix(a,vec3(0.17,0.13,0.09),wt*0.85); rough=mix(rough,0.05,wt); ALBEDO=a; ROUGHNESS=rough; SPECULAR=mix(0.3,0.6,wt);
 if(wt<0.5){ vec2 g=vec2(texture(noise,w.xz*1.7+vec2(0.01,0.0)).r-n.r,texture(noise,w.xz*1.7+vec2(0.0,0.01)).r-n.r)*3.0; NORMAL_MAP=normalize(vec3(g,1.0))*0.5+0.5; } }"
