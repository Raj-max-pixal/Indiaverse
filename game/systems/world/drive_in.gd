class_name DriveIn extends Node3D
## The garage with a wide gate. You drive in from the street and stop on the turning plate; the men work, the page opens (GaragePage), and you drive out again.
var main: Node
var s: Fair.Site
var half := Vector2(8.5, 7.5)
var bay: Vehicle = null            # what stands on the plate
var turn := 0.0
var busy := 0.0                    # the men are at work on it
var said := false
const GATE := 3.1                  # half the width of the gate
const H := 5.0
var _plate := Node3D.new()
var _lights: Array[Light3D] = []
var _spark := CPUParticles3D.new()
var _flash := OmniLight3D.new()
var _men: Array = []
var _own := true
var _still := 0.0
var _done := false                 # just served: not again before it has left the hall
var _sfx := 0.0

func build(title: String) -> void:
	var w := half.x; var d := half.y; var m := MeshBuilder.new(); var dark := Color(0.075, 0.08, 0.095); var out := Color(0.20, 0.22, 0.26); var red := Color(0.62, 0.10, 0.06)
	m.box("concrete", Vector3(0, 0.0, 0), Vector3(w * 2, 0.05, d * 2), Color(0.17, 0.17, 0.18), "t"); for i in 9: m.box("flat", Vector3(-w + 1.0 + i * (w * 2 - 2.0) / 8.0, 0.028, d - 0.55), Vector3(0.55, 0.005, 0.5), Color(0.85, 0.62, 0.05) if i % 2 == 0 else Color(0.05, 0.05, 0.05), "t")
	for q in [[0, -d + 0.12, w * 2, 0.24], [-w + 0.12, 0, 0.24, d * 2], [w - 0.12, 0, 0.24, d * 2], [-(w + GATE) / 2, d - 0.12, w - GATE, 0.24], [(w + GATE) / 2, d - 0.12, w - GATE, 0.24]]: m.box("plaster", Vector3(q[0], H / 2, q[1]), Vector3(q[2], H, q[3]), out, "fblrt")
	# the dark inner skin, so that only the lamps give light
	m.box("concrete", Vector3(0, H / 2, -d + 0.27), Vector3(w * 2 - 0.5, H, 0.04), dark, "f"); m.box("concrete", Vector3(-w + 0.27, H / 2, 0), Vector3(0.04, H, d * 2 - 0.5), dark, "r"); m.box("concrete", Vector3(w - 0.27, H / 2, 0), Vector3(0.04, H, d * 2 - 0.5), dark, "l"); for x in [-1.0, 1.0]: m.box("concrete", Vector3(x * (w + GATE) / 2, H / 2, d - 0.27), Vector3(w - GATE - 0.3, H, 0.04), dark, "b")
	m.box("plaster", Vector3(0, H - 0.5, d - 0.12), Vector3(GATE * 2, 1.0, 0.24), out, "fbd"); m.box("concrete", Vector3(0, H + 0.08, 0), Vector3(w * 2 + 0.5, 0.18, d * 2 + 0.5), Color(0.05, 0.055, 0.065), "fblrtd")
	m.box("metal", Vector3(0, H - 1.05, d - 0.35), Vector3(GATE * 2, 0.34, 0.34), Color(0.35, 0.36, 0.38), "fblrd"); for x in [-GATE, GATE]: m.box("signpaint", Vector3(x * 1.02, (H - 1) / 2, d + 0.01), Vector3(0.22, H - 1.0, 0.03), Color(0.85, 0.62, 0.05), "fblrt")
	m.box("signpaint", Vector3(0, H + 0.95, d - 0.05), Vector3(minf(w * 1.7, 11.0), 1.35, 0.2), red, "fblrtd"); for y in [0.72, -0.72]: m.box("lampw", Vector3(0, H + 0.95 + y, d + 0.03), Vector3(minf(w * 1.7, 11.0), 0.06, 0.1), Color(1, 0.78, 0.35), "fblrtd")
	OwnPlaces.text(self, title.to_upper(), Vector3(0, H + 1.02, d + 0.06), minf(w * 1.55, 10.0), 0.72, Color("ffe9b0")); OwnPlaces.text(self, "DRIVE IN  ·  PAINT  ·  WHEELS  ·  REPAIR", Vector3(0, H + 0.48, d + 0.06), minf(w * 1.3, 8.0), 0.24, Color("fff4d8"))
	# benches, tools, tyres, cans, a car under repair
	for i in 3: m.box("wood", Vector3(-w * 0.55 + i * w * 0.55, 0.9, -d + 0.8), Vector3(w * 0.5, 0.08, 0.75), Color(0.30, 0.20, 0.12), "fblrtd"); m.box("metal", Vector3(-w * 0.55 + i * w * 0.55, 0.43, -d + 0.85), Vector3(w * 0.46, 0.86, 0.6), red.darkened(0.35) if i != 1 else Color(0.10, 0.18, 0.30), "flr"); for j in 3: m.box("metal", Vector3(-w * 0.55 + i * w * 0.55, 0.22 + j * 0.25, -d + 1.16), Vector3(w * 0.4, 0.03, 0.02), Color(0.6, 0.6, 0.62), "fblrtd")
	for i in 22: var x := -w + 1.0 + i * (w * 2 - 2.0) / 21.0; m.box("metal", Vector3(x, 1.75 + 0.12 * sin(i * 2.3), -d + 0.32), Vector3(0.05, 0.30 + 0.12 * cos(i * 1.7), 0.03), Color(0.62, 0.64, 0.68) if i % 3 else Color(0.75, 0.15, 0.08), "fblrtd")
	for q in [[-w + 0.95, d - 1.3, 5], [-w + 0.95, d - 2.1, 3], [w - 0.95, -d + 2.2, 4]]: for j in q[2]: m.lathe("flat", Vector3(q[0], 0.03 + j * 0.21, q[1]), [Vector2(0.20, 0.0), Vector2(0.34, 0.02), Vector2(0.36, 0.10), Vector2(0.34, 0.19), Vector2(0.20, 0.20)], 16, Color(0.035, 0.035, 0.038))
	for i in 5: m.lathe("metal", Vector3(w - 0.75, 0.03, d - 1.2 - i * 0.42), [Vector2(0.16, 0), Vector2(0.16, 0.36), Vector2(0.14, 0.38), Vector2(0, 0.38)], 10, Tasks.PAINT[(i * 2 + 2) % 9][1])
	for x in [-w * 0.45, 0.0, w * 0.45]: m.box("metal", Vector3(x, H - 0.55, -0.2), Vector3(0.10, 0.08, d * 1.3), Color(0.10, 0.10, 0.11), "fblrd"); m.box("lampw", Vector3(x, H - 0.61, -0.2), Vector3(0.05, 0.03, d * 1.1), Color(0.9, 0.95, 1.0), "fblrtd")
	OwnPlaces.put(self, m, 200)
	var p := MeshBuilder.new(); p.lathe("metal", Vector3.ZERO, [Vector2(2.95, 0.02), Vector2(2.95, 0.055), Vector2(2.75, 0.06), Vector2(0, 0.06)], 40, Color(0.24, 0.25, 0.27)); p.lathe("lampw", Vector3.ZERO, [Vector2(3.0, 0.05), Vector2(2.96, 0.064), Vector2(2.92, 0.05)], 40, Color(1.0, 0.70, 0.30)); for i in 8: p.xf = Transform3D(Basis(Vector3.UP, i * TAU / 8), Vector3.ZERO); p.box("metal", Vector3(0, 0.063, 1.6), Vector3(0.05, 0.006, 2.0), Color(0.42, 0.43, 0.46), "t")
	add_child(_plate); _plate.position = Vector3(0, 0, -0.4); OwnPlaces.put(_plate, p, 90)
	OwnPlaces.solid(self, [[Vector3(0, H / 2, -d + 0.12), Vector3(w * 2, H, 0.24)], [Vector3(-w + 0.12, H / 2, 0), Vector3(0.24, H, d * 2)], [Vector3(w - 0.12, H / 2, 0), Vector3(0.24, H, d * 2)], [Vector3(-(w + GATE) / 2, H / 2, d - 0.12), Vector3(w - GATE, H, 0.24)], [Vector3((w + GATE) / 2, H / 2, d - 0.12), Vector3(w - GATE, H, 0.24)], [Vector3(0, H + 0.1, 0), Vector3(w * 2, 0.2, d * 2)], [Vector3(0, 0.5, -d + 0.75), Vector3(w * 1.7, 1.0, 0.9)], [Vector3(0, H - 0.5, d - 0.12), Vector3(GATE * 2, 1.0, 0.24)]])
	for q in [[Vector3(-3.0, H - 0.7, 3.4), Color(1.0, 0.90, 0.72), 9.0], [Vector3(3.4, H - 0.7, 1.6), Color(0.78, 0.88, 1.0), 7.0], [Vector3(0.4, H - 0.6, -3.6), Color(1.0, 0.72, 0.42), 6.0]]:
		var l := SpotLight3D.new(); l.position = q[0]; l.spot_range = 9.5; l.spot_angle = 38; l.light_energy = q[2]; l.light_color = q[1]; l.shadow_enabled = false; add_child(l); l.look_at_from_position(q[0], Vector3(0, 0.4, -0.4)); l.transform = Transform3D(Basis.looking_at(Vector3(0, 0.4, -0.4) - q[0]), q[0]); _lights.append(l)
	var car := Vehicle.model("hatch", Color(0.05, 0.10, 0.28), false); car.position = Vector3(w - 2.0, 0.78, -1.2); add_child(car); for c in car.find_children("wheel_fl", "", true, false) + car.find_children("wheel_rl", "", true, false): c.hide()
	var j := MeshBuilder.new(); for z in [-2.6, 0.2]: for x in [w - 2.55, w - 1.45]: j.box("metal", Vector3(x, 0.45, z), Vector3(0.12, 0.9, 0.12), Color(0.80, 0.55, 0.05), "fblr"); j.box("metal", Vector3(w - 2.0, 0.90, z), Vector3(1.3, 0.08, 0.14), Color(0.80, 0.55, 0.05), "fblrtd")
	OwnPlaces.put(self, j, 60); OwnPlaces.solid(self, [[Vector3(w - 2.0, 1.0, -1.2), Vector3(1.6, 2.0, 3.6)]])
	var o: OwnPlaces = main.own; var blue := {"shirt": Color(0.08, 0.16, 0.34)}
	_men = [o.man(s, w - 3.2, -2.3, PI / 2, "man_shirt", "kneel", 0.0, blue), o.man(s, -w + 2.2, -d + 2.1, PI, "man_tee", "spray", 0.0, blue), o.man(s, -w + 2.0, 1.2, 0.8, "man_shirt", "kneel", 0.0, blue), o.man(s, GATE + 1.0, d - 1.6, -0.9, "man_shirt", "akimbo", 0.0, blue)]
	_spark.position = Vector3(w - 2.75, 0.75, -2.2); _spark.amount = 46; _spark.lifetime = 0.55; _spark.direction = Vector3(-1, 0.6, 0.2); _spark.spread = 42; _spark.initial_velocity_min = 1.8; _spark.initial_velocity_max = 4.6; _spark.gravity = Vector3(0, -9, 0); var qm := QuadMesh.new(); qm.size = Vector2(0.022, 0.05); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(1.0, 0.75, 0.35); sm.emission_enabled = true; sm.emission = Color(1, 0.65, 0.2); sm.emission_energy_multiplier = 4.0; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; qm.material = sm; _spark.mesh = qm; add_child(_spark)
	_flash.position = _spark.position; _flash.light_color = Color(0.65, 0.82, 1.0); _flash.omni_range = 5.0; add_child(_flash)
	main.fair._voice(s, _men[3], "Drive in! Straight, straight, stop!|Which colour today, boss?|Wide gate. Even a lorry driver finds it.|No house here. A real garage!")
	o.spot(self, Vector3(-GATE - 0.6, 0.2, d - 1.3), "The garage: my vehicles, showroom, repair", func(): open(null))
