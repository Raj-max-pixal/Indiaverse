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
var at := {}                     # kind -> what was built
static func name_of(id: String, k: String) -> String: var a: Array = NAMES[k]; return a[absi(hash(id + k)) % a.size()]

# --- where they stand -----------------------------------------------------------------------------------------------
static func plan(P: Place) -> void:
	var out: Array = []; P.head["own"] = out; if not P.head.has("spawn"): return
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
	for l in P.head.get("landmarks", []): near.append([Vector2(l.p[0], l.p[2]), 22.0 if P.head.kind != "ruins" else 60.0])      # old temples keep their quiet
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

# --- what stands there ----------------------------------------------------------------------------------------------
## Everything is built only when somebody comes near, one thing at a time.
func open(P: Place) -> void:
	for c in get_children(): c.queue_free()
	at.clear(); _todo.clear(); drive = null; yard = null
	for b in P.head.get("own", []): _todo.append([Vector3(b[0], b[1], b[2]), b[4], b])
	var s := beach_at(P); if s.size() > 0: _todo.append([s[0], "beach", [s[0].x, s[0].y, s[0].z, atan2(s[1].x, s[1].z), "beach", 9.0, 9.0]])
	for f in P.head.get("facilities", []): if f.get("own", false): _todo.append([Vector3(f.p[0], f.p[1], f.p[2]), f.t, f])
var _todo: Array = []
var _wait := 0.3
var drive: DriveIn = null
var yard: OwnYard = null
func _process(dt: float) -> void:
	_wait -= dt; if _wait > 0 or _todo.is_empty() or World.P == null or main.state == main.LOADING: return
	_wait = 0.35; var p: Vector3 = main.player.global_position if not main.fly.on else main.fly.spot; if main.life.room: return
	for q in _todo: if Vector2(q[0].x - p.x, q[0].z - p.z).length() < (650.0 if q[1] == "mall" else 260.0): _todo.erase(q); _build(q); return
func _build(q: Array) -> void:
	var k: String = q[1]; if k in ["mall", "cinema", "dealer"]: _front(k, q[2]); return
	var b: Array = q[2]; var s := Fair.Site.new(); s.kind = "own_" + k; s.r = Vector2(b[5], b[6]).length(); s.fair = main.fair; s.position = q[0]; s.rotation.y = b[3]; s.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(s); at[k] = s
	match k:
		"park": _park(s, b[5], b[6])
		"lake": _lake(s, b[5], b[6])
		"beach": _sand(s)
		"garage": drive = DriveIn.new(); drive.main = main; drive.s = s; drive.half = Vector2(b[5], b[6]); s.add_child(drive); drive.build(name_of(World.P.id, k))
		"vyard": yard = OwnYard.new(); yard.main = main; yard.s = s; yard.half = Vector2(b[5], b[6]); s.add_child(yard); yard.build(name_of(World.P.id, k))
	if k != "beach": apron(s, b)
	badge(self, k, s.to_global(Vector3(0, 7.6 if k != "beach" else 5.4, 0.0 if k == "beach" else b[6])), 260.0, 0.0105)
## The golden sign in the air, always turned to you.
static func badge(to: Node3D, k: String, p: Vector3, far: float, px: float) -> void:
	var g := Sprite3D.new(); g.texture = Signs.gold(k); g.billboard = BaseMaterial3D.BILLBOARD_ENABLED; g.pixel_size = px; g.shaded = false; g.visibility_range_end = far; g.no_depth_test = false; g.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; to.add_child(g); g.global_position = p
## Paving from the front of the ground down to the street.
static func apron(s: Node3D, b: Array) -> void:
	var m := MeshBuilder.new(); var o := s.global_transform; var w: float = minf(b[5], 3.6 if b[4] in ["garage", "vyard"] else 2.0); var n := 4
	for i in n:
		var z0: float = b[6] + i * 0.62; var z1 := z0 + 0.62; var q := []; for v in [[-w, z1], [w, z1], [w, z0], [-w, z0]]: var g := o * Vector3(v[0], 0, v[1]); q.append(Vector3(v[0], World.P.height(g.x, g.z) - o.origin.y + 0.05, v[1]))
		m.quad("concrete", q[0], q[1], q[2], q[3], Color(0.62, 0.61, 0.58))
	put(s, m, 90)
