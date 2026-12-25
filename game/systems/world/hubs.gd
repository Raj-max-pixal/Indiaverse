class_name Hubs extends Node3D
## Railways, metro lines, platforms, runway paint and the name boards of every working place, built from the place file.
const SIGN := {"motors": Color(0.10, 0.16, 0.30), "coffee": Color(0.29, 0.17, 0.09), "pizza": Color(0.66, 0.20, 0.09), "burger": Color(0.72, 0.39, 0.10), "cakes": Color(0.66, 0.25, 0.48), "laptops": Color(0.11, 0.24, 0.47), "vegetables": Color(0.17, 0.42, 0.14), "fishshop": Color(0.09, 0.38, 0.47), "meat": Color(0.54, 0.11, 0.11), "tea": Color(0.48, 0.29, 0.09), "momo": Color(0.54, 0.16, 0.31), "tailor": Color(0.29, 0.23, 0.47), "shoes": Color(0.48, 0.22, 0.05), "jewel": Color(0.42, 0.05, 0.08), "mobile": Color(0.05, 0.25, 0.55), "electric": Color(0.10, 0.14, 0.38), "flower": Color(0.62, 0.12, 0.30), "gift": Color(0.55, 0.10, 0.42), "access": Color(0.22, 0.12, 0.34), "books": Color(0.16, 0.30, 0.22), "bakery": Color(0.66, 0.30, 0.06), "sports": Color(0.04, 0.34, 0.40), "salon": Color(0.30, 0.10, 0.24), "market": Color(0.24, 0.34, 0.08), "hospital": Color(0.72, 0.10, 0.10), "school": Color(0.80, 0.55, 0.08), "college": Color(0.45, 0.20, 0.08), "bank": Color(0.06, 0.30, 0.20), "atm": Color(0.06, 0.30, 0.20), "police": Color(0.07, 0.14, 0.40), "fire": Color(0.70, 0.08, 0.04), "govt": Color(0.20, 0.22, 0.34), "fuel": Color(0.10, 0.28, 0.50), "food": Color(0.62, 0.20, 0.05), "cinema": Color(0.40, 0.06, 0.30), "mall": Color(0.36, 0.08, 0.32), "clothes": Color(0.50, 0.06, 0.28), "grocery": Color(0.10, 0.36, 0.12), "hotel": Color(0.08, 0.28, 0.34), "pharmacy": Color(0.04, 0.42, 0.22), "office": Color(0.16, 0.20, 0.28), "library": Color(0.32, 0.20, 0.10), "home": Color(0.75, 0.42, 0.05), "rail": Color(0.95, 0.76, 0.08), "metro": Color(0.32, 0.10, 0.46), "bus": Color(0.05, 0.32, 0.24), "airport": Color(0.05, 0.22, 0.42), "ferry": Color(0.04, 0.30, 0.42)}
var P: Place
var lines: Array = []            # [{k, pts: PackedVector3Array, cum: PackedFloat32Array, len, halts: [{s, side, name, f}]}]
var trains: Array[Train] = []
var _root: Node3D
var _body: StaticBody3D
var _papi: Array = []
var _wait := 6.0
static var _face := {}

func open(p: Place) -> void:
	P = p; lines.clear(); trains.clear(); _papi.clear(); if _root: _root.queue_free()
	_root = Node3D.new(); add_child(_root); _body = StaticBody3D.new(); _body.collision_layer = 16 | 1; _body.collision_mask = 0; _root.add_child(_body); _wait = 1.5
	for q in P.head.get("rails", []):
		var L := {"k": q.k, "pts": PackedVector3Array(), "cum": PackedFloat32Array(), "len": 0.0, "halts": []}; var v: Array = q.p
		for i in range(0, v.size() - 2, 3):
			var a := Vector3(v[i], v[i + 1], v[i + 2]); if L.pts.size() > 0: L.len += a.distance_to(L.pts[-1])
			L.pts.append(a); L.cum.append(L.len)
		if L.pts.size() > 1: lines.append(L)
	_join(); lines = lines.filter(func(l): return l.len > 40); lines.sort_custom(func(a, b): return a.len > b.len)
	for f in P.head.get("facilities", []): if f.t in ["rail", "metro"]: _platform(f)
	for L in lines: _track(L)
	_plan(); for f in P.head.get("facilities", []): board(f)
	var T := BusStand.towns(P); for f in P.head.get("facilities", []): if f.has("bays"): BusStand.draw(self, f, T)
	for r in P.head.get("runways", []): _runway(r)
