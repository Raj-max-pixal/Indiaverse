class_name Menu extends CanvasLayer
var main: Node
var root := Control.new()
var panel := PanelContainer.new()
var page := ""
var from := "main"
var tab := "Graphics"
var _load := Control.new()
var _bar := ColorRect.new()
var _live: Array[Callable] = []
var _cap: Label
var _title: Label

func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; for c in [root, _load]: add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Style.INK; bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _load.add_child(bg); var t := Style.label("MAZINDI", 72, Style.MARI, true, 800); _load.add_child(t); t.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); t.offset_left = 72; t.offset_top = -190
	_cap = Style.label("Building the neighbourhood…", 18, Style.DIM); _load.add_child(_cap); _cap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); _cap.offset_left = 76; _cap.offset_top = -88; _title = t; _bar.color = Style.VERM; _load.add_child(_bar); _bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); _bar.offset_top = -8; _bar.offset_bottom = 0; root.hide()
func show_loading(on: bool, info := {}) -> void:
	_load.visible = on; if on: root.hide()
	if not info.is_empty(): _title.text = info.name; _cap.text = "%s, %s  ·  %.3f° N  %.3f° E" % [info.area, info.state, info.lat, info.lon]
func trouble(t: String) -> void: _cap.text = t
func add_note(t: String) -> void: if _cap.text.count("\n") == 0: _cap.text += "\n" + t
func set_loading(f: float) -> void: _bar.size.x = _load.size.x * f
func close() -> void: root.hide(); page = ""
func _back() -> void: open(from)
func open(p: String) -> void:
	if p in ["main", "pause"]: from = p
	page = p; _live.clear(); for c in root.get_children(): root.remove_child(c); c.queue_free()
	root.show(); var shade := TextureRect.new(); var g := Gradient.new(); g.set_color(0, Color(Style.INK, 0.96)); g.set_color(1, Color(Style.INK, 0.05 if p == "main" else (1.0 if p == "map" else 0.55))); g.set_offset(0, 0.18); g.set_offset(1, 0.72 if p == "main" else 1.0); var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 512; gt.height = 4; shade.texture = gt; shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(shade); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stripe := ColorRect.new(); stripe.color = Style.MARI; root.add_child(stripe); stripe.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); stripe.offset_right = 10; var st2 := ColorRect.new(); st2.color = Style.INK; root.add_child(st2); st2.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); st2.offset_left = 10; st2.offset_right = 14
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); root.add_child(v); v.position = Vector2(64, 0); v.anchor_bottom = 1; v.offset_left = 64; v.offset_right = 1190; v.offset_top = 36; v.offset_bottom = -28
	var outer := v; if p in ["main", "pause"]:      # the list scrolls when it is too long; Exit stands below it and is always seen
		var sc := _scrolled(outer); v = VBoxContainer.new(); v.add_theme_constant_override("separation", 2); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v)
	match p:
		"main": _main(v)
		"pause":
			_head(v, "Paused", World.place_name(main.player.global_position)); _btn(v, "Resume", main.resume); _btn(v, "Travel", open.bind("globes")); _btn(v, "Races, flying, sea", open.bind("events")); if main.race.active() or main.player.air: _btn(v, "Leave this event", func(): main.resume(); main.race.stop(); main.quit_dive())
			var h1 := HBoxContainer.new(); h1.add_theme_constant_override("separation", 14); v.add_child(h1); for q in [["Map", "map"], ["Pets", "pets"], ["Test robot", "robot"], ["Saves", "saves"], ["Play a mission again", "again"], ["Numbers", "numbers"]]: h1.add_child(Style.button(q[0], 23, open.bind(q[1])))
			h1.add_child(Style.button("Ask the helper", 23, func(): main.helper.ui.open()))
			if not Touch.on: h1.add_child(Style.button("Photo mode", 23, func(): main.photo.open(main)))
			if main.state != main.MENU and World.P: _btn(v, "My real house or shop", func(): main.resume(); main.myplace.open())
			_btn(v, "Save game", _save); _btn(v, "Settings", open.bind("settings")); _btn(v, "Controls", open.bind("controls")); if not Web.on(): _btn(v, "Webcam setup", open.bind("webcam"))
			_foot(outer, "Save and go to the main menu", main.to_menu)
		"settings": _settings(v)
		"players": _players(v)
		"travel": _travel(v)
		"globes": _globes(v)
		"map": _map(v)
		"events": _events(v)
		"pets": _pets(v)
		"robot": _robot(v)
		"controls": _controls(v)
		"webcam": _webcam(v)
		"keys": _keys(v)
		"saves": _saves(v)
		"again": _again(v)
		"numbers": _numbers(v)
		"credits": _credits(v)
		"premium": _premium_page(v)
	for c in v.get_children(): if c is Button and not c.disabled: c.grab_focus(); break
func _btn(v: Control, t: String, f: Callable, size := 23) -> Button: var b := Style.button(t, size, f); b.custom_minimum_size.x = 320; b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(b); return b
func _head(v: Control, t: String, sub := "") -> void: v.add_child(Style.label(t, 50, Style.MARI, true, 800)); if sub != "": v.add_child(Style.label(sub, 17, Style.DIM)); _gap(v, 12)
## The row that never leaves the screen: Exit, and beside it one more way out.
func _foot(v: Control, more := "", f := Callable()) -> void:
	var h := HBoxContainer.new(); h.name = "foot"; h.add_theme_constant_override("separation", 14); v.add_child(h)
	if more != "": h.add_child(Style.button(more, 23, f))
	if Web.on(): return
	var b := Style.button("Exit game", 23, main.quit_game); b.name = "exit"; b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 16)); h.add_child(b)
func _gap(v: Control, h: float) -> void: var c := Control.new(); c.custom_minimum_size.y = h; v.add_child(c)
func _save() -> void: main.hud.toast("Saved", "Your progress is safe.") if main.save() else main.hud.toast("Could not save", "Check that your disk is not full.")
## Normal runs on every laptop. Premium is the same game with film light, for a PC with a graphics card.
func _quality(v: VBoxContainer) -> void:
	var on: bool = Settings.premium(); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); h.add_child(Style.label("Picture", 19, Style.CREAM, false, 600))
	for i in 2:
		var b := Style.button(["Normal", "PREMIUM"][i], 19, _premium.bind(i == 1)); h.add_child(b)
		if on == (i == 1): b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 16)); b.add_theme_stylebox_override("hover", Style.box(Style.VERM, 5, 16)); b.add_theme_color_override("font_hover_color", Style.CREAM)
	h.add_child(Style.label(Settings.premium_note if Settings.premium_note != "" else ("Film light, reflections and soft shadows are on" if on else "Premium: film light, for a PC with a graphics card"), 15, Style.DIM)); _gap(v, 6); Settings.premium_ready()
func _premium(yes: bool) -> void:
	if yes == Settings.premium(): return
	if yes and Settings.card(RenderingServer.get_video_adapter_name()) != "good" and page != "premium": open("premium"); return
	if not Settings.switch_premium(yes): main.hud.toast("Could not switch", "The game stays in this mode.")