static func put(s: Node3D, m: MeshBuilder, far := 160.0) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m.commit(); i.visibility_range_end = far; s.add_child(i); return i
static func solid(s: Node3D, boxes: Array) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 16; b.collision_mask = 0; for q in boxes: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; c.shape = x; c.position = q[0]; b.add_child(c)
	s.add_child(b)
static func text(s: Node3D, t: String, p: Vector3, w: float, h: float, col: Color, yaw := 0.0, glow := true) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 800); l.font_size = 96; l.outline_size = 0; l.modulate = col; l.shaded = not glow; l.double_sided = false; l.pixel_size = minf(h / 96.0, w / maxf(1.0, l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x)); l.position = p; l.rotation.y = yaw; l.visibility_range_end = 220; s.add_child(l); return l
func man(s: Fair.Site, x: float, z: float, yaw: float, look := "", act := "", sit := 0.0, tint := {}) -> Interior.Person: var q: Interior.Person = main.fair._man(s, x, z, yaw, look, act, sit, tint); q.position.y = 0.05; return q
func spot(s: Node3D, p: Vector3, label: String, f: Callable) -> void: var q := Fair.Spot.new(); q.label = label; q.f = f; q.position = p; s.add_child(q)
func bench(s: Node3D, m: MeshBuilder, x: float, z: float, yaw: float) -> void:
	m.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0.03, z)); for sx in [-0.75, 0.75]: m.box("metal", Vector3(sx, 0.22, 0), Vector3(0.07, 0.44, 0.42), Color(0.12, 0.13, 0.14), "fblr"); m.box("metal", Vector3(sx, 0.66, -0.22), Vector3(0.07, 0.5, 0.05), Color(0.12, 0.13, 0.14), "fblrt")
	for i in 3: m.box("wood", Vector3(0, 0.46, -0.13 + i * 0.15), Vector3(1.8, 0.04, 0.12), Color(0.50, 0.32, 0.16), "fblrtd"); if i < 2: m.box("wood", Vector3(0, 0.66 + i * 0.17, -0.19), Vector3(1.8, 0.12, 0.03), Color(0.50, 0.32, 0.16), "fblrtd")
	m.xf = Transform3D(); spot(s, Vector3(x, 0.2, z) + Vector3(sin(yaw), 0, cos(yaw)) * 0.5, "Sit down", func(): main.player.resting = ["bench", s.to_global(Vector3(x, 0.03, z)), s.global_rotation.y + yaw])
static func tree(s: Node3D, n: String, x: float, z: float, k: float) -> void: var t := MeshInstance3D.new(); t.mesh = Props.mesh(n); t.position = Vector3(x, 0, z); t.scale = Vector3.ONE * k; t.rotation.y = x * 3.1 + z; t.visibility_range_end = 170; s.add_child(t)
func _wall_low(m: MeshBuilder, w: float, d: float, gate: float, c: Color) -> Array:
	var B := []; for q in [[0, -d, w * 2, 0.24], [-w, 0, 0.24, d * 2], [w, 0, 0.24, d * 2], [-(w + gate) / 2, d, w - gate, 0.24], [(w + gate) / 2, d, w - gate, 0.24]]:
		m.box("plaster", Vector3(q[0], 0.35, q[1]), Vector3(q[2], 0.7, q[3]), c, "fblrt"); m.box("concrete", Vector3(q[0], 0.74, q[1]), Vector3(q[2] + 0.1, 0.09, q[3] + 0.1), c.darkened(0.25), "fblrtd"); B.append([Vector3(q[0], 0.5, q[1]), Vector3(q[2], 1.4, q[3])])
		var n := int(maxf(q[2], q[3]) / 1.1); for i in n: var t := (i + 0.5) / n - 0.5; m.box("rail", Vector3(q[0] + (q[2] * t if q[2] > q[3] else 0.0), 1.05, q[1] + (q[3] * t if q[3] > q[2] else 0.0)), Vector3(0.04, 0.56, 0.04), Color(0.13, 0.20, 0.15), "fblr")
		m.box("rail", Vector3(q[0], 1.33, q[1]), Vector3(maxf(q[2], 0.05) if q[2] > q[3] else 0.05, 0.05, q[3] if q[3] > q[2] else 0.05), Color(0.13, 0.20, 0.15), "fblrtd")
	return B
