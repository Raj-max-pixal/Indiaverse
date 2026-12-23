class_name BusStand extends Node3D
## Buses standing in marked bays at every real bus stand of the place. The stands are where the map has them;
## the bays are laid on the nearest free, level ground beside them, never over a street or a building.
const BAY := 3.9
const DEEP := 12.0
const ROOF := 3.4
var main: Node
var P: Place
var near := {}                 # facility number -> its buses that nobody has taken
var _t := 0.0

## Finds the bays. f["bays"] = [n, x, y, z, yaw]: n bays, centre of the yard, buses look along yaw.
static func plan(p: Place) -> void:
	var done: Array[PackedVector2Array] = []
	for f in p.head.get("facilities", []):
		if f.t != "bus": continue
		var c := Vector2(f.p[0], f.p[2]); var polys: Array[PackedVector2Array] = []; var segs := []; var k0 := p.chunk_of(Vector3(c.x - 170, 0, c.y - 170)); var k1 := p.chunk_of(Vector3(c.x + 170, 0, c.y + 170))
		for x in range(k0.x, k1.x + 1):
			for z in range(k0.y, k1.y + 1):
				if not p.has_chunk(Vector2i(x, z)): continue
				var s := p.span("bld", Vector2i(x, z))
				for q in range(s.x, s.x + s.y):
					var v := p.bv.slice(p.bi[q * 6], p.bi[q * 6] + p.bi[q * 6 + 1]); if v.size() > 2 and v[0].distance_to(c) < 190: polys.append(v)
		var seen := {}
		for x in range(floori((c.x - 170) / 50), floori((c.x + 170) / 50) + 1):
			for z in range(floori((c.y - 170) / 50), floori((c.y + 170) / 50) + 1):
				for e in p.grid.get(Vector2i(x, z), []):
					if seen.has(e): continue
					seen[e] = true; var o: int = p.ei[e * 8 + 2]
					for i in range(o, o + p.ei[e * 8 + 3] - 1): segs.append([Vector2(p.ep[i].x, p.ep[i].z), Vector2(p.ep[i + 1].x, p.ep[i + 1].z), p.ewidth(e) / 2 + (0.6 if p.ecls(e) <= 8 else 0.3), p.ecls(e)])
		var best := []; var bs := INF
		for ring in range(0, 27):
			var r := ring * 5.0; if r - 30.0 > bs: break
			for a in (1 if ring == 0 else 18):
				var m := c + Vector2.from_angle(a * TAU / 18 + ring * 0.13) * r; var way := INF; var to := Vector2.ZERO
				for s in segs:
					if s[3] > 6: continue
					var q := Geometry2D.get_closest_point_to_segment(m, s[0], s[1]); var d := q.distance_to(m); if d < way: way = d; to = q
				if way > 45.0 or way < 7.0: continue
				var yaw := atan2(to.x - m.x, to.y - m.y)
				for turn in [0.0, PI / 2, -PI / 2]:
					for n in [6, 4, 3, 2]:
						var score: float = r + way * 0.5 + (6 - n) * 9.0 + (0.0 if turn == 0.0 else 12.0); if score >= bs: continue
						if _free(p, m, yaw + turn, n, polys, segs, done, to): bs = score; best = [n, m.x, 0.0, m.y, yaw + turn]; break
		if best.is_empty(): continue
		best[2] = p.height(best[1], best[3]); f["bays"] = best; var box := _box(Vector2(best[1], best[3]), best[4], best[0], 0.0); done.append(box)
		var wide := _box(Vector2(best[1], best[3]), best[4], best[0], 2.0)
		for i in range(0, p.trees.size(), 5): if absf(p.trees[i] - best[1]) < 22 and absf(p.trees[i + 2] - best[3]) < 22 and Geometry2D.is_point_in_polygon(Vector2(p.trees[i], p.trees[i + 2]), wide): p.trees[i + 4] = 0.0
		for x in range(floori((best[1] - 20 + p.R) / p.G), ceili((best[1] + 20 + p.R) / p.G)):
			for z in range(floori((best[3] - 20 + p.R) / p.G), ceili((best[3] + 20 + p.R) / p.G)):
				if x >= 0 and z >= 0 and x < p.N and z < p.N and Geometry2D.is_point_in_polygon(Vector2(x * p.G - p.R, z * p.G - p.R), wide): p.hard[z * p.N + x] = 16
