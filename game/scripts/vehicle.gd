class_name Vehicle extends CharacterBody3D
## Arcade vehicle: bicycle steering, grip-limited turning, ray-cast ride height.
const SPECS := {
	"auto": {"size": Vector3(1.3, 1.5, 2.6), "top": 14.0, "acc": 4.6, "brake": 11.0, "base": 1.8, "steer": 0.62, "seat": Vector3(0, -0.20, 0.0), "cam_dist": 5.2, "cam_height": 1.9, "engine": "engine_auto", "horn": "horn_auto", "name": "auto-rickshaw"},
	"car": {"size": Vector3(1.65, 1.35, 3.8), "top": 25.0, "acc": 6.5, "brake": 15.0, "base": 2.4, "steer": 0.56, "seat": Vector3(-0.36, 0.56, -0.18), "recline": 0.22, "fit": 0.94, "cam_dist": 6.0, "cam_height": 1.8, "engine": "engine_car", "horn": "horn_auto", "name": "car"},
	"sport": {"size": Vector3(1.88, 1.1, 4.3), "top": 42.0, "acc": 13.0, "brake": 24.0, "base": 2.6, "steer": 0.56, "seat": Vector3(-0.36, 0.325, -0.38), "recline": 0.46, "fit": 0.88, "cam_dist": 5.8, "cam_height": 1.55, "engine": "engine_car", "horn": "horn_auto", "name": "sports car"},
	"bike": {"size": Vector3(0.7, 1.2, 2.1), "top": 31.0, "acc": 9.5, "brake": 16.0, "base": 1.44, "steer": 0.55, "seat": Vector3(0, 0.02, -0.38), "cam_dist": 4.4, "cam_height": 1.75, "engine": "engine_auto", "horn": "horn_auto", "name": "motorbike"},
	"bus": {"size": Vector3(2.5, 2.6, 9.4), "top": 17.0, "acc": 2.6, "brake": 8.0, "base": 5.4, "steer": 0.68, "seat": null, "cam_dist": 11.5, "cam_height": 3.6, "engine": "engine_bus", "horn": "horn_bus", "name": "city bus"},
	"scooter": {"size": Vector3(0.6, 1.2, 1.8), "top": 17.0, "acc": 5.5, "brake": 11.0, "base": 1.25, "steer": 0.6, "seat": Vector3(0, -0.12, -0.42), "cam_dist": 4.2, "cam_height": 1.7, "engine": "engine_car", "horn": "horn_auto", "name": "scooter"},
}
var kind := "auto"
var spec: Dictionary
var size: Vector3
var speed := 0.0
var driver: Player = null
var stolen := false
var frozen := false        # held on the starting grid
var home := Transform3D()
var _steer := 0.0
var _model: Node3D
var _wheels: Array[Node3D] = []
var _engine := AudioStreamPlayer3D.new()
var _hit_cd := 0.0
var _lamp: SpotLight3D
static var _paint := {}

static func model(k: String, tint := Color.WHITE) -> Node3D:
	var m: Node3D = load("res://assets/vehicles/%s.glb" % k).instantiate()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n: String = mi.mesh.surface_get_material(i).resource_name
			if n in ["glass", "paint"]: mi.set_surface_override_material(i, Mats.car(n, tint)); continue
			if n == "signs": mi.set_surface_override_material(i, Mats.get_mat("signs"))
			elif n in ["lamp", "tail"]: mi.set_surface_override_material(i, Mats.get_mat(n))
			else:
				var key := n + (tint.to_html() if n == "paint" else "")
				if not _paint.has(key): var q: StandardMaterial3D = mi.mesh.surface_get_material(i).duplicate(); q.vertex_color_use_as_albedo = true; q.vertex_color_is_srgb = true; q.albedo_color = tint if n == "paint" else Color.WHITE; _paint[key] = q
				mi.set_surface_override_material(i, _paint[key])
	return m
## Where the driver's figure goes. In cars the seat is given as the hip point, leaning back so the head stays under the roof.
static func seat_xf(k: String) -> Transform3D:
	var s: Dictionary = SPECS[k]; if not s.has("recline"): return Transform3D(Basis(), s.seat)
	var b := Basis(Vector3.RIGHT, -s.recline).scaled(Vector3.ONE * s.fit); return Transform3D(b, s.seat - b * Vector3(0, 0.92, -0.06))
static func make(k: String, xf: Transform3D, tint := Color.WHITE) -> Vehicle:
	var v := Vehicle.new(); v.kind = k; v.spec = SPECS[k]; v.size = v.spec.size; v.transform = xf; v.home = xf; v._model = model(k, tint); v.add_child(v._model); return v

func _ready() -> void:
	collision_layer = 8; collision_mask = 8 | 16; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; add_to_group("drivable")
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; c.position.y = size.y / 2 + 0.32; add_child(c)
	for w in _model.find_children("wheel*", "", true, false): _wheels.append(w)
	_engine.stream = Sfx.stream(spec.engine); _engine.unit_size = 5; _engine.max_distance = 60; _engine.volume_db = -14; add_child(_engine)
	_lamp = SpotLight3D.new(); _lamp.position = Vector3(0, 0.8, size.z / 2 + 0.1); _lamp.rotation = Vector3(-0.12, PI, 0); _lamp.spot_range = 24; _lamp.spot_angle = 34; _lamp.light_energy = 5; _lamp.light_color = Color(1, 0.93, 0.78); _lamp.visible = false; add_child(_lamp)