func _arch(s: Node3D, m: MeshBuilder, k: String, d: float, gate: float, c: Color) -> void:
	for x in [-gate - 0.25, gate + 0.25]: m.box("sandstone", Vector3(x, 1.7, d), Vector3(0.5, 3.4, 0.5), Color(0.80, 0.66, 0.48), "fblrt"); m.lathe("sandstone", Vector3(x, 3.4, d), [Vector2(0.32, 0), Vector2(0.36, 0.1), Vector2(0.16, 0.3), Vector2(0.0, 0.55)], 12, Color(0.86, 0.72, 0.52))
	m.box("signpaint", Vector3(0, 3.0, d), Vector3(gate * 2 + 0.1, 0.62, 0.16), c, "fblrtd"); text(s, name_of(World.P.id, k), Vector3(0, 3.0, d + 0.09), gate * 1.86, 0.44, Color("ffe9b0")); text(s, name_of(World.P.id, k), Vector3(0, 3.0, d - 0.09), gate * 1.86, 0.44, Color("ffe9b0"), PI)
func _flowers(m: MeshBuilder, x: float, z: float, r: float, n: int) -> void:
	var g := RandomNumberGenerator.new(); g.seed = hash(x * 7 + z); m.lathe("ground", Vector3(x, 0.02, z), [Vector2(r, 0), Vector2(r * 0.9, 0.14), Vector2(0, 0.18)], 16, Color(0.20, 0.13, 0.08))
	for i in n:
		var a := g.randf() * TAU; var d := sqrt(g.randf()) * r * 0.88; var p := Vector3(x + cos(a) * d, 0.14, z + sin(a) * d); var h := g.randf_range(0.16, 0.34); var c: Color = [Color(0.95, 0.72, 0.05), Color(0.90, 0.20, 0.10), Color(0.93, 0.45, 0.70), Color(0.98, 0.95, 0.90)][(i + int(x)) % 4]
		m.quad("cloth", p + Vector3(-0.09, 0, 0), p + Vector3(0.09, 0, 0), p + Vector3(0.05, h, 0.03), p + Vector3(-0.05, h, 0.03), Color(0.14, 0.34, 0.08)); m.quad("cloth", p + Vector3(0, 0, 0.09), p + Vector3(0, 0, -0.09), p + Vector3(0, h, -0.05), p + Vector3(0, h, 0.05), Color(0.12, 0.30, 0.07)); m.lathe("cloth", p + Vector3(0, h, 0), [Vector2(0.0, -0.02), Vector2(0.075, 0.02), Vector2(0.04, 0.05), Vector2(0, 0.045)], 6, c)
