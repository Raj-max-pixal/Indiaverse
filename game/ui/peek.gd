class_name Peek extends SubViewportContainer
## A place seen in 3D before you go there: the real streets and houses around a point, built by the same builder as the game world, in a small world of their own.
const REACH := 1                 # blocks on every side of the middle one
var ready_ := 0                  # blocks standing, of want_
var want_ := 0
var _vp := SubViewport.new()
var _cam := Camera3D.new()
var _root: Node3D
var _mid := Vector3.ZERO
var _yaw := 0.6
var _pitch := 0.62
var _dist := 150.0
var _token := 0
var _mx := Mutex.new()
var _q := []
var _tasks := []
var _drag := false
var _idle := 0.0
var _pinned := MeshInstance3D.new()
static var _kept: Place = null
func _init() -> void: stretch = true
func _ready() -> void:
	_vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_2X; _vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(_vp); _vp.add_child(_cam); _cam.fov = 48; _cam.far = 1500; _cam.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.62, 0.78, 0.92); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.86, 0.95); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.fog_enabled = true; e.fog_light_color = e.background_color; e.fog_density = 0.0005; _cam.environment = e
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.85, 0.7, 0); s.light_energy = 1.05; s.light_color = Color(1, 0.95, 0.86); s.shadow_enabled = Settings.v.shadows > 1; s.directional_shadow_max_distance = 320; _vp.add_child(s)
	var c := CylinderMesh.new(); c.top_radius = 1.6; c.bottom_radius = 0.1; c.height = 7.0; _pinned.mesh = c; var m := StandardMaterial3D.new(); m.albedo_color = Style.VERM; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.no_depth_test = true; m.render_priority = 5; _pinned.material_override = m; _pinned.visible = false; _vp.add_child(_pinned)
static func can(id: String) -> bool: return World.P != null and id == World.P.id or FileAccess.file_exists(Place.path_of(id, ".place"))
## Shows the surroundings of a point (metres in that place).
func show_at(id: String, p: Vector3) -> void:
	_token += 1; if _root: _root.queue_free()
	_root = Node3D.new(); _vp.add_child(_root); ready_ = 0; want_ = 0; _pinned.visible = false; _mx.lock(); _q.clear(); _mx.unlock(); _mid = p; _idle = 0; _dist = 150.0; _look()
	if World.P and id == World.P.id: _start(World.P, _token)
	elif _kept and _kept.id == id: _start(_kept, _token)
	else: _tasks.append(WorkerThreadPool.add_task(_fetch.bind(id, _token)))
func _fetch(id: String, t: int) -> void: var P := Place.load_place(id); _start.call_deferred(P, t)
func _start(P: Place, t: int) -> void:
	if t != _token or P == null: return
	if P != World.P: _kept = P
	_mid.y = P.height(_mid.x, _mid.z); _pinned.position = _mid + Vector3.UP * 16.0; _pinned.visible = true; _ground(P); _look(); var c := P.chunk_of(_mid); var L: Array[Vector2i] = [c]
	for x in range(-REACH, REACH + 1): for z in range(-REACH, REACH + 1): if x != 0 or z != 0: L.append(c + Vector2i(x, z))
	for k in L: if P.has_chunk(k): want_ += 1; _tasks.append(WorkerThreadPool.add_task(_build.bind(P, k, t)))
func _build(P: Place, k: Vector2i, t: int) -> void:
	if t != _token: return
	var b := ChunkBuilder.new().build(P, k); _mx.lock(); _q.append([t, b]); _mx.unlock()
## The ground wears the picture of the map, so fields, water and parks have their colours.
func _ground(P: Place) -> void:
	var m := StandardMaterial3D.new(); m.albedo_texture = Place.picture(P.id); m.albedo_color = Color(0.66, 0.70, 0.62); m.metallic_specular = 0.0; m.roughness = 1.0; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 44; var F := 330.0
	for j in n:
		for i in n:
			var x := clampf(_mid.x + (float(i) / (n - 1) - 0.5) * 2 * F, -P.R, P.R); var z := clampf(_mid.z + (float(j) / (n - 1) - 0.5) * 2 * F, -P.R, P.R); st.set_normal(P.normal(x, z)); st.set_uv(Vector2((x + P.R) / (2 * P.R), (z + P.R) / (2 * P.R))); st.add_vertex(Vector3(x, P.height(x, z) - 0.06, z))
	for j in n - 1:
		for i in n - 1: var k := j * n + i; for q in [k, k + 1, k + n + 1, k, k + n + 1, k + n]: st.add_index(q)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m; _root.add_child(mi)
	if P.sea: var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1600, 1600); w.mesh = pm; var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.10, 0.36, 0.46, 0.86); wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; wm.roughness = 0.12; w.material_override = wm; w.position = Vector3(_mid.x, 0, _mid.z); _root.add_child(w)
func _commit(b: ChunkBuilder) -> void:
	var n := Node3D.new(); n.position = b.O; var lay := ArrayMesh.new()
	for q in b.ground: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = b.ground[q]; a[Mesh.ARRAY_NORMAL] = World._ups(b.ground[q].size()); lay.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); lay.surface_set_material(lay.get_surface_count() - 1, _flat(q))
	if lay.get_surface_count() > 0: var l := MeshInstance3D.new(); l.mesh = lay; n.add_child(l)
	var wm := ArrayMesh.new(); World._surf(wm, b.walls, "wall", false); World._surf(wm, b.roofs, "roof", false); if wm.get_surface_count() > 0: var w := MeshInstance3D.new(); w.mesh = wm; n.add_child(w)
	for q in [b.base, b.detail]: if not q.surfs.is_empty(): var m := MeshInstance3D.new(); m.mesh = q.commit(); n.add_child(m)
	for p in b.inst:
		if p.begins_with("far_"): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.lite(p) if p in Props.LITE else Props.mesh(p); mm.instance_count = b.inst[p].size()
		for i in mm.instance_count: mm.set_instance_transform(i, b.inst[p][i]); mm.set_instance_color(i, b.tint[p][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; n.add_child(mi)
	_root.add_child(n); ready_ += 1
static var _f := {}
static func _flat(k: String) -> Material:      # streets here do not use the open place's ground pictures
	if not _f.has(k): var m := StandardMaterial3D.new(); m.albedo_color = {"road": Color(0.23, 0.23, 0.25), "walk": Color(0.62, 0.59, 0.54), "path": Color(0.60, 0.50, 0.38), "water": Color(0.14, 0.38, 0.46), "apron": Color(0.45, 0.45, 0.46)}.get(k, Color(0.4, 0.4, 0.4)); m.roughness = 0.95 if k != "water" else 0.15; _f[k] = m
	return _f[k]
func _look() -> void:
	var a := _mid + Vector3.UP * 5.0; _cam.position = a + Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch)) * _dist; _cam.look_at_from_position(_cam.position, a)
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_idle += dt; if _idle > 2.0: _yaw += dt * 0.12
	_look(); _mx.lock(); var j = _q.pop_front() if _q.size() > 0 else null; _mx.unlock(); if j and j[0] == _token: _commit(j[1])
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: _drag = e.pressed
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _dist = maxf(28, _dist * 0.86)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _dist = minf(330, _dist * 1.16)
		_idle = 0; accept_event()
	elif e is InputEventMouseMotion and _drag: _yaw -= e.relative.x * 0.008; _pitch = clampf(_pitch + e.relative.y * 0.006, 0.08, 1.45); _idle = 0; accept_event()
func _exit_tree() -> void:
	_token += 1; for t in _tasks: WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()
