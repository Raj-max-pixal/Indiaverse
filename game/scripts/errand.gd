class_name Errand extends AnimatableBody3D
## A working vehicle on its round: takes the real streets, keeps left, waits behind others, stops at a list of places for as long as the work there needs, and drives away.
signal stopped(i: int)
signal gone
var main: Node
var kind := "pickup"
var size := Vector3(1.55, 1.7, 3.7)
var stops: Array[Vector3] = []
var at := 0
var hold := 0.0                     # seconds it still stands; whoever works there may lengthen it
var speed := 0.0
var top := 7.5
var life := 0.0
var mine := false                    # the player sits inside
var leaving := false
var _way := PackedVector3Array()
var _i := 0
var _gap := 99.0
var _lane := 0.0                    # how far left of the middle there is room for it
var _still := 0.0
var _wheels: Array[Node3D] = []
var _hum := AudioStreamPlayer3D.new()
static func make(m: Node, k: String, tint: Color, from: Vector3, to: Array[Vector3]) -> Errand:
	var e := Errand.new(); e.main = m; e.kind = k; e.size = Vehicle.SPECS[k].size; e.stops = to; var md := Vehicle.model(k, tint); e.add_child(md); for w in md.find_children("wheel*", "", true, false): e._wheels.append(w)
	var d := TrafficCar.driver(k, 7); if d: e.add_child(d)
	m.add_child(e); e._begin(from); return e
func _ready() -> void:
	sync_to_physics = false; collision_layer = 8; collision_mask = 0; process_mode = Node.PROCESS_MODE_PAUSABLE; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_to_group("traffic"); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.15; add_child(c)
	_hum.stream = Sfx.stream("engine_auto"); _hum.unit_size = 4; _hum.max_distance = 45; _hum.volume_db = -14; add_child(_hum); _hum.play()
func _begin(p: Vector3) -> void:
	var b := World.P.nearest(p, 7, 4); var a := [p, Vector3.BACK]; if b[0] >= 0: a = World.P.along(b[0], b[1])
	global_position = a[0]; global_position.y = World.ground(a[0]) + 0.05; _route(); var t: Vector3 = a[1]; if _way.size() > _i and t.dot(_way[_i] - global_position) < 0: t = -t
	rotation.y = atan2(t.x, t.z)
func goal() -> Vector3: return stops[at] if at < stops.size() else global_position
func _route() -> void: _way = World.P.route(global_position, goal()); _i = 0; while _i < _way.size() - 1 and _way[_i].distance_to(global_position) < 6: _i += 1
func fwd() -> Vector3: return Vector3(sin(rotation.y), 0, cos(rotation.y))
func rear(back := 0.7) -> Vector3: var p := global_position - fwd() * (size.z / 2 + back); p.y = World.ground(p) + 0.02; return p
func waiting() -> bool: return hold > 0.0
func _physics_process(dt: float) -> void:
	life += dt; var me: Vector3 = main.player.global_position; var far := global_position.distance_to(me)
	if hold > 0.0:
		speed = 0.0; hold -= dt; if hold <= 0.0: at += 1; if at >= stops.size() and not leaving: leaving = true; stops.append(World.P.roadside(World.clamp_pos(global_position + (global_position - me).normalized() * 190.0), 1.0))
		if hold <= 0.0: _route()
		return
	if leaving and (far > 120 or at >= stops.size()) and far > 55 or life > 420 and far > 70: gone.emit(); queue_free(); return
	if at >= stops.size(): hold = 3.0; at = stops.size() - 1; return
	var to := goal() - global_position; to.y = 0; var near := to.length(); var end := _i >= _way.size(); var f := fwd(); var want := top; var aim := goal()
	if not leaving and (near < size.z / 2 + 3.2 or end and near < 30): want = 0.0
	elif not end:
		aim = _way[_i]; var d := (aim - global_position) * Vector3(1, 0, 1); if d.length() < 3.2 + speed * 0.25: _i += 1
		if d.length() > 0.1: want = minf(want, lerpf(2.6, top, clampf(d.normalized().dot(f) * 1.3 - 0.3, 0, 1)))
	else: want = 3.0
	if Engine.get_physics_frames() % 10 == 0: _gap = main.traffic.gap_ahead(self, f, 0.0); var e := World.P.nearest(global_position, 11, 1); _lane = clampf(World.P.ewidth(e[0]) / 2 - size.x / 2 - 0.5, 0.0, 1.5) if e[0] >= 0 else 0.0
	var blocked := _gap < 2.6 + speed * 0.7; if blocked and want > 0: want = 0.0
	_still = _still + dt if blocked and speed < 0.3 and want == 0.0 else 0.0; if _still > 9.0: want = 1.6      # squeezes past slowly instead of standing for ever
	speed = move_toward(speed, want, (9.0 if want < speed else 2.6) * dt)
	if speed > 0.15:
		var q := (aim - f.cross(Vector3.UP) * minf(_lane, near * 0.2) - global_position) * Vector3(1, 0, 1); if q.length() > 0.5: rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), 1 - exp(-(1.8 + speed * 0.12) * dt))
		var y := global_position.y; global_position += fwd() * speed * dt; global_position.y = World.ride(y, global_position, speed, dt, true); for w in _wheels: Vehicle.spin(w, speed * dt, 0)
	_hum.pitch_scale = 0.75 + speed * 0.05
	if not leaving and want == 0.0 and speed < 0.2 and not blocked: hold = 5.0; stopped.emit(at)
	elif not leaving and speed < 0.2 and near < size.z / 2 + 4.0: hold = 5.0; stopped.emit(at)
func bumped(_by: Node3D, _v: float) -> void: speed *= 0.3
