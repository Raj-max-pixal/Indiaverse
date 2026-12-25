class_name OwnPlaces extends Node3D
## What the game itself adds to every town, each with its golden sign: a mall, a theatre, a park, a beach corner or a lake side,
## the secret dealer, a garage you can drive into and a yard that buys vehicles. The ground is found once when a place is loaded.
## p.head.own: [x, y, z, yaw, kind, half width, half depth, street edge, distance along it, side], the same order as head.civic.
const GROUND := {"garage": [17.0, 15.0], "vyard": [20.0, 15.0], "park": [24.0, 18.0], "lake": [24.0, 18.0]}
const NAMES := {"mall": ["Vaanavil Mall", "Malar Square Mall", "Thamarai Centre Mall"], "cinema": ["Nilavu Theatre", "Minmini Theatre", "Rajathi Talkies"], "park": ["Kuyil Park", "Mayil Poonga", "Vaazhai Park"], "lake": ["Thamarai Lake Side", "Neelam Lake Side", "Alli Lake Side"],
	"beach": ["Muthu Beach Corner", "Sangu Beach Corner"], "garage": ["Vegam Drive-in Garage", "Thunder Drive-in Garage", "Pattarai Drive-in Garage"], "vyard": ["Kaasu Vehicle Yard", "Rolling Money Yard", "Pazhaya Vandi Yard"]}
const TITLE := {"mall": "Shopping mall", "cinema": "Theatre", "park": "Park", "lake": "Lake side", "beach": "Beach corner", "garage": "Drive-in garage", "vyard": "Yard that buys vehicles", "dealer": "Secret dealer"}
const SIGN := {"lake": "beach", "garage": "workshop", "vyard": "yard"}      # which picture a kind uses, when it is not its own name
var main: Node
var at := {}                     # kind -> {n, p, yaw, node}
var near_ := {}
static func name_of(id: String, k: String) -> String: var a: Array = NAMES[k]; return a[absi(hash(id + k)) % a.size()]

# --- where they stand -----------------------------------------------------------------------------------------------
static func plan(P: Place) -> void:
	var out: Array = []; P.head["own"] = out; if P.head.kind == "ruins" or not P.head.has("spawn"): return
	var B := Doors.baked(P.id); if B.has("own") and int(B.get("n", -1)) == P.elen.size(): for b in B.own: out.append(b); _flat(P, b)
	if B.has("own") and int(B.get("n", -1)) == P.elen.size(): return
	var c := Vector2(P.head.spawn[0], P.head.spawn[2]); var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + 977; var L: Array = []
	for e in P.elen.size():
		var k := P.ecls(e); if k < 1 or k > 7 or P.ebridge(e) or P.elen[e] < 14 or P.ewidth(e) < 3.6 or P.low.has(e): continue
		var s := 7.0 + r.randf() * 3.0
		while s < P.elen[e] - 6.0:
			var a := P.along(e, s); var d := Vector2(a[0].x, a[0].z).distance_to(c); if d < 2200: for side in [-1.0, 1.0]: L.append([d + r.randf() * 90.0, d, e, s, side])
			s += 6.0
	L.sort_custom(func(a, b): return a[0] < b[0]); var near: Array = [[c, 7.0]]
	for f in P.head.get("facilities", []): near.append([Vector2(f.p[0] + sin(f.yaw) * 1.5, f.p[2] + cos(f.yaw) * 1.5), 3.0]); if f.has("bays"): near.append([Vector2(f.bays[1], f.bays[3]), 24.0])
	for b in P.head.get("stops", []): near.append([Vector2(b[0], b[2]), 4.0])
	for l in P.head.get("landmarks", []): near.append([Vector2(l.p[0], l.p[2]), 22.0])
	var taken: Array = (P.head.get("civic", []) as Array).duplicate()
	for kind: String in GROUND:
		if kind == "lake" and P.sea and not beach_at(P).is_empty(): continue
		var done := false
		for size: float in [1.0, 0.82, 0.68]:      # an old town has little free ground: then a smaller one
			var W: float = GROUND[kind][0] * (size if kind != "garage" else maxf(size, 0.8)); var D: float = GROUND[kind][1] * (size if kind != "garage" else maxf(size, 0.8))
			for q in L:
				if q[1] < (45.0 if kind != "garage" else 60.0) or P.elen[q[2]] < W * 0.6: continue
				var a := P.along(q[2], q[3]); var t: Vector3 = a[1]; var n := t.cross(Vector3.UP).normalized() * float(q[4]); var m: Vector3 = a[0] + n * (P.ewidth(q[2]) / 2 + 2.4 + D / 2)
				if out.any(func(b): return Vector2(b[0] - m.x, b[2] - m.z).length() < 40.0) or Vector2(m.x, m.z).distance_to(c) < W: continue
				if maxf(absf(m.x), absf(m.z)) > P.R - 25 or Nav.at(P, m) >= 0 or Nav.at(P, m + t * W * 0.4) >= 0 or Nav.at(P, m - t * W * 0.4) >= 0 or P.on_road(m, 2.0) or not Civic._fits(P, m, t, n, W, D, q[2], near, taken) or _rail(P, m, Vector2(W, D).length() / 2): continue
				var y := P.height((a[0] + n * (P.ewidth(q[2]) / 2 + 1.5)).x, (a[0] + n * (P.ewidth(q[2]) / 2 + 1.5)).z)
				var b := [m.x, y, m.z, atan2(-n.x, -n.z), kind, W / 2, D / 2, q[2], q[3], q[4]]; out.append(b); taken.append(b); _flat(P, b); done = true; break
			if done: break