func _premium_page(v: VBoxContainer) -> void:
	_head(v, "Premium picture", "This computer draws with: " + RenderingServer.get_video_adapter_name())
	for t in ["Premium is made for a PC with its own graphics card (GeForce, Radeon RX or Arc).", "This one looks like built-in graphics. Premium may be very slow here, or may not start.", "If it does not start, open the game again: it comes back in Normal. Your saved game is the same in both."]: v.add_child(Style.label(t, 19, Style.CREAM))
	_gap(v, 14); _btn(v, "Back to the menu", _back); _btn(v, "Try Premium anyway", _premium.bind(true), 20)
func _main(v: VBoxContainer) -> void:
	var t := Style.label("MAZINDI", 92, Style.MARI, true, 800); t.add_theme_color_override("font_shadow_color", Style.VERM); t.add_theme_constant_override("shadow_offset_x", 4); t.add_theme_constant_override("shadow_offset_y", 4); v.add_child(t); v.add_child(Style.label("a game by  MULTIMAX", 20, Style.MARI, true, 600)); v.add_child(Style.label("வணக்கம்  ·  നമസ്കാരം  ·  ನಮಸ್ಕಾರ  ·  నమస్కారం  ·  South India", 21, Style.CREAM, false, 600)); _gap(v, 14)
	if not Web.on(): _quality(v)
	var has := GameState.has_save(); if has: _btn(v, "Continue", main.continue_game)
	if not has and Saves.has_any(): _btn(v, "Continue", main.continue_game)
	_btn(v, "Start game" if not has else "New game", main.new_game); _btn(v, "Travel to a place", open.bind("globes")); _btn(v, "Map of India", open.bind("map")); _btn(v, "Player: " + (str(Profiles.current().name) if Profiles.current().size() > 0 else "guest"), open.bind("players")); _btn(v, "Settings", open.bind("settings")); if not Web.on(): _btn(v, "Webcam setup", open.bind("webcam"))
	var h := HBoxContainer.new(); v.add_child(h); var two: Array[Button] = [_btn(h, "Controls", open.bind("controls")), _btn(h, "Saves", open.bind("saves")), _btn(h, "Credits", open.bind("credits"))]
	for q in two: q.custom_minimum_size.x = 0      # one row: with a saved game the list must still fit the screen
	var out: Control = v.get_parent().get_parent(); _foot(out); out.add_child(Style.label("v%s prototype   ·   %s" % [ProjectSettings.get_setting("application/config/version"), RenderingServer.get_video_adapter_name()], 14, Style.DIM))
func _row(v: Control, name_: String, w: Control, note := "") -> void:
	var h := HBoxContainer.new(); var l := Style.label(name_, 19, Style.CREAM, false, 500); l.custom_minimum_size.x = 300; h.add_child(l); h.add_child(w); if note != "": var n := Style.label("   " + note, 15, Style.DIM); h.add_child(n)
	h.custom_minimum_size.y = 40; v.add_child(h)
func _pick(v: Control, name_: String, opts: Array, cur: int, f: Callable, note := "") -> void:
	var h := HBoxContainer.new(); for i in opts.size():
		var b := Style.button(str(opts[i]), 17, func(): f.call(i); open(page)); if i == cur: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 16)); b.add_theme_stylebox_override("hover", Style.box(Style.VERM, 5, 16)); b.add_theme_color_override("font_hover_color", Style.CREAM)
		h.add_child(b)
	_row(v, name_, h, note)
func _toggle(v: Control, name_: String, key: String, note := "", after := Callable()) -> void: _pick(v, name_, ["Off", "On"], int(Settings.v[key]), func(i): Settings.put(key, i == 1); if after.is_valid(): after.call(), note)
func _slide(v: Control, name_: String, key: String, lo: float, hi: float, st: float, fmt: String, mul := 1.0, after := Callable()) -> void:
	var h := HBoxContainer.new(); var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = st; s.value = Settings.v[key]; s.custom_minimum_size = Vector2(280, 34); s.add_theme_stylebox_override("slider", Style.box(Color(Style.CREAM, 0.25), 3, 3)); s.add_theme_stylebox_override("grabber_area", Style.box(Style.MARI, 3, 3)); s.add_theme_stylebox_override("grabber_area_highlight", Style.box(Style.MARI, 3, 3)); var l := Style.label("  " + fmt % (s.value * mul), 17, Style.CREAM, false, 600)
	s.value_changed.connect(func(x): Settings.put(key, int(x) if Settings.v[key] is int else x); l.text = "  " + fmt % (x * mul); if after.is_valid(): after.call()); h.add_child(s); h.add_child(l); _row(v, name_, h)
## The towns as glass globes; the pictures of all of them are one button away.
func _globes(v: VBoxContainer) -> void:
	_head(v, "Travel", "Turn the wheel or press A and D, then click the globe in the middle to go in."); var g := Globes.new(); g.main = main; g.size_flags_vertical = Control.SIZE_EXPAND_FILL; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.custom_minimum_size.y = 380; v.add_child(g); _gap(v, 6)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); for q in [["Go in", g.enter], ["All places as pictures", open.bind("travel")], ["Back", _back]]: h.add_child(Style.button(q[0], 20, q[1]))
func _travel(v: VBoxContainer) -> void:
	_head(v, "Travel", "%d real places, built from open map data: the mapped streets and houses, one and a half to seven kilometres across." % Place.index().size()); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(g); var ix := Place.index()
	for id in ix:
		var b := Style.button("", 17, main.travel.bind(id)); b.custom_minimum_size = Vector2(208, 236); g.add_child(b); var t := TextureRect.new(); t.texture = Place.picture(id); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.position = Vector2(8, 8); t.size = Vector2(192, 150); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(t)
		b.add_theme_stylebox_override("normal", Style.box(Color(Style.PLUM, 0.85), 5, 8)); b.add_theme_stylebox_override("hover", Style.box(Style.VERM, 5, 8)); var n := Style.label(ix[id].name, 20, Style.MARI, false, 700); n.position = Vector2(10, 160); b.add_child(n); var a := Style.label(ix[id].area, 14, Style.CREAM); a.position = Vector2(10, 187); a.size = Vector2(190, 20); a.clip_text = true; b.add_child(a); var st := Style.label(ix[id].state + ("  ·  visited" if id in GameState.visited else ""), 13, Style.DIM); st.position = Vector2(10, 207); b.add_child(st)
	_gap(v, 6); _btn(v, "Back", _back, 20)
func _events(v: VBoxContainer) -> void:
	var P := World.P; var co := Race.course(P); _head(v, "Races, flying and the sea", "%s.  %d races, %d won.  %d jumps%s." % [P.head.name, GameState.races, GameState.wins, GameState.jumps, ", best %.0f m from the mark" % GameState.best_jump if GameState.best_jump >= 0 else ""])
	_btn(v, "Skydive from %d m" % Skydive.HEIGHT, main.begin_event.bind("skydive")); _btn(v, "Fly a small plane", main.begin_event.bind("plane")); _btn(v, "Fly an airliner", main.begin_event.bind("airliner"))
	if Sea.kind > 0:
		var kinds := {}; for b in main.vehicles: if is_instance_valid(b) and b is Boat and b.route.is_empty(): kinds[b.kind] = true
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); var bs: float = GameState.best.get(P.id + "/surf", 0.0)
		for q in [["surf", "Surfing" + ("  best %d" % bs if bs > 0 else "")], ["jetski", "Water scooter"], ["boat", "Fishing boat"], ["houseboat", "Houseboat"]]: if kinds.has(q[0]): h.add_child(Style.button(q[1], 20, main.begin_event.bind(q[0])))
	_gap(v, 6); v.add_child(Style.label("Street races: %s, %.1f km, five rivals. First place wins ₹%d." % ["%d laps" % (1 if co.len > 1900 else 2) if co.loop else "one sprint", co.len * (1 if not co.loop or co.len > 1900 else 2) / 1000.0, Race.PRIZE[0]] if not co.is_empty() else "The streets here are too narrow for a race.", 17, Style.DIM))
	if not co.is_empty(): for k in Race.KINDS: var t: float = GameState.best.get("%s/%s" % [P.id, k], 0.0); _btn(v, Race.KINDS[k] + ("     best %d:%05.2f" % [int(t) / 60, fmod(t, 60)] if t > 0 else ""), main.begin_event.bind(k))
	_gap(v, 6); _btn(v, "Back", _back if from == "main" else main.resume, 20)
