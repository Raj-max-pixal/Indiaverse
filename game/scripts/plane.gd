class_name Aeroplane extends Vehicle
## Aeroplanes that fly on speed, lift, drag and gravity: too slow and the wing lets go, too fast a touchdown and it ends in hospital.
const DATA := {     # stall speed, lift-off speed, top speed in m/s, thrust, steepest bank, how fast it pitches and rolls, half wing span, gear height
	"plane": {"vs": 21.0, "vr": 25.0, "top": 74.0, "a": 4.2, "bank": 1.05, "pr": 0.55, "rr": 1.7, "wing": 7.4, "g": 1.0, "name": "small plane"},
	"airliner": {"vs": 60.0, "vr": 70.0, "top": 190.0, "a": 3.4, "bank": 0.58, "pr": 0.20, "rr": 0.62, "wing": 17.7, "g": 1.7, "name": "airliner"},
}
var d: Dictionary
var thr := 0.0
var pitch := 0.0
var roll := 0.0
var flying := false
var flaps := 0.0
var gear := 1.0
var vy := 0.0
var auto := ""                       # "takeoff": flown for passengers
var stalled := false
var hint := ""
var _sink := 0.0
var _parts := {}
var _gust := 0.0
var _smoke: CPUParticles3D
var _strobe: OmniLight3D
var _t := 0.0

static func make_plane(k: String, xf: Transform3D) -> Aeroplane:
	var p := Aeroplane.new(); p.kind = k; p.spec = SPECS[k]; p.size = p.spec.size; p.d = DATA[k]; p.transform = xf; p.home = xf; p._model = Vehicle.model(k, Color.WHITE, false); p.add_child(p._model); return p
func _ready() -> void:
	super(); add_to_group("planes"); _engine.unit_size = 14 if kind == "plane" else 30; _engine.max_distance = 700; _engine.volume_db = -8
	for n in ["prop", "fan_l", "fan_r", "gear", "flap_l", "flap_r"]: var q := _model.find_child(n, true, false); if q: _parts[n] = q; q.set_meta("b", q.transform)
	for m in _model.find_children("*", "MeshInstance3D", true, false): m.visibility_range_end = 2600.0
	_strobe = OmniLight3D.new(); _strobe.position = Vector3(0, size.y + 0.6, 0); _strobe.light_color = Color(1, 0.25, 0.15); _strobe.omni_range = 16; _strobe.light_energy = 0; add_child(_strobe); _lamp.position = Vector3(0, 1.4, size.z / 2 - 1.0); _lamp.spot_range = 90; _lamp.light_energy = 9; _pose(0)
## Ground under an aeroplane, also outside the detailed square.
static func ground(p: Vector3) -> float:
	var P := World.P; if absf(p.x) < P.R and absf(p.z) < P.R: return P.height(p.x, p.z)
	var F: float = P.head.far; var n := int(P.head.far_n); var g := 2 * F / (n - 1); var u := clampf((p.x + F) / g, 0, n - 1.001); var w := clampf((p.z + F) / g, 0, n - 1.001); var i := int(u); var j := int(w); u -= i; w -= j
	return lerpf(lerpf(P.far[j * n + i], P.far[j * n + i + 1], u), lerpf(P.far[(j + 1) * n + i], P.far[(j + 1) * n + i + 1], u), w)
