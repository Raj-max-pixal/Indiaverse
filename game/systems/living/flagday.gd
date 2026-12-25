class_name FlagDay extends Node3D
## Independence Day and Republic Day in the street: fences on both sides, people with small flags behind them, police who close the road while the march
## passes and open it again, a loudspeaker, a table where flags and caps are given away, and the big flag that the player may raise.
const DAYS := ["Independence Day", "Republic Day"]
const TRI := [Color(0.95, 0.46, 0.08), Color(0.96, 0.96, 0.94), Color(0.05, 0.42, 0.14)]
const HALF := 21.0
const KHAKI := {"top": Color(0.62, 0.50, 0.30), "bottom": Color(0.58, 0.46, 0.28), "plain": true}
var main: Node
var at := Vector3.INF
var way := Vector3.BACK
var wide := 7.0
var shut := false
var up := 0.0                 # how high the big flag stands, 0..1
var _root: Node3D
var _crowd: Array = []
var _march: Array = []
var _cops: Array = []
var _s := 0.0                 # how far the march has come
var _phase := 0.0
var _slow := 0.0
var _cloth: Node3D
var _day := -1
var _drum := AudioStreamPlayer3D.new()
var _bub: Bubble

func _ready() -> void: _drum.unit_size = 9; _drum.max_distance = 110; _drum.volume_db = -4; add_child(_drum)
func on() -> bool: return _root != null
func arrive() -> void: clear()
func clear() -> void:
	if _root: _root.queue_free()
	_root = null; _crowd.clear(); _march.clear(); _cops.clear(); at = Vector3.INF; shut = false; _drum.stop()
func today() -> bool: return Fair.festival(GameState.day) in DAYS and GameState.hour > 7.5 and GameState.hour < 18.0
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	_slow -= dt
	if _slow <= 0:
		_slow = 1.2; var p: Vector3 = main.player.global_position
		if on() and (not today() or at.distance_to(p) > 420.0): clear()
		if not on() and today() and main.life.room == null and not main.fly.on and World.P.head.kind != "ruins": begin(p)
		if on(): _root.visible = main.life.room == null and at.distance_to(p) < 190.0
	if not on() or not _root.visible: return
	_phase += dt; _run(dt)
## Finds a straight piece of street near the player and builds everything there.
func begin(p: Vector3) -> bool:
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash([P.id, GameState.day]); var best := []; var bd := INF
	for i in 160:
		var a := r.randf() * TAU; var e := P.nearest(p + Vector3(cos(a), 0, sin(a)) * r.randf_range(25, 170), 6, 2); if e[0] < 0 or P.ebridge(e[0]) or P.elen[e[0]] < HALF * 2 + 8 or P.ewidth(e[0]) < 5.0: continue
		var m := P.along(e[0], clampf(e[1], HALF + 4, P.elen[e[0]] - HALF - 4)); var q := P.along(e[0], clampf(e[1], HALF + 4, P.elen[e[0]] - HALF - 4) + HALF); var z := P.along(e[0], clampf(e[1], HALF + 4, P.elen[e[0]] - HALF - 4) - HALF)
		if (m[1] as Vector3).dot(q[1]) < 0.985 or (m[1] as Vector3).dot(z[1]) < 0.985 or absf(q[0].y - z[0].y) > 2.6: continue
		var d: float = (m[0] as Vector3).distance_to(p); if d < 22.0: d += 60.0
		if d < bd: bd = d; best = [m[0], m[1], P.ewidth(e[0])]
	if best.is_empty(): return false
	at = best[0]; way = (best[1] * Vector3(1, 0, 1)).normalized(); wide = best[2]; _build(r); return true
