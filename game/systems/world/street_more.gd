class_name StreetMore
## More of an Indian street, built together with the houses and seeded by the street: cloth banners and washing over the road, rolls of cable on the poles,
## black and yellow blocks where a road divides, arrows before crossings, a painted gate over the lane that leads to a temple. No node of its own: everything goes into the block's own meshes.
const GATE := [Color(0.14, 0.38, 0.27), Color(0.72, 0.36, 0.44), Color(0.18, 0.33, 0.54), Color(0.80, 0.62, 0.22)]
const CLOTH := [Color(0.80, 0.16, 0.12), Color(0.95, 0.76, 0.12), Color(0.12, 0.36, 0.60), Color(0.90, 0.88, 0.82), Color(0.62, 0.14, 0.42), Color(0.14, 0.46, 0.30)]
static func dress(b: ChunkBuilder, e: int, L: float, w: float, cls: int, paved: bool, city: bool) -> void:
	if b.P.ebridge(e) or L < 14.0 or cls < 1: return
	var r := RandomNumberGenerator.new(); r.seed = hash(b.P.id) + e * 977
	if cls <= 4 and paved: _arrows(b, e, L, w); if w >= 9.0 and not b.P.eoneway(e): _blocks(b, e, L)
	if cls >= 3 and cls <= 5 and L > 40.0 and w <= 9.0 and r.randf() < 0.13: _banner(b, e, L * r.randf_range(0.35, 0.65), w, r)
	if cls >= 5 and cls <= 7 and w <= 5.2 and city and r.randf() < 0.30: _washing(b, e, L, w, r)
	if cls >= 4 and cls <= 7 and w <= 6.5: _gate(b, e, L, w)
static func _at(b: ChunkBuilder, e: int, s: float) -> Array: var a := b.P.along(e, s); var t: Vector3 = (a[1] * Vector3(1, 0, 1)).normalized(); return [a[0] - b.O, t, t.cross(Vector3.UP).normalized()]
## Whether something standing beside the road has room there: no house, no other road.
static func _room(b: ChunkBuilder, q: Vector3) -> bool: return b._in(q) and b._free(q.x, q.z) and not b.P.on_road(b.O + q, 0.1)
static func _tri(b: ChunkBuilder, p: Array, c: Color) -> void: b.detail.quad("lines", p[0], p[1], p[2], p[2], c)
static func _arrows(b: ChunkBuilder, e: int, L: float, w: float) -> void:
	if L < 45.0 or w < 6.5: return
	var both := not b.P.eoneway(e)
	for end in ([0, 1] if both else [1]):
		if b.P.nodes[b.P.enode(e, end)].size() < 3: continue
		var a := _at(b, e, L - 17.0 if end == 1 else 17.0); if not b._in(a[0]): continue
		var t: Vector3 = a[1] * (1.0 if end == 1 else -1.0); var n: Vector3 = Vector3.UP.cross(t).normalized(); var o: Vector3 = a[0] + n * (w * 0.25 if both else 0.0); var c := Color(0.80, 0.79, 0.74)
		var f := func(x: float, z: float) -> Vector3: var p: Vector3 = o + n * x + t * z; p.y = b.H(p.x, p.z) + 0.064; return p
		b.detail.xf = Transform3D(); b.detail.quad("lines", f.call(0.09, -1.5), f.call(-0.09, -1.5), f.call(-0.09, 0.6), f.call(0.09, 0.6), c); _tri(b, [f.call(0.34, 0.6), f.call(-0.34, 0.6), f.call(0.0, 1.6)], c)
static func _blocks(b: ChunkBuilder, e: int, L: float) -> void:      # the divider begins with black and yellow stones
	for end in 2:
		if b.P.nodes[b.P.enode(e, end)].size() < 3 or L < 60.0: continue
		for i in 7:
			var a := _at(b, e, 13.0 + i * 1.35 if end == 0 else L - 13.0 - i * 1.35); var p: Vector3 = a[0]; if not b._in(p) or b.P.on_road(b.O + p, 0.2, e): continue
			p.y = b.H(p.x, p.z) + 0.06; b.base.xf = Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), p); b.base.box("paint", Vector3(0, 0.22, 0), Vector3(0.30, 0.44, 1.2), Color(0.95, 0.72, 0.03) if i % 2 else Color(0.04, 0.04, 0.045), "fblrt"); b.solid(Vector3(0, 0.25, 0), Vector3(0.3, 0.5, 1.2))
	b.base.xf = Transform3D()
