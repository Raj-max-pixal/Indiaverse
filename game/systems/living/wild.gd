class_name Wild extends Node3D
## Animals that belong to one kind of place: dolphins off the coast, turtles on the beach at night, butterflies over grass by day,
## and a crocodile that suns itself at some rivers. Nobody has to hunt them. A few nodes, only near you.
var main: Node
var pod: Array = []              # dolphins: [node, offset, phase]
var _pod_at := Vector3.ZERO
var _pod_dir := Vector3.FORWARD
var flies: Array = []            # butterflies: [node, left, right, heading, height, phase]
var turtle: Node3D = null
var babies: Array = []
var croc: Node3D = null
var _croc_p := Vector3.INF
var _snap := 0.0
var _t := 0.0
var _spot := Fair.Spot.new()
const WINGS := [Color(0.95, 0.55, 0.08), Color(0.98, 0.86, 0.20), Color(0.30, 0.55, 0.95), Color(0.95, 0.95, 0.90), Color(0.10, 0.12, 0.30), Color(0.80, 0.20, 0.30)]
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_spot); _spot.label = ""; _spot.f = _use
	var dm := _dolphin(); for i in 4: var m := MeshInstance3D.new(); m.mesh = dm; m.hide(); add_child(m); pod.append([m, Vector3((i % 2) * 2.6 - 1.3, 0, -i * 2.2), i * 0.9])
	for i in 10:
		var n := Node3D.new(); n.hide(); add_child(n); var W := []
		for s in [1.0, -1.0]: var w := MeshInstance3D.new(); w.mesh = _wing(s, WINGS[i % WINGS.size()]); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.visibility_range_end = 26; n.add_child(w); W.append(w)
		flies.append([n, W[0], W[1], randf() * TAU, randf_range(0.5, 1.3), randf() * TAU])
static func _wing(s: float, c: Color) -> ArrayMesh:
	var b := MeshBuilder.new(); var P := [Vector3(0, 0, 0.012), Vector3(s * 0.045, 0, 0.035), Vector3(s * 0.050, 0, 0.0), Vector3(0, 0, -0.008)]; var Q := [Vector3(0, 0, -0.004), Vector3(s * 0.036, 0, -0.004), Vector3(s * 0.030, 0, -0.036), Vector3(0, 0, -0.016)]
	for q in [[P, c], [Q, c.darkened(0.18)]]: var e: Array = q[0]; b.quad("flat", e[0], e[1], e[2], e[3], q[1]); b.quad("flat", e[3], e[2], e[1], e[0], q[1])
	b.box("flat", Vector3.ZERO, Vector3(0.005, 0.005, 0.05), Color(0.08, 0.06, 0.05), "fblrtd"); return b.commit()
static func _body(b: MeshBuilder, mat: String, rings: Array, c: Color, wide := 1.0) -> void:      # a round body along z: rings are [z, radius, height of the middle]
	for i in rings.size() - 1:
		for k in 10:
			var a0 := k * TAU / 10; var a1 := (k + 1) * TAU / 10; var p := func(q: Array, a: float) -> Vector3: return Vector3(cos(a) * float(q[1]) * wide, float(q[2]) + sin(a) * float(q[1]), float(q[0]))
			var belly := c.lightened(0.55) if sin((a0 + a1) / 2) < -0.45 else c; b.quad(mat, p.call(rings[i], a0), p.call(rings[i], a1), p.call(rings[i + 1], a1), p.call(rings[i + 1], a0), belly); b.quad(mat, p.call(rings[i], a1), p.call(rings[i], a0), p.call(rings[i + 1], a0), p.call(rings[i + 1], a1), belly)
