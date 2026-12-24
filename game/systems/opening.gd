class_name Opening extends CanvasLayer
## The opening film, 34 seconds, made by the game itself from the map of the place where the player is:
## a kolam is drawn for "MULTIMAX presents", a palm-leaf fan opens, the town rises out of it as a wooden model through morning, rain and evening, then the title.
## Any key, click or touch skips it. Nothing of the real world is drawn meanwhile, so it runs on weak computers.
signal finished
const BEAT := 60.0 / 92.0
const FAN := 8 * BEAT
const GROW := 11 * BEAT
const TITLE := 44 * BEAT
const END := 33.6
const MODEL := 460.0             # metres of the town on the fan
const SC := 0.01                 # one metre is one centimetre
const TOY := "shader_type spatial; render_mode cull_disabled; uniform float t = 0.0; uniform float whole = 0.0; uniform float gloss = 0.55; varying vec3 c; varying float up; void vertex(){ c=pow(COLOR.rgb,vec3(2.2)); float s=clamp((t-UV2.x)*0.9,0.0,1.0); float k=1.0+2.4*pow(s-1.0,3.0)+1.4*pow(s-1.0,2.0); if(whole<0.5) VERTEX.y=mix(UV2.y-0.02,VERTEX.y,k); up=whole<0.5?s:1.0; } void fragment(){ if(up<0.01) discard; ALBEDO=c; ROUGHNESS=gloss; SPECULAR=0.35; if(!FRONT_FACING) NORMAL=-NORMAL; }"
var t := -1.0
var place: Place
var _vp := SubViewport.new()
var _view := TextureRect.new()
var _black := ColorRect.new()
var _ink := Control.new()
var _cam := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var _slats: MultiMesh
var _mats: Array[ShaderMaterial] = []
var _tall: Array[Node3D] = []
var _hero := Vector3.ZERO
var _snd := AudioStreamPlayer.new()
var _logo := Style.label("MULTIMAX", 84, Style.MARI, true, 800)
var _pre := Style.label("presents", 26, Style.CREAM, false, 500)
var _name := Style.label("MAZINDI", 150, Style.MARI, true, 800)
var _by := Style.label("", 24, Style.CREAM, false, 600)
var _skip := Style.label("Any key: skip", 15, Color(Style.CREAM, 0.55))
var _rain: MeshInstance3D
var _quiet := false
static func hello(state: String) -> String: return Brain.HELLO.get(state, "Namaste")
func _ready() -> void:
	layer = 60; process_mode = Node.PROCESS_MODE_ALWAYS; _black.color = Color(0.045, 0.025, 0.035); add_child(_black); add_child(_view); add_child(_ink); add_child(_snd); _vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_4X if Settings.v.msaa > 1 else Viewport.MSAA_2X; add_child(_vp)
	for c in [_black, _view, _ink]: (c as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); (c as Control).mouse_filter = Control.MOUSE_FILTER_STOP
	_view.texture = _vp.get_texture(); _view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _view.stretch_mode = TextureRect.STRETCH_SCALE; _ink.draw.connect(_kolam); _vp.add_child(_cam); _cam.fov = 38; _vp.add_child(_sun); _sun.shadow_enabled = Settings.v.shadows > 0; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; _sun.directional_shadow_max_distance = 26
	_env.background_mode = Environment.BG_COLOR; _env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; _env.tonemap_mode = Environment.TONE_MAPPER_AGX; _env.fog_enabled = true; _env.fog_density = 0.012; var we := WorldEnvironment.new(); we.environment = _env; _vp.add_child(we)
	for q in [[_logo, 0.44, 0.0], [_pre, 0.44, 78.0], [_name, 0.30, 0.0], [_by, 0.30, 118.0]]: var l: Label = q[0]; add_child(l); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.set_anchors_preset(Control.PRESET_TOP_WIDE); l.anchor_top = q[1]; l.anchor_bottom = q[1]; l.offset_left = 0; l.offset_right = 0; l.offset_top = q[2] - 90; l.offset_bottom = q[2] + 90; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.modulate.a = 0; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.05, 0.85)); l.add_theme_constant_override("outline_size", 14)
	add_child(_skip); _skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); _skip.offset_left = -170; _skip.offset_top = -44; hide()
