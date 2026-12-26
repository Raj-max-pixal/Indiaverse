class_name SkyWheel extends CanvasLayer
## A machine in the games hall: you roll on one wheel over planks high above the clouds. A and D keep the balance, Space jumps the gaps. A small camera close to the nose shows what the face looks like meanwhile.
const PRICE := 20
var main: Node
var on := false
var going := false
var lean := 0.0
var fall := 0.0                    # how fast the lean grows
var way := 0.0                     # metres rolled
var high := 0.0
var up_ := 0.0
var hand := 0.0                    # for tests: the hand on the stick
var won := 0
var _root := Control.new()
var _vp := SubViewport.new()
var _vf := SubViewport.new()
var _cam := Camera3D.new()
var _face := Camera3D.new()
var _me := Node3D.new()
var _wheel: Node3D
var _rig: CharacterRig
var _planks: Array = []            # [node, start, end]
var _made := 0.0
var _txt := Style.label("", 30, Style.CREAM, false, 800)
var _big := Style.label("", 40, Style.MARI, true, 800)
var _gust := 0.0
var _r := RandomNumberGenerator.new()
func _ready() -> void:
	layer = 8; process_mode = PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide(); set_process(false)
func start() -> void:
	if on or not main.life.pay(PRICE, "Sky wheel"): return
	open()
func open() -> void:
	on = true; main.busy(true); main.hud.visible = false; _build(); _root.show(); set_process(true); again()
func _build() -> void:
	if _vp.get_parent() == null:
		var back := TextureRect.new(); _root.add_child(back); back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; back.stretch_mode = TextureRect.STRETCH_SCALE; add_child(_vp); _vp.own_world_3d = true; _vp.msaa_3d = Viewport.MSAA_2X; back.texture = _vp.get_texture()
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.70, 0.94); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.85, 0.90, 1.0); e.ambient_light_energy = 0.55; e.fog_enabled = true; e.fog_light_color = Color(0.72, 0.85, 0.97); e.fog_density = 0.012; _cam.environment = e; _face.environment = e
		var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.9, 0.6, 0); s.light_energy = 1.1; s.light_color = Color(1, 0.95, 0.85); _vp.add_child(s); _vp.add_child(_cam); _cam.fov = 62; _vp.add_child(_me)
		add_child(_vf); _vf.world_3d = _vp.world_3d if _vp.world_3d else _vp.find_world_3d(); _vf.size = Vector2i(210, 210); _vf.add_child(_face); _face.fov = 88; _face.near = 0.03
		var fp := PanelContainer.new(); fp.add_theme_stylebox_override("panel", Style.box(Style.MARI, 14, 6)); _root.add_child(fp); fp.position = Vector2(26, 26); var ft := TextureRect.new(); ft.texture = _vf.get_texture(); fp.add_child(ft)
		_root.add_child(_txt); _txt.anchor_left = 1; _txt.anchor_right = 1; _txt.offset_left = -420; _txt.offset_right = -28; _txt.offset_top = 24; _txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _txt.add_theme_constant_override("outline_size", 8); _txt.add_theme_color_override("font_outline_color", Style.INK)
		_root.add_child(_big); _big.anchor_right = 1; _big.anchor_top = 1; _big.anchor_bottom = 1; _big.offset_top = -170; _big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _big.add_theme_constant_override("outline_size", 12); _big.add_theme_color_override("font_outline_color", Style.INK)
		var w := MeshBuilder.new(); w.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.05, 0, 0)); w.lathe("gloss", Vector3.ZERO, [Vector2(0.40, 0), Vector2(0.46, 0.02), Vector2(0.46, 0.08), Vector2(0.40, 0.10)], 28, Color(0.07, 0.07, 0.08)); for i in 10: var a := i * TAU / 10; w.xf = Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO); w.box("metal", Vector3(0, 0.21, 0), Vector3(0.014, 0.42, 0.014), Color(0.85, 0.86, 0.88), "fblrtd")
		_wheel = MeshInstance3D.new(); _wheel.mesh = w.commit(); _me.add_child(_wheel); _wheel.position.y = 0.46
		var f := MeshBuilder.new(); for sd in [-0.09, 0.09]: f.box("paint", Vector3(sd, 0.70, 0), Vector3(0.03, 0.50, 0.05), Style.VERM, "fblrtd")
		f.box("paint", Vector3(0, 0.96, 0), Vector3(0.22, 0.05, 0.08), Style.VERM, "fblrtd"); f.box("cloth", Vector3(0, 1.02, 0), Vector3(0.20, 0.08, 0.34), Color(0.08, 0.08, 0.09), "fblrtd"); var fm := MeshInstance3D.new(); fm.mesh = f.commit(); _me.add_child(fm)
		var puff := SphereMesh.new(); puff.radius = 1.0; puff.height = 1.3; puff.radial_segments = 14; puff.rings = 7; var pm := StandardMaterial3D.new(); pm.albedo_color = Color(1, 1, 1); pm.roughness = 1.0; puff.material = pm; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = puff; mm.instance_count = 150; _r.seed = 7
		for i in 150: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * _r.randf_range(2.0, 7.0)), Vector3(_r.randf_range(-50, 50), _r.randf_range(-22, -9), _r.randf_range(-20, 90))))
		_puffs = MultiMeshInstance3D.new(); _puffs.multimesh = mm; _vp.add_child(_puffs)
	if _rig: _rig.queue_free()
	_rig = hero(main.player); _me.add_child(_rig); _rig.position.y = 0.52
