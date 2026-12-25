class_name World extends Node3D
## Streams one real place around a focus point. Near chunks are fully detailed; the rest of the city stays visible as a light skyline.
const TILE := 4                      # chunks per skyline tile side
static var night := 0.0
static var P: Place
static var spots: Array = []         # live list of things people can use near the player: [kind, position, yaw]
var focus: Node3D
var chunks := {}
var cover := GroundCover.new()
var _jobs := {}
var _ready_q: Array = []
var _far := {}
var _far_n := 0
var _mx := Mutex.new()
var _root: Node3D
var sea := Sea.new()
var _lamps: Array[OmniLight3D] = []
var _tick := 0.0

static func clamp_pos(p: Vector3) -> Vector3: return P.clamp_pos(p) if P else p
static func place_name(p: Vector3) -> String: return P.street_name(p) if P else ""
static func ground(p: Vector3) -> float: return P.height(p.x, p.z) if P else 0.0
static var space: World3D
## What really holds p up, as built: street, bridge deck or platform. INF where nothing is loaded.
static func surface(p: Vector3, up := 1.0, down := 4.0) -> float:
	if not space: return INF
	var r := space.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p - Vector3.UP * down, 1)); return r.position.y if r else INF
## Height for something on wheels at q that was at height y: it follows the built surface and can neither jump nor hang.
static func ride(y: float, q: Vector3, v: float, dt: float, deck := false) -> float:
	var g := surface(Vector3(q.x, q.y if absf(q.y - y) > 1.3 else y, q.z)); var t := (g if g != INF and not (deck and g < q.y - 0.8) else q.y - 0.05) + 0.05      # a deck may still be loading
	return t if absf(t - y) > 2.0 else move_toward(y, t, (1.0 + absf(v) * 0.6) * dt)
## Depth of sea or river water above the ground at p, 0 when dry.
static func water_level() -> float: return 0.0 if P and P.sea else -999.0

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 10: var l := OmniLight3D.new(); l.omni_range = 17; l.light_color = Color(1, 0.74, 0.42); l.light_energy = 0; l.shadow_enabled = false; add_child(l); _lamps.append(l)
	space = get_world_3d(); add_child(sea); add_child(cover); Settings.changed.connect(_ranges)

## Switches the world to another real place. Everything from the old one is freed.
func open(id: String) -> void:
	if P and P.id == id and _root: return
	_finish_jobs(); P = Place.load_place(id); Place.cur = P; Sea.load_for(P); spots.clear(); chunks.clear(); _far.clear(); _far_n = 0
	if _root: _root.queue_free()
	_root = Node3D.new(); _root.name = "Place"; add_child(_root); Mats.use_place(P); Props.reset()
	for n in ["asphalt", "paving", "plaster", "concrete", "apron", "ballast", "rail", "blob", "tile", "cloth", "gloss", "wood", "signpaint", "trainwin", "beacon", "room_light", "daylight", "rooftile", "carving", "shutter", "signs", "signs2", "goods", "jet", "drip", "pool", "glass", "flat", "paint", "metal", "wire", "interior", "bulb", "sandstone", "granite", "rock", "gold", "tin", "road", "leaf_a", "leaf_b", "leaf_palm"]: Mats.get_mat(n)
	_root.add_child(Landmarks.build(P)); _outer(); cover.open(P)
	sea.open(P)
	var n := int(ceil(float(P.nc) / TILE)); _far_n = n * n
	for x in n: for z in n: var k := Vector2i(x, z); _far[k] = null; var c := k * TILE; _jobs["f%d_%d" % [x, z]] = WorkerThreadPool.add_task(_build_far.bind(k, c))
	_tick = 0
