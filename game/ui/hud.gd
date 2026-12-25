class_name Hud extends CanvasLayer
var main: Node
var root := Control.new()
var map := MiniMap.new()
var _obj := Style.label("", 20, Style.CREAM, false, 600)
var _title := Style.label("", 15, Style.MARI, false, 700)
var _timer := Style.label("", 26, Style.CREAM, true, 800)
var _fps := Style.label("", 14, Style.CREAM, false, 600)
var _mode := Style.label("", 14, Style.CREAM, false, 600)
var _coins := Style.label("", 24, Style.MARI, true, 800)
var _place := Style.label("", 15, Style.CREAM, false, 600)
var _speed := Style.label("", 44, Style.CREAM, true, 800)
var _prompt := PanelContainer.new()
var _pl := Style.label("", 18, Style.CREAM, false, 600)
var _dlg := PanelContainer.new()
var _who := Style.label("", 20, Style.MARI, true, 700)
var _line := Style.label("", 21, Style.CREAM)
var _toasts := VBoxContainer.new()
var _banner := VBoxContainer.new()
var _bars: Control = Control.new()
var _hp := 100.0
var _cam := TextureRect.new()

func _ready() -> void:
	_phone_icon.draw.connect(_draw_phone); layer = 2; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in [_obj, _title, _timer, _fps, _mode, _coins, _place, _speed]: l.add_theme_color_override("font_outline_color", Color(Style.INK, 0.75)); l.add_theme_constant_override("outline_size", 6)
	map.main = main; _put(map, 0, 0, 24, 24, 172, 172); _put(_place, 0, 0, 24, 204, 400, 24)
	var ob := VBoxContainer.new(); ob.add_theme_constant_override("separation", -2); _put(ob, 0, 0, 216, 26, 520, 90); ob.add_child(_title); _obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _obj.custom_minimum_size.x = 420; ob.add_child(_obj); ob.add_child(_timer)
	_right(_coins, 24, 22); _right(_mode, 24, 58); _right(_fps, 24, 80); _put(_bars, 0, 1, 24, -62, 300, 44); _bars.draw.connect(_draw_bars); _put(_stars, 1, 0, -416, 104, 316, 30); _stars.draw.connect(_draw_stars)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; _put(_speed, 1, 1, -264, -84, 240, 60)
	for l in [_big, _pos, _rt]: l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 14 if l == _big else 8); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(_big, 0.5, 0.5, -400, -190, 800, 180); _put(_pos, 0.5, 0, -300, 16, 600, 54); _put(_rt, 0.5, 0, -300, 70, 600, 30); _big.hide()
	_prompt.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.82), 6, 16)); _prompt.add_child(_pl); root.add_child(_prompt); _prompt.anchor_left = 0.5; _prompt.anchor_right = 0.5; _prompt.anchor_top = 1; _prompt.anchor_bottom = 1; _prompt.offset_top = -128; _prompt.offset_bottom = -92; _prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; _prompt.hide()
	_dlg.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.80), 8, 16)); var dv := VBoxContainer.new(); dv.add_child(_you); _you.hide(); _you.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _you.custom_minimum_size.x = 640; dv.add_child(_who); dv.add_child(_line); var oh := HBoxContainer.new(); dv.add_child(oh); oh.add_child(_opts); oh.add_child(_opts2); _opts.hide(); _opts2.hide(); _line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _line.custom_minimum_size = Vector2(640, 30); _dlg.add_child(dv); root.add_child(_dlg); _dlg.anchor_left = 0.5; _dlg.anchor_right = 0.5; _dlg.anchor_top = 1; _dlg.anchor_bottom = 1; _dlg.offset_bottom = -70; _dlg.offset_top = -170; _dlg.grow_horizontal = Control.GROW_DIRECTION_BOTH; _dlg.grow_vertical = Control.GROW_DIRECTION_BEGIN; _dlg.hide()
	root.add_child(_toasts); _toasts.anchor_left = 1; _toasts.anchor_right = 1; _toasts.offset_left = -384; _toasts.offset_right = -24; _toasts.offset_top = 222; _toasts.add_theme_constant_override("separation", 8)
	root.add_child(_phone_icon); _phone_icon.anchor_left = 1; _phone_icon.anchor_right = 1; _phone_icon.offset_left = -76; _phone_icon.offset_right = -24; _phone_icon.offset_top = 100; _phone_icon.offset_bottom = 208; _phone_icon.mouse_filter = Control.MOUSE_FILTER_STOP; _phone_icon.gui_input.connect(_tap_phone)
	root.add_child(_banner); _banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); _banner.offset_top = 150; _banner.alignment = BoxContainer.ALIGNMENT_CENTER; _banner.add_theme_constant_override("separation", -8)
	_put(_cam, 1, 1, -204, -236, 180, 135); _cam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _cam.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; BodySync.preview.connect(func(t): _cam.texture = t); hide()
