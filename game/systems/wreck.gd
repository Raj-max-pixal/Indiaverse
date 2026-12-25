class_name Wreck extends Node3D
## Controlled destruction. A crash has an energy; each kind of street object takes a certain amount before it bends or breaks.
## Nothing here is simulated until something is hit, and there is a fixed limit on moving pieces. What broke stays broken until the repair people came.
const KINDS := {
	"lamp": {"m": 110.0, "bend": 2.0e3, "break": 1.3e4, "r": 0.45, "h": 6.4, "mat": "metal"},
	"pole": {"m": 750.0, "bend": 4.5e4, "break": 4.0e5, "r": 0.55, "h": 8.2, "mat": "concrete"},
	"palm": {"m": 900.0, "bend": 1e12, "break": 1e12, "r": 0.8, "h": 8.6, "mat": "wood"}, "neem": {"m": 1500.0, "bend": 1e12, "break": 1e12, "r": 0.8, "h": 6.0, "mat": "wood"},
	"rain": {"m": 2500.0, "bend": 1e12, "break": 1e12, "r": 0.9, "h": 7.0, "mat": "wood"}, "oak": {"m": 1500.0, "bend": 1e12, "break": 1e12, "r": 0.9, "h": 6.0, "mat": "wood"}, "jack": {"m": 1200.0, "bend": 1e12, "break": 1e12, "r": 0.8, "h": 6.0, "mat": "wood"}}
## How things of a material bounce and rub.
const MATTER := {"glass": [0.1, 0.35], "metal": [0.18, 0.4], "wood": [0.3, 0.6], "concrete": [0.05, 0.75], "rubber": [0.6, 0.9], "plastic": [0.4, 0.35]}
const MOST := 14
const REPAIR := 2             # days until somebody has put it right
static var current: Wreck = null
static var stats := {}
var main: Node
var _live: Array[RigidBody3D] = []
var _cracks: Array[MeshInstance3D] = []
var _shake: Array = []        # [multimesh node, index, transform, time, strength]
static func matter(k: String) -> PhysicsMaterial:
	var p := PhysicsMaterial.new(); p.bounce = MATTER[k][0]; p.friction = MATTER[k][1]; return p
func _init(m: Node) -> void: main = m; name = "wreck"; current = self
func clear() -> void:
	for b in _live + _cracks: if is_instance_valid(b): b.queue_free()
	_live.clear(); _cracks.clear(); _shake.clear()
func _book() -> Array:
	if not GameState.more.has("broken"): GameState.more["broken"] = {}
	var B: Dictionary = GameState.more.broken; if not B.has(World.P.id): B[World.P.id] = []
	return B[World.P.id]
## The street object at world point p that a vehicle touched: [chunk, instances, index, kind], or [].
func find(p: Vector3) -> Array:
	var k0 := World.P.chunk_of(p); var best := []; var bd := INF
	for z in 9:
		var n: Node3D = main.world.chunks.get(k0 + Vector2i(z % 3 - 1, z / 3 - 1)); if n == null: continue
		var q := p - n.position; if absf(q.x) > World.P.CH / 2 + 2 or absf(q.z) > World.P.CH / 2 + 2: continue
		for m in n.get_children():
			if not m is MultiMeshInstance3D or not KINDS.has(m.get_meta("tree", "")) or not m.has_meta("at"): continue
			var K: Dictionary = KINDS[m.get_meta("tree")]; var at: PackedVector3Array = m.get_meta("at")
			for i in at.size(): var d := Vector2(at[i].x - q.x, at[i].z - q.z).length(); if d < K.r and d < bd and absf(at[i].y - q.y) < 4.0: bd = d; best = [n, m, i, m.get_meta("tree")]
	return best
## A vehicle of mass m hit something fixed at p with closing speed v along dir. Returns the share of the energy that was used up, 1 = it held.
func strike(p: Vector3, dir: Vector3, v: float, m: float) -> float:
	var E := 0.5 * m * v * v; var f := find(p); if f.is_empty(): _wall(p, dir, v, m); return 1.0
	var K: Dictionary = KINDS[f[3]]; stats[f[3]] = stats.get(f[3], 0) + 1
	if f[3] in ["lamp", "pole"]:
		if E > K.break: _fell(f, K, dir, v); return clampf(K.break / E, 0.05, 1.0)
		if E > K.bend: _lean(f, dir, lerpf(0.05, 0.42, (E - K.bend) / (K.break - K.bend))); Sfx.at("hit", p, 0, 0.7); main.arms.puff(p + Vector3.UP, Color(1, 0.8, 0.4), 0.5)
		return 1.0
	if v > 2.5: _rattle(f, clampf(sqrt(E / 1.2e5), 0.15, 1.4), dir)
	return 1.0