## Players on this computer. Google sign-in would need a registered server of the owner, so accounts are local.
func _players(v: VBoxContainer) -> void:
	_head(v, "Players", "Every player has an own saved game on this computer. A PIN is optional. Nothing is sent anywhere."); var now := Profiles.current(); var pin := LineEdit.new(); pin.secret = true; pin.placeholder_text = "PIN, if you set one"; pin.max_length = 12; pin.custom_minimum_size = Vector2(320, 40); var nm := LineEdit.new(); nm.placeholder_text = "New player's name"; nm.max_length = 20; nm.custom_minimum_size = Vector2(320, 40)
	var after := func(e: String):
		if e != "": main.hud.toast("Players", e); return
		if GameState.has_save(): GameState.load_game()
		else: GameState.reset()
		main._load_then(main.open_menu)
	if now.size() > 0: v.add_child(Style.label("Signed in: " + str(now.name), 20, Style.CREAM)); _btn(v, "Sign out", func(): Profiles.logout(); after.call(""), 20)
	for q in Profiles.all().list: if q.id != now.get("id", ""): _btn(v, "Sign in: " + str(q.name), func(): after.call(Profiles.login(q.name, pin.text)), 20)
	_gap(v, 6); v.add_child(pin); v.add_child(nm); _btn(v, "Create this player", func(): after.call(Profiles.create(nm.text, pin.text)), 20); _gap(v, 6); _btn(v, "Back", _back, 20)
func _pets(v: VBoxContainer) -> void:
	_head(v, "Pets", "Feed a street dog, a cat, a goat or a parakeet. When it trusts you, it can come home with you." if GameState.pets.is_empty() else "%d of 8. Press N to talk to your pet, L to whistle." % GameState.pets.size())
	for i in GameState.pets.size():
		var d: Dictionary = GameState.pets[i]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); var e := LineEdit.new(); e.text = d.name; e.max_length = 16; e.custom_minimum_size = Vector2(190, 40); e.add_theme_font_size_override("font_size", 19); e.text_changed.connect(func(t): d.name = t if t.strip_edges() != "" else d.name); h.add_child(e)
		var l := Style.label("%s   trust %d%%   %s" % [Animal.KINDS[d.kind].name, int(d.love * 100), "hungry" if d.fed < 0.25 else "fed"], 18, Style.CREAM); l.custom_minimum_size.x = 330; h.add_child(l)
		h.add_child(Style.button("Walking with you" if GameState.pet == i else "Take along", 18, func(): main.pets.take(-1 if GameState.pet == i else i); open("pets")))
	_gap(v, 10); _btn(v, "Back", _back, 20)
func _robot(v: VBoxContainer) -> void:
	var R: Playtester = main.robot; _head(v, "Test robot", "It plays the game by itself: drives, crosses bridges, goes through every door, and writes down each fault with its position.")
	if R.busy: v.add_child(Style.label(R.line, 20, Style.CREAM)); _btn(v, "Let it carry on", main.resume); _btn(v, "Stop the robot", func(): R.stop_now = true; main.resume())
	else:
		_btn(v, "Test this place   (2 minutes)", func(): main.resume(); R.start([World.P.id])); _btn(v, "Test every place   (about 80 minutes)", func(): main.resume(); R.start(Place.index().keys()))
		if FileAccess.file_exists(Playtester.DIR + "report.txt"):
			var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sc); var l := Style.label(FileAccess.get_file_as_string(Playtester.DIR + "report.txt"), 15, Style.CREAM); sc.add_child(l)
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); h.add_child(Style.button("Copy the report", 19, func(): DisplayServer.clipboard_set(FileAccess.get_file_as_string(Playtester.DIR + "report.txt")); main.hud.toast("Copied", "Paste it to Claude to get the faults fixed."))); h.add_child(Style.button("Open the folder", 19, func(): OS.shell_open(ProjectSettings.globalize_path(Playtester.DIR))))
	_btn(v, "Back", _back, 20)
var _big: BigMap
var _side: VBoxContainer
var _find := ""
var _size := 1
## The big map: search, mark, travel, fly, or build any place in India.
func _map(v: VBoxContainer) -> void:
	v.offset_left = 30; v.offset_right = 0; v.anchor_right = 1; v.offset_right = -20; v.offset_top = 14; v.offset_bottom = -14; var h := HBoxContainer.new(); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 14); v.add_child(h); var L := VBoxContainer.new(); L.custom_minimum_size.x = 318; L.add_theme_constant_override("separation", 3); h.add_child(L); var fr := Control.new(); fr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(fr); _right = _peek_panel(); h.add_child(_right); _big = BigMap.new(); _big.main = main; fr.add_child(_big)
	L.add_child(Style.label("Map", 40, Style.MARI, true, 800)); var q := LineEdit.new(); q.placeholder_text = "Hospital, food, petrol, a town..."; q.text = _find; q.add_theme_font_override("font", Style.font(false, 500)); q.add_theme_font_size_override("font_size", 19); q.add_theme_stylebox_override("normal", Style.box(Color(Style.CREAM, 0.14), 5, 14)); q.add_theme_stylebox_override("focus", Style.box(Color(Style.CREAM, 0.20), 5, 14, Style.MARI, 2)); L.add_child(q)
	q.placeholder_text = "Mall, gym, petrol, a town..."; var fl := HBoxContainer.new(); fl.add_theme_constant_override("separation", 6); L.add_child(fl); _towns = [""] + _town_list(); _f_city = Kinds.choice(["All towns"] + _towns.slice(1).map(func(i): return Place.index()[i].name), func(_i): _filter()); _f_kind = Kinds.choice(Kinds.LIST.map(func(x): return x[0]), func(_i): _filter()); fl.add_child(_f_city); fl.add_child(_f_kind)
	var st := CheckButton.new(); st.text = "Only special places"; st.add_theme_font_override("font", Style.font(false, 600)); st.add_theme_font_size_override("font_size", 16); st.add_theme_color_override("font_color", Style.MARI); st.focus_mode = Control.FOCUS_NONE; st.toggled.connect(func(on): _big.only_own = on; _big._sync(); _filter()); L.add_child(st); _f_own = st
	var g := HBoxContainer.new(); L.add_child(g); for z in [["All India", func(): _open_state("")], ["My state", func(): _open_state(World.P.head.state)], ["Here", func(): _open_city(World.P.id)]]: g.add_child(Style.button(z[0], 17, z[1]))
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; L.add_child(sc); _side = VBoxContainer.new(); _side.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _side.add_theme_constant_override("separation", 2); sc.add_child(_side); L.add_child(Style.button("Close map", 19, _back if from == "main" else main.resume)); q.text_changed.connect(_search); _big.pinned.connect(_card); _big.state_picked.connect(_open_state); if GameState.pin != Vector2.INF: _card()
	else: _list()
	_first_view.call_deferred()