static func _fin(b: MeshBuilder, mat: String, e: Array, c: Color) -> void: b.quad(mat, e[0], e[1], e[2], e[3], c); b.quad(mat, e[3], e[2], e[1], e[0], c)
static func _dolphin() -> ArrayMesh:
	var b := MeshBuilder.new(); var c := Color(0.30, 0.36, 0.42); _body(b, "gloss", [[1.18, 0.02, -0.04], [1.0, 0.05, -0.03], [0.92, 0.12, 0.0], [0.62, 0.21, 0.02], [0.15, 0.25, 0.02], [-0.45, 0.17, 0.0], [-0.95, 0.06, 0.0], [-1.08, 0.02, 0.0]], c)
	_fin(b, "gloss", [Vector3(0, 0.24, 0.16), Vector3(0, 0.50, -0.18), Vector3(0, 0.46, -0.24), Vector3(0, 0.22, -0.16)], c); for s in [1.0, -1.0]: _fin(b, "gloss", [Vector3(0, 0, -1.0), Vector3(s * 0.34, 0.0, -1.28), Vector3(s * 0.28, 0.0, -1.34), Vector3(0, 0, -1.14)], c); _fin(b, "gloss", [Vector3(s * 0.18, -0.10, 0.48), Vector3(s * 0.48, -0.26, 0.16), Vector3(s * 0.40, -0.26, 0.10), Vector3(s * 0.18, -0.12, 0.26)], c)
	return b.commit()
static func turtle_mesh(k := 1.0) -> ArrayMesh:
	var b := MeshBuilder.new(); var c := Color(0.34, 0.36, 0.22); b.xf = Transform3D(Basis.from_scale(Vector3(0.36, 0.20, 0.46) * k), Vector3(0, 0.05 * k, 0)); b.lathe("gloss", Vector3.ZERO, [Vector2(1, 0), Vector2(0.95, 0.35), Vector2(0.7, 0.75), Vector2(0.35, 0.96), Vector2(0, 1)], 12, c); b.xf = Transform3D()
	b.box("flat", Vector3(0, 0.05, 0) * k, Vector3(0.60, 0.05, 0.78) * k, Color(0.72, 0.68, 0.46), "fblrd"); _body(b, "flat", [[0.42 * k, 0.05 * k, 0.09 * k], [0.52 * k, 0.075 * k, 0.11 * k], [0.62 * k, 0.05 * k, 0.10 * k], [0.66 * k, 0.01 * k, 0.09 * k]], Color(0.42, 0.44, 0.30))
	for s in [1.0, -1.0]: _fin(b, "flat", [Vector3(s * 0.26, 0.05, 0.30) * k, Vector3(s * 0.62, 0.02, 0.10) * k, Vector3(s * 0.56, 0.02, -0.02) * k, Vector3(s * 0.26, 0.05, 0.12) * k], Color(0.38, 0.40, 0.28)); _fin(b, "flat", [Vector3(s * 0.22, 0.05, -0.28) * k, Vector3(s * 0.42, 0.02, -0.44) * k, Vector3(s * 0.34, 0.02, -0.52) * k, Vector3(s * 0.16, 0.05, -0.38) * k], Color(0.38, 0.40, 0.28))
	return b.commit()
static func croc_mesh() -> ArrayMesh:
	var b := MeshBuilder.new(); var c := Color(0.25, 0.27, 0.17); _body(b, "bark", [[1.55, 0.03, 0.12], [1.45, 0.09, 0.12], [1.05, 0.12, 0.13], [0.85, 0.19, 0.17], [0.45, 0.25, 0.20], [-0.25, 0.27, 0.20], [-0.75, 0.17, 0.16], [-1.35, 0.09, 0.10], [-2.0, 0.01, 0.04]], c, 1.25)
	for i in 11: for s in [0.09, -0.09]: b.box("flat", Vector3(s, 0.40 - absf(i - 4) * 0.028, 0.45 - i * 0.17), Vector3(0.05, 0.06, 0.09), c.darkened(0.25), "fblrt")
	for s in [1.0, -1.0]: b.box("flat", Vector3(s * 0.12, 0.33, 0.92), Vector3(0.05, 0.05, 0.06), Color(0.80, 0.66, 0.15), "fblrt"); for z in [0.42, -0.42]: b.box("flat", Vector3(s * 0.38, 0.09, z), Vector3(0.26, 0.10, 0.16), c, "fblrt"); b.box("flat", Vector3(s * 0.50, 0.03, z + 0.10), Vector3(0.14, 0.05, 0.24), c, "fblrt")
	return b.commit()
