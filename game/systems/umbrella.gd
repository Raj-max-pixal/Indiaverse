class_name Umbrella extends Node3D
## An open umbrella in the right hand: eight ribs, a curved cloth with a short edge, a shaft and a bent grip. It opens when it is taken out,
## always stands upright whatever the arm does, keeps the rain off (Weather reads `all`) and lets drops run off the edge.
const R := 0.60
const TOP := 0.86           # height of the tip above the hand
const COLOURS := [Color(0.045, 0.045, 0.055), Color(0.05, 0.05, 0.06), Color(0.07, 0.10, 0.22), Color(0.42, 0.06, 0.09), Color(0.05, 0.25, 0.20), Color(0.55, 0.28, 0.06), Color(0.30, 0.10, 0.30)]
static var all: Array[Umbrella] = []
static var _shaft: Mesh
static var _cloth := {}
static var _drops: Mesh
static var _drop_mat: ShaderMaterial
var rig: Node3D
var open := 0.0
var _c := MeshInstance3D.new()
var _d := MeshInstance3D.new()
static func _curve(k: float) -> Vector2: return Vector2(R * sin(k * 1.22) / sin(1.22), TOP - 0.27 * (1.0 - cos(k * 1.22)) / (1.0 - cos(1.22)))      # out along a rib: radius, height
static func cloth(c: Color) -> Mesh:
	if _cloth.has(c): return _cloth[c]
	var b := MeshBuilder.new(); var n := 8; var rings := 5
	for i in n:
		var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n; var shade := c.lightened(0.05) if i % 2 == 0 else c
		for j in rings:
			var p := _curve(float(j) / rings); var q := _curve(float(j + 1) / rings)
			# the cloth sinks a little between two ribs
			for h in 2:
				var x0 := lerpf(a0, a1, h * 0.5); var x1 := lerpf(a0, a1, (h + 1) * 0.5); var in0 := 0.0 if h == 0 else 1.0; var in1 := 1.0 if h == 0 else 0.0; var f := func(v: Vector2, a: float, m: float, k: float) -> Vector3: var rr := v.x * (1.0 - 0.075 * m); return Vector3(sin(a) * rr, v.y - 0.030 * m * k, cos(a) * rr)
				var k0 := float(j) / rings; var k1 := float(j + 1) / rings; var A: Vector3 = f.call(p, x0, in0, k0); var B: Vector3 = f.call(p, x1, in1, k0); var C: Vector3 = f.call(q, x1, in1, k1); var D: Vector3 = f.call(q, x0, in0, k1)
				b.quad("cloth", D, C, B, A, shade); b.quad("cloth", A, B, C, D, shade.darkened(0.25))
		var t := _curve(1.0); var tip := Vector3(sin(a0) * t.x, t.y, cos(a0) * t.x); b.box("metal", tip, Vector3(0.012, 0.012, 0.012), Color(0.75, 0.75, 0.75))
	_cloth[c] = b.commit(); return _cloth[c]
static func shaft() -> Mesh:
	if _shaft: return _shaft
	var b := MeshBuilder.new(); b.lathe("metal", Vector3(0, 0.02, 0), [Vector2(0.0055, 0), Vector2(0.0055, TOP + 0.02), Vector2(0.0, TOP + 0.06)], 7, Color(0.62, 0.62, 0.64)); b.lathe("flat", Vector3(0, -0.10, 0), [Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.013, 0.13), Vector2(0.007, 0.15)], 8, Color(0.16, 0.09, 0.05))
	b.box("flat", Vector3(0, -0.105, 0.016), Vector3(0.022, 0.022, 0.05), Color(0.16, 0.09, 0.05)); b.box("flat", Vector3(0, -0.085, 0.040), Vector3(0.022, 0.05, 0.022), Color(0.16, 0.09, 0.05))
	for i in 8: var a := TAU * i / 8.0; b.quad("metal", Vector3(0, TOP - 0.36, 0), Vector3(0.006, TOP - 0.36, 0), Vector3(sin(a) * R * 0.5 + 0.006, _curve(0.46).y - 0.012, cos(a) * R * 0.5), Vector3(sin(a) * R * 0.5, _curve(0.46).y - 0.012, cos(a) * R * 0.5), Color(0.55, 0.55, 0.57))
	_shaft = b.commit(); return _shaft
static func drops() -> Mesh:
	if _drops: return _drops
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var t := _curve(1.0)
	for i in 24:
		var a := TAU * (i + (0.12 if i % 3 == 0 else 0.0)) / 24.0; var p := Vector3(sin(a) * t.x, t.y - 0.01, cos(a) * t.x)
		for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: s.set_uv(Vector2(v[0], v[1])); s.set_uv2(Vector2(fposmod(i * 0.618, 1.0), 0)); s.add_vertex(p)
	_drops = s.commit(); return _drops
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; top_level = true; var m := MeshInstance3D.new(); m.mesh = shaft(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _c.mesh = cloth(COLOURS[absi(hash(rig.get_instance_id())) % COLOURS.size()]); add_child(_c)
	if not _drop_mat: _drop_mat = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform; global uniform float rain; varying float a; void vertex(){ float t=fract(TIME*(0.9+0.5*UV2.x)+UV2.x*7.0); vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float hang=smoothstep(0.0,0.35,t); float f=max(0.0,t-0.35)*1.0; p.y-=4.9*f*f; vec3 e=(VIEW_MATRIX*vec4(p,1.0)).xyz; e.x+=UV.x*0.0035*hang; e.y+=(UV.y-0.5)*(0.008+f*0.10); VERTEX=e; NORMAL=vec3(0.0,0.0,1.0); a=rain*hang; } void fragment(){ ALBEDO=vec3(0.80,0.86,0.92); ALPHA=a*0.65; }")
	_d.mesh = drops(); _d.material_override = _drop_mat; _d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _d.custom_aabb = AABB(Vector3(-0.8, -1.2, -0.8), Vector3(1.6, 2.2, 1.6)); add_child(_d); _d.hide(); all.append(self); _place(); reset_physics_interpolation()
func _exit_tree() -> void: all.erase(self)
func _process(dt: float) -> void: open = move_toward(open, 1.0, dt * 2.6); _place()
func _place() -> void:
	if not is_inside_tree() or not get_parent() is Node3D: return
	var h: Transform3D = get_parent().global_transform; var f := rig.global_transform.basis.z.normalized(); var side := Vector3.UP.cross(f).normalized(); var up := (Vector3.UP + f * 0.10 + side * 0.07).normalized(); var x := up.cross(f).normalized(); global_transform = Transform3D(Basis(x, up, x.cross(up)), h.origin + h.basis.orthonormalized() * (rig._dir["fR"] * 0.075))
	var k := ease(open, 0.4); _c.scale = Vector3(lerpf(0.07, 1.0, k), lerpf(1.35, 1.0, k), lerpf(0.07, 1.0, k)); _c.position.y = lerpf(-0.25, 0.0, k); _d.visible = open > 0.95 and Weather.rain > 0.1 and is_visible_in_tree()
