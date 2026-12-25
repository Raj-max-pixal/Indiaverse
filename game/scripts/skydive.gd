class_name Skydive extends Node3D
## Parachuting: a plane ride over the place, free fall, canopy flight and a landing score.
## Falling from anything high enough also starts it, so the backpack always holds a parachute.
enum { OFF, PLANE, FALL, CHUTE }
const G := 9.81
const HEIGHT := 950.0
const V_PLANE := 48.0
var state := OFF
var player: Player
var target := Vector3.INF            # landing mark, INF for a jump off a cliff or roof
var open := 0.0                      # canopy inflation, 0..1
var _plane: Node3D
var _chute: Node3D
var _prop: Node3D
var _dir := Vector3.FORWARD
var _t := 0.0
var _v := Vector3.ZERO               # wanted air velocity: x sideways bank, y sink, z forward
var _bank := 0.0
var _brake := 0.0
var _flare := 1.0
var _engine := AudioStreamPlayer3D.new()
var _mark := MeshInstance3D.new()
var _filled := false

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _engine.stream = Sfx.stream("engine_bus"); _engine.unit_size = 14; _engine.max_distance = 600; _engine.pitch_scale = 2.3; add_child(_engine)
	var b := MeshBuilder.new(); for i in 5: b.lathe("flat", Vector3(0, 0.02, 0), [Vector2(i * 2.0, 0.04), Vector2(i * 2.0 + 2.0, 0.04)], 40, [Color(0.95, 0.70, 0.05), Color(0.75, 0.06, 0.04), Color(0.96, 0.94, 0.88), Color(0.75, 0.06, 0.04), Color(0.96, 0.94, 0.88)][i])
	_mark.mesh = b.commit(); _mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_mark); _mark.hide()
func active() -> bool: return state != OFF
func height() -> float: return player.global_position.y - maxf(World.ground(player.global_position), World.water_level())

## An open, level spot near the start where nothing stands in the way.
func landing_spot() -> Vector3:
	var P := World.P; var c: Vector3 = get_parent().spawn_point(); var best := c; var bs := INF
	for r in [60.0, 100.0, 150.0, 210.0, 280.0]:
		for i in 20:
			var a: float = i * TAU / 20 + r; var q := P.clamp_pos(c + Vector3(cos(a), 0, sin(a)) * r); var h := P.height(q.x, q.z); var s: float = r * 0.02
			if h < World.water_level() + 0.4: continue
			for k in 8: var o := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * 9; s += absf(P.height(q.x + o.x, q.z + o.z) - h) * 2; if P.height(q.x + o.x, q.z + o.z) < World.water_level() + 0.3: s += 50
			s += _built(q, 14) * 8.0
			if s < bs: bs = s; best = Vector3(q.x, h, q.z)
	return best
func _built(q: Vector3, r: float) -> int:      # building corners within r, from the map itself, so it works for streets that are not loaded yet
	var P := World.P; var n := 0; var c := P.chunk_of(q); var w := Vector2(q.x, q.z)
	for x in range(-1, 2): for z in range(-1, 2):
		var k := c + Vector2i(x, z); if not P.has_chunk(k): continue
		n += P.corners_near(k, w, r)
	return n

func start() -> void:
	stop(); var P := World.P; target = landing_spot(); _mark.position = target; _mark.basis = Basis(Quaternion(Vector3.UP, P.normal(target.x, target.z))); _mark.show()
	if player.vehicle: player.leave_vehicle()
	player.resting = []; var a := deg_to_rad(P.head.look); _dir = Vector3(sin(a), 0, -cos(a)); var q := P.clamp_pos(target - _dir * 520); _dir = (Vector3(target.x, 0, target.z) - Vector3(q.x, 0, q.z)).normalized()
	_plane = Vehicle.model("plane"); add_child(_plane); _prop = _plane.find_child("prop", true, false); _plane.global_transform = Transform3D(Basis(Vector3.UP, atan2(_dir.x, _dir.z)), Vector3(q.x, target.y + HEIGHT, q.z)); _engine.play()
	state = PLANE; _t = 0; player.air = self; player._col.disabled = true; player.rig.visible = false; player.velocity = _dir * V_PLANE; player.cam.yaw = _plane.rotation.y + PI + 0.7; player.cam.pitch = -0.28; player.cam.fly(17, 2.2); _seat(); player.cam.snap(); GameState.toast.emit("Skydive", "Jump with SPACE. Land on the round mark.")
