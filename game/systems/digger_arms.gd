class_name DiggerArms extends Node
## The yellow digger at work. X changes between the front shovel and the arm behind. Front: Q lifts, R lowers, K tips the shovel out; driving into earth fills it.
## Behind: Q lifts the arm, R lets it down, K digs by itself: reach, dig, lift, turn, drop. It never moves while somebody stands too near.
const DIG := [[1.0, -0.45, 0.70, 0.70, 0.0], [0.9, -0.85, 0.42, 0.45, 0.0], [1.2, -0.85, -0.30, -0.95, 0.0], [1.0, -0.20, 0.05, -1.05, 0.0], [1.0, -0.30, 0.35, -0.95, 1.05], [0.7, -0.30, 0.45, 0.75, 1.05], [1.0, 0.0, 0.0, 0.0, 0.0]]      # seconds, boom, stick, scoop, turn
const EARTH := Color(0.36, 0.23, 0.13)
var main: Node
var step := -1
var dug := 0                       # loads this day
var heaps: Array = []              # [node, how much]
var holes: Array = []
var _t := 0.0
var _from: Array = []
var _crowd := 0.0
var _busy := 0.0
var _dust := CPUParticles3D.new()
static func parts(v: Vehicle) -> Dictionary:
	if v.has_meta("arms"): return v.get_meta("arms")
	var B: Node3D = v._model.find_child("body", true, false); var o := {"lift": 0.0, "tip": 0.0, "boom": 0.0, "stick": 0.0, "scoop": 0.0, "turn": 0.0, "rear": false, "front_load": 0.0, "rear_load": 0.0}
	var sw := Node3D.new(); sw.name = "swing"; B.add_child(sw); sw.position = Vector3(0, 0, -2.0)
	for q in [["loader", B], ["shovel", "loader"], ["boom", sw], ["stick", "boom"], ["scoop", "stick"]]:
		var n: Node3D = v._model.find_child(q[0], true, false); var to: Node3D = q[1] if q[1] is Node3D else o["n_" + q[1]]; var at: Vector3 = _on(v._model, n).origin; n.get_parent().remove_child(n); to.add_child(n); n.owner = null; n.position = _on(v._model, to).affine_inverse() * at; o["n_" + q[0]] = n
	o["n_swing"] = sw; for q in [["front", "n_shovel", Vector3(0, 0.12, 0.34), Vector3(1.9, 0.55, 0.65)], ["back", "n_scoop", Vector3(0, -0.28, -0.02), Vector3(0.44, 0.30, 0.42)]]: var m := _pile(); m.position = q[2]; m.scale = q[3]; m.hide(); o[q[1]].add_child(m); o["load_" + q[0]] = m
	v.set_meta("arms", o); return o
static func _on(m: Node3D, n: Node3D) -> Transform3D:
	var t := n.transform; var p := n.get_parent(); while p != m: t = p.transform * t; p = p.get_parent()
	return t
static func _pile() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := SurfaceTool.new(); b.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 11
	for r in 3: for i in N:
		var f := func(k: int, j: int) -> Vector3: var a := j % N * TAU / N; var R: float = [0.5, 0.36, 0.17, 0.0][k] * (1.0 + 0.16 * sin((j % N) * 2.7 + k)); return Vector3(cos(a) * R, [0.0, 0.42, 0.82, 1.0][k] - 0.03 * sin(j % N * 4.1), sin(a) * R)
		for q in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]: b.set_color(EARTH * (0.8 + 0.3 * (float(q[0]) / 3.0))); b.add_vertex(f.call(q[0], q[1]))
	b.generate_normals(); m.mesh = b.commit(); var t := StandardMaterial3D.new(); t.vertex_color_use_as_albedo = true; t.vertex_color_is_srgb = true; t.roughness = 1.0; t.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = t; m.visibility_range_end = 160; return m
func _ready() -> void:
	_dust.emitting = false; _dust.one_shot = true; _dust.amount = 30; _dust.lifetime = 0.9; _dust.explosiveness = 0.8; _dust.direction = Vector3.UP; _dust.spread = 60; _dust.initial_velocity_min = 0.5; _dust.initial_velocity_max = 2.4; var m := QuadMesh.new(); m.size = Vector2(0.16, 0.16); var t := StandardMaterial3D.new(); t.albedo_color = Color(0.42, 0.30, 0.19, 0.8); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.material = t; _dust.mesh = m; add_child(_dust)