func _put(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void: root.add_child(c); c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = x; c.offset_top = y; c.offset_right = x + w; c.offset_bottom = y + h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
func _right(l: Label, x: float, y: float) -> void: _put(l, 1, 0, -x - 380, y, 380, 26); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
func set_objective(t: String, title: String) -> void: _obj.text = Touch.say(t); _title.text = title
var _opts := Style.label("", 18, Style.MARI, false, 600)
var _opts2 := Style.label("", 18, Style.MARI, false, 600)
func set_choices(o: Array) -> void:      # long lists stand in two columns, so that the person stays in view
	var t := ["", ""]; var half := ceili(o.size() / 2.0) if o.size() > 4 else o.size(); for i in o.size(): t[int(i >= half)] += "%s[%d]  %s" % ["" if i in [0, half] else "\n", i + 1, o[i]]
	_opts.text = t[0]; _opts.visible = t[0] != ""; _opts2.text = t[1]; _opts2.visible = t[1] != ""; _opts.custom_minimum_size.x = 330 if _opts2.visible else 0
## What you said, above the answer.
var _you := Style.label("", 17, Style.TEAL.lightened(0.45), false, 600)
func you(t: String) -> void: _you.text = "You: " + t if t != "" else ""; _you.visible = t != ""
var _film: Array = []
func film(on: bool) -> void:
	if _film.is_empty(): for k in 2: var c := ColorRect.new(); c.color = Color.BLACK; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); move_child(c, 0); c.set_anchors_preset(Control.PRESET_TOP_WIDE if k == 0 else Control.PRESET_BOTTOM_WIDE); _film.append(c)
	for k in 2: var c: ColorRect = _film[k]; var t := create_tween(); t.tween_property(c, "offset_bottom" if k == 0 else "offset_top", (58.0 if k == 0 else -58.0) if on else 0.0, 0.35)
