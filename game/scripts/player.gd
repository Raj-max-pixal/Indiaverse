class_name Player extends CharacterBody3D
signal hit_something(target: Node3D)
const WALK := 1.7
const RUN := 4.1
const SPRINT := 7.8
const GRAVITY := 18.0
const SKIN := Color(0.80, 0.66, 0.56)
var rig: CharacterRig
var look := ""                       # which body model is worn
var cam: FollowCamera
var vehicle: Vehicle = null
var air: Skydive = null              # set while in the air with a parachute
var heading := 0.0
var stamina := 1.0
var respawn := Vector3.ZERO
var carrying := false:
	set(v):
		if v != carrying: load_kg = 6.0
		carrying = v
var arms: Arms = null                # what is drawn: a gun, a stick or nothing
var body: Body = null                # hair, wet clothes, injuries: systems/body.gd
var _shape := CapsuleShape3D.new()
var _col := CollisionShape3D.new()
var _dodge := 0.0
var _dodge_dir := Vector3.ZERO
var _dodge_cd := 0.0
var _coyote := 0.0
var _jump_buf := 0.0
var _crouch := false
var _stance := 0.0
var _hurt := 0.0
var _punch_hit := false
var _kick_hit := false
var _combo := 0                  # blows that landed one after another
var _combo_t := 0.0
var _heavy := false              # this blow was drawn back first
var fight: Fight = null
var _tumble := 0.0               # seconds left lying after a fall
var _fall_v := 0.0
var _parcel: MeshInstance3D
var _swim := 0.0
var _flat := 0.0                 # how far the body leans into a swim
var _prone := 1.0                # on a surfboard: 1 lying and paddling, 0 standing
var resting: Array = []         # [kind, position, yaw] of the bench being used
var resting_yaw := 0.0

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4 | 8 | 16; floor_max_angle = deg_to_rad(58); floor_snap_length = 0.35
	_shape.radius = 0.3; _shape.height = 1.75; _col.shape = _shape; _col.position.y = 0.875; add_child(_col)
	_parcel = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.34, 0.24, 0.26); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.50, 0.28); b.material = m; _parcel.mesh = b; _parcel.position = Vector3(0, 1.12, 0.42); _parcel.hide(); Goods.dress(self)
## Another set of clothes is another model of the same person.
func set_look(k: String, tint: Dictionary) -> void:
	var old := rig; look = k; rig = CharacterRig.make(k, tint); rig.gait = [1.05, 1.15, 0.012, -0.055, 0.0]; add_child(rig); rig.footstep = func(): Sfx.play("step%d" % (randi() % 3), -14 if _crouch else -8, randf_range(0.9, 1.1))
	if old: rig.transform = old.transform; rig.visible = old.visible; rig.take_over(old); old.remove_child(_parcel); old.queue_free()
	rig.add_child(_parcel)

## Standing for the mirror: while clothes are tried on in a shop the body keeps its place and its pose. The only thing that moves it is pose_turn, and only here.
var posing := false:
	set(v):
		if v == posing: return
		posing = v; pose_turn = 0.0; velocity = Vector3.ZERO; _emote = ""; _stance = 0.0; _dodge = 0.0; _jump_buf = 0.0; resting = []
		if v and rig: _set_crouch(false); rig.hold(""); rig.act = ""; rig.basis = Basis(Vector3.UP, heading); rig.position = Vector3.ZERO; reset_physics_interpolation()
var pose_turn := 0.0
func _pose() -> void:
	velocity = Vector3.ZERO; rig.speed = 0.0; rig.airborne = 0.0; rig.crouch = 0.0; rig.stance = 0.0; rig.guard = 0.0; rig.lean = 0.0; rig.sit = 0.0; rig.carry = 0.0; rig.burden = 0.0; rig.act = ""; _emote = ""; _parcel.visible = false
	rig.basis = Basis(Vector3.UP, heading + pose_turn); rig.position = Vector3.ZERO; rig.animate(get_physics_process_delta_time())
func teleport(p: Vector3, yaw := 0.0) -> void:
	if rig.rag: rig.rise(); rig.top_level = false; rig.position = Vector3.ZERO; rig.rotation = Vector3.ZERO
	global_position = p; heading = yaw; rig.rotation.y = yaw; velocity = Vector3.ZERO; reset_physics_interpolation()
	if cam: cam.yaw = yaw + PI; cam.snap()

