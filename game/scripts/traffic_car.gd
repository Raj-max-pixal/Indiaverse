class_name TrafficCar extends AnimatableBody3D
## Drives the real street network on the left, slows for bends, queues, yields at junctions and has a driver with a mind.
const CRUISE := {"raja": 11.0, "rani": 12.5, "kutti": 12.0, "jeep": 12.0, "vandi": 10.0, "auto": 9.0, "car": 13.0, "bus": 9.5, "scooter": 11.0, "bike": 13.0, "sport": 14.0, "hatch": 13.0, "suv": 13.5, "taxi": 12.0, "moped": 10.5, "lorry": 9.0, "pickup": 10.0, "tractor": 5.5, "digger": 5.0, "cycle": 4.2, "escooter": 11.0, "cruiser": 11.5, "streetbike": 13.5, "racer": 14.0, "sedan": 13.0, "luxury": 13.5, "van": 10.5, "tipper": 8.0, "coach": 10.0}
const STREET := [16.0, 12.5, 11.0, 9.5, 8.0, 6.5, 5.0]
const HALF := {"vandi": 1, "scooter": 1, "bike": 1, "moped": 1, "cycle": 1, "escooter": 1, "cruiser": 1, "streetbike": 1, "racer": 1}      # two-wheelers slip through gaps others cannot
const NEED := {"raja": 5.0, "rani": 5.0, "kutti": 4.4, "jeep": 4.8, "vandi": 3.2, "auto": 4.0, "car": 5.0, "bus": 7.0, "scooter": 3.2, "bike": 3.2, "sport": 5.0, "hatch": 4.6, "suv": 5.0, "taxi": 5.0, "moped": 3.2, "lorry": 7.5, "pickup": 4.6, "tractor": 5.0, "digger": 6.0, "cycle": 2.4, "escooter": 3.2, "cruiser": 3.4, "streetbike": 3.2, "racer": 3.2, "sedan": 5.0, "luxury": 5.2, "van": 5.0, "tipper": 7.0, "coach": 7.0}
var kind := "auto"
var tint := Color.WHITE
var brain: Brain
var e := -1
var dirn := 1
var s := 0.0
var nxt := -1                   # node entry of the next street: edge * 2 + end
var speed := 5.0
var stuck := 0.0
var size: Vector3
var mgr: Traffic
var halted := 0.0
var _curve: Array = []
var _u := 0.0
var _len := 1.0
var _wheels: Array[Node3D] = []
var _model: Node3D
var _rng := RandomNumberGenerator.new()
var _lane := 1.0
var _gap := 99.0
var _tick := randi() % 5
var fare: Npc = null            # who waved for this auto
var lat := 0.0                  # metres left of the normal line, while passing something slow
var _lat_to := 0.0
var _look := 0.0
var _tilt := 0.0
var _served := []               # bus stops already done on this street; two may lie close together
var _served_e := -1
var _rider: CharacterRig = null
var _trip := 0.0
var _say: Bubble = null
var line := {}                  # a bus: the route it drives, from end to end and back
var heading_to := 0
static func make(k: String, b: Brain) -> TrafficCar:
	var c := TrafficCar.new(); c.kind = k; c.brain = b; c._rng.seed = b.id * 7 + 1; c.size = Vehicle.SPECS[k].size; var paint := [Color(0.86, 0.86, 0.84), Color(0.45, 0.05, 0.06), Color(0.08, 0.14, 0.28), Color(0.50, 0.52, 0.55), Color(0.10, 0.10, 0.11), Color(0.30, 0.10, 0.06)]
	c.tint = paint[c._rng.randi() % 6] if k in ["car", "scooter", "bike", "hatch", "suv", "moped", "pickup", "cycle", "escooter", "cruiser", "streetbike", "racer", "sedan", "luxury", "tipper"] else Color.WHITE; c.tint = Livery.common(k, c._rng, c.tint); c._model = Vehicle.model(k, c.tint); c.add_child(c._model); for w in c._model.find_children("wheel*", "", true, false): c._wheels.append(w)
	var r := driver(k, b.id); if r: c.add_child(r)
	return c
