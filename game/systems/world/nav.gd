class_name Nav extends RefCounted
## Where people can walk. Knows every building outline of the open place, so nobody goes through a wall:
## a point is free or not, a blocked point has a closest free one, and a walker is led around the corner.
const CELL := 6.0
static func _grid(P: Place) -> Dictionary:
	if not P.nav.is_empty(): return P.nav
	var g := {Vector2i(1 << 20, 0): PackedInt32Array()}
	for i in P.bi.size() / 6:
		var o := P.bi[i * 6]; var n := P.bi[i * 6 + 1]; if n < 3: continue
		var a := P.bv[o]; var b := a; for k in range(o + 1, o + n): a = a.min(P.bv[k]); b = b.max(P.bv[k])
		for x in range(floori(a.x / CELL), floori(b.x / CELL) + 1):
			for z in range(floori(a.y / CELL), floori(b.y / CELL) + 1):
				var c := Vector2i(x, z); if not g.has(c): g[c] = PackedInt32Array()
				g[c].append(i)
	P.nav = g; return g
static func _poly(P: Place, i: int) -> PackedVector2Array:
	if not P.outline.has(i): var o := P.bi[i * 6]; P.outline[i] = P.bv.slice(o, o + P.bi[i * 6 + 1])
	return P.outline[i]
## The building whose outline holds p, or -1.
static func at(P: Place, p: Vector3) -> int:
	var l = _grid(P).get(Vector2i(floori(p.x / CELL), floori(p.z / CELL))); if l == null: return -1
	var q := Vector2(p.x, p.z); for i in l: if Geometry2D.is_point_in_polygon(q, _poly(P, i)): return i
	return -1
static func clear(P: Place, a: Vector3, d: Vector3, reach: float) -> bool:
	var t := 0.45
	while t < reach:
		if at(P, a + d * t) >= 0: return false
		t += 0.45
	return at(P, a + d * reach) < 0
## p itself, or the closest free point outside the walls.
static func free_(P: Place, p: Vector3, gap := 0.35) -> Vector3:
	if at(P, p) < 0: return p
	var out := _edge(P, p, at(P, p), gap); if at(P, out) < 0: return out
	for r: float in [1.0, 2.0, 3.0, 4.5, 6.5, 9.0, 13.0, 18.0]:
		for k in 12: var q := p + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * r; if at(P, q) < 0: return q
	return p
static func _edge(P: Place, p: Vector3, i: int, gap: float) -> Vector3:
	var g := _poly(P, i); var q := Vector2(p.x, p.z); var best := q; var bd := INF; var nn := Vector2.ZERO
	for k in g.size():
		var a := g[k]; var b := g[(k + 1) % g.size()]; var c: Vector2 = Geometry2D.get_closest_point_to_segment(q, a, b); var d := c.distance_squared_to(q); if d < bd: bd = d; best = c; nn = (b - a).orthogonal().normalized()
	var s := best + nn * gap; if Geometry2D.is_point_in_polygon(s, g): s = best - nn * gap
	return Vector3(s.x, p.y, s.y)
## The step before the closest house wall: where somebody who lives here goes in. p itself when no house is near.
static func doorstep(P: Place, p: Vector3, r := 14.0) -> Vector3:
	var seen := {}; var best := p; var bd := r; var k := ceili(r / CELL); var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL)); var g := _grid(P)
	for x in range(-k, k + 1): for z in range(-k, k + 1): for i: int in g.get(c + Vector2i(x, z), PackedInt32Array()): seen[i] = 1
	for i: int in seen: var q: Vector3 = _edge(P, p, i, 0.4); var d := Vector2(q.x - p.x, q.z - p.z).length(); if d < bd and at(P, q) < 0 and not P.on_road(q, 0.0): bd = d; best = q
	return best