func set_dialogue(w: String, l: String) -> void: _dlg.visible = l != ""; _who.text = w; var own := Voice.words(l) if l != "" else ""; _line.text = (own + "\n" if own != "" else "") + l; _line.add_theme_font_size_override("font_size", [17, 21, 28, 35][Settings.v.text]); _opts.add_theme_font_size_override("font_size", [16, 18, 22, 26][Settings.v.text]); _opts2.add_theme_font_size_override("font_size", [16, 18, 22, 26][Settings.v.text])
func set_prompt(a: String, b := "") -> void: var low := 70.0 if _dlg.visible else 0.0; _prompt.offset_top = -128 + low; _prompt.offset_bottom = -92 + low; var t := ("[E]  " + a if a != "" else "") + ("      " if a != "" and b != "" else "") + ("[F]  " + b if b != "" else ""); _prompt.visible = t != ""; _pl.text = Touch.say(t)
var _stars := Control.new()
var _star_n := 0
func set_stars(n: int) -> void: _star_n = n; _stars.queue_redraw(); if n > 0: Sfx.play("objective", -8, 0.7)
## The mobile phone, always in sight at the top right: O or Tab takes it out, and so does a click while the mouse is free.
var _phone_icon := Control.new()
func on_phone_icon() -> bool: return _phone_icon.is_visible_in_tree() and _phone_icon.get_global_rect().has_point(_phone_icon.get_global_mouse_position())
func _tap_phone(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and main.can_phone(): main.phone.open()
func _draw_phone() -> void:
	var c := _phone_icon; var ring: bool = main.phone.ringing.size() > 0; var x := 4.0 + (sin(Time.get_ticks_msec() * 0.05) * 2.5 if ring else 0.0); var f := Style.font(false, 800)
	c.draw_style_box(Style.box(Style.INK, 9, 0, Style.CREAM, 2), Rect2(x, 0, 44, 76)); c.draw_rect(Rect2(x + 5, 8, 34, 58), Color("1d6fd0") if not ring else Style.TEAL); c.draw_rect(Rect2(x + 16, 3, 12, 2.5), Style.DIM)
	for i in 6: c.draw_rect(Rect2(x + 8 + i % 3 * 10, 28 + i / 3 * 13, 8, 8), [Style.MARI, Style.TEAL, Style.VERM, Color("7bd06a"), Style.CREAM, Color("b58cff")][i])
	c.draw_string(f, Vector2(x + 7, 22), "%02d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1) * 60)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Style.CREAM)
	c.draw_style_box(Style.box(Style.MARI if not ring else Style.TEAL, 5, 0), Rect2(x + 9, 82, 26, 24)); c.draw_string(f, Vector2(x + 16, 100), "O", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.INK)
func _draw_stars() -> void:
	if _star_n == 0: return
	for i in 7:
		var c := Vector2(300 - (6 - i) * 28.0, 14); var p := PackedVector2Array(); for k in 10: var a := -PI / 2 + k * PI / 5; p.append(c + Vector2(cos(a), sin(a)) * (12.0 if k % 2 == 0 else 5.0))
		draw_star(p, i < _star_n)
func draw_star(p: PackedVector2Array, on: bool) -> void: _stars.draw_colored_polygon(p, Style.MARI if on else Color(Style.INK, 0.6)); p.append(p[0]); _stars.draw_polyline(p, Style.INK, 2.0, true)
var _big := Style.label("", 150, Style.MARI, true, 800)
var _pos := Style.label("", 46, Style.MARI, true, 800)
var _rt := Style.label("", 24, Style.CREAM, true, 800)
var _bot := Style.label("", 17, Style.MARI, false, 700)
func robot(t: String) -> void:
	if not _bot.get_parent(): _put(_bot, 0, 1, 24, -96, 900, 26); _bot.add_theme_color_override("font_outline_color", Style.INK); _bot.add_theme_constant_override("outline_size", 6)
	_bot.text = "TEST ROBOT   " + t + "      [ESC] menu" if main.robot.busy else ""
var _rush := ColorRect.new()
var _tank := ProgressBar.new()
## Streaks at the edge of the view at speed, and the boost bottle in a race.
func rush(a: float, tank := -1.0) -> void:
	if not _rush.get_parent():
		root.add_child(_rush); root.move_child(_rush, 0); _rush.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _rush.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rush.material = Mats.shader("shader_type canvas_item; uniform float a=0.0; float h(float n){ return fract(sin(n*127.1)*43758.5); } void fragment(){ vec2 p=(UV-0.5)*vec2(1.78,1.0); float r=length(p); float an=atan(p.y,p.x)*38.0; float k=floor(an); float s=smoothstep(0.42,0.0,abs(fract(an)-0.5))*step(0.62,h(k+floor(TIME*14.0)*7.0)); float m=smoothstep(0.52,1.0,r+0.12*h(k)); COLOR=vec4(1.0,0.98,0.94,s*m*a*0.30); }")
		_tank.show_percentage = false; _tank.max_value = 1.0; _tank.add_theme_stylebox_override("background", Style.box(Color(Style.INK, 0.7), 4, 0)); _tank.add_theme_stylebox_override("fill", Style.box(Color(0.35, 0.65, 1.0), 4, 0)); _put(_tank, 1, 1, -264, -22, 240, 8)
	_rush.visible = a > 0.01; _rush.material.set_shader_parameter("a", a); _tank.visible = tank >= 0; _tank.value = tank
func big(t: String) -> void:
	if t != "": _clear_banner()
	_big.text = t; _big.visible = t != ""
func _clear_banner() -> void:
	for c in _banner.get_children(): c.queue_free()
func race_line(p: String, t: String) -> void: _pos.text = p; _rt.text = t
func say_prompt(t: String) -> void: _prompt.visible = t != ""; _pl.text = Touch.say(t)
func air_line(h: float, v: float, d: float) -> void: _pos.text = "%d m" % h; _rt.text = "falling %d km/h" % (v * 3.6) + ("    mark %d m away" % d if d >= 0 else "")
func air_plane(p: Aeroplane) -> void: _pos.text = "%d m" % p.height(); _rt.text = "%s    %+.1f m/s    power %d%%%s" % [p.heading_text(), p.vy, p.thr * 100, "    STALL" if p.stalled else ""]
func big_done(t: String, sub: String) -> void: mission_done("", 0); var c := _banner.get_children().filter(func(x): return not x.is_queued_for_deletion()); c[0].text = t; c[1].text = sub
## Where and when a story begins: the place in very large letters, the time below, as at the start of a film.
var _card: Control
func title_card(place: String, when: String, title: String) -> void:
	if is_instance_valid(_card): _card.queue_free()
	var W := root.size.x if root.size.x > 10 else 1280.0; var big_ := minf(150.0, W * 0.92 / maxf(4.0, place.length() * 0.62)); _card = Control.new(); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(_card); _card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var bar := ColorRect.new(); bar.color = Color(0, 0, 0, 0.0); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.add_child(bar); bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -int(big_ * 0.16)); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); v.anchor_right = 1.0; v.offset_left = W * 0.04; v.offset_right = -W * 0.04; v.offset_top = -big_ * 0.9
	for q in [[title.to_upper(), int(big_ * 0.20), Style.MARI], [place.to_upper(), int(big_), Color(1, 0.99, 0.95)], [when, int(big_ * 0.22), Style.CREAM]]: var l := Style.label(q[0], q[1], q[2], q[1] > 60, 800); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("outline_size", 10); v.add_child(l)
	_card.modulate.a = 0; var tw := _card.create_tween(); tw.tween_interval(0.8); tw.tween_property(_card, "modulate:a", 1.0, 0.7); tw.tween_interval(3.4); tw.tween_property(_card, "modulate:a", 0.0, 0.9); tw.tween_callback(_card.queue_free)