func _park(s: Fair.Site, w: float, d: float) -> void:
	var m := MeshBuilder.new(); var green := Color(0.20, 0.36, 0.12); var B := _wall_low(m, w, d, 1.7, Color(0.86, 0.80, 0.66)); _arch(s, m, "park", d, 1.7, Color(0.08, 0.30, 0.18)); for x in [-1.95, 1.95]: B.append([Vector3(x, 1.7, d), Vector3(0.5, 3.4, 0.5)])
	m.box("flat", Vector3(0, 0.0, 0), Vector3(w * 2 - 0.3, 0.05, d * 2 - 0.3), green, "t"); for q in [[0, d * 0.62, 1.7, d * 0.76], [0, -d * 0.62, 1.4, d * 0.7], [-w * 0.55, 0, w * 0.7, 1.3], [w * 0.55, 0, w * 0.7, 1.3]]: m.box("paving", Vector3(q[0], 0.03, q[1]), Vector3(q[2], 0.05, q[3]), Color(0.74, 0.56, 0.44), "fblrt")
	m.lathe("paving", Vector3.ZERO, [Vector2(3.3, 0.02), Vector2(3.3, 0.06), Vector2(0, 0.06)], 28, Color(0.72, 0.58, 0.46)); m.lathe("marble", Vector3.ZERO, [Vector2(1.55, 0.05), Vector2(1.55, 0.5), Vector2(1.7, 0.56), Vector2(1.7, 0.62), Vector2(1.4, 0.62), Vector2(1.38, 0.2), Vector2(0.3, 0.2), Vector2(0.18, 1.1), Vector2(0.7, 1.25), Vector2(0.74, 1.36), Vector2(0.12, 1.3), Vector2(0.09, 1.8), Vector2(0, 1.86)], 24, Color(0.90, 0.88, 0.82)); B.append([Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 2.6)])
	m.lathe("glass", Vector3.ZERO, [Vector2(1.38, 0.50), Vector2(0, 0.50)], 24, Color(0.20, 0.45, 0.52, 0.7)); var j := CPUParticles3D.new(); j.amount = 40; j.lifetime = 0.9; j.position = Vector3(0, 1.85, 0); j.direction = Vector3.UP; j.spread = 26; j.initial_velocity_min = 2.0; j.initial_velocity_max = 2.8; j.gravity = Vector3(0, -8, 0); var jm := QuadMesh.new(); jm.size = Vector2(0.05, 0.12); var jt := StandardMaterial3D.new(); jt.albedo_color = Color(0.8, 0.92, 1.0, 0.6); jt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; jt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; jt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; jm.material = jt; j.mesh = jm; j.visibility_range_end = 60; s.add_child(j)
	for q in [[-w * 0.5, d * 0.5], [w * 0.5, d * 0.5], [w * 0.52, -d * 0.52]]: _flowers(m, q[0], q[1], minf(1.5, d * 0.17), 26)
	bench(s, m, -2.9, 2.9, PI * 0.75); bench(s, m, 2.9, 2.9, -PI * 0.75); bench(s, m, 2.9, -2.9, -PI * 0.25); bench(s, m, -w + 1.4, 0, PI / 2); put(s, m); solid(s, B)
	for q in [["neem", -w + 2.0, -d + 2.0, 0.75], ["rain", w - 2.2, -d + 2.2, 0.55], ["bougain", w - 1.6, d - 1.8, 0.9], ["palm", -w + 1.5, d - 1.6, 0.8]]: tree(s, q[0], q[1], q[2], q[3])
	if w > 10: Around._play_ground(main.fair, s, 0.0)
	man(s, w * 0.42, -d * 0.35, 0.6, "woman_kurta", "yoga"); man(s, w * 0.62, -d * 0.28, 0.6, "man_tee", "stretch"); man(s, -1.6, 4.0, 0.5, "woman_elder", "talk"); man(s, -0.6, 4.4, -2.0, "woman_sari", "laugh"); var g := man(s, -w * 0.5, -d * 0.35, 1.0, "man_veshti", "sweep"); main.fair._voice(s, g, "Do not pick the flowers. They know my face.|Walk three rounds, live three years more.|The fountain works today. Take a photo, quickly.")
	spot(s, Vector3(w * 0.5, 0.2, -d * 0.2), "Join the morning exercise", func(): GameState.health = minf(main.living.cap(), GameState.health + 12); main.life.skip(0.4); GameState.toast.emit("Yoga in the park", "Your back says thank you."))