func _on(s: float, x: float) -> Vector3: var q := at + way * s + Vector3.UP.cross(way) * x; var y := World.surface(q + Vector3.UP * 1.0, 2.0, 5.0); q.y = y if y != INF else World.ground(q + Vector3.UP); return q
func _build(r: RandomNumberGenerator) -> void:
	_root = Node3D.new(); _root.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(_root); var b := MeshBuilder.new(); var yaw := atan2(way.x, way.z); var X := wide / 2 + 0.35; var n := int(HALF * 2 / 2.1); var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; _root.add_child(body)
	for sd in [-1, 1]:
		for i in n:      # crowd fences, with a gap in the middle to walk through
			var s := -HALF + (i + 0.5) * HALF * 2 / n; if absf(s) < 1.9: continue
			var o := _on(s, sd * X); b.xf = Transform3D(Basis(Vector3.UP, yaw + PI / 2), o - at); for y in [0.18, 1.06]: b.box("metal", Vector3(0, y, 0), Vector3(1.95, 0.045, 0.045), Color(0.88, 0.80, 0.16) if y > 1 else Color(0.74, 0.76, 0.78), "fbtd")
			for q in 11: b.box("metal", Vector3(-0.95 + q * 0.19, 0.62, 0), Vector3(0.025, 0.88, 0.025), Color(0.74, 0.76, 0.78), "fblr")
			for q in [-0.7, 0.7]: b.box("metal", Vector3(q, 0.03, 0), Vector3(0.05, 0.05, 0.6), Color(0.5, 0.5, 0.52), "fblrt")
			if i % 2 == 0: for k in 3: b.box("cloth", Vector3(0, 0.90 - k * 0.12, -0.035 * sd), Vector3(1.7, 0.12, 0.012), TRI[k], "fb")
			var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.95, 1.2, 0.12); c.shape = bx; c.transform = Transform3D(Basis(Vector3.UP, yaw + PI / 2), o + Vector3(0, 0.6, 0)); body.add_child(c)
	b.xf = Transform3D()
	for i in 9:      # strings of small flags over the street
		var s := -HALF + 2.0 + i * (HALF * 2 - 4) / 8; var A := _on(s, -X - 0.8) - at + Vector3(0, 5.2, 0); var C := _on(s, X + 0.8) - at + Vector3(0, 5.2, 0); for sd in [A, C]: b.box("wood", sd - Vector3(0, 2.6, 0), Vector3(0.08, 5.3, 0.08), Color(0.46, 0.32, 0.19), "fblr")
		var k := int(wide / 0.45); for q in k: var t := (q + 0.5) / k; var o := A.lerp(C, t) - Vector3(0, 0.7 * sin(PI * t), 0); var f := (C - A).normalized() * 0.15; b.quad("cloth", o + f * 0.1 - Vector3(0, 0.36, 0), o + f * 0.1 - Vector3(0, 0.36, 0), o + f, o - f, TRI[(q + i) % 3]); b.quad("cloth", o + f * 0.1 - Vector3(0, 0.36, 0), o + f * 0.1 - Vector3(0, 0.36, 0), o - f, o + f, TRI[(q + i) % 3])
	# the tall pole, the loudspeaker and the table
	var po := _on(-4.5, -X - 1.6); b.box("concrete", po - at + Vector3(0, 0.15, 0), Vector3(1.6, 0.3, 1.6), Color(0.86, 0.84, 0.80), "fblrt"); b.box("concrete", po - at + Vector3(0, 0.42, 0), Vector3(1.0, 0.26, 1.0), Color(0.92, 0.90, 0.86), "fblrt"); b.lathe("metal", po - at + Vector3(0, 0.5, 0), [Vector2(0.06, 0), Vector2(0.04, 7.6), Vector2(0.09, 7.65), Vector2(0, 7.8)], 9, Color(0.90, 0.90, 0.90))
	for i in 40: var a := i * 2.4; b.box("cloth", po - at + Vector3(cos(a) * (0.3 + 0.012 * i), 0.57 if i < 14 else 0.32, sin(a) * (0.3 + 0.012 * i)), Vector3(0.07, 0.02, 0.07), [Color(0.96, 0.56, 0.08), Color(0.90, 0.18, 0.30), Color(0.96, 0.84, 0.20)][i % 3], "t")
	var ls := _on(6.0, -X - 1.0); b.box("wood", ls - at + Vector3(0, 1.9, 0), Vector3(0.09, 3.8, 0.09), Color(0.42, 0.30, 0.18), "fblr"); b.xf = Transform3D(Basis(Vector3.UP, yaw + PI / 2) * Basis(Vector3.RIGHT, PI / 2), ls - at + Vector3(0, 3.6, 0)); b.lathe("metal", Vector3.ZERO, [Vector2(0.06, 0), Vector2(0.09, 0.14), Vector2(0.17, 0.30), Vector2(0.32, 0.46), Vector2(0.30, 0.46), Vector2(0.05, 0.16)], 14, Color(0.62, 0.64, 0.66)); b.xf = Transform3D()
	var tb := _on(3.2, -X - 1.7); b.xf = Transform3D(Basis(Vector3.UP, yaw + PI / 2), tb - at); b.box("cloth", Vector3(0, 0.40, 0), Vector3(1.8, 0.80, 0.7), Color(0.94, 0.94, 0.92), "fblrt"); for k in 3: b.box("cloth", Vector3(0, 0.62 - k * 0.12, 0.356), Vector3(1.8, 0.12, 0.01), TRI[k], "f")
	for i in 10: var x := -0.75 + i * 0.16; b.box("wood", Vector3(x, 0.98, 0.05), Vector3(0.012, 0.34, 0.012), Color(0.7, 0.55, 0.3), "fblr"); for k in 3: b.box("cloth", Vector3(x + 0.07, 1.12 - k * 0.035, 0.05), Vector3(0.13, 0.035, 0.006), TRI[k], "fb")
	for i in 5: b.lathe("cloth", Vector3(-0.65 + i * 0.3, 0.80, -0.2), [Vector2(0.11, 0), Vector2(0.10, 0.07), Vector2(0, 0.10)], 10, Color(0.95, 0.95, 0.92))
	b.xf = Transform3D(); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.position = at; m.visibility_range_end = 190; _root.add_child(m)
	_cloth = Node3D.new(); _cloth.position = po + Vector3(0, 1.5, 0); _cloth.rotation.y = yaw; _root.add_child(_cloth); var fb := MeshBuilder.new(); for k in 3: for q in 6: var z0 := q * 0.36; var z1 := (q + 1) * 0.36; var w0 := 0.10 * sin(q * 1.2); var w1 := 0.10 * sin((q + 1) * 1.2); fb.quad("cloth", Vector3(w0, -(k + 1) * 0.42, z0), Vector3(w1, -(k + 1) * 0.42, z1), Vector3(w1, -k * 0.42, z1), Vector3(w0, -k * 0.42, z0), TRI[k]); fb.quad("cloth", Vector3(w1, -(k + 1) * 0.42, z1), Vector3(w0, -(k + 1) * 0.42, z0), Vector3(w0, -k * 0.42, z0), Vector3(w1, -k * 0.42, z1), TRI[k])
	for i in 12: var a := TAU * i / 12.0; var q := Vector3(0.012, -0.63, 1.08) + Vector3(0, sin(a), cos(a)) * 0.17; for u in [1, -1]: fb.box("cloth", q, Vector3(0.012, 0.022, 0.022), Color(0.06, 0.12, 0.42), "lr")
	var fm := MeshInstance3D.new(); fm.mesh = fb.commit(); _cloth.add_child(fm); _raise(1.0 if GameState.more.get("flag_day", -1) == GameState.day else 0.0, po)
	# people
	for i in 32:
		var sd := -1 if i % 2 else 1; var s := -HALF + 2.0 + (i / 2) * (HALF * 2 - 4) / 15.0 + r.randf_range(-0.5, 0.5); if absf(s) < 2.4 or sd < 0 and s > -6.5 and s < 7.5: continue
		var g := _person(["man_shirt", "woman_sari", "man_tee", "woman_kurta", "man_veshti", "woman_elder"][r.randi() % 6], r); g.global_position = _on(s, sd * (X + 0.75 + r.randf() * 0.7)); g.rotation.y = yaw - sd * PI / 2 + r.randf_range(-0.3, 0.3); if i % 3 != 2: g.hold("flag")
		g.act = "wave" if i % 3 != 2 else ("clap" if i % 2 else "film"); _crowd.append([g, r.randf() * 9.0])
	for i in 4: var g := _person("man_formal", r, KHAKI); g.wear_cap(); var sg := -1 if i < 2 else 1; g.global_position = _on(sg * (HALF + 1.2), (wide * 0.22) * (1 if i % 2 else -1)); g.rotation.y = yaw + (0.0 if sg > 0 else PI); _cops.append(g)
	for i in 12: var g := _person("man_shirt", r, {"top": Color(0.95, 0.95, 0.93), "bottom": Color(0.94, 0.94, 0.92), "plain": true}); g.act = "drum" if i in [2, 3] else ""; _march.append(g); if i < 2: g.hold("flag")
	var tm := _person("woman_sari", r); tm.global_position = _on(3.2, -X - 2.4); tm.rotation.y = yaw + PI / 2; tm.act = "wave"; _crowd.append([tm, 0.0]); _bub = Bubble.on(tm, 2.0)
	_spot(tb + Vector3.UP * 0.2, "Take a flag and a cap", _take); _spot(po + Vector3.UP * 0.3, "Raise the flag", _hoist); _s = -HALF; _phase = 0.0; _place_march()
	Phone.msg("News", "%s: the march passes through %s. The road is closed from time to time, please be patient." % [Fair.festival(GameState.day), World.P.head.area])