func play(p: Place) -> void:
	place = p; var W: Vector2 = get_viewport().get_visible_rect().size; var h := mini(int(Settings.v.target_height), 1080); _vp.size = Vector2i(int(h * W.x / maxf(1.0, W.y)), h); _by.text = "%s, %s    ·    a game by MULTIMAX" % [p.head.name, p.head.state]
	_model(); show(); t = 0.0; get_viewport().disable_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _snd.stream = load("res://assets/audio/opening.wav"); _snd.volume_db = linear_to_db(maxf(0.0005, Settings.v.music)); _snd.play(); _step(0.0)
func stop() -> void:
	if t < 0: return
	t = -1.0; get_viewport().disable_3d = false; _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; hide(); var tw := create_tween(); tw.tween_property(_snd, "volume_db", -60.0, 0.5); tw.tween_callback(_snd.stop); finished.emit(); queue_free.call_deferred() if not _snd.playing else tw.tween_callback(queue_free)
func _input(e: InputEvent) -> void:
	if t < 0: return
	if t > 0.8 and (e is InputEventKey and e.pressed and not e.echo or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed): stop()
	if not e is InputEventMouseMotion: get_viewport().set_input_as_handled()
func _process(dt: float) -> void: if t >= 0: t += minf(dt, 0.1); _step(dt); if t >= END: stop()

# --- the model ------------------------------------------------------------------------------------
func _mat(whole := false) -> ShaderMaterial: var m := Mats.shader(TOY, {"whole": 1.0 if whole else 0.0}); _mats.append(m); return m
## The middle of the film: the best known sight of the place, or where the player starts.
func middle() -> Vector3:
	var c := Vector3(place.head.spawn[0], 0, place.head.spawn[2]); var best := 1e9
	for l in place.head.landmarks:
		if l.type in ["bus_stand", "tea_factory"]: continue
		var q := Vector3(l.p[0], 0, l.p[2]); var d := q.distance_to(c); if d < best and absf(q.x) < place.R - 150 and absf(q.z) < place.R - 150: best = d; _hero = q
	return _hero.lerp(c, clampf(180.0 / maxf(best, 1.0), 0.0, 0.5)) if best < 1e8 else c
