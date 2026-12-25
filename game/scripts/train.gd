class_name Train extends Node3D
## A train that comes in along the real line, stops at its platforms and goes on. Players can board while it stands.
var L: Dictionary
var k := "rail"
var dir := 1
var s := 0.0                     # front of the train, measured in its own direction
var speed := 0.0
var top := 22.0
var cars: Array[Node3D] = []
var gap: Array[float] = []       # distance from the front to the middle of each car
var total := 0.0
var at_halt: Dictionary = {}     # the platform it stands at
var doors := 0.0
var _hold := 0.0
var _done: Array = []
var _snd := AudioStreamPlayer3D.new()
static var _mesh := {}
static func make(l: Dictionary, kind: String, way: int) -> Train: var t := Train.new(); t.L = l; t.k = kind; t.dir = way; return t
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_to_group("trains"); top = 15.0 if k == "metro" else 19.0
	var n := long_(L, k); var d := 0.0
	for i in n:
		var t := "metro" if k == "metro" else ("loco" if i == 0 else "coach"); var ln: float = {"loco": 17.6, "coach": 21.4, "metro": 20.2}[t]; var c := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = car(t); m.visibility_range_end = 1500; c.add_child(m); add_child(c); cars.append(c); gap.append(d + ln / 2); d += ln + 0.6
		var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 16; b.collision_mask = 0; var cs := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(3.0, 3.6, ln - 0.3); cs.shape = x; cs.position.y = 2.3; b.add_child(cs); c.add_child(b)
	total = d; if s <= 0.0: speed = top * 0.8
	_snd.stream = Sfx.stream("train"); _snd.unit_size = 14; _snd.max_distance = 260; _snd.volume_db = -6; cars[0].add_child(_snd); _snd.play(); _place()
func _along(q: float) -> float: return q if dir > 0 else L.len - q
func _process(dt: float) -> void:
	var rang := _hold > 0; _step(dt); if rang and _hold <= 0 and _near(180): Sfx.at("horn_bus", cars[0].global_position, 2, 0.62)
	_snd.pitch_scale = clampf(0.5 + speed / top * 0.6, 0.4, 1.3); _snd.volume_db = lerpf(-26, -5, clampf(speed / 8.0, 0, 1)); _place()
	if s - total > L.len: queue_free(); return
	var p := _player(); if p and speed > 3 and not p.vehicle is Aeroplane:
		for i in cars.size(): var q := cars[i].global_transform.affine_inverse() * p.global_position; if absf(q.x) < 1.9 and absf(q.z) < 11.0 and q.y > -1 and q.y < 3.6 and p.riding == null: p._hurt = 0; p.damage(120); return
static func long_(l: Dictionary, kind: String) -> int:
	var room := 1e9; for h in l.halts: room = minf(room, h.len)
	return 4 if kind == "metro" else clampi(int(minf(room, l.len * 0.5) / 22.0) - 1, 3, 9)
static func metres(l: Dictionary, kind: String) -> float: var n := long_(l, kind); return n * 20.8 if kind == "metro" else 18.2 + (n - 1) * 22.0
## The whole run of a train without drawing one: when it stops where, and how long it takes. The timetable is made from this.
static func run(l: Dictionary, kind: String, way: int) -> Dictionary:
	var t := Train.make(l, kind, way); t.top = 15.0 if kind == "metro" else 19.0; t.total = metres(l, kind); t.speed = t.top * 0.8; var o := {"stops": [], "long": 0.0}; var T := 0.0; var was := {}
	while t.s - t.total <= l.len and T < 3000.0:
		t._step(0.1); T += 0.1; if t.at_halt != was: was = t.at_halt; if was.size() > 0: o.stops.append([was, T, T + 24.0])
	o.long = T; t._snd.free(); t.free(); return o
## Puts a train where it is after T seconds of its run.
func forward(T: float) -> void: top = 15.0 if k == "metro" else 19.0; total = metres(L, k); speed = top * 0.8; for i in int(T * 10.0): _step(0.1)
## Seconds until it stands at the platform h; -1 when it has been there or does not stop. 0 while it stands there.
func eta(h: Dictionary) -> float:
	if at_halt == h: return 0.0
	if h in _done or not h in L.halts: return -1.0
	var t := Train.make(L, k, dir); t.top = top; t.total = total; t.s = s; t.speed = speed; t._hold = _hold; t._done = _done.duplicate(); var T := 0.0
	while t.at_halt != h and T < 3000.0: t._step(0.25); T += 0.25
	t._snd.free(); t.free(); return T