static func _rail(P: Place, m: Vector3, r: float) -> bool:
	for l in P.head.get("rails", []):
		for i in range(3, l.p.size() - 2, 3): if Geometry2D.get_closest_point_to_segment(Vector2(m.x, m.z), Vector2(l.p[i - 3], l.p[i - 1]), Vector2(l.p[i], l.p[i + 2])).distance_to(Vector2(m.x, m.z)) < r + 5.0: return true
	for w in P.head.get("runways", []): if Geometry2D.get_closest_point_to_segment(Vector2(m.x, m.z), Vector2(w.a[0], w.a[2]), Vector2(w.b[0], w.b[2])).distance_to(Vector2(m.x, m.z)) < r + 60.0: return true
	return false
## The ground inside is made level with the footpath, trees go, and no grass grows through the floor.
static func _flat(P: Place, b: Array) -> void:
	var bs := Basis(Vector3.UP, b[3]).inverse(); var R: float = Vector2(b[5], b[6]).length() + 2.0
	for i in range(0, P.trees.size(), 5): if absf(P.trees[i] - b[0]) < R and absf(P.trees[i + 2] - b[2]) < R: var v := bs * Vector3(P.trees[i] - b[0], 0, P.trees[i + 2] - b[2]); if absf(v.x) < b[5] + 0.6 and absf(v.z) < b[6] + 0.6: P.trees[i + 4] = 0.0
	for x in range(maxi(0, floori((b[0] - R + P.R) / P.G)), mini(P.N - 1, ceili((b[0] + R + P.R) / P.G)) + 1):
		for z in range(maxi(0, floori((b[2] - R + P.R) / P.G)), mini(P.N - 1, ceili((b[2] + R + P.R) / P.G)) + 1):
			var v := bs * Vector3(x * P.G - P.R - b[0], 0, z * P.G - P.R - b[2]); if absf(v.x) > b[5] + 2.2 or v.z < -b[6] - 2.2 or v.z > b[6] + 0.4: continue
			P.h[z * P.N + x] = b[1] - 0.02; P.hard[z * P.N + x] = 16
## A dry flat piece of sand near the water, not far from the start: [place, way to the sea], or [].
static var _beach := {}
static func beach_at(P: Place) -> Array:
	if _beach.has(P.id): return _beach[P.id]
	var B := Doors.baked(P.id); if B.has("sand"): var q: Array = B.sand; _beach[P.id] = [Vector3(q[0], q[1], q[2]), Vector3(q[3], 0, q[4])] if q.size() > 0 else []; return _beach[P.id]
	_beach[P.id] = []; if not P.sea: return []
	var c := Vector2(P.head.spawn[0], P.head.spawn[2]); var best := []; var bs := INF
	for x in range(-int(P.R / 12) + 5, int(P.R / 12) - 4):
		for z in range(-int(P.R / 12) + 5, int(P.R / 12) - 4):
			var p := Vector3(x * 12.0, 0, z * 12.0); var d := Vector2(p.x, p.z).distance_to(c); if d >= bs: continue
			var y := P.height(p.x, p.z); if y < 0.55 or y > 2.6 or P.normal(p.x, p.z).y < 0.985: continue
			var sea := Vector3.ZERO; for k in 8: var o := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)); if P.height(p.x + o.x * 26, p.z + o.z * 26) < -0.3: sea += o
			if sea.length() < 1.2: continue
			var ok := true; for k in 8: var q := p + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * 8.0; if Nav.at(P, q) >= 0 or P.on_road(q, 1.0) or P.height(q.x, q.z) < 0.1: ok = false; break
			if ok and Nav.at(P, p) < 0: p.y = y; best = [p, sea.normalized()]; bs = d
	_beach[P.id] = best; return best
## Mall and theatre stand in real, large houses. Called after the other shops found their doors.
static func doors(P: Place, life: Life) -> void:
	var F: Array = P.head.facilities
	for k: String in ["mall", "cinema"]:
		var best := {}; for d in life.doors(16, 60.0, 900.0, 401 if k == "mall" else 402, 6000.0): if best.is_empty() or _score(d) > _score(best): best = d
		if best.is_empty(): for d in life.doors(3, 20.0, 2600.0, 403, 9000.0): if best.is_empty(): best = d
		if not best.is_empty(): F.append({"t": k, "n": name_of(P.id, k), "p": best.p, "yaw": best.yaw, "c": best.c, "guess": 1, "venue": true, "own": true})
	for f in F: if f.t == "dealer" and f.get("venue", false): f["own"] = true
static func _score(d: Dictionary) -> float: return minf(d.area, 1500.0) / 1500.0 - d.far / 1400.0
## All of them in one list for maps and search: {t, n, p, own}.
static func list(P: Place) -> Array:
	var o := []; for f in P.head.get("facilities", []): if f.get("own", false): o.append({"t": f.t, "n": f.n, "p": f.p, "own": true, "yaw": f.yaw})
	for b in P.head.get("own", []): o.append({"t": b[4], "n": name_of(P.id, b[4]), "p": [b[0] + sin(b[3]) * (b[6] + 0.6), b[1], b[2] + cos(b[3]) * (b[6] + 0.6)], "own": true, "yaw": b[3]})
	var s := beach_at(P); if s.size() > 0: o.append({"t": "beach", "n": name_of(P.id, "beach"), "p": [s[0].x, s[0].y, s[0].z], "own": true, "yaw": 0.0})
	return o
