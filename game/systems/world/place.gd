class_name Place
## One real place, read from the compact file baked by tools/places/bake.py.
## Axes: x = east, z = south, y = up; metres from the centre of the place.
const DIR := "res://places/"
static var cur: Place
static var _index: Dictionary = {}

var id := ""
var head: Dictionary
var R := 1000.0            # half size of the playable square
var CH := 100.0
var nc := 20
var G := 4.0
var N := 501
var sea := false
var h: PackedFloat32Array
var land: PackedByteArray
var far: PackedFloat32Array
var road: PackedVector3Array
var walk: PackedVector3Array
var path: PackedVector3Array
var water: PackedVector3Array
var hard := PackedByteArray()        # 16 where the ground is paved for aircraft and trains
var apron: PackedVector3Array        # runways, taxiways and aprons
var kerb: PackedFloat32Array
var trees: PackedFloat32Array
var bi: PackedInt32Array
var bf: PackedFloat32Array
var bv: PackedVector2Array
var be: PackedByteArray
var ei: PackedInt32Array
var ep: PackedVector3Array
var ix := {}                # section name -> [start, count] per chunk
var elen: PackedFloat32Array        # length of every street edge
var nodes := {}             # street node -> [edge * 2 + end...]   end 0: the edge starts here
var npos := {}              # street node -> position
var grid := {}              # 50 m cell -> edges passing through it

var nav := {}                    # building outlines by 6 m squares, see Nav
var outline := {}
static func index() -> Dictionary:
	if _index.is_empty(): refresh()
	return _index
const MADE := "user://places/"           # places built on this PC by the World Maker
static func refresh() -> void:
	_index = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	if not Web.on(): for k in _index.keys(): if _index[k].get("more", false) and not FileAccess.file_exists(more() + k + ".place"): _index.erase(k)      # part 2 of the download is not installed
	for f in DirAccess.get_files_at(MADE) if DirAccess.dir_exists_absolute(MADE) else PackedStringArray():
		if not f.ends_with(".place") or _index.has(f.get_basename()): continue
		var q := FileAccess.open(MADE + f, FileAccess.READ); if q == null or q.get_buffer(4).get_string_from_ascii() != "IVP1": continue
		var h = JSON.parse_string(q.get_buffer(q.get_32()).get_string_from_utf8()); if not h is Dictionary: continue
		var e := {"made": true, "has": [], "facts": h.get("facts", {})}; for k in ["name", "area", "state", "lat", "lon", "R", "kind"]: e[k] = h[k]
		for a in h.get("facilities", []): if not a.t in e.has: e.has.append(a.t)
		if h.get("runways", []).size() > 0: e["runways"] = h.runways.map(func(r): return [r.a, r.b])
		_index[f.get_basename()] = e
## Villages that ship in a folder beside the game instead of inside it.
static func more() -> String: return ProjectSettings.globalize_path("res://").path_join("../places_more/").simplify_path() + "/" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("places") + "/"
static func path_of(id: String, ext: String) -> String:
	if not Web.on() and ext != "_map.jpg" and _index.get(id, {}).get("more", false): return more() + id + ext
	return Web.DIR + id + ext if Web.on() and ext != "_map.jpg" else (MADE if _index.get(id, {}).get("made", false) else DIR) + id + ext
static var _pics := {}
static func picture(id: String) -> Texture2D:
	if not _pics.has(id): var f := path_of(id, "_map.jpg"); _pics[id] = ImageTexture.create_from_image(Image.load_from_file(f)) if f.begins_with("user") else load(f)
	return _pics[id]
## The built place that contains a point, or "".
static func at_latlon(ll: Vector2) -> String:
	var best := ""; var bd := INF
	for id in index(): var e: Dictionary = _index[id]; var d := maxf(absf(ll.x - e.lat) * 110574.0, absf(ll.y - e.lon) * 111320.0 * cos(deg_to_rad(e.lat))); if d < float(e.R) - 25 and d < bd: bd = d; best = id
	return best
