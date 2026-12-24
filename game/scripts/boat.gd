class_name Boat extends Vehicle
## Everything that floats: beach boats, water scooters, passenger launches, houseboats and surfboards.
## The hull is carried by the same waves that are drawn, runs aground on real shallows and leaves a wake.
const G := 9.8
var route := PackedVector3Array()    # a crew follows these points; empty when nobody is aboard
var pause := 0.0
var riding := false                  # surfing: up on the board, on a wave
var ride_t := 0.0
var ride_m := 0.0
var air_t := 0.0
var top_v := 0.0
var points := 0.0
var aground := false
var moored := Vector3.INF
var _to := 0
var _vy := 0.0
var _v := Vector3.ZERO               # surfboard: velocity over the water
var _lost := 0.0
var _crew: Array[CharacterRig] = []
var _wake := MeshInstance3D.new()
var _trail: Array = []               # [position, direction, strength, age]
var _spray: CPUParticles3D
var _prop: Node3D
var _drop := 0.0
static var _wm: ShaderMaterial

static func launch(k: String, xf: Transform3D, tint := Color.WHITE) -> Boat:
	var b := Boat.new(); b.kind = k; b.spec = SPECS[k]; b.size = b.spec.size; b.transform = xf; b.home = xf; b._model = Vehicle.model(k, tint); b.add_child(b._model); b.moored = xf.origin; return b