func _set_crouch(on: bool) -> void:
	if not on and _crouch:   # do not stand up into a ceiling
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.UP * 1.85, 17)
		if get_world_3d().direct_space_state.intersect_ray(q): return
	_crouch = on; _shape.height = 1.15 if on else 1.75; _col.position.y = _shape.height / 2

func _physics_process(dt: float) -> void:
	_hurt = maxf(0, _hurt - dt); _dodge_cd = maxf(0, _dodge_cd - dt)
	if _hurt <= 0 and GameState.hunger < 0.95 and (living == null or GameState.health < living.cap()): GameState.health = minf(100, GameState.health + 5.5 * dt)
	if vehicle: resting = []; _ride(); return
	if air: resting = []; air.tick(dt); return
	if rig.rag: _tumbling(dt); return
	if posing: _pose(); return
	if resting.size() > 0:
		var at: Vector3 = resting[1]; if GameInput.move_vector().length() > 0.3 or GameInput.just("jump"): resting = []; rig.position = Vector3.ZERO; velocity = Vector3.ZERO; global_position = at + Vector3(sin(resting_yaw), 0.1, cos(resting_yaw)) * 0.6
		else: resting_yaw = resting[2]; global_position = at; heading = resting_yaw; rig.rotation.y = heading; rig.sit = 1; rig.position.y = -0.36; rig.speed = 0; rig.act = ""; GameState.health = maxf(GameState.health, minf(living.cap() if living else 100.0, GameState.health + 6 * dt)); rig.animate(dt); return
	if GameInput.just("emote"):
		var em := ["dance", "wave", "greet", "clap", "selfie", ""]; _emote = em[(em.find("dance" if _emote.begins_with("dance") else _emote) + 1) % 6]; if _emote == "dance": GameState.toast.emit("Dancing", "Q and R: another step, B: something else")
		rig.hold("phone" if _emote == "selfie" else "")
	if _emote.begins_with("dance") and (GameInput.just("dodge_left") or GameInput.just("dodge_right")): var DK := Moves.DANCES.keys(); _emote = DK[posmod(DK.find(_emote) + (1 if GameInput.just("dodge_right") else -1), DK.size())]; GameState.toast.emit(Moves.DANCES[_emote], "Q and R: another step"); return
	if GameInput.move_vector().length() > 0.2 and _emote != "": _emote = ""; rig.hold("")
	var g := GameInput; var mv := g.move_vector(); var dir := Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, cam.yaw)
	_set_crouch(g.held("crouch") and _swim < 0.5); var sprinting := g.running() and mv.length() > 0.3 and not _crouch and not carrying
	stamina = clampf(stamina + (-0.02 if sprinting else 0.10 * Ageing.breath()) * dt, 0, 1)
	var top := lerpf(RUN + 0.7, SPRINT, smoothstep(0.0, 0.45, stamina)) if sprinting else (WALK if g.held("walk") or _crouch else RUN)
	if body: top *= body.slow()
	top *= 1.0 - 0.30 * rig.burden
	if g.held("stance"): _stance = 1.6
	_stance = maxf(0, _stance - dt)
	_combo_t -= dt; if _combo_t <= 0: _combo = 0
	var gun := arms != null and arms.drawn(); var bagging: bool = arms != null and arms.main.bag.on
	if gun: _stance = maxf(_stance, 0.3) if arms.aiming else _stance
	if not gun and not bagging and (fight == null or fight.got.is_empty()) and g.just("kick") and not rig.kicking() and not rig.punching() and not carrying and _swim < 0.3: rig.kick(); _stance = 2.5; _kick_hit = false; Sfx.play("swing", -4, randf_range(0.7, 0.8)); if fight: fight.learn("kick")
	rig.guard = move_toward(rig.guard, 1.0 if g.held("stance") and not rig.punching() and not rig.kicking() and mv.length() < 0.5 else 0.0, dt * 7)
	var free_ := not gun and not bagging and not Colony.hands and not rig.punching() and not rig.kicking() and not carrying and _swim < 0.3
	if fight: fight.hand(self, dt, free_)
	var lock_: bool = fight != null and fight.locks(); if lock_: top = minf(top, 2.3)
	var grip: String = "" if fight == null or fight.got.is_empty() else String(fight.got.stage)
	for q in [["dodge_left", -1.0], ["dodge_right", 1.0]]:
		if not (gun and q[1] > 0) and g.just(q[0]) and _dodge_cd <= 0 and is_on_floor(): _dodge = 0.28; _dodge_cd = 0.7; _dodge_dir = Vector3(q[1], 0, 0).rotated(Vector3.UP, cam.yaw); Sfx.play("jump", -8)
	var h := Vector3(velocity.x, 0, velocity.z)
	if _dodge > 0: _dodge -= dt; h = _dodge_dir * 7.5
	elif grip != "" or rig.wind > 0.3: h = h.move_toward(Vector3.ZERO, 22.0 * dt)
	else: h = h.move_toward(dir * top, (22.0 if is_on_floor() else 6.0) * dt)
	var wet := Sea.height(global_position) - global_position.y; var dive := wet > 1.15 and g.held("crouch"); if wet > 1.15 and _swim < 0.1 and velocity.y < -3: Sfx.play("splash", -4)
	_swim = move_toward(_swim, 1.0 if wet > 1.15 else 0.0, dt * 3); if wet > 0.5: var k := 1.9 if sprinting else 1.5; h = h.limit_length(lerpf(3.6, k, clampf(wet - 0.5, 0, 1)))
	velocity.x = h.x; velocity.z = h.z
	_coyote = 0.12 if is_on_floor() else _coyote - dt; _jump_buf = 0.12 if g.just("jump") else _jump_buf - dt
	if wet > 1.25: velocity.y = lerpf(velocity.y, -1.8 if dive else (2.2 if g.held("jump") and wet > 1.7 else clampf((wet - 1.35) * 4.0, -3.0, 1.2 if wet > 2.4 else 4.0)), 0.2); _fall_v = 0
	elif _jump_buf > 0 and _coyote > 0: velocity.y = 6.4; _coyote = 0; _jump_buf = 0; Sfx.play("jump", -8)
	elif not is_on_floor(): velocity.y -= GRAVITY * dt; _fall_v = velocity.y
	else:
		if _fall_v < -11: var fv := _fall_v; _fall_v = 0; _falling = true; damage((-fv - 11) * 7); _falling = false; if GameState.health > 0: tumble(Vector3(velocity.x, -2.0, velocity.z)); return
		_fall_v = 0
	move_and_slide()
	if rig.punching() and rig._punch > 0.35 and not _punch_hit: _strike()
	if rig.kicking() and rig._kick > 0.42 and not _kick_hit: _boot()
	var fast := Vector2(velocity.x, velocity.z).length(); var target := heading
	if grip != "": target = heading
	elif lock_: target = fight.facing()
	elif _stance > 0 and mv.length() < 0.2: target = cam.yaw + PI
	elif dir.length() > 0.1: target = atan2(dir.x, dir.z)
	heading = lerp_angle(heading, target, 1 - exp(-12 * dt)); rig.rotation.y = heading
	rig.speed = fast if _dodge <= 0 else 0.0; rig.airborne = move_toward(rig.airborne, 0.0 if is_on_floor() else 1.0, dt * 6); rig.crouch = move_toward(rig.crouch, 1.0 if _crouch else 0.0, dt * 6)
	rig.stance = move_toward(rig.stance, 1.0 if _stance > 0 and not gun else 0.0, dt * 6); rig.lean = lerpf(rig.lean, (signf(_dodge_dir.rotated(Vector3.UP, -heading).x) * -0.9) if _dodge > 0 else 0.0, 0.2); rig.act = "swim" if _swim > 0.5 else (_emote if fast < 0.3 and _stance <= 0 else ""); rig.sit = 0; if arms and rig.act == "": rig.act = arms.pose()
	if grip != "": rig.act = grip
	rig.lame = move_toward(rig.lame, 1.0 if body and body.limp > 0 else 0.0, dt * 2)
	rig.carry = move_toward(rig.carry, 1.0 if carrying else 0.0, dt * 5); _parcel.visible = carrying; rig.burden = move_toward(rig.burden, heft(), dt * 2)
	_flat = move_toward(_flat, 1.2 if _swim > 0.5 and (fast > 0.6 or dive) else (0.25 if _swim > 0.5 else 0.0), dt * 2.5); rig.basis = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, _flat); rig.position = Vector3.UP * (1.25 - 1.25 * cos(_flat)) - Vector3(sin(heading), 0, cos(heading)) * 1.25 * sin(_flat)
	_body(dt); rig.animate(dt); cam.crouch = rig.crouch
	if velocity.y < -8 and not is_on_floor() and wet < -20 and sky: sky.drop()
	var lim := World.clamp_pos(global_position)
	if lim != global_position: global_position = lim
	var gy := World.ground(global_position); if global_position.y < gy - 1.5: global_position.y = gy + 0.2; velocity.y = 0   # never fall through the world

