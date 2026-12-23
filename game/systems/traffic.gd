class_name Traffic extends Node3D
## Keeps a ring of pedestrians and vehicles alive around the player.
var player: Player
var cars: Array[TrafficCar] = []
var people: Array[Npc] = []
var _claims := {}
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var honks := AudioStreamPlayer3D.new()
func _ready() -> void: _rng.seed = 77; honks.unit_size = 6; honks.volume_db = -10; add_child(honks)
func valid(n: Vector2i) -> bool: return n.x > World.LIMIT.position.x and n.x <= ChunkBuilder.SEA_X and n.y > World.LIMIT.position.y and n.y < World.LIMIT.end.y
func claim(n: Vector2i, c: TrafficCar) -> bool:
	var q = _claims.get(n); var now := Time.get_ticks_msec()
	if q == null or not is_instance_valid(q[0]) or q[0] == c or now - q[1] > 9000: _claims[n] = [c, now if q == null or not is_instance_valid(q[0]) or q[0] != c else q[1]]; return true
	return false
func release(n: Vector2i, c: TrafficCar) -> void: if _claims.has(n) and _claims[n][0] == c: _claims.erase(n)
func honk(c: TrafficCar) -> void: honks.global_position = c.global_position; honks.stream = Sfx.stream(Vehicle.SPECS[c.kind].horn); honks.play()
func gap_ahead(c: Node3D, f: Vector3) -> float:
	var best := 99.0; var p := c.global_position; var sd := f.cross(Vector3.UP); var hz: float = c.size.z / 2; var hx: float = c.size.x / 2
	var chk := func(q: Vector3, l: float, w: float) -> float: var d := q - p; var z := d.dot(f); return z - hz - l if z > 0 and z < 30 and absf(d.dot(sd)) < hx + w else 99.0
	for o in cars: if o != c: var same := absf(f.dot(Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)))); best = minf(best, chk.call(o.global_position, lerpf(o.size.x, o.size.z, same) / 2, lerpf(o.size.z, o.size.x, same) / 2 + 0.3))
	if player.vehicle == null: best = minf(best, chk.call(player.global_position, 0.8, 0.7))
	for o in get_tree().get_nodes_in_group("drivable"): if o.global_position.distance_squared_to(p) < 1200: best = minf(best, chk.call(o.global_position, o.size.z / 2, o.size.x / 2))
	for o in people: if o.global_position.y < 0.1 and o.global_position.distance_squared_to(p) < 500: best = minf(best, chk.call(o.global_position, 0.8, 0.65))
	return best
func _physics_process(dt: float) -> void:
	_t -= dt; if _t > 0 or not player: return
	_t = 0.15; var p := player.global_position
	for i in range(cars.size() - 1, -1, -1): if cars[i].global_position.distance_to(p) > 190 or (cars[i].stuck > 25 and cars[i].global_position.distance_to(p) > 40) or cars.size() > Settings.v.traffic: release(cars[i].b, cars[i]); cars[i].queue_free(); cars.remove_at(i)
	for i in range(people.size() - 1, -1, -1): if people[i].global_position.distance_to(p) > 120 or people.size() > Settings.v.npcs: people[i].queue_free(); people.remove_at(i)
	if cars.size() < Settings.v.traffic: _add_car(p)
	if people.size() < Settings.v.npcs: _add_npc(p)
	for c in cars: if c.speed > 3.5 and not player.vehicle:
		var d := player.global_position - c.global_position; var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); if absf(d.y) < 1 and d.dot(f) > 0 and d.dot(f) < c.size.z / 2 + 0.7 and absf(d.dot(f.cross(Vector3.UP))) < c.size.x / 2 + 0.25: player.damage(c.speed * 3); player.velocity += f * c.speed + Vector3.UP * 3
func _add_car(p: Vector3) -> void:
	var n := Vector2i(roundi(p.x / 80), roundi(p.z / 80)) + Vector2i(_rng.randi_range(-2, 2), _rng.randi_range(-2, 2)); var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][_rng.randi() % 4]
	if not valid(n) or not valid(n + d): return
	var f := _rng.randf_range(0.1, 0.8); var s := TrafficCar.lane(n, n + d, false).lerp(TrafficCar.lane(n, n + d, true), f); var far := s.distance_to(p); if far < (28 if cars.size() < 5 else 60) or far > 180: return
	for c in cars: if c.global_position.distance_to(s) < 14: return
	for o in get_tree().get_nodes_in_group("drivable"): if o.global_position.distance_to(s) < 9: return
	var c := TrafficCar.make(["auto", "auto", "car", "car", "scooter", "scooter", "scooter", "bus"][_rng.randi() % 8], _rng.randi()); c.mgr = self; add_child(c); c.start(n, n + d, f); cars.append(c)
func _add_npc(p: Vector3) -> void:
	var k := Vector2i(floori(p.x / 80), floori(p.z / 80)) + Vector2i(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1)); if k.x > ChunkBuilder.SEA_X or not World.LIMIT.has_point(k): return
	var n := Npc.make(["man_shirt", "man_shirt", "man_veshti", "woman_sari", "woman_sari", "woman_kurta"][_rng.randi() % 6], _rng.randi()); add_child(n); n.place(k, [0, 2][_rng.randi() % 2] if k.x == 4 else _rng.randi() % 4, _rng.randf())
	var far := n.global_position.distance_to(p); if far < (7 if people.size() < 6 else 25) or far > 110: n.queue_free(); return
	n.player = player; people.append(n)
