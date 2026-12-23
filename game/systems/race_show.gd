class_name RaceShow extends Node3D
## Everything round a race that is not the race: kerbs, grid, garlands over the street, crowd, lamps, cameras and confetti.
var race: Race
var shot := Camera3D.new()           # opening flight and finish orbit
var people: Array[CharacterRig] = []
var _lamps: Array[MeshInstance3D] = []
var _t := 0.0
var _bang: CPUParticles3D
static func make(r: Race) -> RaceShow: var s := RaceShow.new(); s.race = r; return s

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(shot); shot.fov = 52; shot.far = 4000; shot.near = 0.1; var c := race.c; var n := race.n(); var b := MeshBuilder.new(); var flags := MeshBuilder.new()
	# red and white kerbs on every bend
	for x in n - (0 if c.loop else 1):
		var k := 0.0; for y in range(-2, 3): k = maxf(k, absf(c.curve[race.idx(x + y)]))
		if k < 0.028 or c.bridge[x]: continue
		var s0: Vector3 = Vector3.UP.cross(c.dir[x]).normalized(); var x1 := race.idx(x + 1); var s1: Vector3 = Vector3.UP.cross(c.dir[x1]).normalized()
		for sd in [1.0, -1.0]:
			for h in 2:
				var f0 := h * 0.5; var f1 := f0 + 0.5; var A: Vector3 = c.pts[x].lerp(c.pts[x1], f0); var B: Vector3 = c.pts[x].lerp(c.pts[x1], f1); var u0: Vector3 = s0.lerp(s1, f0) * sd; var u1: Vector3 = s0.lerp(s1, f1) * sd; var w0: float = c.w[x] / 2; var w1: float = lerpf(c.w[x], c.w[x1], f1) / 2
				var q := [A + u0 * (w0 - 0.45), A + u0 * (w0 + 0.10), B + u1 * (w1 + 0.10), B + u1 * (w1 - 0.45)]; for i in 4: q[i].y = World.P.height(q[i].x, q[i].z) + (0.055 if i in [0, 3] else 0.11)
				var col := Color(0.72, 0.05, 0.04) if (x * 2 + h) % 4 < 2 else Color(0.88, 0.88, 0.84)
				if sd > 0: b.quad("paint", q[0], q[3], q[2], q[1], col)
				else: b.quad("paint", q[0], q[1], q[2], q[3], col)
	# grid boxes and a chequered line
	for i in 6:
		var sl := race.slot(i); var x := race.idx(sl[0]); var d: Vector3 = c.dir[x]; var s := Vector3.UP.cross(d).normalized(); var o := race.at(sl[0] + 0.55, sl[1]) + Vector3.UP * 0.02
		_strip(b, o - s * 0.95 - d * 0.1, o + s * 0.95 - d * 0.1, d * 0.12); for e in [-0.95, 0.83]: _strip(b, o + s * e - d * 1.1, o + s * (e + 0.12) - d * 1.1, d * 1.0)
	for q in ([c.start] if c.loop else [c.start, c.finish]):
		var x := race.idx(q); var d: Vector3 = c.dir[x]; var s := Vector3.UP.cross(d).normalized(); var w: float = c.w[x]; var m := int(w / 0.5)
		for i in m: for r in 2: if (i + r) % 2 == 0: _strip(b, race.at(q, -w / 2 + i * 0.5) + d * r * 0.5, race.at(q, -w / 2 + i * 0.5 + 0.5) + d * r * 0.5, d * 0.5)
	# garlands and pennants from house to house
	var every := 14; for x in range(6, n - 4, every):
		if c.bridge[x]: continue
		var d: Vector3 = c.dir[x]; var s := Vector3.UP.cross(d).normalized(); var w: float = c.w[x] / 2 + 1.6; var a: Vector3 = race.at(x) + s * w; var e: Vector3 = race.at(x) - s * w; a.y += 6.4; e.y += 6.4; var m := int(w * 2 / 0.42); var mari := (x / every) % 2 == 0
		for y in m:
			var u := (y + 0.5) / m; var p := a.lerp(e, u) - Vector3.UP * (4 * u * (1 - u) * 0.9)
			if mari: flags.box("cloth", p, Vector3(0.10, 0.30 + 0.14 * (y % 2), 0.10), [Color(0.95, 0.42, 0.02), Color(0.98, 0.72, 0.05)][y % 2])
			else: var cc: Color = [Color(0.85, 0.10, 0.10), Color(0.95, 0.75, 0.08), Color(0.08, 0.45, 0.22), Color(0.10, 0.25, 0.65), Color(0.92, 0.92, 0.88)][y % 5]; flags.quad("cloth", p + s * 0.17, p - s * 0.17, p - Vector3.UP * 0.42, p - Vector3.UP * 0.42, cc); flags.quad("cloth", p - s * 0.17, p + s * 0.17, p - Vector3.UP * 0.42, p - Vector3.UP * 0.42, cc)
		flags.box("wire", a.lerp(e, 0.5) - Vector3.UP * 0.82, Vector3(0.02, 0.02, 0.02), Color.BLACK)
	for q in [b, flags]: if not q.surfs.is_empty(): var mi := MeshInstance3D.new(); mi.mesh = q.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q == flags else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	_crowd(); _lights()