func _step(dt: float) -> void:
	var stop := INF; var next: Dictionary = {}
	for h in L.halts: if not h in _done: var e: float = _along(h.s) + minf(total, h.len) / 2; var go := e - s; if go > -3 and go < stop: stop = go; next = h
	var want := top; if _hold > 0:
		_hold -= dt; want = 0; doors = move_toward(doors, 1, dt); if _hold <= 0: at_halt = {}
	elif stop < INF: want = minf(top, sqrt(maxf(0.0, 2 * 0.75 * (stop - 0.3))) + 0.25); doors = move_toward(doors, 0, dt)
	if stop < 0.6 and _hold <= 0 and not next.is_empty(): _hold = 24.0; _done.append(next); at_halt = next; speed = 0
	speed = move_toward(speed, want, (1.1 if want < speed else 0.7) * dt); s += speed * dt
func _player() -> Player: var a := get_tree().get_nodes_in_group("player"); return a[0] if a.size() > 0 else null
func _near(r: float) -> bool: var p := _player(); return p != null and cars[0].global_position.distance_to(p.global_position) < r
func _place() -> void:
	for i in cars.size():
		var c := s - gap[i]; var a: Vector3 = Hubs.at(L, _along(c + 6.5))[0]; var b: Vector3 = Hubs.at(L, _along(c - 6.5))[0]; cars[i].visible = c > -2 and c < L.len + 2; var f := (a - b); if f.length() < 0.5: continue
		f = f.normalized(); cars[i].global_transform = Transform3D(Basis(Vector3.UP.cross(f).normalized(), f.cross(Vector3.UP.cross(f).normalized()), f), (a + b) / 2 + Vector3.UP * (0.50 if k == "rail" else 0.10))
## Distance from p to the side of the train.
func near(p: Vector3) -> float:
	var d := INF; for c in cars: var q := c.global_transform.affine_inverse() * p; if absf(q.y - 1.0) < 2.5: d = minf(d, Vector2(maxf(absf(q.x) - 1.6, 0), maxf(absf(q.z) - 10.4, 0)).length())
	return d
