class_name Responder extends AnimatableBody3D
## A police car, police bike, ambulance or fire engine on its way: takes the real streets, passes what stands in the way, stops near the goal and lets its crew out.
var kind := "police"
var force: Force
var goal := Vector3.ZERO
var chase: Node3D = null            # somebody to follow instead of a fixed place
var crew := 2
var speed := 0.0
var there := false                  # has stopped at the goal
var leaving := false
var size := Vector3(1.9, 1.7, 4.4)
var top := 19.0
var life := 0.0
var job := {}                       # ambulance: {body}; fire engine: {fire}
var out: Array[Npc] = []
var _way := PackedVector3Array()
var _i := 0
var _asked := Vector3.INF
var _re := 0.0
var _lat := 0.0
var _model: Node3D
var _wheels: Array[Node3D] = []
var _siren := AudioStreamPlayer3D.new()
var _blue: Array = []
var _t := 0.0
static func make(k: String, f: Force) -> Responder:
	var r := Responder.new(); r.kind = k; r.force = f; var look: String = {"special": "suv", "towing": "pickup"}.get(k, k); var s: Dictionary = Vehicle.SPECS[look]; r.size = s.size; r.top = {"special": 21.0, "police": 20.0, "police_bike": 23.0, "ambulance": 18.0, "fire_engine": 15.0, "towing": 16.0}[k]; r.crew = {"special": 4, "police": 2, "police_bike": 1, "ambulance": 2, "fire_engine": 3, "towing": 1}[k]
	r._model = Vehicle.model(look, Color.WHITE if k != "special" else Color(0.05, 0.06, 0.08)); r.add_child(r._model); for w in r._model.find_children("wheel*", "", true, false): r._wheels.append(w)
	var d := TrafficCar.driver(look, randi()); if d: d.name = "driver"; r.add_child(d); if Force.is_police(k): d.wear_cap()
	return r
func _ready() -> void:
	sync_to_physics = false; collision_layer = 8; collision_mask = 0; add_to_group("traffic"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.3; add_child(c)
	_siren.stream = Sfx.stream("siren" if kind != "ambulance" else "siren_amb"); _siren.unit_size = 9; _siren.max_distance = 170; _siren.volume_db = -9; add_child(_siren); if kind != "towing": _siren.play()
	var y := size.y + 0.30; var am := kind == "towing"; for q in [[-0.32, Color(0.1, 0.3, 1.0) if not am else Color(1, 0.55, 0.05)], [0.32, Color(1.0, 0.08, 0.05) if not am else Color(1, 0.55, 0.05)]]:
		var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(0.42 if size.x > 1 else 0.10, 0.13, 0.2); m.mesh = x; var s := StandardMaterial3D.new(); s.albedo_color = q[1]; s.emission_enabled = true; s.emission = q[1]; m.material_override = s; m.position = Vector3(q[0] * (1.0 if size.x > 1 else 0.5), y, 0.15 if size.x > 1 else -0.9); add_child(m); _blue.append(s)
	var l := OmniLight3D.new(); l.omni_range = 11; l.position.y = y + 0.4; l.name = "lamp"; add_child(l)
func start(at: Vector3) -> void:
	var P := World.P; var b := P.nearest(at, 7, 4); var a := P.along(b[0], b[1]); global_position = a[0]; global_position.y = World.ground(a[0]) + 0.05; var t: Vector3 = a[1]; if t.dot(goal - global_position) < 0: t = -t
	rotation.y = atan2(t.x, t.z); _route()
func _route() -> void: _asked = goal; _way = World.P.route(global_position, goal); _i = 0; while _i < _way.size() - 1 and _way[_i].distance_to(global_position) < 7: _i += 1
func gone_quiet() -> void: leaving = true; there = false; chase = null; _siren.stop(); goal = World.P.roadside(force.main.player.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 260.0, 1.0); _route()
func _physics_process(dt: float) -> void:
	_t += dt; life += dt; var on := not leaving; for i in 2: _blue[i].emission_energy_multiplier = (4.0 if (int(_t * 5) + i) % 2 == 0 else 0.3) if on else 0.2
	var l: OmniLight3D = get_node("lamp"); l.light_color = Color(1, 0.6, 0.1) if kind == "towing" else (Color(0.2, 0.4, 1)) if int(_t * 5) % 2 == 0 else Color(1, 0.15, 0.1); l.light_energy = (1.0 + 3.0 * World.night) if on else 0.0
	if not is_instance_valid(chase): chase = null
	if chase:      # nobody knows where you are once they have lost sight of you: they go to where you were last seen
		var L := force.law(); if chase is Player and L.blind > 5.0 and L.last_at != Vector3.INF: goal = L.last_at
		else: goal = chase.global_position
	_re -= dt; if _re <= 0: _re = 1.4; if goal.distance_to(_asked) > 14 or _way.is_empty(): _route()
	var to := goal - global_position; to.y = 0; var near := to.length(); var stop := size.z / 2 + (6.5 if Force.is_police(kind) else 5.5)
	var fast: bool = chase is Player and (chase as Player).pace() > 4.5
	if there and near > 30 and chase: there = false
	var end := _i >= _way.size(); var want := top
	if near < stop and not fast or end and near < 45 or there: want = 0.0
	elif end: want = 0.0 if near > 45 else 5.0
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var aim := goal
	if not end:
		aim = _way[_i]; var dir := (aim - global_position) * Vector3(1, 0, 1); if dir.length() < 4.0 + speed * 0.25: _i += 1
		if dir.length() > 0.1: want = minf(want, lerpf(4.5, top, clampf(dir.normalized().dot(f) * 1.3 - 0.3, 0, 1)))
	if Engine.get_physics_frames() % 12 == 0: var g: float = force.main.traffic.gap_ahead(self, f, 0.0); _lat = 2.3 if g < 12 and want > 0 else (1.2 if not end else 0.0); if g < 2.5 and not chase is Player: want = minf(want, 3.0)
	speed = move_toward(speed, want, (14.0 if want < speed else 6.0) * dt)
	if speed > 0.2:
		var side := f.cross(Vector3.UP) * (_lat if _lat > 2 else -_lat); var q := (aim + side * 0.6 - global_position) * Vector3(1, 0, 1); if q.length() > 0.5: rotation.y = lerp_angle(rotation.y, atan2(q.x, q.z), 1 - exp(-(2.2 + speed * 0.12) * dt))
		f = Vector3(sin(rotation.y), 0, cos(rotation.y)); var old := global_position.y; global_position += f * speed * dt; global_position.y = World.ride(old, global_position, speed, dt, true); for w in _wheels: Vehicle.spin(w, speed * dt, 0)
	if not there and not leaving and speed < 0.6 and want == 0.0 and (near < 46): there = true; force.arrived(self)
	if leaving and (global_position.distance_to(force.main.player.global_position) > 150 or end and speed < 0.5 and global_position.distance_to(force.main.player.global_position) > 60 or life > 400): force.drop(self)
	_siren.volume_db = move_toward(_siren.volume_db, -26.0 if there else -9.0, dt * 12)
func door(side := 1.0) -> Vector3: var p := to_global(Vector3(side * (size.x / 2 + 0.7), 0, 0.3)); p.y = World.ground(p) + 0.1; return p
func bumped(_by: Node3D, v: float) -> void: speed *= 0.3; if v > 5 and Force.is_police(kind): force.main.traffic.crime("assault_police", force.main.player, global_position)
func on_shot(by: Node3D, _d: float, _dir: Vector3) -> void: if by is Player: force.main.traffic.crime("assault_police" if Force.is_police(kind) else "assault", by, global_position)
