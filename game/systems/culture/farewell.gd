class_name Farewell extends Node3D
## Somebody of the street has died, at a great age. The family sits before the house and cries, neighbours stand with them.
## Who wants may stand there too, help to carry, and walk along to the burning ground or the burial ground. Nobody has to. The dead is covered with cloth and flowers and is never seen.
const NAMES := [["Thatha", "He was eighty-four. He fixed every radio in this street."], ["Paatti", "She was ninety-one. She knew the birthday of every child here."], ["The old teacher", "He was seventy-nine. Half of this town can read because of him."], ["Grandmother", "She was eighty-eight. Nobody ever left her door hungry."], ["The old postman", "He was eighty-two. He read the letters aloud for those who could not."]]
const COMFORT := [["I am sorry for your loss", "Thank you for coming, thambi. It is good not to stand alone."], ["Tell me about them", ""], ["Say nothing, only stay", "She holds your hand for a moment. That was the right thing."]]
var main: Node
var state := ""                   # "", "home", "walk", "rest", "end"
var way := PackedVector3Array()
var s := 0.0
var long := 0.0
var bury := false                 # burial ground, otherwise the burning ground
var who: Array = NAMES[0]
var joined := false               # you carry
var walked := 0.0
var mourned := false
var folk: Array = []              # [Person, ahead, sideways]
var _bier := Node3D.new()
var _camp: Node3D
var _ground: Node3D
var _end := Vector3.ZERO
var _t := 0.0
var _look := 25.0
var _snd := AudioStreamPlayer3D.new()
var _kin: Array = []
var _bub: Bubble
var _spots: Array = []
var _fire: CPUParticles3D
func _ready() -> void: _snd.unit_size = 5.0; _snd.max_distance = 70.0; _snd.volume_db = -7.0; add_child(_snd); _bier.hide(); add_child(_bier)
static func book() -> Dictionary: return GameState.more.get_or_add("farewell", {"day": -9, "n": 0})
func arrive() -> void: clear()
func clear() -> void:
	if joined and main.life.busy.size() > 0: main.life._stop_busy()
	state = ""; joined = false; mourned = false; walked = 0.0; _snd.stop(); _bier.hide(); for c in _bier.get_children(): c.queue_free()
	for q in folk: if is_instance_valid(q[0]): q[0].queue_free()
	for n in [_camp, _ground] + _spots: if is_instance_valid(n): n.queue_free()
	folk.clear(); _kin.clear(); _spots.clear(); _camp = null; _ground = null; _fire = null; _bub = null
## Level, free land beside p with room for r metres.
static func free_(p: Vector3, r: float) -> Vector3:
	var P := World.P; for i in 70:
		var a := i * 2.4; var q := World.clamp_pos(p + Vector3(cos(a), 0, sin(a)) * (r + 1.0 + i * 0.45)); q.y = P.height(q.x, q.z); if P.on_road(q, r * 0.8) or P.sea and q.y < 1.0 or Arrive.inside(P, q): continue
		var lo := q.y; var hi := q.y; var ok := true; for k in 8: var e := q + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * r; var y := P.height(e.x, e.z); lo = minf(lo, y); hi = maxf(hi, y); if Arrive.inside(P, e) or Sea.height(Vector3(e.x, y, e.z)) > y - 0.1: ok = false; break
		if not ok or hi - lo > r * 0.16: continue
		if P.head.get("civic", []).any(func(z): return Vector2(z[0] - q.x, z[2] - q.z).length() < r + Vector2(z[5], z[6]).length() + 1.5) or P.head.get("landmarks", []).any(func(l): return Vector2(l.p[0] - q.x, l.p[2] - q.z).length() < r + 30.0) or main_().fair.taken.any(func(z): return z[0].distance_to(q) < z[1] + r + 2.0) or main_().fair._busy_ground(q, r): continue
		var c := P.chunk_of(q); if P.has_chunk(c) and P.corners_near(c, Vector2(q.x, q.z), r) > 0: continue
		if main_().fair.sites.any(func(z): return z.position.distance_to(q) < z.r + r) or P.head.get("facilities", []).any(func(f): return Vector2(f.p[0] - q.x, f.p[2] - q.z).length() < r + 6.0): continue
		return q
	return Vector3.INF