func from_latlon(ll: Vector2) -> Vector3: return Vector3((ll.y - head.lon) * 111320.0 * cos(deg_to_rad(head.lat)), 0, (head.lat - ll.x) * 110574.0)

static func load_place(n: String) -> Place:
	var p := Place.new(); var f := FileAccess.open(path_of(n, ".place"), FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "IVP1": push_error("Place file missing or damaged: " + n); return null
	p.head = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8()); var base := f.get_position(); var s: Dictionary = p.head.sec
	var raw := func(k: String) -> PackedByteArray:
		var q: Array = s[k]
		if q[1] == 0: return PackedByteArray()
		f.seek(base + int(q[0])); return f.get_buffer(int(q[1])).decompress(int(q[2]), FileAccess.COMPRESSION_DEFLATE)
	p.id = n; p.R = p.head.R; p.CH = p.head.chunk; p.nc = int(p.head.nc); p.G = p.head.grid; p.N = int(p.head.n); p.sea = p.head.sea
	p.h = raw.call("h").to_float32_array(); p.land = raw.call("land"); p.far = raw.call("far").to_float32_array()
	p.road = raw.call("road").to_vector3_array(); p.walk = raw.call("walk").to_vector3_array(); p.path = raw.call("path").to_vector3_array(); p.water = raw.call("water").to_vector3_array()
	p.kerb = raw.call("kerb").to_float32_array(); p.trees = raw.call("tree").to_float32_array(); p.bi = raw.call("bi").to_int32_array(); p.bf = raw.call("bf").to_float32_array(); p.bv = raw.call("bv").to_vector2_array(); p.be = raw.call("be"); p.ei = raw.call("ei").to_int32_array(); p.ep = raw.call("ep").to_vector3_array()
	for k in ["road", "walk", "path", "water", "kerb", "tree", "bld", "apron"]: if s.has("i_" + k): p.ix[k] = raw.call("i_" + k).to_int32_array()
	if s.has("apron"): p.apron = raw.call("apron").to_vector3_array()
	for l in p.head.landmarks: if l.has("axis"):          # an open view: no trees between the garden gate and the monument
		for i in range(0, p.trees.size(), 5): if absf(p.trees[i] - l.p[0]) < l.axis[0] and p.trees[i + 2] - l.p[2] > 0 and p.trees[i + 2] - l.p[2] < l.axis[1]: p.trees[i + 4] = 0.0
	p._harden(); p._graph(); p._lift_streets(); p._join_bridges(); p._low_decks(); BusStand.plan(p); Civic.plan(p); OwnPlaces.plan(p); return p
## Nothing grows on runways, tracks and platforms.
func _harden() -> void:
	hard.resize(N * N); var F := func(v: Vector3) -> Vector2: return Vector2((v.x + R) / G, (v.z + R) / G)
	for i in range(0, apron.size() - 2, 3):
		var t: Array[Vector2] = [F.call(apron[i]), F.call(apron[i + 1]), F.call(apron[i + 2])]
		for z in range(maxi(0, floori(minf(t[0].y, minf(t[1].y, t[2].y)))), mini(N - 1, ceili(maxf(t[0].y, maxf(t[1].y, t[2].y)))) + 1):
			var lo := INF; var hi := -INF
			for e in 3:
				var a := t[e]; var b := t[(e + 1) % 3]; var u0 := clampf(z - 0.6, minf(a.y, b.y), maxf(a.y, b.y)); var u1 := clampf(z + 0.6, minf(a.y, b.y), maxf(a.y, b.y)); if absf(u0 - z) > 0.61 or absf(u1 - z) > 0.61: continue
				for u in [u0, u1]: var x := a.x if absf(b.y - a.y) < 0.001 else lerpf(a.x, b.x, (u - a.y) / (b.y - a.y)); lo = minf(lo, x); hi = maxf(hi, x)
				if absf(b.y - a.y) < 0.001: lo = minf(lo, b.x); hi = maxf(hi, b.x)
			if lo < INF: for x in range(clampi(floori(lo), 0, N - 1), clampi(ceili(hi), 0, N - 1) + 1): hard[z * N + x] = 16
	var st: Array = (head.get("facilities", []) as Array).filter(func(q): return q.t == "rail")
	for l in head.get("rails", []):
		if l.k == "metro": continue
		for i in range(3, l.p.size() - 2, 3):
			var a := Vector3(l.p[i - 3], 0, l.p[i - 1]); var b := Vector3(l.p[i], 0, l.p[i + 2]); var n := ceili(a.distance_to(b) / G) + 1
			for k in n:
				var c := a.lerp(b, float(k) / n); var w := 2 if st.any(func(q): return Vector2(q.c[0] - c.x, q.c[1] - c.z).length() < 170) else 1; var o: Vector2 = F.call(c)
				for x in range(-w, w + 1): for z in range(-w, w + 1): hard[clampi(roundi(o.y) + z, 0, N - 1) * N + clampi(roundi(o.x) + x, 0, N - 1)] = 16