static func limit() -> float: return float(World.P.head.far) * 0.90
func height() -> float: return global_position.y - maxf(ground(global_position), 0.0 if World.P.sea else -999.0)
func forward() -> Vector3: return Vector3(sin(rotation.y) * cos(pitch), sin(pitch), cos(rotation.y) * cos(pitch))
## In the air at once: used when arriving over a place.
func launch_at(p: Vector3, yaw: float, v: float, down := 0.0) -> void: global_position = p; rotation.y = yaw; speed = v; flying = true; thr = 0.42; pitch = -down; roll = 0; gear = 1.0; flaps = 0.5; _sink = 0; stalled = false; reset_physics_interpolation()
func _physics_process(dt: float) -> void:
	_t += dt; var on := driver != null or auto != ""; _strobe.light_energy = 5.0 if on and fmod(_t, 1.1) < 0.08 else 0.0
	if not on and not flying and absf(speed) < 0.05:
		if _engine.playing: _engine.stop(); _lamp.visible = false
		return
	var G := GameInput; var mv := G.move_vector() if driver and auto == "" else Vector2.ZERO; if driver and auto == "": mv.x = G.steer()
	if Settings.v.get("invert_plane", false): mv.y = -mv.y
	if auto == "takeoff": thr = move_toward(thr, 1.0, dt * 0.5); mv.y = 0.55 if speed > d.vr and pitch < 0.20 else (-0.2 if pitch > 0.22 else 0.0)
	elif driver: thr = clampf(thr + (float(G.held("sprint")) - float(G.held("crouch"))) * 0.42 * dt, 0, 1)
	else: thr = 0.0 if not flying else 0.3
	if driver and G.just("horn"): Sfx.play("horn_bus", -6)
	if not _engine.playing: _engine.play()
	_engine.pitch_scale = (0.8 + 0.9 * thr if kind == "plane" else 0.6 + 1.1 * thr) + 0.1 * speed / d.top; _engine.volume_db = lerpf(-16, -5, thr); _lamp.visible = driver != null and World.night > 0.3
	flaps = move_toward(flaps, clampf(1.6 - speed / (d.vs * 1.35), 0, 1) if on else 0.0, dt * 0.3); gear = move_toward(gear, 0.0 if flying and height() > 55 and (vy > -1 or height() > 230) and kind == "airliner" else 1.0, dt * 0.35)
	var vs: float = d.vs * (1.0 - 0.14 * flaps); var drag: float = d.a * pow(speed / d.top, 2) * (1.0 + 0.5 * flaps + 0.35 * gear * float(kind == "airliner")); var old := global_position; hint = ""
	if not flying: _roll_on(dt, mv, drag)
	else: _fly(dt, mv, drag, vs)
	_pose(dt); if not is_inside_tree(): return
	if flying or speed > 6: _touch(old)
func _roll_on(dt: float, mv: Vector2, drag: float) -> void:
	var brake: bool = driver != null and (GameInput.held("jump") or driver.want_out); var rough: float = 0.0 if _paved() else 1.6; speed += (d.a * thr - drag - (0.22 + rough if speed > 0.1 else 0.0) - (7.0 if brake else 0.0) - (1.8 if thr < 0.03 else 0.0)) * dt; speed = maxf(speed, 0.0); if brake: thr = move_toward(thr, 0, dt)
	rotation.y -= mv.x * dt * clampf(speed / 5.0, 0, 1) * (0.62 if speed < 12 else lerpf(0.4, 0.10, clampf((speed - 12) / 50.0, 0, 1))) * (0.7 if kind == "airliner" else 1.0)
	pitch = move_toward(pitch, 0.16 if speed > d.vr * 0.93 and mv.y > 0.15 else 0.0, d.pr * 0.55 * dt); roll = move_toward(roll, 0, dt); var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); global_position += f * speed * dt; global_position.y = ground(global_position) + (0.05 if _paved() else 0.0); vy = 0
	if driver and auto == "": hint = "Hold [SHIFT] for full power" if thr < 0.6 and speed < 8 else ("Pull up now: hold [S]" if speed > d.vr else ("Faster... lift off at %d km/h" % roundi(d.vr * 3.6) if thr > 0.5 else "[A] [D] steer   [SPACE] brake   [SHIFT] power"))
	if pitch > 0.07 and speed > d.vr: flying = true; _sink = 0; Sfx.play("swing", -14, 0.5)
	if Sea.depth(global_position) > 0.5: crash("The plane ran into the water.")