var _towns: Array = []
var _f_city: OptionButton
var _f_kind: OptionButton
var _f_own: CheckButton
func _town_list() -> Array: var a: Array = Place.index().keys(); a.sort_custom(func(x, y): return str(Place.index()[x].name) < str(Place.index()[y].name)); return a
## The list for the chosen town, kind of place and words in the search box.
func _filter() -> void:
	var city: String = _towns[maxi(_f_city.selected, 0)]; var K: Array = Kinds.LIST[maxi(_f_kind.selected, 0)][1]; var own := _f_own.button_pressed
	if city == "" and K.is_empty() and not own: if _find.strip_edges().length() >= 2: _search(_find); return
	if city == "" and K.is_empty() and not own: _list(); return
	_wipe(); _side_text("%s in %s" % [Kinds.LIST[maxi(_f_kind.selected, 0)][0] if not own or not K.is_empty() else "Special places", Place.index()[city].name if city != "" else "all towns"], 17, Style.MARI)
	var L := Kinds.find(K, city, own, "", 60 if city != "" else (7 if own else 3)); if L.is_empty(): _side_text("None in the list. Choose another town or kind.")
	for q in L.slice(0, 120): _found(q, city == "")
func _found(q: Array, town := true) -> void:
	var b := Style.button("%s%s\n%s%s" % ["★ " if q[4] else "", q[1] if q[1] != "" else Kinds.title(q[0]), Kinds.title(q[0]), "  ·  " + str(Place.index()[q[3]].name) if town else ""], 17, _go_found.bind(q)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true; b.custom_minimum_size.x = 296; b.icon = Signs.pic(Kinds.pic(q[0])); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 30); if q[4]: b.add_theme_color_override("font_color", Color("ffe27a"))
	b.set_meta("found", q); _side.add_child(b)
func _go_found(q: Array) -> void:
	var k := Geo.km(q[2].x, q[2].y); GameState.pin = q[2]; GameState.pin_name = q[1] if q[1] != "" else Kinds.title(q[0]); _big.pin = k; _big.pin_name = GameState.pin_name; _city = q[3]; _state = Place.index()[q[3]].state; _big.chosen = _state; _big.look_at_km(k, 1100.0); _card()
func _first_view() -> void:
	if not is_instance_valid(_big): return
	_big.me(true); return      # at your own place, streets readable. "All India" is one button away
	var d: String = Geo.region(_big.here())[1]
	if GameState.pin == Vector2.INF: _open_state(""); return
	if GameState.pin != Vector2.INF: _big.look_at_km(_big.pin if not _big.inside(_big.pin) else _big.here(), maxf(_big.z, 14.0) if not _big.inside(_big.pin) else 420.0)
	elif d.begins_with("Kann") or d.begins_with("Kany"): _big.district()
	else: _big.look_at_km(_big.here(), 60.0)
func _wipe() -> void: for c in _side.get_children(): _side.remove_child(c); c.queue_free()
func _side_text(t: String, n := 16, c := Style.DIM) -> void: var l := Style.label(t, n, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 296; _side.add_child(l)
func _search(t: String) -> void:
	_find = t; if t.strip_edges().length() < 2: _list(); return
	_wipe(); var got := Geo.search(t, 14); var near: Array = main.nav.find(t, 10); var ks := Kinds.of(t); var id0: String = World.P.id; var far: Array = Kinds.find(ks, "", false, "", 2).filter(func(q): return q[3] != id0).slice(0, 80) if not ks.is_empty() else (Kinds.find([], "", false, t, 3).filter(func(q): return q[3] != id0).slice(0, 14) if t.length() > 2 else []); if got.is_empty() and near.is_empty() and far.is_empty(): _side_text("Nothing found with that name.")
	if near.size() > 0: _side_text("Near you in " + str(World.P.head.name), 14)
	for q in near:
		var b := Style.button("%s\n%s  ·  %s" % [q[1], Life.TITLE.get(q[0], BigMap.SITES.get(q[0], OwnPlaces.TITLE.get(q[0], q[0].capitalize()))), Compass.dist(q[3])], 17, _near_pin.bind(q)); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true; b.custom_minimum_size.x = 296; b.icon = Signs.pic(Kinds.pic(q[0])); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 30); _side.add_child(b)
	if got.size() > 0 and not ks.is_empty() and far.size() > 0: got = got.slice(0, 3)      # a word like "mall" means the place, not villages of that name
	if got.size() > 0: _side_text("Towns with that name", 14)
	for q in got.slice(0, 14): var b := Style.button(q[0], 18, func(): _big.set_pin(q[2], q[0]); _big.look_at_km(q[2], maxf(_big.z, 60.0))); b.clip_text = true; b.custom_minimum_size.x = 296; _side.add_child(b); var l := Style.label("     " + q[1], 13, Style.DIM); _side.add_child(l)
	if far.size() > 0: _side_text("In other towns", 14)
	for q in far: _found(q)
func _near_pin(q: Array) -> void: var ll := World.P.latlon(q[2]); var k := Geo.km(ll.x, ll.y); _big.set_pin(k, q[1]); _big.look_at_km(k, maxf(_big.z, 900.0))
# --- one map of India: state, city, place ------------------------------------------------
var _right: VBoxContainer
var _peek: Peek
var _peek_t: Label
var _peek_s: Label
var _state := ""
var _city := ""
var _open_g := ""
func _peek_panel() -> VBoxContainer:
	var r := VBoxContainer.new(); r.custom_minimum_size.x = 400; r.add_theme_constant_override("separation", 6); r.visible = false; var h := HBoxContainer.new(); r.add_child(h); _peek_t = Style.label("", 23, Style.CREAM, true, 700); _peek_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _peek_t.clip_text = true; h.add_child(_peek_t); h.add_child(Style.button("×", 20, func(): _right.visible = false))
	_peek = Peek.new(); _peek.custom_minimum_size = Vector2(400, 330); _peek.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(_peek); _peek_s = Style.label("", 15, Style.DIM); _peek_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _peek_s.custom_minimum_size.x = 390; r.add_child(_peek_s)
	var g := Style.button("Go there", 22, func(): main.travel_pin(GameState.pin)); g.add_theme_stylebox_override("normal", Style.box(Color(Style.VERM, 0.85), 5, 16)); r.add_child(g); return r
var _peeked := Vector2.INF
func _peek_pin() -> void:
	var ll := GameState.pin; var id := Place.at_latlon(ll); if id == "" or not Peek.can(id): _right.visible = false; return
	_right.visible = true; if ll == _peeked: _peek_t.text = GameState.pin_name; if _peek._root: return
	_peeked = ll; var e: Dictionary = Place.index()[id]; _peek_t.text = GameState.pin_name; _peek_s.text = "%s · %s. Drag to turn, wheel to come closer. Streets and outlines are real, house designs are not." % [e.name, e.area]
	_peek.show_at(id, Vector3((ll.y - e.lon) * 111320.0 * cos(deg_to_rad(e.lat)), 0, (e.lat - ll.x) * 110574.0))