# --- models: original livery, drawn once and shared ------------------------------
static func car(t: String) -> Mesh:
	if _mesh.has(t): return _mesh[t]
	var b := MeshBuilder.new(); var L: float = {"loco": 17.6, "coach": 21.4, "metro": 20.2}[t]; var w := 3.05; var c := {"loco": Color(0.62, 0.12, 0.08), "coach": Color(0.10, 0.26, 0.46), "metro": Color(0.80, 0.82, 0.84)}[t] as Color; var c2 := {"loco": Color(0.95, 0.82, 0.55), "coach": Color(0.86, 0.80, 0.62), "metro": Color(0.40, 0.12, 0.52)}[t] as Color; var y0 := 0.95; var H := 2.75; var G := Color(0.10, 0.10, 0.11)
	b.box("paint", Vector3(0, y0 - 0.12, 0), Vector3(w - 0.1, 0.26, L), G, "fblrd")
	for z in [-L / 2 + 3.2, L / 2 - 3.2]:              # bogies and wheels
		b.box("paint", Vector3(0, 0.55, z), Vector3(2.4, 0.42, 3.4), G.lightened(0.05), "fblrtd"); for dz in [-1.15, 1.15]: for x in [-0.84, 0.84]: b.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x - 0.07 * signf(x), 0.46, z + dz)); b.lathe("rail", Vector3.ZERO, [Vector2(0.0, -0.07), Vector2(0.46, -0.07), Vector2(0.46, 0.07), Vector2(0.0, 0.07)], 18, Color(0.35, 0.34, 0.34))
		b.xf = Transform3D()
	b.box("paint", Vector3(0, 0.55, 0), Vector3(2.5, 0.6, L * 0.3), G.lightened(0.08), "fblrtd")
	var z1 := L / 2; var tint := c
	for q in [[y0, y0 + 0.75, c], [y0 + 0.75, y0 + 0.95, c2], [y0 + 0.95, y0 + 1.75, c if t != "coach" else c.lightened(0.05)], [y0 + 1.75, y0 + H - 0.35, c]]: b.box("paint", Vector3(0, (q[0] + q[1]) / 2, 0), Vector3(w, q[1] - q[0], L), q[2], "fblr")
	var top := y0 + H - 0.35; var prof := [Vector2(w / 2, 0), Vector2(w / 2 - 0.10, 0.20), Vector2(w / 2 - 0.50, 0.40), Vector2(0, 0.52), Vector2(-w / 2 + 0.50, 0.40), Vector2(-w / 2 + 0.10, 0.20), Vector2(-w / 2, 0)]; var rc := Color(0.58, 0.59, 0.60) if t != "metro" else Color(0.72, 0.74, 0.76)
	for i in prof.size() - 1: b.quad("paint", Vector3(prof[i].x, top + prof[i].y, z1), Vector3(prof[i].x, top + prof[i].y, -z1), Vector3(prof[i + 1].x, top + prof[i + 1].y, -z1), Vector3(prof[i + 1].x, top + prof[i + 1].y, z1), rc)
	for e in [-1.0, 1.0]:
		for i in range(1, prof.size() - 1):
			var v := [Vector3(prof[0].x, top, e * z1), Vector3(prof[i].x, top + prof[i].y, e * z1), Vector3(prof[i + 1].x, top + prof[i + 1].y, e * z1)]; if e < 0: v.reverse()
			b.quad("paint", v[0], v[1], v[2], v[2], c)
	for sd: float in [-1.0, 1.0]:
		var f := "r" if sd > 0 else "l"; var X: float = sd * (w / 2 + 0.012)
		if t == "loco":
			b.box("carglass", Vector3(X, y0 + 1.6, L / 2 - 1.5), Vector3(0.02, 0.62, 0.9), Color.WHITE, f); for i in 7: b.box("paint", Vector3(X, y0 + 1.3, -L / 2 + 2.4 + i * 1.5), Vector3(0.03, 1.1, 1.15), G.lightened(0.12), f)
		else:
			var n := 9 if t == "coach" else 6; for i in n:
				var z := lerpf(-L / 2 + 2.9, L / 2 - 2.9, float(i) / (n - 1)); if t == "metro" and i in [1, 4]: continue
				b.box("trimgrey", Vector3(X, y0 + 1.36, z), Vector3(0.02, 0.92, 1.42 if t == "coach" else 1.9), Color(0.75, 0.75, 0.74) if t == "coach" else c, f); b.box("trainwin", Vector3(X + sd * 0.008, y0 + 1.36, z), Vector3(0.02, 0.80, 1.28 if t == "coach" else 1.8), Color.WHITE, f)
				if t == "coach": for j in 3: b.box("paint", Vector3(X + sd * 0.02, y0 + 1.14 + j * 0.2, z), Vector3(0.012, 0.018, 1.28), Color(0.6, 0.6, 0.6), f)
			for z in [-L / 2 + 1.2, L / 2 - 1.2] if t == "coach" else [-L / 2 + 2.9 + (L - 5.8) / 5.0, L / 2 - 2.9 - (L - 5.8) / 5.0]:
				b.box("paint", Vector3(X, y0 + 1.05, z), Vector3(0.02, 2.05, 0.95 if t == "coach" else 1.6), c.darkened(0.45) if t == "coach" else Color(0.55, 0.57, 0.60), f); b.box("trainwin", Vector3(X + sd * 0.01, y0 + 1.45, z), Vector3(0.02, 0.7, 0.5 if t == "coach" else 1.3), Color.WHITE, f); if t == "coach": b.box("rail", Vector3(X + sd * 0.05, y0 + 1.1, z + 0.6), Vector3(0.04, 1.3, 0.04), Color(0.8, 0.75, 0.3), "fblr")
	for e in [-1.0, 1.0]:
		var f := "f" if e > 0 else "b"; var Z: float = e * (z1 + 0.012)
		if t == "coach": b.box("paint", Vector3(0, y0 + 1.05, Z), Vector3(0.95, 2.0, 0.05), G, f)
		else:
			b.box("carglass", Vector3(0, y0 + 1.65, Z), Vector3(w * 0.80, 0.72, 0.03), Color.WHITE, f); b.box("paint", Vector3(0, y0 + 0.5, Z), Vector3(w * 0.98, 0.28, 0.04), c2, f)
			for x in [-1.0, 1.0]: b.box("lampw" if e > 0 else "lampr", Vector3(x, y0 + 0.85, Z + e * 0.02), Vector3(0.34, 0.18, 0.04), Color.WHITE, f)
			if t == "loco": b.box("lampw", Vector3(0, y0 + 2.3, Z), Vector3(0.5, 0.24, 0.05), Color.WHITE, f); b.box("paint", Vector3(0, 0.45, e * (z1 + 0.10)), Vector3(2.7, 0.55, 0.22), Color(0.90, 0.72, 0.10), "fblrt")
		if t != "metro":
			for x in [-0.9, 0.9]:
				b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, y0 + 0.02, e * (z1 + 0.18))); var pr := [Vector2(0.0, -0.2), Vector2(0.09, -0.2), Vector2(0.09, 0.14), Vector2(0.22, 0.14), Vector2(0.22, 0.20), Vector2(0, 0.20)]; if e < 0: pr = [Vector2(0, -0.2), Vector2(0.22, -0.2), Vector2(0.22, -0.14), Vector2(0.09, -0.14), Vector2(0.09, 0.2), Vector2(0, 0.2)]
				b.lathe("rail", Vector3.ZERO, pr, 12, Color(0.3, 0.3, 0.31))
			b.xf = Transform3D()
	_mesh[t] = b.commit(); return _mesh[t]
