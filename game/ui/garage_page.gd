class_name GaragePage extends CanvasLayer
## The page of the drive-in garage: the vehicle on its plate in the lamp light, a row of small pictures below, the price and one large button at the right.
var main: Node
var on := false
var hall: DriveIn
var spin := 0.22
var tab := 0                       # 0 my garage, 1 showroom, 2 repair
var cat := "car"
var sel := 0
var trim := 0
var tone := 0
var tiles: Array = []              # {n, d, p, k, i, f}
var doing := 0.0                   # work in progress, 0..1
var _todo := Callable()
var _root := Control.new()
var _strip := HBoxContainer.new()
var _sc := ScrollContainer.new()
var _cats := VBoxContainer.new()
var _tabs := HBoxContainer.new()
var _side := VBoxContainer.new()
var _cash := Style.label("", 20, Style.MARI, false, 700)
var _hello := Style.label("", 54, Color("ffd23c"), true, 800)
var _bar := ProgressBar.new()
var _cam := Camera3D.new()
var _show: Node3D = null           # the model of the showroom on the plate
var _go: Button
var _drag := false
var _in: Inside = null             # the body is lifted, the parts are seen
var _came := false                 # drove in with it
const TABS := ["My garage", "Showroom", "Repair"]
const CATS := [["car", "Vehicles"], ["paint", "Colour"], ["wheel", "Wheels"], ["lamp", "Lamps"], ["bumper", "Bumper"], ["spoiler", "Spoiler"], ["tint", "Glass"], ["seat", "Seats"], ["horn", "Horn"], ["engine", "Engine"], ["brake", "Brakes"], ["plate", "Number plate"]]
const FIX := [["all", "Everything"], ["engine", "Engine"], ["body", "Body, dents"], ["tyres", "Tyres"], ["glass", "Glass"], ["lamps", "Lamps"], ["bat", "Battery"], ["wash", "Wash"], ["oil", "Service, oil"]]

func _ready() -> void:
	layer = 7; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide(); _root.gui_input.connect(_mouse); add_child(_cam); _cam.fov = 44
	var top := Panel.new(); top.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.72), 0, 0)); _root.add_child(top); top.anchor_right = 1; top.offset_bottom = 58; top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tabs); _tabs.position = Vector2(20, 9); _tabs.add_theme_constant_override("separation", 8); _root.add_child(_cash); _cash.anchor_left = 1; _cash.anchor_right = 1; _cash.offset_left = -420; _cash.offset_right = -22; _cash.offset_top = 15; _cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_cats); _cats.position = Vector2(20, 70); _cats.add_theme_constant_override("separation", 3)
	_root.add_child(_sc); _sc.anchor_top = 1; _sc.anchor_bottom = 1; _sc.anchor_right = 1; _sc.offset_top = -134; _sc.offset_bottom = -12; _sc.offset_left = 20; _sc.offset_right = -330; _sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _sc.follow_focus = true; _sc.add_child(_strip); _strip.add_theme_constant_override("separation", 8)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.82), 10, 16)); _root.add_child(p); p.anchor_left = 1; p.anchor_right = 1; p.anchor_top = 1; p.anchor_bottom = 1; p.offset_left = -314; p.offset_right = -18; p.offset_top = -330; p.offset_bottom = -14; p.grow_vertical = Control.GROW_DIRECTION_BEGIN; p.add_child(_side); _side.add_theme_constant_override("separation", 6)
	_root.add_child(_hello); _hello.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _hello.anchor_left = 0; _hello.anchor_right = 1; _hello.offset_left = 0; _hello.offset_right = 0; _hello.offset_top = 90; _hello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _hello.mouse_filter = Control.MOUSE_FILTER_IGNORE; _hello.add_theme_constant_override("outline_size", 12); _hello.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.02, 0.9))
func car() -> Vehicle: return hall.bay if hall and is_instance_valid(hall.bay) else null
func own() -> Dictionary: var v := car(); var i: int = v.get_meta("own", -1) if v else -1; return GameState.garage[i] if i >= 0 and i < GameState.garage.size() else {}
func open(h: DriveIn) -> void:
	hall = h; on = true; _came = car() != null; _root.show(); _hello.text = ""; main.hud.visible = false; main.busy(true); doing = 0.0; main.cam.active = false
	_cam.global_transform = h.global_transform * Transform3D(Basis(), Vector3(-2.7, 1.75, h.half.y - 1.3)); _cam.look_at(h.to_global(Vector3(0.75, 0.42, -0.4))); _cam.current = true
	go(2 if car() and _worst() < 60 else 0, "paint" if car() else "car")