func _open_state(s: String) -> void:
	_state = s; _city = ""; _big.chosen = s; _find = ""; if s == "": _big.india()
	else: var q := Atlas.middle(s); _big.look_at_km(q[2], clampf(minf(_big.size.y / (q[1].y * 2.25), _big.size.x / (q[1].x * 2.25)), 0.75, 30.0))
	_list()
func _open_city(id: String) -> void:
	var e: Dictionary = Place.index()[id]; _state = e.state; _city = id; _big.chosen = _state; _open_g = "Sights"; var k := Geo.km(e.lat, e.lon); _big.look_at_km(k, minf(_big.size.x, _big.size.y) * 0.45 * Geo.scale(e.lat) / float(e.R)); GameState.pin = Vector2(e.lat, e.lon); GameState.pin_name = e.name; _big.pin = k; _big.pin_name = e.name; _list(); _peek_pin()
func _item(t: String, n: int, f: Callable, c := Style.CREAM) -> void: var b := Style.button(t, n, f); b.clip_text = true; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 296; b.add_theme_stylebox_override("normal", Style.box(Color(Style.CREAM, 0.05), 4, 7)); b.add_theme_color_override("font_color", c); _side.add_child(b)
func _list() -> void:
	_wipe()
	if _state == "":
		_side_text("Click a state, here or on the map.", 16, Style.CREAM); for s in Atlas.states(): var n := Atlas.built(s).size(); _item(s + ("    %d ready" % n if n > 0 else ""), 19 if n > 0 else 16, _open_state.bind(s), Style.MARI if n > 0 else Style.DIM)
		return
	if _city == "":
		_item("‹  All India", 16, _open_state.bind("")); _side.add_child(Style.label(_state, 28, Style.CREAM, true, 700)); var cap := Atlas.capital(_state)
		if cap.size() > 0: _side_text("Capital", 14); _item("★  " + cap[0], 22, (_open_city.bind(cap[1]) if cap[1] != "" else _town_pin.bind(cap[0], cap[2])), Style.MARI)
		var L := Atlas.built(_state).filter(func(id): return cap.is_empty() or id != cap[1]); if L.size() > 0: _side_text("Ready, street by street", 14)
		for id in L: _item(Place.index()[id].name, 18, _open_city.bind(id))
		var D := Atlas.districts(_state).keys(); D.sort(); _side_text("Districts", 14); for d in D: _item(d, 16, _district.bind(d), Style.DIM)
		return
	var e: Dictionary = Place.index()[_city]; _item("‹  " + _state, 16, _open_state.bind(_state)); _side.add_child(Style.label(e.name, 28, Style.CREAM, true, 700)); _side_text(e.area, 15)
	if not Peek.can(_city): _side_text("The list of this place comes when you go there.", 15); _act("Go there", main.travel.bind(_city)); return
	for g in Atlas.inside(_city):
		_item("%s  %s   (%d)" % ["▾" if g[0] == _open_g else "▸", g[0], g[1].size()], 18, func(): _open_g = "" if _open_g == g[0] else g[0]; _list(), Style.MARI)
		if g[0] == _open_g: for q in g[1].slice(0, 60): _item("     " + q[0], 16, _spot.bind(q[0], q[2]))
func _town_pin(n: String, k: Vector2) -> void: _big.set_pin(k, n); _big.look_at_km(k, 40.0)
func _district(d: String) -> void:
	var L := Atlas.built(_state).filter(func(id): var e: Dictionary = Place.index()[id]; return Geo.region(Geo.km(e.lat, e.lon))[1] == d); if L.size() > 0: _open_city(L[0]); return
	var t := Atlas.main_town(_state, d); _town_pin(t[0], t[1])
func _spot(n: String, p: Vector3) -> void:
	var ll := Atlas.latlon(_city, p); var k := Geo.km(ll.x, ll.y); GameState.pin = ll; GameState.pin_name = n; _big.pin = k; _big.pin_name = n; _big.look_at_km(k, 900.0); _peek_pin()
## What can be done with the pin.
func _card() -> void:
	_wipe(); if GameState.pin == Vector2.INF: _list(); return
	_side.add_child(Style.button("‹  Back to the list", 16, _list)); _peek_pin()
	var ll := GameState.pin; var k := Geo.km(ll.x, ll.y); var id := Place.at_latlon(ll); var rg := Geo.region(k); var here := id == World.P.id; var p: Vector3 = World.P.from_latlon(ll); _side.add_child(Style.label(GameState.pin_name, 25, Style.CREAM, true, 700)); _side_text(("%s, %s" % [rg[1], rg[0]] if rg[0] != "" else "At sea or outside India") + "\n%.4f° N  %.4f° E  ·  %.1f km away" % [ll.x, ll.y, Geo.dist(ll, World.P.latlon(main.player.global_position))])
	var pl: bool = main.player.vehicle is Aeroplane; if here:
		_act("Directions  ·  %s" % Compass.dist(main.nav._flat(main.nav.here(), p)), func(): main.nav.go(p, GameState.pin_name); main.resume()); _act("Take the mark away", func(): main.nav.stop(); _big.pin = Vector2.INF; _big._sync(); _list()); _act("Look from the air", menu_fly.bind(World.clamp_pos(p)))
	if id != "":
		_act("Go there", func(): main.travel_pin(ll)); if not here: _side_text("%s: %d real streets, %d buildings." % [Place.index()[id].name, int(Place.index()[id].get("facts", {}).get("streets", 0)), int(Place.index()[id].get("facts", {}).get("buildings", 0))])
		if pl and not here: _side_text("In your plane: climb above 250 m and press E to fly on to this pin.")
		return
	var near := ""; var bd := INF; for i in Place.index(): var e: Dictionary = Place.index()[i]; var d := Geo.dist(ll, Vector2(e.lat, e.lon)); if d < bd: bd = d; near = i
	var close := func(t: String): _act(t % [Place.index()[near].name, bd], main.travel.bind(near))
	if main.maker.busy: _side_text("\n" + ("Making this place now. You go there as soon as it is ready; you can also close the map and play on." if main.maker.at.distance_to(ll) < 0.0002 else "One place is being made already. This one can follow when it is ready."), 16, Style.CREAM); _progress(); close.call("Go to %s meanwhile (%d km from the pin)"); return
	if rg[0] == "": _side_text("\nOpen sea, or outside India: there are no streets to stand on."); close.call("Go to %s, the nearest place (%d km)"); return
	if Web.on() or not Maker.available():
		close.call("Go to %s, the nearest ready place (%d km)"); _side_text("\nThe browser version holds %d ready places. The Windows version can make any other place in India from the open map." % Place.index().size() if Web.on() else "\nThis exact spot has to be made from the real map first. That needs part 2 of the download: unzip it over the game folder, then every place in India works.", 16, Style.MARI); return
	_act("Go there", _build.bind(ll, k, rg[1])); _side_text("The game fetches the real streets and houses of this spot from the open map, builds them, and takes you there. It needs internet once and a few minutes; afterwards the place is saved.")
	_side_text("\nHow much around it:"); var h := HBoxContainer.new(); _side.add_child(h); for i in 3:
		var b := Style.button(["1.6 km", "2.4 km", "4 km"][i], 16, func(): _size = i; _card()); if i == _size: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 14))
		h.add_child(b)
	close.call("Or go to %s, already there (%d km)")