func _off(f: Array) -> void:      # the standing one goes, with what stops you and the light it gave
	var n: Node3D = f[0]; var m: MultiMeshInstance3D = f[1]; var xf: Transform3D = m.get_meta("xf")[f[2]]; var at: PackedVector3Array = m.get_meta("at")
	m.multimesh.set_instance_transform(f[2], Transform3D(Basis().scaled(Vector3.ONE * 0.001), xf.origin - Vector3.UP * 60)); at[f[2]] = Vector3(0, -900, 0); m.set_meta("at", at)
	_solid(n, xf.origin, false); _dark(n, xf.origin)
func _solid(n: Node3D, o: Vector3, _on: bool) -> void: for c in n.get_meta("body").get_children(): if c.shape is BoxShape3D and Vector2(c.position.x - o.x, c.position.z - o.z).length() < 0.12: c.set_deferred("disabled", true)
func _dark(n: Node3D, o: Vector3) -> void: n.set_meta("lights", (n.get_meta("lights") as Array).filter(func(l): return Vector2(l.x - n.position.x - o.x, l.z - n.position.z - o.z).length() > 2.6))
func _fell(f: Array, K: Dictionary, dir: Vector3, v: float) -> void:
	var n: Node3D = f[0]; var m: MultiMeshInstance3D = f[1]; var xf: Transform3D = m.get_meta("xf")[f[2]]; var tint: Color = m.get_meta("tints")[f[2]]; _off(f); _book().append([f[3], snappedf(xf.origin.x + n.position.x, 0.01), snappedf(xf.origin.z + n.position.z, 0.01), GameState.day, 0.0, 0.0])
	var b := _body(m.multimesh.mesh, tint, K.m, K.mat); var s := BoxShape3D.new(); s.size = Vector3(0.2, K.h, 0.2); var c := CollisionShape3D.new(); c.shape = s; c.position.y = K.h / 2; b.add_child(c)
	if f[3] == "lamp": var a := BoxShape3D.new(); a.size = Vector3(0.24, 0.12, 1.9); var ac := CollisionShape3D.new(); ac.shape = a; ac.position = Vector3(0, 6.42, 0.95); b.add_child(ac)
	b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, K.h * 0.45, 0); add_child(b); b.global_transform = Transform3D(xf.basis.orthonormalized(), n.position + xf.origin + Vector3.UP * 0.25)
	# struck low: the foot is carried along, the top stays behind and comes down over the way it was hit
	var u := minf(v, 16.0); b.linear_velocity = dir * u * 0.35 + Vector3.UP * minf(u * 0.12, 1.6); b.angular_velocity = Vector3.UP.cross(dir).normalized() * (0.9 + u * 0.05); b.reset_physics_interpolation(); _keep(b)
	b.collision_mask = 1; get_tree().create_timer(0.9, false).timeout.connect(func(): if is_instance_valid(b): b.collision_mask = 1 | 16)      # clear of what it stood against
	Sfx.at("hit", b.global_position, 3, 0.5); for i in 5: main.arms.puff(b.global_position + Vector3(randf_range(-0.4, 0.4), 0.5 + i * 0.25, randf_range(-0.4, 0.4)), Color(1, 0.75, 0.3) if K.mat == "metal" else Color(0.7, 0.68, 0.64), 0.5)
	stats["fell"] = stats.get("fell", 0) + 1
func _lean(f: Array, dir: Vector3, a: float) -> void:
	var m: MultiMeshInstance3D = f[1]; var n: Node3D = f[0]; var xf: Transform3D = m.get_meta("xf")[f[2]]; var ax := Vector3.UP.cross(dir).normalized(); if ax.length() < 0.5: return
	var t := Transform3D(Basis(ax, a) * xf.basis, xf.origin); m.multimesh.set_instance_transform(f[2], t); var L: Array = m.get_meta("xf"); L[f[2]] = t; if a > 0.2: _dark(n, xf.origin)
	_book().append([f[3], snappedf(xf.origin.x + n.position.x, 0.01), snappedf(xf.origin.z + n.position.z, 0.01), GameState.day, a, atan2(dir.x, dir.z)]); stats["bent"] = stats.get("bent", 0) + 1
