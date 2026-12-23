class_name Sea extends Node3D
## The water people swim, surf and sail on. The same wave formula runs here and in Shaders.WAVES, so a boat sits on the wave you see.
const M := 384
const PERIOD := 62.0                 # metres from one breaker to the next
const PACE := 6.6                    # metres a second towards the beach
static var kind := 0                 # 0 dry, 1 the sea, 2 lakes, rivers and canals
static var t := 0.0
static var big := 0.0                # 0 everyday surf .. 1 surfing waves
static var tex: Texture2D
static var _f: PackedFloat32Array
static var holes: Array[Vector4] = []        # hulls near the camera: no water is drawn inside them
var want_big := false
var plane: MeshInstance3D
var _far: MeshInstance3D

static func load_for(P: Place) -> void:
	kind = 0; _f = PackedFloat32Array(); big = 0.0; tex = null; var fn := Place.path_of(P.id, ".sea")
	if not FileAccess.file_exists(fn): return
	var raw := FileAccess.get_file_as_bytes(fn)
	if P.sea: raw = raw.decompress(M * M * 4, FileAccess.COMPRESSION_DEFLATE); var im := Image.create_from_data(M, M, false, Image.FORMAT_RGH, raw); tex = ImageTexture.create_from_image(im); im.convert(Image.FORMAT_RGF); _f = im.get_data().to_float32_array(); kind = 1
	else: _f = raw.decompress(M * M * 8, FileAccess.COMPRESSION_DEFLATE).to_float32_array(); kind = 2
static func field(p: Vector3) -> Vector2:        # metres from the shore, and how open the sea is (or the level of a lake)
	var R := World.P.R; var u := clampf((p.x + R) / (2 * R), 0, 1) * (M - 1); var v := clampf((p.z + R) / (2 * R), 0, 1) * (M - 1); var i := mini(int(u), M - 2); var j := mini(int(v), M - 2); u -= i; v -= j; var o := (j * M + i) * 2; var q := o + M * 2
	return Vector2(lerpf(lerpf(_f[o], _f[o + 2], u), lerpf(_f[q], _f[q + 2], u), v), lerpf(lerpf(_f[o + 1], _f[o + 3], u), lerpf(_f[q + 1], _f[q + 3], u), v))
static func shore(p: Vector3) -> float: return field(p).x if kind > 0 else 0.0
static func out(p: Vector3) -> Vector3:          # the way out to sea
	if kind == 0: return Vector3.ZERO
	var e := 9.0; return Vector3(shore(p + Vector3(e, 0, 0)) - shore(p - Vector3(e, 0, 0)), 0, shore(p + Vector3(0, 0, e)) - shore(p - Vector3(0, 0, e))).normalized()
static func height(p: Vector3) -> float:
	if kind == 0: return -999.0
	var f := field(p)
	if kind == 2: return f.y + 0.02 * sin(p.x * 0.8 + t * 1.6) if f.x > 0.5 else -999.0
	return swell(p, f) + breaker(p, f)
static func swell(p: Vector3, f: Vector2) -> float: return (0.03 + 0.34 * f.y * smoothstep(0.0, 70.0, f.x) * (1.0 + 0.7 * big)) * (0.5 * sin(p.x * 0.105 + p.z * 0.062 + t * 1.05) + 0.32 * sin(p.z * 0.131 - p.x * 0.083 + t * 1.22) + 0.18 * sin((p.x - p.z) * 0.27 + t * 1.9))
static func breaker(p: Vector3, f: Vector2) -> float:
	var q := (f.x + PACE * t) / PERIOD + 0.28 * sin(p.x * 0.013 - p.z * 0.009); var n := floorf(q); var x := (q - n - 0.5) * PERIOD
	var w := lerpf(3.6, 8.0, smoothstep(70.0, 160.0, f.x)) if x < 0 else 10.0
	return (0.85 + 1.9 * big) * smoothstep(250.0, 110.0, f.x) * smoothstep(8.0, 40.0, f.x) * f.y * (0.72 + 0.28 * sin(n * 2.4)) * (0.66 + 0.34 * sin(p.x * 0.019 + p.z * 0.023 + n * 1.7)) * exp(-(x / w) * (x / w))