## Whoever sits at the wheel, dressed from a number so the same driver always looks the same.
static func driver(k: String, sd: int) -> CharacterRig:
	var seat = Vehicle.SPECS[k].seat; if seat == null: return null
	var g := RandomNumberGenerator.new(); g.seed = sd; var r := CharacterRig.make("man_shirt" if k == "auto" or g.randf() < 0.5 else "man_formal", {"skin": Npc.SKINS[g.randi() % 4], "top": Color(0.80, 0.68, 0.42) if k == "auto" else Npc.LOOKS.man_shirt.top[g.randi() % 5], "bottom": Color(0.2, 0.2, 0.24), "plain": k == "auto"}); r.name = "driver"; r.transform = Vehicle.seat_xf(k); r.sit = 1; r.ride = Stunts.pose(k); if r.ride.size() > 0: r.position.z += r.ride.fwd; r.ride.hand = r.transform.affine_inverse() * r.ride.hand
	r.ready.connect(func(): r.animate(0.25); r.skel.force_update_all_bone_transforms())      # bones only take a pose inside the scene
	r.lite.visibility_range_end = 60; return r
func _ready() -> void:
	sync_to_physics = false; collision_layer = 8; collision_mask = 0; add_to_group("traffic"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.3; add_child(c)
static func usable(P: Place, q: int, k: String) -> bool: var x := q / 2; return not P.low.has(x) and P.ecls(x) <= (8 if NEED[k] <= 4.0 else 6) and P.ewidth(x) >= NEED[k] and not (P.eoneway(x) and q % 2 == 1)
func at(s_: float) -> Array:
	var P := World.P; var a := P.along(e, s_, dirn); var w := P.ewidth(e); var off := (w * 0.25 if not P.eoneway(e) else (0.0 if w < 6 else w * 0.2 * _lane)); var q: Vector3 = a[0] + Vector3.UP.cross(a[1]).normalized() * (minf(off, w / 2 - size.x / 2 - (0.5 if kind == "bus" else 0.2)) + lat); if not P.ebridge(e): q.y = P.height(q.x, q.z)
	q.y += 0.05; return [q, a[1]]
func _trim() -> float: return minf(World.P.elen[e] * 0.35, 3.0 + World.P.ewidth(e) * 0.5)
func start(e_: int, d: int, f: float) -> void: e = e_; dirn = d; _lane = 1.0 if _rng.randf() < 0.6 else -1.0; s = lerpf(_trim(), World.P.elen[e] - _trim(), f); _pick(); var a := at(s); global_position = a[0]; rotation.y = atan2(a[1].x, a[1].z)
func _pick() -> void:
	var P := World.P; var o: Array[int] = []; var back := e * 2 + (1 if dirn > 0 else 0); var t: Vector3 = P.along(e, P.elen[e], dirn)[1]
	for q in P.nodes[P.enode(e, 1 if dirn > 0 else 0)]:
		if q == back or not usable(P, q, kind): continue
		o.append(q); var n: Vector3 = P.along(q / 2, 0, 1 if q % 2 == 0 else -1)[1]; if n.dot(t) > 0.8: o.append(q); 
		if P.ecls(q / 2) <= P.ecls(e): o.append(q)
	nxt = o[_rng.randi() % o.size()] if o.size() > 0 else back
	var hk: int = mgr._signals.hand.get("k", -1); if hk >= 0 and o.size() > 0 and not has_meta("over"):
		if P.enode(e, 1 if dirn > 0 else 0) == hk: set_meta("over", true)
		else: o.sort_custom(func(a, b): return P.npos[P.enode(a / 2, 1 - a % 2)].distance_to(P.npos[hk]) < P.npos[P.enode(b / 2, 1 - b % 2)].distance_to(P.npos[hk])); nxt = o[0]
	if line.is_empty() or o.is_empty(): return
	var at_ := P.enode(e, 1 if dirn > 0 else 0); if at_ == line.nodes[heading_to]: heading_to = 1 - heading_to; BusDress.tell(_model, line.name, line.ends[heading_to]); mgr.stats["terminus"] = mgr.stats.get("terminus", 0) + 1
	var to: Dictionary = line.to[heading_to]; var bd := INF; for q in o: var d: float = to.get(P.enode(q / 2, 1 - q % 2), INF) + P.elen[q / 2]; if d < bd: bd = d; nxt = q
func _physics_process(dt: float) -> void:
	if _kv != Vector3.ZERO or wrecked:
		if _kv != Vector3.ZERO: _knocked(dt)
		stuck = stuck + dt; return
	var P := World.P; var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); halted -= dt; var want: float = minf(CRUISE[kind], STREET[clampi(P.ecls(e), 0, 6)]) * (0.8 + 0.4 * brain.temper); _tick += 1; if _tick % 5 == 0 or _gap < 6 and _tick % 2 == 0: _gap = mgr.gap_ahead(self, f)
	else: _gap -= speed * dt
	want *= 1.0 - 0.28 * Weather.rain - 0.35 * Season.fog(GameState.hour); _siren(dt, f)      # wet road, fog: everybody slows down
	var gap := _gap - 1.6 * Weather.rain; want = minf(want, maxf(0, gap - 1.8 + brain.temper) * 1.1); if halted > 0: want = 0
	var end := P.elen[e] - _trim(); var node := P.enode(e, 1 if dirn > 0 else 0)
	_look -= dt; if _look <= 0 and _curve.is_empty(): _look = 0.35; _choose_lane(f, want, end - s)
	var was := lat; lat = move_toward(lat, _lat_to, dt * minf(speed * 0.35, 1.7)); if _rider: _trip -= dt; if _trip <= 0 and _curve.is_empty() and _gap > 5: halted = 3.0; _drop()
	if yielding > 0.0: want = minf(want, 1.2 if _lat_to == lat else 4.0)
	if _curve.is_empty():
		var left := end - s; want = minf(want, _stop_for(left)); var ahead: Vector3 = at(minf(s + 9, P.elen[e]))[1]; want = minf(want, lerpf(3.0, 16.0, clampf(ahead.dot(f), 0, 1)))
		if left < 14: want = minf(want, 5.5)
		var red := left < 22 and not mgr._signals.go(node, f); waiting = red and left < 3
		if red: want = minf(want, maxf(0, left - 0.5) * 0.7)
		if not red and left < 14 and P.nodes[node].size() > 2 and not mgr.claim(node, self): want = minf(want, maxf(0, left - 0.6) * 0.8)
		if left <= 0.2 and not red and (P.nodes[node].size() <= 2 or mgr.claim(node, self)):
			var p0 := global_position; e = nxt / 2; dirn = 1 if nxt % 2 == 0 else -1; s = _trim(); var a := at(s); var L := p0.distance_to(a[0]); _curve = [p0, p0 + f * L * 0.45, a[0] - a[1] * L * 0.45, a[0], node]; _len = maxf(L * 1.1, 0.5); _u = 0; lat = 0; _lat_to = 0
	else: want = minf(want, 5.0)
	speed = move_toward(speed, want, (9.0 if want < speed else 2.6) * dt); var mv := speed * dt; var before := global_position; var d := f
	if _curve.is_empty(): s += mv; var a := at(s); global_position = a[0]; d = a[1] + Vector3.UP.cross(a[1]) * clampf((lat - was) / maxf(mv, 0.02), -0.35, 0.35)
	else:
		_u += mv / _len; var u := minf(_u, 1.0); global_position = _bez(u); d = _bez(u + 0.03) - _bez(u - 0.03)
		if _u >= 1: mgr.release(_curve[4], self); _curve = []; _pick()
	global_position.y = World.ride(before.y, global_position, speed, dt, _curve.is_empty() and P.ebridge(e))
	if Vector2(d.x, d.z).length() > 0.001: rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1 - exp(-10 * dt))
	var hz := size.z * 0.4; if _tick % 3 == 0: var h0 := World.surface(global_position + f * hz); var h1 := World.surface(global_position - f * hz); _tilt = -atan2(h0 - h1, hz * 2) if h0 != INF and h1 != INF and absf(h0 - h1) < hz else 0.0
	_model.rotation.x = lerp_angle(_model.rotation.x, _tilt, 0.12)
	for w in _wheels: Vehicle.spin(w, mv, 0)
	stuck = stuck + dt if speed < 0.3 and not waiting and halted <= 0 else 0.0; if stuck > 2.5 - brain.temper and stuck < 2.6 - brain.temper + dt * 1.5 and _rng.randf() < 0.3 + brain.temper * 0.6: mgr.honk(self); _shout()
	if stuck > 1.6 and _gap < 3.5 and _tick % 40 == 0: mgr.make_way(self, f)
	if stuck > 7: stuck = 0.0 if halted <= 0 and _curve.is_empty() and gap > 3 else stuck