func _worst() -> float: var s := Garage.state(car()); return minf(float(s.engine), float(s.body))
func go(t: int, c := "") -> void:
	_undo(); tab = t; sel = 0; cat = c if c != "" else ["car" if car() == null else "paint", "0", "all"][t]; if t == 0 and car() == null: cat = "car"
	for n in _tabs.get_children() + _cats.get_children(): n.get_parent().remove_child(n); n.queue_free()
	for i in 3: _tabs.add_child(_flat(TABS[i], 20, i == tab, go.bind(i)))
	var L := []; if tab == 0: L = CATS.filter(func(q): return q[0] == "car" or car() != null and (not Tuning.KIT.has(q[0]) or Tuning.fits(car(), q[0]))).map(func(q): return [q[1], q[0]])
	elif tab == 1: for i in Motors.GROUPS.size(): L.append([Motors.GROUPS[i], str(i)])
	for q in L: _cats.add_child(_flat(q[0], 16, q[1] == cat, go.bind(tab, q[1])))
	_fill()
func _flat(t: String, s: int, hot: bool, f: Callable) -> Button:
	var b := Style.button(t, s, f); b.add_theme_stylebox_override("normal", Style.box(Color(Style.VERM, 0.95) if hot else Color(Style.INK, 0.66), 5, 10)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(132, 0); return b
## What the row below shows for this page.
func _fill() -> void:
	tiles = []; var v := car(); _model(null)
	if tab == 1:
		for id in Motors.CAT: if Motors.CAT[id][3] == int(cat): tiles.append({"n": Motors.CAT[id][0], "p": Motors.price(id), "id": id, "pic": ["car", Motors.CAT[id][2], absi(hash(id)) % 9], "d": Motors.CAT[id][7]})
	elif tab == 2:
		if v: for q in FIX: var x := cost(q[0]); tiles.append({"n": q[1], "p": x, "fix": q[0], "pic": ["fix", q[0], _state_of(q[0])], "d": _tell(q[0])})
	elif cat == "car":
		for i in GameState.garage.size(): var g: Dictionary = GameState.garage[i]; tiles.append({"n": Motors.name_of(g), "p": 0, "own": i, "pic": ["car", g.kind, int(g.c)], "d": "Engine %d%%.  Body %d%%." % [int(g.get("st", {}).get("engine", 100)), int(g.get("st", {}).get("body", 100))]})
	elif cat == "paint": for i in Tasks.PAINT.size(): tiles.append({"n": Tasks.PAINT[i][0], "p": 900 if v.size.x > 1.0 else 300, "paint": i, "pic": ["paint", Tasks.PAINT[i][1]], "d": "Two coats and a polish."})
	elif cat == "horn": for k in Cabin.HORNS: tiles.append({"n": Cabin.HORNS[k][0], "p": Cabin.HORNS[k][1], "horn": k, "pic": ["horn", k], "d": "Touch the picture to hear it."})
	elif cat == "engine": for i in 4: tiles.append({"n": ["As it came", "Stage 1", "Stage 2", "Stage 3"][i], "p": main.tasks.tune_price(_paper()) if i > 0 else 0, "tune": i, "pic": ["engine", i], "d": "%d%% faster, %d%% quicker." % [i * 7, i * 16]})
	elif Tuning.KIT.has(cat): for i in Tuning.KIT[cat][1].size(): tiles.append({"n": Tuning.KIT[cat][1][i][0], "p": Tuning.price(v, cat, i), "kit": cat, "i": i, "pic": ["kit", cat, i], "d": ["Stops %d%% shorter." % (i * 11) if cat == "brake" else "", ""][0 if cat == "brake" else 1]})
	sel = maxi(0, _now()); _draw_strip(); pick(sel, true)
func _paper() -> Dictionary: var g := own(); return g if not g.is_empty() else {"kind": car().kind, "tune": car().tune, "c": 0}
## Which one is on the vehicle now.
func _now() -> int:
	var v := car(); for i in tiles.size():
		var q: Dictionary = tiles[i]; if q.has("own") and v and int(v.get_meta("own", -1)) == q.own or q.has("paint") and v.tint.is_equal_approx(Tasks.PAINT[q.paint][1]) or q.has("horn") and Cabin.st(v).horn == q.horn or q.has("tune") and v.tune == q.tune or q.has("kit") and Tuning.has(v, q.kit) == q.i: return i
	return -1
func _draw_strip() -> void:
	for c in _strip.get_children(): _strip.remove_child(c); c.queue_free()
	for i in tiles.size(): var t := Tile.new(); t.page = self; t.i = i; _strip.add_child(t)
	if tiles.is_empty(): _strip.add_child(Style.label("Nothing on the plate. Drive in, or buy one in the showroom." if tab != 1 else "", 18))
func pick(i: int, quiet := false) -> void:
	if tiles.is_empty(): _fill_side(); return
	sel = clampi(i, 0, tiles.size() - 1); var q: Dictionary = tiles[sel]; var v := car(); if not quiet: Sfx.play("click", -12); spin = 1.5
	if q.has("id"): _model(Vehicle.model(Motors.CAT[q.id][2], Tasks.PAINT[tone][1], false))
	elif q.has("own") and not quiet: _bring(q.own)
	elif q.has("paint") and v: v.repaint(Tasks.PAINT[q.paint][1])
	elif q.has("kit") and v: Tuning.fit(v, {q.kit: q.i})
	elif q.has("horn") and not quiet: Sfx.play(q.horn if q.horn != "" else str(v.spec.horn), -10)
	for c in _strip.get_children(): c.queue_redraw()
	_fill_side()
## Back to what is really paid for.
func _undo() -> void:
	_shut()
	var v := car(); if v == null: return
	var g := own(); var c: Color = Tasks.PAINT[int(g.c)][1] if not g.is_empty() else v.get_meta("true_tint", v.tint); if not v.has_meta("true_tint"): v.set_meta("true_tint", v.tint)
	v.repaint(c); Tuning.fit(v)
func _bring(i: int) -> void:
	for w in main.vehicles: if is_instance_valid(w) and w.get_meta("own", -1) == i: if w == car(): return
	for w in main.vehicles.duplicate(): if is_instance_valid(w) and w.get_meta("own", -1) == i: main.vehicles.erase(w); w.queue_free()
	hall.put_on(_make(i)); _came = true
func _make(i: int) -> Vehicle:
	var g: Dictionary = GameState.garage[i]; var v := Vehicle.make(g.kind, hall._plate.global_transform, Tasks.PAINT[int(g.c)][1]); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); v.set_meta("own", i); Tasks.dress(v, g); return v
