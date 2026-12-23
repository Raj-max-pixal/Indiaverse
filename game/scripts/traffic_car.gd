class_name TrafficCar extends AnimatableBody3D
## Follows the left-hand lanes of the street grid, queues, and yields at junctions.
const CRUISE := {"auto": 7.5, "car": 9.5, "bus": 7.0, "scooter": 8.5}
var kind := "auto"
var a := Vector2i.ZERO
var b := Vector2i.ZERO
var next := Vector2i.ZERO
var speed := 6.0
var stuck := 0.0
var _curve: Array = []
var _u := 0.0
var _wheels: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var mgr: Traffic
var size: Vector3
static func make(k: String, seed_: int) -> TrafficCar:
	var c := TrafficCar.new(); c.kind = k; c._rng.seed = seed_; c.size = Vehicle.SPECS[k].size; var paint := [Color(0.92, 0.92, 0.90), Color(0.55, 0.06, 0.07), Color(0.10, 0.18, 0.36), Color(0.60, 0.62, 0.65), Color(0.12, 0.12, 0.13)]
	var m := Vehicle.model(k, paint[c._rng.randi() % 5] if k in ["car", "scooter"] else Color.WHITE); c.add_child(m)
	for w in m.find_children("wheel*", "", true, false): c._wheels.append(w)
	var seat = Vehicle.SPECS[k].seat
	if seat != null: var r := CharacterRig.make("man_shirt", {"skin": Npc.SKINS[1], "top": Color(0.80, 0.68, 0.42) if k == "auto" else Npc.LOOKS.man_shirt.top[c._rng.randi() % 5], "bottom": Color(0.2, 0.2, 0.24)}); c.add_child(r); r.position = seat; r.sit = 1; r.animate(0.01)
	return c
func _ready() -> void:
	sync_to_physics = false; collision_layer = 8; collision_mask = 0; add_to_group("traffic"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position.y = size.y / 2 + 0.3; add_child(c)
static func lane(p: Vector2i, q: Vector2i, end: bool) -> Vector3:
	var d := Vector2(q - p); var l := Vector2(d.y, -d.x) * 2.1; var o := (Vector2(q) * 80 - d * 9 if end else Vector2(p) * 80 + d * 9) + l; return Vector3(o.x, 0, o.y)
func start(p: Vector2i, q: Vector2i, f: float) -> void: a = p; b = q; _pick(); global_position = lane(a, b, false).lerp(lane(a, b, true), f); var d := Vector2(b - a); rotation.y = atan2(d.x, d.y); _curve = []
func _pick() -> void:
	var o: Array[Vector2i] = []; for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var n: Vector2i = b + d; if n != a and mgr.valid(n): o.append(n); if d == b - a: o.append(n)
	next = o[_rng.randi() % o.size()] if o.size() > 0 else a
func _physics_process(dt: float) -> void:
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var want: float = CRUISE[kind]; var gap := mgr.gap_ahead(self, f)
	want = minf(want, maxf(0, gap - 1.6) * 1.1)
	if _curve.is_empty():
		var e := lane(a, b, true); var left := (e - global_position).dot(f)
		if left < 14 and not mgr.claim(b, self): want = minf(want, maxf(0, left - 0.6) * 0.8)
		if left <= 0.15: if mgr.claim(b, self): var s := lane(b, next, false); var c := Vector3(b.x * 80, 0, b.y * 80); var straight := (next - b) == (b - a); _curve = [global_position, (global_position + s) / 2 if straight else _corner(global_position, f, s, c), s]; _u = 0
	else: want = minf(want, 5.0 if (next - b) != (b - a) else want)
	speed = move_toward(speed, want, (9.0 if want < speed else 2.6) * dt); var mv := speed * dt
	if _curve.is_empty(): var e := lane(a, b, true); var t := e - global_position; if t.length() > 0.05: global_position += t.normalized() * minf(mv, t.length()); rotation.y = lerp_angle(rotation.y, atan2(t.x, t.z) if t.length() > 1.0 else rotation.y, 0.2)
	if not _curve.is_empty():
		var L: float = (_curve[1] - _curve[0]).length() + (_curve[2] - _curve[1]).length(); _u += mv / maxf(L * 0.92, 0.1); var p := _bez(minf(_u, 1.0)); var t := _bez(minf(_u + 0.03, 1.03)) - p; global_position = p; if t.length() > 0.001: rotation.y = atan2(t.x, t.z)
		if _u >= 1: mgr.release(b, self); a = b; b = next; _curve = []; _pick()
	for w in _wheels: Vehicle.spin(w, mv, 0)
	stuck = stuck + dt if speed < 0.3 else 0.0; if stuck > 3 and stuck < 3 + dt * 1.5 and _rng.randf() < 0.5: mgr.honk(self)
func _corner(p: Vector3, f: Vector3, s: Vector3, _c: Vector3) -> Vector3: return p + f * (s - p).dot(f)
func _bez(u: float) -> Vector3: return _curve[0] * (1 - u) * (1 - u) + _curve[1] * 2 * u * (1 - u) + _curve[2] * u * u