static func main_() -> Node: return Life.current.main
## Finds a house, a way and a place at its end. False when this neighbourhood has none.
func start() -> bool:
	clear(); var P := World.P; var me: Vector3 = main.player.global_position; var home := Vector3.INF
	for i in 14:
		var a := randf() * TAU; var e := P.nearest(World.clamp_pos(me + Vector3(cos(a), 0, sin(a)) * randf_range(38.0, 75.0)), 8, 3); if e[0] < 0 or P.ebridge(e[0]): continue
		var r: Vector3 = P.along(e[0], e[1])[0]; home = free_(r, 4.2); if home == Vector3.INF or home.distance_to(r) > 22.0: home = Vector3.INF; continue
		for k in 8:
			var b := k * PI / 4.0 + a; var far := World.clamp_pos(r + Vector3(cos(b), 0, sin(b)) * 170.0); var w := P.route(r, far); if w.size() < 3: continue
			var n := 0.0; for j in range(1, w.size()): n += w[j].distance_to(w[j - 1])
			if n < 110.0 or n > 360.0: continue
			_end = free_(w[w.size() - 1], 5.0); if _end == Vector3.INF or _end.distance_to(w[w.size() - 1]) > 26.0: continue
			way = w; long = n; break
		if way.size() > 2: break
	if home == Vector3.INF or way.size() < 3: way = PackedVector3Array(); return false
	bury = GameState.day % 2 == 1; who = NAMES[(GameState.day + absi(hash(P.id))) % NAMES.size()]; book().day = GameState.day; _build(home); state = "home"; _t = 0.0; s = 0.0; _snd.stream = Sfx.stream("farewell"); _snd.global_position = home + Vector3.UP; _snd.play(); return true
func _build(home: Vector3) -> void:
	var to := way[0] - home; var yaw := atan2(to.x, to.z); _camp = Node3D.new(); add_child(_camp); _camp.global_position = home; _camp.rotation.y = yaw; var b := MeshBuilder.new(); var g := func(x: float, z: float) -> float: var p := _camp.global_transform * Vector3(x, 0, z); return World.P.height(p.x, p.z) - home.y
	for x in [-3.0, 3.0]: for z in [-2.2, 2.2]: b.box("wood", Vector3(x, 1.3 + g.call(x, z) / 2, z), Vector3(0.09, 2.7 + absf(g.call(x, z)), 0.09), Color(0.62, 0.52, 0.34), "fblr")
	for i in 6: for sd in [-1.0, 1.0]: var x := -3.3 + i * 1.1; var c := Color(0.94, 0.92, 0.86) if i % 2 else Color(0.36, 0.46, 0.56); b.quad("wire", Vector3(x, 2.5, sd * 2.5), Vector3(x + 1.1, 2.5, sd * 2.5), Vector3(x + 1.1, 3.15, 0), Vector3(x, 3.15, 0), c)
	for i in 7: var x := -3.1 + i * 0.62; if i in [0, 1, 5, 6]: var z := 1.5 if i % 2 else 0.6; b.box("gloss", Vector3(x, 0.43 + g.call(x, z), z), Vector3(0.42, 0.04, 0.40), Color(0.80, 0.80, 0.82), "fblrtd"); b.box("gloss", Vector3(x, 0.68 + g.call(x, z), z - 0.2), Vector3(0.42, 0.42, 0.03), Color(0.80, 0.80, 0.82), "fblrtd"); for k in [-0.17, 0.17]: b.box("gloss", Vector3(x + k, 0.2 + g.call(x, z), z), Vector3(0.04, 0.44, 0.34), Color(0.72, 0.72, 0.74), "fblr")
	for x in [-0.7, 0.7]: b.box("wood", Vector3(x, 0.30 + g.call(x, -0.5), -0.5), Vector3(0.10, 0.62, 0.62), Color(0.40, 0.25, 0.14), "fblrt")
	TempleKit.lamp(b, Vector3(-1.75, g.call(-1.75, -0.5), -0.5), 0.6); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 120; _camp.add_child(m); _bier_mesh(); _bier.global_position = _camp.global_transform * Vector3(0, 0.62 + g.call(0.0, -0.5), -0.5); _bier.rotation = Vector3(0, yaw + PI / 2, 0); _bier.show()
	# the family sits beside it, the others stand
	for q in [["woman_elder", 0.7, -1.35, 0.0, "wipe", 1.0, "mourner"], ["woman_sari", -0.5, -1.40, 0.2, "cower", 0.0, "daughter"], ["man_veshti", 1.75, -0.4, -PI / 2, "pray", 0.0, "son"], ["man_shirt", -2.4, 1.9, PI, "pray", 0.0, "nephew"], ["man_kurta", 2.3, 2.0, PI + 0.3, "fold", 0.0, "neighbour"], ["woman_salwar", 1.2, 1.9, PI, "wipe", 0.0, "neighbour 2"]]:
		var p := _camp.global_transform * Vector3(q[1], 0, q[2]); var n := Cast.person(self, main, q[0], Cast.ground(p), yaw + q[3], q[4], "farewell " + q[6], {"top": Color(0.90, 0.89, 0.86)} if q[0].begins_with("man") else {}); n.player = null; if q[5] > 0.0: n.sit = 1.0; n.drop = 0.80; n.rig.cross = 1.0
		folk.append([n, 0.0, 0.0]); _kin.append(n)
	_bub = Bubble.on(_kin[1], 1.7); _spot(_camp.global_transform * Vector3(0.2, 0, 1.3), "Stand with the family", mourn); _spot(_camp.global_transform * Vector3(-1.2, 0, 0.6), "Offer to help carry", offer)