func _model(m: Node3D) -> void:
	if is_instance_valid(_show): _show.queue_free()
	_show = m; if car(): car().visible = m == null
	if m: hall._plate.add_child(m); m.position.y = 0.07
func _fill_side() -> void:
	for c in _side.get_children(): _side.remove_child(c); c.queue_free()
	_cash.text = "₹%s in hand     ₹%s in the bank" % [Store.money(GameState.coins), Store.money(GameState.bank.balance)]; var v := car()
	if tab != 1 and v:
		var s := Garage.state(v); _side.add_child(Style.label(str(v.get_meta("called", v.spec.name.capitalize())), 21, Style.CREAM, false, 700)); var all := condition(v); var l := Style.label("Condition %d%%" % all, 17, Color(0.5, 0.9, 0.5) if all > 75 else (Color(1, 0.8, 0.3) if all > 40 else Color(1, 0.45, 0.35)), false, 700); _side.add_child(l)
		if tab == 2: for q in [["Engine", s.engine], ["Body", s.body], ["Tyres", _state_of("tyres")], ["Battery", s.get("bat", 100.0)], ["Clean", 100.0 - s.dirt * 100.0]]: _side.add_child(_gauge(q[0], q[1]))
		if own().is_empty(): var w := Style.label("Not registered in your name: the work stays on it, but it is not kept with your vehicles.", 13, Style.DIM); w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _side.add_child(w)
	if not tiles.is_empty():
		var q: Dictionary = tiles[sel]; _side.add_child(Style.label(q.n, 22 if tab == 1 else 19, Style.MARI, false, 700)); if q.d != "": var d := Style.label(q.d, 14, Style.DIM); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _side.add_child(d)
		var price: int = q.p; var word := "Fit it"; if q.has("id"):
			var C: Array = Motors.CAT[q.id]; price = Motors.price(q.id, trim) + Motors.fees(q.id, trim); word = "Buy"; var S: Dictionary = Vehicle.SPECS[C[2]]; _side.add_child(Style.label("%s   ·   %d km/h" % [C[1], S.top * C[5] * Motors.TRIM[trim][2] * 3.6], 14))
			var h := HBoxContainer.new(); _side.add_child(h); for i in Motors.TRIM.size(): var b := _flat(Motors.TRIM[i][0], 13, i == trim, func(): trim = i; _fill_side()); b.custom_minimum_size.x = 0; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_text = true; h.add_child(b)
			var u := HFlowContainer.new(); _side.add_child(u); for i in Tasks.PAINT.size(): var b := Button.new(); b.custom_minimum_size = Vector2(26, 26); b.focus_mode = Control.FOCUS_NONE; b.add_theme_stylebox_override("normal", Style.box(Tasks.PAINT[i][1], 13, 0, Style.MARI if i == tone else Color(1, 1, 1, 0.3), 3 if i == tone else 1)); b.add_theme_stylebox_override("hover", Style.box(Tasks.PAINT[i][1], 13, 0, Color.WHITE, 2)); b.pressed.connect(func(): tone = i; pick(sel, true)); u.add_child(b)
		elif q.has("fix"): word = "Repair"
		elif q.has("own"): word = ""; price = 0
		var have := sel == _now() and tab == 0; var free := q.has("fix") and price == 0
		if have or free or word == "": _side.add_child(Style.label("On your vehicle now" if have and not q.has("own") else ("Nothing to do here" if free else "It stands on the plate"), 16, Color(0.6, 0.9, 0.6)))
		else:
			_side.add_child(Style.label("₹" + Store.money(price) if price > 0 else "free", 30, Color("ffe27a"), false, 800)); _go = Style.button(word, 26, buy); _go.add_theme_stylebox_override("normal", Style.box(Style.VERM, 8, 14)); _go.add_theme_stylebox_override("hover", Style.box(Style.VERM.lightened(0.15), 8, 14)); _go.alignment = HORIZONTAL_ALIGNMENT_CENTER; _side.add_child(_go)
	if tab != 1 and Inside.can(v): var see := Style.button("Lower the body" if is_instance_valid(_in) and _in.want > 0 else "Lift the body, see inside", 16, look_in); see.alignment = HORIZONTAL_ALIGNMENT_CENTER; _side.add_child(see)
	var out := Style.button("Drive out" if v and _came else "Leave", 20, close); out.alignment = HORIZONTAL_ALIGNMENT_CENTER; out.add_theme_stylebox_override("normal", Style.box(Style.TEAL, 8, 10)); _side.add_child(out)