var _kv := Vector3.ZERO        # still sliding from a blow
var _ks := 0.0
var wrecked := false           # does not drive on by itself
func knock(v: Vector3, turn: float) -> void:
	_kv += v * Vector3(1, 0, 1); _ks = clampf(_ks + turn, -2.6, 2.6); var hard := v.length(); if hard > 1.2: halted = maxf(halted, 5.0)
	if hard > 10.0 and not wrecked: wrecked = true; halted = 1e6; stuck = 0.0      # below about 36 km/h the driver shouts, and drives on
	if hard > 4.0 and Life.current: Life.current.main.force.accident(global_position, hard)
	if hard > 2.5: Garage.scar(_model, tint, clampf(hard / 11.0, 0.15, 1.0), hard > 6.0)
func _knocked(dt: float) -> void:
	speed = 0.0; var to := global_position + _kv * dt; if World.P and Nav.at(World.P, to + _kv.normalized() * size.z * 0.4) >= 0: _kv *= -0.1; to = global_position
	global_position = Vector3(to.x, World.ride(global_position.y, to, _kv.length(), dt), to.z); rotation.y += _ks * dt; _kv = _kv.move_toward(Vector3.ZERO, 7.4 * dt); _ks = lerpf(_ks, 0.0, 1 - exp(-3.2 * dt))
	if _kv.length() < 0.1 and not wrecked:      # pick up the lane again from where it ended up
		_kv = Vector3.ZERO; _ks = 0.0; if not _curve.is_empty(): mgr.release(_curve[4], self)
		var n := World.P.nearest(global_position, 6, 2); if n[0] == e: s = n[1] if dirn > 0 else World.P.elen[e] - n[1]
		s = minf(s + 7.0, World.P.elen[e] - 0.1); var a := at(s); var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var L := global_position.distance_to(a[0]); _curve = [global_position, global_position + f * L * 0.35, a[0] - a[1] * L * 0.35, a[0], -1]; _len = maxf(L * 1.1, 0.5); _u = 0