func _person(look: String, r: RandomNumberGenerator, more := {}) -> CharacterRig:
	var L: String = look if Npc.LOOKS.has(look) else "man_shirt"; var t := {"skin": Npc.SKINS[r.randi() % 4]}; for k in Npc.LOOKS[L]: t[k] = Npc.LOOKS[L][k][r.randi() % Npc.LOOKS[L][k].size()]
	t.merge(more, true); var g := CharacterRig.make(L, t); _root.add_child(g); return g
func _spot(p: Vector3, t: String, f: Callable) -> void: var q := Fair.Spot.new(); q.label = t; q.f = f; _root.add_child(q); q.global_position = p
func _raise(k: float, po := Vector3.INF) -> void:
	up = k; if po != Vector3.INF: _cloth.set_meta("y", po.y)
	_cloth.position.y = float(_cloth.get_meta("y")) + 2.4 + 5.6 * k
func _place_march() -> void:
	var yaw := atan2(way.x, way.z)
	for i in _march.size(): var g: CharacterRig = _march[i]; var s := _s - (i / 3) * 1.5 if i >= 2 else _s + 1.6; var x := ((i % 3) - 1) * minf(1.5, wide * 0.22) if i >= 2 else (-0.8 if i == 0 else 0.8); g.visible = absf(s) < HALF + 6.0; if g.visible: g.global_position = _on(s, x); g.rotation.y = yaw