func arrive(t: String, sub: String) -> void:
	for c in _banner.get_children(): c.queue_free()
	for q in [[t, 62, Style.CREAM, true], [sub, 22, Style.MARI, false]]: var l := Style.label(q[0], q[1], q[2], q[3], 800); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 12); _banner.add_child(l)
	_banner.modulate.a = 1; var tw := _banner.create_tween(); tw.tween_interval(3.0); tw.tween_property(_banner, "modulate:a", 0.0, 0.8)
func toast(t: String, body: String) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.88), 6, 16)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -2); p.add_child(v); if t != "": v.add_child(Style.label(t, 17, Style.MARI, false, 700))
	var l := Style.label(body, 17); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 320; v.add_child(l); _toasts.add_child(p); if _toasts.get_child_count() > 3: _toasts.get_child(0).queue_free()
	var tw := p.create_tween(); p.modulate.a = 0; tw.tween_property(p, "modulate:a", 1.0, 0.15); tw.tween_interval(4.0); tw.tween_property(p, "modulate:a", 0.0, 0.4); tw.tween_callback(p.queue_free)
func mission_done(title: String, reward: int) -> void:
	for c in _banner.get_children(): c.queue_free()
	for q in [["Mission complete", 58, Style.MARI, true], ["%s   +₹%d" % [title, reward], 26, Style.CREAM, false]]: var l := Style.label(q[0], q[1], q[2], q[3], 800); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 12); _banner.add_child(l)
	_banner.modulate.a = 1; var tw := _banner.create_tween(); tw.tween_interval(4.5); tw.tween_property(_banner, "modulate:a", 0.0, 0.6)
