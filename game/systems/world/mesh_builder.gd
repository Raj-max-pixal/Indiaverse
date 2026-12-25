class_name MeshBuilder
## Collects quads per material into arrays. Pure data, so it is safe on worker threads.
class Surf:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var t := PackedFloat32Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var i := PackedInt32Array()
const SCALE := {"asphalt": 0.16, "paving": 0.4, "plaster": 0.16, "concrete": 0.2, "rooftile": 0.3, "ground": 0.14, "sand": 0.12, "brick": 0.45, "shutter": 0.4, "carving": 0.26, "bark": 0.5, "ballast": 0.55, "tile": 0.8, "wood": 0.6, "linen": 1.6, "wallpaint": 0.35, "hide": 1.0, "marble": 0.07, "sandstone": 0.2, "templestone": 0.55, "templecarve": 0.9}
var surfs := {}
var xf := Transform3D()
func surf(m: String) -> Surf:
	if not surfs.has(m): surfs[m] = Surf.new()
	return surfs[m]
## a,b,c,d counter-clockwise seen from outside; a is bottom-left
func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col := Color.WHITE, low := Color(0, 0, 0, 0), uv := Rect2()) -> void:
	var s := surf(m); a = xf * a; b = xf * b; c = xf * c; d = xf * d; var e := b - a; var f := d - a; var n := e.cross(f).normalized(); var tg := e.normalized(); var k := s.v.size()
	s.v.append_array([a, b, c, d]); s.n.append_array([n, n, n, n])
	for q in 4: s.t.append_array([tg.x, tg.y, tg.z, 1.0])
	if uv.size != Vector2.ZERO: s.u.append_array([Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position])
	else:
		var z: float = SCALE.get(m, 0.0)
		if z == 0.0: s.u.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		else: var o := Vector2(a.dot(tg), -a.y if absf(n.y) < 0.7 else -a.dot(f.normalized())) * z; var w := (c - d).length() * z; var h := f.length() * z; s.u.append_array([o, o + Vector2(e.length() * z, 0), o + Vector2(w, -h), o + Vector2(0, -h)])
	var l := low if low.a > 0 else col; s.c.append_array([l, l, col, col]); s.i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
## faces: string of f(+z) b(-z) l(-x) r(+x) t d
func box(m: String, c: Vector3, s: Vector3, col := Color.WHITE, faces := "fblrt", ao := false) -> void:
	var h := s / 2; var x0 := c.x - h.x; var x1 := c.x + h.x; var y0 := c.y - h.y; var y1 := c.y + h.y; var z0 := c.z - h.z; var z1 := c.z + h.z; var low := col.darkened(0.35) if ao else Color(0, 0, 0, 0); low.a = col.a if ao else 0.0
	if "f" in faces: quad(m, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), col, low)
	if "b" in faces: quad(m, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), col, low)
	if "l" in faces: quad(m, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), col, low)
	if "r" in faces: quad(m, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), col, low)
	if "t" in faces: quad(m, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), col)
	if "d" in faces: quad(m, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), col)
## tapered box (temple tiers)
func taper(m: String, y0: float, y1: float, w0: float, d0: float, w1: float, d1: float, col: Color, low := Color(0, 0, 0, 0)) -> void:
	var p := func(w, d, y) -> Array: return [Vector3(-w / 2, y, d / 2), Vector3(w / 2, y, d / 2), Vector3(w / 2, y, -d / 2), Vector3(-w / 2, y, -d / 2)]
	var a: Array = p.call(w0, d0, y0); var b: Array = p.call(w1, d1, y1)
	for i in 4: quad(m, a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i], col, low)
	quad(m, b[0], b[1], b[2], b[3], col)
## surface of revolution; prof = [Vector2(radius, y)...] bottom to top, smooth shaded
func lathe(m: String, c: Vector3, prof: Array, seg: int, col: Color, col2 := Color(0, 0, 0, 0), band := 0) -> void:
	var s := surf(m); var z: float = SCALE.get(m, 1.0); var y := 0.0
	for r in prof.size():
		var p: Vector2 = prof[r]; var q: Vector2 = prof[mini(r + 1, prof.size() - 1)] - prof[maxi(r - 1, 0)]; if r > 0: y += (prof[r] - prof[r - 1]).length()
		for i in seg + 1:
			var a := TAU * i / seg; var o := Vector3(cos(a), 0, sin(a)); s.v.append(xf * (c + o * p.x + Vector3.UP * p.y)); s.n.append((xf.basis * (o * q.y - Vector3.UP * q.x)).normalized()); var tg := xf.basis * Vector3(-sin(a), 0, cos(a)); s.t.append_array([tg.x, tg.y, tg.z, 1.0]); s.u.append(Vector2(float(i) / seg * maxf(1.0, roundf(TAU * p.x * z)), -y * z)); s.c.append(col2 if band > 0 and (r / band) % 2 == 1 else col)
	var k := s.v.size() - prof.size() * (seg + 1)
	for r in prof.size() - 1:
		for i in seg: var a := k + r * (seg + 1) + i; var b := a + seg + 1; s.i.append_array([a, a + 1, b, a + 1, b + 1, b])
## flat card with a chosen normal (foliage)
func card(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uv := Rect2(0, 0, 1, 1)) -> void:
	quad(m, a, b, c, d, col, Color(0, 0, 0, 0), uv); var s := surf(m); var k := s.n.size(); for q in 4: s.n[k - 4 + q] = (xf.basis * n).normalized()
func commit(mesh := ArrayMesh.new()) -> ArrayMesh:
	for m in surfs:
		var s: Surf = surfs[m]; if s.i.is_empty(): continue
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = s.v; a[Mesh.ARRAY_NORMAL] = s.n; a[Mesh.ARRAY_TANGENT] = s.t; a[Mesh.ARRAY_TEX_UV] = s.u; a[Mesh.ARRAY_COLOR] = s.c; a[Mesh.ARRAY_INDEX] = s.i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh.surface_set_material(mesh.get_surface_count() - 1, Mats.get_mat(m))
	return mesh