## The map data cuts one track into many pieces: pieces that meet end to end and run straight on become one line again.
func _join() -> void:
	var again := true
	while again:
		again = false
		for i in lines.size():
			for e in 2:
				var a: PackedVector3Array = lines[i].pts.duplicate(); if e == 0: a.reverse()
				var end := a[-1]; var d := (a[-1] - a[-2]).normalized(); var best := -1; var bd := 0.93; var flip := false
				for j in lines.size():
					if j == i or lines[j].k != lines[i].k: continue
					var b: PackedVector3Array = lines[j].pts
					if b[0].distance_to(end) < 0.8 and (b[1] - b[0]).normalized().dot(d) > bd: best = j; bd = (b[1] - b[0]).normalized().dot(d); flip = false
					if b[-1].distance_to(end) < 0.8 and (b[-2] - b[-1]).normalized().dot(d) > bd: best = j; bd = (b[-2] - b[-1]).normalized().dot(d); flip = true
				if best < 0: continue
				var c: PackedVector3Array = lines[best].pts.duplicate(); if flip: c.reverse()
				a.append_array(c.slice(1)); var cum := PackedFloat32Array([0.0]); for q in range(1, a.size()): cum.append(cum[-1] + a[q].distance_to(a[q - 1]))
				lines[i].pts = a; lines[i].cum = cum; lines[i].len = cum[-1]; lines.remove_at(best); again = true; break
			if again: break
static func at(L: Dictionary, s: float) -> Array:      # [point, direction] along a line
	s = clampf(s, 0, L.len); var i: int = clampi(L.cum.bsearch(s), 1, L.pts.size() - 1); var a: Vector3 = L.pts[i - 1]; var b: Vector3 = L.pts[i]; var t: float = (s - L.cum[i - 1]) / maxf(L.cum[i] - L.cum[i - 1], 0.01); return [a.lerp(b, t), (b - a).normalized()]
static func project(L: Dictionary, p: Vector3) -> Array:      # [distance along, distance away]
	var best := [0.0, INF]; for i in L.pts.size() - 1:
		var a := Vector2(L.pts[i].x, L.pts[i].z); var b := Vector2(L.pts[i + 1].x, L.pts[i + 1].z); var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b); var d := q.distance_to(Vector2(p.x, p.z)); if d < best[1]: best = [L.cum[i] + a.distance_to(q), d]
	return best