func _spot(p: Vector3, l: String, f: Callable) -> void: var q := Fair.Spot.new(); q.label = l; q.f = f; add_child(q); q.global_position = Cast.ground(p); _spots.append(q)
## A bamboo bier along z: poles, a covered shape, white cloth, garlands.
func _bier_mesh() -> void:
	var b := MeshBuilder.new(); for x in [-0.32, 0.32]: b.box("wood", Vector3(x, 0, 0), Vector3(0.06, 0.06, 3.1), Color(0.66, 0.55, 0.32), "fblrtd")
	for i in 7: b.box("wood", Vector3(0, 0.02, -0.96 + i * 0.32), Vector3(0.70, 0.04, 0.05), Color(0.60, 0.49, 0.28), "fblrtd")
	var W := Color(0.96, 0.95, 0.92); var P := [[-0.95, 0.10, 0.12], [-0.82, 0.15, 0.24], [-0.55, 0.23, 0.22], [-0.1, 0.25, 0.23], [0.35, 0.20, 0.18], [0.75, 0.16, 0.15], [0.95, 0.12, 0.16]]; for i in P.size() - 1:
		for k in 8: var a0 := PI * k / 8; var a1 := PI * (k + 1) / 8; var f = P[i]; var e = P[i + 1]; b.quad("linen", Vector3(cos(a0) * f[1], 0.05 + sin(a0) * f[2], f[0]), Vector3(cos(a1) * f[1], 0.05 + sin(a1) * f[2], f[0]), Vector3(cos(a1) * e[1], 0.05 + sin(a1) * e[2], e[0]), Vector3(cos(a0) * e[1], 0.05 + sin(a0) * e[2], e[0]), W, W.darkened(0.06 * (k % 2)))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); _bier.add_child(m); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = TempleKit.flower_mesh(); var L := []; for z in [-0.55, -0.2, 0.15, 0.5]: for i in 15: var a := PI * i / 14.0; L.append([Vector3(cos(a) * 0.29, 0.06 + sin(a) * 0.27, z), Color(1.0, 0.55, 0.05) if int(z * 20) % 2 else Color(0.98, 0.95, 0.88)])
	for i in 60: L.append([Vector3(randf_range(-0.2, 0.2), 0.27 - randf() * 0.03, randf_range(-0.8, 0.8)), [Color(0.80, 0.08, 0.12), Color(1.0, 0.70, 0.08), Color(0.97, 0.94, 0.88)][i % 3]])
	mm.instance_count = L.size(); for i in L.size(): mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.034), L[i][0])); mm.set_instance_color(i, L[i][1])
	var q := MultiMeshInstance3D.new(); q.multimesh = mm; q.visibility_range_end = 50; _bier.add_child(q)