func _fly(dt: float, mv: Vector2, drag: float, vs: float) -> void:
	_gust = lerpf(_gust, randf_range(-1, 1), dt * 1.5); stalled = speed < vs
	if stalled: pitch = move_toward(pitch, -0.42, dt * 0.55); _sink = move_toward(_sink, 13.0, dt * 7); hint = "Too slow! Nose down [W] and full power [SHIFT]"
	else: pitch += mv.y * d.pr * dt; _sink = move_toward(_sink, maxf(0.0, vs * 1.22 - speed) * 0.32 + (1.0 - cos(roll)) * 7.0, dt * 5)
	pitch = clampf(pitch, -0.9, 0.62 if kind == "plane" else 0.36); if absf(mv.y) < 0.05 and not stalled: pitch = move_toward(pitch, clampf(pitch, -0.10, 0.12), dt * 0.09)
	roll = move_toward(roll, mv.x * d.bank, d.rr * dt * (1.0 if absf(mv.x) > 0.05 else 0.7)); rotation.y -= 9.8 * tan(roll) / maxf(speed, 20.0) * (1.0 if kind == "plane" else 2.2) * dt
	speed = maxf(speed + (d.a * thr - drag - 9.8 * sin(pitch) * 0.62 - (0.35 if thr < 0.05 else 0.0)) * dt, d.vs * 0.5); velocity = forward() * speed + Vector3.DOWN * _sink + Vector3.UP * _gust * 0.25; vy = velocity.y; global_position += velocity * dt
	var L := limit(); var c := Vector2(global_position.x, global_position.z)
	if maxf(absf(c.x), absf(c.y)) > L and auto == "":          # the edge of the scenery: come round gently
		var want := atan2(-c.x, -c.y); var off := wrapf(want - rotation.y, -PI, PI); rotation.y += clampf(off, -1, 1) * dt * 0.7; roll = move_toward(roll, clampf(-off, -1, 1) * d.bank * 0.8, dt * 1.5); hint = "Turning back: this is the edge of the area"
	if global_position.y > 1500: pitch = move_toward(pitch, -0.05, dt * 0.3)
	var g := ground(global_position); var wet := World.P.sea and g < -0.3
	if global_position.y <= maxf(g, 0.0 if wet else -99.0) + 0.04:
		if wet: crash("The plane came down in the sea."); return
		var hard := -vy; if hard > (6.5 if kind == "plane" else 5.5): crash("That was a crash landing: %d km/h downwards." % (hard * 3.6)); return
		if absf(roll) > 0.42 or pitch < -0.16: crash("A wing or the nose touched the ground first."); return
		global_position.y = g; flying = false; vy = 0; Sfx.play("hit", -14 if hard < 2.5 else -4, 0.6); if driver and auto == "": GameState.toast.emit("Butter landing!" if hard < 1.2 else ("Good landing" if hard < 3 else "Hard landing"), "Touchdown at %d km/h, %.1f m/s down. Hold SPACE to brake." % [speed * 3.6, hard]); get_tree().call_group("life", "landed", self, hard, _paved())
	elif driver and hint == "": hint = _guide()
func _paved() -> bool:
	for r in World.P.head.get("runways", []): if Geometry2D.get_closest_point_to_segment(Vector2(global_position.x, global_position.z), Vector2(r.a[0], r.a[2]), Vector2(r.b[0], r.b[2])).distance_to(Vector2(global_position.x, global_position.z)) < r.w / 2 + 6: return true
	return World.P.on_road(global_position, 1.0) if not flying else false
## Help towards the runway: too high, too low, left or right of the line.
func _guide() -> String:
	var best := ""; var bd := INF; var p := Vector2(global_position.x, global_position.z); var f := Vector2(sin(rotation.y), cos(rotation.y))
	for r in World.P.head.get("runways", []):
		for q in [[r.a, r.b], [r.b, r.a]]:
			var a := Vector2(q[0][0], q[0][2]); var t := (Vector2(q[1][0], q[1][2]) - a).normalized(); var back := -(p - a).dot(t); var side := (p - a).dot(Vector2(-t.y, t.x)); if back < 150 or f.dot(t) < 0.8 or absf(side) > back * 0.45 or back > bd: continue
			bd = back; var h: float = global_position.y - q[0][1]; var ideal := (back + 250) * 0.0524; var up := "a bit high: less power" if h > ideal * 1.4 + 12 else ("too low: more power" if h < ideal * 0.6 - 6 else "on the glide path"); best = "Runway %s in %.1f km, %s%s" % [r.n, back / 1000.0, up, "" if absf(side) < 25 + back * 0.03 else (", steer left" if side > 0 else ", steer right")]
	return best
func _touch(old: Vector3) -> void:
	var sp := get_world_3d().direct_space_state; var up := Vector3.UP * (size.y * 0.45); var f := forward(); var side: Vector3 = Basis(Vector3.UP, rotation.y).x * d.wing * 0.8 * cos(roll)
	for o: Vector3 in [Vector3.ZERO, side, -side]:
		var q := PhysicsRayQueryParameters3D.create(old + up + o, global_position + up + o + f * (size.z * 0.42 if o == Vector3.ZERO else 2.0), 16); var r := sp.intersect_ray(q); if r.is_empty(): continue
		if speed > 13: crash("The plane hit a building.")
		else: speed = 0; global_position = old
		return
func crash(why: String) -> void:
	Sfx.play("hit", 2, 0.45); var at := global_position; speed = 0; flying = false; thr = 0; auto = ""; pitch = 0; roll = 0
	var s := CPUParticles3D.new(); s.amount = 70; s.lifetime = 3.0; s.one_shot = true; s.explosiveness = 0.55; s.direction = Vector3.UP; s.spread = 60; s.initial_velocity_min = 2; s.initial_velocity_max = 9; s.gravity = Vector3(0, 1.5, 0); s.scale_amount_min = 2; s.scale_amount_max = 6; s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; s.emission_sphere_radius = 3
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.14, 0.13, 0.13, 0.55); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Boat._dot(); var qm := QuadMesh.new(); qm.material = m; s.mesh = qm; get_parent().add_child(s); s.global_position = at; s.emitting = true; get_tree().create_timer(6.0).timeout.connect(s.queue_free)
	var who := driver; global_transform = home; reset_physics_interpolation(); _pose(0); if who: who._hurt = 0; get_tree().call_group("life", "hospital", why)
