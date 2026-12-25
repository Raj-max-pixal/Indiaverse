class_name Flyover extends Object
## What holds a flyover up: earth between two stone walls while the ramp is low, then piers with a cross beam. Rivers are left as they are.
const LOW := 3.3                   # below this height of the deck there are walls, above it piers
const STEP := 3.0
const SPAN := 15.0                 # from pier to pier
## A street that passes below the deck at p (and is not on the same level).
static func street(P: Place, p: Vector3, margin: float, e: int) -> bool:
	var q := Vector2(p.x, p.z)
	for x in P.grid.get(Vector2i(floori(p.x / 50), floori(p.z / 50)), []):
		if x == e or P.ecls(x) > 8 or P.ebridge(x): continue
		var o := P.ei[x * 8 + 2]; var lim := P.ewidth(x) / 2 + margin
		for i in range(o, o + P.ei[x * 8 + 3] - 1):
			var A := Vector2(P.ep[i].x, P.ep[i].z); var B := Vector2(P.ep[i + 1].x, P.ep[i + 1].z); var c := Geometry2D.get_closest_point_to_segment(q, A, B)
			if c.distance_to(q) < lim and p.y - lerpf(P.ep[i].y, P.ep[i + 1].y, A.distance_to(c) / maxf(A.distance_to(B), 0.01)) > 0.9: return true
	return false
static func wet(P: Place, p: Vector3) -> bool:
	if P.sea and P.height(p.x, p.z) < 0.1: return true
	var c := Vector2(p.x, p.z); var W := P.water; for i in range(0, W.size() - 2, 3):
		if absf(W[i].x - p.x) < 260 and absf(W[i].z - p.z) < 260 and Geometry2D.is_point_in_polygon(c, PackedVector2Array([Vector2(W[i].x, W[i].z), Vector2(W[i + 1].x, W[i + 1].z), Vector2(W[i + 2].x, W[i + 2].z)])): return true
	return false
## What stands under one piece of deck between a and b, which starts s0 metres along the bridge: [["wall", p, q, r, t], ...] with the four corners of the deck, or ["pier", place, along, half width].
static func under(P: Place, e: int, a: Vector3, b: Vector3, s0: float) -> Array:
	var out := []; var L := Vector2(a.x - b.x, a.z - b.z).length(); if L < 0.05: return out
	var d := ((b - a) * Vector3(1, 0, 1)).normalized(); var n := d.cross(Vector3.UP); var w := P.ewidth(e) / 2 + 0.22; var m := maxi(1, ceili(L / STEP))
	for k in m:
		var p := a.lerp(b, float(k) / m); var q := a.lerp(b, float(k + 1) / m); var c := (p + q) / 2; var gap := c.y - P.height(c.x, c.z)
		if gap < 0.55 or gap >= LOW or P.ecls(e) >= 9 or street(P, c, 0.6, e) or wet(P, c): continue
		for x in [0.0, 0.7, 1.4]: var i: float = w - x; if x == 1.4 or not (street(P, c + n * i, 0.1, e) or street(P, c - n * i, 0.1, e)): out.append(["wall", p + n * i, q + n * i, q - n * i, p - n * i]); break
	if P.ecls(e) >= 9: return out
	var s := ceilf((s0 - SPAN * 0.5) / SPAN) * SPAN + SPAN * 0.5
	while s < s0 + L:
		for x in [0.0, 2.5, -2.5, 5.0, -5.0]:
			if s + x < s0 or s + x > s0 + L: continue
			var p := a.lerp(b, (s + x - s0) / L); if p.y - P.height(p.x, p.z) < LOW: continue
			if wet(P, p): break
			if not street(P, p, 0.9, e): out.append(["pier", p, d, w]); break
			if not street(P, p + n * (w - 0.5), 0.5, e) and not street(P, p - n * (w - 0.5), 0.5, e): out.append(["gate", p, d, w]); break
		s += SPAN
	return out