static func _banner(b: ChunkBuilder, e: int, s: float, w: float, r: RandomNumberGenerator) -> void:
	var a := _at(b, e, s); var n: Vector3 = a[2]; var P0: Vector3 = a[0] + n * (w / 2 + 0.7); var P1: Vector3 = a[0] - n * (w / 2 + 0.7); if not b._in(a[0]) or not _room(b, P0) or not _room(b, P1): return
	P0.y = b.H(P0.x, P0.z); P1.y = b.H(P1.x, P1.z); var y := maxf(P0.y, P1.y); var c: Color = [Color(0.96, 0.78, 0.08), Color(0.94, 0.92, 0.86), Color(0.96, 0.78, 0.08)][r.randi() % 3]
	for p in [P0, P1]: b.base.lathe("metal", p, [Vector2(0.05, 0), Vector2(0.04, y - p.y + 6.6), Vector2(0, y - p.y + 6.62)], 8, Color(0.42, 0.44, 0.46)); b.solids.append([Transform3D(Basis(), p + Vector3.UP * 1.5), Vector3(0.14, 3, 0.14)])
	var g := r.randi() % 16; var uv := Rect2((g % 2) * 0.5, (g / 2) * 0.09375, 0.5, 0.09375); var N := 8; b.detail.xf = Transform3D()
	for sd in 2:
		var A := P0 if sd == 0 else P1; var B := P1 if sd == 0 else P0; var off := (a[1] as Vector3) * (0.012 if sd == 0 else -0.012)
		for i in N:
			var u := float(i) / N; var v := float(i + 1) / N; var f := func(k: float, h: float) -> Vector3: var p: Vector3 = A.lerp(B, k); p.y = y + 6.45 - 1.4 * k * (1.0 - k) - h + sin(k * 21.0) * 0.03; return p + off + (a[1] as Vector3) * sin(k * 9.0) * 0.06
			b.detail.quad("cloth", f.call(u, 1.15), f.call(v, 1.15), f.call(v, 0.0), f.call(u, 0.0), c)
			if i >= 1 and i < N - 1: b.detail.quad("signs", f.call(u, 0.98) + off, f.call(v, 0.98) + off, f.call(v, 0.17) + off, f.call(u, 0.17) + off, Color.WHITE, Color(0, 0, 0, 0), Rect2(uv.position.x + uv.size.x * (i - 1) / (N - 2), uv.position.y, uv.size.x / (N - 2), uv.size.y))
## Clothes on a line over a narrow lane, high enough to ride below.
static func _washing(b: ChunkBuilder, e: int, L: float, w: float, r: RandomNumberGenerator) -> void:
	for k in clampi(int(L / 26.0), 1, 4):
		var a := _at(b, e, r.randf_range(6.0, L - 6.0)); if not b._in(a[0]): continue
		var n: Vector3 = a[2]; var ends := []; for sd in [1.0, -1.0]: for q in 8: var p: Vector3 = a[0] + n * sd * (w / 2 + 0.3 + q * 0.4); if not b._free(p.x, p.z): ends.append(p - n * sd * 0.3); break
		if ends.size() < 2: continue      # a line needs a wall on both sides
		var g := b.H(a[0].x, a[0].z); var A: Vector3 = ends[0]; var B: Vector3 = ends[1]; A.y = g + r.randf_range(3.3, 4.3); B.y = A.y + r.randf_range(-0.2, 0.2); var D := A.distance_to(B); var f := func(u: float) -> Vector3: return A.lerp(B, u) - Vector3.UP * 0.9 * u * (1.0 - u)
		b.detail.xf = Transform3D(); for i in 5: b.detail.quad("wire", f.call(i / 5.0), f.call((i + 1) / 5.0), f.call((i + 1) / 5.0) + Vector3.UP * 0.02, f.call(i / 5.0) + Vector3.UP * 0.02, Color(0.75, 0.72, 0.62))
		var x := 0.5
		while x < D - 0.9:
			var ww := r.randf_range(0.45, 1.1); var h := r.randf_range(0.6, 1.15); var c: Color = CLOTH[r.randi() % CLOTH.size()].darkened(r.randf() * 0.2); var p0: Vector3 = f.call(x / D); var p1: Vector3 = f.call(minf(1.0, (x + ww) / D)); var sw := (a[1] as Vector3) * r.randf_range(-0.12, 0.12)
			b.detail.quad("cloth", p0 - Vector3.UP * h + sw, p1 - Vector3.UP * h + sw, p1, p0, c); b.detail.quad("cloth", p1 - Vector3.UP * h + sw, p0 - Vector3.UP * h + sw, p0, p1, c.darkened(0.12)); x += ww + r.randf_range(0.08, 0.5)