func _mesh(b: MeshBuilder, far: float, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = far; m.visibility_range_end_margin = 10; if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(m); return m
func _solid(c: Vector3, s: Vector3, b := Basis()) -> void: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.transform = Transform3D(b, c); _body.add_child(q)

# --- track ------------------------------------------------------------------------
func _track(L: Dictionary) -> void:
	var metro: bool = L.k == "metro"; var step := 240.0; var s0 := 0.0
	while s0 < L.len - 1.0:
		var s1 := minf(s0 + step, L.len); var o: Vector3 = at(L, (s0 + s1) / 2)[0]; var bed := MeshBuilder.new(); var fine := MeshBuilder.new(); bed.xf.origin = -o; fine.xf.origin = -o; var n := maxi(1, ceili((s1 - s0) / 10.0)); var prev: Array = at(L, s0); var side0 := Vector3.UP.cross(prev[1]).normalized()
		for i in n:
			var s := lerpf(s0, s1, float(i + 1) / n); var cur: Array = at(L, s); var side := Vector3.UP.cross(at(L, minf(s + 0.5, L.len))[1] if s < L.len - 1 else cur[1]).normalized(); var a: Vector3 = prev[0]; var b: Vector3 = cur[0]; var up := Vector3.UP
			if metro:
				var g := Color(0.70, 0.69, 0.66); for q in [[-4.4, -0.2, 4.4, -0.2, 1], [-4.4, -1.5, 4.4, -1.5, -1]]:
					if q[4] > 0: bed.quad("concrete", a - side0 * 4.4 + up * q[1], b - side * 4.4 + up * q[1], b + side * 4.4 + up * q[1], a + side0 * 4.4 + up * q[1], g)
					else: bed.quad("concrete", b - side * 2.6 + up * -1.9, a - side0 * 2.6 + up * -1.9, a + side0 * 2.6 + up * -1.9, b + side * 2.6 + up * -1.9, g.darkened(0.3))
				for sd: float in [-1.0, 1.0]:
					var e0 := side0 * 4.4 * sd; var e1 := side * 4.4 * sd; var lo0 := side0 * 2.6 * sd + up * -1.9; var lo1 := side * 2.6 * sd + up * -1.9; var q := [a + e0 + up * 0.9, b + e1 + up * 0.9, b + e1 + up * -0.5, a + e0 + up * -0.5]; if sd > 0: bed.quad("concrete", q[3], q[2], q[1], q[0], g); bed.quad("concrete", a + lo0, b + lo1, q[2], q[3], g.darkened(0.15)); bed.quad("concrete", q[2] - e1 * 0.05, q[3] - e0 * 0.05, q[0] - e0 * 0.05, q[1] - e1 * 0.05, g)
					else: bed.quad("concrete", q[2], q[3], q[0], q[1], g); bed.quad("concrete", b + lo1, a + lo0, q[3], q[2], g.darkened(0.15)); bed.quad("concrete", q[3] - e0 * 0.05, q[2] - e1 * 0.05, q[1] - e1 * 0.05, q[0] - e0 * 0.05, g)
				var yaw := atan2((b - a).x, (b - a).z); _solid((a + b) / 2 + up * -0.7, Vector3(8.8, 1.0, a.distance_to(b) + 0.2), Basis(up, yaw))
				if i % 3 == 0:
					var gy := P.height(a.x, a.z); var h := a.y - 1.9 - gy; if h > 2.5 and not P.on_road(a, 0.9, -1, true): bed.lathe("concrete", Vector3(a.x, gy - 0.5, a.z), [Vector2(1.05, 0), Vector2(1.05, h - 1.0), Vector2(2.3, h + 0.5)], 14, g); _solid(Vector3(a.x, gy + h / 2, a.z), Vector3(1.9, h, 1.9))
			else:
				for sd: float in [-1.0, 1.0]:
					var q := [a + side0 * 1.55 * sd + up * 0.20, b + side * 1.55 * sd + up * 0.20, b + side * 2.5 * sd - up * 0.12, a + side0 * 2.5 * sd - up * 0.12]; if sd > 0: bed.quad("ballast", q[3], q[2], q[1], q[0], Color(0.75, 0.72, 0.68))
					else: bed.quad("ballast", q[2], q[3], q[0], q[1], Color(0.75, 0.72, 0.68))
				bed.quad("ballast", a + side0 * 1.55 + up * 0.20, b + side * 1.55 + up * 0.20, b - side * 1.55 + up * 0.20, a - side0 * 1.55 + up * 0.20, Color(0.82, 0.78, 0.73))
			var y := 0.22 if not metro else -0.18; var k := maxi(1, roundi(a.distance_to(b) / 0.65))
			for j in k: var t := (j + 0.5) / k; var c := a.lerp(b, t) + up * (y + 0.05); var bx := side0.lerp(side, t); fine.xf = Transform3D(Basis(bx, up, bx.cross(up)), c - o); fine.box("concrete", Vector3.ZERO, Vector3(2.6, 0.14, 0.24), Color(0.62, 0.60, 0.57), "fbt")
			fine.xf = Transform3D(Basis(), -o)
			for r: float in [-0.84, 0.84]:
				var p0 := a + side0 * (r + 0.035) + up * (y + 0.27); var p1 := b + side * (r + 0.035) + up * (y + 0.27); var q0 := a + side0 * (r - 0.035) + up * (y + 0.27); var q1 := b + side * (r - 0.035) + up * (y + 0.27); bed.quad("rail", p0, p1, q1, q0, Color(0.62, 0.62, 0.64)); var dn := up * 0.15; bed.quad("rail", p0 - dn, p1 - dn, p1, p0, Color(0.30, 0.18, 0.12)); bed.quad("rail", q1 - dn, q0 - dn, q0, q1, Color(0.30, 0.18, 0.12))
			prev = cur; side0 = side
		for q in [_mesh(bed, 1500.0 if metro else 620.0, metro), _mesh(fine, 85.0, false)]: q.position = o
		s0 = s1

# --- stations ------------------------------------------------------------------------
func _platform(f: Dictionary) -> void:
	var c := Vector3(f.c[0], 0, f.c[1]); var best: Dictionary = {}; var bs := 0.0; var bd: float = 130.0 if f.t == "rail" else 70.0
	for L in lines: if L.k == f.t and L.len > 150: var q := project(L, c); if q[1] < bd: bd = q[1]; best = L; bs = q[0]
	if best.is_empty(): return
	var metro: bool = f.t == "metro"; var ln: float = minf(150.0 if metro else (260.0 if not f.n.contains("Halt") else 160.0), best.len - 20); var s0 := clampf(bs - ln / 2, 8, best.len - ln - 8); var W := 3.2 if metro else 6.0; var off := 1.72 + W / 2; var sc := [0.0, 0.0]
	for k in 2:                                   # the side with room: no other track, houses or streets in the way
		var sd := 1.0 if k == 0 else -1.0
		for i in 13:
			var q := at(best, s0 + ln * i / 12.0); var p: Vector3 = q[0] + Vector3.UP.cross(q[1]).normalized() * sd * off
			for L in lines: if L != best and L.k == f.t: var d: float = project(L, p)[1]; if d < W / 2 + 1.7: sc[k] += 2.0
			if not metro: sc[k] += 3.0 * float(P.on_road(p, W / 2)); var ch := P.chunk_of(p); if P.has_chunk(ch): sc[k] += P.corners_near(ch, Vector2(p.x, p.z), W * 0.7)
	var sd := 1.0 if sc[0] <= sc[1] else -1.0; if not metro and minf(sc[0], sc[1]) > 14: return
	var h := 0.86 if metro else 0.98; best.halts.append({"s": s0 + ln / 2, "side": sd, "name": f.n, "f": f, "h": h, "len": ln}); var n := ceili(ln / 12.0); var pc := at(best, s0 + ln / 2); f["halt"] = pc[0] + Vector3.UP.cross(pc[1]).normalized() * sd * off + Vector3.UP * h
	for i in n:
		var a := at(best, s0 + ln * i / n); var b := at(best, s0 + ln * (i + 1) / n); var m: Vector3 = (a[0] + b[0]) / 2; var dir: Vector3 = b[0] - a[0]; var L2 := dir.length() + 0.12; dir = dir.normalized(); var side := Vector3.UP.cross(dir).normalized() * sd; var bas := Basis(Vector3.UP, atan2(dir.x, dir.z)); var o := m + side * off; var mb := MeshBuilder.new(); var on := 1.0 if side.dot(bas.x) > 0 else -1.0
		mb.box("concrete", Vector3(0, h - 0.55, 0), Vector3(W, 1.1, L2), Color(0.62, 0.60, 0.56), "fblr"); mb.box("paving", Vector3(0, h + 0.012, 0), Vector3(W, 0.03, L2), Color(0.80, 0.77, 0.72), "t"); mb.box("flat", Vector3(-on * (W / 2 - 0.42), h + 0.035, 0), Vector3(0.30, 0.02, L2), Color(0.92, 0.70, 0.08), "t"); mb.box("flat", Vector3(-on * (W / 2 - 0.05), h + 0.03, 0), Vector3(0.10, 0.03, L2), Color(0.9, 0.9, 0.88), "tlr"); _solid(o + Vector3.UP * (h - 0.55), Vector3(W, 1.1, L2), bas)
		var roof := metro or absf(i - n / 2.0 + 0.5) < n * 0.30
		if roof:
			var py := 3.6; var pw := W + (0.6 if not metro else 1.6); mb.box("tin", Vector3(0, h + py + 0.12, 0), Vector3(pw, 0.10, L2), Color(0.55, 0.62, 0.66) if not metro else Color(0.80, 0.82, 0.84), "fblrtd")
			for z in [-L2 / 2 + 1.2]: mb.lathe("paint", Vector3(on * 0.6, h, z), [Vector2(0.11, 0), Vector2(0.11, py)], 10, Color(0.20, 0.32, 0.42)); mb.box("paint", Vector3(0, h + py, z), Vector3(pw * 0.94, 0.16, 0.12), Color(0.20, 0.32, 0.42), "fblrd")
			if i % 2 == 0:
				mb.box("paint", Vector3(on * 1.3, h + 0.44, 1.0), Vector3(0.44, 0.06, 2.0), Color(0.62, 0.64, 0.66), "fblrtd"); mb.box("paint", Vector3(on * 1.52, h + 0.74, 1.0), Vector3(0.05, 0.42, 2.0), Color(0.62, 0.64, 0.66), "fblrt"); for z in [0.2, 1.8]: mb.box("paint", Vector3(on * 1.3, h + 0.2, z), Vector3(0.36, 0.42, 0.06), Color(0.25, 0.25, 0.27), "fblr")
			mb.box("bulb", Vector3(0, h + py - 0.12, 2.5), Vector3(0.14, 0.06, 1.3), Color(0.95, 0.97, 1.0), "fblrd")
		elif i % 2 == 0: mb.lathe("paint", Vector3(on * (W / 2 - 0.5), h, 0), [Vector2(0.09, 0), Vector2(0.06, 5.2)], 8, Color(0.55, 0.57, 0.58)); mb.box("bulb", Vector3(on * (W / 2 - 1.2), h + 5.2, 0), Vector3(1.2, 0.08, 0.22), Color(1, 0.95, 0.85), "fblrd")
		if metro: mb.box("glass", Vector3(on * (W / 2 - 0.03), h + 1.0, 0), Vector3(0.05, 1.6, L2 - 0.2), Color(0.45, 0.6, 0.65, 0.2), "lr"); _solid(o + bas * Vector3(on * W / 2, h + 1.0, 0), Vector3(0.12, 2.0, L2), bas)
		if not metro and i in [0, n - 1]:
			var ramp := bas * Vector3(0, 0, (-1.0 if i == 0 else 1.0)); var e := o + ramp * L2 / 2; var q := MeshBuilder.new(); var sx := bas.x * W / 2; q.xf.origin = -o; var lo := e + ramp * 5.5 - Vector3.UP * 0.05; var hi := e + Vector3.UP * h; var tri: Array = [hi - sx, hi + sx, lo + sx, lo - sx]; if (tri[1] - tri[0]).cross(tri[2] - tri[0]).y < 0: tri.reverse()
			q.quad("concrete", tri[0], tri[1], tri[2], tri[3], Color(0.6, 0.58, 0.54)); _mesh(q, 400).position = o; var cv := CollisionShape3D.new(); var cs := ConvexPolygonShape3D.new(); cs.points = PackedVector3Array([hi - sx, hi + sx, lo + sx, lo - sx, hi - sx - Vector3.UP, hi + sx - Vector3.UP, lo + sx - Vector3.UP, lo - sx - Vector3.UP]); cv.shape = cs; _body.add_child(cv)
		var mi := _mesh(mb, 700); mi.transform = Transform3D(bas, o)
		if i in [1, n - 2]: _station_board(f, o + Vector3.UP * h + side * (W / 2 - 0.35), atan2(-side.x, -side.z), metro)
	if metro: _stairs(f, best, s0 + ln * 0.5, sd, off + W / 2, h)
func _stairs(f: Dictionary, L: Dictionary, s: float, sd: float, off: float, h: float) -> void:   # a lift tower from the street to the platform
	var q := at(L, s); var side := Vector3.UP.cross(q[1]).normalized() * sd; var p: Vector3 = q[0] + side * (off + 1.6); var gy := P.height(p.x, p.z); var top: float = q[0].y + h + 3.4; var mb := MeshBuilder.new(); mb.box("glass", Vector3(0, (top - gy) / 2, 0), Vector3(2.6, top - gy, 2.6), Color(0.35, 0.5, 0.56, 0.3), "fblrt"); for x in [-1.3, 1.3]: for z in [-1.3, 1.3]: mb.box("paint", Vector3(x, (top - gy) / 2, z), Vector3(0.16, top - gy, 0.16), Color(0.8, 0.8, 0.82), "fblr")
	var mi := _mesh(mb, 600); mi.position = Vector3(p.x, gy, p.z); _solid(Vector3(p.x, (top + gy) / 2, p.z), Vector3(2.6, top - gy, 2.6)); f["lift"] = [Vector3(p.x, gy + 0.2, p.z) + side * 2.2, f.halt]
func _text(t: String, w: float, h: float, c: Color, px := 0.004) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 700); l.font_size = 96; l.outline_size = 0; l.modulate = c; l.double_sided = false; l.shaded = false; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; var sz := l.font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 96); l.pixel_size = minf(px * 2.0, minf(w / maxf(sz.x, 1), h / maxf(sz.y, 1))); l.visibility_range_end = 95; return l
func _station_board(f: Dictionary, p: Vector3, yaw: float, metro: bool) -> void:
	var b := MeshBuilder.new(); var c: Color = SIGN[f.t]; b.box("signpaint", Vector3(0, 1.9, 0), Vector3(3.2, 0.95, 0.08), c, "fblrtd")
	if not metro: b.box("concrete", Vector3(0, 0.7, 0), Vector3(3.0, 1.4, 0.10), Color(0.72, 0.68, 0.6), "fblr")
	for x in [-1.35, 1.35]: b.box("paint", Vector3(x, 1.1, -0.06), Vector3(0.09, 2.5, 0.09), Color(0.2, 0.2, 0.22), "fblrt")
	var m := _mesh(b, 260); m.transform = Transform3D(Basis(Vector3.UP, yaw), p); var n: String = f.n if f.n != "" else P.head.name; var t := _text(n.to_upper(), 3.0, 0.6, Color(0.06, 0.05, 0.05) if not metro else Color.WHITE, 0.006); t.position = Vector3(0, 1.9, 0.05); m.add_child(t)
