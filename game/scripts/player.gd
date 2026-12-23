class_name Player extends CharacterBody3D
signal hit_something(target: Node3D)
const WALK := 1.7
const RUN := 3.6
const SPRINT := 6.6
const GRAVITY := 18.0
var rig: CharacterRig
var cam: FollowCamera
var vehicle: Vehicle = null
var heading := 0.0
var stamina := 1.0
var respawn := Vector3(38, 0.3, 6.6)
var carrying := false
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
var _fall_v := 0.0
var _parcel: MeshInstance3D

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 4 | 8; floor_max_angle = deg_to_rad(58); floor_snap_length = 0.35
	_shape.radius = 0.3; _shape.height = 1.75; _col.shape = _shape; _col.position.y = 0.875; add_child(_col)
	rig = CharacterRig.make("hero", {"skin": Color(0.80, 0.66, 0.56), "top": Color(0.10, 0.36, 0.38), "bottom": Color(0.16, 0.20, 0.30)}); add_child(rig)
	rig.footstep = func(): Sfx.play("step%d" % (randi() % 3), -14 if _crouch else -8, randf_range(0.9, 1.1))
	_parcel = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.34, 0.24, 0.26); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.72, 0.50, 0.28); b.material = m; _parcel.mesh = b; _parcel.position = Vector3(0, 1.12, 0.42); rig.add_child(_parcel); _parcel.hide()

func teleport(p: Vector3, yaw := 0.0) -> void:
	global_position = p; heading = yaw; rig.rotation.y = yaw; velocity = Vector3.ZERO; reset_physics_interpolation()
	if cam: cam.yaw = yaw + PI; cam.snap()

func _set_crouch(on: bool) -> void:
	if not on and _crouch:   # do not stand up into a ceiling
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.UP * 1.85, 1)
		if get_world_3d().direct_space_state.intersect_ray(q): return
	_crouch = on; _shape.height = 1.15 if on else 1.75; _col.position.y = _shape.height / 2

func _physics_process(dt: float) -> void:
	_hurt = maxf(0, _hurt - dt); _dodge_cd = maxf(0, _dodge_cd - dt)
	if _hurt <= 0 and GameState.health < 100: GameState.health = minf(100, GameState.health + 4 * dt)
	if vehicle: _ride(); return
	var g := GameInput; var mv := g.move_vector(); var dir := Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, cam.yaw)
	_set_crouch(g.held("crouch")); var sprinting := g.held("sprint") and mv.length() > 0.3 and not _crouch and not carrying and stamina > 0.02
	stamina = clampf(stamina + (-0.09 if sprinting else 0.16) * dt, 0, 1)
	var top := SPRINT if sprinting else (WALK if g.held("walk") or _crouch else RUN)
	if g.held("stance"): _stance = 1.6
	_stance = maxf(0, _stance - dt)
	if g.just("punch") and not rig.punching() and not carrying: rig.punch(); _stance = 2.5; _punch_hit = false; Sfx.play("swing", -6, randf_range(0.9, 1.15))
	for q in [["dodge_left", -1.0], ["dodge_right", 1.0]]:
		if g.just(q[0]) and _dodge_cd <= 0 and is_on_floor(): _dodge = 0.28; _dodge_cd = 0.7; _dodge_dir = Vector3(q[1], 0, 0).rotated(Vector3.UP, cam.yaw); Sfx.play("jump", -8)
	var h := Vector3(velocity.x, 0, velocity.z)
	if _dodge > 0: _dodge -= dt; h = _dodge_dir * 7.5
	else: h = h.move_toward(dir * top, (22.0 if is_on_floor() else 6.0) * dt)
	velocity.x = h.x; velocity.z = h.z
	_coyote = 0.12 if is_on_floor() else _coyote - dt; _jump_buf = 0.12 if g.just("jump") else _jump_buf - dt
	if _jump_buf > 0 and _coyote > 0: velocity.y = 6.4; _coyote = 0; _jump_buf = 0; Sfx.play("jump", -8)
	elif not is_on_floor(): velocity.y -= GRAVITY * dt; _fall_v = velocity.y
	else:
		if _fall_v < -11: damage((-_fall_v - 11) * 7)
		_fall_v = 0
	move_and_slide()
	if rig.punching() and rig._punch > 0.35 and not _punch_hit: _strike()
	var fast := Vector2(velocity.x, velocity.z).length(); var target := heading
	if _stance > 0 and mv.length() < 0.2: target = cam.yaw + PI
	elif dir.length() > 0.1: target = atan2(dir.x, dir.z)
	heading = lerp_angle(heading, target, 1 - exp(-12 * dt)); rig.rotation.y = heading
	rig.speed = fast if _dodge <= 0 else 0.0; rig.airborne = move_toward(rig.airborne, 0.0 if is_on_floor() else 1.0, dt * 6); rig.crouch = move_toward(rig.crouch, 1.0 if _crouch else 0.0, dt * 6)
	rig.stance = move_toward(rig.stance, 1.0 if _stance > 0 else 0.0, dt * 6); rig.lean = lerpf(rig.lean, (signf(_dodge_dir.rotated(Vector3.UP, -heading).x) * -0.9) if _dodge > 0 else 0.0, 0.2); rig.sit = 0; rig.carry = move_toward(rig.carry, 1.0 if carrying else 0.0, dt * 5); _parcel.visible = carrying
	_body(dt); rig.animate(dt); cam.crouch = rig.crouch
	var lim := World.clamp_pos(global_position)
	if lim != global_position: global_position = lim
	if global_position.y < -20: teleport(respawn)