func _graph() -> void:
	elen.resize(ei.size() / 8)
	for e in elen.size():
		var o := e * 8; var a := ei[o]; var b := ei[o + 1]; var s := ei[o + 2]; var n := ei[o + 3]; var l := 0.0
		for i in range(s, s + n):
			if i > s: l += ep[i].distance_to(ep[i - 1])
			var c := Vector2i(floori(ep[i].x / 50), floori(ep[i].z / 50))
			if not grid.has(c): grid[c] = PackedInt32Array()
			if not e in grid[c]: grid[c].append(e)
		elen[e] = maxf(l, 0.1)
		if not nodes.has(a): nodes[a] = PackedInt32Array(); npos[a] = ep[s]
		if not nodes.has(b): nodes[b] = PackedInt32Array(); npos[b] = ep[s + n - 1]
		nodes[a].append(e * 2); nodes[b].append(e * 2 + 1)

## Water cut into the ground sometimes ate into a street running beside it. The ground under such a street goes back up to the street.
func _lift_streets() -> void:
	for e in elen.size():
		if ebridge(e) or ecls(e) > 8 or ecls(e) == 0: continue
		var o := ei[e * 8 + 2]; var reach := ewidth(e) / 2 + G * 0.8
		for i in range(o, o + ei[e * 8 + 3] - 1):
			var a := ep[i]; var b := ep[i + 1]; if a.y - height(a.x, a.z) < 0.35 and b.y - height(b.x, b.z) < 0.35: continue
			var A := Vector2(a.x, a.z); var B := Vector2(b.x, b.z)
			for z in range(maxi(0, floori((minf(a.z, b.z) - reach + R) / G)), mini(N - 1, ceili((maxf(a.z, b.z) + reach + R) / G)) + 1):
				for x in range(maxi(0, floori((minf(a.x, b.x) - reach + R) / G)), mini(N - 1, ceili((maxf(a.x, b.x) + reach + R) / G)) + 1):
					var q := Vector2(x * G - R, z * G - R); var w := Geometry2D.get_closest_point_to_segment(q, A, B); if w.distance_to(q) > reach: continue
					var y := lerpf(a.y, b.y, A.distance_to(w) / maxf(A.distance_to(B), 0.01)) - 0.03; if h[z * N + x] < y: h[z * N + x] = y; lifted += 1