func _strip(b: MeshBuilder, p0: Vector3, p1: Vector3, d: Vector3) -> void:
	var q := [p0, p1, p1 + d, p0 + d]; for i in 4: q[i].y = World.P.height(q[i].x, q[i].z) + 0.075
	b.quad("runpaint", q[0], q[3], q[2], q[1], Color.WHITE); b.quad("runpaint", q[0], q[1], q[2], q[3], Color.WHITE)
func _crowd() -> void:
	var c := race.c; var g := RandomNumberGenerator.new(); g.seed = 11; var m := clampi(int(Settings.v.npcs * 0.9), 8, 34); var acts := ["clap", "wave", "film", "clap", "shout", "wave", "dance", "selfie"]; var looks: Array = Npc.LOOKS.keys()
	var b := MeshBuilder.new()
	for sd in [1.0, -1.0]:
		for i in range(-7, 5):
			var s0 := float(c.start) + i * 0.7; var x := race.idx(s0); var o: float = (c.w[x] / 2 + 0.75) * sd; var p := race.at(s0, o); var d: Vector3 = c.dir[x]; var s := Vector3.UP.cross(d).normalized(); p.y = World.P.height(p.x, p.z) + 0.05
			var col := Color(0.90, 0.40, 0.03) if i % 2 == 0 else Color(0.92, 0.92, 0.88); b.xf = Transform3D(Basis(s, Vector3.UP, -d) if false else Basis(Vector3.UP, atan2(d.x, d.z)), p); b.box("paint", Vector3(0, 0.95, 0), Vector3(0.05, 0.10, 2.0), col); b.box("paint", Vector3(0, 0.55, 0), Vector3(0.05, 0.10, 2.0), col); for z in [-0.9, 0.9]: b.box("metal", Vector3(0, 0.5, z), Vector3(0.05, 1.0, 0.05), Color(0.5, 0.5, 0.5))
	b.xf = Transform3D(); var mi := MeshInstance3D.new(); mi.mesh = b.commit(); add_child(mi)
	for i in m:
		var sd := 1.0 if i % 2 == 0 else -1.0; var s0: float = c.start + g.randf_range(-5.0, 3.2); var x := race.idx(s0); var p := race.at(s0, (c.w[x] / 2 + 1.35 + 0.7 * float(i % 3)) * sd); p.y = World.P.height(p.x, p.z) + 0.12; var k: String = looks[g.randi() % looks.size()]; var t := {"skin": Npc.SKINS[g.randi() % 4]}; for q in Npc.LOOKS[k]: t[q] = Npc.LOOKS[k][q][g.randi() % Npc.LOOKS[k][q].size()]
		var r := CharacterRig.make(k, t); add_child(r); r.position = p; var d: Vector3 = Vector3.UP.cross(c.dir[x]).normalized() * -sd; r.rotation.y = atan2(d.x, d.z) + g.randf_range(-0.5, 0.5); r.act = acts[g.randi() % acts.size()]; if r.act == "selfie" or r.act == "film": r.hold("phone")
		r._t = g.randf() * 9; people.append(r)
