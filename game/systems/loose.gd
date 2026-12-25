class_name Loose extends Node3D
## Things on the street that move when something hits them: chairs, crates, bins, tyres, sacks and parked scooters.
## They stand as cheap instanced props until a kick, a falling body or a vehicle turns one into a real rigid body.
const MASS := {"chair": 3.0, "crate": 5.0, "wood_crate": 14.0, "box_a": 9.0, "box_b": 11.0, "tyre": 9.0, "cement": 32.0, "trash": 6.0, "scooter": 95.0}
const OF := {"chair": "plastic", "crate": "plastic", "wood_crate": "wood", "box_a": "wood", "box_b": "wood", "tyre": "rubber", "cement": "concrete", "trash": "plastic", "scooter": "metal"}
const MOST := 26
var _live: Array[RigidBody3D] = []
var main: Node
static var stats := {}
func _init(m: Node) -> void: main = m; name = "loose"
func clear() -> void:
	for b in _live: if is_instance_valid(b): b.queue_free()
	_live.clear()
## Everything loose within r of p gets pushed with v. Returns how many things moved.
func hit(p: Vector3, r: float, v: Vector3, most := 3, heavy := true) -> int:
	var got := 0; var W: World = main.world; var k0 := World.P.chunk_of(p)
	for b in _live: if is_instance_valid(b) and b.global_position.distance_to(p) < r + 0.5: b.apply_impulse(v * b.mass * 0.6 + Vector3.UP * b.mass, Vector3(0, 0.2, 0)); got += 1
	for z in 9:
		var n: Node3D = W.chunks.get(k0 + Vector2i(z % 3 - 1, z / 3 - 1)); if n == null: continue
		var q := p - n.position; if absf(q.x) > World.P.CH / 2 + r or absf(q.z) > World.P.CH / 2 + r: continue
		for m in n.get_children():
			if not m is MultiMeshInstance3D or not m.has_meta("tree") or not MASS.has(m.get_meta("tree")): continue
			var kind: String = m.get_meta("tree"); if kind == "scooter" and not heavy: continue
			var at: PackedVector3Array = m.get_meta("at")
			for i in at.size():
				if got >= most: return got
				if absf(at[i].x - q.x) > r or absf(at[i].z - q.z) > r or absf(at[i].y - q.y) > 1.6: continue
				_free(n, m, kind, i, at, v); got += 1
	return got
## A plastic chair within reach, taken off the street: true when there was one.
func chair(p: Vector3, r := 1.3, take := true) -> bool:
	for b in _live:
		if not is_instance_valid(b) or b.get_meta("kind", "") != "chair" or b.global_position.distance_to(p) > r + 0.4: continue
		if take: _live.erase(b); b.queue_free()
		return true
	var W: World = main.world; var n: Node3D = W.chunks.get(World.P.chunk_of(p)); if n == null: return false
	var q := p - n.position; for m in n.get_children():
		if not m is MultiMeshInstance3D or not m.has_meta("tree") or m.get_meta("tree") != "chair": continue
		var at: PackedVector3Array = m.get_meta("at"); for i in at.size():
			if absf(at[i].x - q.x) > r or absf(at[i].z - q.z) > r or absf(at[i].y - q.y) > 1.6: continue
			if take: var xf: Transform3D = m.get_meta("xf")[i]; m.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), xf.origin - Vector3.UP * 60)); at[i] = Vector3(0, -900, 0); m.set_meta("at", at)
			return true
	return false
func _free(n: Node3D, m: MultiMeshInstance3D, kind: String, i: int, at: PackedVector3Array, v: Vector3) -> void:
	var xf: Transform3D = m.get_meta("xf")[i]; var tint: Color = m.get_meta("tints")[i]; m.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), xf.origin - Vector3.UP * 60)); at[i] = Vector3(0, -900, 0); m.set_meta("at", at)
	var body: StaticBody3D = n.get_meta("body"); for c in body.get_children(): if c.shape is BoxShape3D and Vector2(c.position.x - xf.origin.x, c.position.z - xf.origin.z).length() < 0.12 and c.position.y < xf.origin.y + 1.5: c.set_deferred("disabled", true)
	var b := RigidBody3D.new(); b.mass = MASS[kind]; b.collision_layer = 16; b.collision_mask = 1 | 16 | 8 | 2; b.continuous_cd = true; b.physics_material_override = Wreck.matter(OF[kind]); b.angular_damp = 0.6; var mesh := m.multimesh.mesh; var box := mesh.get_aabb(); var sh := BoxShape3D.new(); sh.size = (box.size * 0.94).max(Vector3.ONE * 0.08); var c := CollisionShape3D.new(); c.shape = sh; c.position = box.get_center(); b.add_child(c)
	var mi := MultiMeshInstance3D.new(); var one := MultiMesh.new(); one.transform_format = MultiMesh.TRANSFORM_3D; one.use_colors = true; one.mesh = mesh; one.instance_count = 1; one.set_instance_color(0, tint); mi.multimesh = one; b.add_child(mi)      # keeps the paint colour
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = box.get_center() * Vector3(1, 0.8, 1); add_child(b); b.global_transform = Transform3D(xf.basis.orthonormalized(), n.position + xf.origin + Vector3.UP * 0.06); b.reset_physics_interpolation()
	var k := clampf(22.0 / b.mass, 0.12, 1.0); b.linear_velocity = v * lerpf(0.45, 1.0, k) + Vector3.UP * (0.6 + v.length() * 0.22 * k); var ax := Vector3.UP.cross(v).normalized() if v.length() > 0.1 else Vector3.RIGHT; b.angular_velocity = ax * minf(v.length() * 1.3, 11.0) * k + Vector3(0, randf_range(-2, 2), 0)
	b.set_meta("kind", kind); _live.append(b); stats[kind] = stats.get(kind, 0) + 1; Sfx.at("hit", b.global_position, -6, 1.4 if b.mass < 10 else 0.8)
	while _live.size() > MOST:
		var x = _live.pop_front(); if is_instance_valid(x): x.queue_free()
func _physics_process(_dt: float) -> void:
	for b in _live.duplicate():
		if not is_instance_valid(b): _live.erase(b); continue
		if b.global_position.y < World.ground(b.global_position) - 3.0 or b.global_position.distance_to(main.player.global_position) > 160: _live.erase(b); b.queue_free()