## The gate of a temple street: two carved pillars in green, pink and blue, a guardian on each, and an arch with a seated figure between two lions.
static func _gate(b: ChunkBuilder, e: int, L: float, w: float) -> void:
	if L < 22.0: return
	for at: Vector3 in temples(b.P):
		var m: Vector3 = b.P.along(e, L * 0.5)[0]; if Vector2(m.x - at.x, m.z - at.z).length() > 75.0: continue
		if _first(b.P, at) != e: continue
		var a := _at(b, e, minf(9.0, L * 0.4)); var n: Vector3 = a[2]; if not b._in(a[0]): return
		var h := w / 2 + 0.75; if not _room(b, a[0] + n * h) or not _room(b, a[0] - n * h): return
		var o: Vector3 = a[0]; o.y = b.H(o.x, o.z); b.base.xf = Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), o); var B := b.base
		for sd in [-1.0, 1.0]:
			B.box("plaster", Vector3(sd * h, 0.35, 0), Vector3(1.0, 0.9, 1.0), GATE[2], "fblrt"); for i in 5: B.lathe("plaster", Vector3(sd * h, 0.8 + i * 0.72, 0), [Vector2(0.30, 0), Vector2(0.36, 0.08), Vector2(0.27, 0.18), Vector2(0.27, 0.58), Vector2(0.35, 0.68), Vector2(0.30, 0.72)], 10, GATE[i % 4])
			B.box("plaster", Vector3(sd * h, 4.5, 0), Vector3(1.0, 0.22, 1.0), GATE[3], "fblrtd"); _guard(B, Vector3(sd * h, 4.61, 0), 0.75, GATE[1]); b.solid(Vector3(sd * h, 2.2, 0), Vector3(0.95, 4.4, 0.95))
		B.box("plaster", Vector3(0, 5.05, 0), Vector3(h * 2 - 0.9, 0.34, 0.6), GATE[1], "fblrtd"); B.box("plaster", Vector3(0, 5.32, 0), Vector3(h * 2 - 1.1, 0.2, 0.7), GATE[3], "fblrtd"); var k := int((h * 2 - 1.2) / 0.42)
		for i in k: B.lathe("plaster", Vector3((i + 0.5 - k / 2.0) * 0.42, 4.78, 0.32), [Vector2(0.0, 0), Vector2(0.12, 0.08), Vector2(0.0, 0.22)], 6, GATE[i % 4])
		var x0 := B.xf; for i in 26: var t := (i + 0.5) / 26.0 * PI; B.xf = x0 * Transform3D(Basis(Vector3.BACK, t), Vector3(cos(t) * 1.0, 5.42 + sin(t) * 1.5, -0.10)); B.box("plaster", Vector3.ZERO, Vector3(0.16, 0.19, 0.22), GATE[0], "fblrtd"); B.box("plaster", Vector3(0.12, 0, 0), Vector3(0.09, 0.19, 0.16), GATE[3], "fblrtd"); if i % 2 == 0: B.lathe("gloss", Vector3(0.18, -0.06, 0), [Vector2(0.0, 0), Vector2(0.07, 0.06), Vector2(0.0, 0.14)], 6, GATE[1])
		B.xf = x0
		_guard(B, Vector3(0, 5.42, 0.05), 0.95, Color(0.78, 0.08, 0.10), 6)
		for sd in [-1.0, 1.0]:      # the lions, golden
			var c := Vector3(sd * 1.6, 5.42, 0); var gold := Color(0.92, 0.66, 0.12); if h < 2.6: c.x = sd * (h - 1.1)
			B.box("gloss", c + Vector3(0, 0.38, 0), Vector3(0.62, 0.30, 0.26), gold, "fblrtd"); for q in [[-0.22, 0.08], [0.22, 0.08], [-0.22, -0.08], [0.22, -0.08]]: B.box("gloss", c + Vector3(q[0], 0.13, q[1]), Vector3(0.09, 0.26, 0.09), gold.darkened(0.1), "fblr")
			B.lathe("gloss", c + Vector3(-sd * 0.36, 0.42, 0), [Vector2(0, 0), Vector2(0.20, 0.10), Vector2(0.22, 0.24), Vector2(0.12, 0.40), Vector2(0, 0.44)], 10, gold.darkened(0.18)); B.lathe("gloss", c + Vector3(-sd * 0.47, 0.50, 0), [Vector2(0, 0), Vector2(0.12, 0.08), Vector2(0.11, 0.20), Vector2(0, 0.26)], 8, gold)
		B.xf = Transform3D(); return