func _lake(s: Fair.Site, w: float, d: float) -> void:
	var m := MeshBuilder.new(); _arch(s, m, "lake", d, 1.7, Color(0.06, 0.24, 0.36)); m.box("paving", Vector3(0, 0.0, d - 1.9), Vector3(w * 2, 0.06, 3.6), Color(0.70, 0.62, 0.52), "fblrt"); m.box("flat", Vector3(0, 0.0, -1.8), Vector3(w * 2, 0.05, d * 2 - 3.6), Color(0.18, 0.32, 0.12), "t")
	var rx := w - 1.5; var rz := d - 2.6; var N := 30; for i in N:
		var a := i * TAU / N; var c := (i + 1) * TAU / N; var u := Vector3(cos(a) * rx, 0, sin(a) * rz - 1.9); var v := Vector3(cos(c) * rx, 0, sin(c) * rz - 1.9); var e := 1.09
		m.quad("concrete", Vector3(u.x * e, 0.05, (u.z + 1.9) * e - 1.9), u + Vector3.UP * 0.16, v + Vector3.UP * 0.16, Vector3(v.x * e, 0.05, (v.z + 1.9) * e - 1.9), Color(0.66, 0.60, 0.52)); m.quad("concrete", Vector3(v.x * e, 0.05, (v.z + 1.9) * e - 1.9), v + Vector3.UP * 0.16, u + Vector3.UP * 0.16, Vector3(u.x * e, 0.05, (u.z + 1.9) * e - 1.9), Color(0.66, 0.60, 0.52))
	put(s, m); var q := MeshInstance3D.new(); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_normal(Vector3.UP); for i in N: t.add_vertex(Vector3(0, 0.1, -1.9)); t.add_vertex(Vector3(cos(i * TAU / N) * rx, 0.1, sin(i * TAU / N) * rz - 1.9)); t.add_vertex(Vector3(cos((i + 1) * TAU / N) * rx, 0.1, sin((i + 1) * TAU / N) * rz - 1.9))
	q.mesh = t.commit(); q.material_override = Mats.shader("shader_type spatial; render_mode cull_disabled; varying vec3 w; void vertex(){ w=VERTEX; } void fragment(){ float r=sin(w.x*3.0+TIME*1.1)*sin(w.z*2.7-TIME*0.9)+0.5*sin(w.x*7.0-TIME*1.7+w.z*5.0); NORMAL=normalize((VIEW_MATRIX*vec4(r*0.05,1.0,cos(w.x*2.6+TIME)*0.05,0.0)).xyz); ALBEDO=mix(vec3(0.02,0.13,0.15),vec3(0.05,0.24,0.22),0.5+0.5*r); ROUGHNESS=0.05; SPECULAR=0.7; }"); q.visibility_range_end = 170; s.add_child(q)
	var L := MeshBuilder.new(); var g := RandomNumberGenerator.new(); g.seed = 5; for i in 26:
		var a := g.randf() * TAU; var k := g.randf_range(0.45, 0.9); var p := Vector3(cos(a) * rx * k, 0.115, sin(a) * rz * k - 1.9); var r := g.randf_range(0.18, 0.34); L.lathe("cloth", p, [Vector2(r, 0.0), Vector2(0, 0.012)], 9, Color(0.10, 0.36, 0.12)); if i % 3 == 0: L.lathe("cloth", p + Vector3(0, 0.03, 0), [Vector2(0.05, 0), Vector2(0.15, 0.10), Vector2(0.07, 0.05), Vector2(0, 0.09)], 7, Color(0.95, 0.52, 0.70))
	for x in [-w * 0.62, w * 0.62]: bench(s, L, x, d - 1.0, PI)
	L.box("wood", Vector3(0, 0.2, d - 4.1), Vector3(1.5, 0.07, 2.6), Color(0.48, 0.33, 0.20), "fblrtd"); put(s, L, 110); tree(s, "palm", -w + 0.9, d - 1.0, 0.9); tree(s, "palm", w - 0.9, d - 1.2, 0.8); tree(s, "neem", -w + 1.0, -d + 1.0, 0.6)
	var B := []; for i in 14: var a := i * TAU / 14; if sin(a) < 0.9: B.append([Vector3(cos(a) * rx * 1.02, 0.4, sin(a) * rz * 1.02 - 1.9), Vector3(0.5, 0.8, 0.5)])
	solid(s, B); var b := MeshInstance3D.new(); b.mesh = Props.mesh("boat"); b.position = Vector3(w * 0.42, 0.02, -d * 0.4); b.rotation.y = 0.7; b.scale = Vector3.ONE * 0.5; b.visibility_range_end = 110; s.add_child(b)
	var f := man(s, -w * 0.32, d - 2.6, PI, "man_veshti", "cast"); main.fair._voice(s, f, "Quiet. The big one is thinking about it.|Lotus outside, mud inside. Like people.|Sit, sit. The wind here is free."); man(s, w * 0.30, d - 2.4, PI, "woman_kurta", "selfie")
	spot(s, Vector3(0, 0.3, d - 3.4), "Feed the fish · ₹10", func(): if main.life.pay(10, "Puffed rice"): Sfx.at("splash", s.to_global(Vector3(0, 0, d - 5)), -10, 1.6); GameState.count("fishfeed"); GameState.toast.emit("Splash!", "Fifty mouths come up at once."))
