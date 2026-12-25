class_name Store extends CanvasLayer
## The counter of a shop: what this shop sells, on the left, and you beside it, so clothes, shoes and glasses are seen before they are paid for.
var main: Node
var on := false
var _root := Control.new()
var _list := VBoxContainer.new()
var _head := Style.label("", 32, Style.MARI, true, 800)
var _sub := Style.label("", 16, Style.DIM)
var _cash := Style.label("", 20, Style.CREAM, false, 700)
var _types: Array = []
var _t := ""
var _kind := "Everyday"
var _try := ""                       # shown on you, not paid for
var _was := {}
var _spin := 0.0                      # how far you have turned yourself in front of the counter
var _view := 0

func _ready() -> void:
	layer = 6; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.hide(); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.97), 0, 26)); _root.add_child(p); p.anchor_bottom = 1; p.offset_right = 560; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 5); p.add_child(v)
	v.add_child(_head); _sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_sub); v.add_child(_cash); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; v.add_child(sc); _list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _list.add_theme_constant_override("separation", 6); sc.add_child(_list)
	var b := Style.button("Leave the counter", 20, close); v.add_child(b)
var _bought := 0
func open(types: Array, name_: String) -> void:
	_bought = 0; _types = types.duplicate(); _t = types[0]; _head.text = name_; on = true; _root.show(); main.busy(true); _was = {"outfit": GameState.outfit, "worn": GameState.worn.duplicate()}; _try = ""; if _t == "salon": Salon.start()
	fill()
	var P: Player = main.player; P.cam.side = -0.95; P.cam._want = 2.7 if _t != "salon" else 1.25; P.cam.yaw = P.heading; P.cam.pitch = -0.08; _view = P.cam.view; P.cam.view = 0; P.cam.snap(); _spin = 0.0; P.posing = P.vehicle == null
func close() -> void:
	if not on: return
	if _bought > 0: main.rate.after("food" if _t in ["tea", "drink", "tiffin", "rice", "curry", "sweet", "bakery"] else "shop", _head.text.get_slice(":", 0), "At the counter")
	if _t == "salon": Salon.back(main.player)
	_untry(); on = false; _soon.clear(); _root.hide(); main.player.posing = false; main.player.rig.rotation.y = main.player.heading; main.player.cam.view = _view; main.player.cam.yaw = main.player.heading + PI; main.player.cam.side = 0.42; main.player.cam._want = main.life._reach() if main.life.room else 3.4; main.busy(false)
func _untry() -> void:
	if _try == "": return
	GameState.outfit = _was.outfit; GameState.worn = _was.worn.duplicate(); _try = ""; Goods.dress(main.player)
func _process(dt: float) -> void:
	if not on: return
	if Input.is_action_just_pressed("pause"): close(); return
	if _soon.size() > 0: _wait -= dt; if _wait <= 0: _wait = 0.12; var L := _soon.duplicate(); _soon.clear(); for f in L: f.call()      # a slider moves faster than a body can be sewn
	var P: Player = main.player; if not P.posing: return
	var k := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)) + Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * float(absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.25); _spin += k * dt * 2.4; P.pose_turn = lerp_angle(P.pose_turn, _spin, 1.0 - exp(-12.0 * dt))
## Turning is for the player alone: hold A or D, or pull the picture round with the mouse or a finger.
func _unhandled_input(e: InputEvent) -> void:
	if not on: return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and e.position.x > 560 or e is InputEventScreenDrag and e.position.x > 560: _spin += e.relative.x * 0.010
var _soon: Array = []
var _wait := 0.0
func later(f: Callable) -> void:
	if _soon.size() > 0 and _soon[-1].get_method() == f.get_method(): _soon.pop_back()
	_soon.append(f)
func fill() -> void:
	for c in _list.get_children(): _list.remove_child(c); c.queue_free()
	_sub.text = Goods.HELLO.get(_t, GoodsNew.HELLO.get(_t, "")); _cash.text = main.trade.line() if main.trade.on else "₹%s in hand,  ₹%s in the bank" % [money(GameState.coins), money(GameState.bank.balance)]
	if _t == "salon": Salon.fill(self, _list); return
	if _types.any(func(t): return t in BUYS) and not "sell" in _types: _types = _types + ["sell"]
	if _types.size() > 1:
		var h := HFlowContainer.new(); _list.add_child(h); for t in _types: var b := Style.button("Mirror" if t == "salon" else Goods.LABEL.get(t, GoodsNew.LABEL.get(t, "Sell from your bag" if t == "sell" else t)), 17, func(): _t = t; _untry(); fill()); h.add_child(b); if t == _t: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 14))
	if _t == "sell": _selling(); return
	var L: Array = Goods.ids(_t)
	if _t == "clothes":      # a wall of clothes: one kind at a time
		var h := HFlowContainer.new(); _list.add_child(h); for t in Wardrobe.kinds(): var b := Style.button(t, 15, func(): _kind = t; _untry(); fill()); h.add_child(b); if t == _kind: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 10))
		L = L.filter(func(id): return Wardrobe.kind(int(id.substr(1))) == _kind)
	rows(_list, L, _touch); for c in _list.find_children("*", "Button", true, false): c.grab_focus(); break