func inside(p: Vector3) -> bool: var q := to_local(p); return absf(q.x) < half.x - 0.3 and absf(q.z) < half.y - 0.3 and absf(q.y) < 4.0
func _process(dt: float) -> void:
	var P: Player = main.player; var far := P.global_position.distance_to(global_position); var on := far < 55.0
	for l in _lights: l.visible = on
	_spark.emitting = on; _flash.visible = on; _flash.light_energy = randf_range(0.3, 3.2); if not on: return
	_sfx -= dt; if _sfx < 0 and far < 26 and not page().on: _sfx = randf_range(2.5, 6.0); Sfx.at("drill", _spark.global_position, -20, randf_range(0.8, 1.3))
	if bay and not is_instance_valid(bay): bay = null
	if page().on: turn += dt * page().spin; page().spin = move_toward(page().spin, 0.22, dt); _plate.rotation.y = turn; if bay: bay.global_transform = _plate.global_transform * Transform3D(Basis(), Vector3(0, 0.07, 0)); bay.speed = 0
	var v := P.vehicle; if v == null or page().on: _still = 0.0; return
	var q := to_local(v.global_position); if not inside(v.global_position): _still = 0.0; if q.length() > half.y + 2.0: _done = false; said = false
	if not inside(v.global_position) or _done: return
	if not said: said = true; GameState.toast.emit("Drive to the round plate", "Stop on it. The men do the rest.")
	_still = _still + dt if absf(v.speed) < 0.6 and Vector2(q.x, q.z + 0.4).length() < 2.6 else 0.0
	if _still > 0.45:
		_still = 0.0; if v.size.z > 5.3 or v is Boat or v is Horse or v is Aeroplane: _done = true; GameState.toast.emit("Too large for the plate" if not v is Horse else "A horse?", "They work on cars, jeeps, autos and bikes here." if not v is Horse else "They look at each other. No horses."); return
		open(v)