## Standing still with empty hands for a moment: nobody shoots, they come and arrest you.
var _still := 0.0
func surrendered() -> bool: return _still > 1.2
func _body(dt: float) -> void:
	_still = _still + dt if pace() < 0.6 and not (arms and arms.drawn()) and _stance <= 0 else 0.0
	var on := GameInput.body_live() and BodySync.arms.size() == 4 and not rig.punching() and not carrying
	rig.override_w = move_toward(rig.override_w, 1.0 if on else 0.0, dt * 4)
	if on:
		for k in BodySync.arms: rig.arm_override[k] = rig.arm_override.get(k, BodySync.arms[k]).lerp(BodySync.arms[k], 1 - exp(-18 * dt))
		rig.fist.l = float(BodySync.fists.l); rig.fist.r = float(BodySync.fists.r); rig.head_look = rig.head_look.lerp(BodySync.head.clampf(-0.9, 0.9), 0.2)
	else: rig.head_look = rig.head_look.lerp(Vector2.ZERO, 0.1)

func _strike() -> void:
	_punch_hit = true; var s := SphereShape3D.new(); s.radius = 0.55; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 4
	q.transform.origin = global_position + Vector3(sin(heading), 0, cos(heading)) * 0.8 + Vector3.UP * 1.2
	for r in get_world_3d().direct_space_state.intersect_shape(q, 4):
		if r.collider.has_method("on_punched"):
			_combo += 1; _combo_t = 1.6; var last := _combo >= 4 or _heavy; if last: _combo = 0
			r.collider.on_punched(self, (1.9 if _heavy else (1.6 if last else 1.0)) * (arms.club() if arms else 1.0), last); Sfx.play("hit", -3 if not _heavy else 0, 1.0 if not _heavy else 0.75); if last and fight: fight.hard(r.collider.global_position, 1.4)
			if arms: arms.used()
			_heavy = false; hit_something.emit(r.collider); return