## Fish shops, meat shops and markets also buy: your catch at its full price, other fresh things at half.
const BUYS := {"fishshop": ["f_"], "meat": ["m_"], "market": ["f_", "m_"]}
func sellable() -> Array:
	SeaLife.stow(); var o := []; for id in GameState.bag:
		var q := Goods.info(id); if q.get("slot", "") == "catch": o.append([id, int(q.p)]); continue
		if q.get("slot", "") in ["ingr", "cook"] and (id in Goods.ids("fishshop") or id in Goods.ids("meat") or id in Goods.ids("vegetables")): o.append([id, int(q.p) / 2])
	return o
func _selling() -> void:
	_sub.text = "Put it on the scale. A fair price, cash in the hand."; var L := sellable(); var sum := 0
	if L.is_empty(): var l := Style.label("There is nothing in your bag to sell here. Fish with a rod, a net or by hand; venison comes from the forest.", 17, Style.DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _list.add_child(l); return
	for q in L:
		var n := Goods.count(q[0]); sum += n * int(q[1]); var b := Style.button("%s  ×%d     sell one  ₹%s" % [Goods.info(q[0]).n, n, money(q[1])], 18, _sell.bind(q[0], q[1], 1)); b.custom_minimum_size = Vector2(0, 52); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.set_meta("id", q[0]); _list.add_child(b); if _list.get_child_count() == 2: b.grab_focus()
	var a := Style.button("Sell all  ₹%s" % money(sum), 20, _sell_all); a.add_theme_stylebox_override("normal", Style.box(Style.VERM, 6, 14)); a.set_meta("id", "all"); _list.add_child(a)
func _sell(id: String, p: int, n: int) -> void: n = mini(n, Goods.count(id)); if n > 0: Goods.take(id, n); GameState.coins += p * n; main.life.note(Goods.info(id).n + " sold", p * n); GameState.count("sold", n); Sfx.play("coin", -6); fill()
func _sell_all() -> void: for q in sellable(): _sell(q[0], q[1], Goods.count(q[0]))
static func money(n: int) -> String:      # 1,25,000: the Indian way of writing thousands and lakhs
	var s := str(absi(n)); if s.length() <= 3: return s
	var r := s.right(3); s = s.left(-3)
	while s.length() > 2: r = s.right(2) + "," + r; s = s.left(-2)
	return s + "," + r
## One line for each thing: a swatch, the name, the price or that you have it, and what can be done.
static func rows(v: Control, ids: Array, pick: Callable, small := false) -> void:
	for id in ids:
		var q := Goods.info(id); var own := Goods.owned(id) and Goods.one_time(id); var b := Style.button("", 18, pick.bind(id)); b.custom_minimum_size = Vector2(0, 58); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_stylebox_override("normal", Style.box(Color(Style.PLUM, 0.75), 6, 12)); v.add_child(b); b.set_meta("id", id)
		var sw := ColorRect.new(); sw.color = _swatch(q); sw.position = Vector2(12, 12); sw.size = Vector2(34, 34); sw.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(sw); if q.has("c2"): var s2 := ColorRect.new(); s2.color = q.c2 if q.m != "hero_stripe" and q.m != "hero_jacket" else Color(0.40, 0.55, 0.75); s2.position = Vector2(12, 32); s2.size = Vector2(34, 14); s2.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(s2)
		var l := Style.label(q.n, 19 if not small else 16, Style.CREAM, false, 600); l.position = Vector2(60, 6 if not small else 5); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l); var d := Style.label(q.get("d", "") if q.has("d") else ("Wearing it now" if Goods.worn(id) and Goods.one_time(id) else ("Yours" if own else "")), 14, Style.DIM); d.position = Vector2(60, 31); if small: d.add_theme_font_size_override("font_size", 12)
		b.add_child(d)
		var p := Style.label("Wear" if own and not Goods.worn(id) and q.slot != "home" else ("" if own else "₹" + money(Trade.price(id))), 19, Style.MARI, false, 700); p.anchor_left = 1; p.anchor_right = 1; p.offset_left = -140; p.offset_right = -14; p.offset_top = 15 if not small else 27; if small: p.add_theme_font_size_override("font_size", 17)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(p)