func _seat() -> void: player.global_position = _plane.global_position + Vector3.UP * 1.0
func jump() -> void:
	state = FALL; _t = 0; open = 0; player.air = self; player._col.disabled = false; player.rig.visible = true; player.cam.fly(4.6, 0.6); player.heading = atan2(_dir.x, _dir.z); player.rig.hold("")
	if _plane: player.global_position = _plane.global_transform * Vector3(1.7, 1.2, -0.95); player.velocity = _dir * V_PLANE * 0.8
	Sfx.play("swing", -4, 0.6)
## Called by the player after stepping off something high. Rooms stand far above the map, so in a room the height means nothing: no parachute there.
func drop() -> void:
	if player.air or indoors() or height() < 24.0: return
	target = Vector3.INF; _mark.hide(); player.cam.fly(4.6, 0.6); state = FALL; _t = 0; open = 0; player.air = self
func indoors() -> bool: return get_parent().life.room != null
## Lets go of the open parachute: the hero falls on, and near the ground simply drops the last bit. High up it can be opened again.
func cut() -> void:
	if state != CHUTE: return
	if _chute: _drift(_chute); _chute = null
	Sfx.play("chute", -8, 1.4); player.cam.fly(4.6, 0.6)
	if height() < 14.0: var v := player.velocity; stop(); player.velocity = v
	else: state = FALL; _t = 0; open = 0
## The empty canopy sails away and folds up.
func _drift(c: Node3D) -> void:
	c.reparent(get_parent()); var t := c.create_tween().set_parallel(); t.tween_property(c, "global_position", c.global_position + Vector3(6, 9, 4), 2.2); t.tween_property(c, "scale", Vector3(0.3, 0.15, 0.3), 2.2); t.chain().tween_callback(c.queue_free)
func deploy() -> void:
	if state != FALL or height() < 14 or indoors(): return
	state = CHUTE; _t = 0; open = 0; _flare = 1; _brake = 0; _chute = Vehicle.model("chute"); player.add_child(_chute); _chute.position = Vector3(0, 1.35, 0); player.cam.fly(9.5, 3.4); Sfx.play("chute", 0)
func stop() -> void:
	if _plane: _plane.queue_free(); _plane = null
	if _chute: _chute.queue_free(); _chute = null
	_engine.stop(); _mark.hide(); target = Vector3.INF; if state == OFF: return
	state = OFF; player.air = null; player._col.disabled = false; player.rig.visible = true; player.rig.act = ""; player.rig.position = Vector3.ZERO; player.rig.rotation = Vector3(0, player.heading, 0); player._fall_v = 0; player.cam.follow_player()

func _physics_process(dt: float) -> void:
	if _plane:
		_plane.global_position += _dir * V_PLANE * dt; _plane.rotation.z = 0.03 * sin(_t * 0.9); if _prop: _prop.rotate_z(38 * dt)
		_engine.global_position = _plane.global_position
		if state != PLANE and _plane.global_position.distance_to(player.global_position) > 1500: _plane.queue_free(); _plane = null; _engine.stop()
## One step of flight; the player hands over its own physics step while in the air.
func tick(dt: float) -> void:
	if indoors(): stop(); return
	if state == CHUTE and GameInput.just("vehicle"): cut(); return
	_t += dt; var g := GameInput; var mv := g.move_vector()
	if state == PLANE:
		_seat(); player.velocity = _dir * V_PLANE; var past := (_plane.global_position - target).dot(_dir)
		if g.just("jump") and _t > 0.6 or past > 420: jump()
		return
	var f := Vector3(sin(player.heading), 0, cos(player.heading)); var low := height(); var vy := player.velocity.y; var vf := Vector3(player.velocity.x, 0, player.velocity.z)
	if state == FALL:
		var dive := maxf(0, -mv.y); var flat := maxf(0, mv.y); var vt := 53.0 + 26.0 * dive - 9.0 * flat; vy -= G * dt; vy += G * minf(vy * vy / (vt * vt), 4.0) * dt
		player.heading -= mv.x * 1.5 * dt; vf = vf.lerp(f * (7.0 + 15.0 * dive - 9.0 * flat), 1 - exp(-0.9 * dt)); _bank = lerpf(_bank, mv.x * 0.45, 1 - exp(-4 * dt))
		if g.just("jump"): deploy()
		elif target != Vector3.INF and low < 170 and state == FALL: deploy(); GameState.toast.emit("Parachute opened", "The safety device opened it for you.")
	if state == CHUTE:
		open = minf(1, open + dt / 2.4); var e := smoothstep(0.0, 1.0, open); var want := clampf(mv.y, 0, 1); var fast := clampf(-mv.y, 0, 1); _brake = lerpf(_brake, want, 1 - exp(-3.5 * dt))
		if want > 0.5: _flare = maxf(0, _flare - dt * 0.45)      # pulling both brakes gives lift for two seconds, then the canopy only sinks
		else: _flare = minf(1, _flare + dt * 0.35)
		_bank = lerpf(_bank, mv.x * 0.55, 1 - exp(-2.2 * dt)); player.heading -= _bank * 1.9 * dt * e
		var sink := lerpf(5.0, 1.5 if _flare > 0 else 5.8, _brake) + 3.2 * fast + absf(_bank) * 3.0; var vt := 53.0 * pow(sink / 53.0, e); vy = lerpf(vy, -vt, 1 - exp(-3.2 * dt)); vf = vf.lerp(f * (9.0 + 4.5 * fast - 6.0 * _brake), 1 - exp(-1.1 * dt))
	player.velocity = Vector3(vf.x, vy, vf.z); var hit := Vector2(vf.x, vf.z).length(); player.move_and_slide(); var lim := World.clamp_pos(player.global_position); if lim != player.global_position: player.global_position = lim
	_pose(dt); if low < 70 and not _filled: _filled = true; get_parent().traffic.fresh = 2.5
	if low > 90: _filled = false
	if player.is_on_floor() or low < 0.12: _land(-vy, hit)