func _physics_process(dt: float) -> void:
	_hit_cd = maxf(0, _hit_cd - dt)
	if not driver and absf(speed) < 0.05: 
		if _engine.playing: _engine.stop(); _lamp.visible = false
		return
	var th := GameInput.throttle() if driver and not frozen else 0.0; var st := GameInput.steer() if driver else 0.0
	if driver:
		if not _engine.playing: _engine.play()
		_engine.pitch_scale = 0.75 + absf(speed) / spec.top * 1.25 + absf(th) * 0.12; _lamp.visible = World.night > 0.35
		if GameInput.just("horn"): Sfx.play(spec.horn, -6); get_tree().call_group("npc", "scare", global_position, 9.0)
	var hand := driver != null and (GameInput.held("jump") or driver.want_out)
	if hand: speed = move_toward(speed, 0, spec.brake * 1.2 * dt)
	elif th > 0.05: speed = move_toward(speed, spec.top * th, (spec.acc * (1.15 - absf(speed) / spec.top) if speed >= 0 else spec.brake) * dt)
	elif th < -0.05: speed = move_toward(speed, -spec.top * 0.28, (spec.brake if speed > 0 else spec.acc) * dt)
	else: speed = move_toward(speed, 0, (1.6 if driver else 6.0) * dt)
	_steer = lerpf(_steer, -st * spec.steer / (1.0 + absf(speed) * 0.085), 1 - exp(-7 * dt))
	rotation.y += speed / spec.base * tan(_steer) * dt
	if World.water_level() - global_position.y > 0.45: speed = move_toward(speed, 0, 22 * dt)      # the sea stops an engine
	var f := Vector3(sin(rotation.y), 0, cos(rotation.y)); velocity = f * speed; velocity.y = 0
	var before := global_position; move_and_slide()
	for i in get_slide_collision_count():
		var k := get_slide_collision(i); var n := k.get_normal()
		if absf(n.y) < 0.5 and absf(speed) > 3 and absf(n.dot(f)) > 0.45:
			if driver and _hit_cd <= 0: Sfx.play("hit", -2, 0.6); _hit_cd = 0.6; if absf(speed) > 9 and not frozen and get_parent().race.state != Race.RUN: driver.damage((absf(speed) - 9) * 2.2)
			if k.get_collider() is TrafficCar or k.get_collider() is Race.Racer: k.get_collider().bumped(driver if driver else self, absf(speed))
			speed *= -0.18; break
	if driver: _run_over(f)
	# ride height and tilt from the ground under each axle and side
	var sp := get_world_3d().direct_space_state; var h: Array[float] = []; var hz := size.z * 0.38; var hx := size.x * 0.42; var b := Basis(Vector3.UP, rotation.y)
	for o in [Vector3(hx, 0, hz), Vector3(-hx, 0, hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, -hz)]:
		var p: Vector3 = global_position + b * o; var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p - Vector3.UP * 3.0, 1)); h.append(r.position.y if r else World.ground(p))
	var a := 1 - exp(-12 * dt); global_position.y = lerpf(global_position.y, (h[0] + h[1] + h[2] + h[3]) / 4, a)
	var roll := _steer * speed * (0.035 if kind != "scooter" else 0.11)
	_model.rotation.x = lerp_angle(_model.rotation.x, -atan2((h[0] + h[1] - h[2] - h[3]) / 2, hz * 2), a); _model.rotation.z = lerp_angle(_model.rotation.z, atan2((h[0] + h[2] - h[1] - h[3]) / 2, hx * 2) + (roll if kind != "scooter" else -roll), a)
	var moved := (global_position - before).dot(f)
	for w in _wheels: spin(w, moved, _steer if w.name.begins_with("wheel_f") else 0.0)
	global_position = World.clamp_pos(global_position)

static func spin(w: Node3D, moved: float, st: float) -> void:
	var a: float = w.get_meta("a", 0.0) + moved / maxf(w.position.y, 0.2); w.set_meta("a", a); w.basis = Basis(Vector3.UP, st) * Basis(Vector3.RIGHT, a)

func _run_over(f: Vector3) -> void:
	if absf(speed) < 2.5: return
	for n in get_tree().get_nodes_in_group("npc"):
		var d: Vector3 = n.global_position - global_position; if d.length_squared() > 60: continue
		var fw := d.dot(f) * signf(speed); var sd := absf(d.dot(f.cross(Vector3.UP)))
		if fw > -size.z / 2 and fw < size.z / 2 + 0.35 and sd < size.x / 2 + 0.25 and absf(speed) > 3.5 and n.has_method("struck"):
			if n.named == "" and n.state != "down":
				n.struck(global_position, absf(speed), driver)
				speed *= 0.8
				Sfx.play("hit", -3, 0.7)
		elif fw > 0 and fw < size.z / 2 + absf(speed) * 0.7 and sd < size.x / 2 + 0.7: n.jump_aside(global_position, f)