## Hills and coast beyond the playable square.
func _outer() -> void:
	var F: float = P.head.far; var n := int(P.head.far_n); var st := PackedVector3Array(); var nr := PackedVector3Array(); var ix := PackedInt32Array(); var g := 2 * F / (n - 1)
	for j in n:
		for i in n:
			var y := P.far[j * n + i]; var x := -F + i * g; var z := -F + j * g; var inside := absf(x) < P.R + g and absf(z) < P.R + g; if inside: y = P.height(clampf(x, -P.R, P.R), clampf(z, -P.R, P.R)) - (0.0 if absf(x) >= P.R - 1 or absf(z) >= P.R - 1 else 12.0)
			st.append(Vector3(x, y, z)); nr.append(Vector3(P.far[j * n + maxi(i - 1, 0)] - P.far[j * n + mini(i + 1, n - 1)], 2 * g, P.far[maxi(j - 1, 0) * n + i] - P.far[mini(j + 1, n - 1) * n + i]).normalized())
	for j in n - 1:
		for i in n - 1:
			var x := -F + (i + 0.5) * g; var z := -F + (j + 0.5) * g; if absf(x) < P.R - g and absf(z) < P.R - g: continue
			var k := j * n + i; ix.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
	_root.add_child(_mesh([[st, nr, ix, "far_terrain"]]))
func _mesh(parts: Array) -> MeshInstance3D:
	var m := ArrayMesh.new(); var mi := MeshInstance3D.new()
	for q in parts: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = q[0]; a[Mesh.ARRAY_NORMAL] = q[1]; a[Mesh.ARRAY_INDEX] = q[2]; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(m.get_surface_count() - 1, Mats.get_mat(q[3]))
	mi.mesh = m; return mi
static func _surf(m: ArrayMesh, w: ChunkBuilder.Walls, mat: String, far: bool) -> void:
	if w.i.is_empty(): return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = w.v; a[Mesh.ARRAY_NORMAL] = w.n; a[Mesh.ARRAY_TEX_UV] = w.u; a[Mesh.ARRAY_COLOR] = w.c; a[Mesh.ARRAY_INDEX] = w.i; var f := 0
	if w.u2.size() > 0: a[Mesh.ARRAY_TEX_UV2] = w.u2
	if far: a[Mesh.ARRAY_CUSTOM0] = w.q; f = Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, f); m.surface_set_material(m.get_surface_count() - 1, Mats.get_mat(mat))

func chunk_of(p: Vector3) -> Vector2i: return P.chunk_of(p)
func ready_at(p: Vector3) -> bool: return chunks.has(chunk_of(p))
func pending() -> int: return _jobs.size() + _ready_q.size()
func loading() -> float:             # 0..1 while entering a place
	if not P or not focus: return 0.0
	var c := chunk_of(focus.global_position); var need := 0; var have := 0
	for x in range(-1, 2): for z in range(-1, 2): var k := c + Vector2i(x, z); if P.has_chunk(k): need += 1; have += int(chunks.has(k))
	var f := 0; for k in _far: f += int(_far[k] != null)
	return 0.5 * have / maxf(need, 1) + 0.5 * f / maxf(_far_n, 1)

func _process(dt: float) -> void:
	if not focus or not P: return
	_tick -= dt; var f := focus.global_position; var c := chunk_of(f); sea.follow(f, dt)
	cover.update(f)
	if _tick <= 0:
		_tick = 0.25; var R: int = Settings.v.view_chunks; var want: Array[Vector2i] = []; var near := 0
		for x in range(-R, R + 1): for z in range(-R, R + 1): var k := c + Vector2i(x, z); if P.has_chunk(k) and not chunks.has(k) and not _jobs.has(k): want.append(k)
		var at := Vector2(f.x + P.R, f.z + P.R) / P.CH - Vector2(0.5, 0.5); want.sort_custom(func(a, b): return (Vector2(a) - at).length_squared() < (Vector2(b) - at).length_squared())
		for k in _jobs: if k is Vector2i: near += 1
		for k in want: if near < 4: near += 1; _jobs[k] = WorkerThreadPool.add_task(_build.bind(k, P), true)
		for k in chunks.keys(): if absi(k.x - c.x) > R + 1 or absi(k.y - c.y) > R + 1: _drop(k)
		_place_lamps(f)
	_mx.lock(); var job = _ready_q.pop_front() if _ready_q.size() > 0 else null; _mx.unlock()
	if job:
		WorkerThreadPool.wait_for_task_completion(_jobs[job[0]]); _jobs.erase(job[0])
		if job[0] is Vector2i: _commit(job[0], job[1])
		else: _commit_far(job[2], job[1])