func _build(ll: Vector2, k: Vector2, area: String) -> void:
	var air := [false]; Geo.each(k - Vector2(6, 6), k + Vector2(6, 6), true, _air.bind(k, air)); var n: String = GameState.pin_name.get_slice(",", 0) if not GameState.pin_name.contains("°") else "Pin %.3f, %.3f" % [ll.x, ll.y]
	if main.maker.start(ll, n, area, [800, 1200, 2000][_size], air[0]): _card()
	else: main.hud.toast("World Maker", "It could not be started.")
func _air(i: int, k: Vector2, out: Array) -> bool:
	if Geo.hk[i] == 0 and Geo.hv[i].distance_to(k) < 4.0: out[0] = true
	return true
func _act(t: String, f: Callable) -> void: var b := Style.button(t, 20, f); b.add_theme_stylebox_override("normal", Style.box(Color(Style.VERM, 0.85), 5, 16)); b.custom_minimum_size.x = 296; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _side.add_child(b)
func _progress() -> void:
	var l := Style.label("Starting...", 17, Style.MARI); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 296; _side.add_child(l); var con := func(f: float, t: String): if is_instance_valid(l): l.text = "%d%%  %s" % [f * 100, t]
	main.maker.progress.connect(con); l.tree_exiting.connect(func(): main.maker.progress.disconnect(con)); _act("Stop building", main.maker.cancel)
func built(id: String, err: String) -> void:
	if err != "": main.hud.toast("World Maker", err)
	elif root.visible and page == "map": main.go_to = main.maker.at; main.travel(id); return      # still waiting at the map: straight there
	else: main.hud.toast("%s is ready" % Place.index()[id].name, "Open the map and press Go there."); Phone.msg("Maps", "%s is ready. Tap Maps, then Go there." % Place.index()[id].name)
	if root.visible and page == "map": _card()
func menu_fly(p: Vector3) -> void: main.resume(); main.fly.stop(); main.toggle_fly(p)
func _settings(v: VBoxContainer) -> void:
	_head(v, "Settings"); var tabs := HBoxContainer.new(); v.add_child(tabs)
	for t in ["Graphics", "World", "Life", "Input & audio", "Easier to play"]: var b := Style.button(t, 19, func(): tab = t; open("settings")); tabs.add_child(b); if t == tab: b.add_theme_stylebox_override("normal", Style.box(Color.TRANSPARENT, 0, 16, Style.MARI, 0)); b.add_theme_color_override("font_color", Style.MARI)
	_gap(v, 8)
	match tab:
		"Graphics":
			var ps: Array = Settings.PRESETS.keys(); _pick(v, "Quality preset", ps, ps.find(Settings.v.preset), func(i): Settings.use_preset(ps[i]), "Custom" if Settings.v.preset == "CUSTOM" else "")
			if not Web.on(): _toggle(v, "Automatic quality", "auto", "goes up or down by itself until it runs smoothly")
			var hs := [540, 720, 900, 1080, 1440, 2160]; _pick(v, "3D resolution", ["540p", "720p", "900p", "1080p", "1440p", "4K"], hs.find(Settings.v.target_height), func(i): Settings.put("target_height", hs[i]), "4K is drawn in full on any screen")
			_toggle(v, "Adaptive resolution", "adaptive", "lowers 3D resolution when under 30 FPS"); _pick(v, "Shadows", ["Off", "Low", "Medium", "High", "Ultra"], Settings.v.shadows, func(i): Settings.put("shadows", i)); _pick(v, "Texture detail", ["Low", "Medium", "High"], Settings.v.texture, func(i): Settings.put("texture", i)); _pick(v, "Anti-aliasing", ["Off", "2×", "4×"], Settings.v.msaa, func(i): Settings.put("msaa", i)); _toggle(v, "Glow", "glow"); _toggle(v, "Film look", "film", "contrast, colour and sharpness"); _toggle(v, "V-Sync", "vsync"); _pick(v, "Pictures in a second", ["As many as possible", "Steady 30", "At most 60"], Settings.v.steady, func(i): Settings.put("steady", i), "Steady 30 feels calmer on a weak laptop and keeps it cooler"); _toggle(v, "Show FPS", "show_fps"); _toggle(v, "Fullscreen", "fullscreen")
		"World": _slide(v, "View distance", "view_chunks", 1, 5, 1, "%d m", 100); _slide(v, "Detail distance", "detail_range", 40, 260, 10, "%d m"); _slide(v, "Pedestrians", "npcs", 0, 70, 1, "%d"); _slide(v, "Traffic", "traffic", 0, 28, 1, "%d"); _slide(v, "Field of view", "fov", 55, 95, 1, "%d°")
		"Easier to play": _pick(v, "Food, rest and hits", ["Easy", "Normal", "Real life"], Settings.v.life, func(i): Settings.put("life", i), "Easy: slowly hungry, hits hurt less. Real life: the other way round"); _pick(v, "Size of the spoken lines", ["Small", "Normal", "Large", "Very large"], Settings.v.text, func(i): Settings.put("text", i)); _toggle(v, "Calm camera", "calm", "no shaking, no speed blur"); _toggle(v, "Film camera", "shots", "talks, getting in and finished missions are shown like in a film"); _toggle(v, "Run without holding the key", "run_lock", "press once to run, stop to walk"); _slide(v, "Stick sensitivity (controller)", "pad_sens", 0.3, 2.5, 0.05, "%.2f"); _slide(v, "Voices", "vol_talk", 0, 1, 0.05, "%d%%", 100); _slide(v, "Street, traffic and nature", "vol_city", 0, 1, 0.05, "%d%%", 100); if not Touch.on: _btn(v, "Change the keys", open.bind("keys"), 20)
		"Life": _toggle(v, "Picture signs over the main places", "signs"); _toggle(v, "People ask for a star rating", "ratings"); _toggle(v, "Opening film when the game starts", "opening"); _toggle(v, "Camera comes down from the sky", "dive", "after start and travel; any key skips it"); _toggle(v, "Ride along in buses, trains and planes", "rides", "off: you arrive at once"); _toggle(v, "Shops close at night", "night_shut", "off: every door is open day and night"); _toggle(v, "Processions, road works, power cuts", "events"); _toggle(v, "Animals can attack", "attacks"); _toggle(v, "Offer help when I am stuck", "helper", "a small card, rarely; the helper key opens it at any time"); _toggle(v, "Local AI for typed talk", "local_ai", "used only if you run Ollama on this PC; without it people answer by themselves")
		_: _pick(v, "Weather", ["Changing", "Dry", "Rain"], Settings.v.weather, func(i): Settings.put("weather", i)); _slide(v, "Mouse sensitivity", "mouse_sens", 0.2, 3.0, 0.05, "%.2f"); _toggle(v, "Invert vertical look", "invert_y"); _toggle(v, "Local languages in the street", "local_talk"); _pick(v, "Your own voice", Voice.MINE.map(func(q): return q[0]), Voice.mine(), func(i): GameState.more["voice"] = i; Voice.me("This is how I sound."), "Heard when you type a sentence to somebody"); _toggle(v, "People speak aloud", "voices", "" if not Voice.voices().is_empty() else "no English voice is installed in Windows"); _slide(v, "Volume", "volume", 0, 1, 0.05, "%d%%", 100); _slide(v, "Menu music", "music", 0, 1, 0.05, "%d%%", 100)
	_gap(v, 10); _btn(v, "Back", _back, 20)