func _pose(dt: float) -> void:
	var r := player.rig; var e := smoothstep(0.0, 1.0, open) if state == CHUTE else 0.0; var mv := GameInput.move_vector(); r.speed = 0; r.crouch = 0; r.stance = 0; r.sit = move_toward(r.sit, 0.0, dt * 3); r.airborne = 1.0 if state == FALL else 0.35; r.carry = 0; r.lean = 0
	r.act = "skydive" if state == FALL else "chute"; var pitch := lerpf(1.32 + 0.35 * maxf(0, -mv.y) if _t > 0.5 or state == CHUTE else _t * 2.6, 0.0, smoothstep(0.0, 0.35, e)); if state == FALL: pitch += 0.05 * sin(_t * 5.0)
	var b := Basis(Vector3.UP, player.heading) * Basis(Vector3.FORWARD, -_bank * (1.0 if state == FALL else 0.8)) * Basis(Vector3.RIGHT, pitch); r.basis = r.basis.orthonormalized().slerp(b.orthonormalized(), 1 - exp(-9 * dt)); r.position = Vector3.UP * 0.95 - r.basis.y * 0.95
	player._body(dt); r.animate(dt)
	if _chute: _chute.basis = Basis(Vector3.UP, player.heading) * Basis(Vector3.FORWARD, -_bank * 0.8) * Basis(Vector3.RIGHT, 0.10 * _brake - 0.06); _chute.scale = Vector3(lerpf(0.07, 1, smoothstep(0.25, 1.0, open)) * (1 + 0.02 * sin(_t * 7)), lerpf(0.55, 1, smoothstep(0.0, 0.4, open)), lerpf(0.10, 1, smoothstep(0.1, 0.8, open))); _chute.position = r.position + r.basis.y * 1.35
func _land(v: float, side: float) -> void:
	var tg := target; var p := player.global_position; var wet := World.water_level() - World.ground(p) > 1.0; var flown := state == CHUTE; stop(); player.velocity = Vector3(player.velocity.x * 0.3, 0, player.velocity.z * 0.3); player.rig.airborne = 0
	if not wet and v > 7.5 and p == player.global_position: Sfx.play("hit", -2); player._hurt = 0; player._falling = true; player.damage((v - 6.5) * (9 if v > 14 else 6)); player._falling = false
	if v > 25: return
	Sfx.play("step1", 0, 0.7); if tg == Vector3.INF or not flown: return
	var d := Vector2(p.x - tg.x, p.z - tg.z).length(); var pay := 0; var word := "Safe landing"
	for q in [[3.0, 400, "Bullseye!"], [10.0, 250, "On the mark"], [30.0, 150, "Close to the mark"], [80.0, 80, "Good landing"], [INF, 30, "Safe landing"]]: if d <= q[0]: pay = q[1]; word = q[2]; break
	if v < 3.2: pay += 50
	GameState.jumps += 1; GameState.coins += pay; var rec: bool = GameState.best_jump < 0 or d < GameState.best_jump; if rec: GameState.best_jump = d
	Sfx.play("complete", -4); get_parent().hud.big_done(word, "%.0f m from the mark   +₹%d%s" % [d, pay, "   New best" if rec and GameState.jumps > 1 else ""])