## A kick: people fly back, loose things tumble away, a vehicle's door gets a dent in its driver's mood.
func _boot() -> void:
	_kick_hit = true; var f := Vector3(sin(heading), 0, cos(heading)); var s := SphereShape3D.new(); s.radius = 0.6; var q := PhysicsShapeQueryParameters3D.new(); q.shape = s; q.collision_mask = 4 | 8; q.transform.origin = global_position + f * 0.95 + Vector3.UP * 0.95
	for r in get_world_3d().direct_space_state.intersect_shape(q, 4):
		if r.collider.has_method("on_punched"): _combo += 1; _combo_t = 1.6; r.collider.on_punched(self, 1.35, true); Sfx.play("hit", -1, 0.8); if fight: fight.hard(r.collider.global_position)
		if r.collider.has_method("on_punched"): hit_something.emit(r.collider); return
	if loose and loose.hit(global_position + f * 0.9, 0.95, f * 6.5, 2, false) > 0: Sfx.play("hit", -5, 1.1); return
	for r in get_world_3d().direct_space_state.intersect_shape(q, 4): if r.collider is TrafficCar: r.collider.bumped(self, 3.0); Sfx.play("hit", -2, 0.6); return
var loose: Loose
## Knocked off the feet: the body falls by itself, then the player gets up where it came to rest.
func tumble(v: Vector3, blow := Vector3.ZERO, lie := 1.1) -> void:
	if rig.rag or air or DayNight.indoors: return
	if vehicle: var q := vehicle; vehicle = null; q.driver = null; want_out = false; _col.disabled = false; rig.sit = 0; rig.ride = {}; rig.act = ""; cam.follow_player(); global_position = q.global_position + Vector3.UP * 0.5; rig.position = Vector3.UP * 0.2; rig.basis = Basis(Vector3.UP, q.rotation.y)
	resting = []; rig.visible = true; rig.hold(""); _emote = ""; _set_crouch(false); velocity = Vector3.ZERO; rig.top_level = true; rig.force_update_transform(); _tumble = lie; Ragdoll.start(rig, v, blow)
