class_name Around extends Node3D
## Small things that make a street alive: faces above people's heads for a moment, footprints in the sand, coconut trees to climb, the "I love" plaza, a basketball court.
const SAND := Color(0.42, 0.33, 0.22, 0.55)
static var _tex := {}
static var _up := 0
var main: Node
var _spot: Fair.Spot = null
var _tree := []                 # what Wreck.find says about the palm in reach
var climb := {}                 # {t, foot, h, top, stage}
var _slow := 0.0
var _prints: MultiMeshInstance3D
var _n := 0
var _was := Vector3.INF
var _side := 1.0

func _ready() -> void:
	_prints = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(0.13, 0.30); q.orientation = PlaneMesh.FACE_Y; mm.mesh = q; mm.instance_count = 160; for i in 160: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0)))
	var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)      # a sole and a heel with soft edges
	for y in 64: for x in 32: var u := (x - 15.5) / 15.5; var v := (y - 31.5) / 31.5; var a := 1.0 - smoothstep(0.55, 0.95, Vector2(u * 1.05, (v + 0.32) / 0.66).length()); var b := 1.0 - smoothstep(0.5, 0.95, Vector2(u * 1.35, (v - 0.68) / 0.32).length()); img.set_pixel(x, y, Color(1, 1, 1, maxf(a, b)))
	img.generate_mipmaps(); var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(img); m.albedo_color = SAND; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 1.0; _prints.multimesh = mm; _prints.material_override = m; _prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _prints.custom_aabb = AABB(Vector3(-6000, -1000, -6000), Vector3(12000, 5000, 12000)); add_child(_prints)
	_spot = Fair.Spot.new(); _spot.label = ""; _spot.f = _go_up; add_child(_spot); _spot.global_position = Vector3(0, -900, 0)
func arrive() -> void:
	climb = {}; _was = Vector3.INF; _spot.label = ""; _tree = []; for i in 160: _prints.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0)))