## A painted board on two posts beside the door of every working place.
func board(f: Dictionary) -> void:
	if f.t == "atm" and not f.has("p"): return
	if f.has("front"): _name_front(f); if f.front.has("deep"): _booth(f)
	if f.has("front"): return
	var b := MeshBuilder.new(); var c: Color = SIGN.get(f.t, Color(0.2, 0.2, 0.25)); var big: bool = f.t in ["hospital", "rail", "bus", "airport", "metro", "college", "school"]; var W := 3.0 if big else 2.0; var H := 0.86 if big else 0.62; var y := 2.75
	b.box("signpaint", Vector3(0, y, 0), Vector3(W, H, 0.10), c, "fblrtd"); b.box("signpaint", Vector3(0, y - H / 2 - 0.05, 0.0), Vector3(W, 0.08, 0.11), Color(0.92, 0.88, 0.78), "fblrd")
	for x in [-W / 2 + 0.12, W / 2 - 0.12]: b.lathe("paint", Vector3(x, 0, -0.08), [Vector2(0.045, 0), Vector2(0.045, y + H / 2)], 8, Color(0.42, 0.43, 0.45))
	if f.t in ["hospital", "pharmacy"]: b.box("signpaint", Vector3(-W / 2 + 0.36, y, 0.055), Vector3(0.44, 0.14, 0.02), Color.WHITE, "f"); b.box("signpaint", Vector3(-W / 2 + 0.36, y, 0.056), Vector3(0.14, 0.44, 0.02), Color.WHITE, "f")
	var m := _mesh(b, 170 if big else 110); var p := Vector3(f.p[0], f.p[1], f.p[2]); var yaw: float = f.yaw; m.transform = Transform3D(Basis(Vector3.UP, yaw), p - Vector3(sin(yaw), 0, cos(yaw)) * 0.35); m.position.y = P.height(m.position.x, m.position.z)
	var ttl: String = Life.TITLE.get(f.t, f.t.capitalize()); var inset := 0.5 if f.t in ["hospital", "pharmacy"] else 0.0; var ink := Color(0.08, 0.06, 0.05) if f.t == "rail" else Color(1, 0.97, 0.90); var name_: String = f.n if f.n != "" else Life.shop_name(f)
	var t := _text(name_, W - 0.3 - inset, H * 0.52, ink); t.position = Vector3(inset / 2, y + H * 0.17, 0.06); m.add_child(t); var u := _text(ttl, W - 0.4 - inset, H * 0.30, Color(ink, 0.85), 0.0022); u.position = Vector3(inset / 2, y - H * 0.28, 0.06); m.add_child(u)