func _tumbling(dt: float) -> void:
	var d := rig.rag; d.tick(dt); var c := d.pelvis(); var y := World.surface(c + Vector3.UP * 0.5, 0.8, 5.0); global_position = Vector3(c.x, y if y != INF else World.ground(c), c.z)
	if loose and d.time < 0.6 and Engine.get_physics_frames() % 6 == 0: loose.hit(c, 0.6, (d.p[0] - d.o[0]) * 40.0, 1, false)
	if d.time > 1.0: _tumble -= dt * (1.0 if d.still > 0.1 or d.time > 4.0 else 0.25)
	if _tumble > 0 and not (d.time > 0.8 and (GameInput.just("jump") or GameInput.just("vehicle"))): return
	_get_up()
func _get_up() -> void:
	var d := rig.rag; heading = d.facing(); rig.rise(); rig.top_level = false; rig.position = Vector3.ZERO; rig.rotation = Vector3(0, heading, 0); rig.down = 0; rig.crouch = 1.0; _fall_v = 0; global_position += Vector3.UP * 0.08; reset_physics_interpolation()

var sky: Skydive
var _emote := ""
func pace() -> float: return absf(vehicle.speed) if vehicle else Vector2(velocity.x, velocity.z).length()
func damage_quick(n: float, from := Vector3.INF) -> void:     # punches in a fight land one after another
	if vehicle or rig.rag: return
	if rig.guard > 0.6: Sfx.play("hit", -10, 1.3); stamina = maxf(0, stamina - 0.12); n *= 0.2      # taken on the raised arms
	_hurt = minf(_hurt, 4.0); damage(n); if n > 9 and from != Vector3.INF and randf() < 0.22: tumble(Vector3.ZERO, (global_position - from).normalized() * 3.2)
var living: Living
var _falling := false              # set by whatever hurts by falling or crashing
func damage(n: float) -> void:
	if DayNight.indoors: return
	if _hurt > 4.4 or n <= 0: return
	if arms: arms.from_front = not _falling and vehicle == null; n = arms.absorb(n)
	n *= [0.55, 1.0, 1.35][Settings.v.life]
	if body: body.hurt(n)
	_hurt = 5.0; GameState.health -= n; rig.flinch(); Sfx.play("hit", -4, 0.8)
	if GameState.health <= 0:
		get_tree().call_group("life", "hospital", "You were badly hurt.")
	elif living: living.hurt(n, _falling or vehicle != null)

var want_out := false      # asked to get out: the vehicle brakes first. Set in main.gd, where getting in is read too, so one press does one thing
## How heavy the thing in the arms is, 0 to 1. A tired or hurt body also walks another way.
func heft() -> float: return (1.0 if load_kg >= 20 else 0.45) if carrying else 0.0
var load_kg := 6.0
func enter_vehicle(v: Vehicle) -> void:
	if rig.rag: _get_up()
	if v.tipped != 0.0: v.set_right(); v._roll_over = maxf(v._roll_over, 0.01); GameState.toast.emit("Heave!", "It is back on its wheels, and you are in.")
	if carrying and v.kind == "scooter": GameState.toast.emit("Hands full", "You can't ride the scooter with a parcel. Take the auto."); return
	_prone = 1.0; _flat = 0; _swim = 0; if v is Boat: v.boarded()
	if rig._held_n == "umbrella": rig.hold("")
	vehicle = v; v.driver = self; want_out = false; velocity = Vector3.ZERO; _col.disabled = true; _set_crouch(false); _parcel.visible = false; cam.follow_vehicle(v); Sfx.play("click"); if get_parent().get("film"): get_parent().film.board(v)