const ACTS := [["forward", "Go forward"], ["back", "Go back"], ["left", "Left"], ["right", "Right"], ["jump", "Jump, handbrake"], ["sprint", "Run"], ["crouch", "Crouch"], ["walk", "Walk slowly"], ["interact", "Talk, buy, enter"], ["vehicle", "Get in, get out"], ["kick", "Kick"], ["stance", "Fists up"], ["dodge_left", "Dodge left"], ["dodge_right", "Dodge right"], ["recenter", "Change the view"], ["phone", "Phone"], ["map", "Map"], ["horn", "Horn"], ["lights", "Lights"], ["left_sig", "Indicator left"], ["right_sig", "Indicator right"], ["hazard", "Hazard lights"], ["doors", "Vehicle menu"], ["radio", "Radio"], ["duty", "Passengers"], ["emote", "Dance, wave"], ["pet", "Your pet"], ["whistle", "Whistle"], ["events", "Races and sea"], ["travel", "Places"], ["fly", "Sky view"], ["weapon", "Weapon"], ["watch", "Look at the watch"], ["helper", "Ask the helper"]]
var _wait := ""
func _keys(v: VBoxContainer) -> void:
	_head(v, "Your keys", "Click one, then press the new key. If it is in use, the two change places."); var g := GridContainer.new(); g.columns = 6; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 2); _scrolled(v).add_child(g)
	for q in ACTS:
		var l := Style.label(q[1], 17, Style.CREAM); l.custom_minimum_size.x = 170; g.add_child(l); var b := Style.button("press a key" if _wait == q[0] else GameInput.key_name(GameInput.key_of(q[0])), 16, func(): _wait = q[0]; open("keys")); b.custom_minimum_size.x = 120; g.add_child(b); if _wait == q[0]: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 12))
	_gap(v, 10); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); h.add_child(Style.button("All keys as before", 20, func(): _wait = ""; GameInput.keys_back(); open("keys"))); h.add_child(Style.button("Back", 20, func(): _wait = ""; open("settings")))
func _new_key(e: InputEvent) -> bool:
	if page != "keys" or _wait == "" or not e is InputEventKey or not e.pressed or e.echo: return false
	if e.physical_keycode != KEY_ESCAPE: GameInput.rebind(_wait, e.physical_keycode); Sfx.play("click", -8)
	_wait = ""; open("keys"); return true
## Long lists stay inside the screen; the wheel moves them.
func _scrolled(v: Control) -> ScrollContainer: var c := ScrollContainer.new(); c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; c.follow_focus = true; v.add_child(c); return c
func _controls(v: VBoxContainer) -> void:
	_head(v, "Controls"); _pick(v, "Control mode", ["Keyboard", "Webcam", "Hybrid"], GameInput.mode(), func(i): GameInput.set_mode(i), "press F2 in game to switch"); _gap(v, 8); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 30); g.add_theme_constant_override("v_separation", 1); _scrolled(v).add_child(g)
	for q in [["W A S D", "Move, or steer when driving"], ["Raise right arm", "Raise right arm"], ["Mouse", "Look around"], ["Raise left arm", "Raise left arm"], ["Shift", "Sprint"], ["Punch forward", "Punch"], ["Alt", "Walk slowly"], ["Lean left or right", "Dodge"], ["Space", "Jump, handbrake, parachute"], ["Squat", "Crouch"], ["Ctrl or C", "Crouch, dive under water"], ["Jump", "Jump"], ["E", "Talk, buy, continue"], ["Both fists up", "Combat stance"], ["F", "Get in or out of vehicles and boats"], ["Hold right palm above head", "Interact"], ["Left click", "Punch, three in a row for a combo"], ["March on the spot", "Walk. Faster steps: run"], ["Shift in a race", "Boost. Slide or follow closely to refill"], ["Hands forward, like on a wheel", "Drive and steer"], ["L", "Whistle for your pet"], ["Both hands up, wide apart", "Brake, then reverse"], ["Q and R", "Dodge; in a race R: back on the road"], ["Hold left palm above head", "Auto-walk on or off"], ["X", "Combat stance; hold it to block"], ["Turn your head", "Turn the camera (webcam mode)"], ["K or right click", "Kick"], [GameInput.key_name(GameInput.key_of("helper")), "Ask the helper anything"], ["J", "Races, skydiving, surfing, boats"], ["1 to 9", "Choose what to say"], ["H", "Horn"], ["Hold an invisible wheel", "Steer a vehicle"], ["V", "View: near, far, through the eyes"], ["G", "Sky view, like a globe"], ["Esc", "Pause"], ["Z", "In a vehicle: passengers on or off"], ["M", "Map: click a spot and travel"], ["Y", "Radio in a vehicle"], ["T", "List of places"], ["Shift, C", "In a plane: more or less power"], ["B", "Dance, wave, greet"], ["Shift + Ctrl", "Your bag"], ["Right click held", "Aim a gun; left click fires"], ["U", "Vehicle menu: doors, boot, key, repairs"], ["I  ,  .  /", "Lights, indicators, hazard lights"], ["Tab or O", "Phone"], ["F3", "Look at your watch"], ["S and W", "In a plane: nose up, nose down"]]: g.add_child(Style.label(q[0], 17, Style.MARI, false, 700)); g.add_child(Style.label(q[1], 17))
	_gap(v, 12); var hb := HBoxContainer.new(); v.add_child(hb); _btn(hb, "Back", _back, 20); if from == "pause": _btn(hb, "Stop the lessons" if main.tutor.on else "Teach me step by step", _lessons, 20)
func _saves(v: VBoxContainer) -> void:
	_head(v, "Saved games", "The game saves by itself. Here you keep five more, for example before a hard decision."); var play: bool = from == "pause"; v.add_child(Style.label("Now:  " + Saves.about(GameState.PATH), 17, Style.CREAM)); _gap(v, 8)
	for i in range(1, Saves.N + 1):
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); var l := Style.label("%d   %s" % [i, Saves.about(Saves.slot(i))], 18); l.custom_minimum_size.x = 720; h.add_child(l)
		h.add_child(Style.button("Keep here", 18, _keep_in.bind(i, play)))
		if Saves.ok(Saves.slot(i)): h.add_child(Style.button("Play this", 18, func(): if Saves.take(i): main.continue_game()))
	_gap(v, 8); v.add_child(Style.label("If the file is ever broken, the game takes its own copy from a few minutes earlier.", 15, Style.DIM)); _gap(v, 12); _btn(v, "Back", _back, 20)
func _keep_in(i: int, play: bool) -> void:
	if play: main.save()
	if Saves.keep(i): main.hud.toast("Kept", "Place %d" % i)
	else: main.hud.toast("Nothing to keep", "Start a game first.")
	open("saves")
func _lessons() -> void:
	if main.tutor.on: main.tutor.stop()
	else: main.tutor.start()
	main.resume()