# --- with them ------------------------------------------------------------------------------------------------
func mourn() -> void:
	main.life._do("pray", 5.0, func():
		main.life.ask("The daughter of %s" % who[0].to_lower(), who[1], COMFORT.map(func(q): return [q[0], _said.bind(q[1])])), Vector3.INF, INF, "You stand with them")
func _said(a: String) -> void:
	if a == "": a = who[1] + " Yesterday evening there was still tea, and a joke."
	if not mourned: mourned = true; Deeds.add(1); GameState.count("mourn")
	main.life.ask("The daughter", a, [["Fold your hands", main.life.close]])
func offer() -> void: main.life.ask("The son", "One shoulder is missing. Would you walk with us? It is not far, to the %s." % ("burial ground" if bury else "burning ground"), [["I will carry with you", carry], ["I will walk behind", go], ["I cannot today", main.life.close]])
func carry() -> void:
	go(); if state != "walk": return
	joined = true; main.life._do("load", 9999.0, func(): joined = false, Vector3.INF, 0.0, "You carry with them        [F]  Let somebody take over"); _follow()
func go() -> void:
	if state != "home": return
	main.life.close(); state = "walk"; s = 2.0; walked = 0.0; for q in _spots: q.queue_free()
	_spots.clear(); _kin[0].queue_free(); folk.clear(); _bub = null; var P := [[_kin[2], 1.15, 0.36], [_kin[3], -1.15, 0.36], [_kin[4], -1.15, -0.36], [null, 1.15, -0.36], [_kin[1], -2.6, 0.3], [_kin[5], -3.2, -0.5]]
	P[3][0] = Cast.person(self, main, "man_lungi", _kin[2].global_position, 0.0, "", "farewell bearer"); for i in 4: P[i][0].act = "load"
	P.append([Cast.person(self, main, "man_veshti", _kin[2].global_position, 0.0, "drum", "farewell drummer"), 5.0, 0.7]); P.append([Cast.person(self, main, "man_shirt", _kin[2].global_position, 0.0, "", "farewell friend"), -4.0, 0.6]); for q in P: q[0].set_process(false); q[0].player = null; q[0].sit = 0.0; q[0].rig.sit = 0.0; q[0].rig.cross = 0.0; q[0].rig.position = Vector3.ZERO; folk.append(q)
	folk[4][0].act = "wipe"; folk[5][0].act = "wipe"
func _at(d: float, side: float) -> Array: var a := Fair.at_way(way, d); var x: Vector3 = a[1].cross(Vector3.UP); var p: Vector3 = a[0] + x * (side - 2.3); var y := World.surface(p, 2, 4); p.y = y if y != INF else World.ground(p); return [p, atan2(a[1].x, a[1].z)]
func _follow() -> void: var a := _at(s + 1.15, -0.36); var L: Dictionary = main.life.busy; L.at = a[0] + Vector3.UP * 0.02; L.yaw = a[1]; L["pace"] = 1.0; main.player.global_position = L.at; main.player.heading = a[1]
func _walk(dt: float) -> void:
	s += dt * 1.0; if joined: walked += dt
	for i in folk.size():
		var q: Array = folk[i]; if not is_instance_valid(q[0]): continue
		q[0].visible = not (i == 3 and joined); var a := _at(s + q[1], q[2]); q[0].global_position = q[0].global_position.move_toward(a[0], dt * 2.6) if q[0].global_position.distance_to(a[0]) < 40.0 else a[0]; q[0].rotation.y = lerp_angle(q[0].rotation.y, a[1], 1.0 - exp(-5.0 * dt)); q[0].rig.act = q[0].act; q[0].rig.speed = 1.0; q[0].rig.animate(dt)
	var f := _at(s + 1.1, 0.0); var b := _at(s - 1.1, 0.0); var m: Vector3 = (f[0] + b[0]) / 2.0 + Vector3.UP * (1.52 if s > 4.0 else lerpf(0.7, 1.52, clampf((s - 2.0) / 2.0, 0.0, 1.0))); _bier.global_position = _bier.global_position.lerp(m, 1.0 - exp(-9.0 * dt)); _bier.rotation = Vector3(-atan2(f[0].y - b[0].y, 2.2), f[1], 0); _snd.global_position = _bier.global_position
	if joined: _follow(); if GameInput.just("vehicle") or GameInput.just("jump"): joined = false; main.life._stop_busy()
	if s > long - 3.0: _arrive()