static func _box(m: Vector2, yaw: float, n: int, grow: float) -> PackedVector2Array:
	var f := Vector2(sin(yaw), cos(yaw)); var s := Vector2(f.y, -f.x); var w := n * BAY / 2 + grow; var d := (DEEP + ROOF) / 2 + grow
	return PackedVector2Array([m - s * w - f * d, m + s * w - f * d, m + s * w + f * d, m - s * w + f * d])
static func _free(p: Place, m: Vector2, yaw: float, n: int, polys: Array, segs: Array, done: Array, to: Vector2) -> bool:
	var b := _box(m, yaw, n, 0.5); var lo := INF; var hi := -INF; var reach := 14.0 + n * BAY / 2
	for v in b: if absf(v.x) > p.R - 12 or absf(v.y) > p.R - 12: return false
	for u in 4:
		for w in 4:
			var q := b[0].lerp(b[1], u / 3.0).lerp(b[3].lerp(b[2], u / 3.0), w / 3.0); var y := p.height(q.x, q.y); lo = minf(lo, y); hi = maxf(hi, y); if hi - lo > 1.0 or p.land_at(q.x, q.y) in [3, 8] or p.land_at(q.x, q.y) & 16 or p.sea and y < 0.5: return false
	for s in segs:
		if Geometry2D.get_closest_point_to_segment(m, s[0], s[1]).distance_to(m) > reach + s[2]: continue
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([s[0], s[1]]), _box(m, yaw, n, s[2])).is_empty(): return false
	var out := PackedVector2Array([m, to])
	for g in polys:
		if g[0].distance_to(m) > 90: continue
		if not Geometry2D.intersect_polygons(g, b).is_empty() or not Geometry2D.intersect_polyline_with_polygon(out, g).is_empty(): return false
	for g in done: if not Geometry2D.intersect_polygons(g, b).is_empty(): return false
	return true

## Tar, white lines, a roof along the back with benches, and a number and a town over every bay.
static func draw(h: Hubs, f: Dictionary, towns: Array) -> void:
	var P := h.P; var q: Array = f.bays; var n: int = q[0]; var o := Vector3(q[1], q[2], q[3]); var bs := Basis(Vector3.UP, q[4]); var g := MeshBuilder.new(); var W := n * BAY; var L := DEEP + ROOF
	var G := func(x: float, z: float, up: float) -> Vector3: var v: Vector3 = bs * Vector3(x, 0, z); v.y = P.height(o.x + v.x, o.z + v.z) - o.y + up; return bs.inverse() * v
	var nx := ceili(W / 1.95); var nz := 8
	for i in nx:
		for j in nz:
			var x0 := -W / 2 + W * i / nx; var x1 := -W / 2 + W * (i + 1) / nx; var z0 := -L / 2 + L * j / nz; var z1 := -L / 2 + L * (j + 1) / nz
			g.quad("asphalt", G.call(x0, z1, 0.05), G.call(x1, z1, 0.05), G.call(x1, z0, 0.05), G.call(x0, z0, 0.05), Color(0.62, 0.62, 0.62))
	for i in n + 1:
		var x := -W / 2 + BAY * i
		for j in 4: var z0 := -L / 2 + ROOF + 0.6 + j * 2.7; g.quad("paint", G.call(x - 0.06, z0 + 2.7, 0.075), G.call(x + 0.06, z0 + 2.7, 0.075), G.call(x + 0.06, z0, 0.075), G.call(x - 0.06, z0, 0.075), Color(0.86, 0.86, 0.82))
	var zc := -L / 2 + ROOF / 2; var top: float = (G.call(0.0, zc, 0.0) as Vector3).y
	for x in [-W / 2, W / 2]: top = maxf(top, (G.call(x, zc, 0.0) as Vector3).y)
	g.box("concrete", Vector3(0, top - 0.32, zc), Vector3(W, 1.0, ROOF), Color(0.78, 0.76, 0.72), "fblrt"); h._solid(o + bs * Vector3(0, top - 0.32, zc), Vector3(W, 1.0, ROOF), bs); var y := top + 0.18
	g.box("paint", Vector3(0, y + 4.3, zc + 0.3), Vector3(W + 0.8, 0.14, ROOF + 1.4), Color(0.88, 0.87, 0.83), "fblrtd"); g.box("paint", Vector3(0, y + 4.2, zc + ROOF / 2 + 1.0), Vector3(W + 0.84, 0.62, 0.06), Color(0.10, 0.22, 0.44), "fblrtd")
	for i in n + 1: var x := clampf(-W / 2 + BAY * i, -W / 2 + 0.2, W / 2 - 0.2); g.lathe("paint", Vector3(x, y - 0.1, zc - 0.7), [Vector2(0.09, 0), Vector2(0.09, 4.4)], 10, Color(0.45, 0.47, 0.50)); h._solid(o + bs * Vector3(x, y + 2, zc - 0.7), Vector3(0.2, 4, 0.2), bs)
	for i in n:
		var x := -W / 2 + BAY * (i + 0.5); g.box("metal", Vector3(x, y + 0.46, zc - 0.9), Vector3(2.4, 0.06, 0.45), Color(0.62, 0.65, 0.68), "fblrtd"); g.box("metal", Vector3(x, y + 0.80, zc - 1.14), Vector3(2.4, 0.42, 0.05), Color(0.62, 0.65, 0.68), "fblrtd")
		for s in [-1.0, 1.0]: g.box("metal", Vector3(x + s, y + 0.22, zc - 0.9), Vector3(0.06, 0.44, 0.4), Color(0.2, 0.2, 0.22), "fblr")
		var t := h._text("%d  %s" % [i + 1, towns[i % towns.size()]], BAY - 0.5, 0.36, Color(1, 0.96, 0.82)); t.transform = Transform3D(bs, o + bs * Vector3(x, y + 4.2, zc + ROOF / 2 + 1.05)); h._root.add_child(t)
	var m := h._mesh(g, 320); m.transform = Transform3D(bs, o)