func _rattle(f: Array, k: float, dir: Vector3) -> void:
	for q in _shake: if q[0] == f[1] and q[1] == f[2]: q[3] = 0.0; q[4] = maxf(q[4], k); return
	var xf: Transform3D = f[1].get_meta("xf")[f[2]]; _shake.append([f[1], f[2], xf, 0.0, k, dir]); var top: Vector3 = f[0].position + xf.origin; var h: float = KINDS[f[3]].h * xf.basis.y.length(); Sfx.at("hit", top, -2, 0.55); _leaves(top + Vector3.UP * h * 0.8, k, f[3] == "palm")
	if f[3] == "palm" and k > 0.3:
		for i in 1 + int(k * 2.5):
			var b := _body(null, Color.WHITE, 1.5, "wood"); var s := SphereShape3D.new(); s.radius = 0.13; var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.13; sm.height = 0.3; sm.radial_segments = 10; sm.rings = 6; mi.mesh = sm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.36, 0.42, 0.14) if i % 2 else Color(0.40, 0.28, 0.14); mi.material_override = mt; b.add_child(mi)
			add_child(b); var a := randf() * TAU; b.global_position = top + Vector3(cos(a) * 0.7, h * 0.93 - 0.3 * i, sin(a) * 0.7); b.linear_velocity = dir * randf_range(0.2, 1.4) + Vector3(cos(a), 0, sin(a)) * 0.8; b.angular_velocity = Vector3(randf(), randf(), randf()) * 4; b.reset_physics_interpolation(); _keep(b); stats["coconut"] = stats.get("coconut", 0) + 1
func _leaves(p: Vector3, k: float, palm: bool) -> void:
	var g := CPUParticles3D.new(); g.one_shot = true; g.amount = int(10 + 26 * k); g.lifetime = 4.5; g.explosiveness = 0.75; g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; g.emission_sphere_radius = 2.0; g.direction = Vector3.DOWN; g.spread = 60; g.initial_velocity_min = 0.3; g.initial_velocity_max = 1.6; g.gravity = Vector3(0, -1.6, 0); g.angular_velocity_min = -200; g.angular_velocity_max = 200
	var q := QuadMesh.new(); q.size = Vector2(0.10, 0.5) if palm else Vector2(0.10, 0.16); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.32, 0.42, 0.12); m.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material = m; g.mesh = q; add_child(g); g.global_position = p; g.emitting = true; get_tree().create_timer(5.5, false).timeout.connect(g.queue_free)
## A wall holds. It gets a crack as big as the blow, dust and a few bits of plaster.
func _wall(p: Vector3, dir: Vector3, v: float, m: float) -> void:
	if v < 4.0: return
	stats["wall"] = stats.get("wall", 0) + 1; var sp := get_world_3d().direct_space_state; var o := p - dir * 0.6; o.y = World.ground(p) + 0.9; var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 3.0, 16)); for i in 4: main.arms.puff(p + Vector3(randf_range(-0.5, 0.5), 0.3 + i * 0.3, randf_range(-0.5, 0.5)) - dir * 0.2, Color(0.75, 0.72, 0.66), 0.8)
	if r.is_empty() or absf(r.normal.y) > 0.4: return
	var w := clampf(0.5 + v * 0.11 * pow(m / 1200.0, 0.33), 0.8, 3.6); mark(r.position + r.normal * 0.025, r.normal, w, randi()); _book().append(["crack", snappedf(r.position.x, 0.01), snappedf(r.position.z, 0.01), GameState.day, snappedf(w, 0.1), snappedf(atan2(r.normal.x, r.normal.z), 0.01), snappedf(r.position.y, 0.01)])
	for i in mini(5, int(v / 3.5)):
		var b := _body(null, Color.WHITE, 2.0, "concrete"); var s := BoxShape3D.new(); s.size = Vector3(0.12, 0.08, 0.16) * randf_range(0.7, 1.6); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s.size; mi.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.72, 0.62, 0.52); mi.material_override = mt; b.add_child(mi); add_child(b); b.global_position = r.position + r.normal * 0.2 + Vector3.UP * (0.2 + 0.2 * i); b.linear_velocity = r.normal * randf_range(1, 3) + Vector3(randf_range(-1, 1), randf_range(0.5, 2), randf_range(-1, 1)); b.reset_physics_interpolation(); _keep(b)