func _sand(s: Fair.Site) -> void:
	var m := MeshBuilder.new(); var y := func(x: float, z: float) -> float: var g := s.global_transform * Vector3(x, 0, z); return World.P.height(g.x, g.z) - s.global_position.y
	for q in [[-5.0, 1.5, Color(0.85, 0.22, 0.14)], [0.2, 2.6, Color(0.95, 0.72, 0.10)], [5.2, 1.2, Color(0.10, 0.42, 0.55)]]:
		var o := Vector3(q[0], y.call(q[0], q[1]), q[1]); m.box("wood", o + Vector3(0, 1.15, 0), Vector3(0.06, 2.3, 0.06), Color(0.5, 0.36, 0.22), "fblr"); for i in 10: var a := i * TAU / 10; var c := (i + 1) * TAU / 10; var top := o + Vector3(0, 2.6, 0); var u := o + Vector3(cos(a) * 1.5, 2.1, sin(a) * 1.5); var v := o + Vector3(cos(c) * 1.5, 2.1, sin(c) * 1.5); var col: Color = q[2] if i % 2 else Color(0.95, 0.93, 0.86); m.quad("cloth", v, u, top, top, col); m.quad("cloth", u, v, top, top, col.darkened(0.35))
		for sx in [-0.8, 0.8]: m.xf = Transform3D(Basis(), o + Vector3(sx, 0, 0.3)); m.box("wood", Vector3(0, 0.3, 0.2), Vector3(0.6, 0.06, 1.2), Color(0.62, 0.45, 0.28), "fblrtd"); m.box("cloth", Vector3(0, 0.36, 0.2), Vector3(0.54, 0.05, 1.15), q[2], "fblrt"); m.quad("cloth", Vector3(-0.27, 0.36, -0.4), Vector3(0.27, 0.36, -0.4), Vector3(0.27, 0.85, -0.85), Vector3(-0.27, 0.85, -0.85), q[2]); m.quad("wood", Vector3(0.3, 0.33, -0.4), Vector3(-0.3, 0.33, -0.4), Vector3(-0.3, 0.83, -0.87), Vector3(0.3, 0.83, -0.87), Color(0.55, 0.4, 0.25)); for lx in [-0.25, 0.25]: for lz in [-0.35, 0.75]: m.box("wood", Vector3(lx, 0.15, lz), Vector3(0.05, 0.3, 0.05), Color(0.5, 0.36, 0.22), "fblr")
		m.xf = Transform3D(); var ox: float = q[0]; var oz: float = q[1]; spot(s, o + Vector3(0.8, 0.3, 1.1), "Lie in the sun", func(): main.player.resting = ["bench", s.to_global(Vector3(ox + 0.8, o.y - 0.05, oz + 0.3)), s.global_rotation.y])
	for x in [-1.9, 1.9]: m.box("wood", Vector3(x, y.call(x, -5.0) + 1.6, -5.0), Vector3(0.12, 3.2, 0.12), Color(0.45, 0.32, 0.20), "fblr")
	var h: float = y.call(0, -5.0); m.box("signpaint", Vector3(0, h + 2.9, -5.0), Vector3(4.4, 0.75, 0.12), Color(0.04, 0.33, 0.45), "fblrtd"); text(s, name_of(World.P.id, "beach"), Vector3(0, h + 2.9, -5.07), 4.0, 0.5, Color("ffe9b0"), PI); text(s, name_of(World.P.id, "beach"), Vector3(0, h + 2.9, -4.93), 4.0, 0.5, Color("ffe9b0")); put(s, m)
	var st := MeshInstance3D.new(); st.mesh = Props.mesh("stall"); st.position = Vector3(-6.4, y.call(-6.4, -3.0), -3.0); st.rotation.y = 0.5; st.visibility_range_end = 120; s.add_child(st)
	for q in [["man_tee", 2.4, 5.0, 0.2, "stretch"], ["woman_kurta", 3.4, 5.2, -0.4, "selfie"], ["man_veshti", -5.6, -2.2, 0.5, "akimbo"]]: var p := man(s, q[1], q[2], q[3], q[0], q[4]); p.position.y = y.call(q[1], q[2]); if q[4] == "akimbo": main.fair._voice(s, p, "Sundal! Hot sundal with sea wind!|Umbrella free, if you buy sundal.|The sea is in a good mood today.")
	spot(s, Vector3(-5.4, y.call(-5.4, -1.8) + 0.3, -1.8), "Hot sundal · ₹20", func(): if main.life.pay(20, "Sundal"): main.life.eat(0.2, 6); GameState.toast.emit("Sundal", "Peas, coconut, green mango and a little sand."))