## A little shop house where no building stands behind the door.
func _booth(f: Dictionary) -> void:
	var g: Dictionary = f.front; var D: float = g.deep; var W: float = g.w; var a := MeshBuilder.new(); var b := MeshBuilder.new(); var h := absi(hash(f.p)); var col := Color.from_hsv(fmod(h * 0.013, 1.0), 0.28, 0.72); Shops.build(a, b, W, D, 3.2, Shops.trade_of(f), col, h % 9973, SIGN.get(f.t, Color(0.2, 0.2, 0.25)))
	a.box("plaster", Vector3(0, 1.25, -D / 2 - 0.03), Vector3(W, 4.1, D + 0.02), col, "blr"); a.box("concrete", Vector3(0, 3.36, -D / 2), Vector3(W + 0.2, 0.14, D + 0.3), Color(0.70, 0.68, 0.64), "fblrtd"); a.box("plaster", Vector3(0, 3.62, -D + 0.02), Vector3(W, 0.5, 0.12), col.darkened(0.12), "fblrt")
	var t := Transform3D(Basis(Vector3.UP, atan2(g.out.x, g.out.z)), g.mid); var m := _mesh(a, 150); m.transform = t; var n := _mesh(b, 52, false); n.transform = t
	var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(W, 4.0, D); q.shape = x; q.position = Vector3(0, 1.6, -D / 2); body.add_child(q); body.transform = t; _root.add_child(body)