func _arrive() -> void:
	state = "rest"; _t = 0.0; if joined: main.life._stop_busy()
	joined = false; _ground = Node3D.new(); add_child(_ground); _ground.global_position = _end; var to := way[way.size() - 1] - _end; _ground.rotation.y = atan2(to.x, to.z); var b := MeshBuilder.new()
	if bury:
		b.lathe("dirt", Vector3(0, -0.1, 0), [Vector2(1.5, 0), Vector2(1.2, 0.28), Vector2(0.6, 0.50), Vector2(0, 0.56)], 18, Color(0.42, 0.28, 0.17)); for i in 7: b.box("granite", Vector3(-3.6 + i * 1.2, 0.35, -2.6), Vector3(0.55, 0.9, 0.12), Color(0.70, 0.69, 0.66).darkened(0.05 * (i % 3)), "fblrt")
	else:
		b.box("concrete", Vector3(0, 0.02, 0), Vector3(3.4, 0.24, 2.4), Color(0.50, 0.48, 0.45), "fblrt"); for k in 4: for i in 6: var along := k % 2 == 0; b.xf = Transform3D(Basis(Vector3.BACK, PI / 2) if along else Basis(Vector3.RIGHT, PI / 2), Vector3(1.2, 0.26 + k * 0.17, -0.5 + i * 0.2) if along else Vector3(-1.0 + i * 0.4, 0.26 + k * 0.17, -0.65)); b.lathe("bark", Vector3.ZERO, [Vector2(0, 0), Vector2(0.085, 0), Vector2(0.08, 2.4 if along else 1.3), Vector2(0, 2.4 if along else 1.3)], 7, Color(0.62, 0.48, 0.34).darkened(0.08 * (i % 3)))
		b.xf = Transform3D(); for x in [-2.6, 2.6]: for z in [-2.0, 2.0]: b.box("concrete", Vector3(x, 1.6, z), Vector3(0.22, 3.3, 0.22), Color(0.80, 0.78, 0.72), "fblr", true)
		for sd in [-1.0, 1.0]: b.quad("tin", Vector3(-3.1, 3.2, sd * 2.6), Vector3(3.1, 3.2, sd * 2.6), Vector3(3.1, 3.9, 0), Vector3(-3.1, 3.9, 0), Color(0.60, 0.58, 0.55)); b.quad("tin", Vector3(3.1, 3.19, sd * 2.6), Vector3(-3.1, 3.19, sd * 2.6), Vector3(-3.1, 3.89, 0), Vector3(3.1, 3.89, 0), Color(0.40, 0.38, 0.36))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); _ground.add_child(m); _bier.hide() if bury else _lay(); var X := _ground.global_transform
	for i in folk.size():
		var n: Interior.Person = folk[i][0]; if not is_instance_valid(n): continue
		var a := -1.2 + i * 0.36; var p := X * Vector3(sin(a) * 3.3, 0, 1.2 + cos(a) * 2.2); n.show(); n.set_process(true); n.global_position = Cast.ground(p); n.yaw = atan2(_end.x - p.x, _end.z - p.z); n.rotation.y = n.yaw; n.act = "wipe" if i in [4, 5] else "pray"
	if bury: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = TempleKit.flower_mesh(); mm.instance_count = 90; var fl := MultiMeshInstance3D.new(); fl.multimesh = mm; _ground.add_child(fl); for i in 90: var r := sqrt(randf()) * 0.95; var a := randf() * TAU; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.036), Vector3(cos(a) * r, 0.47 - r * r * 0.26, sin(a) * r))); mm.set_instance_color(i, [Color(1, 0.6, 0.06), Color(0.97, 0.94, 0.88), Color(0.8, 0.1, 0.12)][i % 3])
	_spot(X * Vector3(0.6, 0, 2.6), "Lay down a flower" if bury else "Fold your hands for the last time", last)