## Names on the boards: the nearest other towns of the game.
static func towns(p: Place) -> Array:
	var ix := Place.index(); var me := Vector2(p.head.lat, p.head.lon); var o := []; for id in ix: if id != p.id: o.append([Geo.dist(me, Vector2(ix[id].lat, ix[id].lon)), str(ix[id].name)])
	o.sort_custom(func(a, b): return a[0] < b[0]); return o.slice(0, 9).map(func(q): return q[1]) if o.size() > 0 else ["Town"]

func open(p: Place) -> void: P = p; near.clear(); _t = 0.0
func _process(dt: float) -> void:
	_t -= dt; if _t > 0 or P == null or main.player == null: return
	_t = 0.7; var me: Vector3 = main.player.global_position; if main.life.room: return
	var F: Array = P.head.get("facilities", []); var made := false
	for i in F.size():
		if not F[i].has("bays"): continue
		var q: Array = F[i].bays; var d := Vector2(q[1] - me.x, q[3] - me.z).length()
		if near.has(i) and d > 420:
			for v in near[i]: if is_instance_valid(v) and v != main.player.vehicle and v.global_position.distance_to(v.home.origin) < 4: main.vehicles.erase(v); v.queue_free()
			near.erase(i)
		elif not near.has(i) and d < 300 and not made: near[i] = _fill(i, q); made = true
func _fill(i: int, q: Array) -> Array:
	var o := []; var n: int = q[0]; var r := RandomNumberGenerator.new(); r.seed = hash("%s bus %d" % [P.id, i]); var T := towns(P); var bs := Basis(Vector3.UP, q[4]); var gap := r.randi() % n if n > 3 else -1
	for k in n:
		if k == gap: continue      # one bay stands empty: its bus is on the road
		var p := Vector3(q[1], 0, q[3]) + bs * Vector3(-n * BAY / 2 + BAY * (k + 0.5), 0, ROOF / 2 + 0.6 + r.randf_range(-0.4, 0.4)); p.y = P.height(p.x, p.z) + 0.10
		if main.vehicles.any(func(v): return is_instance_valid(v) and v.global_position.distance_to(p) < 3.3) or main.player.global_position.distance_to(p) < 5.5: continue
		var v := Vehicle.make("bus", Transform3D(bs, p), Color.WHITE); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); o.append(v)
		var t := Label3D.new(); t.text = T[k % T.size()]; t.font = Style.font(false, 700); t.font_size = 48; t.pixel_size = minf(0.0052, 1.5 / maxf(1.0, t.font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)); t.modulate = Color(1.0, 0.78, 0.25); t.outline_size = 0; t.position = Vector3(0, 2.50, 4.79); t.visibility_range_end = 90; v.add_child(t)
		var bk := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.62, 0.30); bk.mesh = qm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.03, 0.03, 0.035); bk.material_override = mt; bk.position = Vector3(0, 2.50, 4.77); bk.visibility_range_end = 90; v.add_child(bk)
	return o
