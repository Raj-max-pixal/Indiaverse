class_name World extends Node3D
## Streams city chunks around a focus point: worker threads build data, the main thread commits a little per frame.
const S := 80.0
const LIMIT := Rect2i(-12, -12, 17, 24)          # playable chunks in x and z
static var night := 0.0
var focus: Node3D
var chunks := {}
var _jobs := {}
var _ready_q: Array = []
var _mx := Mutex.new()
var _sea: MeshInstance3D
var _lamps: Array[OmniLight3D] = []
var _tick := 0.0

static func clamp_pos(p: Vector3) -> Vector3: return Vector3(clampf(p.x, LIMIT.position.x * S + 8, 400.0), p.y, clampf(p.z, LIMIT.position.y * S + 8, LIMIT.end.y * S - 8))
static func place_name(p: Vector3) -> String:
	if p.x > 316: return "Beach Road · கடற்கரை சாலை"
	var c := Vector2i(floori(p.x / S), floori(p.z / S)); var k := ChunkBuilder.kind_of(c.x, c.y)
	if k == "temple": return "Koil Street · கோயில் தெரு"
	if k == "park": return "Poonga · பூங்கா"
	return "Market Road · சந்தை சாலை" if absf(p.z) < 26 else "Kathir Street · கதிர் தெரு"

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var g := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = WorldBoundaryShape3D.new(); g.add_child(c); add_child(g)
	_sea = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(1400, 1600); p.subdivide_width = 110; p.subdivide_depth = 90; _sea.mesh = p; _sea.material_override = Mats.get_mat("sea"); _sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _sea.position = Vector3(386 + 700, -0.22, 0); add_child(_sea)
	for i in 6: var l := OmniLight3D.new(); l.omni_range = 13; l.light_color = Color(1, 0.74, 0.42); l.light_energy = 0; l.shadow_enabled = false; add_child(l); _lamps.append(l)
	for n in ["asphalt", "paving", "plaster", "concrete", "rooftile", "ground", "sand", "carving", "bark", "shutter", "signs", "glass", "flat", "metal", "gold", "kolam", "wire", "interior", "bulb"]: Mats.get_mat(n)
	Settings.changed.connect(_ranges)
func chunk_of(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / S), floori(p.z / S))
func ready_at(p: Vector3) -> bool: return chunks.has(chunk_of(p))
func pending() -> int: return _jobs.size() + _ready_q.size()

func _process(dt: float) -> void:
	if not focus: return
	_tick -= dt; var f := focus.global_position; var c := chunk_of(f); _sea.position.z = roundf(f.z / 20) * 20
	if _tick <= 0:
		_tick = 0.25; var R: int = Settings.v.view_chunks; var want: Array[Vector2i] = []
		for x in range(-R, R + 1): for z in range(-R, R + 1): var k := c + Vector2i(x, z); if LIMIT.has_point(k) and not chunks.has(k) and not _jobs.has(k): want.append(k)
		want.sort_custom(func(a, b): return (Vector2(a) + Vector2(0.5, 0.5) - Vector2(f.x, f.z) / S).length_squared() < (Vector2(b) + Vector2(0.5, 0.5) - Vector2(f.x, f.z) / S).length_squared())
		for k in want: if _jobs.size() < 4: _jobs[k] = WorkerThreadPool.add_task(_build.bind(k))
		for k in chunks.keys(): if absi(k.x - c.x) > R + 1 or absi(k.y - c.y) > R + 1: chunks[k].queue_free(); chunks.erase(k)
		_place_lamps(f)
	_mx.lock(); var job = _ready_q.pop_front() if _ready_q.size() > 0 else null; _mx.unlock()
	if job: WorkerThreadPool.wait_for_task_completion(_jobs[job[0]]); _jobs.erase(job[0]); _commit(job[0], job[1])

func _build(k: Vector2i) -> void:
	var b := ChunkBuilder.new().build(k.x, k.y); _mx.lock(); _ready_q.append([k, b]); _mx.unlock()

func _commit(k: Vector2i, b: ChunkBuilder) -> void:
	var n := Node3D.new(); n.position = Vector3(k.x * S, 0, k.y * S); n.set_meta("lights", b.lights)
	for q in [["base", b.base], ["detail", b.detail]]:
		if q[1].surfs.is_empty(): continue
		var m := MeshInstance3D.new(); m.name = q[0]; m.mesh = q[1].commit(); m.set_meta("k", 1.0 if q[0] == "detail" else 0.0); n.add_child(m)
		if q[0] == "detail": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in b.inst:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.mesh(p); mm.instance_count = b.inst[p].size()
		for i in mm.instance_count: mm.set_instance_transform(i, b.inst[p][i]); mm.set_instance_color(i, b.tint[p][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.set_meta("k", Props.RANGE.get(p, 0.9)); n.add_child(mi)
	var body := StaticBody3D.new()
	for s in b.solids: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s[1]; c.shape = x; c.transform = s[0]; body.add_child(c)
	n.add_child(body); add_child(n); chunks[k] = n; _range(n)
func _range(n: Node3D) -> void:
	for m in n.get_children(): if m is GeometryInstance3D and m.get_meta("k", 0.0) > 0: m.visibility_range_end = Settings.v.detail_range * m.get_meta("k") + 40; m.visibility_range_end_margin = 8
func _ranges() -> void: for k in chunks: _range(chunks[k])
func _place_lamps(f: Vector3) -> void:
	var all: Array[Vector3] = []
	if night > 0.05: for k in chunks: if (chunks[k].position + Vector3(40, 0, 40) - f).length() < 130: for p in chunks[k].get_meta("lights"): all.append(chunks[k].position + p)
	all.sort_custom(func(a, b): return a.distance_squared_to(f) < b.distance_squared_to(f)); var cnt := 6 if Settings.v.shadows > 1 else 4
	for i in _lamps.size(): _lamps[i].visible = i < all.size() and i < cnt; _lamps[i].light_energy = 2.2 * night; if i < all.size(): _lamps[i].position = all[i]
func _exit_tree() -> void: for k in _jobs: WorkerThreadPool.wait_for_task_completion(_jobs[k])