var lifted := 0
## Bridge decks meet the street at both ends, and never run below the ground.
func _join_bridges() -> void:
	for e in elen.size():
		if not ebridge(e): continue
		var o := ei[e * 8 + 2]; var n := ei[e * 8 + 3]; var d := [0.0, 0.0]
		for k in 2:
			var nd := enode(e, k); var p := ep[o if k == 0 else o + n - 1]; var land := false; for q in nodes[nd]: if not ebridge(q / 2) and ecls(q / 2) <= 11: land = true
			var step := height(p.x, p.z) - p.y; if land and absf(step) < 1.8: d[k] = step
		var s := 0.0; var L := elen[e]
		for i in range(o, o + n):
			if i > o: s += Vector2(ep[i].x - ep[i - 1].x, ep[i].z - ep[i - 1].z).length()
			ep[i].y = maxf(ep[i].y + d[0] * clampf(1 - s / 14.0, 0, 1) + d[1] * clampf(1 - (L - s) / 14.0, 0, 1), height(ep[i].x, ep[i].z) - 0.02)

## Streets that run under a ramp too low to drive below. Traffic stays out of them.
var low := {}
func _low_decks() -> void:
	for e in elen.size():
		if not ebridge(e): continue
		var o := ei[e * 8 + 2]; var w := ewidth(e) / 2
		for i in range(o, o + ei[e * 8 + 3] - 1):
			var a := ep[i]; var b := ep[i + 1]; var m := ceili(a.distance_to(b) / 5.0)
			for k in m:
				var p := a.lerp(b, (k + 0.5) / m); var q := Vector2(p.x, p.z)
				for x in grid.get(Vector2i(floori(p.x / 50), floori(p.z / 50)), []):
					if x == e or low.has(x) or ecls(x) > 8 or ecls(x) == 0: continue
					var s := ei[x * 8 + 2]; var reach := w + ewidth(x) / 2 - 0.3
					for j in range(s, s + ei[x * 8 + 3] - 1):
						var A := Vector2(ep[j].x, ep[j].z); var B := Vector2(ep[j + 1].x, ep[j + 1].z); var c := Geometry2D.get_closest_point_to_segment(q, A, B); if c.distance_to(q) > reach: continue
						var gap := p.y - lerpf(ep[j].y, ep[j + 1].y, A.distance_to(c) / maxf(A.distance_to(B), 0.01)); if gap > 0.6 and gap < 3.2: low[x] = true; break