var waiting := false             # at a red light: patient, no horn
## The driver says it too, when you are the one in the way.
func _shout() -> void:
	var p: Node3D = mgr.player.vehicle if mgr.player.vehicle else mgr.player; if p.global_position.distance_to(global_position) > 11: return
	var w := Local.shout("angry_driver", _rng); if w == "": return
	if not _say: _say = Bubble.on(self, size.y + 0.4)
	_say.put(w, 3.0); Voice.say(w, brain.id, false, 0.7)
func busy() -> bool: return is_instance_valid(fare) or _rider != null or halted > 0
## Speed allowed by a passenger waving, or by a bus stop on this side of the road.
func _stop_for(left: float) -> float:
	if _park_t > 0 and yielding <= 0 and left > 12 and kind in ["car", "hatch", "suv", "sedan", "luxury", "van", "raja", "rani", "kutti", "jeep"] and _gap > 8 and World.P.ewidth(e) >= 8 and _rng.randf() < 0.0012: _park_t = -60.0; halted = _rng.randf_range(8, 18); var w := World.P.ewidth(e); _lat_to = clampf(w / 2 - size.x / 2 - 0.15 - minf(w * 0.25, w / 2 - size.x / 2 - 0.2), 0.0, 1.6); mgr.stats["parked"] = mgr.stats.get("parked", 0) + 1; return maxf(speed - 1.0, 0.0)
	_park_t += 0.016
	if kind == "auto" and fare != null:
		if not is_instance_valid(fare) or not fare.state in ["act", "board"] or fare.state == "act" and fare.action != "hail_auto": fare = null; return 99.0
		var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var q := fare.global_position - global_position; var z := q.dot(f); if z < -4 or absf(q.y) > 4: fare = null; return 99.0
		if z < 1.6 and q.length() < 9: halted = maxf(halted, 6.0) if fare.state == "act" else halted; if fare.state == "act": var n := fare; n._leave(); n.ride = self; n.state = "board"
		return maxf(0, z - 1.0) * 0.8 if z < 16 else 99.0
	if kind == "bus":
		if _served_e != e * 2 + int(dirn > 0): _served_e = e * 2 + int(dirn > 0); _served.clear()
		for q in mgr._stops.get(e, []):
			if q[1] in _served or q[2] != dirn and not World.P.eoneway(e): continue
			var z: float = (q[0] if dirn > 0 else World.P.elen[e] - q[0]) - s; if z < -2 or z > 26: continue
			if z < 1.2 or left < 1.5 and z < 9: _served.append(q[1]); _served.append_array(mgr._stops[e].filter(func(o): return absf(o[0] - q[0]) < 25.0).map(func(o): return o[1])); halted = 7.0; _lat_to = 0.0; mgr.bus_at(self, global_position); return 0.0
			return maxf(0.6, z * 0.6)
	return 99.0
## Stuck behind something slow: look left and right for a line that is free, the way drivers here really do.
var yielding := 0.0             # an ambulance is behind: to the edge, and stop
var _ear := randf()
var _park_t := 1.0
func _siren(dt: float, f: Vector3) -> void:
	yielding -= dt; _ear -= dt; if _ear > 0: return
	_ear = 0.4; for u in mgr.get_parent().force.units:
		if not is_instance_valid(u) or u.there or u.leaving: continue
		var q: Vector3 = global_position - u.global_position; var d := q.length(); if d > 48 or absf(q.y) > 5: continue
		if q.dot(Vector3(sin(u.rotation.y), 0, cos(u.rotation.y))) > -2.0:
			if yielding <= 0: mgr.stats["yield"] = mgr.stats.get("yield", 0) + 1
			yielding = 1.6; if _curve.is_empty() and kind != "bus": var w := World.P.ewidth(e); _lat_to = clampf(w / 2 - size.x / 2 - 0.15 - minf(w * 0.25, w / 2 - size.x / 2 - 0.2), 0.0, 1.6)      # as far left as the street allows
			return