static func temples(P: Place) -> Array: return P.head.get("pois", []).filter(func(q): return q[3] == "temple" or ["temple", "kovil", "koil", "mandir", "devasthanam"].any(func(t): return String(q[2]).to_lower().contains(t))).map(func(q): return Vector3(q[0], 0, q[1]))
static var _way := {}
static var _mx := Mutex.new()      # several blocks are built at the same time
## The one street that gets the gate of this temple: the nearest narrow one.
static func _first(P: Place, at: Vector3) -> int:
	var k := "%s%d%d" % [P.id, int(at.x), int(at.z)]; _mx.lock(); var had: int = _way.get(k, -2); _mx.unlock(); if had != -2: return had
	var c := Vector2i(floori(at.x / 50), floori(at.z / 50)); var best := -1; var bd := 75.0; for x in range(-2, 3): for z in range(-2, 3): for e: int in P.grid.get(c + Vector2i(x, z), []):
		if P.ecls(e) < 4 or P.ecls(e) > 7 or P.ewidth(e) > 6.5 or P.elen[e] < 22.0 or P.ebridge(e): continue
		var m: Vector3 = P.along(e, P.elen[e] * 0.5)[0]; var d := Vector2(m.x - at.x, m.z - at.z).length(); if d < bd or d == bd and e < best: bd = d; best = e
	_mx.lock(); _way[k] = best; _mx.unlock(); return best
## A small seated or standing figure with joined hands; `arms` more of them for the one in the middle.
static func _guard(B: MeshBuilder, o: Vector3, s: float, c: Color, arms := 0) -> void:
	var skin := Color(0.82, 0.60, 0.42); B.lathe("plaster", o, [Vector2(0.30 * s, 0), Vector2(0.36 * s, 0.10 * s), Vector2(0.22 * s, 0.34 * s), Vector2(0.16 * s, 0.44 * s), Vector2(0.21 * s, 0.68 * s), Vector2(0.07 * s, 0.80 * s)], 12, c); B.lathe("plaster", o + Vector3.UP * 0.78 * s, [Vector2(0, 0), Vector2(0.11 * s, 0.07 * s), Vector2(0.11 * s, 0.17 * s), Vector2(0, 0.25 * s)], 10, skin)
	B.lathe("gloss", o + Vector3.UP * 0.98 * s, [Vector2(0.13 * s, 0), Vector2(0.11 * s, 0.10 * s), Vector2(0.05 * s, 0.24 * s), Vector2(0, 0.32 * s)], 10, Color(0.95, 0.74, 0.14)); B.box("plaster", o + Vector3(0, 0.58 * s, 0.22 * s), Vector3(0.08, 0.16, 0.07) * s, skin, "fblrtd")
	for sd in [-1.0, 1.0]: B.box("plaster", o + Vector3(sd * 0.13 * s, 0.53 * s, 0.13 * s), Vector3(0.09, 0.09, 0.24) * s, skin, "fblrtd")
	for i in arms: var t := (i + 0.5) / arms * PI; var d := Vector3(cos(t), sin(t) * 0.9, 0); var x := B.xf; B.xf = x * Transform3D(Basis(Vector3.BACK, t - PI / 2), o + Vector3(0, 0.60 * s, -0.05)); B.box("plaster", Vector3(0, 0.30 * s, 0), Vector3(0.07, 0.44, 0.07) * s, skin, "fblrt"); B.box("gloss", Vector3(0, 0.56 * s, 0), Vector3(0.10, 0.10, 0.05) * s, Color(0.95, 0.74, 0.14), "fblrt"); B.xf = x