func span(k: String, c: Vector2i) -> Vector2i: var q: PackedInt32Array = ix[k]; var i := (c.y * nc + c.x) * 2; return Vector2i(q[i], q[i + 1]) if has_chunk(c) else Vector2i.ZERO
func chunk_of(p: Vector3) -> Vector2i: return Vector2i(floori((p.x + R) / CH), floori((p.z + R) / CH))
func has_chunk(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < nc and c.y < nc
func clamp_pos(p: Vector3) -> Vector3: var m := R - 6; return Vector3(clampf(p.x, -m, m), p.y, clampf(p.z, -m, m))

## Ground height on the drawn triangles.
func height(x: float, z: float) -> float:
	var u := clampf((x + R) / G, 0, N - 1.001); var v := clampf((z + R) / G, 0, N - 1.001); var i := int(u); var j := int(v); u -= i; v -= j
	var a := h[j * N + i]; var d := h[(j + 1) * N + i + 1]
	if u >= v: var b := h[j * N + i + 1]; return a + u * (b - a) + v * (d - b)
	var c := h[(j + 1) * N + i]; return a + v * (c - a) + u * (d - c)
func land_at(x: float, z: float) -> int: var i := clampi(roundi((z + R) / G), 0, N - 1) * N + clampi(roundi((x + R) / G), 0, N - 1); return land[i] | hard[i]
func normal(x: float, z: float) -> Vector3: return Vector3(height(x - 1, z) - height(x + 1, z), 2, height(x, z - 1) - height(x, z + 1)).normalized()

# --- streets ------------------------------------------------------------------
func ecls(e: int) -> int: return ei[e * 8 + 4]
func ewidth(e: int) -> float: return ei[e * 8 + 5] * 0.01
func ebridge(e: int) -> bool: return ei[e * 8 + 6] & 1 != 0
func eoneway(e: int) -> bool: return ei[e * 8 + 6] & 2 != 0
func epaved(e: int) -> bool: return ei[e * 8 + 6] & 4 != 0
func ename(e: int) -> String: return head.names[ei[e * 8 + 7]]
func enode(e: int, end: int) -> int: return ei[e * 8 + end]
## Point and direction at distance s along edge e. dir -1 walks it backwards.
func along(e: int, s: float, dir := 1) -> Array:
	var o := ei[e * 8 + 2]; var n := ei[e * 8 + 3]; s = clampf(s, 0, elen[e])
	if dir < 0: s = elen[e] - s
	for i in range(o, o + n - 1):
		var d := ep[i].distance_to(ep[i + 1])
		if s <= d or i == o + n - 2: var t := (ep[i + 1] - ep[i]) / maxf(d, 0.001); return [ep[i] + t * minf(s, d), t * dir]
		s -= d
	return [ep[o], Vector3.FORWARD]
## Nearest street to p: [edge, distance along, distance away]. mx = highest street class to accept.
func nearest(p: Vector3, mx := 8, reach := 2) -> Array:
	var best := [-1, 0.0, 1e9]; var c := Vector2i(floori(p.x / 50), floori(p.z / 50)); var q := Vector2(p.x, p.z); var seen := {}
	for r in reach + 1:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r: continue
				for e in grid.get(c + Vector2i(x, z), []):
					if seen.has(e) or ecls(e) > mx: continue
					seen[e] = true; var s := 0.0; var o := ei[e * 8 + 2]
					for i in range(o, o + ei[e * 8 + 3] - 1):
						var a := Vector2(ep[i].x, ep[i].z); var b := Vector2(ep[i + 1].x, ep[i + 1].z); var w := Geometry2D.get_closest_point_to_segment(q, a, b); var d := w.distance_to(q)
						if d < best[2]: best = [e, s + ep[i].distance_to(ep[i + 1]) * (a.distance_to(w) / maxf(a.distance_to(b), 0.001)), d]
						s += ep[i].distance_to(ep[i + 1])
		if best[0] >= 0 and best[2] < r * 50: break
	return best
## Is p on the surface of any motor road, other than edge skip? Keeps poles, trees and parked vehicles out of side streets.
func on_road(p: Vector3, margin := 0.0, skip := -1, bridges := false) -> bool:
	var q := Vector2(p.x, p.z); var c := Vector2i(floori(p.x / 50), floori(p.z / 50)); var seen := {skip: true}
	for x in range(c.x - 1, c.x + 2):
		for z in range(c.y - 1, c.y + 2):
			for e in grid.get(Vector2i(x, z), []):
				if seen.has(e) or ecls(e) > 8 or ebridge(e) and not bridges: continue
				seen[e] = true; var o := ei[e * 8 + 2]; var lim := ewidth(e) / 2 + margin
				for i in range(o, o + ei[e * 8 + 3] - 1): if Geometry2D.get_closest_point_to_segment(q, Vector2(ep[i].x, ep[i].z), Vector2(ep[i + 1].x, ep[i + 1].z)).distance_to(q) < lim: return true
	return false
## Any street, lane or footpath: grass keeps off it.
func paved(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for e in grid.get(Vector2i(floori(p.x / 50), floori(p.z / 50)), []):
		var o := ei[e * 8 + 2]; var lim := ewidth(e) / 2 + (2.9 if ecls(e) <= 8 else 0.25)
		for i in range(o, o + ei[e * 8 + 3] - 1): if Geometry2D.get_closest_point_to_segment(q, Vector2(ep[i].x, ep[i].z), Vector2(ep[i + 1].x, ep[i + 1].z)).distance_to(q) < lim: return true
	return false
## How many building corners of chunk k lie within r of w.
func corners_near(k: Vector2i, w: Vector2, r: float) -> int:
	var sp := span("bld", k); var c := 0
	for q in range(sp.x, sp.x + sp.y): for i in range(bi[q * 6], bi[q * 6] + bi[q * 6 + 1]): if bv[i].distance_squared_to(w) < r * r: c += 1
	return c
## The way on foot from a to b along the streets, as points on the road.
var _star: AStar3D
func route(a: Vector3, b: Vector3) -> PackedVector3Array:
	if not _star:
		_star = AStar3D.new(); _star.reserve_space(nodes.size()); for n in nodes: _star.add_point(n, npos[n])
		for e in elen.size(): if ecls(e) > 0 and ecls(e) <= 11 and enode(e, 0) != enode(e, 1): _star.connect_points(enode(e, 0), enode(e, 1))
	var o := PackedVector3Array(); var s := nearest(a, 11, 4); var t := nearest(b, 11, 6); if s[0] < 0 or t[0] < 0: return o
	if s[0] == t[0]: return PackedVector3Array([along(s[0], s[1])[0], along(t[0], t[1])[0]])
	var best := PackedInt64Array(); var bl := INF; var s_end := 0; var t_end := 0
	for i in 2:
		for j in 2:
			var ids := _star.get_id_path(enode(s[0], i), enode(t[0], j)); if ids.is_empty(): continue
			var l: float = (s[1] if i == 0 else elen[s[0]] - s[1]) + (t[1] if j == 0 else elen[t[0]] - t[1]); for k in range(1, ids.size()): l += npos[ids[k]].distance_to(npos[ids[k - 1]])
			if l < bl: bl = l; best = ids; s_end = i; t_end = j
	if best.is_empty(): return o
	_part(o, s[0], s[1], 0.0 if s_end == 0 else elen[s[0]])
	for k in range(1, best.size()):
		var pick := -1; for q in nodes[best[k - 1]]: if enode(q / 2, 1 - q % 2) == best[k] and ecls(q / 2) > 0 and ecls(q / 2) <= 11 and (pick < 0 or elen[q / 2] < elen[pick / 2]): pick = q
		if pick >= 0: _part(o, pick / 2, 0.0 if pick % 2 == 0 else elen[pick / 2], elen[pick / 2] if pick % 2 == 0 else 0.0)
	_part(o, t[0], 0.0 if t_end == 0 else elen[t[0]], t[1]); return o
func _part(o: PackedVector3Array, e: int, s0: float, s1: float) -> void:      # the bends of edge e between two distances along it
	var k := ei[e * 8 + 2]; var n := ei[e * 8 + 3]; var pts := [along(e, s0)[0]]; var s := 0.0; var mid := []
	for i in range(k + 1, k + n - 1): s += ep[i].distance_to(ep[i - 1]); if s > minf(s0, s1) + 0.5 and s < maxf(s0, s1) - 0.5: mid.append(ep[i])
	if s1 < s0: mid.reverse()
	pts.append_array(mid); pts.append(along(e, s1)[0]); for q in pts: if o.is_empty() or o[-1].distance_to(q) > 0.3: o.append(q)
func street_name(p: Vector3) -> String:
	var b := nearest(p, 9, 1)
	if b[0] >= 0 and ename(b[0]) != "" and b[2] < 40: return ename(b[0])
	return head.area
## A safe standing spot beside the street nearest to p.
func roadside(p: Vector3, side := 1.0, extra := 0.8) -> Vector3:
	var b := nearest(p, 8, 4)
	if b[0] < 0: return Vector3(p.x, height(p.x, p.z), p.z)
	var a := along(b[0], b[1]); var n: Vector3 = a[1].cross(Vector3.UP).normalized() * side; var q: Vector3 = a[0] + n * (ewidth(b[0]) / 2 + extra); q.y = height(q.x, q.z) + 0.16; return q
func latlon(p: Vector3) -> Vector2: return Vector2(head.lat - p.z / 110574.0, head.lon + p.x / (111320.0 * cos(deg_to_rad(head.lat))))