# --- faces ----------------------------------------------------------------------------------------------------------
## Shows for two seconds what somebody feels. At most eight at once.
static func mood(n: Node3D, k: String, y := 2.25) -> void:
	if k == "" or not is_instance_valid(n) or not n.is_inside_tree() or _up >= 8 or n.has_meta("mood"): return
	if not _tex.has(k): _tex[k] = load("res://assets/moods/%s.png" % k)
	var s := Sprite3D.new(); s.texture = _tex[k]; s.pixel_size = 0.0030; s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.position = Vector3(0.24, y - 0.25, 0); s.scale = Vector3.ONE * 0.1; s.visibility_range_end = 45; n.add_child(s); n.set_meta("mood", true); _up += 1
	s.tree_exited.connect(func(): _up -= 1; if is_instance_valid(n): n.remove_meta("mood"))
	var t := s.create_tween(); t.tween_property(s, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.parallel().tween_property(s, "position:y", y, 0.3); t.tween_interval(1.5); t.tween_property(s, "modulate:a", 0.0, 0.35); t.tween_callback(s.queue_free)
const OF := {"shout": "angry", "fight": "angry", "chase": "angry", "flee": "shock", "cower": "shock", "watch": "think", "film": "shock", "help": "sad", "arrest": "angry", "laugh": "laugh", "clap": "laugh", "argue": "angry", "fold": "think", "greet": "smile"}
static func of(act: String) -> String: return OF.get(act, "")

# --- footprints, trees ----------------------------------------------------------------------------------------------
static func on_sand(p: Vector3) -> bool: return World.P != null and World.P.sea and p.y < 3.2 and p.y > -0.6 and not World.P.paved(p) and SeaLife.edge(p, 36.0) < INF
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	var P: Player = main.player; if climb.size() > 0: _climbing(dt); return
	var p := P.global_position; if P.vehicle == null and P.is_on_floor() and main.life.room == null and (_was == Vector3.INF or _was.distance_to(p) > 0.62):
		if _was != Vector3.INF and _was.distance_to(p) < 3.0 and on_sand(p):
			_side = -_side; _n = (_n + 1) % 160; var d := p - _was; var yaw := atan2(d.x, d.z); var q := p + Vector3(cos(yaw), 0, -sin(yaw)) * 0.11 * _side; q.y = World.ground(q) + 0.018; var up := _slope(q); var b := Basis(Vector3.UP, yaw + PI); _prints.multimesh.set_instance_transform(_n, Transform3D(Basis(Quaternion(Vector3.UP, up)) * b, q)); Body.book().dirt = minf(1.0, float(Body.book().get("dirt", 0.0)) + 0.0006)
		_was = p
	_slow -= dt; if _slow > 0: return
	_slow = 0.5; _spot.label = ""; if P.vehicle or main.life.room or P.air: return
	_tree = main.wreck.find(p); if _tree.is_empty() or _tree[3] != "palm": _tree = []; return
	var xf: Transform3D = _tree[1].get_meta("xf")[_tree[2]]; if xf.basis.y.normalized().dot(Vector3.UP) < 0.95: return      # it has fallen
	_spot.global_position = _tree[0].position + xf.origin; _spot.global_position.y = p.y; _spot.label = "Climb the coconut tree"
func _slope(q: Vector3) -> Vector3: var e := 0.25; return Vector3(World.ground(q - Vector3(e, 0, 0)) - World.ground(q + Vector3(e, 0, 0)), 2 * e, World.ground(q - Vector3(0, 0, e)) - World.ground(q + Vector3(0, 0, e))).normalized()
func _go_up() -> void:
	if _tree.is_empty(): return
	if GameState.energy < 0.12: GameState.toast.emit("Your arms say no", "Eat and rest first."); return
	var xf: Transform3D = _tree[1].get_meta("xf")[_tree[2]]; var foot: Vector3 = _tree[0].position + xf.origin; foot.y = World.ground(foot); var P: Player = main.player; var d := P.global_position - foot; d.y = 0; d = d.normalized() if d.length() > 0.05 else Vector3.BACK
	climb = {"t": 0.0, "foot": foot, "h": 8.6 * xf.basis.y.length() - 2.3, "xf": Transform3D(xf.basis, _tree[0].position + xf.origin), "d": d, "at": 0.0, "stage": 0, "from": P.global_position, "nuts": 0}; main.life.busy = {"act": "climb", "left": INF, "at": P.global_position, "yaw": atan2(-d.x, -d.z), "line": " ", "tree": true}; main.life._hold_player()
func tick() -> bool:
	if climb.is_empty(): return false
	main.hud.set_prompt(""); main.hud.say_prompt("[W] up   [S] down" + ("        [E]  Cut a coconut" if climb.at > climb.h - 0.4 and climb.nuts < 3 else "") + "        [F]  Slide down"); if GameInput.just("vehicle"): climb.stage = 2
	elif GameInput.just("interact") and climb.at > climb.h - 0.4: cut()
	return true
func cut() -> void:
	if climb.is_empty() or climb.nuts >= 3 or climb.at < climb.h - 0.4: return
	climb.nuts += 1; Goods.give("coconut"); Sfx.play("hit", -10, 1.4); GameState.count("coconut"); GameState.toast.emit("A green coconut", "It is in your bag. %s" % ["Two more hang in reach.", "One more hangs in reach.", "The rest belongs to the crows."][climb.nuts - 1])
func _climbing(dt: float) -> void:
	var L: Life = main.life; if not L.busy.has("tree"): _down(); return
	var v := GameInput.move_vector(); var up := -v.y; if climb.stage == 2: up = -3.2
	climb.at = clampf(climb.at + up * 0.95 * dt, 0.0, climb.h); climb.t += absf(up) * dt; GameState.energy = maxf(0.02, GameState.energy - absf(minf(up, 1.0)) * dt * 0.0022); var P: Player = main.player
	var grip := trunk(climb.at + 1.0); var side: Vector3 = climb.d; L.busy.at = Vector3(grip.x, climb.foot.y + climb.at + 0.05, grip.z) + side * 0.30; L.busy.act = "climb" if absf(up) > 0.05 else "hang"; L._hold_player(); P.rig.position = Vector3(0, 0.06 * sin(climb.t * 5.0), 0); if fmod(climb.t, 0.9) < absf(up) * dt: Sfx.play("step1", -16, 0.7)
	if climb.at <= 0.0 and up < 0.0: _down()
## The middle of the bent trunk, h metres above the ground (see "palm" in Props).
func trunk(h: float) -> Vector3: var x: Transform3D = climb.xf; var u := clampf(h / (8.6 * x.basis.y.length()), 0.0, 1.0); return x * Vector3(sin(u * 1.3) * 0.9, u * 8.6, 0)
func _down() -> void:
	var c := climb; climb = {}; if main.life.busy.has("tree"): main.life._stop_busy()
	main.player.set_physics_process(true); main.player.teleport(c.foot + c.d * 1.1 + Vector3.UP * 0.15, main.player.heading); main.body.train(0.004); if c.nuts > 0: GameState.toast.emit("Down again", "%d coconut%s, and red knees." % [c.nuts, "" if c.nuts == 1 else "s"])

# --- the plaza ------------------------------------------------------------------------------------------------------
static func make_love(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); var red := Color(0.62, 0.16, 0.10); var gold := Color(0.80, 0.58, 0.18); var R := s.r - 0.8
	for i in 24:      # round paving, its slabs follow a star in red and yellow
		var a := i * TAU / 24; var c := (i + 1) * TAU / 24
		for k in 5: var r0 := R * k / 5.0; var r1 := R * (k + 1) / 5.0; var h := y + 0.09; b.quad("paving", Vector3(cos(a) * r0, h, sin(a) * r0), Vector3(cos(c) * r0, h, sin(c) * r0), Vector3(cos(c) * r1, h, sin(c) * r1), Vector3(cos(a) * r1, h, sin(a) * r1), (red if (i / 3 + k) % 2 else gold) if (i % 6 < 3) == (k % 2 == 0) or k == 0 else Color(0.70, 0.66, 0.60))
		b.quad("concrete", Vector3(cos(c) * R, y - 0.4, sin(c) * R), Vector3(cos(a) * R, y - 0.4, sin(a) * R), Vector3(cos(a) * R, y + 0.09, sin(a) * R), Vector3(cos(c) * R, y + 0.09, sin(c) * R), Color(0.62, 0.60, 0.56))
	b.box("concrete", Vector3(0, y + 0.35, -2.6), Vector3(6.6, 0.55, 1.5), Color(0.80, 0.76, 0.68), "fblrt")      # plinth, and on it a wooden boat
	for i in 12: _plank(b, y, _hull(i / 12.0), _hull((i + 1) / 12.0))
	for x in [-5.0, 5.0]: b.lathe("flat", Vector3(x, y + 0.09, -2.2), [Vector2(0.24, 0), Vector2(0.36, 0.44), Vector2(0.38, 0.48), Vector2(0.32, 0.46)], 14, Color(0.10, 0.42, 0.24)); for k in 9: b.lathe("cloth", Vector3(x + 0.18 * cos(k * 2.4), y + 0.52 + 0.05 * (k % 3), -2.2 + 0.18 * sin(k * 2.4)), [Vector2(0, 0), Vector2(0.17, 0.12), Vector2(0.10, 0.42), Vector2(0, 0.56)], 6, Color(0.14, 0.36 + 0.03 * (k % 4), 0.12))
	for q in [[-4.4, 2.6, 0.9], [4.4, 2.6, -0.9], [0.0, 5.2, PI]]:      # benches look at the letters
		b.xf = Transform3D(Basis(Vector3.UP, q[2] + PI), Vector3(q[0], y + 0.09, q[1]))
		for k in 4: b.box("wood", Vector3(0, 0.44, -0.18 + k * 0.12), Vector3(1.7, 0.04, 0.10), Color(0.46, 0.28, 0.14), "fblrtd")
		for k in 3: b.box("wood", Vector3(0, 0.60 + k * 0.13, -0.27 - k * 0.03), Vector3(1.7, 0.10, 0.035), Color(0.46, 0.28, 0.14), "fblrtd")
		for sx in [-0.7, 0.7]: b.box("metal", Vector3(sx, 0.22, 0), Vector3(0.06, 0.44, 0.42), Color(0.12, 0.13, 0.14), "fblr")
		b.xf = Transform3D()
	for q in [[-6.0, -0.4], [6.0, -0.4]]: b.lathe("metal", Vector3(q[0], y, q[1]), [Vector2(0.10, 0), Vector2(0.05, 0.3), Vector2(0.045, 3.1), Vector2(0.12, 3.15)], 10, Color(0.10, 0.12, 0.13)); b.lathe("gloss", Vector3(q[0], y + 3.15, q[1]), [Vector2(0.10, 0), Vector2(0.21, 0.16), Vector2(0.17, 0.34), Vector2(0, 0.40)], 12, Color(1.0, 0.95, 0.80))
	for i in 9: var a := PI * 1.12 + i * PI * 0.095; b.box("rail", Vector3(cos(a) * (R - 0.15), y + 0.55, sin(a) * (R - 0.15)), Vector3(0.05, 0.95, 0.05), Color(0.82, 0.84, 0.86), "fblr")
	b.box("rail", Vector3(-6.3, y + 0.8, 3.2), Vector3(0.09, 2.2, 0.09), Color(0.85, 0.20, 0.12), "fblr"); F._mesh(s, b)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.96, 0.96, 0.95); m.roughness = 0.35; var r := StandardMaterial3D.new(); r.albedo_color = Color(0.82, 0.04, 0.07); r.roughness = 0.25; var nm: String = World.P.head.name.to_upper().split(" ")[0].left(12)
	_word(s, "I", Vector3(-1.0, y + 1.62, -2.6), 1.15, r, 9.0); _heart(s, Vector3(0.15, y + 1.62, -2.6), 0.62, r); _word(s, nm, Vector3(0, y + 1.06 - 0.02, -2.14), 0.52, m, 5.0)
	var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(6.6, 2.4, 1.5); cs.shape = bx; body.add_child(cs); s.add_child(body); body.position = Vector3(0, y + 1.0, -2.6)
	var floor_ := StaticBody3D.new(); floor_.collision_layer = 1; var fc := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = R; cy.height = 0.5; fc.shape = cy; floor_.add_child(fc); s.add_child(floor_); floor_.position.y = y - 0.16
	_play_ground(F, s, y)
	F._spot(s, 0, 0.4, "Take a photo with the letters", func(): F.main.life._do("selfie", 2.6, func(): GameState.count("selfie"); Sfx.play("click", -6); GameState.toast.emit("I love %s" % World.P.head.name, "Three strangers are in the picture. One of them winks.")))
	for q in [[-4.4, 2.6, 0.9], [4.4, 2.6, -0.9], [0.0, 5.2, PI]]: var at := Vector3(q[0], 0, q[1]); F._spot(s, q[0] + sin(q[2] + PI) * 0.6, q[1] + cos(q[2] + PI) * 0.6, "Sit down", func(): F.main.player.resting = ["bench", s.global_position + at + Vector3.UP * (y + 0.09), q[2] + PI])
	F._man(s, -2.4, 1.4, 2.6, "woman_kurta", "selfie"); F._man(s, 2.6, 0.6, PI, "man_tee", "film"); var o := F._man(s, 1.2, 3.8, PI, "man_shirt", "wave"); F._voice(s, o, "One step back! One more! Not into the plants!|Take one with the whole word, please.|My cousin sends this picture to three countries.")