## A shop you can enter wears its name over the whole front, as ChunkBuilder built it.
func _name_front(f: Dictionary) -> void:
	var g: Dictionary = f.front; var W: float = minf(g.w - 0.14, 6.4) - 0.3; var n := Node3D.new(); n.name = "front"; n.transform = Transform3D(Basis(Vector3.UP, atan2(g.out.x, g.out.z)), g.mid + g.out * 0.235); _root.add_child(n)
	var a := _text(f.n if f.n != "" else Life.shop_name(f), W, 0.46, Color(1, 0.97, 0.88), 0.006); a.position.y = 3.2 - 0.24 + 0.57; a.visibility_range_end = 130; n.add_child(a); var b := _text(Life.TITLE.get(f.t, f.t.capitalize()), W, 0.21, Color(1, 0.90, 0.62), 0.003); b.position.y = 3.2 - 0.24 + 0.20; n.add_child(b)

# --- runways --------------------------------------------------------------------------
func _runway(r: Dictionary) -> void:
	var a := Vector3(r.a[0], 0, r.a[2]); var b := Vector3(r.b[0], 0, r.b[2]); var L := a.distance_to(b); var t := (b - a) / L; var n := Vector3.UP.cross(t); var w: float = r.w; var mb := MeshBuilder.new(); var W := Color(0.90, 0.90, 0.88)
	var strip := func(s0: float, s1: float, o0: float, o1: float) -> void:
		var k := maxi(1, ceili((s1 - s0) / 8.0))
		for i in k:
			var q := []; for z in [[i, o0], [i + 1, o0], [i + 1, o1], [i, o1]]: var p: Vector3 = a + t * lerpf(s0, s1, float(z[0]) / k) + n * z[1]; p.y = P.height(p.x, p.z) + 0.075; q.append(p)
			if (q[1] - q[0]).cross(q[2] - q[0]).y < 0: q.reverse()
			mb.quad("runpaint", q[0], q[1], q[2], q[3], W)
	var s := 90.0
	while s < L - 90: strip.call(s, s + 30, -0.45, 0.45); s += 50
	for e in [-1.0, 1.0]: strip.call(4, L - 4, e * (w / 2 - 1.2) - 0.45, e * (w / 2 - 1.2) + 0.45)
	for e in 2:
		var f := func(x: float) -> float: return x if e == 0 else L - x
		for i in 6: for sd: float in [-1.0, 1.0]: var o: float = sd * (2.6 + i * 3.1); if absf(o) < w / 2 - 2.4: strip.call(minf(f.call(8.0), f.call(38.0)), maxf(f.call(8.0), f.call(38.0)), o - 0.9, o + 0.9)
		if L > 1500: for sd: float in [-1.0, 1.0]: strip.call(minf(f.call(300.0), f.call(350.0)), maxf(f.call(300.0), f.call(350.0)), sd * 9.0 - 3.0, sd * 9.0 + 3.0)
		var c: Vector3 = a + t * f.call(56.0); c.y = P.height(c.x, c.z) + 0.10; var nm := ""; var dir := t if e == 0 else -t
		var brg := fposmod(rad_to_deg(atan2(dir.x, -dir.z)), 360.0); nm = "%02d" % (posmod(roundi(brg / 10.0) - 1, 36) + 1); var l := Label3D.new(); l.text = nm; l.font = Style.font(false, 800); l.font_size = 128; l.outline_size = 0; l.pixel_size = 0.11; l.modulate = W; l.shaded = true; l.double_sided = true; l.visibility_range_end = 900; l.basis = Basis(-Vector3.UP.cross(dir), dir, Vector3.UP); l.position = c; _root.add_child(l)
		for i in 4: _papi.append([a + t * f.call(320.0) + n * (w / 2 + 14.0 + i * 5.0) * (1.0 if e == 0 else -1.0), dir, deg_to_rad(2.5 + i * 0.33)])
	_mesh(mb, 3500, false); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var bx := BoxMesh.new(); bx.size = Vector3(0.35, 0.30, 0.35); bx.material = Mats.get_mat("beacon"); mm.mesh = bx; var k := int(L / 60) + 1; mm.instance_count = k * 2 + 20; var j := 0
	for i in k: for sd: float in [-1.0, 1.0]: var p := a + t * minf(i * 60.0, L) + n * sd * (w / 2 + 1.5); p.y = P.height(p.x, p.z) + 0.2; mm.set_instance_transform(j, Transform3D(Basis(), p)); mm.set_instance_color(j, Color(1, 0.95, 0.8)); j += 1
	for e in 2: for i in 10: var p := (a if e == 0 else b) + n * (i - 4.5) * w / 10.0; p.y = P.height(p.x, p.z) + 0.2; mm.set_instance_transform(j, Transform3D(Basis(), p)); mm.set_instance_color(j, Color(0.2, 1, 0.35) if e == 0 else Color(1, 0.15, 0.1)); j += 1
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _root.add_child(mi)
	for q in _papi: if q.size() == 3: var l := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 1.1; sm.height = 2.2; sm.radial_segments = 8; sm.rings = 4; l.mesh = sm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; l.material_override = m; var p: Vector3 = q[0]; p.y = P.height(p.x, p.z) + 0.8; l.position = p; _root.add_child(l); q[0] = p; q.append(l)

