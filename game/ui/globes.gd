class_name Globes extends SubViewportContainer
## Choosing a town as a row of glass globes: in each stands a small piece of that town, its real streets and houses, with traffic running through. Click the middle one and you go in through the glass.
const SHOW := 5
const RADIUS := 1.0
var main: Node
var ids: Array = []
var at := 0
var inside := -1.0                 # 0..1 while the camera flies through the glass
var _slide := 0.0
var _vp := SubViewport.new()
var _cam := Camera3D.new()
var _g := {}                       # id -> {node, city, cars}
var _token := 0
var _mx := Mutex.new()
var _q := []
var _tasks := []
var _name := Style.label("", 40, Style.MARI, true, 800)
var _sub := Style.label("", 18, Style.CREAM)
static var _glass: ShaderMaterial
func _init() -> void: stretch = true
func _ready() -> void:
	ids = Place.index().keys(); ids.sort_custom(func(a, b): return str(Place.index()[a].name) < str(Place.index()[b].name)); at = maxi(0, ids.find(World.P.id if World.P else GameState.place)); _slide = at
	_vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_2X; _vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(_vp); _vp.add_child(_cam); _cam.fov = 40; _cam.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.055, 0.035, 0.075); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.80, 0.84, 1.0); e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; _cam.environment = e
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.6, 0); s.light_energy = 1.15; s.light_color = Color(1, 0.93, 0.80); _vp.add_child(s)
	var b := MeshBuilder.new(); b.box("wood", Vector3(0, -1.32, 0), Vector3(40, 0.12, 2.6), Color(0.24, 0.12, 0.07), "ft"); var m := MeshInstance3D.new(); m.mesh = b.commit(); _vp.add_child(m)
	for q in [_name, _sub]: add_child(q); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.mouse_filter = MOUSE_FILTER_IGNORE; q.top_level = false
	_place_text(); resized.connect(_place_text); _fill()
func _place_text() -> void: _name.position = Vector2(0, size.y - 96); _name.size = Vector2(size.x, 50); _sub.position = Vector2(0, size.y - 42); _sub.size = Vector2(size.x, 26)
static func glass() -> ShaderMaterial:
	if _glass: return _glass
	var s := Shader.new(); s.code = "shader_type spatial; render_mode blend_mix, unshaded, cull_back, depth_draw_never;\nvoid fragment() { float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); vec3 r = reflect(-VIEW, NORMAL); float w = smoothstep(0.80, 0.97, dot(normalize(r), normalize(vec3(-0.55, 0.65, 0.55)))); ALBEDO = mix(vec3(0.62, 0.82, 1.0), vec3(1.0), w); ALPHA = clamp(0.05 + f * 0.62 + w * 0.55, 0.0, 0.92); }"
	_glass = ShaderMaterial.new(); _glass.shader = s; return _glass
func _x(i: int) -> float: return (i - _slide) * 2.45
func _fill() -> void:
	var want := []; for d in [0, 1, -1, 2, -2]: if at + d >= 0 and at + d < ids.size(): want.append(ids[at + d])
	for id in _g.keys(): if not id in want: _g[id].node.queue_free(); _g.erase(id)
	for id in want:
		if _g.has(id): continue
		var n := Node3D.new(); _vp.add_child(n); var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = RADIUS; sm.height = RADIUS * 2; sm.radial_segments = 40; sm.rings = 20; b.mesh = sm; b.material_override = glass(); n.add_child(b)
		var f := MeshBuilder.new(); f.lathe("wood", Vector3(0, -1.26, 0), [Vector2(0.78, 0), Vector2(0.80, 0.08), Vector2(0.62, 0.20), Vector2(0.58, 0.34)], 32, Color(0.30, 0.15, 0.08)); f.lathe("gloss", Vector3(0, -1.10, 0), [Vector2(0.70, 0), Vector2(0.70, 0.03)], 32, Color(0.85, 0.62, 0.18)); var fm := MeshInstance3D.new(); fm.mesh = f.commit(); n.add_child(fm)
		var c := Node3D.new(); c.position.y = -0.34; n.add_child(c); var disc := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.93; cy.bottom_radius = 0.74; cy.height = 0.30; cy.radial_segments = 40; disc.mesh = cy; var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.30, 0.24, 0.16); dm.roughness = 1.0; disc.material_override = dm; disc.position.y = -0.155; c.add_child(disc)
		_g[id] = {"node": n, "city": c, "cars": [], "asked": false, "st": 0}
	_ask(); _tell()