func look_in() -> void:
	if is_instance_valid(_in): _in.want = 0.0 if _in.want > 0 else 1.0
	elif Inside.can(car()): _in = Inside.open(car()); GameState.count("lookinside")
	Sfx.play("door", -10, 0.7); _fill_side()
func _shut() -> void:
	if is_instance_valid(_in): _in.done()
	_in = null
func _gauge(n: String, x: float) -> Control:
	var h := HBoxContainer.new(); var l := Style.label(n, 14); l.custom_minimum_size.x = 66; h.add_child(l); var b := ProgressBar.new(); b.value = x; b.show_percentage = false; b.custom_minimum_size = Vector2(120, 12); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.add_theme_stylebox_override("background", Style.box(Color(1, 1, 1, 0.12), 4, 0)); b.add_theme_stylebox_override("fill", Style.box(Color(0.35, 0.8, 0.4) if x > 70 else (Color(0.95, 0.7, 0.2) if x > 35 else Color(0.9, 0.25, 0.2)), 4, 0)); h.add_child(b)
	var t := Style.label("%d%%" % int(x), 14, Style.CREAM, false, 700); t.custom_minimum_size.x = 44; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(t); return h
static func condition(v: Vehicle) -> int:
	var s := Garage.state(v); var t := 0.0; for q in s.tyres: t += float(q) / 4.0
	return int(float(s.engine) * 0.4 + float(s.body) * 0.35 + t * 0.15 + (5.0 if s.glass else 0.0) + (5.0 if s.lamps else 0.0))
func _state_of(k: String) -> int:
	var v := car(); var s := Garage.state(v); match k:
		"all": return condition(v)
		"tyres": return int((float(s.tyres[0]) + float(s.tyres[1]) + float(s.tyres[2]) + float(s.tyres[3])) / 4.0)
		"glass", "lamps": return 100 if s[k] else 0
		"bat": return int(s.get("bat", 100.0))
		"wash": return int(100 - float(s.dirt) * 100)
		"oil": return int(clampf((float(s.service) - float(s.km)) / 50.0, 0, 100))
	return int(s[k])
