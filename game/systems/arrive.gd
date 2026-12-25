class_name Arrive extends Node
## Puts you down where a person can stand: on the street in front of the door, never inside a wall or a house.
## Every arrival goes through here, and it keeps an eye on you afterwards in case you do end up inside something.
var main: Node
var _soon := 0.0
var _in := 0.0
var _last := Vector3.INF
var _tick := 0.0
static func inside(P: Place, p: Vector3) -> bool:
	var c := P.chunk_of(p); var q := Vector2(p.x, p.z)
	for x in range(c.x - 1, c.x + 2):
		for z in range(c.y - 1, c.y + 2):
			if not P.has_chunk(Vector2i(x, z)): continue
			var s := P.span("bld", Vector2i(x, z))
			for i in range(s.x, s.x + s.y):
				var o := P.bi[i * 6]; var n := P.bi[i * 6 + 1]; if absf(P.bv[o].x - q.x) > 120 or absf(P.bv[o].y - q.y) > 120: continue
				if Geometry2D.is_point_in_polygon(q, P.bv.slice(o, o + n)): return true
	return false
## The working place or house whose door is at p, or {}.
static func door(life: Node, p: Vector3) -> Dictionary:
	var best := {}; var bd := 16.0
	for f in life.facilities() + life.homes():
		var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d < bd: bd = d; best = f
	return best
## On the street before a door (or before a point): [place to stand, way to look].
static func street(P: Place, p: Vector3, f := {}) -> Array:
	var goal: Vector3 = Life.at(f) if f.size() > 0 else p; var src: Vector3 = Life.front(f, 2.5) if f.size() > 0 else p; var b := P.nearest(src, 8, 4)
	if b[0] < 0 or f.is_empty() and b[2] > 160.0:
		for r in [0.0, 4.0, 9.0, 16.0, 28.0]:
			for i in 8: var q: Vector3 = src + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * r; q.y = P.height(q.x, q.z) + 0.25; if not inside(P, q): return [q, 0.0]
		return [src, 0.0]
	for off in [0.0, 3.0, -3.0, 6.0, -6.0, 10.0, -10.0, 16.0, -16.0, 25.0, -25.0]:
		var a := P.along(b[0], clampf(b[1] + off, 0.5, maxf(0.5, P.elen[b[0]] - 0.5))); var n: Vector3 = a[1].cross(Vector3.UP).normalized(); if n.dot(src - a[0]) < 0: n = -n
		for side in [1.0, -1.0, 0.0]:
			var q: Vector3 = a[0] + n * side * maxf(0.0, P.ewidth(b[0]) / 2 - 0.7); q.y = P.height(q.x, q.z) + 0.25; if inside(P, q): continue
			var d := goal - q; return [q, atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 1.5 else atan2(a[1].x, a[1].z)]
	var m: Vector3 = P.along(b[0], b[1])[0]; m.y = P.height(m.x, m.z) + 0.25; return [m, 0.0]
## Is there room for a person here? Walls, trees, posts, vehicles and parked scooters count.
func room_at(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.26; c.height = 1.3; q.shape = c; q.transform.origin = p + Vector3.UP * 1.1; q.collision_mask = 8 | 16
	return main.player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
## Ask for a look around once the walls of the new spot stand.
func soon() -> void: _soon = 0.25; _in = 0.0
func _on_foot() -> bool:
	var p: Player = main.player; return main.state == main.PLAY and p.vehicle == null and p.air == null and main.life.room == null and not main.fly.on and not main.race.active() and p.is_physics_processing() and World.P != null
func _physics_process(dt: float) -> void:
	if not _on_foot(): _in = 0.0; return
	var p: Player = main.player
	if _soon > 0:
		_soon -= dt; if _soon <= 0 and not _at_door(p.global_position) and (inside(World.P, p.global_position) and _low(p) or not room_at(p.global_position)): let_out(false)
		return
	_tick -= dt; if _tick > 0: return
	_tick = 0.5; var g := p.global_position; if _last.distance_to(g) > 0.9 and not _in > 0: _last = g
	if _low(p) and inside(World.P, g) and not _at_door(g): _in += 0.5
	else: _in = 0.0; _last = g
	if _in >= 2.0: let_out(true)
## Before a door you are where you should be, even where the map draws the next house over the door step.
func _at_door(g: Vector3) -> bool:
	for f in main.life.facilities() + main.life.homes(): if Vector2(f.p[0] - g.x, f.p[2] - g.z).length() < 2.6: return true
	for s in World.spots: if s[1].distance_to(g) < 2.6: return true
	for s in get_tree().get_nodes_in_group("interactable"): if s is Node3D and s.global_position.distance_to(g) < 2.6: return true
	return false
func _low(p: Player) -> bool: return p.global_position.y < World.ground(p.global_position) + 1.0
## Moves the player out to the closest street spot with room.
func let_out(tell: bool) -> void:
	var p: Player = main.player; var g := p.global_position; var P := World.P; _in = 0.0; var s := street(P, g); var best: Vector3 = s[0]
	var b := P.nearest(best, 8, 3)
	if not room_at(best) and b[0] >= 0:
		for i in 60:
			var a := P.along(b[0], clampf(b[1] + (i / 6 + 1) / 2 * (1 if i / 6 % 2 else -1) * 1.8, 0.5, maxf(0.5, P.elen[b[0]] - 0.5))); var q: Vector3 = a[0] + a[1].cross(Vector3.UP).normalized() * [0.6, -0.6, 0.35, -0.35, 0.0, 0.85][i % 6] * maxf(0.0, P.ewidth(b[0]) / 2 - 0.5); q.y = P.height(q.x, q.z) + 0.25
			if not inside(P, q) and room_at(q): best = q; break
	p.teleport(best, p.heading); main.traffic.fresh = 1.5
	if tell: GameState.toast.emit("Back on the street", "You were stuck inside a building.")
