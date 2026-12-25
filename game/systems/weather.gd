class_name Weather extends Node3D
## Rain stays outside: a small map of what stands over the ground near the camera (roofs, flyovers, shelters) is kept up to date with a few rays a frame, and vehicles and umbrellas keep a dry space below them.
## Rain that comes and goes: falling streaks, wet shining streets with puddles, a grey sky, and the view under water.
static var rain := 0.0
var target := 0.0
var sky: DayNight
var _next := 150.0
var _mm := MultiMeshInstance3D.new()
var _r := RandomNumberGenerator.new()
const N := 24                # cells of the roof map along one side
const CELL := 1.25           # metres
const RAYS := 48             # a frame: the whole map is new after 12 frames
var _h := PackedFloat32Array()
var _img: Image
var _tex: ImageTexture
var _i := 0
var _was_in := false
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var q := QuadMesh.new(); q.size = Vector2(1, 1); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = q; WaterFx.rain_mesh(m)
	m.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); _mm.multimesh = m; _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mm.top_level = true; add_child(_mm); _mm.hide()
	_mm.material_override = WaterFx.mat("rain"); _mm.add_child(WaterFx.landing())
	_h.resize(N * N); _h.fill(-1000.0); _img = Image.create(N, N, false, Image.FORMAT_RF); _img.fill(Color(-1000, 0, 0)); _tex = ImageTexture.create_from_image(_img); for n in ["rain", "land"]: WaterFx.mat(n).set_shader_parameter("roofs", _tex)
	process_physics_priority = 5
func set_rain(on: bool, now := false) -> void: target = 1.0 if on else 0.0; if now: rain = target; _push()
var to := -1.0                # the next change, rolled ahead so that the weather office can warn: how much rain it brings
var turn := 0                 # its number
func plan(dt: float) -> void:
	if to < 0: _roll()
	_next -= dt; if _next <= 0: target = to; _next = _r.randf_range(110, 200) if target > 0 else _r.randf_range(180, 420); _roll()
func _roll() -> void: turn += 1; to = ([0.55, 0.55, 0.8, 0.8, 1.0][_r.randi() % 5] if target < 0.3 and _r.randf() < Season.WET[Season.now()] else 0.0)
## [minutes until the next change, how much rain then, its number]; -1 minutes when the weather is fixed in the settings.
func ahead() -> Array:
	if int(Settings.v.weather) > 0: return [-1.0, 1.0 if int(Settings.v.weather) == 2 else 0.0, 0]
	return [maxf(0.0, _next), maxf(0.0, to), turn]
func _process(dt: float) -> void:
	match int(Settings.v.weather):
		1: target = 0.0
		2: target = 1.0
		_:
			if Settings.persist: plan(dt)
	if rain != target: rain = move_toward(rain, target, dt / 14.0); _push()
	var c := get_viewport().get_camera_3d(); if not c: return
	_mm.visible = rain > 0.02 and not DayNight.under and not DayNight.indoors; if DayNight.indoors != _was_in: _was_in = DayNight.indoors; _push()
	if _mm.visible: _dry_spaces(c.global_position)
	_mm.global_position = Vector3.ZERO; _mm.custom_aabb = AABB(c.global_position - Vector3.ONE * 20, Vector3.ONE * 40)
	var w: bool = Sea.kind > 0 and c.global_position.y < Sea.height(c.global_position) - 0.05 and Sea.shore(c.global_position) > 0.5
	if w != DayNight.under: DayNight.under = w; sky.update()
func _push() -> void: RenderingServer.global_shader_parameter_set("rain", rain if not DayNight.indoors else 0.0)      # no wet floors in a room
func _physics_process(_dt: float) -> void:
	if not _mm.visible: return
	var c := get_viewport().get_camera_3d(); if not c: return
	var s := get_world_3d().direct_space_state; var p := c.global_position; var ox := floori(p.x / CELL) - N / 2; var oz := floori(p.z / CELL) - N / 2; var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 17)
	for k in RAYS:
		_i = (_i + 1) % (N * N); var gx := ox + _i % N; var gz := oz + _i / N; q.from = Vector3((gx + 0.5) * CELL, p.y + 14.0, (gz + 0.5) * CELL); q.to = q.from + Vector3.DOWN * 40.0; var hit := s.intersect_ray(q)
		_img.set_pixel(posmod(gx, N), posmod(gz, N), Color(hit.position.y - 0.05 if hit else -1000.0, 0, 0))
	_tex.update(_img)
## True when something solid is over this point: used for clothes, sounds and tests.
func covered(p: Vector3) -> bool:
	if DayNight.indoors: return true
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 14.0, 17)).is_empty()
func _dry_spaces(c: Vector3) -> void:
	var a := PackedVector4Array(); var b := PackedVector4Array(); var pl := get_tree().get_first_node_in_group("player") as Player
	if pl and pl.vehicle and is_instance_valid(pl.vehicle) and pl.vehicle.roofed(): var v: Node3D = pl.vehicle; var S: Vector3 = v.spec.size; var f := v.global_transform.basis.z; var g := Vector2(f.x, f.z).normalized(); a.append(Vector4(v.global_position.x, v.global_position.y, v.global_position.z, S.x * 0.5)); b.append(Vector4(g.x, g.y, S.z * 0.5, S.y))
	for u in Umbrella.all:
		if a.size() >= 8: break
		if u.is_visible_in_tree() and u.global_position.distance_squared_to(c) < 200.0: a.append(Vector4(u.global_position.x, u.global_position.y, u.global_position.z, Umbrella.R * 0.92 * u.open)); b.append(Vector4(0, 1, Umbrella.R * 0.92 * u.open, 0.70))
	var n := a.size(); a.resize(8); b.resize(8); for k in ["rain", "land"]: var m := WaterFx.mat(k); m.set_shader_parameter("dries", n); m.set_shader_parameter("drybox", a); m.set_shader_parameter("dry_axis", b)