static func _hull(u: float) -> Array: var q := absf(u * 2 - 1); return [(u - 0.5) * 5.6, 0.46 * sqrt(1.0 - pow(q, 3.0)) + 0.02, 0.62 + 0.42 * pow(q, 3.5)]
static func _plank(b: MeshBuilder, y: float, p: Array, q: Array) -> void:
	var c := Color(0.44, 0.25, 0.12)
	for sd in [-1.0, 1.0]:
		var A := Vector3(p[0], y + p[2] + 0.42, -2.6 + sd * p[1]); var B := Vector3(q[0], y + q[2] + 0.42, -2.6 + sd * q[1]); var C := Vector3(q[0], y + 0.62, -2.6 + sd * q[1] * 0.55); var D := Vector3(p[0], y + 0.62, -2.6 + sd * p[1] * 0.55)
		if sd > 0: b.quad("wood", D, C, B, A, c)
		else: b.quad("wood", A, B, C, D, c)
	b.quad("wood", Vector3(p[0], y + 1.02, -2.6 + p[1]), Vector3(q[0], y + 1.02, -2.6 + q[1]), Vector3(q[0], y + 1.02, -2.6 - q[1]), Vector3(p[0], y + 1.02, -2.6 - p[1]), c.lightened(0.12))
static func _word(s: Node3D, t: String, at: Vector3, h: float, m: Material, w: float) -> void:
	var tm := TextMesh.new(); tm.text = t; tm.font = load("res://assets/fonts/Letters.ttf"); tm.font_size = 64; tm.depth = 0.16; var len_ := tm.font.get_string_size(t, 0, -1, 64).x; tm.pixel_size = minf(h / 46.0, w / maxf(1.0, len_)); tm.material = m; var mi := MeshInstance3D.new(); mi.mesh = tm; mi.position = at + Vector3(0, 0.0, 0.0); mi.visibility_range_end = 140; s.add_child(mi)