func _model() -> void:
	var P := place; var C := middle(); var r := RandomNumberGenerator.new(); r.seed = hash(P.id); var y0 := P.height(C.x, C.z); var at := func(x: float, z: float) -> float: return clampf((P.height(x, z) - y0) * 0.8, -14.0, 90.0) * SC
	# the ground: a round board, water blue, green where it is green
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 56; var g := MODEL * 2.0 / n
	var pt := func(i: int, j: int) -> void:
		var x := -MODEL + i * g; var z := -MODEL + j * g; var l := Vector2(x, z).length(); if l > MODEL: x *= MODEL / l; z *= MODEL / l
		var k := P.land_at(C.x + x, C.z + z) & 15; var hh := P.height(C.x + x, C.z + z); var wet: bool = P.sea and hh < 0.15; var c: Color = Color(0.10, 0.36, 0.44) if wet else ([Color(0.66, 0.52, 0.36), Color(0.44, 0.52, 0.26), Color(0.52, 0.55, 0.30), Color(0.36, 0.48, 0.22)][k] if k < 4 else Color(0.68, 0.56, 0.38)); s.set_color(c); s.set_normal(Vector3.UP); s.set_uv2(Vector2(l / MODEL * 2.2, -0.05)); s.add_vertex(Vector3(x * SC, at.call(C.x + x, C.z + z), z * SC))
	for j in n: for i in n: if Vector2(-MODEL + (i + 0.5) * g, -MODEL + (j + 0.5) * g).length() < MODEL * 1.02: for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: pt.call(i + q[0], j + q[1])
	s.index(); s.generate_normals(); _add(s.commit(), 0.65)
	# streets as pale inlays
	s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_normal(Vector3.UP)
	for e in P.ei.size() / 8:
		if P.ebridge(e): continue
		var m: Vector3 = P.along(e, P.elen[e] * 0.5)[0]; if Vector2(m.x - C.x, m.z - C.z).length() > MODEL + 80 or P.ecls(e) > 11: continue
		var w := P.ewidth(e) * 0.5; var last := []; var k := maxi(1, ceili(P.elen[e] / 22.0)); s.set_color(Color(0.86, 0.74, 0.52) if w > 4.5 else Color(0.78, 0.66, 0.46))
		for i in k + 1:
			var a := P.along(e, P.elen[e] * i / k); var o: Vector3 = a[0]; var x := Vector3.UP.cross(a[1]).normalized() * w; var ps := [o - x, o + x]; var d := Vector2(o.x - C.x, o.z - C.z).length(); if d > MODEL - 6: last = []; continue
			for q in 2: ps[q] = Vector3((ps[q].x - C.x) * SC, at.call(ps[q].x, ps[q].z) + 0.012, (ps[q].z - C.z) * SC)
			s.set_uv2(Vector2(1.0 + d / MODEL * 3.0, -0.04)); if last.size() > 0: for v in [last[0], ps[0], ps[1], last[0], ps[1], last[1]]: s.add_vertex(v)
			last = ps
	_add(s.commit(), 0.7)
	# every house of the open map, cut out of wood
	s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var wood := [Color(0.80, 0.62, 0.40), Color(0.86, 0.72, 0.52), Color(0.70, 0.48, 0.30), Color(0.90, 0.80, 0.64), Color(0.76, 0.42, 0.28), Color(0.62, 0.44, 0.30)]; var cnt := 0
	for i in P.bi.size() / 6:
		var o := P.bi[i * 6]; var k := P.bi[i * 6 + 1]; if k < 3: continue
		var v := P.bv[o]; var d := Vector2(v.x - C.x, v.y - C.z).length(); if d > MODEL - 14: continue
		var poly := PackedVector2Array(); for q in k: poly.append((P.bv[o + q] - Vector2(C.x, C.z)) * SC)
		var tri := Geometry2D.triangulate_polygon(poly); if tri.is_empty(): continue
		var b0: float = at.call(v.x, v.y) - 0.03; var hh := P.bf[i * 4 + 1] * SC * 1.35; var c: Color = wood[r.randi() % 6].darkened(r.randf() * 0.12); var turn := 1.0 if Geometry2D.is_polygon_clockwise(poly) else -1.0; s.set_uv2(Vector2(1.6 + d / MODEL * 7.0 + r.randf() * 0.7, b0)); s.set_color(c.darkened(0.12)); cnt += 1
		for q in k:
			var a := poly[q]; var b := poly[(q + 1) % k]; var nn := Vector2(b.y - a.y, a.x - b.x).normalized() * turn; s.set_normal(Vector3(nn.x, 0, nn.y)); for w in [[a, 0.0], [b, 0.0], [b, hh], [a, 0.0], [b, hh], [a, hh]]: s.add_vertex(Vector3(w[0].x, b0 + w[1], w[0].y))
		s.set_normal(Vector3.UP); s.set_color(c.lightened(0.10)); for q in tri: s.add_vertex(Vector3(poly[q].x, b0 + hh, poly[q].y))
	if cnt > 0: _add(s.commit(), 0.5)
	# trees: turned wooden balls
	s = SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var tn := 0
	for i in range(0, P.trees.size(), 5):
		if tn > 900: break
		var x := P.trees[i] - C.x; var z := P.trees[i + 2] - C.z; var d := Vector2(x, z).length(); if P.trees[i + 4] <= 0.0 or d > MODEL - 12: continue
		tn += 1; var b0: float = at.call(x + C.x, z + C.z) - 0.02; s.set_uv2(Vector2(2.2 + d / MODEL * 7.0 + r.randf(), b0)); s.set_color(Color(0.34, 0.46, 0.20).lerp(Color(0.52, 0.56, 0.24), r.randf())); var rr := r.randf_range(0.028, 0.045); var top := Vector3(x * SC, b0 + rr * 4.2, z * SC); var bot := top - Vector3(0, rr * 2.6, 0)
		for a in 6:
			var p := top + Vector3(sin(a * TAU / 6) * rr, -rr * 1.3, cos(a * TAU / 6) * rr); var q := top + Vector3(sin((a + 1) * TAU / 6) * rr, -rr * 1.3, cos((a + 1) * TAU / 6) * rr); var nn := (p + q - top * 2).normalized(); s.set_normal((nn + Vector3.UP).normalized()); for v in [top, q, p]: s.add_vertex(v)
			s.set_normal((nn - Vector3.UP * 0.5).normalized()); for v in [bot, p, q]: s.add_vertex(v)
	if tn > 0: _add(s.commit(), 0.8)
	# the sights, larger than life, come up last
	var L := Landmarks.build(P); for q in L.get_children():
		var d := Vector2(q.position.x - C.x, q.position.z - C.z).length(); if d > MODEL - 30: continue
		L.remove_child(q); for x in q.get_children(): if x is StaticBody3D: x.free()
		var hold := Node3D.new(); _vp.add_child(hold); hold.position = Vector3((q.position.x - C.x) * SC, at.call(q.position.x, q.position.z), (q.position.z - C.z) * SC); q.position = Vector3.ZERO; hold.add_child(q); hold.set_meta("k", 2.3 if q.position.length() < 0.01 and Vector2(hold.position.x - (_hero.x - C.x) * SC, hold.position.z - (_hero.z - C.z) * SC).length() < 0.05 else 1.5); hold.scale = Vector3.ONE * 0.0001; _tall.append(hold)
		for x in q.get_children(): if x is MeshInstance3D: x.material_override = _mat(true); x.visibility_range_end = 0
	L.free(); _hero = Vector3((_hero.x - C.x) * SC, 0, (_hero.z - C.z) * SC) if _tall.size() > 0 else Vector3.ZERO
	# the fan: slats of palm leaf around a hub, and its handle
	var b := MeshBuilder.new(); b.box("flat", Vector3(0, 0, 2.55), Vector3(0.80, 0.03, 5.0), Color(0.80, 0.66, 0.36)); b.box("flat", Vector3(0, 0.02, 2.55), Vector3(0.05, 0.05, 5.05), Color(0.55, 0.36, 0.18)); b.box("flat", Vector3(0, 0.02, 4.99), Vector3(0.86, 0.06, 0.12), Color(0.62, 0.14, 0.10)); _slats = MultiMesh.new(); _slats.transform_format = MultiMesh.TRANSFORM_3D; _slats.mesh = b.commit(); _slats.instance_count = 48; var mi := MultiMeshInstance3D.new(); mi.multimesh = _slats; mi.material_override = _mat(true); mi.position.y = -0.22; _vp.add_child(mi)
	b = MeshBuilder.new(); b.box("flat", Vector3(0, -0.30, 8.0), Vector3(0.34, 0.16, 7.0), Color(0.42, 0.24, 0.12)); b.lathe("flat", Vector3(0, -0.36, 0), [Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 0.10), Vector2(0.0, 0.14)], 20, Color(0.62, 0.14, 0.10)); mi = null; var hm := MeshInstance3D.new(); hm.mesh = b.commit(); hm.material_override = _mat(true); _vp.add_child(hm)
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q; mm.instance_count = 700
	for i in 700: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled_local(Vector3(0.007, 0.22, 1)), Vector3(r.randf_range(-4.5, 4.5), r.randf() * 4.0, r.randf_range(-4.5, 4.5))))
	var rm := MultiMeshInstance3D.new(); rm.multimesh = mm; rm.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform float a=0.0; void vertex(){ VERTEX.y-=mod(TIME*5.0+MODEL_MATRIX[3].x*3.0,4.0)/length(MODEL_MATRIX[1].xyz); if((MODEL_MATRIX*vec4(VERTEX,1.0)).y<0.0) VERTEX.y+=4.0/length(MODEL_MATRIX[1].xyz); } void fragment(){ ALBEDO=vec3(0.80,0.87,0.95); ALPHA=a*0.45; }"); rm.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 8, 10)); _vp.add_child(rm); rm.set_meta("rain", true); _drops = rm