# --- running it --------------------------------------------------------------------------
func _process(dt: float) -> void:
	if not P or get_tree().paused: return
	if _papi.size() > 0 and Engine.get_process_frames() % 10 == 0:
		var c := get_viewport().get_camera_3d(); if c: for q in _papi: var v: Vector3 = c.global_position - q[0]; var back := -v.dot(q[1]); q[3].visible = back > 150; if back > 0: (q[3].material_override as StandardMaterial3D).albedo_color = Color(1.6, 1.5, 1.4) if atan2(v.y, back) > q[2] else Color(1.6, 0.12, 0.08)
	_wait -= dt; if _wait > 0: return
	_wait = 1.0; for i in range(trains.size() - 1, -1, -1): if not is_instance_valid(trains[i]) or trains[i].is_queued_for_deletion(): trains.remove_at(i)
	for d in duty:
		var q := due(d, minutes()); var t: Train = null; for x in trains: if x.get_meta("duty") == d.no: t = x
		if t:
			var far: float = INF; var pl := get_tree().get_first_node_in_group("player") as Node3D; if pl: for c in t.cars: far = minf(far, c.global_position.distance_to(pl.global_position))
			if t.get_meta("run") != q[0] and (far > 200.0 or t.s > t.L.len) and q[2] > 25.0: trains.erase(t); t.queue_free()      # the clock jumped, by sleep or a journey
			continue
		if q[2] > q[1][3] - 8.0: continue
		var e: Array = q[1]; t = Train.make(e[0], e[0].k, e[1]); if q[2] > 6.0: t.forward(q[2])
		t.set_meta("duty", d.no); t.set_meta("run", q[0]); t.process_mode = Node.PROCESS_MODE_PAUSABLE; _root.add_child(t); trains.append(t)