func arrive() -> void:
	if turtle: turtle.queue_free(); turtle = null
	for q in babies: q.queue_free()
	babies.clear(); if croc: croc.queue_free(); croc = null
	_croc_p = Vector3.INF; _pod_at = Vector3.ZERO; for d in pod: d[0].hide()
	if Sea.kind == 2 and absi(hash(World.P.id)) % 3 == 0: var c := _bank(); if c != Vector3.INF: _croc_p = c; croc = Node3D.new(); add_child(croc); croc.global_position = c; var m := MeshInstance3D.new(); m.mesh = croc_mesh(); m.visibility_range_end = 120; croc.add_child(m); var o := Sea.out(c); croc.rotation.y = atan2(o.x, o.z) + 0.6
func _bank() -> Vector3:      # dry, flat ground right beside deep water and away from streets
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash(P.id)
	for i in 3000:
		var p := Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)) * (P.R - 80); if Sea.depth(p) < 0.5: continue
		var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)); var w := Sea.height(p); for k in 40: if Sea.depth(p) > -0.05: p += o * 1.5
		p += o * 1.6; p.y = P.height(p.x, p.z); if Sea.depth(p) > -0.05 or P.on_road(p, 12.0) or Arrive.inside(P, p) or absf(p.y - w) > 2.2: continue
		return p
	return Vector3.INF
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	var p: Vector3 = main.player.global_position; var out: bool = main.life.room == null; _t -= dt; _snap -= dt; if _t <= 0: _t = 1.2; _look(p, out)
	if pod[0][0].visible: _swim(dt)
	for f in flies: if f[0].visible: _flutter(f, dt)
	if turtle: _crawl(dt)
	if croc and out and _snap <= 0 and croc.global_position.distance_to(p) < 2.6 and not main.player.vehicle: _snap = 4.0; Sfx.at("growl", croc.global_position, -2, 0.6); GameState.health -= 22; GameState.toast.emit("The crocodile snaps!", "Keep away from it. It was here before the town.")
func _look(p: Vector3, out: bool) -> void:
	var edge := SeaLife.edge(p, 44.0) if Sea.kind == 1 and out else INF; var sea: bool = edge < INF
	if sea and not pod[0][0].visible and randf() < 0.05: var o := Sea.out(p); var side := o.cross(Vector3.UP); var at := p + o * (60.0 + edge + randf() * 30) - side * 45; if Sea.shore(at) > 45: _pod_at = at; _pod_dir = side; for d in pod: d[0].show()
	elif pod[0][0].visible and (not out or _pod_at.distance_to(p) > 190 or Sea.shore(_pod_at) < 30): for d in pod: d[0].hide()
	var day: bool = out and GameState.hour > 7 and GameState.hour < 17.5 and Weather.rain < 0.1
	for f in flies:
		if not day: f[0].hide()
		elif not f[0].visible or f[0].global_position.distance_to(p) > 20: var a := randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(4, 15); var c := World.P.land_at(q.x, q.z); f[0].visible = c & 15 in [1, 2, 9] and not World.P.on_road(q, 1.0); f[0].global_position = Vector3(q.x, World.ground(q) + f[4], q.z)
	var night: bool = Sea.kind == 1 and out and (GameState.hour > 20.5 or GameState.hour < 5.0)
	if night and turtle == null and int(GameState.more.get("turtle", -9)) != GameState.day and sea and randf() < 0.15:
		var o := Sea.out(p); var q := p + o.cross(Vector3.UP) * 14.0; for k in 20: if SeaLife.edge(q, 8.0) < 9.0: q -= o * 2.0
		if SeaLife.edge(q, 24.0) < INF and World.P.height(q.x, q.z) > 0.2 and not World.P.on_road(q, 3.0): turtle = Node3D.new(); add_child(turtle); turtle.global_position = Vector3(q.x, World.ground(q), q.z); turtle.rotation.y = atan2(-o.x, -o.z); var m := MeshInstance3D.new(); m.mesh = turtle_mesh(); turtle.add_child(m); turtle.set_meta("t", 0.0)
	elif not night and turtle: turtle.queue_free(); turtle = null
	_spot.label = ""; if turtle and turtle.global_position.distance_to(p) < 12: _spot.global_position = turtle.global_position + Vector3.UP * 0.2; _spot.label = "Watch the turtle quietly" if babies.is_empty() and int(GameState.more.get("turtle", -9)) != GameState.day else ""