var _drops: MultiMeshInstance3D
func _add(m: Mesh, gloss: float) -> void: var x := MeshInstance3D.new(); x.mesh = m; var q := _mat(); q.set_shader_parameter("gloss", gloss); x.material_override = q; _vp.add_child(x)

# --- the pictures ----------------------------------------------------------------------------------
static func _k(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
func _step(_dt: float) -> void:
	_logo.modulate.a = _k(1.0, 2.2, t) * (1 - _k(FAN - 0.9, FAN - 0.2, t)); _pre.modulate.a = _k(2.4, 3.4, t) * (1 - _k(FAN - 0.9, FAN - 0.2, t)); _view.modulate.a = _k(FAN - 0.4, FAN + 0.5, t) * (1 - _k(END - 1.0, END - 0.1, t)); _name.modulate.a = _k(TITLE - 0.05, TITLE + 0.15, t) * (1 - _k(END - 1.0, END - 0.1, t)); _by.modulate.a = _k(TITLE + 0.8, TITLE + 1.5, t) * (1 - _k(END - 1.0, END - 0.1, t)); _name.pivot_offset = _name.size * 0.5; _name.scale = Vector2.ONE * (1.0 + 0.25 * pow(1.0 - _k(TITLE - 0.05, TITLE + 0.5, t), 3.0)); _skip.modulate.a = _k(2.0, 3.0, t) * (1 - _k(12.0, 13.0, t)); _ink.visible = t < FAN + 0.2; if _ink.visible: _ink.queue_redraw()
	if t < FAN - 0.5: return
	for i in 48:      # the slats lie on one another and turn out to both sides
		var o := smoothstep(0.0, 1.0, clampf((t - FAN) / (GROW - FAN + 0.5), 0, 1)); var a := (i - 23.5) / 24.0 * PI * o; _slats.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), Vector3(0, 0.0008 * i, 0)))
	var g := t - GROW; for m in _mats: m.set_shader_parameter("t", g)
	for i in _tall.size(): var x := clampf((t - 15.6 - i * 0.35) / 2.4, 0, 1); _tall[i].scale = Vector3(1, maxf(0.0001, 1.0 - pow(1.0 - x, 3.0)), 1) * SC * float(_tall[i].get_meta("k")) if x > 0 else Vector3.ONE * 0.0001
	# morning, noon, rain, a golden evening
	var rain := _k(18.0, 19.0, t) * (1 - _k(23.0, 24.2, t)); var gold := _k(24.0, 27.5, t); var morn := 1 - _k(9.0, 13.5, t); _drops.visible = rain > 0.01; (_drops.material_override as ShaderMaterial).set_shader_parameter("a", rain)
	var sky := Color(0.60, 0.74, 0.86).lerp(Color(0.93, 0.70, 0.52), morn).lerp(Color(0.34, 0.41, 0.47), rain).lerp(Color(0.88, 0.62, 0.44), gold); _env.background_color = sky; _env.fog_light_color = sky; _env.ambient_light_color = sky.lerp(Color(0.85, 0.88, 1.0), 0.55); _env.ambient_light_energy = lerpf(0.75, 0.62, gold); _sun.light_color = Color(1, 0.95, 0.86).lerp(Color(1, 0.82, 0.64), maxf(morn, gold)); _sun.light_energy = lerpf(1.35, 0.35, rain) + 0.35 * gold; _sun.rotation = Vector3(lerpf(lerpf(-0.95, -0.42, morn), -0.36, gold), 0.8 + t * 0.045, 0)
	# the camera comes down from above the fan, circles the roofs and stops before the sight
	var a := 0.4 + maxf(0, t - FAN) * 0.115; var u := _k(GROW, 20.0, t); var v := _k(20.0, TITLE + 2.0, t); var dist := lerpf(lerpf(17.5, 8.2, u), 3.4, v); var up := lerpf(lerpf(1.32, 0.52, u), 0.27, v); var aim := Vector3.ZERO.lerp(_hero, u) + Vector3.UP * lerpf(0.0, 0.42, v); _cam.position = aim + Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * dist; _cam.look_at(aim + Vector3.UP * lerpf(0.0, 0.32, v), Vector3.UP)