func _ask() -> void:      # towns are read one after the other, the one in the middle first
	if _busy: return
	for d in [0, 1, -1]:
		var i: int = at + d; if i < 0 or i >= ids.size() or not _g.has(ids[i]) or _g[ids[i]].asked or not Peek.can(ids[i]): continue
		_g[ids[i]].asked = true; _busy = true; _tasks.append(WorkerThreadPool.add_task(_read.bind(ids[i], World.P if World.P and World.P.id == ids[i] else null))); return
var _busy := false
var took := 0
## On a thread: the piece of the town round its middle, houses only as shells, and some of its streets for the traffic.
func _read(id: String, P: Place) -> void:
	var t0 := Time.get_ticks_msec(); if P == null: P = Place.load_place(id)
	var out := {"id": id, "b": [], "ways": [], "y": 0.0}; if P == null: _give(out); return
	var sp: Vector3 = Vector3(P.head.spawn[0], 0, P.head.spawn[2]) if P.head.has("spawn") else Vector3.ZERO; var c := P.chunk_of(sp - Vector3(P.CH / 2, 0, P.CH / 2)); var O := Vector3.ZERO
	for x in [0, 1]: for z in [0, 1]: if P.has_chunk(c + Vector2i(x, z)): out.b.append(ChunkBuilder.new().build(P, c + Vector2i(x, z)))
	if out.b.size() > 0: O = out.b[0].O + Vector3(P.CH / 2, 0, P.CH / 2)
	out["mid"] = O; out.y = P.height(O.x, O.z); var seen := {}
	for x in range(-2, 3): for z in range(-2, 3): for e: int in P.grid.get(Vector2i(floori(O.x / 50) + x, floori(O.z / 50) + z), []):
		if seen.has(e) or P.ecls(e) == 0 or P.ecls(e) > 7: continue
		seen[e] = true; var w := []; var n := int(P.elen[e] / 6.0) + 1
		for i in n: var p: Vector3 = P.along(e, minf(i * 6.0, P.elen[e]))[0]; if Vector2(p.x - O.x, p.z - O.z).length() < 58.0: w.append(p)
		if w.size() > 3: out.ways.append(w)
	took = Time.get_ticks_msec() - t0; _give(out)
func _give(o: Dictionary) -> void: _mx.lock(); _q.append(o); _mx.unlock()
const K := 0.0150                  # metres of the town to one unit in the globe
func _stand(o: Dictionary) -> void:
	_busy = false
	if _g.has(o.id) and o.b.size() > 0:
		var G: Dictionary = _g[o.id]; var c: Node3D = G.city; var r := Node3D.new(); r.scale = Vector3.ONE * K; c.add_child(r); G["root"] = r
		for b in o.b: _commit(b, r, o.mid, o.y)
		var cm := MeshBuilder.new(); cm.box("flat", Vector3(0, 1.0, 0), Vector3(2.4, 2.0, 5.0), Color.WHITE, "fblrt"); var mesh := cm.commit()
		for i in mini(16, o.ways.size() * 3): var m := MeshInstance3D.new(); m.mesh = mesh; var q := StandardMaterial3D.new(); q.albedo_color = [Color(1.0, 0.75, 0.05), Color(0.9, 0.9, 0.9), Color(0.75, 0.08, 0.05), Color(0.10, 0.30, 0.65)][i % 4]; m.material_override = q; r.add_child(m); G.cars.append([m, o.ways[i % o.ways.size()].map(func(p): return p - o.mid - Vector3(0, o.y - 0.1, 0)), randf(), randf_range(7.0, 13.0)])
		G.st = 1
	_ask()
## The builder's pieces, cut to a round plate: what stands outside the glass is left out.
func _commit(b: ChunkBuilder, r: Node3D, mid: Vector3, y: float) -> void:
	var n := Node3D.new(); n.position = b.O - mid - Vector3(0, y, 0); r.add_child(n); var o: Vector3 = b.O - mid; var lay := ArrayMesh.new()
	for q in b.ground: var A := _cut(b.ground[q], o); if A.size() > 0: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = A; a[Mesh.ARRAY_NORMAL] = World._ups(A.size()); lay.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); lay.surface_set_material(lay.get_surface_count() - 1, Peek._flat(q))
	if lay.get_surface_count() > 0: var l := MeshInstance3D.new(); l.mesh = lay; n.add_child(l)
	var wm := ArrayMesh.new(); World._surf(wm, b.walls, "wall", false); World._surf(wm, b.roofs, "roof", false); if wm.get_surface_count() > 0: var w := MeshInstance3D.new(); w.mesh = _round(wm, o); n.add_child(w)
	for p in b.inst:
		if not p.begins_with("far_"): continue
		var L := []; for i in b.inst[p].size(): var t: Transform3D = b.inst[p][i]; if Vector2(t.origin.x + o.x, t.origin.z + o.z).length() < 56.0: L.append(i)
		if L.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.mesh(p); mm.instance_count = L.size(); for i in L.size(): mm.set_instance_transform(i, b.inst[p][L[i]]); mm.set_instance_color(i, b.tint[p][L[i]])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; n.add_child(mi)