var _puffs: MultiMeshInstance3D
## A second figure that looks like the player now.
static func hero(P: Player) -> CharacterRig:
	var r := CharacterRig.make(P.look, P.rig.tints); r.mesh.mesh = P.rig.mesh.mesh; for i in r.mesh.mesh.get_surface_count(): r.mesh.set_surface_override_material(i, P.rig.mesh.get_surface_override_material(i))
	r.skirt = P.rig.skirt; return r
func again() -> void:
	for q in _planks: q[0].queue_free()
	_planks.clear(); _made = -6.0; way = 0.0; lean = 0.02; fall = 0.0; high = 0.0; up_ = 0.0; going = true; _gust = 0.0; _r.randomize(); _big.text = "A and D: balance     Space: jump"; _lay()
func _lay() -> void:
	while _made < way + 46.0:
		var first := _made < 0.0; var L := 18.0 if first else _r.randf_range(6.0, 11.0); var b := MeshBuilder.new(); var n := int(L / 0.42); for i in n: b.box("wood", Vector3(0, -0.05, i * 0.42 + 0.2), Vector3(1.5 - minf(0.6, way * 0.002), 0.08, 0.36), Color(0.50, 0.33, 0.18).lightened(_r.randf() * 0.18), "fblrtd")
		for sd in [-0.5, 0.5]: b.box("wood", Vector3(sd, -0.14, L / 2), Vector3(0.10, 0.10, L), Color(0.36, 0.22, 0.12), "fblrd")
		var m := MeshInstance3D.new(); m.mesh = b.commit(); _vp.add_child(m); m.position.z = _made; _planks.append([m, _made, _made + L]); _made += L + (_r.randf_range(0.9, 1.5 + minf(1.1, way * 0.006)))
	while _planks.size() > 0 and _planks[0][2] < way - 14.0: _planks.pop_front()[0].queue_free()
func speed() -> float: return 3.4 + minf(3.4, way * 0.022)
func under() -> bool: return _planks.any(func(q): return way >= q[1] - 0.12 and way <= q[2] + 0.12)
## One small step of the balance: the lean grows by itself, the hand works against it, the wind pushes now and then.
func roll(dt: float, x: float, hop := false) -> void:
	if not going: return
	way += speed() * dt; _gust = move_toward(_gust, 0.0, dt * 0.8); if way > 12.0 and _r.randf() < dt * 0.35: _gust = _r.randf_range(-1.0, 1.0) * minf(1.3, 0.4 + way * 0.006)
	fall += (sin(lean) * 4.2 + _gust + x * 4.6) * dt; fall *= 1.0 - 0.7 * dt; lean += fall * dt
	if hop and high <= 0.0 and under(): up_ = 4.3; Sfx.play("step1", -8, 1.5)
	if high > 0.0 or up_ > 0.0: high += up_ * dt; up_ -= 11.0 * dt; if high <= 0.0: high = 0.0; up_ = 0.0; fall += lean * 0.6
	_lay(); if absf(lean) > 0.85 or high <= 0.0 and not under(): _over()
func _over() -> void:
	going = false; up_ = 0.5; var best := int(GameState.more.get("skywheel", 0)); var m := int(way); won = clampi(m / 10 * 5, 0, 60); GameState.coins += won; GameState.count("skywheel"); Sfx.play("fail" if m <= best else "cheer", -8); if m > best: GameState.more["skywheel"] = m
	_big.text = "%d metres%s\n%sE: again · ₹%d     Esc: leave" % [m, "  ·  new record!" if m > best else "  ·  best %d" % best, "₹%d won     " % won if won > 0 else "", PRICE]
func _process(dt: float) -> void:
	if not on: return
	var d := minf(dt, 0.05); var x := hand; if x == 0.0: x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	if going: roll(d, x, Input.is_physical_key_pressed(KEY_SPACE))
	else: up_ -= 9.0 * d; high = maxf(high + up_ * d, -30.0); lean += signf(lean) * d * 1.6
	if way > 9.0 and going and _big.text != "": _big.text = ""
	var sz := Vector2i(_root.size); sz = Vector2i(sz * minf(1.0, 720.0 / maxf(sz.y, 1))) ; if _vp.size != sz and sz.x > 8: _vp.size = sz
	_me.position = Vector3(0, high, way); _me.rotation.z = -lean; _wheel.rotation.x = way / 0.46; _puffs.position.z = way; _txt.text = "%d m" % int(way); _rig.act = "tightrope"; _rig.sit = 0.55; _rig.animate(d)
	_cam.position = _cam.position.lerp(Vector3(1.5, 2.7, way - 4.2), minf(1.0, d * 6.0)) if going else _cam.position; _cam.look_at(Vector3(0, 1.2 + clampf(high, -6, 9) * 0.5, way + 1.6)); if way < 0.2: _cam.position = Vector3(1.5, 2.7, way - 4.2)
	var h := _rig.skel.global_transform * _rig.skel.get_bone_global_pose(_rig.skel.find_bone("head")); _face.position = h.origin + _me.global_basis.z * 0.25 + Vector3(sin(way) * 0.05, 0.02 - absf(lean) * 0.12, 0); _face.look_at(h.origin + Vector3.UP * 0.08, Vector3(sin(lean * 1.4), 1, 0)); _face.fov = 74 + absf(lean) * 40
func _input(e: InputEvent) -> void:
	if not on or not (e is InputEventKey) or not e.pressed or e.echo: return
	if e.keycode == KEY_ESCAPE: close(); get_viewport().set_input_as_handled()
	elif e.physical_keycode == KEY_E and not going: get_viewport().set_input_as_handled(); if main.life.pay(PRICE, "Sky wheel"): again()
func close() -> void:
	if not on: return
	on = false; going = false; _root.hide(); set_process(false); main.hud.visible = true; main.busy(false); for q in _planks: q[0].queue_free()
	_planks.clear(); if _rig: _rig.queue_free(); _rig = null
