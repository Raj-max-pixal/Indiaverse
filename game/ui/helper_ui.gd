class_name HelperUi extends CanvasLayer
## The window of the helper: type a question, read a short answer, touch a button. The game stands still while it is open.
## Also the small card at the left that offers help. Opens with the helper key at any time, also from the pause menu and the phone.
const LANGS := ["Auto", "English", "தமிழ்", "Tanglish"]
const AS := [-1, 0, 2, 1]                  # button -> 0 English, 1 Tamil with English letters, 2 Tamil
var on := false
var help: Helper
var notice: HelpNotice
var edit := LineEdit.new()
var _root := Control.new()
var _box := PanelContainer.new()
var _title := Style.label("Helper", 30, Style.MARI, true, 800)
var _asked := Style.label("", 17, Style.DIM)
var _say := Style.label("", 21, Style.CREAM, false, 500)
var _scroll := ScrollContainer.new()
var _do := HFlowContainer.new()
var _lang: Button
var _go: Button
var _foot := Style.label("", 15, Style.DIM)
var _old: Array[String] = []
var _at := 0
var _was := {}                              # what to give back when the window closes
var _lg := 0
var card := PanelContainer.new()
var _c1 := Style.label("", 18, Style.CREAM, false, 600)
var _c2 := Style.label("", 17, Style.MARI, false, 700)
var _card_t := 0.0
var _card_id := ""

func _init(h: Helper) -> void: help = h
func _ready() -> void:
	layer = 8; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide()
	var dim := ColorRect.new(); dim.color = Color(Style.INK, 0.55); _root.add_child(dim); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close())
	_box.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.97), 12, 26, Color(Style.MARI, 0.55), 2)); var mid := CenterContainer.new(); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(mid); mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mid.add_child(_box); _box.custom_minimum_size.x = 820
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); _box.add_child(v)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); _title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(_title)
	_lang = _button("", 17, func(): Settings.put("helper_lang", (int(Settings.v.helper_lang) + 1) % 4); _words(); show_answer(again(), false)); h.add_child(_lang); var x := _button("X", 17, close); h.add_child(x)
	_asked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_asked)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _scroll.follow_focus = true; v.add_child(_scroll); _say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _say.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _scroll.add_child(_say)
	_do.add_theme_constant_override("h_separation", 8); _do.add_theme_constant_override("v_separation", 8); v.add_child(_do)
	var l := HBoxContainer.new(); l.add_theme_constant_override("separation", 8); v.add_child(l); edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL; edit.max_length = 160; edit.custom_minimum_size.y = 48; l.add_child(edit); edit.caret_blink = true
	edit.add_theme_font_override("font", Style.font(false, 600)); edit.add_theme_font_size_override("font_size", 21); edit.add_theme_color_override("font_color", Style.CREAM); edit.add_theme_color_override("font_placeholder_color", Color(Style.CREAM, 0.45)); edit.add_theme_color_override("caret_color", Style.MARI); edit.add_theme_stylebox_override("normal", Style.box(Color(1, 1, 1, 0.08), 8, 14, Color(1, 1, 1, 0.25), 1)); edit.add_theme_stylebox_override("focus", Style.box(Color(1, 1, 1, 0.10), 8, 14, Style.MARI, 2)); edit.text_submitted.connect(send)
	_go = _button("Ask", 20, func(): send(edit.text)); l.add_child(_go); v.add_child(_foot)
	_card()
	notice = HelpNotice.new(); notice.ui = self; add_child(notice)
func _button(t: String, size: int, f: Callable) -> Button:
	var b := Style.button(t, size, f); b.add_theme_stylebox_override("normal", Style.box(Color(1, 1, 1, 0.09), 8, 14)); b.add_theme_stylebox_override("hover", Style.box(Style.MARI, 8, 14)); b.add_theme_stylebox_override("pressed", Style.box(Style.VERM, 8, 14)); b.add_theme_stylebox_override("focus", Style.box(Color.TRANSPARENT, 8, 14, Style.MARI, 2)); b.custom_minimum_size.y = 40; return b
func lang() -> int: return AS[clampi(int(Settings.v.helper_lang), 0, 3)]
func _words() -> void:
	if lang() >= 0: _lg = lang()
	_lang.text = LANGS[clampi(int(Settings.v.helper_lang), 0, 3)]; _title.text = help.text("title", _lg); edit.placeholder_text = help.text("ask", _lg); _go.text = help.text("b_ask", _lg); _foot.text = {0: "ENTER asks      ESC closes      UP brings back your last question", 1: "ENTER kelvi      ESC mooda      UP pona kelvi", 2: "ENTER கேட்க      ESC மூட      UP முந்தைய கேள்வி"}[_lg]; _foot.visible = not Touch.on

