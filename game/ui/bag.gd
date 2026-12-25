class_name BagUi extends CanvasLayer
## Your bag: Shift+Ctrl. Six pockets; the wheel or 1-6 changes the pocket, the mouse or A/D picks a thing, a click or E uses it, Q drops it.
const POCKETS := [["Guns", ["weapon", "ammo"], "0  draws or puts away"], ["Food", ["food", "cook", "catch"], "eaten at once; your catch: grill it, cook it or sell it"], ["Protection", ["armour", "hands", "paper"], "vests, wraps, papers"], ["Dress", ["shoes", "cap", "eyes", "wrist", "back", "neck", "ears", "swim", "outfit"], "wear or take off"], ["Biscuits", ["snack"], "biscuits, sweets, drinks"], ["Tools and gifts", ["tool", "gift", "read", "farm", "home", "phone"], "everything else"]]
var main: Node
var on := false
var slot := 0
var pick := 0
var _root := Control.new()
var _items: Array = []
var _rects: Array = []
func _ready() -> void:
	layer = 6; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide(); _root.draw.connect(_draw); _root.gui_input.connect(_mouse)
static func pocket(id: String) -> int:
	var q := Goods.info(id); var s: String = q.get("slot", ""); if s == "food" and q.get("snack", 0) == 1: return 4
	for i in POCKETS.size(): if s in POCKETS[i][1]: return i
	return 5
func content(i: int) -> Array:
	SeaLife.stow()
	var o := []; for id in GameState.bag: if Goods.count(id) > 0 and pocket(id) == i: o.append(id)
	if i == 3: for w in GameState.wardrobe: o.append("dress:%d" % int(w))
	return o
func open() -> void:
	if on or main.player.vehicle and absf(main.player.vehicle.speed) > 4: return
	on = true; _root.show(); pick = 0; main.busy(true); Sfx.play("swing", -12, 0.7); fill()
func close() -> void:
	if not on: return
	on = false; _root.hide(); if main.state == main.PLAY: main.busy(false)