func _tell(k: String) -> String:
	return {"all": "Engine, body, tyres, glass, lamps, battery, oil and a wash.", "engine": "Weak engines are slow and boil in the sun.", "body": "Hammer, filler, paint. The dents go.", "tyres": "New air or new rubber.", "glass": "New windows without cracks.", "lamps": "So that others see you too.", "bat": "Charged full.", "wash": "Soap, water and a boy who sings.", "oil": "Good for 5000 kilometres."}[k]
func cost(k: String) -> int:
	var v := car(); var s := Garage.state(v); var z := 1.0 if v.size.x > 1.0 else 0.4; match k:
		"engine": return int((100 - float(s.engine)) * 22 * z)
		"body": return int((100 - float(s.body)) * 14 * z)
		"tyres": return int(s.tyres.filter(func(q): return q <= 60).size() * 400 * z)
		"glass": return 0 if s.glass else int(900 * z)
		"lamps": return 0 if s.lamps else int(350 * z)
		"bat": return 0 if float(s.get("bat", 100.0)) > 80 else int(300 * z)
		"wash": return 0 if float(s.dirt) < 0.04 else int(100 * z)
		"oil": return 0 if _state_of("oil") > 90 else int(800 * z)
	var t := 0; for q in FIX.slice(1): t += cost(q[0])
	return t
func mend(k: String) -> void:
	var v := car(); var s := Garage.state(v); for q in ([k] if k != "all" else FIX.slice(1).map(func(x): return x[0])):
		match q:
			"engine", "body": s[q] = 100.0
			"tyres": s.tyres = [100.0, 100.0, 100.0, 100.0]; s["psi"] = 100.0
			"glass", "lamps": s[q] = true
			"bat": s["bat"] = 100.0
			"wash": s.dirt = 0.0
			"oil": s.service = float(s.km) + 5000.0; s["cool"] = 100.0
	if k in ["engine", "all"]: s["boil"] = false; s["heat"] = 0.3; if v.has_meta("burning"): v.remove_meta("burning"); for c in v.get_children(): if c is Garage.Fire_: c.queue_free()
	main.garage.look(v)
## The large button.
func buy() -> void:
	if doing > 0 or tiles.is_empty(): return
	var q: Dictionary = tiles[sel]; var v := car(); var g := own()
	if q.has("id"):
		if not main.motors.buy(q.id, trim, tone, false, -1): _fill_side(); return
		main.motors._due = -1; main.board.close(); main.busy(true); var i := GameState.garage.size() - 1; _model(null); hall.put_on(_make(i)); _came = true; Sfx.play("complete", -4); _hello.text = "It is yours!"; spin = 3.0; go(0, "paint"); _bye(); return
	if q.p > 0 and not main.life.pay(q.p, q.n): Sfx.play("fail", -10); return
	_todo = _apply.bind(q, v, g)
	doing = 0.001; hall.work(2.4); _hello.text = "Working..."
func _apply(q: Dictionary, v: Vehicle, g: Dictionary) -> void:
	if q.has("fix"): mend(q.fix); return
	if q.has("horn"): Cabin.st(v).horn = q.horn; return
	if q.has("kit"): Tuning.of(v)[q.kit] = q.i; return
	if q.has("tune"): v.tune = q.tune; g["tune"] = q.tune; return
	v.set_meta("true_tint", Tasks.PAINT[q.paint][1]); g["c"] = q.paint
func _finish() -> void:
	if _todo.is_valid(): _todo.call(); _todo = Callable()
	var q: Dictionary = tiles[sel]; _hello.text = "Like new!" if q.has("fix") else "It is yours!"; Sfx.play("complete", -6); GameState.count("tuned"); spin = 2.6; var i := sel; _undo(); _fill(); pick(i, true); if tab == 0: main.save()
	_bye()
func _bye() -> void: var t := _hello.text; get_tree().create_timer(2.2).timeout.connect(func(): if _hello.text == t: _hello.text = "")
func close() -> void:
	if not on: return
	if doing > 0: doing = 0.0; _finish()
	_undo(); _model(null); on = false; _root.hide(); _cam.current = false; main.cam.active = true; main.cam.cam.current = true; main.hud.visible = true; main.busy(false); var v := car()
	if v and _came: hall.out(v, true)
	else: main.player.teleport(hall.to_global(Vector3(-DriveIn.GATE - 0.6, 0.15, hall.half.y - 1.6)), hall.global_rotation.y); main.cam.yaw = main.player.heading + PI; main.cam.snap()