func _lay() -> void: _bier.global_transform = _ground.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.98, 0)); _bier.show()
## The fire: only flames and smoke over the wood.
func _light() -> void:
	_bier.hide(); _fire = CPUParticles3D.new(); _fire.amount = 70; _fire.lifetime = 1.1; _fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _fire.emission_box_extents = Vector3(1.0, 0.25, 0.45); _fire.direction = Vector3.UP; _fire.spread = 10.0; _fire.gravity = Vector3(0, 2.2, 0); _fire.initial_velocity_min = 0.5; _fire.initial_velocity_max = 1.3; _fire.scale_amount_min = 0.5; _fire.scale_amount_max = 1.1
	var q := QuadMesh.new(); q.size = Vector2(0.5, 0.75); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled; void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); } void fragment(){ vec2 p = UV*2.0-1.0; float d = length(vec2(p.x*(1.2+0.8*(1.0-UV.y)), p.y)); float a = smoothstep(1.0,0.0,d); ALBEDO = mix(vec3(0.9,0.18,0.02), vec3(1.0,0.75,0.25), a)*a*COLOR.a*0.6; }"; q.material = m; _fire.mesh = q; var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); _fire.color_ramp = g; _fire.position = Vector3(0, 0.8, 0); _ground.add_child(_fire)
	var l := OmniLight3D.new(); l.omni_range = 9.0; l.light_energy = 1.6; l.light_color = Color(1.0, 0.6, 0.25); l.position = Vector3(0, 1.7, 0); _ground.add_child(l); var a := AudioStreamPlayer3D.new(); a.stream = Sfx.stream("fire"); a.volume_db = -12.0; a.max_distance = 40.0; _ground.add_child(a); a.play()
func last() -> void:
	main.life._do("pray", 5.0, func():
		if not bury and _fire == null: _light()
		if bury: for id in ["marigold", "jasmine", "lotus", "roses"]: if Goods.count(id) > 0: Goods.take(id); break
		book().n = int(book().n) + 1; Deeds.add(2 if walked > 20.0 else 1); GameState.count("farewell"); main.life.ask("The son", "You did not know %s, and still you came. We will not forget it. Come home with us, there is rice and tea." % who[0].to_lower(), [["Go well", _thanks]]), Vector3.INF, INF, "Goodbye")
func _thanks() -> void: main.life.close(); state = "end"; _t = 0.0; GameState.toast.emit("Rest in peace, %s" % who[0].to_lower(), "You wash your hands and feet before you go home. That is the custom.")
func _process(dt: float) -> void:
	if main == null or main.state != main.PLAY or World.P == null: return
	var P: Player = main.player
	if state == "":
		_look -= dt; if _look > 0.0: return
		_look = 30.0; if int(book().day) + 5 > GameState.day or GameState.day < 1 or not Settings.persist or main.life.room or P.vehicle or P.air or GameState.hour < 7.5 or GameState.hour > 15.0 or Weather.rain > 0.3 or main.fair.parade.size() > 0 or main.life.busy.size() > 0 or main.life.asking() or randf() > 0.12: return
		start(); return
	_t += dt; var near := _bier.global_position if state in ["home", "walk"] else _end; if near.distance_to(P.global_position) > 190.0 or main.life.room and state != "home": clear(); return
	match state:
		"home": if fmod(_t, 9.0) < dt and _bub: _bub.put(["Why so early...", "Who will wake me now?", "Yesterday there was still tea."][int(_t / 9.0) % 3], 3.5)
		"walk": _walk(dt)
		"rest": if not bury and _fire == null and _t > 25.0: _light()
	if state == "home" and _t > 240.0: go()
	if state == "end" and _t > 90.0 or state == "rest" and _t > 150.0: clear()