static func _heart(s: Node3D, at: Vector3, k: float, m: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var P: Array[Vector3] = []; for i in 40: var a := i * TAU / 40; P.append(Vector3(16 * pow(sin(a), 3), 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) + 1.5, 0) * k / 16.0)
	for i in 40:
		var a := P[i]; var b := P[(i + 1) % 40]; var z := Vector3(0, 0, 0.10); var o := Vector3(0, 0, 0.24); var ai := a * 0.72 + Vector3(0, 0, 0.20); var bi := b * 0.72 + Vector3(0, 0, 0.20)
		for tri in [[o, ai, bi], [ai, a + z, b + z], [ai, b + z, bi], [a + z, a - z, b - z], [a + z, b - z, b + z], [Vector3(0, 0, -0.1), b - z, a - z]]:
			var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized(); var c: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0; var T: Array = tri if n.dot(c) > 0 else [tri[0], tri[2], tri[1]]; if n.dot(c) < 0: n = -n
			for v in T: st.set_normal(n); st.add_vertex(v)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; mi.position = at; mi.visibility_range_end = 140; s.add_child(mi)
static func _play_ground(F: Fair, s: Fair.Site, y: float) -> void:      # a slide and a swing on blue-green rubber
	var b := MeshBuilder.new(); var x := -5.2; var z := 5.0; var steel := Color(0.90, 0.70, 0.10); b.box("flat", Vector3(x, y + 0.11, z), Vector3(3.6, 0.05, 3.0), Color(0.08, 0.46, 0.46), "fblrt")
	for sx in [-0.35, 0.35]: for sz in [-1.1, -0.4]: b.box("metal", Vector3(x - 0.9 + sx, y + 0.9, z + sz), Vector3(0.05, 1.6, 0.05), Color(0.80, 0.14, 0.12), "fblr")
	b.box("flat", Vector3(x - 0.9, y + 1.3, z - 0.75), Vector3(0.75, 0.05, 0.75), steel, "fblrtd"); b.xf = Transform3D(Basis(Vector3.RIGHT, 0.72), Vector3(x - 0.9, y + 0.76, z + 0.36)); b.box("gloss", Vector3.ZERO, Vector3(0.62, 0.04, 1.75), Color(0.12, 0.40, 0.85), "fblrtd"); for sx in [-0.33, 0.33]: b.box("gloss", Vector3(sx, 0.09, 0), Vector3(0.04, 0.2, 1.75), Color(0.12, 0.40, 0.85), "fblrtd")
	b.xf = Transform3D(); for i in 4: b.box("metal", Vector3(x - 0.9, y + 0.3 + i * 0.28, z - 1.14), Vector3(0.68, 0.04, 0.04), steel, "fblrtd")
	for sx in [0.35, 1.65]: for sz in [-0.7, 0.7]: b.box("metal", Vector3(x + sx, y + 1.05, z + sz * 0.6), Vector3(0.05, 2.0, 0.05), Color(0.14, 0.42, 0.24), "fblr")
	b.box("metal", Vector3(x + 1.0, y + 2.02, z), Vector3(1.4, 0.06, 0.06), Color(0.14, 0.42, 0.24), "fblrtd"); for sx in [0.78, 1.22]: b.box("metal", Vector3(x + sx, y + 1.25, z), Vector3(0.015, 1.5, 0.015), Color(0.3, 0.3, 0.3), "fblr")
	b.box("wood", Vector3(x + 1.0, y + 0.52, z), Vector3(0.5, 0.04, 0.2), Color(0.5, 0.3, 0.14), "fblrtd"); F._mesh(s, b)