static func slope(p: Vector3, e := 0.5) -> Vector3: return Vector3(height(p + Vector3(e, 0, 0)) - height(p - Vector3(e, 0, 0)), 0, height(p + Vector3(0, 0, e)) - height(p - Vector3(0, 0, e))) / (2 * e)
## Depth of water over the ground at p; 0 or less on dry land.
static func depth(p: Vector3) -> float: return height(p) - World.P.height(p.x, p.z) if kind > 0 else -999.0
## How deep p itself stands in water. On a bridge over a river that is nothing.
static func wade(p: Vector3) -> float: return minf(depth(p), height(p) - p.y) if kind > 0 else -999.0

func open(P: Place) -> void:
	for m in [plane, _far]: if m: m.queue_free()
	plane = null; _far = null
	if not P.sea: return
	plane = MeshInstance3D.new(); plane.mesh = _sheet(2.0 if Settings.v.shadows < 2 else 1.25, 60.0 if Settings.v.shadows < 2 else 72.0, 1250.0); add_child(plane)
	var q := PlaneMesh.new(); q.size = Vector2(30000, 30000); q.subdivide_width = 8; q.subdivide_depth = 8; _far = MeshInstance3D.new(); _far.mesh = q; _far.position.y = -0.5; add_child(_far)
	plane.material_override = Mats.get_mat("sea"); _far.material_override = Mats.get_mat("sea_far"); for m in [plane, _far]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## A sheet that is fine around the player and coarser towards the horizon.
static func _sheet(st: float, near: float, reach: float) -> ArrayMesh:
	var c: Array[float] = [0.0]; var d := st; while c[-1] < reach: c.append(c[-1] + d); if c[-1] > near: d *= 1.13
	var a: Array[float] = []; for i in range(c.size() - 1, 0, -1): a.append(-c[i])
	a.append_array(c); var n := a.size(); var v := PackedVector3Array(); v.resize(n * n); var ix := PackedInt32Array(); ix.resize((n - 1) * (n - 1) * 6); var k := 0
	for j in n: for i in n: v[j * n + i] = Vector3(a[i], 0, a[j])
	for j in n - 1: for i in n - 1: var o := j * n + i; ix[k] = o; ix[k + 1] = o + 1; ix[k + 2] = o + n + 1; ix[k + 3] = o; ix[k + 4] = o + n + 1; ix[k + 5] = o + n; k += 6
	var q := []; q.resize(Mesh.ARRAY_MAX); q[Mesh.ARRAY_VERTEX] = v; q[Mesh.ARRAY_NORMAL] = World._ups(v.size()); q[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q); m.custom_aabb = AABB(Vector3(-reach, -4, -reach), Vector3(2 * reach, 9, 2 * reach)); return m
func follow(p: Vector3, dt: float) -> void:
	if kind == 0: return
	t += dt; big = move_toward(big, 1.0 if want_big else 0.0, dt / 7.0); RenderingServer.global_shader_parameter_set("sea_t", t); RenderingServer.global_shader_parameter_set("sea_big", big)
	if not plane: return
	plane.position = Vector3(roundf(p.x / 5) * 5, 0, roundf(p.z / 5) * 5); _far.position = Vector3(plane.position.x, -0.5, plane.position.z)
	holes.clear(); var L := []
	for b in get_tree().get_nodes_in_group("boats"): var d: float = b.global_position.distance_squared_to(p); if d < 14000 and b.size.x > 0.7: L.append([d, b])
	L.sort_custom(func(x, y): return x[0] < y[0]); var h := PackedVector4Array(); var s := PackedVector2Array()
	for i in 6: h.append(Vector4(L[i][1].global_position.x, L[i][1].global_position.z, sin(L[i][1].rotation.y), cos(L[i][1].rotation.y)) if i < L.size() else Vector4(1e6, 1e6, 0, 1)); s.append(Vector2(L[i][1].size.x, L[i][1].size.z) / 2 if i < L.size() else Vector2.ONE)
	var m: ShaderMaterial = Mats.get_mat("sea"); m.set_shader_parameter("hull", h); m.set_shader_parameter("hull_s", s)