static var _tex := []
static func _crack(i: int) -> Texture2D:
	if _tex.is_empty():
		for k in 3:
			var im := Image.create(128, 128, false, Image.FORMAT_RGBA8); var r := RandomNumberGenerator.new(); r.seed = 40 + k; im.fill(Color(0.1, 0.09, 0.08, 0))
			for arm in 11:
				var p := Vector2(64, 64); var a := arm * TAU / 11 + r.randf_range(-0.25, 0.25); var L := r.randi_range(26, 60)
				for s in L:
					a += r.randf_range(-0.35, 0.35); p += Vector2(cos(a), sin(a)); var t := 1.0 - float(s) / L; var w := 1 if t < 0.55 else 2
					for x in w: for y in w: var q := Vector2i(p) + Vector2i(x, y); if q.x >= 0 and q.y >= 0 and q.x < 128 and q.y < 128: im.set_pixelv(q, Color(0.09, 0.08, 0.07, 0.35 + 0.6 * t))
			for x in range(44, 84): for y in range(44, 84): var d := Vector2(x - 64, y - 64).length() + r.randf() * 7; if d < 13: im.set_pixel(x, y, Color(0.42, 0.33, 0.27, 0.95))
			im.generate_mipmaps(); _tex.append(ImageTexture.create_from_image(im))
	return _tex[i % 3]
func mark(p: Vector3, nn: Vector3, w: float, k: int) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(w, w); m.mesh = q; var s := StandardMaterial3D.new(); s.albedo_texture = _crack(absi(k)); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.roughness = 1.0; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 70; add_child(m)
	m.global_transform = Transform3D(Basis.looking_at(-nn, Vector3.UP), p); _cracks.append(m); while _cracks.size() > 40: var o = _cracks.pop_front(); if is_instance_valid(o): o.queue_free()
func _body(mesh: Mesh, tint: Color, mass: float, mat: String) -> RigidBody3D:
	var b := RigidBody3D.new(); b.mass = mass; b.collision_layer = 0; b.collision_mask = 1 | 16; b.continuous_cd = true; b.angular_damp = 0.4; b.physics_material_override = matter(mat)
	if mesh: var mi := MultiMeshInstance3D.new(); var one := MultiMesh.new(); one.transform_format = MultiMesh.TRANSFORM_3D; one.use_colors = true; one.mesh = mesh; one.instance_count = 1; one.set_instance_color(0, tint); mi.multimesh = one; b.add_child(mi)
	return b
func _keep(b: RigidBody3D) -> void:
	_live.append(b); while _live.size() > MOST: var x = _live.pop_front(); if is_instance_valid(x): x.queue_free()
## A part of the city has just been built again: what was broken there still is.
func apply(n: Node3D) -> void:
	if not World.P or not GameState.more.has("broken"): return
	var L: Array = _book(); if L.is_empty(): return
	for i in range(L.size() - 1, -1, -1): if GameState.day - int(L[i][3]) >= (REPAIR if L[i][0] != "crack" else 6): L.remove_at(i)
	while L.size() > 60: L.pop_front()
	var h := World.P.CH / 2
	for q in L:
		var p := Vector3(q[1], 0, q[2]); var o := p - n.position; if absf(o.x) > h or absf(o.z) > h: continue
		if q[0] == "crack":
			if q.size() > 6 and not _cracks.any(func(c): return is_instance_valid(c) and Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() < 0.1): var nn := Vector3(sin(q[5]), 0, cos(q[5])); mark(Vector3(p.x, q[6], p.z) + nn * 0.025, nn, q[4], int(absf(p.x) * 10))
		if q[0] != "crack":
			for m in n.get_children():
				if not m is MultiMeshInstance3D or m.get_meta("tree", "") != q[0] or not m.has_meta("at"): continue
				var at: PackedVector3Array = m.get_meta("at")
				for i in at.size():
					if Vector2(at[i].x - o.x, at[i].z - o.z).length() >= 0.3: continue
					if q[4] <= 0.0: _off([n, m, i, q[0]])
					else: var xf: Transform3D = m.get_meta("xf")[i]; m.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP.cross(Vector3(sin(q[5]), 0, cos(q[5]))).normalized(), q[4]) * xf.basis, xf.origin))
					break
func _physics_process(dt: float) -> void:
	for i in range(_shake.size() - 1, -1, -1):
		var q: Array = _shake[i]; q[3] += dt; if not is_instance_valid(q[0]): _shake.remove_at(i); continue
		var xf: Transform3D = q[2]; if q[3] > 2.2: q[0].multimesh.set_instance_transform(q[1], xf); _shake.remove_at(i); continue
		var a: float = sin(q[3] * 11.0) * exp(-q[3] * 1.9) * 0.055 * q[4]; q[0].multimesh.set_instance_transform(q[1], Transform3D(Basis(Vector3.UP.cross(q[5]).normalized(), a) * xf.basis, xf.origin))
	if Engine.get_physics_frames() % 30: return
	for b in _live.duplicate():
		if not is_instance_valid(b): _live.erase(b)
		elif b.global_position.distance_to(main.player.global_position) > 140 or b.global_position.y < World.ground(b.global_position) - 4: _live.erase(b); b.queue_free()
