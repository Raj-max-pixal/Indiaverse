class_name TrafficCar extends AnimatableBody3D
## Drives the real street network on the left, slows for bends, queues, yields at junctions and has a driver with a mind.
const CRUISE := {"auto": 9.0, "car": 13.0, "bus": 9.5, "scooter": 11.0, "bike": 13.0, "sport": 14.0}
const STREET := [16.0, 12.5, 11.0, 9.5, 8.0, 6.5, 5.0]
const NEED := {"auto": 4.0, "car": 5.0, "bus": 7.0, "scooter": 3.2, "bike": 3.2, "sport": 5.0}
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
static func make(k: String, b: Brain) -> TrafficCar:
	var c := TrafficCar.new(); c.kind = k; c.brain = b; c._rng.seed = b.id * 7 + 1; c.size = Vehicle.SPECS[k].size; var paint := [Color(0.86, 0.86, 0.84), Color(0.45, 0.05, 0.06), Color(0.08, 0.14, 0.28), Color(0.50, 0.52, 0.55), Color(0.10, 0.10, 0.11), Color(0.30, 0.10, 0.06)]
	c.tint = paint[c._rng.randi() % 6] if k in ["car", "scooter", "bike"] else Color.WHITE; c._model = Vehicle.model(k, c.tint); c.add_child(c._model); for w in c._model.find_children("wheel*", "", true, false): c._wheels.append(w)
	var r := driver(k, b.id); if r: c.add_child(r)
	return c
## Whoever sits at the wheel, dressed from a number so the same driver always looks the same.
static func driver(k: String, sd: int) -> CharacterRig:
	var seat = Vehicle.SPECS[k].seat; if seat == null: return null
	var g := RandomNumberGenerator.new(); g.seed = sd; var r := CharacterRig.make("man_shirt", {"skin": Npc.SKINS[g.randi() % 4], "top": Color(0.80, 0.68, 0.42) if k == "auto" else Npc.LOOKS.man_shirt.top[g.randi() % 5], "bottom": Color(0.2, 0.2, 0.24)}); r.name = "driver"; r.transform = Vehicle.seat_xf(k); r.sit = 1; r.ready.connect(func(): r.animate(0.25); r.skel.force_update_all_bone_transforms())      # bones only take a pose inside the scene
	r.mesh.visibility_range_end = 60; return r
func _ready() -> void:
	sync_to_physics = false; collision_layer = 8; collision_mask = 0; add_to_group("traffic"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.3; add_child(c)
static func usable(P: Place, q: int, k: String) -> bool: var x := q / 2; return P.ecls(x) <= 6 and P.ewidth(x) >= NEED[k] and not (P.eoneway(x) and q % 2 == 1)
func at(s_: float) -> Array:
	var P := World.P; var a := P.along(e, s_, dirn); var w := P.ewidth(e); var off := (w * 0.25 if not P.eoneway(e) else (0.0 if w < 6 else w * 0.2 * _lane)); var q: Vector3 = a[0] + Vector3.UP.cross(a[1]).normalized() * minf(off, w / 2 - size.x / 2 - 0.2); if not P.ebridge(e): q.y = P.height(q.x, q.z)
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
func _physics_process(dt: float) -> void:
	var P := World.P; var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); halted -= dt; var want: float = minf(CRUISE[kind], STREET[clampi(P.ecls(e), 0, 6)]) * (0.8 + 0.4 * brain.temper); _tick += 1; if _tick % 5 == 0 or _gap < 6 and _tick % 2 == 0: _gap = mgr.gap_ahead(self, f)
	else: _gap -= speed * dt
	var gap := _gap; want = minf(want, maxf(0, gap - 1.8 + brain.temper) * 1.1); if halted > 0: want = 0
	var end := P.elen[e] - _trim(); var node := P.enode(e, 1 if dirn > 0 else 0)
	if _curve.is_empty():
		var left := end - s; var ahead: Vector3 = at(minf(s + 9, P.elen[e]))[1]; want = minf(want, lerpf(3.0, 16.0, clampf(ahead.dot(f), 0, 1)))
		if left < 14: want = minf(want, 5.5)
		if left < 14 and P.nodes[node].size() > 2 and not mgr.claim(node, self): want = minf(want, maxf(0, left - 0.6) * 0.8)
		if left <= 0.2 and (P.nodes[node].size() <= 2 or mgr.claim(node, self)):
			var p0 := global_position; e = nxt / 2; dirn = 1 if nxt % 2 == 0 else -1; s = _trim(); var a := at(s); var L := p0.distance_to(a[0]); _curve = [p0, p0 + f * L * 0.45, a[0] - a[1] * L * 0.45, a[0], node]; _len = maxf(L * 1.1, 0.5); _u = 0
	else: want = minf(want, 5.0)
	speed = move_toward(speed, want, (9.0 if want < speed else 2.6) * dt); var mv := speed * dt; var before := global_position; var d := f
	if _curve.is_empty(): s += mv; var a := at(s); global_position = a[0]; d = a[1]
	else:
		_u += mv / _len; var u := minf(_u, 1.0); global_position = _bez(u); d = _bez(u + 0.03) - _bez(u - 0.03); if not P.ebridge(e): global_position.y = P.height(global_position.x, global_position.z) + 0.05
		if _u >= 1: mgr.release(_curve[4], self); _curve = []; _pick()
	if Vector2(d.x, d.z).length() > 0.001: rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1 - exp(-10 * dt))
	var hz := size.z * 0.4; var h0 := P.height(global_position.x + f.x * hz, global_position.z + f.z * hz); var h1 := P.height(global_position.x - f.x * hz, global_position.z - f.z * hz); _model.rotation.x = lerp_angle(_model.rotation.x, 0.0 if P.ebridge(e) else -atan2(h0 - h1, hz * 2), 0.2)
	for w in _wheels: Vehicle.spin(w, mv, 0)
	stuck = stuck + dt if speed < 0.3 else 0.0; if stuck > 2.5 - brain.temper and stuck < 2.6 - brain.temper + dt * 1.5 and _rng.randf() < 0.3 + brain.temper * 0.6: mgr.honk(self)
	if stuck > 7: stuck = 0.0 if halted <= 0 and _curve.is_empty() and gap > 3 else stuck
func _bez(u: float) -> Vector3: var a: Vector3 = _curve[0]; return a.bezier_interpolate(_curve[1], _curve[2], _curve[3], u)
## Rammed by the player: the driver stops, and an angry one gets out.
func bumped(by: Node3D, v: float) -> void:
	if halted > 0: return
	halted = 6.0; speed = 0; mgr.honk(self); if v > 4 and brain.temper > 0.35 and _model: mgr.driver_out(self, by, false)
func prompt_name() -> String: return Vehicle.SPECS[kind].name