func _build(k: Vector2i, p: Place) -> void: var b := ChunkBuilder.new().build(p, k); _mx.lock(); _ready_q.push_front([k, b]); _mx.unlock()
func _build_far(k: Vector2i, c: Vector2i) -> void: var b := ChunkBuilder.new().build_far(P, c, TILE); _mx.lock(); _ready_q.append(["f%d_%d" % [k.x, k.y], b, k]); _mx.unlock()
func _drop(k: Vector2i) -> void: Mats.set_loaded(k, false); chunks[k].queue_free(); chunks.erase(k); _spots()
func _spots() -> void: spots.clear(); for k in chunks: spots.append_array(chunks[k].get_meta("spots"))

func _commit(k: Vector2i, b: ChunkBuilder) -> void:
	var n := Node3D.new(); n.position = b.O; n.set_meta("lights", b.lights); n.set_meta("spots", b.spots)
	var g := _mesh([[b.ter[0], b.ter[1], b.ter[2], "terrain"]]); n.add_child(g); var lay := ArrayMesh.new()
	for q in b.ground: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = b.ground[q]; a[Mesh.ARRAY_NORMAL] = _ups(b.ground[q].size()); lay.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); lay.surface_set_material(lay.get_surface_count() - 1, Mats.get_mat(q))
	if lay.get_surface_count() > 0: var l := MeshInstance3D.new(); l.mesh = lay; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(l)
	var wm := ArrayMesh.new(); _surf(wm, b.walls, "wall", false); _surf(wm, b.roofs, "roof", false)
	if wm.get_surface_count() > 0: var w := MeshInstance3D.new(); w.mesh = wm; n.add_child(w)
	for q in [["base", b.base], ["detail", b.detail]]:
		if q[1].surfs.is_empty(): continue
		var m := MeshInstance3D.new(); m.name = q[0]; m.mesh = q[1].commit(); m.set_meta("k", 1.0 if q[0] == "detail" else 3.2); n.add_child(m); if q[0] == "detail": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("shops", b._trades.map(func(q): return [q[0] + b.O, q[1]]))      # where which trade stands
	for c in b.near: var g2 := MeshInstance3D.new(); g2.name = "goods"; g2.mesh = b.near[c].commit(); g2.set_meta("k", 0.3); g2.set_meta("close", true); g2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g2)
	_props(n, b)
	var ground_ := StaticBody3D.new(); var c := CollisionShape3D.new(); var cs := ConcavePolygonShape3D.new(); cs.set_faces(b.floor_); c.shape = cs; ground_.add_child(c); n.add_child(ground_)
	var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0
	if b.hull.size() > 0: var hc := CollisionShape3D.new(); var hs := ConcavePolygonShape3D.new(); hs.backface_collision = true; hs.set_faces(b.hull); hc.shape = hs; body.add_child(hc)
	for s in b.solids: var sc := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s[1]; sc.shape = x; sc.transform = s[0]; body.add_child(sc)
	n.set_meta("body", body); n.add_child(body); _root.add_child(n); chunks[k] = n; Mats.set_loaded(k, true); _range(n); _shore_spots(k, b.spots); b.spots = b.spots.filter(func(q): return q[0] in ["shop", "trade", "tea", "stall", "vendor", "temple"] or Nav.at(P, q[1]) < 0); n.set_meta("spots", b.spots); spots.append_array(b.spots)
	if Wreck.current: Wreck.current.apply(n)
## Places at the water's edge where people paddle and splash.
func _shore_spots(k: Vector2i, out: Array) -> void:
	if not P.sea: return
	var r := RandomNumberGenerator.new(); r.seed = k.x * 977 + k.y; var got := 0
	for i in 60:
		var p := Vector3((k.x + r.randf()) * P.CH - P.R, 0, (k.y + r.randf()) * P.CH - P.R); var h := P.height(p.x, p.z); if h > -0.25 or h < -0.75 or Sea.field(p).y < 0.25: continue
		if P.height(p.x, p.z) - P.height(p.x + 3, p.z + 3) > 1.0: continue
		p.y = h; var o := Sea.out(p); out.append(["wade", p, atan2(o.x, o.z) + r.randf_range(-1.2, 1.2)]); got += 1; if got >= 5: return

