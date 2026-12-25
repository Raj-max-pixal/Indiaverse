class_name Kerb extends Node
## Vehicles that stand along the streets wherever you go, in small lanes too. All of them can be taken and driven.
## Each street has its own places, worked out from its number, so the same scooter stands at the same door when you come back.
const MANY := 14                   # at most this many near you
const NEAR := 34.0
const FAR := 135.0
const TINT := [Color(0.86, 0.86, 0.84), Color(0.55, 0.05, 0.05), Color(0.05, 0.14, 0.42), Color(0.08, 0.08, 0.09), Color(0.50, 0.52, 0.55), Color(0.08, 0.32, 0.30), Color(0.62, 0.40, 0.08)]
var main: Node
var parked: Array = []             # [vehicle, key, where it stood]
var gone := {}                     # places whose vehicle was taken today
var _wait := 1.0
var _day := -1
func clear() -> void:
	for q in parked: if is_instance_valid(q[0]): main.vehicles.erase(q[0]); q[0].queue_free()
	parked.clear(); gone.clear()
static func pick(P: Place, w: float, x: float) -> String:
	var L: Array = ["scooter", "moped", "bike", "scooter", "cycle", "bike", "vandi"] if w < 4.6 else (["scooter", "auto", "bike", "hatch", "moped", "car", "auto", "bike", "cruiser", "kutti", "vandi", "raja"] if w < 7.0 else ["car", "hatch", "auto", "bike", "suv", "sedan", "scooter", "taxi", "pickup", "van", "cruiser", "car", "raja", "rani", "kutti", "jeep"])
	if P.head.kind in ["village", "hill"] and x > 0.88 and w >= 4.6: return "tractor"
	return L[int(x * 0.999 * L.size())]
## The places on one street: [distance along it, side, kind, colour]
static func places(P: Place, e: int) -> Array:
	var o := []; var w := P.ewidth(e); if P.ebridge(e) or P.ecls(e) > 8 or P.ecls(e) == 0 or w < 3.0 or P.elen[e] < 16: return o
	var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + e * 131; var s := r.randf_range(7.0, 24.0)
	while s < P.elen[e] - 7.0: var k := pick(P, w, r.randf()); o.append([s, 1.0 if P.eoneway(e) or r.randf() < 0.6 else -1.0, k, TINT[r.randi() % TINT.size()]]); s += r.randf_range(24.0, 60.0) if P.head.kind == "city" else r.randf_range(30.0, 85.0)
	return o
static func spot(P: Place, e: int, q: Array) -> Transform3D:
	var a := P.along(e, q[0]); var t: Vector3 = (a[1] * Vector3(1, 0, 1)).normalized(); var n: Vector3 = Vector3.UP.cross(t) * float(q[1]); var S: Vector3 = Vehicle.SPECS[q[2]].size; var w := P.ewidth(e); var out := w / 2 - S.x / 2 - 0.2 if w >= 5.5 else w / 2 + S.x / 2 + 0.12      # on a narrow lane it stands beside the way
	var p: Vector3 = a[0] + n * out; p.y = P.height(p.x, p.z) + 0.05; return Transform3D(Basis(Vector3.UP, atan2(t.x, t.z) + (PI if q[1] < 0 else 0.0)), p)
static func room(P: Place, x: Transform3D, e: int, S: Vector3) -> bool:
	for z in [-S.z / 2 - 0.2, 0.0, S.z / 2 + 0.2]: for s in [-S.x / 2 - 0.1, S.x / 2 + 0.1]: var p: Vector3 = x * Vector3(s, 0, z); if Nav.at(P, p) >= 0 or P.on_road(p, 0.3, e) or absf(P.height(p.x, p.z) - x.origin.y) > 0.6: return false
	for f in P.head.get("facilities", []): if Vector2(f.p[0] - x.origin.x, f.p[2] - x.origin.z).length() < S.z / 2 + 1.2: return false
	for b in P.head.get("own", []) + P.head.get("civic", []): if Vector2(b[0] - x.origin.x, b[2] - x.origin.z).length() < Vector2(b[5], b[6]).length() + 2.5: return false
	return not (P.sea and x.origin.y < 0.4)
func _physics_process(dt: float) -> void:
	_wait -= dt; if _wait > 0 or World.P == null or main.state != main.PLAY: return
	_wait = 0.4; if GameState.day != _day: _day = GameState.day; gone.clear()
	if Settings.v.traffic <= 0 or main.life.room or main.race.active() or main.player.air: return
	var P := World.P; var p: Vector3 = main.player.global_position
	for i in range(parked.size() - 1, -1, -1):
		var q: Array = parked[i]; var v = q[0]; if not is_instance_valid(v): parked.remove_at(i); continue
		if v.driver or v.stolen or v.has_meta("own") or v.global_position.distance_to(q[2]) > 3.0: gone[q[1]] = true; parked.remove_at(i); continue      # yours now: it stays where you leave it
		if v.global_position.distance_to(p) > FAR + 40.0: main.vehicles.erase(v); v.queue_free(); parked.remove_at(i)
	if parked.size() >= roundi(MANY * clampf(Settings.v.traffic / 7.0, 0.5, 1.3)): return
	var c := Vector2i(floori(p.x / 50), floori(p.z / 50)); var best := INF; var pick_ := []; var seen := {}
	for x in range(-2, 3): for z in range(-2, 3): for e: int in P.grid.get(c + Vector2i(x, z), []):
		if seen.has(e): continue
		seen[e] = true; if not _of.has(e): _of[e] = places(P, e).map(func(q): var t := spot(P, e, q); return [t, q[2], q[3], room(P, t, e, Vehicle.SPECS[q[2]].size)])
		var L: Array = _of[e]; for i in L.size():
			var q: Array = L[i]; var d: float = q[0].origin.distance_to(p); if not q[3] or d > FAR or d > best or gone.has([e, i]) or parked.any(func(m): return m[1] == [e, i]): continue
			if d < NEAR and _fresh <= 0 or d < 7.0 or main.traffic._in_view(q[0].origin) and d < 70 and _fresh <= 0: continue
			best = d; pick_ = [q, [e, i]]
	_fresh -= 1; if pick_.is_empty(): return
	var T: Transform3D = pick_[0][0]; if get_tree().get_nodes_in_group("drivable").any(func(o): return o.global_position.distance_to(T.origin) < 5.5): gone[pick_[1]] = true; return
	var v := Vehicle.make(pick_[0][1], T, _tint(pick_[0][1], pick_[0][2], T)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); parked.append([v, pick_[1], T.origin])
var _of := {}
var _fresh := 12                   # just arrived: the first ones may stand close by
func arrive() -> void: clear(); _of.clear(); _fresh = 14
static func _tint(k: String, c: Color, T: Transform3D) -> Color:
	var r := RandomNumberGenerator.new(); r.seed = hash(T.origin.snapped(Vector3.ONE)); return Livery.common(k, r, c if not k in ["auto", "taxi", "tractor", "bus"] else Color.WHITE)