func leave_vehicle() -> void:
	if not vehicle: return
	var v := vehicle; vehicle = null; v.driver = null; v.speed = 0; want_out = false; _col.disabled = false; rig.visible = true; rig.astride = 0; rig.sit = 0; rig.ride = {}; rig.act = ""; rig.position = Vector3.ZERO
	rig.basis = Basis(Vector3.UP, v.rotation.y); teleport_near(v); cam.follow_player(); if get_parent().get("film"): get_parent().film.leave(v)
func teleport_near(v: Vehicle) -> void:
	var sp := get_world_3d().direct_space_state
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0, 1)]:   # driver's side first, then wherever there is room
		var off: Vector3 = side * ((v.size.x if side.x != 0 else v.size.z) / 2 + 0.65); var p: Vector3 = v.global_transform * off; p.y = v.global_position.y + 0.25
		var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.3; c.height = 1.6; q.shape = c; q.transform.origin = p + Vector3.UP; q.collision_mask = 29
		if sp.intersect_shape(q, 1).is_empty(): var y := cam.yaw; teleport(p, v.rotation.y); cam.yaw = y; return
	teleport(v.global_position + Vector3.UP * (v.size.y + 0.4), v.rotation.y)

var _pedal := 0.0
func _ride() -> void:
	global_position = vehicle.global_position; heading = vehicle.rotation.y; rig.visible = vehicle.spec.seat != null
	if rig.visible:
		var dt := get_physics_process_delta_time(); var b := vehicle as Boat; var sx := b.seat() if b else Vehicle.seat_xf(vehicle.kind); var stand: bool = vehicle.spec.has("stand"); rig.position = vehicle.basis * sx.origin; rig.basis = vehicle.basis * sx.basis; rig.act = "helm" if stand else ("rein" if vehicle is Horse else ""); rig.astride = 1.0 if vehicle is Horse else 0.0; rig.sit = 0 if stand else 1; rig.ride = Stunts.pose(vehicle.kind)
		if not b and vehicle.kind in Vehicle.SPECS and not vehicle is Horse: var T := vehicle.sway(); rig.position = vehicle.basis * (T * sx.origin); rig.basis = vehicle.basis * T.basis * sx.basis      # the rider goes with the body: leans into the bend, rises with the front wheel
		if rig.ride.size() > 0:
			var up: float = get_parent().stunts.stand; var gr: Vector3 = Basis(Vector3.UP, vehicle._steer * 0.8) * (rig.ride.hand - Vector3(0, 0, 0.30)) + Vector3(0, 0, 0.30); var off := Vector3(0, 0.36, 0.06) * up + Vector3(0, 0, float(rig.ride.fwd)); rig.position += rig.basis * off; rig.ride.th = lerpf(rig.ride.th, 0.42, up); rig.ride.sh = lerpf(rig.ride.sh, 0.62, up); rig.ride.lean = lerpf(rig.ride.lean, 0.55, up) + clampf(vehicle.speed / 60.0, 0.0, 0.16)
			rig.ride.hand = sx.affine_inverse() * gr - off
			if vehicle.kind == "cycle": _pedal += vehicle.speed * dt * 1.6; rig.ride.pedal = _pedal; if absf(vehicle.speed) < 0.2: rig.ride.erase("pedal")
		if vehicle is Horse: rig.position.y += vehicle.bob
		if vehicle.kind == "surf": _prone = move_toward(_prone, 0.0 if b.riding else 1.0, dt * 3.5); rig.sit = 0; rig.act = "surf" if b.riding else "paddle"; rig.position += rig.basis * Vector3(0, 0.13, -0.98) * _prone; rig.basis = rig.basis * Basis(Vector3.RIGHT, _prone * PI / 2) * Basis(Vector3.UP, -1.05 * (1 - _prone))
		rig.speed = 0; rig.airborne = 0; rig.crouch = 0; rig.stance = 0; rig.carry = 0; rig.override_w = 0; rig.lean = 0; rig.animate(dt)
	if want_out and vehicle is Aeroplane and vehicle.flying: want_out = false
	if want_out and (absf(vehicle.speed) < 1.5 or vehicle.kind == "surf"): leave_vehicle()