func _puff(p: Vector3) -> void: _dust.global_position = p; _dust.restart(); Sfx.at("hit", p, -9, 0.5)
## Somebody within reach of the arm: it waits.
func near_arm(v: Vehicle) -> bool:
	var c := v.global_transform * Vector3(0, 0, -4.2); for n in main.traffic.people: if is_instance_valid(n) and n.visible and n.global_position.distance_to(c) < 2.9: return true
	return false
func _physics_process(dt: float) -> void:
	var v: Vehicle = main.player.vehicle if main.state == main.PLAY else null
	if v == null or v.kind != "digger": step = -1; return
	var A := parts(v); var q := GameInput.held("dodge_left"); var r := GameInput.held("dodge_right"); var moved := false
	if not GameState.more.get("knows_digger", false): GameState.more["knows_digger"] = true; main.hud.toast("The yellow digger", "[X] front shovel or back arm. [Q] up, [R] down. [K] tips the shovel out, or lets the back arm dig by itself.")
	if GameInput.just("stance") and step < 0: A.rear = not A.rear; main.hud.toast("Digger", "Back arm: [Q] up, [R] down, [K] dig" if A.rear else "Front shovel: [Q] up, [R] down, [K] tip out")
	if step >= 0: _dig(v, A, dt); moved = true
	elif A.rear:
		if q or r: moved = true; A.boom = clampf(A.boom + (0.5 if q else -0.5) * dt, -0.80, 0.25); A.stick = clampf(A.stick + (-0.35 if q else 0.45) * dt, -0.2, 0.45)
		if GameInput.just("kick"):
			if absf(v.speed) > 0.4: main.hud.toast("Digger", "Stand still first.")
			elif near_arm(v): main.hud.toast("Somebody stands too near", "Sound the horn [H] and wait.")
			else: step = 0; _t = 0.0; _from = [A.boom, A.stick, A.scoop, A.turn]
	else:
		if q or r: moved = true; A.lift = clampf(A.lift + (0.42 if q else -0.55) * dt, -0.04, 1.02)
		if GameInput.just("kick"): _tip(v, A)
		if A.lift < 0.06 and v.speed > 0.5 and A.front_load < 1.0: _scoop(v, A, dt)
	A.tip = move_toward(A.tip, 0.0 if _t <= 0 or step >= 0 else 1.15, dt * 1.6); if step < 0: _t = maxf(0.0, _t - dt)
	_pose(v, A); if moved or _t > 0: _busy = 2.5
	_busy = maxf(0.0, _busy - dt); _crowd -= dt; if _busy > 0 and _crowd <= 0: _crowd = 1.4; _watch(v)
	if moved and v._engine.playing: v._engine.pitch_scale = 1.25
static func _pose(_v: Vehicle, A: Dictionary) -> void:
	A.n_loader.rotation.x = -A.lift; A.n_shovel.rotation.x = A.lift * 0.86 - (0.42 if A.front_load > 0.05 else 0.0) * (1.0 - minf(A.tip, 1.0)) + A.tip
	A.n_swing.rotation.y = A.turn; A.n_boom.rotation.x = A.boom; A.n_stick.rotation.x = A.stick; A.n_scoop.rotation.x = A.scoop
	for q in [["load_front", A.front_load, 0.55], ["load_back", A.rear_load, 0.30]]: A[q[0]].visible = q[1] > 0.05; A[q[0]].scale.y = maxf(0.02, q[1] * q[2])