## The front of the mall and the theatre: a tall gate round the door, a board that stands on the roof, and the golden sign over all.
func _front(k: String, f: Dictionary) -> void:
	var p := Vector3(f.p[0], f.p[1], f.p[2]); var s := Node3D.new(); s.position = p; s.rotation.y = f.yaw; s.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(s); at[k] = s; if k == "dealer": badge(self, k, s.to_global(Vector3(0, 3.6, 0.2)), 70.0, 0.006); return
	var b := Nav.at(World.P, s.to_global(Vector3(0, 0, -2.2))); if b < 0: b = Nav.at(World.P, s.to_global(Vector3(0, 0, -1.2)))
	var top: float = World.P.bf[b * 4] + World.P.bf[b * 4 + 1] - p.y if b >= 0 else 7.0; top = clampf(top, 4.5, 60.0)
	var m := MeshBuilder.new(); var C: Color = Color(0.45, 0.05, 0.22) if k == "mall" else Color(0.10, 0.07, 0.30); var gold := Color(0.95, 0.70, 0.20); var W := 2.6; var H := minf(4.6, top + 0.6)
	for x in [-W, W]: m.box("granite", Vector3(x, H / 2, 0.0), Vector3(0.5, H, 0.55), Color(0.24, 0.22, 0.24), "fblrt"); m.box("lampw" if k == "mall" else "lampr", Vector3(x, H / 2, 0.29), Vector3(0.08, H - 0.4, 0.03), gold, "fblrtd")
	m.box("granite", Vector3(0, H - 0.1, 0.1), Vector3(W * 2 + 0.5, 0.3, 1.0), Color(0.24, 0.22, 0.24), "fblrtd"); m.box("signpaint", Vector3(0, H - 0.75, 0.22), Vector3(W * 2 - 0.5, 0.95, 0.14), C, "fblrtd"); text(s, f.n.to_upper(), Vector3(0, H - 0.75, 0.30), W * 2 - 0.9, 0.62, Color("ffe08a"))
	for i in 12: m.box("lampw", Vector3(-W + 0.45 + i * (W * 2 - 0.9) / 11.0, H - 1.29, 0.24), Vector3(0.09, 0.09, 0.06), Color(1, 0.85, 0.5), "fblrtd")
	if k == "mall": m.box("cloth", Vector3(0, 0.03, 1.2), Vector3(2.6, 0.02, 2.2), Color(0.45, 0.04, 0.06), "t")
	else: for x in [-1.75, 1.75]: m.box("wood", Vector3(x, 1.5, 0.05), Vector3(0.8, 1.2, 0.06), Color(0.3, 0.2, 0.1), "fblrtd"); m.box("signpaint", Vector3(x, 1.5, 0.09), Vector3(0.68, 1.06, 0.02), Color(0.75, 0.22, 0.10) if x < 0 else Color(0.08, 0.35, 0.42), "f")
	put(s, m, 220); var r := MeshBuilder.new(); var bw := 9.0 if k == "mall" else 6.4; var z := -1.6; for x in [-bw * 0.36, 0.0, bw * 0.36]: r.box("metal", Vector3(x, top + 0.6, z - 0.15), Vector3(0.16, 1.6, 0.16), Color(0.25, 0.25, 0.27), "fblr")
	r.box("signpaint", Vector3(0, top + 2.3, z), Vector3(bw, 2.0, 0.22), C, "fblrtd"); for q in [[0, 1.02, bw, 0.10], [0, -1.02, bw, 0.10], [-bw / 2, 0, 0.10, 2.1], [bw / 2, 0, 0.10, 2.1]]: r.box("lampw", Vector3(q[0], top + 2.3 + q[1], z), Vector3(q[2], q[3], 0.30), gold, "fblrtd")
	put(s, r, 900.0); for q in [[z + 0.13, 0.0], [z - 0.13, PI]]: var l := text(s, f.n.to_upper(), Vector3(0, top + 2.3, q[0]), bw - 0.7, 1.3, Color("ffe08a"), q[1]); l.visibility_range_end = 900
	badge(self, k, s.to_global(Vector3(0, top + (6.4 if k == "mall" else 5.2), z)), 900.0 if k == "mall" else 420.0, 0.026 if k == "mall" else 0.016)