func _ready() -> void:
	super(); add_to_group("boats"); _lamp.light_energy = 3.0; _prop = _model.find_child("prop", true, false)
	for m in _model.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 420.0 if kind != "ferry" else 900.0
	if not _wm: _wm = Mats.shader("shader_type spatial; render_mode cull_disabled, depth_draw_never, shadows_disabled; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; varying vec3 w; void vertex(){ w=VERTEX; } void fragment(){ float e=abs(UV.x*2.0-1.0); float n=texture(noise,w.xz*0.55).g*0.55+texture(noise,w.xz*1.7).r*0.45; float s=COLOR.a; float edge=smoothstep(0.55,0.85,e)*smoothstep(1.0,0.90,e); float mid=smoothstep(0.55,0.0,e)*UV.y; ALBEDO=vec3(0.88,0.93,0.94); ROUGHNESS=0.85; SPECULAR=0.2; ALPHA=s*clamp((edge*0.9+mid)*smoothstep(0.46-0.16*s,0.60,n+0.12*mid),0.0,1.0)*0.85; }", {"noise": Mats.tex("noise.png")}); _wm.render_priority = 1
	_wake.mesh = ImmediateMesh.new(); _wake.material_override = _wm; _wake.top_level = true; _wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _wake.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_wake); _wake.global_transform = Transform3D.IDENTITY
	_spray = CPUParticles3D.new(); _spray.amount = 130; _spray.lifetime = 0.7; _spray.emitting = false; _spray.local_coords = false; _spray.direction = Vector3(0, 1, -0.6); _spray.spread = 38; _spray.initial_velocity_min = 1.5; _spray.initial_velocity_max = 4.2; _spray.gravity = Vector3(0, -9, 0); _spray.scale_amount_min = 0.5; _spray.scale_amount_max = 1.6
	var q := QuadMesh.new(); q.size = Vector2(0.055, 0.055); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.albedo_color = Color(0.92, 0.96, 0.97, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = _dot(); q.material = m; _spray.mesh = q; _spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _spray.emission_box_extents = Vector3(size.x * 0.4, 0.05, 0.2); _spray.position = Vector3(0, 0.1, -size.z * (0.45 if kind in ["jetski", "surf"] else -0.28)); add_child(_spray)
static var _dt: GradientTexture2D
static func _dot() -> Texture2D:
	if not _dt: _dt = GradientTexture2D.new(); _dt.width = 32; _dt.height = 32; _dt.fill = GradientTexture2D.FILL_RADIAL; _dt.fill_from = Vector2(0.5, 0.5); _dt.fill_to = Vector2(0.5, 0.0); _dt.gradient = Gradient.new(); _dt.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return _dt
func crew(seats: Array, sd: int) -> void:
	for i in seats.size():
		var g := RandomNumberGenerator.new(); g.seed = sd + i * 77; var L: String = "man_shirt" if i == 0 or kind == "boat" else ["man_shirt", "woman_kurta", "woman_sari", "man_veshti", "man_tee", "woman_tee"][g.randi() % 6]; var c := {"skin": Npc.SKINS[g.randi() % 4]}
		for k in Npc.LOOKS[L]: c[k] = Npc.LOOKS[L][k][g.randi() % Npc.LOOKS[L][k].size()]
		var r := CharacterRig.make(L, c); _model.add_child(r); r.position = seats[i][0]; r.rotation.y = seats[i][1]; r.sit = seats[i][2]; r.mesh.visibility_range_end = 130; r.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _crew.append(r); r.animate(0.1)
func dismiss() -> void:
	route = PackedVector3Array(); for c in _crew: c.queue_free()
	_crew.clear()
func boarded() -> void:                   # the player takes the helm
	if route.size() > 0: dismiss()
	riding = false; points = 0; ride_t = 0; ride_m = 0; top_v = 0; _v = Vector3.ZERO
func water() -> float: return Sea.height(global_position)
## Rider placement follows the rocking hull.
func seat() -> Transform3D: return Transform3D(_model.basis * Vehicle.seat_xf(kind).basis, _model.basis * Vehicle.seat_xf(kind).origin + _model.position)

func _physics_process(dt: float) -> void:
	var eye := get_viewport().get_camera_3d(); var far := eye.global_position.distance_squared_to(global_position) if eye else 0.0
	if not driver and far > 90000 and route.is_empty(): return
	if kind == "surf" and driver: _surf(dt)
	else: _sail(dt)
	_tilt(dt); _foam(dt, far)
	if _crew.size() > 0 and far < 12000: for c in _crew: c.animate(dt)

func _sail(dt: float) -> void:
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var th := 0.0; var st := 0.0
	if driver:
		th = GameInput.throttle() if not driver.want_out else 0.0; st = GameInput.steer()
		if GameInput.just("horn"): Sfx.play("horn_bus" if kind in ["ferry", "houseboat"] else "horn_auto", -8, 0.8)
	elif route.size() > 0:
		pause -= dt; var goal := route[_to]; var to := goal - global_position; to.y = 0
		if to.length() < size.z * 0.6 + 4: _to = (_to + 1) % route.size(); if kind == "ferry" and _to in [1, route.size() / 2 + 1]: pause = 14.0
		var a := angle_difference(rotation.y, atan2(to.x, to.z)); st = clampf(-a * 1.6, -1, 1); th = 0.0 if pause > 0 else (0.55 if absf(a) < 0.7 else 0.25)
		for b in get_tree().get_nodes_in_group("boats"): if b != self: var d: Vector3 = b.global_position - global_position; if d.length() < size.z + 9 and d.dot(f) > 0: st += 0.8 * signf(d.dot(f.cross(Vector3.UP)) + 0.01) * -1.0; th *= 0.5
		var pl := get_tree().get_first_node_in_group("player") as Node3D; if pl: var d := pl.global_position - global_position; if d.length() < size.z / 2 + 7 and d.dot(f) > 0 and absf(d.dot(f.cross(Vector3.UP))) < size.x: th = 0
	var run := driver != null or route.size() > 0
	if run and spec.engine != "":
		if not _engine.playing: _engine.play()
	elif _engine.playing: _engine.stop()
	_engine.pitch_scale = (0.55 if kind != "jetski" else 0.9) + absf(speed) / spec.top * 0.9 + absf(th) * 0.15; _lamp.visible = run and World.night > 0.35
	var dp := Sea.depth(global_position); var ahead := Sea.depth(global_position + f * signf(speed + th * 0.1) * (size.z * 0.42)); aground = dp < spec.draft
	var top: float = spec.top if not aground else 1.6
	if absf(th) > 0.05: speed = move_toward(speed, top * th * (1.0 if th > 0 else 0.35), spec.acc * dt)
	else: speed = move_toward(speed, 0, (0.9 if not aground else 5.0) * dt)
	if ahead < 0.12: speed = move_toward(speed, 0, 30 * dt); if absf(speed) < 0.3: speed = 0
	if driver and driver.want_out: speed = move_toward(speed, 0, 7 * dt)
	var way := clampf(absf(speed) / 3.0, 0.0, 1.0); _steer = lerpf(_steer, -st * way, 1 - exp(-3 * dt)); rotation.y += _steer * spec.steer * dt * (1.0 if speed >= 0 else -1.0)
	_v = _v.lerp(f * speed, 1 - exp(-(2.2 if kind == "jetski" else 3.0) * dt)); velocity = Vector3(_v.x, 0, _v.z)
	if not run and not aground and moored != Vector3.INF: var m := moored - global_position; m.y = 0; velocity += m.limit_length(2.0) * 0.4      # an anchor rope
	var y := global_position.y; move_and_slide(); global_position.y = y
	for i in get_slide_collision_count(): var n := get_slide_collision(i).get_normal(); if absf(speed) > 3 and absf(n.dot(f)) > 0.4: speed *= -0.2; Sfx.at("hit", global_position, -4, 0.6); break
	if driver: _run_over(f); moored = global_position
	global_position = World.clamp_pos(global_position)
	if _prop: _prop.rotate_object_local(Vector3.BACK, speed * 2.5 * dt)

## On a surfboard the wave is the engine: gravity pulls the board down the face while the water carries it on.
func _surf(dt: float) -> void:
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var th := GameInput.throttle(); var st := GameInput.steer(); var p := global_position; var dp := Sea.depth(p); aground = dp < 0.25; var wy := Sea.height(p); var up := p.y - wy > 0.12
	var sl := Sea.slope(p); var v := Vector3(_v.x, 0, _v.z); var sp := v.length()
	if not up:
		var pull := -sl * G * 1.25; if not riding: pull = pull.limit_length(5.0)
		v += pull * dt; if not riding and th > 0.05: v += f * 3.4 * th * dt
		v -= v.normalized() * minf(sp, (0.040 * sp * sp + (0.16 if riding else 0.75) * sp + (0.6 * sp if th < -0.1 else 0.0)) * dt)
		var side := v - f * v.dot(f); v -= side * (1 - exp(-(3.2 if riding else 2.0) * dt)); if riding and side.length() > 0.5: v += f * side.length() * 0.55 * dt      # carving keeps the speed
	rotation.y += -st * (2.3 if riding else 1.5) * dt * (1.6 if up else 1.0); _steer = lerpf(_steer, -st, 1 - exp(-6 * dt))
	if aground: v = v.move_toward(Vector3.ZERO, 6 * dt)
	if Sea.depth(p + f * 1.2) < 0.08: v = v.move_toward(Vector3.ZERO, 20 * dt)
	_v = v; speed = v.dot(f); velocity = v; var y := p.y; move_and_slide(); global_position.y = y; global_position = World.clamp_pos(global_position)
	var face := sl.length(); var had := riding
	if not riding and sp > 4.2 and face > 0.10 and v.dot(-sl) > 0: riding = true; ride_t = 0; ride_m = 0; points = 0; top_v = 0; Sfx.play("jump", -6)
	if riding:
		ride_t += dt; ride_m += sp * dt; top_v = maxf(top_v, sp); points += dt * (6.0 + sp * 1.5 + absf(_steer) * sp * 1.2) * (0.5 + minf(face, 0.5) * 2.0); _lost = _lost + dt if sp < 2.4 or face < 0.03 and sp < 3.2 else 0.0
		if up: air_t += dt
		elif air_t > 0.0: if air_t > 0.35: points += air_t * 220; Sfx.play("splash", -4); if v.length() > 2 and absf(f.dot(v.normalized())) < 0.45: _wipe(); return
		if not up: air_t = 0
		if GameInput.just("jump") and not up and sp > 4: _vy = 3.6 + minf(sp * 0.22, 2.2); global_position.y += 0.15
		if _lost > 0.7 or aground: _end()
	elif had: pass
func _wipe() -> void: points *= 0.5; GameState.toast.emit("Wipe-out", "You landed sideways."); Sfx.play("splash", 0); _end(); var d := driver; if d: d.leave_vehicle()
func _end() -> void:
	riding = false; _lost = 0; if ride_t < 2.0: return
	var k := World.P.id + "/surf"; var pts := int(points); var rec: float = GameState.best.get(k, 0.0); if pts > rec: GameState.best[k] = float(pts)
	var pay := mini(pts / 10, 100); GameState.coins += pay; GameState.toast.emit("%d points%s" % [pts, ", your best here" if pts > rec else ""], "%.0f seconds, %.0f metres, top speed %.0f km/h. ₹%d for the show." % [ride_t, ride_m, top_v * 3.6, pay]); Sfx.play("complete", -6)

func _tilt(dt: float) -> void:
	var b := Basis(Vector3.UP, rotation.y); var p := global_position; var hz := size.z * 0.36; var hx := maxf(size.x * 0.4, 0.3); var h: Array[float] = []
	for o in [Vector3(0, 0, hz), Vector3(0, 0, -hz), Vector3(hx, 0, 0), Vector3(-hx, 0, 0)]: var q: Vector3 = p + b * o; h.append(maxf(Sea.height(q), World.P.height(q.x, q.z) + float(spec.keel)))
	var y := (h[0] + h[1] + h[2] + h[3]) / 4; if kind == "surf": y = maxf(Sea.height(p), World.P.height(p.x, p.z) + 0.08)
	if kind in ["surf", "jetski"] and driver:        # light craft can leave the water off a crest
		_vy -= G * dt; global_position.y += _vy * dt
		if global_position.y <= y: 
			if _vy < -4: _spray.restart(); Sfx.at("splash", p, -8)
			_vy = maxf(_vy, clampf((y - global_position.y) / dt, -2.0, 4.5 if kind == "jetski" else 2.5)); global_position.y = y
	else: global_position.y = lerpf(global_position.y, y, 1 - exp(-(6.0 if size.z > 5 else 10.0) * dt))
	var a := 1 - exp(-(3.0 if size.z > 5 else 9.0) * dt); var lift: float = clampf(speed / spec.top, 0, 1) * spec.get("lift", 0.0)
	_model.rotation.x = lerp_angle(_model.rotation.x, -atan2(h[0] - h[1], hz * 2) - lift, a); _model.rotation.z = lerp_angle(_model.rotation.z, atan2(h[2] - h[3], hx * 2) * (1.0 if kind != "surf" else 0.6) - _steer * clampf(absf(speed) / 8.0, 0, 1) * spec.get("bank", 0.1), a)

func _foam(dt: float, far: float) -> void:
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); var s := absf(_v.length()); var wet := not aground and global_position.y - water() < 0.4
	_spray.emitting = wet and s > (4.0 if kind != "surf" else 4.5) and far < 6000;
	for q in _trail: q[3] += dt
	while _trail.size() > 0 and _trail[0][3] > 5.0: _trail.pop_front()
	_drop -= dt; if wet and s > 1.2 and far < 40000 and _drop <= 0: _drop = 0.12; _trail.append([global_position - f * size.z * 0.42, f.cross(Vector3.UP), clampf(s / 8.0, 0.15, 1.0), 0.0])
	var im: ImmediateMesh = _wake.mesh; im.clear_surfaces(); if _trail.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _trail.size():
		var q: Array = _trail[i]; var g: float = 1.0 - q[3] / 5.0; var w: float = size.x * 0.5 + q[3] * (0.35 + 0.55 * q[2]); im.surface_set_color(Color(1, 1, 1, g * g * q[2] * (0.0 if i == 0 else 1.0)))
		for sd in [-1.0, 1.0]: var v: Vector3 = q[0] + q[1] * w * sd; v.y = Sea.height(v) + 0.05; im.surface_set_normal(Vector3.UP); im.surface_set_uv(Vector2(0.5 + sd * 0.5, g * g)); im.surface_add_vertex(v)
	im.surface_end()