func _again(v: VBoxContainer) -> void:
	var M: Missions = main.missions; _head(v, "Play a mission again", "A fifth of the reward. Your own story waits where it is.")
	if GameState.more.has("again"): _btn(v, "Stop and go back to the story", func(): M.enough(); main.resume())
	var box := VBoxContainer.new(); _scrolled(v).add_child(box); var n := 0
	for i in M.data.missions.size(): if M.data.missions[i].id in GameState.done: n += 1; _btn(box, "%s   ₹%d" % [M.data.missions[i].title, int(M.data.missions[i].reward) / 5], func(): M.again(i); main.resume(), 20)
	if n == 0: box.add_child(Style.label("Finish a mission first.", 19, Style.DIM))
	_gap(v, 12); _btn(v, "Back", _back, 20)
const COUNTED := [["foot", "Kilometres on foot", 1000.0], ["wheels", "Kilometres driven", 1000.0], ["mission", "Missions", 1.0], ["shift", "Shifts worked", 1.0], ["talk", "Talks", 1.0], ["place", "Places seen", 1.0], ["photo", "Photos", 1.0], ["buy", "Things bought", 1.0], ["eat", "Meals", 1.0], ["vehicle", "Vehicles bought", 1.0], ["ride", "Journeys by bus and train", 1.0], ["race", "Races", 1.0], ["fish", "Fish caught", 1.0], ["friend", "Friends made", 1.0], ["kind", "People helped", 1.0], ["film", "Films seen", 1.0]]
func _numbers(v: VBoxContainer) -> void:
	var t := int(GameState.playtime); _head(v, "Numbers", "You are %d years old.  Day %d.  Played %d hours %02d minutes.  %d towns visited." % [int(Ageing.years()), GameState.day + 1, t / 3600, t / 60 % 60, GameState.visited.size()]); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 36); g.add_theme_constant_override("v_separation", 6); v.add_child(g)
	for q in COUNTED: var x: float = float(GameState.tally.get(q[0], 0)) / q[2]; g.add_child(Style.label(q[1], 19, Style.DIM)); g.add_child(Style.label("%.1f" % x if q[2] > 1.0 else str(int(x)), 21, Style.CREAM, false, 700))
	_gap(v, 10); _pick(v, "Growing older", Ageing.PACE.map(func(q): return q[0]), Ageing.pace(), func(i): GameState.more["ageing"] = i); _gap(v, 10); _btn(v, "Back", _back, 20)
func _webcam(v: VBoxContainer) -> void:
	_head(v, "Webcam setup", "Your camera is processed on this PC only. No picture is saved or sent anywhere."); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 32); v.add_child(h); var L := VBoxContainer.new(); h.add_child(L); var cfg := BodySync.push_config
	_pick(L, "Webcam", ["Off", "On"], int(Settings.v.cam_enabled), func(i): GameInput.use_camera(i == 1); open.call_deferred("webcam")); _pick(L, "Camera", ["1", "2", "3", "4"], Settings.v.cam_index, func(i): Settings.put("cam_index", i); BodySync.push_config()); _pick(L, "Control mode", ["Keyboard", "Webcam", "Hybrid"], GameInput.mode(), func(i): GameInput.set_mode(i)); _toggle(L, "Show preview", "cam_preview", "", cfg); _toggle(L, "Finger tracking", "cam_hands", "fists; slower", cfg); _toggle(L, "Turn away for stealth", "stealth_turn", "crouch-walk", cfg); _slide(L, "Gesture sensitivity", "cam_sensitivity", 0.5, 1.6, 0.05, "%.2f", 1, cfg); _slide(L, "Tracking confidence", "cam_confidence", 0.3, 0.9, 0.05, "%d%%", 100, cfg)
	var b := _btn(L, "Calibrate: stand straight, arms down", BodySync.calibrate, 19); b.add_theme_stylebox_override("normal", Style.box(Style.TEAL.darkened(0.35), 5, 16)); var R := VBoxContainer.new(); h.add_child(R); var pr := TextureRect.new(); pr.custom_minimum_size = Vector2(360, 270); pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; var fr := PanelContainer.new(); fr.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0.6), 6, 4)); fr.add_child(pr); R.add_child(fr)
	var st := Style.label("", 17, Style.CREAM, false, 600); st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; st.custom_minimum_size = Vector2(360, 50); R.add_child(st); var ge := Style.label("", 17, Style.MARI, false, 600); ge.custom_minimum_size.x = 360; ge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; R.add_child(ge); var con := func(t): if is_instance_valid(pr): pr.texture = t
	BodySync.preview.connect(con); pr.tree_exiting.connect(func(): BodySync.preview.disconnect(con)); _live.append(func(): st.text = BodySync.status + ("\n%d%% confidence, %d FPS, %s" % [BodySync.confidence * 100, BodySync.fps, "calibrated" if BodySync.calibrated else "not calibrated"] if BodySync.linked() else ""); var g: Array[String] = []; for k in BodySync.counts: g.append("%s ×%d" % [str(k).replace("_", " "), BodySync.counts[k]]); ge.text = "   ".join(g))
	_gap(v, 6); _btn(v, "Back", _back, 20)
func _credits(v: VBoxContainer) -> void:
	_head(v, "Credits"); for t in ["Tamil voices: made with Indic-TTS, Copyright (c) 2023 AI4Bharat, MIT licence.", "MAZINDI is an original game by MULTIMAX. Streets, building outlines, water and land use are real; shop and theatre names come from the map where it has them; people, goods, rooms and house designs are invented, and most building heights are estimates.", "Map data © OpenStreetMap contributors and Overture Maps Foundation (ODbL). Terrain: Mapzen terrain tiles, from SRTM and other public elevation data.", "Ground, wall, sky, rock and leaf photographs: Poly Haven (CC0).", "Made with Godot Engine (MIT licence) and Blender.", "People are built from the MakeHuman base mesh, released as CC0 by the MakeHuman community.", "Body tracking by Google MediaPipe (Apache 2.0) and OpenCV (Apache 2.0).", "Typefaces: the Anek family and Baloo Thambi 2 by Ek Type (SIL Open Font Licence).", "Landmarks, vehicles, music and sound effects were generated for this project."]: var l := Style.label(t, 19); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 820; v.add_child(l); _gap(v, 6)
	if main.state == main.MENU: _btn(v, "Watch the opening film", main.show_film, 20)
	_btn(v, "Back", _back, 20)
func _process(_dt: float) -> void:
	var off: bool = root.visible and page == "map" or is_instance_valid(main.opening) and main.opening.t >= 0.0; if get_viewport().disable_3d != off: get_viewport().disable_3d = off      # the city behind the map need not be drawn
	if root.visible: for c in _live: c.call()
func _input(e: InputEvent) -> void:
	if root.visible and _new_key(e): get_viewport().set_input_as_handled(); return
	if root.visible and page == "map" and e.is_action_pressed("map") and not get_viewport().gui_get_focus_owner() is LineEdit and from == "pause": main.resume(); get_viewport().set_input_as_handled(); return
	if root.visible and page == "map" and e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode == KEY_HOME or e.physical_keycode == KEY_C and not get_viewport().gui_get_focus_owner() is LineEdit): _big.me(); get_viewport().set_input_as_handled(); return
	if not root.visible or not e.is_action_pressed("pause"): return
	if e is InputEventKey and e.physical_keycode != KEY_ESCAPE and get_viewport().gui_get_focus_owner() is LineEdit: return
	if page == "pause" or page == "map" and from == "pause": main.resume()
	elif page != "main": _back()
	get_viewport().set_input_as_handled()