static func _in(p: Vector3, o: Vector3) -> bool: return Vector2(p.x + o.x, p.z + o.z).length() < 60.0
static func _cut(v: PackedVector3Array, o: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array(); for i in range(0, v.size() - 2, 3): if _in(v[i], o) and _in(v[i + 1], o) and _in(v[i + 2], o): r.append_array([v[i], v[i + 1], v[i + 2]])
	return r
static func _round(m: ArrayMesh, o: Vector3) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var A := m.surface_get_arrays(s); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var I = A[Mesh.ARRAY_INDEX]; var ix := PackedInt32Array(); if I == null or I.is_empty(): I = PackedInt32Array(range(V.size()))
		for i in range(0, I.size() - 2, 3): if _in(V[I[i]], o) and _in(V[I[i + 1]], o) and _in(V[I[i + 2]], o): ix.append_array([I[i], I[i + 1], I[i + 2]])
		if ix.is_empty(): continue
		A[Mesh.ARRAY_INDEX] = ix; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))
	return out
func _tell() -> void: var e: Dictionary = Place.index()[ids[at]]; _name.text = e.name; _sub.text = "%s, %s%s" % [e.area, e.state, "  ·  visited" if ids[at] in GameState.visited else ""]
func go(d: int) -> void:
	if inside >= 0.0: return
	var n := clampi(at + d, 0, ids.size() - 1); if n == at: return
	at = n; Sfx.play("click", -14); _fill()
func to(id: String) -> void: at = maxi(0, ids.find(id)); _slide = at; _fill()
func enter() -> void: if inside < 0.0: inside = 0.0; Sfx.play("door", -10, 1.5)
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_mx.lock(); var o = _q.pop_front() if _q.size() > 0 else null; _mx.unlock(); if o != null: _stand(o)
	_slide = lerpf(_slide, float(at), minf(1.0, dt * 7.0))
	for id in _g:
		var G: Dictionary = _g[id]; var i := ids.find(id); G.node.position = Vector3(_x(i), 0, -absf(i - _slide) * 0.55); G.city.rotation.y += dt * (0.22 if i == at else 0.08)
		for c in G.cars:
			var W: Array = c[1]; c[2] += dt * c[3] / (6.0 * W.size()); if c[2] >= 1.0: c[2] = 0.0
			var f: float = c[2] * (W.size() - 1); var k := mini(int(f), W.size() - 2); var a: Vector3 = W[k]; var b: Vector3 = W[k + 1]; c[0].position = a.lerp(b, f - k); if a.distance_squared_to(b) > 0.1: c[0].rotation.y = atan2(b.x - a.x, b.z - a.z)
	if inside >= 0.0: inside = minf(1.0, inside + dt * 0.9); if inside >= 1.0: inside = -1.0; main.travel(ids[at]); return
	var z := smoothstep(0.0, 1.0, maxf(0.0, inside)); _cam.position = Vector3(0, 1.75, 4.7).lerp(Vector3(0, 0.12, 0.80), z); _cam.look_at(Vector3(0, lerpf(-0.16, -0.24, z), 0)); _name.modulate.a = 1.0 - z; _sub.modulate.a = 1.0 - z
func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton) or not e.pressed: return
	if e.button_index == MOUSE_BUTTON_WHEEL_UP: go(-1)
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: go(1)
	elif e.button_index == MOUSE_BUTTON_LEFT: var d := roundi((e.position.x - size.x / 2) / (size.y * 0.62)); if d == 0: enter() 
	else: go(d)
	accept_event()
func _unhandled_key_input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e.is_pressed(): return
	if e.keycode in [KEY_A, KEY_LEFT]: go(-1); get_viewport().set_input_as_handled()
	elif e.keycode in [KEY_D, KEY_RIGHT]: go(1); get_viewport().set_input_as_handled()
	elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]: enter(); get_viewport().set_input_as_handled()
func _exit_tree() -> void:
	for t in _tasks: WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()