func _run(dt: float) -> void:
	var t := fmod(_phase, 75.0); var now := t < 48.0 and _phase > 4.0      # 48 seconds for the march, then the road is open
	if now != shut:
		shut = now; _drum.stop(); if shut: _s = -HALF - 4.0; _drum.stream = Sfx.stream("procession"); _drum.play()
		Sfx.at("whistle", _cops[0].global_position, -4)
	var me: Vector3 = main.player.global_position; var near := me.distance_to(at) < 75.0
	for g in _cops: g.act = "halt" if shut else "wave"; if near: g.animate(dt)
	for q in _crowd: if near: q[0].animate(dt)
	if shut and _drum.playing: _drum.global_position = _on(clampf(_s, -HALF, HALF), 0) + Vector3.UP
	if shut: _s += dt * 1.05; _place_march()
	for g in _march: g.speed = 1.05; g.visible = g.visible and shut; if near and g.visible: g.animate(dt)
	if shut:      # the police hold the traffic before the fences, on both sides
		for k in main.traffic.cars:
			var d: Vector3 = at - k.global_position; var s: float = d.dot(way); if d.length() < HALF + 16.0 and absf(s) > HALF - 1.0 and d.normalized().dot(Vector3(sin(k.rotation.y), 0, cos(k.rotation.y))) > 0.5: k.halted = maxf(k.halted, 1.2)
	if near and randf() < dt * 0.10 and _bub: _bub.put(["Take one! It is free today.", "Caps also! One for each head.", "Wave it high!"].pick_random(), 3.0)
func _take() -> void:
	main.player.rig.hold("flag"); main.life._do("wave", 2.4, func(): main.player.rig.hold("flag"), Vector3.INF, INF, "Jai Hind!"); if GameState.more.get("flag_cap", -1) != GameState.day: GameState.more["flag_cap"] = GameState.day; Deeds.add(1); GameState.toast.emit("A flag for you", "Wave it when the march comes by.")
func _hoist() -> void:
	if up >= 1.0: main.life._do("salute" if false else "pray", 2.0, func(): pass, Vector3.INF, INF, "You stand still before the flag."); return
	main.life._do("haul", 5.0, func(): GameState.more["flag_day"] = GameState.day; Deeds.add(2); GameState.count("flag"); Sfx.play("cheer", -4); _petals(); GameState.toast.emit("The flag is up", "Everybody claps. Sweets are handed round."), Vector3.INF, INF, "Pull the rope slowly"); create_tween().tween_method(_raise, 0.0, 1.0, 5.0)
func _petals() -> void:
	if not on(): return
	var p := CPUParticles3D.new(); p.one_shot = true; p.amount = 60; p.lifetime = 5.0; p.explosiveness = 0.8; p.gravity = Vector3(0.2, -1.1, 0); p.initial_velocity_max = 1.4; p.spread = 180; p.angle_max = 360; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.7; var q := QuadMesh.new(); q.size = Vector2(0.07, 0.07); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.96, 0.52, 0.10); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material = mt; p.mesh = q; _root.add_child(p); p.global_position = _cloth.global_position; p.emitting = true
