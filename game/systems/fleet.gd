class_name Fleet
## Puts boats where the real water is: pulled up at the nearest beach or bank, moored offshore, and out working or carrying visitors.
const PAINT := [Color(1, 1, 1), Color(1.0, 0.90, 0.55), Color(0.70, 0.92, 1.0), Color(0.80, 1.0, 0.78), Color(1.0, 0.76, 0.72)]
static var _c: Array = []            # [position, metres from shore, depth, openness], nearest to the start first
static var _of := ""
static func water() -> Array:
	if _of == World.P.id: return _c
	_of = World.P.id; _c = []; if Sea.kind == 0: return _c
	var P := World.P; var st := 2 * P.R / (Sea.M - 1); var s: Array = P.head.spawn; var F := Sea._f; var hi := 230.0 if Sea.kind == 1 else 200.0
	for j in range(2, Sea.M - 2, 2):
		for i in range(2, Sea.M - 2, 2):
			var o := (j * Sea.M + i) * 2; var d := F[o]; if d < 1.5 or d > hi: continue
			var p := Vector3(-P.R + i * st, 0.0 if Sea.kind == 1 else F[o + 1], -P.R + j * st); var dp := p.y - P.height(p.x, p.z); if dp < 0.2: continue
			_c.append([p, d, dp, F[o + 1] if Sea.kind == 1 else 0.0, Vector2(p.x - s[0], p.z - s[2]).length()])
	_c.sort_custom(func(a, b): return a[4] < b[4]); return _c
## Nearest free water that suits: between lo and hi metres from the shore, at least dp and at most dx deep.
static func berth(lo: float, hi: float, dp: float, dx: float, used: Array, gap: float, open := 0.0, from := Vector3.INF, reach := 1e9) -> Vector3:
	var best := Vector3.INF; var bd := INF
	for q in water():
		if q[1] < lo or q[1] > hi or q[2] < dp or q[2] > dx or q[3] < open: continue
		var p: Vector3 = q[0]; if used.any(func(u): return Vector2(u.x - p.x, u.z - p.z).length() < gap): continue
		if lo < 20: var land: Vector3 = p - Sea.out(p) * (float(q[1]) + 5.0); if World.P.height(land.x, land.z) - p.y > 2.6: continue      # not below a cliff or a wall
		if from == Vector3.INF: return p if q[4] < reach else Vector3.INF
		var d := Vector2(from.x - p.x, from.z - p.z).length(); if d < bd and d < reach: bd = d; best = p
	return best
static func clear_line(a: Vector3, b: Vector3, m: float) -> bool:
	var n := int(a.distance_to(b) / 9.0) + 1
	for i in n + 1: if Sea.shore(a.lerp(b, float(i) / n)) < m: return false
	return true
static func route(r: RandomNumberGenerator, lo: float, hi: float, dp: float, room: float, seg := 260.0, via := Vector3.INF) -> PackedVector3Array:
	var L := water().filter(func(q): return q[1] >= lo and q[1] <= hi and q[2] >= dp and q[4] < maxf(1000.0, water()[0][4] + 700.0)); var o := PackedVector3Array(); if L.size() < 6: return o
	if via != Vector3.INF: return passage(L[0][0], via, room)
	o.append(L[r.randi() % mini(L.size(), 400)][0])
	for k in 3:
		for t in 60:
			var q: Vector3 = L[r.randi() % L.size()][0] ; var d := q.distance_to(o[-1]); if d < seg * 0.35 or d > seg * 1.7: continue
			if clear_line(o[-1], q, room): o.append(q); break
		if o.size() < k + 2: break
	if o.size() < 2: return PackedVector3Array()
	for k in range(o.size() - 2, 0, -1): o.append(o[k])
	return o
## The way by water from a to b, round the rocks, there and back.
static func passage(a: Vector3, b: Vector3, room: float) -> PackedVector3Array:
	var n := 160; var g := AStarGrid2D.new(); g.region = Rect2i(0, 0, n, n); g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; g.update(); var R := World.P.R; var c := 2 * R / (n - 1)
	for j in n: for i in n: if Sea.shore(Vector3(-R + i * c, 0, -R + j * c)) < room: g.set_point_solid(Vector2i(i, j))
	var f := func(p: Vector3) -> Vector2i: return Vector2i(clampi(roundi((p.x + R) / c), 0, n - 1), clampi(roundi((p.z + R) / c), 0, n - 1))
	var w := g.get_id_path(f.call(a), f.call(b), true); var o := PackedVector3Array(); if w.size() < 3: return o
	var raw := PackedVector3Array(); for q in w: raw.append(Vector3(-R + q.x * c, 0, -R + q.y * c))
	o.append(raw[0]); var i := 0
	while i < raw.size() - 1:
		var k := raw.size() - 1; while k > i + 1 and not clear_line(raw[i], raw[k], room * 0.8): k -= 1
		o.append(raw[k]); i = k
	for k in range(o.size() - 2, 0, -1): o.append(o[k])
	return o