# --- basketball -----------------------------------------------------------------------------------------------------
static func make_court(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); b.box("concrete", Vector3(0, y - 0.14, 0), Vector3(9.4, 0.4, 11.4), Color(0.16, 0.34, 0.42), "fblrt"); var t := y + 0.066
	for q in [[0, -5.4, 9.0, 0.06], [0, 5.4, 9.0, 0.06], [0, -0.2, 3.6, 0.06]]: b.box("flat", Vector3(q[0], t, q[1]), Vector3(q[2], 0.004, q[3]), Color.WHITE, "t")
	for q in [[-4.5, 0, 10.8], [4.5, 0, 10.8], [-1.8, -2.8, 5.2], [1.8, -2.8, 5.2]]: b.box("flat", Vector3(q[0], t, q[1]), Vector3(0.06, 0.004, q[2]), Color.WHITE, "t")
	for i in 20: var a := PI * i / 20.0; var c := PI * (i + 1) / 20.0; b.quad("flat", Vector3(cos(a) * 1.83, t, -0.2 + sin(a) * 1.83), Vector3(cos(a) * 1.77, t, -0.2 + sin(a) * 1.77), Vector3(cos(c) * 1.77, t, -0.2 + sin(c) * 1.77), Vector3(cos(c) * 1.83, t, -0.2 + sin(c) * 1.83), Color.WHITE)
	b.lathe("metal", Vector3(0, y, -5.75), [Vector2(0.09, 0), Vector2(0.08, 3.6)], 10, Color(0.12, 0.14, 0.18)); b.box("metal", Vector3(0, y + 3.35, -5.3), Vector3(0.08, 0.08, 0.9), Color(0.12, 0.14, 0.18), "fblrtd"); b.box("signpaint", Vector3(0, y + 3.45, -4.85), Vector3(1.8, 1.05, 0.05), Color(0.94, 0.95, 0.96), "fblrtd")
	for q in [[0, 3.10, 0.60, 0.04], [0, 3.55, 0.60, 0.04]]: b.box("flat", Vector3(q[0], y + q[1], -4.82), Vector3(q[2], q[3], 0.006), Color(0.80, 0.08, 0.06), "f")
	for x in [-0.3, 0.3]: b.box("flat", Vector3(x, y + 3.325, -4.82), Vector3(0.04, 0.49, 0.006), Color(0.80, 0.08, 0.06), "f")
	for i in 16: var a := i * TAU / 16; var c := (i + 1) * TAU / 16; var A := Vector3(cos(a) * 0.23, y + 3.05, -4.58 + sin(a) * 0.23); var C := Vector3(cos(c) * 0.23, y + 3.05, -4.58 + sin(c) * 0.23); b.box("metal", (A + C) / 2, Vector3(0.10, 0.025, 0.10), Color(0.92, 0.32, 0.05), "fblrtd"); var lo := Vector3(cos((a + c) / 2) * 0.13, y + 2.62, -4.58 + sin((a + c) / 2) * 0.13); for e in [A, C]: b.quad("cloth", e, e + Vector3(0.012, 0, 0.012), lo + Vector3(0.012, 0, 0.012), lo, Color(0.95, 0.95, 0.95)); b.quad("cloth", lo, lo + Vector3(0.012, 0, 0.012), e + Vector3(0.012, 0, 0.012), e, Color(0.95, 0.95, 0.95))
	F._mesh(s, b); var fl := StaticBody3D.new(); fl.collision_layer = 1; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(9.4, 0.4, 11.4); cs.shape = bx; fl.add_child(cs); s.add_child(fl); fl.position.y = y - 0.14; F._sign(s, "Basketball: everybody plays", 5.4, 3.0, -PI / 2, 2.8)
	for q in [[-2.6, 1.0, "ready"], [2.4, 1.6, "clap"], [3.2, -2.4, "watch"]]: var m := F._man(s, q[0], q[1], PI, ["man_tee", "woman_kurta", "man_tee"][int(q[0] > 0) + int(q[0] > 3)], q[2], 0, {"top": Color(0.90, 0.40, 0.06)}); m.position.y = y + 0.06
	F._voice(s, s.folk[0], "Pass! Pass! I am free!|Board first, then the ring.|Winner stays, loser buys juice."); F._spot(s, 0, 0.6, "Five free throws", func(): _throw(F, s, y), [6, 22])