func page() -> GaragePage: return main.garage_page
func open(v: Vehicle) -> void:
	if main.player.vehicle: main.player.leave_vehicle()
	bay = null; if v: put_on(v)
	main.player.teleport(to_global(Vector3(-GATE - 1.4, 0.15, half.y - 2.4)), global_rotation.y + PI); page().open(self)
	if v == null and bay == null: for w in main.vehicles: if is_instance_valid(w) and main.garage.mine(w) and w.size.z < 5.3 and inside(w.global_position): put_on(w); break
func put_on(v: Vehicle) -> void:
	if bay and bay != v and is_instance_valid(bay): out(bay, false)
	bay = v; turn = 0.55; v.speed = 0; v.push = Vector3.ZERO; v.spin_ = 0.0; v.tipped = 0.0; v._roll_over = 0.0; v._model.rotation = Vector3.ZERO; v._model.position = Vector3.ZERO
## Off the plate: with the nose to the street, and you in it, or parked at the side of the hall.
func out(v: Vehicle, sit: bool) -> void:
	if bay == v: bay = null
	v.global_transform = global_transform * Transform3D(Basis(), Vector3(0, 0.03, 0.6)); if not sit: main.vehicles.erase(v); v.queue_free(); return      # your own ones wait in the store room
	v.reset_physics_interpolation(); Garage.state(v).on = true; _done = true; main.player.enter_vehicle(v); main.cam.yaw = v.rotation.y + PI; main.cam.snap()
func work(t: float) -> void:
	busy = t; for i in 3: var q: Interior.Person = _men[i]; q.act = ["kneel", "spray", "wipe"][i]
	Sfx.play("drill", -14, 1.1)