func _process(dt: float) -> void:
	if not on: return
	if doing > 0: doing += dt / 2.0; _hello.text = "Working...  %d%%" % int(minf(doing, 1.0) * 100); if doing >= 1.0: doing = 0.0; _finish()
	if car(): _cam.fov = lerpf(_cam.fov, 34.0 if car().size.x < 1.0 and tab != 1 else 46.0, 1 - exp(-3 * dt))
	else: _cam.fov = lerpf(_cam.fov, 46.0, 1 - exp(-3 * dt))
	if Input.is_action_just_pressed("pause"): close(); return
	Thumb.step(self)
func _mouse(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _drag = e.pressed
	elif e is InputEventMouseMotion and _drag: hall.turn += e.relative.x * 0.012; spin = 0.0
func _unhandled_key_input(e: InputEvent) -> void:
	if not on or not e.is_pressed(): return
	if e.keycode in [KEY_A, KEY_LEFT]: pick(sel - 1); get_viewport().set_input_as_handled()
	elif e.keycode in [KEY_D, KEY_RIGHT]: pick(sel + 1); get_viewport().set_input_as_handled()

class Tile extends Button:
	var page: GaragePage; var i := 0
	func _ready() -> void:
		custom_minimum_size = Vector2(124, 98); focus_mode = Control.FOCUS_ALL; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		pressed.connect(func(): page.pick(i)); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		if i >= page.tiles.size(): return
		var q: Dictionary = page.tiles[i]; var hot := page.sel == i; draw_style_box(Style.box(Color(Style.PLUM, 0.95) if hot or is_hovered() else Color(Style.INK, 0.80), 8, 0, Color("ffd23c") if hot else Color(1, 1, 1, 0.12), 3 if hot else 1), Rect2(Vector2.ZERO, size)); var c := Vector2(size.x / 2, 38); var P: Array = q.pic; var w := Style.CREAM
		match P[0]:
			"car":
				var t := Thumb.get_(P[1], P[2]); if t: draw_texture_rect(t, Rect2(6, 4, size.x - 12, 68), false)
				else: draw_string(Style.font(), Vector2(0, 44), "...", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, w)
			"paint": draw_circle(c, 27, Color(0, 0, 0, 0.4)); draw_circle(c, 25, P[1]); draw_arc(c, 20, PI * 1.05, PI * 1.55, 14, Color(1, 1, 1, 0.55), 5.0, true)
			"horn": draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -5), c + Vector2(-6, -5), c + Vector2(12, -17), c + Vector2(12, 17), c + Vector2(-6, 5), c + Vector2(-20, 5)]), w); for k in 3: draw_arc(c + Vector2(12, 0), 8.0 + k * 6, -0.8, 0.8, 10, Color("ffd23c"), 3.0, true)
			"engine": draw_rect(Rect2(c + Vector2(-20, -12), Vector2(40, 26)), w); draw_rect(Rect2(c + Vector2(-12, -20), Vector2(24, 8)), w); draw_rect(Rect2(c + Vector2(20, -5), Vector2(8, 12)), w); for k in P[1]: draw_rect(Rect2(c + Vector2(-16 + k * 12, -6), Vector2(8, 14)), Style.VERM)
			"fix": _fix(c, P[1]); draw_rect(Rect2(14, 65, size.x - 28, 4), Color(1, 1, 1, 0.15)); draw_rect(Rect2(14, 65, (size.x - 28) * P[2] / 100.0, 5), Color(0.35, 0.8, 0.4) if P[2] > 70 else (Color(0.95, 0.7, 0.2) if P[2] > 35 else Color(0.9, 0.25, 0.2)))
			"kit": _kit(c, P[1], P[2])
		var f := Style.font(false, 700); draw_string(f, Vector2(4, 82), q.n, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 13, w); draw_string(f, Vector2(4, 94), "₹" + Store.money(q.p) if q.p > 0 else ("%d%%" % P[2] if P[0] == "fix" else ""), HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, Color("ffd23c"))
	func _fix(c: Vector2, k: String) -> void:
		var w := Style.CREAM; match k:
			"engine": draw_rect(Rect2(c + Vector2(-18, -10), Vector2(36, 22)), w); draw_rect(Rect2(c + Vector2(-10, -18), Vector2(20, 8)), w); draw_rect(Rect2(c + Vector2(18, -4), Vector2(8, 10)), w)
			"tyres": draw_arc(c, 18, 0, TAU, 28, w, 9.0, true); draw_circle(c, 5, w)
			"glass": draw_polyline(PackedVector2Array([c + Vector2(-26, 14), c + Vector2(-14, -14), c + Vector2(14, -14), c + Vector2(26, 14), c + Vector2(-26, 14)]), w, 4.0, true); draw_line(c + Vector2(-8, 8), c + Vector2(6, -8), Color("7ec8e8"), 3, true)
			"lamps": draw_arc(c + Vector2(-4, 0), 15, PI / 2, PI * 1.5, 16, w, 4.0, true); draw_line(c + Vector2(-4, -15), c + Vector2(-4, 15), w, 4); for y in [-10, 0, 10]: draw_line(c + Vector2(4, y), c + Vector2(24, y * 1.4), Color("ffd23c"), 3, true)
			"bat": draw_rect(Rect2(c + Vector2(-22, -10), Vector2(44, 26)), w, false, 4); draw_rect(Rect2(c + Vector2(-15, -16), Vector2(8, 6)), w); draw_rect(Rect2(c + Vector2(7, -16), Vector2(8, 6)), w); draw_string(Style.font(false, 800), c + Vector2(-17, 10), "-  +", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, w)
			"wash": for q in [Vector2(-14, 4), Vector2(2, -8), Vector2(16, 6)]: draw_circle(c + q, 7, Color("7ec8e8")); draw_colored_polygon(PackedVector2Array([c + q + Vector2(-6, -3), c + q + Vector2(6, -3), c + q + Vector2(0, -16)]), Color("7ec8e8"))
			"oil": draw_rect(Rect2(c + Vector2(-16, -6), Vector2(30, 22)), Color("d8a020")); draw_line(c + Vector2(14, -2), c + Vector2(26, -14), Color("d8a020"), 5, true); draw_rect(Rect2(c + Vector2(-8, -14), Vector2(12, 8)), Color("d8a020"))
			_: draw_line(c + Vector2(-16, 16), c + Vector2(8, -8), w, 7, true); draw_arc(c + Vector2(13, -13), 9, PI * 0.0, PI * 1.55, 18, w, 6.0, true)
	func _kit(c: Vector2, k: String, n: int) -> void:
		var w := Style.CREAM; match k:
			"wheel":
				draw_circle(c, 28, Color(0.06, 0.06, 0.07)); draw_arc(c, 27, 0, TAU, 32, Color(0.35, 0.35, 0.37), 2.0, true); var r: Color = Tuning.RIM[n - 1] if n > 0 else Color(0.55, 0.55, 0.57); draw_arc(c, 19, 0, TAU, 32, r, 3.0, true); var s: int = [6, 5, 12, 7, 6][n]; for j in s: var d := Vector2(0, -18).rotated(j * TAU / s); draw_line(c, c + d, r, [5.0, 6.0, 2.0, 4.0, 5.0][n], true)
				draw_circle(c, 5, r)
			"lamp": var g: Color = Tuning.GLOW[n]; for j in 4: draw_circle(c, 26 - j * 5, Color(g, 0.22 + 0.2 * j)); draw_circle(c, 9, g.lightened(0.4)); if n == 4: draw_rect(Rect2(c + Vector2(-26 + j * 14, -6), Vector2(11, 12)), Color.WHITE)
			"bumper": var col: Color = [Color(0.5, 0.5, 0.52), Color(0.92, 0.94, 0.97), Color(0.12, 0.12, 0.13), Color(0.75, 0.05, 0.05)][n]; draw_style_box(Style.box(col, 8, 0, Color(1, 1, 1, 0.3), 1), Rect2(c + Vector2(-38, -2), Vector2(76, 15))); if n == 1: draw_line(c + Vector2(-34, -10), c + Vector2(34, -10), col, 5, true); if n == 2: draw_polyline(PackedVector2Array([c + Vector2(-18, 0), c + Vector2(-18, -22), c + Vector2(18, -22), c + Vector2(18, 0)]), Color(0.3, 0.3, 0.32), 5, true)
			"spoiler": draw_colored_polygon(PackedVector2Array([c + Vector2(-34, 20), c + Vector2(-30, 6), c + Vector2(34, 6), c + Vector2(34, 20)]), Color(0.5, 0.5, 0.52)); if n > 0: var h: float = [3, 12, 22][n - 1]; draw_line(c + Vector2(-6, 6), c + Vector2(-2, 6 - h), w, 3, true); draw_line(c + Vector2(18, 6), c + Vector2(22, 6 - h), w, 3, true); draw_line(c + Vector2(-22, 6 - h), c + Vector2(34, 2 - h), Style.VERM, 6, true)
			"tint": draw_colored_polygon(PackedVector2Array([c + Vector2(-34, 18), c + Vector2(-18, -18), c + Vector2(18, -18), c + Vector2(34, 18)]), Color("9ad0e6").lerp(Color(0.02, 0.02, 0.03), [0.0, 0.45, 0.75, 0.97][n])); draw_polyline(PackedVector2Array([c + Vector2(-34, 18), c + Vector2(-18, -18), c + Vector2(18, -18), c + Vector2(34, 18), c + Vector2(-34, 18)]), w, 2.0, true)
			"seat": var col: Color = Tuning.COVER[n - 1] if n > 0 else Color(0.35, 0.35, 0.36); draw_style_box(Style.box(col, 8, 0), Rect2(c + Vector2(-16, -28), Vector2(16, 44))); draw_style_box(Style.box(col.lightened(0.1), 7, 0), Rect2(c + Vector2(-14, 8), Vector2(38, 15)))
			"brake": draw_circle(c, 25, Color(0.66, 0.68, 0.70)); draw_circle(c, 11, Color(0.2, 0.2, 0.22)); for j in 4 + n * 3: draw_circle(c + Vector2(0, -18).rotated(j * TAU / (4 + n * 3)), 2.4, Color(0.2, 0.2, 0.22)); draw_arc(c, 21, -0.6, 0.6, 12, [Color(0.4, 0.4, 0.42), Color("d8a020"), Color(0.8, 0.1, 0.08), Color(0.85, 0.75, 0.05)][n], 11, true)
			"plate": var p: Array = Tuning.PLATE[n]; draw_style_box(Style.box(p[0], 4, 0, Color(0.5, 0.5, 0.5), 1), Rect2(c + Vector2(-44, -14), Vector2(88, 28))); var s := str(Garage.state(page.car()).plate) if page.car() else "TN 01"; draw_string(Style.font(false, 800), c + Vector2(-42, 6), s, HORIZONTAL_ALIGNMENT_CENTER, 84, 14, p[1])