func _lights() -> void:
	var x := race.idx(race.c.start); var d: Vector3 = race.c.dir[x]; var s := Vector3.UP.cross(d).normalized(); var o := race.at(race.c.start) - d * 0.35 + Vector3.UP * 3.75 * clampf((race.c.w[x] + 2.6) / 10.0, 0.75, 1.7)
	for i in 3: var m := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = 0.19; q.height = 0.38; m.mesh = q; var t := StandardMaterial3D.new(); t.albedo_color = Color(0.06, 0.02, 0.02); t.emission_enabled = true; t.emission = Color.BLACK; m.material_override = t; m.position = o + s * (i - 1) * 0.55; add_child(m); _lamps.append(m)
## -1 all dark, 0..2 red so far, 3 green.
func lamps(n: int) -> void:
	for i in 3: var t: StandardMaterial3D = _lamps[i].material_override; var c := Color(0.05, 1.0, 0.15) if n >= 3 else (Color(1, 0.04, 0.02) if i <= n else Color.BLACK); t.emission = c; t.emission_energy_multiplier = 4.0; t.albedo_color = c.lerp(Color(0.05, 0.03, 0.03), 0.6)
func confetti(p: Vector3) -> void:
	_bang = CPUParticles3D.new(); _bang.amount = 260; _bang.one_shot = true; _bang.explosiveness = 0.75; _bang.lifetime = 4.5; _bang.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _bang.emission_box_extents = Vector3(4, 0.4, 4); _bang.direction = Vector3.UP; _bang.spread = 70; _bang.initial_velocity_min = 2.5; _bang.initial_velocity_max = 8.0; _bang.gravity = Vector3(0, -3.2, 0); _bang.damping_min = 1.0; _bang.damping_max = 2.2; _bang.angular_velocity_min = -400; _bang.angular_velocity_max = 400
	var q := QuadMesh.new(); q.size = Vector2(0.10, 0.07); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; _bang.mesh = q; var g := Gradient.new(); g.colors = PackedColorArray([Color(0.95, 0.35, 0.05), Color(1, 0.8, 0.1), Color(0.1, 0.6, 0.3), Color(0.9, 0.1, 0.4), Color(0.95, 0.95, 0.95)]); g.offsets = PackedFloat32Array([0, 0.25, 0.5, 0.75, 1]); _bang.color_initial_ramp = g
	add_child(_bang); _bang.global_position = p + Vector3.UP * 3; _bang.emitting = true
## Opening flight: low over the road towards the front row, then up behind your seat. u runs 0..1.
func intro(u: float) -> void:
	shot.current = true; var c := race.c; var x := race.idx(c.start - 4); var d: Vector3 = c.dir[x]; var s := Vector3.UP.cross(d).normalized(); var o := race.at(c.start - 4); var e := smoothstep(0.0, 1.0, u); var a := o + d * lerpf(26, 6.5, minf(e * 1.7, 1.0)) + s * lerpf(-1.8, 1.6, e) + Vector3.UP * lerpf(4.8, 1.0, minf(e * 1.7, 1.0))
	if e > 0.58: var k := smoothstep(0.58, 1.0, e); a = (o + d * 6.5 + s * 1.1 + Vector3.UP).lerp(race.car.global_position - d * 6.0 + Vector3.UP * 3.0, k) + s * sin(k * PI) * minf(race.c.w[x] * 0.35, 3.0) + Vector3.UP * sin(k * PI) * 2.6
	shot.look_at_from_position(_clear(race.car.global_position, a), o.lerp(race.car.global_position + d * 2, e) + Vector3.UP * 0.8)
## Never inside a house: the camera stops short of the first wall between it and the vehicle.
func _clear(from: Vector3, to: Vector3) -> Vector3:
	var f := from + Vector3.UP * 1.4; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f, to, 17)); return to if r.is_empty() else f.lerp(r.position, maxf(0.0, 1.0 - 0.5 / maxf(f.distance_to(r.position), 0.6)))
func orbit(t: float) -> void: shot.current = true; var p := race.car.global_position; var a := race.car.rotation.y + 0.6 + t * 0.5; shot.look_at_from_position(_clear(p, p + Vector3(sin(a), 0, cos(a)) * 5.6 + Vector3.UP * (1.3 + 0.25 * t)), p + Vector3.UP * 0.8)
func _process(dt: float) -> void:
	_t += dt; var eye := get_viewport().get_camera_3d(); if not eye: return
	for r in people: if r.global_position.distance_squared_to(eye.global_position) < 4900: r.animate(dt)
