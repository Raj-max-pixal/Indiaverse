class_name Board extends CanvasLayer
## A page of cards for anything that has to be compared before one chooses: houses, hotel rooms, vehicles, films, courses, jobs.
## A card: {n: name, d: details, p: what it costs, c: colour, f: what happens, off: why not now, head: only a heading}
var main: Node
var on := false
var again := Callable()              # fills the page again after something changed
var _root := Control.new()
var _head := Style.label("", 30, Style.MARI, true, 800)
var _sub := Style.label("", 16, Style.DIM)
var _cash := Style.label("", 17, Style.CREAM, false, 700)
var _list := VBoxContainer.new()
var _tabs := HFlowContainer.new()
var cards: Array = []
var _sc := ScrollContainer.new()

func _ready() -> void:
	layer = 6; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide(); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.97), 0, 26)); _root.add_child(p); p.anchor_bottom = 1; p.offset_right = 640
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v); v.add_child(_head); _sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_sub); v.add_child(_cash); v.add_child(_tabs)
	_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; _sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _sc.follow_focus = true; v.add_child(_sc); _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _list.add_theme_constant_override("separation", 7); _sc.add_child(_list); v.add_child(Style.button("Close", 20, close))
func open(title: String, sub: String, rows: Array, tabs := []) -> void:
	main.life.close(); if not on: on = true; _root.show(); main.busy(true)
	cards = rows; _head.text = title; _sub.text = sub; _cash.text = "₹%s in hand,  ₹%s in the bank" % [Store.money(GameState.coins), Store.money(GameState.bank.balance)]
	for c in _list.get_children() + _tabs.get_children(): c.get_parent().remove_child(c); c.queue_free()
	for t in tabs: var b := Style.button(t[0], 17, t[1]); _tabs.add_child(b); if t.size() > 2 and t[2]: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 14))
	var first: Button = null
	for q in rows: var b := _card(q); if first == null and b is Button and not b.disabled: first = b
	_sc.scroll_vertical = 0; if first: first.grab_focus()
func _card(q: Dictionary) -> Control:
	if q.get("head", false): var l := Style.label(q.n, 20, Style.MARI, false, 700); _list.add_child(l); return l
	var lines: int = str(q.get("d", "")).count("\n") + 1 + (1 if q.has("off") else 0); var b := Style.button("", 18, func(): if q.has("f"): q.f.call()); b.custom_minimum_size = Vector2(0, 40 + 20 * lines); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.disabled = q.has("off") or not q.has("f")
	b.add_theme_stylebox_override("normal", Style.box(Color(Style.PLUM, 0.75), 6, 12)); b.add_theme_stylebox_override("disabled", Style.box(Color(Style.PLUM, 0.35), 6, 12)); _list.add_child(b)
	var at := 30.0; if q.has("pic"): b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 92); var pc := Broker.Pic.new(); pc.f = q.pic; pc.state = q.get("state", ""); pc.position = Vector2(26, 9); pc.size = Vector2(112, 74); pc.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(pc); at = 152.0
	var sw := ColorRect.new(); sw.color = q.get("c", Style.TEAL); sw.position = Vector2(10, 10); sw.size = Vector2(8, 20 + 20 * lines); sw.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(sw)
	var n := Style.label(q.n, 19, Style.CREAM, false, 700); n.position = Vector2(at, 5); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(n)
	var d := Style.label(str(q.get("d", "")) + ("\n" + q.off if q.has("off") else ""), 14, Style.DIM); d.position = Vector2(at, 31); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(d)
	var p := Style.label(str(q.get("p", "")), 18, Style.MARI, false, 700); p.anchor_left = 1; p.anchor_right = 1; p.offset_left = -190; p.offset_right = -14; p.offset_top = 6; p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(p); return b
func close() -> void:
	if not on: return
	on = false; _root.hide(); main.busy(false)
func _process(_dt: float) -> void: if on and Input.is_action_just_pressed("pause"): close()
## For the tests and for the keyboard: touches the first card whose name holds this text.
func press(t: String) -> bool:
	for q in cards: if t.to_lower() in str(q.n).to_lower() and q.has("f") and not q.has("off"): q.f.call(); return true
	return false