func _choose_lane(f: Vector3, want: float, left: float) -> void:
	if yielding > 0: return
	var P := World.P; var w := P.ewidth(e); var small := HALF.has(kind); if kind == "bus" or left < (7.0 if small else 24.0) and lat == 0.0: return
	var base: float = minf(w * 0.25 if not P.eoneway(e) else (0.0 if w < 6 else w * 0.2 * _lane), w / 2 - size.x / 2 - 0.2)      # metres left of the middle
	if lat == 0.0 and (_gap > 9.0 or speed > want + 0.5 and _gap > 6.0 or halted > 0): return
	var best := 0.0; var bg: float = mgr.gap_ahead(self, f, lat) + (0.0 if small else 2.0)      # going back to the normal line is worth a little
	if left < 20 and not small: _lat_to = 0.0 if bg > 3 else _lat_to; return
	var right_edge := -(w / 2 - size.x / 2 - 0.3) if not P.eoneway(e) else -(w / 2 - size.x / 2 - 0.3)
	for x in ([0.9, -0.9, -1.5, -2.1] if small else [-1.7, -2.4]):
		var y: float = base + x; if y > w / 2 - size.x / 2 - 0.1 or y < right_edge: continue
		var g: float = mgr.gap_ahead(self, f, lat - x); if y < size.x / 2 and not P.eoneway(e): if not _clear_ahead(f, -y, 26.0 if small else 45.0): continue      # over the middle line: only when nobody is coming
		if g > bg + 5.0: bg = g; best = x
	if best != 0.0 and _lat_to == 0.0 and _rng.randf() < 0.25 + 0.4 * brain.temper: mgr.honk(self)
	if best != _lat_to: mgr.stats["pass"] = mgr.stats.get("pass", 0) + int(best != 0.0)
	_lat_to = best
func _clear_ahead(f: Vector3, side: float, reach: float) -> bool:
	for o in mgr.cars + ([mgr.player.vehicle] if mgr.player.vehicle else []):
		if o == self or not is_instance_valid(o): continue
		var q: Vector3 = o.global_position - global_position; var z := q.dot(f); if z > 0 and z < reach and q.length() < reach * 1.1 and Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)).dot(f) < 0.3 and absf(q.dot(f.cross(Vector3.UP))) < 5.0 + absf(side): return false
	return true
## Where people get in: the kerb side.
func door(from: Vector3) -> Vector3: var x := size.x / 2 + 0.45; return to_global(Vector3(x, 0, clampf(to_local(from).z, -size.z * 0.35, size.z * 0.35)))
func gone_from(n: Npc) -> bool: return global_position.distance_to(n.global_position) > 16 or halted <= 0 and speed > 2.5
func take(n: Npc) -> void:
	if fare == n:
		fare = null; halted = minf(halted, 1.2); _trip = 25.0 + _rng.randf() * 40.0; _rider = CharacterRig.make(n.brain.look, n.rig.tints); add_child(_rider); _rider.transform = Transform3D(Basis(), Vector3(0.18, -0.12, -0.92)); _rider.sit = 1; _rider.until(45); _rider.animate(0.25); _rider.skel.force_update_all_bone_transforms(); set_meta("who", n.brain)
	mgr.boarded(n)
func _drop() -> void:
	_rider.queue_free(); _rider = null; var b: Brain = get_meta("who"); b.cab = null; if not is_instance_valid(b.npc) and mgr.people.size() < Settings.v.npcs + 2: mgr._step_out(b, self)
	elif not is_instance_valid(b.npc): b.step = -1; b.trail = PackedVector3Array()
func _bez(u: float) -> Vector3: var a: Vector3 = _curve[0]; return a.bezier_interpolate(_curve[1], _curve[2], _curve[3], u)
## Rammed by the player: the driver stops, and an angry one gets out.
func bumped(by: Node3D, v: float) -> void:
	if halted > 0: return
	halted = 6.0; speed = 0; mgr.honk(self); if v > 4 and brain.temper > 0.35 and _model: mgr.driver_out(self, by, false)
func prompt_name() -> String: return Vehicle.SPECS[kind].name