static func build(B: ChunkBuilder, e: int, a: Vector3, b: Vector3, s0: float) -> void:
	var P := B.P; var O := B.O; var M: MeshBuilder = B.base; var L := under(P, e, a, b, s0); var stone := Color(0.62, 0.59, 0.54); var u := Vector3(0, -0.62, 0)
	for i in L.size():
		var q: Array = L[i]
		if q[0] == "wall":
			var g := func(p: Vector3) -> Vector3: return Vector3(p.x, P.height(p.x, p.z) - 0.6, p.z) - O
			for s in [[q[1], q[2]], [q[3], q[4]]]:
				var t0: Vector3 = s[0] - O + u; var t1: Vector3 = s[1] - O + u; var g0: Vector3 = g.call(s[0]); var g1: Vector3 = g.call(s[1]); if t0.y < g0.y and t1.y < g1.y: continue
				var nn := (t1 - t0).cross(Vector3.UP).normalized(); M.quad("sandstone", g1, g0, t0, t1, stone, stone.darkened(0.45)); var cap := Vector3(0, 0.10, 0); M.quad("concrete", t1 - cap + nn * 0.06, t0 - cap + nn * 0.06, t0 + nn * 0.06, t1 + nn * 0.06, Color(0.74, 0.72, 0.67)); B.hull.append_array([g0, g1, t1, g0, t1, t0])
				var j := (t0 + Vector3(g0.x, g0.y, g0.z)) / 2; M.quad("concrete", g0 + nn * 0.05 + (t1 - t0).normalized() * 0.22, g0 + nn * 0.05, t0 + nn * 0.05, t0 + nn * 0.05 + (t1 - t0).normalized() * 0.22, Color(0.70, 0.68, 0.63))
			for z in [[q[4], q[1], i == 0 or L[i - 1][0] != "wall" or L[i - 1][2].distance_to(q[1]) > 0.1], [q[2], q[3], i == L.size() - 1 or L[i + 1][0] != "wall" or L[i + 1][1].distance_to(q[2]) > 0.1]]:      # closed at the ends
				if not z[2]: continue
				var t0: Vector3 = z[0] - O + u; var t1: Vector3 = z[1] - O + u; var g0: Vector3 = g.call(z[0]); var g1: Vector3 = g.call(z[1]); if t0.y > g0.y or t1.y > g1.y: M.quad("sandstone", g1, g0, t0, t1, stone, stone.darkened(0.45)); B.hull.append_array([g0, g1, t1, g0, t1, t0])
		else:
			var p: Vector3 = q[1] - O; var gy := P.height(q[1].x, q[1].z) - O.y; var top: float = p.y - 0.66; var h: float = top - gy; var w: float = q[3]; var c := Color(0.68, 0.67, 0.64); var keep := M.xf; M.xf = Transform3D(Basis(q[2].cross(Vector3.UP), Vector3.UP, -q[2]), Vector3(p.x, gy, p.z))
			var feet: Array = [0.0] if q[0] == "pier" and w < 4.6 else ([-w * 0.45, w * 0.45] if q[0] == "pier" else [-w + 0.5, w - 0.5]); var r := 0.55 if feet.size() > 1 else clampf(w * 0.22, 0.6, 0.9)
			for x: float in feet:
				M.lathe("concrete", Vector3(x, -0.8, 0), [Vector2(r, 0), Vector2(r, h + 0.35)], 12, c); M.box("concrete", Vector3(x, 0.12, 0), Vector3(r * 2 + 0.5, 0.5, r * 2 + 0.5), c.darkened(0.2), "fblrt"); M.box("flat", Vector3(x, 0.95, r + 0.01), Vector3(r * 0.9, 1.0, 0.015), Color(0.93, 0.72, 0.05), "f"); M.box("flat", Vector3(x, 0.95, -r - 0.01), Vector3(r * 0.9, 1.0, 0.015), Color(0.93, 0.72, 0.05), "b")
				for k in 8: var d0 := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * r; var d1 := Vector3(cos((k + 1) * TAU / 8), 0, sin((k + 1) * TAU / 8)) * r; var o := M.xf * Vector3(x, -0.3, 0); var A := o + M.xf.basis * d0; var D := o + M.xf.basis * d1; var H := Vector3(0, h, 0); B.hull.append_array([A, D, D + H, A, D + H, A + H])
			M.box("concrete", Vector3(0, h - 0.30, 0), Vector3(w * 2 - 0.1, 0.62, 1.3), c.lightened(0.05), "fblrtd"); if feet.size() == 1: M.box("concrete", Vector3(0, h - 0.78, 0), Vector3(w * 1.2, 0.4, 1.15), c, "fblrd")
			M.xf = keep
## Bridge ends that hang above the ground: what the test counts. [edge, height]
static func hanging(P: Place) -> Array:
	var out := []
	for e in P.elen.size():
		if not P.ebridge(e) or P.ecls(e) >= 9: continue
		var o := P.ei[e * 8 + 2]; var n := P.ei[e * 8 + 3]
		for k in 2:
			var land := false; for q in P.nodes[P.enode(e, k)]: if not P.ebridge(q / 2) and P.ecls(q / 2) <= 8: land = true
			var p := P.ep[o if k == 0 else o + n - 1]; if land and p.y - P.height(p.x, p.z) > 0.5: out.append([e, snappedf(p.y - P.height(p.x, p.z), 0.1), p])
	return out