## Opens over everything. With a topic it starts with that answer.
func open(topic := "") -> void:
	var m := help.main; if on or m.state == m.LOADING or m.photo.on or m.dive.t >= 0 or is_instance_valid(m.opening) and m.opening.t >= 0: return
	_was = {"mouse": Input.mouse_mode, "enabled": GameInput.enabled, "paused": get_tree().paused}
	if m.state == m.PLAY:
		if m.phone.on: m.phone.close(); _was.enabled = true
		if m.store.on: m.store.close(); _was.enabled = true
		if m.board.on: m.board.close(); _was.enabled = true
		if m.bag.on: m.bag.close(); _was.enabled = true
		if m.typing.on: m.typing.close(); _was.enabled = true
		_was.mouse = Input.mouse_mode
	on = true; card.hide(); _card_t = 0; m._handed = Engine.get_process_frames(); GameInput.enabled = false; get_tree().paused = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("click", -10, 1.2)
	_words(); _root.show(); _at = _old.size(); edit.text = ""
	if topic != "": show_answer(help.act("ask:" + topic, _lg), false)
	else: _asked.hide(); _put(help.text("hello", _lg), help._questions([], _lg).map(func(q): return q))
	edit.grab_focus.call_deferred(); GameState.more["helper"] = 2
func close() -> void:
	if not on: return
	on = false; _root.hide(); edit.release_focus(); var m := help.main; m._handed = Engine.get_process_frames()
	if m.state == m.PLAY: get_tree().paused = _was.paused; GameInput.enabled = _was.enabled; if not Touch.on: Input.mouse_mode = _was.mouse
func leave_to(f: Callable) -> void: close(); f.call()

func send(t: String) -> void:
	t = t.strip_edges(); if t == "": return
	_old.erase(t); _old.append(t); _at = _old.size(); edit.text = ""; var r := help.ask(t, lang()); if lang() < 0: _lg = r.lang; _words()
	show_answer(r); edit.grab_focus()
func again() -> Dictionary: return help.ask(help.last.q, lang()) if help.last.get("q", "") != "" else help.topic("whoareyou", _lg)
func show_answer(r: Dictionary, asked := true) -> void:
	if r.is_empty(): return
	_asked.visible = asked and r.get("q", "") != ""; _asked.text = "» " + String(r.get("q", "")); _put(r.text, r.do); Sfx.play("objective" if r.get("marked", false) else "click", -12)
func _put(t: String, L: Array) -> void:
	_say.text = t; for c in _do.get_children(): _do.remove_child(c); c.queue_free()
	for q in L: _do.add_child(_button(q[0], 18, _press.bind(q[1])))
	_do.visible = L.size() > 0; _fit()
func _press(d: String) -> void: var r := help.act(d, _lg); if not r.is_empty(): help.last = {}; show_answer(r, false)
## As high as the words need, at most 45 percent of the screen, then it scrolls.
func _fit() -> void:
	var f: Font = _say.get_theme_font("font"); var one := f.get_height(21); var n := ceili(f.get_multiline_string_size(_say.text, HORIZONTAL_ALIGNMENT_LEFT, 746, 21).y / one - 0.1); var h := n * (one + 4) + 4; _scroll.custom_minimum_size.y = minf(h, _root.size.y * 0.45 if _root.size.y > 0 else 290.0); _scroll.scroll_vertical = 0

func _input(e: InputEvent) -> void:
	if help.main == null: return
	if on:
		if e is InputEventKey and e.pressed:
			if e.is_action_pressed("pause") and e.physical_keycode != KEY_P or e.keycode == KEY_ESCAPE: close(); get_viewport().set_input_as_handled()
			elif e.is_action_pressed("helper") and (e.physical_keycode != KEY_QUOTELEFT or edit.text == ""): close(); get_viewport().set_input_as_handled()
			elif e.keycode in [KEY_UP, KEY_DOWN] and edit.has_focus() and _old.size() > 0: _at = clampi(_at + (-1 if e.keycode == KEY_UP else 1), 0, _old.size()); edit.text = _old[_at] if _at < _old.size() else ""; edit.caret_column = edit.text.length(); get_viewport().set_input_as_handled()
		elif e is InputEventJoypadButton and e.pressed and (e.is_action_pressed("pause") or e.button_index == JOY_BUTTON_B): close(); get_viewport().set_input_as_handled()
		return
	if not e.is_action_pressed("helper") or e.is_echo() or help.main.menu.page == "keys" and help.main.menu._wait != "": return      # there it is just a key to choose
	var f := get_viewport().gui_get_focus_owner(); if f is LineEdit and e is InputEventKey and e.physical_keycode == KEY_QUOTELEFT: return
	open(_card_id if card.visible else ""); get_viewport().set_input_as_handled()

# --- the card at the left ----------------------------------------------------------
func _card() -> void:
	add_child(card); card.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.86), 8, 14, Color(Style.TEAL, 0.9), 2)); card.position = Vector2(24, 262); card.hide(); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); card.add_child(v); _c1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _c1.custom_minimum_size.x = 300; v.add_child(_c1); v.add_child(_c2)
	for c in [v, _c1, _c2]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: open(_card_id))
func offer(words: String, topic: String, secs := 11.0) -> void:
	_words(); _c1.text = help.text(words, _lg); _c2.text = help.text("o_key", _lg); _card_id = topic; _card_t = secs; card.modulate.a = 0; card.show(); card.reset_size(); Sfx.play("objective", -16, 1.3)
func _process(dt: float) -> void:
	if on: _scroll.custom_minimum_size.y = minf(_say.get_minimum_size().y + 2, _root.size.y * 0.45)      # the estimate of _fit, now exact
	if not card.visible: return
	if help.main.state != help.main.PLAY: card.hide(); return
	_card_t -= dt; card.modulate.a = clampf(minf(11.0 - _card_t, _card_t) * 3, 0, 1) if _card_t < 11 else 1.0; if _card_t <= 0: card.hide()