func fill() -> void: _items = content(slot); pick = clampi(pick, 0, maxi(0, _items.size() - 1)); _root.queue_redraw()
func turn(d: int) -> void: slot = posmod(slot + d, 6); pick = 0; Sfx.play("click", -16); fill()
func _input(e: InputEvent) -> void:
	if main == null or main.state != main.PLAY: return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_CTRL, KEY_SHIFT] and (e.keycode == KEY_CTRL and Input.is_physical_key_pressed(KEY_SHIFT) or e.keycode == KEY_SHIFT and Input.is_physical_key_pressed(KEY_CTRL)) and not main.store.on and not main.phone.on and not main.typing.on and not main.helper.ui.on: toggle(); return
		if not on: return
		match e.keycode:
			KEY_ESCAPE: close(); get_viewport().set_input_as_handled()
			KEY_A, KEY_LEFT: pick = maxi(0, pick - 1); _root.queue_redraw()
			KEY_D, KEY_RIGHT: pick = mini(maxi(0, _items.size() - 1), pick + 1); _root.queue_redraw()
			KEY_E, KEY_ENTER: use()
			KEY_Q: drop()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6: slot = e.keycode - KEY_1; pick = 0; fill()
	elif on and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: turn(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
func toggle() -> void:
	if on:
		close()
	else: open()
func _mouse(e: InputEvent) -> void:
	if e is InputEventMouse: for i in _rects.size(): if _rects[i][0].has_point(e.position):
		if _rects[i][1] == "slot" and e is InputEventMouseButton and e.pressed: slot = _rects[i][2]; pick = 0; fill()
		elif _rects[i][1] == "item": if pick != _rects[i][2]: pick = _rects[i][2]; _root.queue_redraw()
		if _rects[i][1] == "item" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: use()
		return
func use() -> void:
	if _items.is_empty(): return
	var id: String = _items[pick]; if id.begins_with("dress:"): main.life.wear(int(id.substr(6))); GameState.toast.emit(Goods.OUTFITS[int(id.substr(6))][0], "Changed."); fill(); return
	var q := Goods.info(id); if q.slot == "food": var held: String = "glass" if q.get("k", "") == "drink" or id in ["juice", "milk", "coconut"] else "food"; close(); var r := Goods.use(id, main.player); main.play.bite(held, q.n, r); return
	if q.slot == "catch": close(); main.sealife.grill(id); return
	var r := Goods.use(id, main.player); if r != "": GameState.toast.emit(q.n, r)
	if q.slot in ["weapon", "tool"]: close()
	else: fill()
func drop() -> void:
	if _items.is_empty() or _items[pick].begins_with("dress:"): return
	var id: String = _items[pick]; if Goods.worn(id): GameState.toast.emit("You are wearing it", "Take it off first."); return
	if main.arms.id == id: main.arms.take("")
	Goods.take(id); Sfx.play("jump", -10); fill()
func _draw() -> void:
	_rects.clear(); var S := _root.size; var F := Style.font(false, 700); var T := Style.font(true, 800); var w := minf(1080.0, S.x - 60); var h := 330.0; var o := Vector2((S.x - w) / 2, S.y - h - 40); var r := Rect2(o, Vector2(w, h)); _root.draw_style_box(Style.box(Color(Style.INK, 0.94), 8, 0), r)
	_root.draw_string(T, o + Vector2(24, 40), "Bag", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.MARI); _root.draw_string(F, o + Vector2(96, 38), "wheel: pocket    A D: thing    E or click: use    Q: drop    Shift+Ctrl: close", HORIZONTAL_ALIGNMENT_LEFT, w - 260, 15, Style.DIM); _root.draw_string(F, o + Vector2(w - 170, 38), "₹%s" % Store.money(GameState.coins), HORIZONTAL_ALIGNMENT_RIGHT, 146, 20, Style.CREAM)
	var sw := (w - 48.0) / 6; for i in 6:
		var q := Rect2(o + Vector2(24 + i * sw, 56), Vector2(sw - 8, 74)); _root.draw_style_box(Style.box(Style.VERM if i == slot else Color(Style.PLUM, 0.8), 6, 0), q); _rects.append([q, "slot", i]); _icon(q.position + Vector2(26, 37), i); _root.draw_string(F, q.position + Vector2(50, 34), POCKETS[i][0], HORIZONTAL_ALIGNMENT_LEFT, q.size.x - 52, 15, Style.CREAM); var n := 0; for id in content(i): n += 1 if id.begins_with("dress:") else Goods.count(id)
		_root.draw_string(F, q.position + Vector2(50, 56), "%d inside" % n if n > 0 else "empty", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Style.CREAM, 0.65))
	if _items.is_empty(): _root.draw_string(F, o + Vector2(24, 190), "Nothing in this pocket. Shops sell %s." % ["sticks, and guns with a licence", "every kind of food", "vests and wraps", "clothes, shoes, watches and caps", "biscuits and drinks", "tools, gifts and books"][slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.DIM); return
	var per := 8; var from := maxi(0, pick - per + 1); var iw := (w - 48.0) / per; for k in mini(per, _items.size() - from):
		var i := from + k; var id: String = _items[i]; var dr := id.begins_with("dress:"); var q := Goods.info(id) if not dr else {"n": Goods.OUTFITS[int(id.substr(6))][0]}; var b := Rect2(o + Vector2(24 + k * iw, 144), Vector2(iw - 8, 116)); _root.draw_style_box(Style.box(Color(Style.PLUM, 0.95 if i == pick else 0.5), 6, 0), b); if i == pick: _root.draw_rect(b, Style.MARI, false, 2.0)
		_rects.append([b, "item", i]); var sc: Color = Store._swatch(q) if not dr else Color(0.55, 0.35, 0.60); if q.get("slot", "") == "weapon": sc = Color(0.25, 0.25, 0.28)
		_root.draw_circle(b.position + Vector2(b.size.x / 2, 38), 20, sc); _icon(b.position + Vector2(b.size.x / 2, 38), slot); _root.draw_multiline_string(F, b.position + Vector2(5, 80), q.n, HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 10, 13, 2, Style.CREAM)
		if not dr and Goods.count(id) > 1: _root.draw_string(F, b.position + Vector2(b.size.x - 34, 18), "×%d" % Goods.count(id), HORIZONTAL_ALIGNMENT_RIGHT, 30, 14, Style.MARI)
		if not dr and (Goods.worn(id) or main.arms.id == id) or dr and int(id.substr(6)) == GameState.outfit: _root.draw_circle(b.position + Vector2(12, 12), 5, Style.TEAL.lightened(0.3))
	var id: String = _items[pick]; var q := Goods.info(id) if not id.begins_with("dress:") else {"n": Goods.OUTFITS[int(id.substr(6))][0], "d": "Clothes you own"}; _root.draw_string(F, o + Vector2(24, 292), q.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Style.MARI); _root.draw_string(F, o + Vector2(24, 314), str(q.get("d", POCKETS[slot][2])), HORIZONTAL_ALIGNMENT_LEFT, w - 48, 15, Style.DIM)
func _icon(c: Vector2, i: int) -> void:
	var k := Style.CREAM; match i:
		0: _root.draw_rect(Rect2(c + Vector2(-12, -8), Vector2(24, 7)), k); _root.draw_rect(Rect2(c + Vector2(4, -2), Vector2(7, 13)), k)
		1: _root.draw_arc(c, 11, 0, TAU, 24, k, 3.0); _root.draw_circle(c, 5, k)
		2: _root.draw_colored_polygon([c + Vector2(-10, -10), c + Vector2(0, -13), c + Vector2(10, -10), c + Vector2(8, 5), c + Vector2(0, 13), c + Vector2(-8, 5)], k)
		3: _root.draw_colored_polygon([c + Vector2(-13, -8), c + Vector2(-5, -11), c + Vector2(5, -11), c + Vector2(13, -8), c + Vector2(10, 0), c + Vector2(7, -2), c + Vector2(7, 12), c + Vector2(-7, 12), c + Vector2(-7, -2), c + Vector2(-10, 0)], k)
		4: _root.draw_circle(c, 11, k); for a in 5: _root.draw_circle(c + Vector2(cos(a * 1.26), sin(a * 1.26)) * 6, 1.8, Style.INK)
		5: _root.draw_line(c + Vector2(-9, 9), c + Vector2(6, -6), k, 5.0); _root.draw_arc(c + Vector2(7, -7), 6, 0.6, 5.2, 12, k, 4.0)