## A kolam: one thread around a grid of dots, drawn in one go like on a doorstep in the morning.
func _kolam() -> void:
	var w := _ink.size; var c := Vector2(w.x * 0.5, w.y * 0.47); var R := w.y * 0.40; var k := clampf((t - 0.15) / 4.0, 0, 1); var a := (1 - _k(FAN - 0.9, FAN + 0.1, t)); var P := PackedVector2Array(); var n := int(720 * k)
	for i in n + 1: var u := TAU * i / 720.0; var rr := R * (0.80 + 0.20 * cos(12.0 * u) * cos(4.0 * u)); P.append(c + Vector2(sin(u) + 0.115 * sin(-15.0 * u), -cos(u) + 0.115 * -cos(-15.0 * u) + 0.115) * rr)
	if P.size() > 1: _ink.draw_polyline(P, Color(Style.MARI, 0.10 * a), 14.0, true); _ink.draw_polyline(P, Color(Style.CREAM, 0.80 * a), 2.6, true)
	for i in 48: var u := TAU * i / 48.0; if u / TAU < k: _ink.draw_circle(c + Vector2(sin(u), -cos(u)) * R * (1.14 if i % 2 == 0 else 0.62), 3.0 if i % 2 == 0 else 2.2, Color(Style.VERM if i % 4 == 0 else Style.MARI, 0.9 * a))