func _pose(dt: float) -> void:
	_model.transform = Transform3D(Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll), Vector3.ZERO)
	if _parts.has("prop"): _parts.prop.rotate_z((6.0 + 40.0 * thr) * dt * float(_engine.playing))
	for k in ["fan_l", "fan_r"]: if _parts.has(k): _parts[k].rotate_z((5.0 + 30.0 * thr) * dt * float(_engine.playing))
	if _parts.has("gear"): var b: Transform3D = _parts.gear.get_meta("b"); _parts.gear.transform = b.translated(Vector3.UP * (1.0 - gear) * 1.9); _parts.gear.visible = gear > 0.04
	for k in ["flap_l", "flap_r"]: if _parts.has(k): var b: Transform3D = _parts[k].get_meta("b"); _parts[k].transform = b * Transform3D(Basis(Vector3.RIGHT, 0.55 * flaps), Vector3(0, -0.10, -0.35) * flaps)
func heading_text() -> String: var a := fposmod(180.0 - rad_to_deg(rotation.y), 360.0); return "%03d° %s" % [a, ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][int(fposmod(a + 22.5, 360) / 45)]]

# --- where they stand -----------------------------------------------------------
## The better end of the longest runway: [start, yaw, unit vector, runway]. toward = also usable for landing on that end.
static func strip(P: Place) -> Array:
	var best: Dictionary = {}; var bl := 0.0; for r in P.head.get("runways", []): var l := Vector2(r.a[0] - r.b[0], r.a[2] - r.b[2]).length(); if l > bl: bl = l; best = r
	if best.is_empty(): return []
	var out := []; var low := INF
	for q in [[best.a, best.b], [best.b, best.a]]:
		var a := Vector3(q[0][0], q[0][1], q[0][2]); var b := Vector3(q[1][0], q[1][1], q[1][2]); var t := (b - a) * Vector3(1, 0, 1); t = t.normalized(); var h := 0.0; for k in range(1, 9): h = maxf(h, ground(b + t * 450.0 * k) - k * 18.0)
		if h < low: low = h; out = [a, atan2(t.x, t.z), t, best, b]
	return out
static func park(P: Place) -> Array:             # [kind, transform]
	var s := strip(P); if s.is_empty(): return []
	var t: Vector3 = s[2]; var n := t.cross(Vector3.UP); var out := []; var used: Array[Vector3] = []; var r := RandomNumberGenerator.new(); r.seed = hash(P.id); var a: Vector3 = s[0]
	for k in ["airliner", "plane", "plane", "airliner", "airliner"]:
		var big: bool = k == "airliner"
		for i in 400:
			if P.apron.is_empty(): break
			var q := P.apron[r.randi() % P.apron.size()]; var off := absf((q - a).dot(n)); if off < (78 if big else 52) or off > 900: continue
			if used.any(func(u): return u.distance_to(q) < (46 if big else 34)): continue
			var c := P.chunk_of(q); var hit := 0; for x in range(-1, 2): for z in range(-1, 2): if P.has_chunk(c + Vector2i(x, z)): hit += P.corners_near(c + Vector2i(x, z), Vector2(q.x, q.z), 27.0 if big else 15.0)
			if hit > 0 or P.on_road(q, 22.0 if big else 12.0): continue
			var y := atan2(-signf((q - a).dot(n)) * n.x, -signf((q - a).dot(n)) * n.z); q.y = P.height(q.x, q.z); used.append(q); out.append([k, Transform3D(Basis(Vector3.UP, y), q)]); break
	if out.filter(func(q): return q[0] == "plane").is_empty(): var q: Vector3 = a + t * 90.0 + n * (s[3].w / 2 + 26); q.y = P.height(q.x, q.z); out.append(["plane", Transform3D(Basis(Vector3.UP, s[1]), q)])
	if out.filter(func(q): return q[0] == "airliner").is_empty(): var q: Vector3 = a + t * 170.0 - n * (s[3].w / 2 + 40); q.y = P.height(q.x, q.z); out.append(["airliner", Transform3D(Basis(Vector3.UP, s[1]), q)])
	return out