func _body(dt: float) -> void:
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
		if r.collider.has_method("on_punched"): r.collider.on_punched(self); Sfx.play("hit", -3); hit_something.emit(r.collider); return

func damage(n: float) -> void:
	if _hurt > 4.4 or n <= 0: return
	_hurt = 5.0; GameState.health -= n; rig.flinch(); Sfx.play("hit", -4, 0.8)
	if GameState.health <= 0:
		GameState.health = 100; var fee := mini(GameState.coins, 20); GameState.coins -= fee; leave_vehicle(); teleport(respawn); Sfx.play("fail", -6); GameState.toast.emit("You blacked out", "A passer-by helped you up. ₹%d spent on first aid." % fee)

func enter_vehicle(v: Vehicle) -> void:
	if carrying and v.kind == "scooter": GameState.toast.emit("Hands full", "You can't ride the scooter with a parcel. Take the auto."); return
	vehicle = v; v.driver = self; velocity = Vector3.ZERO; _col.disabled = true; _set_crouch(false); _parcel.visible = false; cam.follow_vehicle(v); Sfx.play("click")
func leave_vehicle() -> void:
	if not vehicle: return
	var v := vehicle; vehicle = null; v.driver = null; _col.disabled = false; rig.visible = true; rig.sit = 0; rig.position = Vector3.ZERO
	rig.basis = Basis(Vector3.UP, v.rotation.y); teleport_near(v); cam.follow_player()
func teleport_near(v: Vehicle) -> void:
	var sp := get_world_3d().direct_space_state
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0, 1)]:   # driver's side first, then wherever there is room
		var off: Vector3 = side * ((v.size.x if side.x != 0 else v.size.z) / 2 + 0.65); var p: Vector3 = v.global_transform * off; p.y = v.global_position.y + 0.25
		var q := PhysicsShapeQueryParameters3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.3; c.height = 1.6; q.shape = c; q.transform.origin = p + Vector3.UP; q.collision_mask = 13
		if sp.intersect_shape(q, 1).is_empty(): var y := cam.yaw; teleport(p, v.rotation.y); cam.yaw = y; return
	teleport(v.global_position + Vector3.UP * (v.size.y + 0.4), v.rotation.y)

func _ride() -> void:
	global_position = vehicle.global_position; heading = vehicle.rotation.y; rig.visible = vehicle.spec.seat != null
	if rig.visible: rig.position = vehicle.basis * vehicle.spec.seat; rig.basis = vehicle.basis; rig.sit = 1; rig.speed = 0; rig.airborne = 0; rig.crouch = 0; rig.stance = 0; rig.carry = 0; rig.override_w = 0; rig.lean = 0; rig.animate(get_physics_process_delta_time())
	if GameInput.just("vehicle") or GameInput.just("interact"):
		if absf(vehicle.speed) < 4: leave_vehicle()
		else: GameState.toast.emit("Slow down first", "Brake with S before getting out.")