## Small pictures of the vehicles, taken one at a time by a camera of their own and kept.
class Thumb extends Object:
	static var made := {}; static var want: Array = []; static var _vp: SubViewport; static var _m: Node3D; static var _key := ""; static var _n := 0
	static func get_(k: String, c: int) -> Texture2D:
		var key := "%s%d" % [k, c]; if made.has(key): return made[key]
		if not [k, c] in want: want.append([k, c])
		return null
	static func step(page: GaragePage) -> void:
		if DisplayServer.get_name() == "headless": want.clear(); return
		if _vp and _key != "" :
			_n += 1; if _n < 3: return
			var im := _vp.get_texture().get_image(); if im: made[_key] = ImageTexture.create_from_image(im)
			_key = ""; _m.queue_free(); for c in page._strip.get_children(): c.queue_redraw()
			return
		if want.is_empty(): return
		if _vp == null or not is_instance_valid(_vp):
			_vp = SubViewport.new(); _vp.size = Vector2i(224, 136); _vp.own_world_3d = true; _vp.transparent_bg = true; _vp.msaa_3d = Viewport.MSAA_4X; page.add_child(_vp); var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0, 0, 0, 0); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(0.75, 0.80, 0.90); en.ambient_light_energy = 0.9; e.environment = en; _vp.add_child(e)
			var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.8, 0.5, 0); l.light_energy = 1.6; _vp.add_child(l); var cam := Camera3D.new(); cam.name = "c"; cam.fov = 24; _vp.add_child(cam)
		var q: Array = want.pop_front(); _key = "%s%d" % q; _n = 0; _m = Vehicle.model(q[0], Tasks.PAINT[clampi(q[1], 0, Tasks.PAINT.size() - 1)][1], false); _vp.add_child(_m); var S: Vector3 = Vehicle.SPECS[q[0]].size; var d := maxf(S.z * 1.02, S.y * 1.9) / 2 / tan(deg_to_rad(12)) / 1.64 + S.z * 0.35; var cam: Camera3D = _vp.get_node("c")
		cam.position = Vector3(-0.72, 0.36, 0.76).normalized() * d + Vector3(0, S.y * 0.45, 0); cam.look_at_from_position(cam.position, Vector3(0, S.y * 0.50, 0)); _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