static func _swatch(q: Dictionary) -> Color:
	if q.get("slot", "") == "hair": var h: Color = q.c; return Color(0.115, 0.088, 0.075) * h if h != Color.WHITE else Color(0.05, 0.04, 0.04)
	if q.has("m"): return {"hero_stripe": Color(0.45, 0.10, 0.16), "hero_jacket": Color(0.36, 0.40, 0.34), "hero_suit": Color(0.30, 0.31, 0.34) * (q.c if q.c != Color.WHITE else Color.WHITE), "shoes01": Color(0.45, 0.22, 0.10), "shoes03": Color(0.05, 0.05, 0.05), "sandals": Color(0.35, 0.22, 0.14)}.get(q.m, q.get("c", Color.WHITE))
	return q.get("c", {"food": Color(0.85, 0.55, 0.20), "gift": Color(0.85, 0.30, 0.42), "cook": Color(0.35, 0.60, 0.25), "read": Color(0.30, 0.42, 0.62), "home": Color(0.10, 0.12, 0.16)}.get(q.get("slot", ""), Color(0.6, 0.6, 0.6)))
## First touch: try it on. Second touch: pay. Things that cannot be worn are bought at once.
func _touch(id: String) -> void:
	if Goods.info(id).slot != "food" or main.trade.on: _pick(id); return
	for c in _list.get_children(): _list.remove_child(c); c.queue_free()
	_sub.text = "Eat here or parcel?"; _list.add_child(Style.label(Goods.info(id).n, 26, Style.MARI, true, 800)); var p := money(Trade.price(id))
	for q in [["Eat here · ₹" + p, func(): _pick(id)], ["Parcel, into my bag · ₹" + p, func(): _pick(id, true)], ["Something else", fill]]: _list.add_child(Style.button(q[0], 20, q[1]))
	(_list.get_child(1) as Button).grab_focus()
func _pick(id: String, parcel := false) -> void:
	var q := Goods.info(id); var own := Goods.owned(id) and Goods.one_time(id); var L: Life = main.life
	if own:
		_untry()
		if q.slot != "home": main.hud.toast(q.n, Goods.use(id, main.player))
		_was = {"outfit": GameState.outfit, "worn": GameState.worn.duplicate()}; fill(); return
	if Goods.one_time(id) and q.slot != "home" and q.slot != "phone" or q.slot == "hair":
		if _try != id:
			_untry(); _try = id; if q.slot == "outfit": GameState.outfit = int(id.substr(1))
			else: GameState.worn[q.slot] = id
			Goods.dress(main.player); fill(); _sub.text = "This is how it looks. Press it again to buy for ₹%s. A and D turn you round." % money(Trade.price(id)); for b in _list.find_children("*", "Button", true, false): if b.get_meta("id", "") == id: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 6, 12)); b.grab_focus()
			return
	if main.trade.on: main.trade.add(id); fill(); return
	var trying := _try == id; _untry(); if not L.pay(Trade.price(id), q.n): fill(); return
	Goods.give(id); GameState.count("buy"); _bought += 1; main.trade.sold(id)
	if parcel: main.hud.toast("Parcel: " + q.n, "Packed. It is in your bag.")
	elif q.slot == "food" and (_t in ["bakery", "fuel", "grocery"] or Living.thirst() > 0.08 and GoodsNew.wets(id) >= 0.2 or GameState.hunger > 0.15 and q.get("eat", 0.0) > 0.0):
		var t0 := Living.thirst(); var h0 := GameState.hunger; Goods.use(id, main.player); var say := PackedStringArray(); if t0 - Living.thirst() > 0.005: say.append("Water %d%% → %d%%" % [roundi((1 - t0) * 100), roundi((1 - Living.thirst()) * 100)])
		if h0 - GameState.hunger > 0.005: say.append("Food %d%% → %d%%" % [roundi((1 - h0) * 100), roundi((1 - GameState.hunger) * 100)])
		main.hud.toast(q.n, "   ".join(say) if say.size() > 0 else "You were full already.")
	elif trying or q.slot == "phone": main.hud.toast(q.n, Goods.use(id, main.player))
	else: main.hud.toast("Bought: " + q.n, {"gift": "Give it to somebody while you talk.", "cook": "Cook it in your kitchen.", "read": "Read it from My things on your phone.", "home": "It will be standing in your hall."}.get(q.slot, "It is in My things on your phone."))
	_was = {"outfit": GameState.outfit, "worn": GameState.worn.duplicate()}; fill()