static func _ups(n: int) -> PackedVector3Array: var a := PackedVector3Array(); a.resize(n); a.fill(Vector3.UP); return a
const MARKS := {"pole": "pole", "trash": "bin", "neem": "tree", "rain": "tree", "palm": "tree", "oak": "tree", "jack": "tree", "shrub_a": "tree"}
func _props(n: Node3D, b: ChunkBuilder) -> void:
	var marks := {}; n.set_meta("marks", marks)      # poles, bins and trees, for the people who look after them
	for p in b.inst:
		if p in Props.LITE: _parked(n, b, p); continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.mesh(p); mm.instance_count = b.inst[p].size()
		for i in mm.instance_count: mm.set_instance_transform(i, b.inst[p][i]); mm.set_instance_color(i, b.tint[p][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.set_meta("k", Props.RANGE.get(p, 0.9)); mi.set_meta("tree", p); n.add_child(mi)
		if MARKS.has(p): var pts: Array = marks.get(MARKS[p], []); for t in b.inst[p]: pts.append(t.origin); marks[MARKS[p]] = pts
		if Loose.MASS.has(p) or Wreck.KINDS.has(p):
			var at := PackedVector3Array()
			for t in b.inst[p]: at.append(t.origin)
			mi.set_meta("at", at); mi.set_meta("xf", b.inst[p]); mi.set_meta("tints", b.tint[p])
## Parked vehicles stand in small groups, so that only the ones close to you are drawn in full.
func _parked(n: Node3D, b: ChunkBuilder, p: String) -> void:
	var g := {}
	for i in b.inst[p].size():
		var o: Vector3 = b.inst[p][i].origin; var c := Vector2i(floori(o.x / 14.0), floori(o.z / 14.0))
		if not g.has(c): g[c] = []
		g[c].append(i)
	for c in g:
		var L: Array = g[c]; var pair := []; var mid := Vector3.ZERO; for i in L: mid += b.inst[p][i].origin / L.size()
		for far in 2:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.lite(p) if far else Props.mesh(p); mm.instance_count = L.size()
			for j in L.size(): var t: Transform3D = b.inst[p][L[j]]; mm.set_instance_transform(j, Transform3D(t.basis, t.origin - mid)); mm.set_instance_color(j, b.tint[p][L[j]])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = mid; n.add_child(mi); pair.append(mi)
			if far: mi.visibility_range_begin = Props.NEAR; mi.set_meta("k", 0.45); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Settings.v.shadows > 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: mi.visibility_range_end = Props.NEAR
		pair[0].set_meta("tree", p); pair[0].set_meta("lite", pair[1])
		if Loose.MASS.has(p):
			var at := PackedVector3Array(); var xf := []; var ti := []; for i in L: at.append(b.inst[p][i].origin); xf.append(b.inst[p][i]); ti.append(b.tint[p][i])
			pair[0].set_meta("at", at); pair[0].set_meta("xf", xf); pair[0].set_meta("tints", ti)
func _commit_far(k: Vector2i, b: ChunkBuilder) -> void:
	var n := Node3D.new(); n.position = b.O; n.add_child(_mesh([[b.ter[0], b.ter[1], b.ter[2], "far_terrain"]])); n.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var wm := ArrayMesh.new(); _surf(wm, b.walls, "far_wall", true); _surf(wm, b.roofs, "far_roof", true)
	if wm.get_surface_count() > 0: var w := MeshInstance3D.new(); w.mesh = wm; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(w)
	_props(n, b); for m in n.get_children(): if m is MultiMeshInstance3D: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("k", 0.0); m.visibility_range_end = 900.0 + 300.0 * Settings.v.shadows
	n.set_meta("far", true); _root.add_child(n); _far[k] = n
func _range(n: Node3D) -> void:
	var d: float = Settings.v.detail_range
	for m in n.get_children():
		if not m is GeometryInstance3D or not m.has_meta("k"): continue
		var k: float = m.get_meta("k")
		if m.has_meta("close"): m.visibility_range_end = 32 + d * 0.3; m.visibility_range_end_margin = 4      # small goods in front of the shops
		elif m.has_meta("tree") and k == 0.0: m.visibility_range_end = d * 0.75 + 45; m.visibility_range_end_margin = 0
		elif k < 0: m.visibility_range_begin = d * 0.75 + 45; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif k > 0: m.visibility_range_end = d * k + 60; m.visibility_range_end_margin = 8
func _ranges() -> void: for k in chunks: _range(chunks[k])
## Every lamp of the neighbourhood as a pool of light in one picture (2 m per dot), read by the ground, road and wall shaders.
var _pool_img: Image
var _pool_tex: ImageTexture
var _pool_key := 0
static var _blots: Array[Image] = []
func _blot(r: int, c: Color) -> Image:
	var im := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2: for x in r * 2: var d := Vector2(x + 0.5 - r, y + 0.5 - r).length() / r; var a := maxf(0.0, 1.0 - d * d); im.set_pixel(x, y, Color(c.r, c.g, c.b, a * a * (0.35 + 0.65 * exp(-d * 2.2))))
	return im
func _paint_lamps(f: Vector3) -> void:
	var o := Vector2(snappedf(f.x, 64.0) - 256.0, snappedf(f.z, 64.0) - 256.0); var hr := int(GameState.hour); var key := hash([o, chunks.keys(), hr]); if key == _pool_key: return
	_pool_key = key; if _blots.is_empty(): _blots = [_blot(11, Color(1.0, 0.60, 0.27)), _blot(6, Color(1.0, 0.80, 0.55))]
	if not _pool_img: _pool_img = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	_pool_img.fill(Color.BLACK)
	for k in chunks: for p in chunks[k].get_meta("lights"): _pool_img.blend_rect(_blots[0], Rect2i(0, 0, 22, 22), Vector2i(int((p.x - o.x) / 2) - 11, int((p.z - o.y) / 2) - 11))
	if hr >= 17 and hr < 23: for q in spots: if q[0] in ["shop", "tea", "stall"]: _pool_img.blend_rect(_blots[1], Rect2i(0, 0, 12, 12), Vector2i(int((q[1].x - o.x) / 2) - 6, int((q[1].z - o.y) / 2) - 6))
	if _pool_tex: _pool_tex.update(_pool_img)
	else: _pool_tex = ImageTexture.create_from_image(_pool_img); RenderingServer.global_shader_parameter_set("lamp_map", _pool_tex)
	RenderingServer.global_shader_parameter_set("lamp_at", Vector4(o.x, o.y, 512, 0))
func _place_lamps(f: Vector3) -> void:
	if night > 0.02: _paint_lamps(f)
	var all: Array[Vector3] = []
	if night > 0.05: for k in chunks: if (chunks[k].position - f).length() < 160 + absf(chunks[k].position.y - f.y): for p in chunks[k].get_meta("lights"): all.append(p)
	if night > 0.05: for q in spots: if q[0] in ["shop", "tea", "stall"] and q[1].distance_squared_to(f) < 1600: all.append(q[1] + Vector3(sin(q[2]), 0, cos(q[2])) * -0.6 + Vector3.UP * 2.3)     # open shops light the street
	all.sort_custom(func(a, b): return a.distance_squared_to(f) < b.distance_squared_to(f)); var kept: Array[Vector3] = []
	for p in all: if kept.size() < 10 and not kept.any(func(o): return o.distance_squared_to(p) < 36): kept.append(p)
	all = kept; var cnt: int = [4, 6, 8, 10, 10][Settings.v.shadows]
	for i in _lamps.size(): _lamps[i].visible = i < all.size() and i < cnt; _lamps[i].light_energy = 2.4 * night; if i < all.size(): _lamps[i].position = all[i]
func _finish_jobs() -> void:
	for k in _jobs: WorkerThreadPool.wait_for_task_completion(_jobs[k])
	_jobs.clear(); _ready_q.clear(); cover.stop()
func _exit_tree() -> void: _finish_jobs()
