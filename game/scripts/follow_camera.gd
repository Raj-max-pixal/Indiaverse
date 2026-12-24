class_name FollowCamera extends Node3D
## Third-person orbit camera. A swept sphere keeps it out of walls.
var target: Node3D
var yaw := 0.0
var pitch := -0.16
var crouch := 0.0
var cam := Camera3D.new()
var active := true
var side := 0.42                     # how far the camera stands beside the shoulder
var _dist := 3.4
var _want := 3.4
var _height := 1.55
var _pivot := Vector3.ZERO
var _veh: Vehicle
var _idle := 0.0
var _probe := SphereShape3D.new()

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.near = 0.12; cam.far = 5000; add_child(cam); _probe.radius = 0.22; process_priority = 10
func snap() -> void: _pivot = target.global_position + Vector3.UP * _height; _dist = _want
func follow_vehicle(v: Vehicle) -> void: _veh = v; _want = v.spec.cam_dist; _height = v.spec.cam_height; pitch = -0.2; _idle = 9
func follow_player() -> void: side = 0.42; _veh = null; _want = 3.4; _height = 1.55
func fly(dist: float, h: float) -> void: _veh = null; _want = dist; _height = h
var _bs := 0.0
var _n := 0.0
var scope := 0.0                 # looking through a rifle scope
func shake_fov() -> float: return _bs * 9.0 + clampf(((_veh.speed if _veh else (target as Player).velocity.length()) - 5) * 0.55, 0, 12)
func _process(dt: float) -> void:
	if not active or not target: return
	var l := GameInput.look_delta(dt); yaw -= l.x; pitch = clampf(pitch - l.y, -1.15, 0.55); _idle = 0.0 if l.length() > 0.0005 else _idle + dt
	if GameInput.just("recenter"): yaw = (target as Player).heading + PI
	if _veh is Aeroplane and _idle > 0.8: yaw = lerp_angle(yaw, _veh.rotation.y + PI, 1 - exp(-2.2 * dt)); pitch = lerpf(pitch, clampf(_veh.pitch * 0.6 - 0.13, -0.6, 0.3), 1 - exp(-1.6 * dt))
	if _veh and _idle > 1.2 and absf(_veh.speed) > 1.5: yaw = lerp_angle(yaw, _veh.rotation.y + (PI if _veh.speed > 0 else 0.0), 1 - exp(-2.6 * dt))
	if (target as Player).air and _idle > 1.5 and (target as Player).air.state != Skydive.PLANE: yaw = lerp_angle(yaw, (target as Player).heading + PI, 1 - exp(-1.8 * dt))
	var base := target.get_global_transform_interpolated().origin if not _veh else _veh.get_global_transform_interpolated().origin
	var p := base + Vector3.UP * (_height - crouch * 0.5); _pivot.x = p.x; _pivot.z = p.z; _pivot.y = lerpf(_pivot.y, p.y, 1 - exp(-14 * dt))
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var side := b.x * (side if not _veh else 0.0); var back := b.z * _want + side
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _probe; q.collision_mask = 17 if _veh else 25; q.transform.origin = _pivot; q.motion = back
	var f: float = get_world_3d().direct_space_state.cast_motion(q)[0]; var d := maxf(0.35, _want * f)
	_dist = d if d < _dist else lerpf(_dist, d, 1 - exp(-5 * dt))
	if target is Player and not _veh: (target as Player).rig.visible = _dist > 0.95 and not ((target as Player).air and (target as Player).air.state == Skydive.PLANE)      # pressed against a wall: look past the character
	_bs = move_toward(_bs, _veh.boost if _veh else 0.0, dt * 3.5); _n += dt; var sh := (clampf((absf(_veh.speed) - 18) / 30.0, 0, 1) * 0.010 + _bs * 0.014) if _veh and not _veh is Aeroplane else 0.0; var jig := Vector3(sin(_n * 47) + sin(_n * 31), cos(_n * 53) + sin(_n * 23), 0) * sh
	cam.global_transform = Transform3D(b * Basis(Vector3.BACK, (_veh._slip * -0.10 if _veh else 0.0)), _pivot + back * (_dist / _want) + b * jig); cam.fov = lerpf(cam.fov, scope if scope > 0 else Settings.v.fov + shake_fov(), 1 - exp((-14 if scope > 0 else -5) * dt))
