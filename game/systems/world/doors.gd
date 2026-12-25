class_name Doors
## Can a person really walk from the street to this door? Buildings of the map, the town's own halls and lakes are in the way; so is a wall with no gap.
const STEP := 0.6
const FAR := 70.0
## Solid things that are not in the list of buildings: what the town builds beside the street.
static func _solid(P: Place, near_: Vector3) -> Array:
	return ((P.head.get("civic", []) as Array) + (P.head.get("own", []) as Array)).filter(func(b): return not b[4] in ["bridge", "toll", "subway", "mural", "fountain"] and absf(b[0] - near_.x) < FAR + 24 and absf(b[2] - near_.z) < FAR + 24)
static func _shut(P: Place, q: Vector3, solid: Array) -> bool:
	if Nav.at(P, q) >= 0: return true
	for b in solid: if Civic._in_box(b, q.x, q.z, 0.15): return true
	return false
static func _open(P: Place, q: Vector3, solid: Array) -> bool:
	for o in [Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]: if _shut(P, q + o, solid): return false
	return true
static func _street(P: Place, q: Vector3) -> bool:
	var v := Vector2(q.x, q.z)
	for e in P.grid.get(Vector2i(floori(q.x / 50), floori(q.z / 50)), []):
		if P.ecls(e) < 1 or P.ecls(e) > 11 or P.ebridge(e): continue
		var o := P.ei[e * 8 + 2]; var lim := P.ewidth(e) / 2 + 0.3
		for i in range(o, o + P.ei[e * 8 + 3] - 1): if Geometry2D.get_closest_point_to_segment(v, Vector2(P.ep[i].x, P.ep[i].z), Vector2(P.ep[i + 1].x, P.ep[i + 1].z)).distance_to(v) < lim: return true
	return false
## "" when the door can be reached, otherwise what is wrong. at: the door, yaw: the way it looks.
static func why(P: Place, at: Vector3, yaw: float) -> String:
	var out := Vector3(sin(yaw), 0, cos(yaw)); var solid := _solid(P, at); var from := Vector3.INF
	for d: float in [1.3, 1.0, 0.7, 1.6]: if _open(P, at + out * d, solid): from = at + out * d; break
	if from == Vector3.INF: return "no room before the door"
	if P.sea and P.height(from.x, from.z) < 0.2: return "in the water"
	var todo := [Vector2i.ZERO]; var seen := {Vector2i.ZERO: true}; var k := 0
	while k < todo.size() and todo.size() < 24000:
		var c: Vector2i = todo[k]; k += 1; var q := from + Vector3(c.x, 0, c.y) * STEP; if _street(P, q): return ""
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m: Vector2i = c + n; if seen.has(m): continue
			seen[m] = true; if Vector2(m).length() * STEP > FAR: continue
			var w := from + Vector3(m.x, 0, m.y) * STEP; if _open(P, w, solid) and absf(P.height(w.x, w.z) - P.height(q.x, q.z)) < 0.75: todo.append(m)
	return "walled in"
## Cheap first look, for picking among many: free step outside, and nothing between it and the street.
static func straight(P: Place, at: Vector3, yaw: float, to: Vector3) -> bool:
	var a := at + Vector3(sin(yaw), 0, cos(yaw)) * 1.2; var solid := _solid(P, at); var n := maxi(1, ceili(Vector2(to.x - a.x, to.z - a.z).length() / 0.45))
	for i in n + 1: if not _open(P, a.lerp(to, float(i) / n), solid): return false
	return true
## The closest wall of a house near by with a door place that can be reached: [place, yaw], or [].
static func other(P: Place, p: Vector3, r := 70.0) -> Array:
	var g := Nav._grid(P); var ids := {}; var k := ceili(r / Nav.CELL); var c := Vector2i(floori(p.x / Nav.CELL), floori(p.z / Nav.CELL)); var L := []; var v := Vector2(p.x, p.z)
	for x in range(-k, k + 1): for z in range(-k, k + 1): for i: int in g.get(c + Vector2i(x, z), PackedInt32Array()): ids[i] = 1
	for i: int in ids:
		var poly := Nav._poly(P, i); var mid := Vector2.ZERO; for q in poly: mid += q / poly.size()
		for j in poly.size():
			var a := poly[j]; var b := poly[(j + 1) % poly.size()]; if a.distance_to(b) < 2.8: continue
			var n := (b - a).orthogonal().normalized(); var m := (a + b) / 2; if Geometry2D.is_point_in_polygon(m + n * 0.2, poly): n = -n
			var d := m + n * 0.7; L.append([d.distance_to(v), d, atan2(n.x, n.y)])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for q in L.slice(0, 160 if r < 100 else 700):
		var at := Vector3(q[1].x, P.height(q[1].x, q[1].y), q[1].y); if P.on_road(at, 0.2) or (P.head.facilities as Array).any(func(f): return Vector2(f.p[0], f.p[2]).distance_to(q[1]) < 3.0): continue
		if why(P, at, q[2]) == "": return [at, q[2]]
	return []
# --- worked out once for the towns that come with the game (tests/night_world.gd, part w_bake) ---------------------
const FILE := "res://data/own.json"
static var raw := false
static var _data := {}
static func baked(id: String) -> Dictionary:
	if raw: return {}
	if _data.is_empty(): var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null; _data = j if j is Dictionary else {"-": {}}
	return _data.get(id, {})
static func mend(P: Place) -> void:
	for q in baked(P.id).get("fix", []):
		for f in P.head.facilities: if absf(f.p[0] - q[0]) < 0.6 and absf(f.p[2] - q[1]) < 0.6: f.p = [q[2], q[3], q[4]]; f.yaw = q[5]; f.erase("front"); break