func _draw_bars() -> void:
	var w := 260.0; _bars.draw_rect(Rect2(0, 16, w, 14), Color(Style.INK, 0.7)); var c := Style.CREAM if _hp > 35 else Style.VERM; _bars.draw_rect(Rect2(2, 18, (w - 4) * _hp / 100, 10), c); _bars.draw_rect(Rect2(0, 33, w, 6), Color(Style.INK, 0.7)); _bars.draw_rect(Rect2(2, 34, (w - 4) * main.player.stamina, 4), Style.TEAL.lightened(0.2))
	for q in [[272.0, "FOOD", 1.0 - GameState.hunger], [340.0, "REST", GameState.energy], [408.0, "WATER", 1.0 - Living.thirst()]]: _bars.draw_rect(Rect2(q[0], 16, 60, 14), Color(Style.INK, 0.7)); _bars.draw_rect(Rect2(q[0] + 2, 18, 56 * q[2], 10), Style.MARI if q[2] > 0.25 else Style.VERM); _bars.draw_string_outline(Style.font(false, 700), Vector2(q[0], 11), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(Style.INK, 0.75)); _bars.draw_string(Style.font(false, 700), Vector2(q[0], 11), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.CREAM)
	_bars.draw_string_outline(Style.font(false, 700), Vector2(0, 11), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(Style.INK, 0.75)); _bars.draw_string(Style.font(false, 700), Vector2(0, 11), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.CREAM)
func _process(_dt: float) -> void:
	if not visible: return
	_hp = lerpf(_hp, GameState.health, 0.15); _phone_icon.visible = not main.phone.on and not Touch.on; _phone_icon.queue_redraw(); _bars.queue_redraw(); if Engine.get_process_frames() % 3 == 0: map.queue_redraw()
	var h := int(GameState.hour); _coins.text = "₹%d%s    Day %d  %02d:%02d" % [GameState.coins, "  ·  bank ₹%d" % GameState.bank.balance if GameState.bank.open else "", GameState.day + 1, h, int(fmod(GameState.hour, 1.0) * 60)]
	_fps.visible = Settings.v.show_fps; _fps.text = "%d FPS   %d MB graphics" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]; var live := "" if GameInput.mode() == 0 else ("  camera tracking" if BodySync.tracking() else "  " + BodySync.status.left(70)); _mode.text = GameInput.MODE_NAMES[GameInput.mode()] + live; _mode.add_theme_color_override("font_color", Style.CREAM if GameInput.mode() == 0 else (Style.TEAL.lightened(0.4) if BodySync.tracking() else Style.MARI))
	var busy: bool = main.player.air != null or main.race.active() or main.player.vehicle is Aeroplane; _obj.visible = not busy; _title.visible = not busy
	if not busy and _pos.text != "": race_line("", "")
	var sky: bool = main.fly.on; _bars.visible = not sky; _place.text = World.place_name(main.fly.spot if sky else main.player.global_position); var v: Vehicle = main.player.vehicle; _speed.text = "%d km/h" % roundi(absf(v.speed) * 3.6) if v else ""; var t: float = main.missions.time_left; _timer.text = "%d:%02d" % [int(t) / 60, int(t) % 60] if t >= 0 else ""; _timer.visible = t >= 0
	_cam.visible = GameInput.mode() != 0 and Settings.v.cam_preview and BodySync.tracking()