# --- the timetable the trains keep: two trains are on the way, each with its lines one after the other -------------------
var duty: Array = []             # [{no, runs: [[line, direction, start, seconds, stops]], long}]
static func minutes() -> float: return GameState.day * 1440.0 + GameState.hour * 60.0      # a minute on the game clock is a second for the player
func _plan() -> void:
	duty = []; var o: Array = lines.filter(func(l): return l.len >= 420); o.sort_custom(func(a, b): return a.len + 9000 * int(a.halts.size() > 0) > b.len + 9000 * int(b.halts.size() > 0))
	for i in o.size():
		if i > 1 and o[i].halts.is_empty(): break
		if i < 2: duty.append({"no": i, "runs": [], "long": 0.0})
		var d: Dictionary = duty[i % 2]; for w in [1, -1]: var r := Train.run(o[i], o[i].k, w); d.runs.append([o[i], w, d.long, r.long, r.stops]); d.long = ceilf(d.long + r.long + 12.0)
## [number of the run since day 0, the run, seconds since it began]
func due(d: Dictionary, m: float) -> Array:
	var k: int = floori(m / d.long); var x: float = m - k * d.long; for i in range(d.runs.size() - 1, -1, -1): if x >= d.runs[i][2]: return [k * d.runs.size() + i, d.runs[i], x - d.runs[i][2]]
	return [k * d.runs.size(), d.runs[0], x]
## The next trains at a station: [minute they stop, minutes late, run number, direction, line, kind], from the plan and from where the trains really are.
func trains_at(f: Dictionary, n := 5) -> Array:
	var o := []; var now := minutes()
	for d in duty:
		var k0: int = floori(now / d.long) - 1
		for k in range(k0, k0 + 40):
			if o.size() > 30 or k > k0 + 3 + n: break
			for i in d.runs.size():
				var r: Array = d.runs[i]; for s in r[4]:
					if s[0].f != f: continue
					var no: int = k * d.runs.size() + i; var at: float = k * d.long + r[2] + s[1]; var late := 0.0; var t: Train = null; for x in trains: if is_instance_valid(x) and x.get_meta("duty") == d.no and x.get_meta("run") == no: t = x
					if t: var e := t.eta(s[0]); late = now + e - at if e >= 0 else 0.0; if e < 0: continue
					if at + late < now - (25.0 if t and t.at_halt == s[0] else 0.0): continue
					o.append([at, late if late > 4.0 else 0.0, no + d.no * 50, r[1], r[0], f.t])
	o.sort_custom(func(a, b): return a[0] + a[1] < b[0] + b[1]); return o.slice(0, n)