func _swim(dt: float) -> void:
	_pod_at += _pod_dir * 5.0 * dt
	for d in pod:
		var ph := fmod(Time.get_ticks_msec() * 0.00036 + float(d[2]), 1.0); var q: Vector3 = _pod_at + _pod_dir * d[1].z + _pod_dir.cross(Vector3.UP) * d[1].x; var up := sin(ph * TAU); var was: float = d[0].global_position.y; var h := Sea.height(q)
		d[0].global_position = Vector3(q.x, h - 0.35 + (up * 1.35 if up > 0 else up * 0.6), q.z); d[0].rotation = Vector3(-cos(ph * TAU) * 0.75, atan2(_pod_dir.x, _pod_dir.z), 0)
		if was > h and d[0].global_position.y <= h: Sfx.at("splash", d[0].global_position, -8, 0.9); if q.distance_to(main.player.global_position) < 90: Seen.add("animal", "Dolphins")
func _flutter(f: Array, dt: float) -> void:
	f[5] += dt; f[3] += sin(f[5] * 1.7 + f[4] * 9.0) * dt * 2.4; var n: Node3D = f[0]; n.global_position += Vector3(sin(f[3]), 0, cos(f[3])) * dt * 0.9 + Vector3.UP * cos(f[5] * 3.1) * dt * 0.35; n.rotation.y = f[3]; var a := absf(sin(f[5] * 11.0)) * 1.25; f[1].rotation.z = a; f[2].rotation.z = -a
func _crawl(dt: float) -> void:
	var t: float = float(turtle.get_meta("t")) + dt; turtle.set_meta("t", t); turtle.rotation.z = sin(t * 2.0) * 0.05; if t < 26: var s := turtle.global_basis.z * dt * 0.09 * maxf(0, sin(t * 2.0)); turtle.global_position += s; turtle.global_position.y = World.ground(turtle.global_position)
	for i in range(babies.size() - 1, -1, -1):
		var b: Node3D = babies[i]; var o := Sea.out(b.global_position); b.global_position += o * dt * (0.28 + 0.05 * (i % 4)); b.rotation.y = atan2(o.x, o.z) + sin(t * 5.0 + i) * 0.25; b.global_position.y = World.ground(b.global_position); if Sea.shore(b.global_position) > 1.5: b.queue_free(); babies.remove_at(i); if babies.is_empty(): GameState.toast.emit("All in the water", "One in a thousand comes back as a grown turtle. Today you saw how it begins."); Deeds.add(2)
func _use() -> void:
	if turtle == null: return
	main.life._do("kneel", 6.0, func(): GameState.more["turtle"] = GameState.day; Seen.add("animal", "Sea turtle"); GameState.count("turtle"); _hatch(), Vector3.INF, INF, "You sit still. She digs with her back legs, slowly.")
func _hatch() -> void:
	if turtle == null: return
	var m := turtle_mesh(0.14); for i in 9: var b := MeshInstance3D.new(); b.mesh = m; add_child(b); b.global_position = turtle.global_position + Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4)); babies.append(b)
	GameState.toast.emit("Look at the sand beside her", "An older nest opens: small turtles run to the sea. No torch, no hands. They find the way alone.")
