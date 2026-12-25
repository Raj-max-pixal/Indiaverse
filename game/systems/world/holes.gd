class_name Holes
## How a pothole looks: broken edge, stones, depth that shifts with the eye, brown water in some. Where they are and what they do to wheels: Potholes.
static func draw(b: ChunkBuilder, e: int) -> void:
	for h in Potholes.of(b.P, e):
		var c: Vector3 = h[0] - b.O; if not b._in(c): continue
		var k: float = float(h[1]) * 1.75; var q := [c + Vector3(-k, 0, k), c + Vector3(k, 0, k), c + Vector3(k, 0, -k), c + Vector3(-k, 0, -k)]; for i in 4: q[i].y = b.H(q[i].x, q[i].z) + 0.066
		b.base.quad("hole", q[0], q[1], q[2], q[3], Color(1.0 if h[3] else 0.0, fposmod(c.x * 0.37 + c.z * 0.73, 1.0), h[1]))
const CODE := "shader_type spatial; render_mode diffuse_burley; global uniform float rain; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; varying vec3 c; varying highp vec3 w;
float edge(vec2 u,vec2 s){ vec2 n=texture(noise,s+u*0.10).rg; return length(u)*(1.0+0.75*(n.x-0.5)+0.45*(n.y-0.5)); }
void vertex(){ c=COLOR.rgb; w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 u=(UV*2.0-1.0)*1.75; vec2 s=vec2(c.g,c.g*3.7); vec3 v=normalize(CAMERA_POSITION_WORLD-w); vec3 r=normalize((INV_VIEW_MATRIX*vec4(TANGENT,0.0)).xyz); vec3 f=normalize((INV_VIEW_MATRIX*vec4(BINORMAL,0.0)).xyz); vec2 sl=vec2(dot(v,r),dot(v,f))/max(v.y,0.22);
 float e0=edge(u,s); if(e0>1.18) discard; vec2 k=u-sl*0.16*(1.0-smoothstep(0.75,1.0,e0)); float e=edge(k,s); float d=1.0-smoothstep(0.55,1.0,e); vec3 st=texture(alb,w.xz*1.3+k*0.1).rgb; vec4 n=texture(noise,w.xz*1.7);
 vec3 a=mix(st*vec3(0.62,0.58,0.54),vec3(0.30,0.24,0.18)*(0.45+0.9*n.r),d); a*=mix(1.0,0.50,smoothstep(0.80,0.98,e)*step(e0,1.0)*smoothstep(-0.1,0.5,e-e0+0.12)); a=mix(a,st*vec3(1.05,1.0,0.94),smoothstep(0.98,1.10,e0));
 float rough=0.95; float wt=max(step(0.5,c.r),smoothstep(0.2,0.5,rain))*smoothstep(0.86,0.74,e); a=mix(a,vec3(0.17,0.13,0.09),wt*0.85); rough=mix(rough,0.05,wt); ALBEDO=a; ROUGHNESS=rough; SPECULAR=mix(0.3,0.6,wt);
 if(wt<0.5){ vec2 g=vec2(texture(noise,w.xz*1.7+vec2(0.01,0.0)).r-n.r,texture(noise,w.xz*1.7+vec2(0.0,0.01)).r-n.r)*3.0; NORMAL_MAP=normalize(vec3(g,1.0))*0.5+0.5; } }"