func _dig(v: Vehicle, A: Dictionary, dt: float) -> void:
	if absf(v.speed) > 0.6: step = -1; return
	if step in [0, 1, 2] and near_arm(v): v._engine.pitch_scale = 0.8; return
	var K: Array = DIG[step]; _t += dt / K[0]; var w := smoothstep(0.0, 1.0, _t); A.boom = lerpf(_from[0], K[1], w); A.stick = lerpf(_from[1], K[2], w); A.scoop = lerpf(_from[2], K[3], w); A.turn = lerpf(_from[3], K[4], w)
	if step == 2: A.rear_load = w
	if step == 5: A.rear_load = 1.0 - w
	if _t < 1.0: return
	var tip: Vector3 = A.n_scoop.global_transform * Vector3(0, -0.4, 0.1); _pose(v, A); _t = 0.0; _from = [A.boom, A.stick, A.scoop, A.turn]
	if step == 1: _puff(ground(tip)); _hole(tip)
	if step == 5: _heap(tip, 0.5); dug += 1; GameState.tally["dug"] = int(GameState.tally.get("dug", 0)) + 1
	step += 1; if step >= DIG.size(): step = -1; _t = 0.0
func ground(p: Vector3) -> Vector3: return Vector3(p.x, World.ground(Vector3(p.x, p.y + 1.5, p.z)), p.z)
func _hole(p: Vector3) -> void:
	for h in holes: if is_instance_valid(h) and h.global_position.distance_to(ground(p)) < 1.1: h.scale = (h.scale * 1.12).clamp(Vector3.ZERO, Vector3(2.2, 1, 2.2)); return
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.62; c.bottom_radius = 0.62; c.height = 0.02; c.radial_segments = 14; m.mesh = c; var t := StandardMaterial3D.new(); t.albedo_color = Color(0.12, 0.075, 0.045); t.roughness = 1.0; m.material_override = t; m.visibility_range_end = 90; add_child(m); m.global_position = ground(p) + Vector3.UP * 0.055; holes.append(m); if holes.size() > 6: holes.pop_front().queue_free()
func _heap(p: Vector3, much: float) -> void:
	var g := ground(p); _puff(g + Vector3.UP * 0.2)
	for h in heaps: if is_instance_valid(h[0]) and h[0].global_position.distance_to(g) < 1.7: h[1] = minf(h[1] + much, 4.0); _grow(h); return
	var m := _pile(); add_child(m); m.global_position = g + Vector3.UP * 0.02; var h := [m, much]; heaps.append(h); _grow(h); if heaps.size() > 6: heaps.pop_front()[0].queue_free()
func _grow(h: Array) -> void: var s := pow(h[1], 0.4) * 1.9; h[0].scale = Vector3(s, s * 0.42, s)
## Driving forward with the shovel down: a heap is taken up, open ground is scraped.
func _scoop(v: Vehicle, A: Dictionary, dt: float) -> void:
	var p := v.global_transform * Vector3(0, 0, 3.1)
	for h in heaps:
		if is_instance_valid(h[0]) and h[0].global_position.distance_to(p) < 1.5:
			var d := minf(minf(dt * 1.4, h[1]), 1.0 - A.front_load); A.front_load += d; h[1] -= d; v.speed = move_toward(v.speed, 1.0, 5.0 * dt); if h[1] < 0.08: h[0].queue_free(); heaps.erase(h); _puff(p)
			else: _grow(h)
			return
	if World.P.on_road(p, 0.0): return
	A.front_load = minf(1.0, A.front_load + dt * 0.30 * minf(v.speed, 2.0)); v.speed = move_toward(v.speed, 1.2, 4.0 * dt); if Engine.get_physics_frames() % 40 == 0: _puff(ground(p))
func _tip(v: Vehicle, A: Dictionary) -> void:
	_t = 1.1; if A.front_load > 0.1: var n: float = A.front_load; A.front_load = 0.0; _heap(A.n_shovel.global_transform * Vector3(0, 0, 0.7), n)
## People stop, look and film; the machine is the best show in the street.
func _watch(v: Vehicle) -> void:
	var c := 0; for n in main.traffic.people: if is_instance_valid(n): c += int(n.state in ["watch", "film"])
	if c >= 8: return
	for n in main.traffic.people:
		if not is_instance_valid(n) or n.state != "act" or n.named != "" or c >= 8: continue
		var d: float = n.global_position.distance_to(v.global_position); if d < 26.0 and d > 4.5 and randf() < 0.45: c += 1; n._start("film" if randf() < 0.3 else "watch", main.player, v.global_position); if randf() < 0.25: n.bark(["What are they digging now?", "New pipe, or the old hole again?", "Look at that arm!", "It eats the ground like idli.", "My grandson must see this."].pick_random())