static func _throw(F: Fair, s: Fair.Site, y: float) -> void:
	F.main.play.begin("hoops", []); if not F.main.play.on: return
	F.main.player.global_position = s.to_global(Vector3(0, y + 0.08, 0.2)); F.main.life.busy.at = F.main.player.global_position; F.main.life.busy.yaw = PI; F.main.life._hold_player(); F.main.around.ring = s.to_global(Vector3(0, y + 3.05, -4.58))
var ring := Vector3.ZERO
## The ball flies in a real arc: in, or off the rim.
func shot(ok: bool) -> void:
	var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.24; sm.radial_segments = 16; sm.rings = 8; b.mesh = sm; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.86, 0.36, 0.08); m.roughness = 0.8; b.material_override = m; add_child(b); var a: Vector3 = main.player.global_position + Vector3(0, 2.1, 0); var to := ring + (Vector3.ZERO if ok else Vector3(0.24, 0.08, 0.1)); var T := 0.95; var v := (to - a) / T + Vector3.UP * 4.9 * T
	var t := b.create_tween(); t.tween_method(func(u: float): b.global_position = a + v * u + Vector3.DOWN * 4.9 * u * u, 0.0, T, T); var v2 := Vector3(0, -2.0, 0) if ok else Vector3(1.6, 1.6, 1.2); var low: float = ring.y - (main.player.global_position.y + 0.12); var T2 := (v2.y + sqrt(v2.y * v2.y + 19.6 * low)) / 9.8
	t.tween_callback(func(): Sfx.at("ball", to, -4)); t.tween_method(func(u: float): b.global_position = to + v2 * u + Vector3.DOWN * 4.9 * u * u, 0.0, T2, T2); t.tween_callback(func(): Sfx.at("ball", b.global_position, -8, 0.8)); t.tween_interval(0.8); t.tween_callback(b.queue_free)