class MiniMap extends Control:
	var main: Node
	func _draw() -> void:
		var R := size.x / 2; var c := Vector2(R, R); var p: Vector3 = main.fly.spot if main.fly.on else main.player.global_position; var yaw: float = main.fly.yaw if main.fly.on else main.cam.yaw; var z := 0.95; var clip := func(q: Vector2) -> Vector2: return q
		draw_circle(c, R, Color(0.93, 0.92, 0.89, 0.95)); var to := func(x: float, y: float) -> Vector2: return (Vector2(x - p.x, y - p.z) * z).rotated(yaw)
		var seg := func(a: Vector2, b: Vector2, col: Color, w: float) -> void:   # clip a line to the round frame
			var d := b - a; var A := d.length_squared(); if A < 0.01: return
			var B := a.dot(d); var C := a.length_squared() - (R - 3) * (R - 3); var disc := B * B - A * C; if disc <= 0: return
			var s := sqrt(disc); var t0 := maxf(0, (-B - s) / A); var t1 := minf(1, (-B + s) / A); if t1 > t0: draw_line(c + a + d * t0, c + a + d * t1, col, w)
		if Sea.kind > 0 and Sea.shore(p) > -1:        # blue where there is water
			var st := 9.0; var k := int(R / z / st) + 1; var ox := floorf(p.x / st) * st; var oz := floorf(p.z / st) * st; var ax := Vector2(st * z, 0).rotated(yaw) / 2 * 1.04; var az := Vector2(0, st * z).rotated(yaw) / 2 * 1.04; var blue := Color("9cd0ee")
			for i in range(-k, k + 1):
				var run := 0                                      # neighbouring cells become one strip
				for j in range(-k, k + 2):
					var q: Vector2 = to.call(ox + i * st, oz + j * st); var w := j <= k and q.length() < R - 7 and Sea.shore(Vector3(ox + i * st, 0, oz + j * st)) > 3.0
					if w: run += 1
					elif run > 0: var b: Vector2 = c + q - az * 1.92; var a: Vector2 = b - az * 1.92 * (run - 1); draw_colored_polygon([a - ax - az, a + ax - az, b + ax + az, b - ax + az], blue); run = 0
		var P := World.P; if P:
			var ci := floori(p.x / 50); var cj := floori(p.z / 50); var seen := {}
			for x in range(ci - 2, ci + 3):
				for y in range(cj - 2, cj + 3):
					for e in P.grid.get(Vector2i(x, y), []):
						if seen.has(e): continue
						seen[e] = 1; var o := P.ei[e * 8 + 2]; var k := P.ecls(e); var w := clampf(P.ewidth(e) * z, 1.5, 12.0); var col := Color("ffcf66") if k <= 3 else (Color.WHITE if k <= 8 else Color("d8d2c6")); w = maxf(w, 3.0 if k <= 8 else 1.5)
						var a: Vector2 = to.call(P.ep[o].x, P.ep[o].z)
						for i in range(o + 1, o + P.ei[e * 8 + 3]): var b: Vector2 = to.call(P.ep[i].x, P.ep[i].z); seg.call(a, b, col, w); a = b
			var rc: Race = main.race; if rc.active():
				var a: Vector2 = to.call(rc.c.pts[0].x, rc.c.pts[0].z); for i in range(2, rc.n() + (2 if rc.c.loop else 0), 2): var q: Vector3 = rc.c.pts[i % rc.n()]; var b: Vector2 = to.call(q.x, q.z); seg.call(a, b, Style.MARI, 3.5); a = b
				for r in rc.racers: var q: Vector2 = to.call(r.global_position.x, r.global_position.z); if q.length() < R - 5: draw_circle(c + q, 4.5, Style.INK); draw_circle(c + q, 3.2, Color(0.4, 0.75, 1.0))
			var gp: PackedVector3Array = main.way; for i in range(1, gp.size()): seg.call(to.call(gp[i - 1].x, gp[i - 1].z), to.call(gp[i].x, gp[i].z), Signs.EDGE, 7.0)
			for i in range(1, gp.size()): seg.call(to.call(gp[i - 1].x, gp[i - 1].z), to.call(gp[i].x, gp[i].z), Color("4c9bff"), 4.5)
			for f in main.life.homes():
				var mine: bool = main.life.is_mine(f); var q: Vector2 = to.call(f.p[0], f.p[2]); if q.length() > R - 12: if mine: q = q.limit_length(R - 12)
				if q.length() <= R - 11.9: var hc: Color = Color("3fd07a") if mine else Color("ffb45a"); var hp := c + q; draw_colored_polygon(PackedVector2Array([hp + Vector2(-10, 0), hp + Vector2(0, -10), hp + Vector2(10, 0), hp + Vector2(7, 0), hp + Vector2(7, 8), hp + Vector2(-7, 8), hp + Vector2(-7, 0)]), Style.INK); draw_colored_polygon(PackedVector2Array([hp + Vector2(-7, -1), hp + Vector2(0, -7.5), hp + Vector2(7, -1), hp + Vector2(5, -1), hp + Vector2(5, 6), hp + Vector2(-5, 6), hp + Vector2(-5, -1)]), hc)
			for l in P.head.landmarks: if l.name != "": var q: Vector2 = to.call(l.p[0], l.p[2]); if q.length() < R - 8: draw_circle(c + q, 5, Style.INK); draw_circle(c + q, 3.5, Style.TEAL.lightened(0.3))
		for q in main.nav.close:
			var v: Vector2 = to.call(q[1].x, q[1].z); if v.length() > R - 12: if not q[2]: continue
			v = v.limit_length(R - 13); if q[2]: Signs.own(self, c + v, q[0], 11.0 if q[0] == "mall" else 9.0)
			else: draw_circle(c + v, 9.5, Color(0, 0, 0, 0.35)); draw_circle(c + v, 8.6, Color.WHITE); draw_texture_rect(Signs.pic(q[0]), Rect2(c + v - Vector2(6.6, 6.6), Vector2(13.2, 13.2)), false)
		for o in main.traffic.people: if o.brain.job == "police" and main.traffic.law.stars() > 0 or o.stolen: var q: Vector2 = to.call(o.global_position.x, o.global_position.z); if q.length() < R - 5: draw_circle(c + q, 4, Color(0.35, 0.6, 1.0) if not o.stolen else Style.VERM)
		for v in main.vehicles: if is_instance_valid(v): var q: Vector2 = to.call(v.global_position.x, v.global_position.z); if q.length() < R - 6 and v != main.player.vehicle: draw_rect(Rect2(c + q - Vector2(3, 3), Vector2(6, 6)), Style.CREAM)
		var m: Vector3 = main.sky_dive.target if main.player.air else (Vector3.INF if main.race.active() else main.missions.marker)
		if m != Vector3.INF: var q: Vector2 = to.call(m.x, m.z); q = q.limit_length(R - 9); draw_colored_polygon([c + q + Vector2(0, -9), c + q + Vector2(8, 0), c + q + Vector2(0, 9), c + q + Vector2(-8, 0)], Style.INK); draw_colored_polygon([c + q + Vector2(0, -6), c + q + Vector2(5.5, 0), c + q + Vector2(0, 6), c + q + Vector2(-5.5, 0)], Style.MARI)
		Signs.me(self, c, -main.player.heading + yaw + PI, 6.0); draw_arc(c, R - 1, 0, TAU, 64, Style.INK, 4, true); draw_arc(c, R - 3.5, 0, TAU, 64, Style.MARI, 1.5, true)
		var n: Vector2 = Vector2(0, -1).rotated(yaw) * (R - 12); if GameState.pin != Vector2.INF and P and Place.at_latlon(GameState.pin) == P.id: var pn := P.from_latlon(GameState.pin); var pq: Vector2 = to.call(pn.x, pn.z); Signs.pin(self, c + pq.limit_length(R - 14), 8.0)
		draw_circle(c + n, 9, Style.INK); draw_string(Style.font(false, 800), c + n + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.CREAM)