static func place(main: Node) -> Array[Boat]:
	var out: Array[Boat] = []; if water().is_empty(): return out
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash(P.id); var used: Array = []; var sea := Sea.kind == 1; var kerala: bool = P.head.state == "Kerala"
	var put := func(k: String, p: Vector3, yaw: float) -> Boat: used.append(p); var b := Boat.launch(k, Transform3D(Basis(Vector3.UP, yaw), p), PAINT[r.randi() % PAINT.size()] if k in ["boat", "jetski", "surf"] else Color.WHITE); b.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(b); out.append(b); return b
	var face := func(p: Vector3) -> float: var o := Sea.out(p); return atan2(o.x, o.z)
	var deep: float = 0.0; for q in _c: deep = maxf(deep, q[1])
	if sea: for i in 3: var p := berth(2.5, 10, 0.2, 0.9, used, 5.0, 0.3); if p != Vector3.INF: put.call("surf", p, face.call(p) + r.randf_range(-0.5, 0.5))
	for i in (7 if sea else 4): var p := berth(4, 15, 0.45, 1.6, used, 9.0); if p != Vector3.INF: put.call("boat", p, face.call(p) + (PI if r.randf() < 0.6 else 0.0) + r.randf_range(-0.25, 0.25))
	if sea or deep > 100: for i in 2: var p := berth(6, 22, 0.6, 2.4, used, 8.0); if p != Vector3.INF: put.call("jetski", p, face.call(p))
	if sea or deep > 60: var p := berth(18, 60, 1.5, 9.0, used, 16.0); if p != Vector3.INF: put.call("ferry", p, face.call(p) + PI / 2)
	if kerala: for i in 2: var p := berth(15, 70, 1.1, 9.0, used, 24.0, 0.0); if p != Vector3.INF: put.call("houseboat", p, face.call(p) + PI / 2)
	# out on the water
	var crewed := func(k: String, rt: PackedVector3Array, seats: Array) -> void:
		if rt.size() < 2: return
		var far := func(p: Vector3) -> float: return used.reduce(func(m, u): return minf(m, u.distance_to(p)), 1e9)
		for i in rt.size(): if far.call(rt[0]) < 12.0: rt.append(rt[0]); rt.remove_at(0)      # do not set out on top of another boat
		if far.call(rt[0]) < 4.0: return
		var b: Boat = put.call(k, rt[0], atan2(rt[1].x - rt[0].x, rt[1].z - rt[0].z)); b.route = rt; b._to = 1; b.crew(seats, r.randi() % 9999)
	for i in (3 if sea else (2 if deep > 25 else 0)): crewed.call("boat", route(r, 95 if sea else deep * 0.35, 230, 1.4, 45.0 if sea else 9.0, 260.0 if sea else deep * 2.0), [[Vector3(0.28, -0.23, -2.62), 0.0, 1.0], [Vector3(-0.3, -0.25, 0.62), 2.6 + r.randf(), 1.0], [Vector3(0.0, 0.22, 2.0), r.randf_range(-1, 1), 0.0]].slice(0, 2 + r.randi() % 2))
	if sea or deep > 90:
		var via := Vector3.INF; for l in P.head.landmarks: if l.type in ["vivekananda", "valluvar"]: via = berth(48, 95, 1.6, 9, [], 1.0, 0.0, Vector3(l.p[0], 0, l.p[2]), 300.0); break
		var seats := [[Vector3(0, 0.55, 4.05), 0.0, 0.0]]; for k in 8: seats.append([Vector3([-1.6, -0.8, 0.8, 1.6][r.randi() % 4], 0.20, 3.0 - 1.05 * (k + r.randi() % 2) + 0.02), 0.0, 1.0])
		crewed.call("ferry", route(r, 60 if via != Vector3.INF else (110.0 if sea else deep * 0.4), 230, 1.8, 26.0, 420.0, via), seats)
	if kerala and deep > 30: for i in 2: crewed.call("houseboat", route(r, 35 if deep > 50 else deep * 0.5, 230, 1.3, 18.0, 300.0), [[Vector3(0, 0.36, 6.95), 0.0, 1.0], [Vector3(1.1, 0.22, 4.2), -1.57, 1.0], [Vector3(-1.1, 0.22, 4.9), 1.57, 1.0]])
	return out
