class_name Phone extends CanvasLayer
## The mobile phone: a home screen of apps that all do something in the game. The street goes on while it is open.
const W := 330.0
const H := 660.0
const APPS := [["map", "Maps", Color(0.16, 0.55, 0.30)], ["shop", "Shop", Color(0.89, 0.26, 0.18)], ["food", "Food", Color(0.92, 0.45, 0.10)], ["cab", "Cab", Color(0.95, 0.72, 0.12)], ["bank", "Bank", Color(0.10, 0.35, 0.62)], ["mail", "Messages", Color(0.20, 0.62, 0.85)], ["call", "Phone", Color(0.18, 0.66, 0.32)], ["cam", "Camera", Color(0.28, 0.28, 0.32)], ["pics", "Photos", Color(0.72, 0.30, 0.62)],
	["music", "Music", Color(0.85, 0.18, 0.42)], ["sky", "Weather", Color(0.28, 0.52, 0.86)], ["things", "My things", Color(0.55, 0.36, 0.20)], ["jobs", "Jobs", Color(0.36, 0.30, 0.68)], ["tasks", "Tasks", Color(0.85, 0.55, 0.08)], ["biz", "Business", Color(0.10, 0.42, 0.30)], ["garage", "Garage", Color(0.32, 0.34, 0.40)], ["home", "Homes", Color(0.12, 0.56, 0.54)], ["trip", "Travel", Color(0.20, 0.42, 0.72)], ["race", "Events", Color(0.14, 0.14, 0.17)], ["snake", "Snake", Color(0.40, 0.62, 0.14)], ["set", "Settings", Color(0.45, 0.46, 0.50)], ["folk", "People", Color(0.70, 0.28, 0.46)], ["kin", "Family", Color(0.78, 0.22, 0.36)], ["wall", "Wall", Color(0.90, 0.36, 0.30)], ["news", "News", Color(0.62, 0.10, 0.12)], ["feed", "Paaru", Color(0.52, 0.16, 0.62)], ["times", "Timetable", Color(0.08, 0.38, 0.50)], ["seen", "Collection", Color(0.58, 0.44, 0.10)], ["me", "Me", Color(0.16, 0.50, 0.60)], ["inai", "Inai", Color(0.80, 0.16, 0.36)], ["help", "Help", Color(0.80, 0.55, 0.05)]]
const PHOTOS := "user://photos/"
var main: Node
var on := false
var app := ""
var shooting := false                # the camera app is open: the whole screen is the viewfinder
var selfie := true
var song := -1                        # 0 and more: music plays
var tune := ""                        # which one: a name of the game or the full path of an own file
var tunes := Tunes.new()
var _next: Array = []
var _root := Control.new()
var _body := Panel.new()
var _page := VBoxContainer.new()
var _bar := Style.label("", 14, Style.CREAM, false, 700)
var _slide := 0.0
var _player := AudioStreamPlayer.new()
var _find := Control.new()
var _flash := ColorRect.new()
var _busy := false

static func msg(from: String, text: String) -> void: GameState.mail.push_front([from, text, GameState.day, GameState.hour]); while GameState.mail.size() > 30: GameState.mail.pop_back()
func _ready() -> void:
	layer = 6; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_root); _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_player); _player.volume_db = -8; add_child(tunes); _player.finished.connect(_song_over)
	var s := Style.box(Color(0.03, 0.03, 0.04), 34, 0, Color(0.30, 0.30, 0.33), 3); _body.add_theme_stylebox_override("panel", s); _root.add_child(_body); _body.anchor_left = 1; _body.anchor_right = 1; _body.anchor_top = 1; _body.anchor_bottom = 1; _body.offset_left = -W - 46; _body.offset_right = -46
	var wall := TextureRect.new(); var g := Gradient.new(); g.set_color(0, Color("3a1638")); g.set_color(1, Color("0f3a48")); g.add_point(0.55, Color("8a3140")); var t := GradientTexture2D.new(); t.gradient = g; t.width = 64; t.height = 128; t.fill_to = Vector2(0.35, 1); wall.texture = t; wall.stretch_mode = TextureRect.STRETCH_SCALE; wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _body.add_child(wall); wall.position = Vector2(11, 40); wall.size = Vector2(W - 22, H - 84); wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(26, 12); _body.add_child(_bar); _page.position = Vector2(20, 48); _page.size = Vector2(W - 40, H - 100); _page.add_theme_constant_override("separation", 6); _body.add_child(_page)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.position = Vector2(20, H - 42); h.size = Vector2(W - 40, 34); _body.add_child(h); for q in [["Back", _back], ["Home", func(): show_app("")], ["Close", close]]: var b := Style.button(q[0], 15, q[1]); h.add_child(b)
	_root.add_child(_find); _find.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _find.mouse_filter = Control.MOUSE_FILTER_IGNORE; _find.hide(); _find.draw.connect(_draw_finder); _root.add_child(_flash); _flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _flash.color = Color(1, 1, 1, 0); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.hide()
	GameState.toast.connect(func(a, b): if a in ["Salary account opened", "Rent paid", "You lost the house", "Promoted!"]: msg("Bank" if a.begins_with("Sal") else "Notice", "%s. %s" % [a, b]))
## Friends whose number you have write and call by themselves, about once in half a day.
var _hr := -1
var ringing := {}
var _ring_t := 0.0
const NOTES := ["Did you eat?", "Saw somebody who walks exactly like you. It was not you. I waved for a full minute.", "Tea today evening? You pay, I talk.", "My phone fell into the bucket. If I do not answer, that is why.", "Power is gone here. How is it there?", "Happy day to you! No reason.", "Amma asks when you are coming home to eat."]
const CALLS := ["Nothing, nothing. I just called to hear if you are alive.", "Guess who got the corner seat in the bus? Me!", "Are you free on Sunday? We need one more for cricket.", "I made too much sambar. Bring a vessel."]
func _friends(dt: float) -> void:
	if ringing.size() > 0:
		_ring_t -= dt; if _ring_t <= 0: msg(ringing.name, "Missed call. I tried you, nanba."); main.culture.calls.missed(ringing); ringing = {}
		return
	var h := int(GameState.hour); if h == _hr or main.state != main.PLAY: return
	_hr = h; var c := Reply.contacts(); if h < 8 or h > 21 or c.is_empty() or randf() > 0.12 or not main.culture.calls.free_() or main.race.active() or main.life.room and main.life.room.kind == "station": return
	hail(c.pick_random(), false)      # calls come from systems/culture/calls.gd
func hail(c: Dictionary, call_: bool) -> void:
	if call_: ringing = c; _ring_t = 15.0; GameState.toast.emit("%s is calling" % c.name, "Enter answers, Backspace refuses")
	else: var t: String = NOTES.pick_random(); msg(c.name, t); Sfx.play("coin", -14, 1.6); GameState.toast.emit("Message from " + c.name, t)
var _since := 0
func open(a := "") -> void:
	main.living.did("phone"); if a == "" and ringing.has("tree"): main.culture.calls.answer(); return
	if on: return
	var P: Player = main.player; if P.vehicle and absf(P.vehicle.speed) > 3: GameState.toast.emit("Not while driving", "Stop first, then take out the phone."); return
	on = true; _since = Engine.get_process_frames(); main.busy(true); _root.show(); _slide = 0; Sfx.play("click", -10, 1.3); _hand(true); show_app(a)
	if ringing.size() > 0 and a == "": var c := ringing; ringing = {}; _hear(c, [CALLS.pick_random()])
func close() -> void:
	if shooting: _finder(false)
	if not on: return
	on = false; _hand(false); main.busy(false)
func _hand(up: bool) -> void: var P: Player = main.player; if P.vehicle == null and P.air == null: P._emote = "scroll" if up else ""; P.rig.hold("phone" if up else "")
func _back() -> void: show_app("") if app != "" else close()
func _process(dt: float) -> void:
	_slide = move_toward(_slide, 1.0 if on and not shooting else 0.0, dt * 5.0); var k := 1 - pow(1 - _slide, 3); _body.offset_top = -(H + 18) * k; _body.offset_bottom = _body.offset_top + H; _body.visible = _slide > 0; if not on and _slide <= 0 and _flash.color.a <= 0: _root.hide()
	_flash.color.a = move_toward(_flash.color.a, 0, dt * 3); if not on: _friends(dt); return
	_bar.text = "%02d:%02d          %s          5G   %d%%" % [int(GameState.hour), int(fmod(GameState.hour, 1) * 60), World.P.head.name.left(12), 100]
	if shooting: _shoot_keys(); return
	if Engine.get_process_frames() - _since < 2: return      # the key that took it out must not put it away again
	if Input.is_action_just_pressed("pause"): _back()
	elif Input.is_action_just_pressed("phone"): close()
	elif app == "snake": _snake(dt)

# --- pages -------------------------------------------------------------------------
func show_app(a: String) -> void:
	app = a; for c in _page.get_children(): _page.remove_child(c); c.queue_free()
	match a:
		"": _home()
		"map": _leave(func(): main.pause(); main.menu.open("map"))
		"trip": _leave(func(): main.pause(); main.menu.open("travel"))
		"race": _leave(func(): main.pause(); main.menu.open("events"))
		"set": _leave(func(): main.pause(); main.menu.open("settings"))
		"help": _leave(func(): main.helper.ui.open())
		"cam": _finder(true)
		_: call("_app_" + a)
	for c in _page.find_children("*", "Button", true, false): c.grab_focus(); break
func _leave(f: Callable) -> void: close(); f.call()
func _home() -> void:
	var t := Style.label("%02d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1) * 60)], 38, Color.WHITE, true, 700); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _page.add_child(t); t.custom_minimum_size.y = 44; var d := Style.label("Day %d   ·   ₹%s" % [GameState.day + 1, Store.money(main.life.have())], 15, Color(1, 1, 1, 0.8)); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _page.add_child(d)
	var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 4); g.add_theme_constant_override("v_separation", 0); _page.add_child(g)
	for q in APPS:
		var b := Button.new(); b.custom_minimum_size = Vector2(54, 67); b.flat = true; b.add_theme_stylebox_override("focus", Style.box(Color(1, 1, 1, 0.10), 12, 0, Style.MARI, 2)); b.add_theme_stylebox_override("hover", Style.box(Color(1, 1, 1, 0.16), 12, 0)); b.pressed.connect(func(): Sfx.play("click", -12, 1.2); show_app(q[0])); g.add_child(b)
		var i := Control.new(); i.position = Vector2(2, 4); i.size = Vector2(50, 50); i.mouse_filter = Control.MOUSE_FILTER_IGNORE; i.draw.connect(_icon.bind(i, q[0], q[2])); b.add_child(i); var l := Style.label(q[1], 11, Color.WHITE, false, 600); l.position = Vector2(-4, 57); l.size = Vector2(62, 18); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l)
		if q[0] == "mail" and GameState.mail.size() > 0 and GameState.mail[0][0] != "": var n := ColorRect.new(); n.color = Style.VERM; n.size = Vector2(10, 10); n.position = Vector2(45, 2); b.add_child(n)
		if q[0] == "feed" and int(Feed.book().unseen) > 0: var n := ColorRect.new(); n.color = Style.VERM; n.size = Vector2(10, 10); n.position = Vector2(45, 2); b.add_child(n)
func _icon(c: Control, k: String, col: Color) -> void:
	c.draw_style_box(Style.box(col, 13, 0), Rect2(0, 0, 50, 50)); var w := Color.WHITE; var o := Vector2(25, 25)
	match k:
		"map": c.draw_circle(o - Vector2(0, 4), 10, w); c.draw_colored_polygon(PackedVector2Array([Vector2(16, 25), Vector2(34, 25), Vector2(25, 40)]), w); c.draw_circle(o - Vector2(0, 4), 4, col)
		"shop": c.draw_rect(Rect2(13, 19, 24, 20), w); c.draw_arc(Vector2(25, 19), 7, PI, TAU, 12, w, 3)
		"food": c.draw_arc(Vector2(25, 24), 13, 0, PI, 20, w, 3); c.draw_line(Vector2(10, 24), Vector2(40, 24), w, 3); for x in [19, 25, 31]: c.draw_line(Vector2(x, 12), Vector2(x, 19), w, 2.5)
		"cab": c.draw_rect(Rect2(10, 23, 30, 11), w); c.draw_colored_polygon(PackedVector2Array([Vector2(14, 23), Vector2(18, 14), Vector2(32, 14), Vector2(36, 23)]), w); for x in [17, 33]: c.draw_circle(Vector2(x, 35), 4.5, Color(0.1, 0.1, 0.1))
		"bank":
			c.draw_colored_polygon(PackedVector2Array([Vector2(10, 20), Vector2(25, 11), Vector2(40, 20)]), w); for x in [14, 22, 30]: c.draw_rect(Rect2(x, 22, 5, 12), w)
			c.draw_rect(Rect2(10, 35, 30, 4), w)
		"mail": c.draw_rect(Rect2(10, 13, 30, 20), w); c.draw_colored_polygon(PackedVector2Array([Vector2(15, 32), Vector2(24, 32), Vector2(15, 41)]), w); for y in [19, 25]: c.draw_line(Vector2(15, y), Vector2(35, y), col, 2)
		"call": c.draw_arc(Vector2(31, 17), 18, PI * 0.55, PI * 0.98, 16, w, 6); c.draw_circle(Vector2(15, 19), 4.5, w); c.draw_circle(Vector2(30, 35), 4.5, w)
		"cam": c.draw_rect(Rect2(9, 17, 32, 21), w); c.draw_rect(Rect2(19, 12, 12, 6), w); c.draw_circle(Vector2(25, 27), 8, col); c.draw_circle(Vector2(25, 27), 5, w)
		"pics": c.draw_rect(Rect2(10, 12, 30, 26), w); c.draw_colored_polygon(PackedVector2Array([Vector2(12, 36), Vector2(21, 23), Vector2(27, 30), Vector2(31, 26), Vector2(38, 36)]), col); c.draw_circle(Vector2(32, 19), 3, col)
		"music": c.draw_line(Vector2(20, 35), Vector2(20, 14), w, 3); c.draw_line(Vector2(34, 32), Vector2(34, 11), w, 3); c.draw_line(Vector2(20, 14), Vector2(34, 11), w, 4); c.draw_circle(Vector2(16, 35), 5, w); c.draw_circle(Vector2(30, 32), 5, w)
		"sky": c.draw_circle(Vector2(20, 20), 8, Style.MARI); for q in [[20, 31, 7], [28, 27, 9], [35, 31, 6]]: c.draw_circle(Vector2(q[0], q[1]), q[2], w)
		"things": c.draw_rect(Rect2(13, 18, 24, 22), w); c.draw_arc(Vector2(25, 18), 6, PI, TAU, 10, w, 3); c.draw_rect(Rect2(18, 28, 14, 8), col)
		"jobs": c.draw_rect(Rect2(9, 19, 32, 19), w); c.draw_rect(Rect2(19, 13, 12, 7), w, false, 3); c.draw_line(Vector2(9, 28), Vector2(41, 28), col, 2)
		"tasks": for y in [16, 25, 34]: c.draw_circle(Vector2(14, y), 3, w); c.draw_line(Vector2(21, y), Vector2(39, y), w, 3.5)
		"biz": c.draw_rect(Rect2(12, 22, 26, 17), w); c.draw_rect(Rect2(21, 28, 8, 11), col); for i in 4: c.draw_rect(Rect2(10 + i * 7.5, 12, 7.5, 10), w if i % 2 else Style.MARI)
		"garage": c.draw_colored_polygon(PackedVector2Array([Vector2(8, 20), Vector2(25, 10), Vector2(42, 20), Vector2(42, 40), Vector2(8, 40)]), w); for y in [24, 29, 34]: c.draw_line(Vector2(14, y), Vector2(36, y), col, 2.5)
		"home": c.draw_colored_polygon(PackedVector2Array([Vector2(8, 26), Vector2(25, 11), Vector2(42, 26)]), w); c.draw_rect(Rect2(14, 25, 22, 14), w); c.draw_rect(Rect2(22, 30, 6, 9), col)
		"trip": c.draw_rect(Rect2(12, 12, 26, 22), w); c.draw_rect(Rect2(15, 16, 20, 8), col); for x in [18, 32]: c.draw_circle(Vector2(x, 36), 4, Color(0.1, 0.1, 0.1))
		"race": for y in 4: for x in 5: c.draw_rect(Rect2(11 + x * 6, 13 + y * 6, 6, 6), w if (x + y) % 2 else Color(0.02, 0.02, 0.02))
		"snake": c.draw_polyline(PackedVector2Array([Vector2(11, 36), Vector2(24, 36), Vector2(24, 25), Vector2(37, 25), Vector2(37, 14)]), w, 6); c.draw_circle(Vector2(15, 15), 4, Style.VERM)
		"folk": for q in [[17, 21, 5], [33, 21, 5], [25, 17, 6]]: c.draw_circle(Vector2(q[0], q[1]), q[2], w); c.draw_circle(Vector2(q[0], q[1] + 17), q[2] * 1.7, w)
		"wall": c.draw_rect(Rect2(10, 12, 30, 27), w); c.draw_circle(Vector2(17, 19), 4, col); c.draw_line(Vector2(24, 19), Vector2(36, 19), col, 2.5); for y in [27, 33]: c.draw_line(Vector2(14, y), Vector2(36, y), col, 2)
		"news": c.draw_rect(Rect2(10, 11, 30, 29), w); c.draw_rect(Rect2(14, 15, 22, 5), col); c.draw_rect(Rect2(14, 24, 9, 11), col); for y in [25, 29, 33]: c.draw_line(Vector2(26, y), Vector2(36, y), col, 2)
		"kin": c.draw_circle(Vector2(19, 20), 7, w); c.draw_circle(Vector2(31, 20), 7, w); c.draw_colored_polygon(PackedVector2Array([Vector2(12.5, 23), Vector2(37.5, 23), Vector2(25, 38)]), w)
		"feed": c.draw_arc(o, 15, 0, TAU, 28, w, 3); c.draw_circle(o, 7, w); c.draw_circle(o, 3, col); c.draw_circle(Vector2(38, 12), 4, Style.MARI)
		"inai": for s in [-1, 1]: c.draw_colored_polygon(PackedVector2Array([Vector2(25, 40), Vector2(25 + s * 11, 30), Vector2(25 + s * 15, 19), Vector2(25 + s * 10, 11), Vector2(25 + s * 3, 14), Vector2(25 + s, 20)]), w if s < 0 else Color("ffd0dc")); c.draw_line(Vector2(25, 38), Vector2(25 + s * 9, 18), col, 1.5)
		"times": c.draw_arc(o, 15, 0, TAU, 28, w, 3); c.draw_line(o, Vector2(25, 15), w, 3); c.draw_line(o, Vector2(33, 29), w, 3)
		"seen": for q in [[11, 11], [27, 11], [11, 27]]: c.draw_rect(Rect2(q[0], q[1], 13, 13), w)
		"help": c.draw_circle(o, 15, w); c.draw_string(Style.font(true, 800), Vector2(10, 35), "?", HORIZONTAL_ALIGNMENT_CENTER, 30, 27, col)
		"me": c.draw_circle(Vector2(25, 18), 7, w); c.draw_arc(Vector2(25, 41), 13, PI, TAU, 20, w, 8)
		"set": c.draw_arc(o, 10, 0, TAU, 24, w, 6); for i in 8: var a := i * TAU / 8; c.draw_line(o + Vector2(cos(a), sin(a)) * 11, o + Vector2(cos(a), sin(a)) * 17, w, 5)
func _title(t: String, sub := "") -> VBoxContainer:
	_page.add_child(Style.label(t, 28, Style.MARI, true, 800)); if sub != "": _text(_page, sub, 14, Color(1, 1, 1, 0.75))
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; _page.add_child(sc); var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); sc.add_child(v); return v
func _text(v: Control, t: String, size := 16, c := Style.CREAM) -> void: var l := Style.label(t, size, c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = W - 60; v.add_child(l)
func _btn(v: Control, t: String, f: Callable, sub := "") -> Button:
	var b := Style.button(t if sub == "" else "%s\n%s" % [t, sub], 16, f); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size.x = W - 56; b.add_theme_stylebox_override("normal", Style.box(Color(0, 0, 0, 0.42), 9, 12)); v.add_child(b); return b
func _way(p: Vector3, what: String) -> void:
	main.nav.go(p, what)
	_leave(func(): GameState.toast.emit(what, "Follow the blue line on the map." if main.way.size() > 1 else "No street leads there from here."))

# --- shopping ----------------------------------------------------------------------
var _shop := ""
var _to_home := false
func _app_shop() -> void:
	if _shop == "":
		var v := _title("Shop", "Everything comes to you in about half a minute.%s" % (" %d on the way." % GameState.orders.size() if GameState.orders.size() > 0 else "")); if main.herald.can_home(): _btn(v, "Bring it to: %s" % ("my house" if _to_home else "where I am"), func(): _to_home = not _to_home; show_app("shop"), "Touch to change.%s" % ("  %d for the house" % Herald.parcels().size() if Herald.parcels().size() > 0 else ""))
		for t in ["mobile", "clothes", "shoes", "access", "electric", "jewel", "flower", "gift", "books", "sports", "grocery", "pharmacy"]: _btn(v, Goods.LABEL[t], func(): _shop = t; show_app("shop"))
		return
	var v := _title(Goods.LABEL[_shop], "₹%s to spend" % Store.money(main.life.have())); _btn(v, "All departments", func(): _shop = ""; show_app("shop")); Store.rows(v, Goods.ids(_shop), _order, true)
func _order(id: String) -> void:
	var q := Goods.info(id)
	if Goods.owned(id) and Goods.one_time(id):
		if q.slot != "home": GameState.toast.emit(q.n, Goods.use(id, main.player)); _hand(true)
	elif GameState.orders.any(func(o): return o[0] == id) and Goods.one_time(id): GameState.toast.emit("On the way", "%s is already coming." % q.n)
	elif _to_home and main.herald.can_home():
		if main.life.pay(q.p, q.n): main.herald.to_home(id)
	elif main.life.pay(q.p, q.n): GameState.orders.append([id, GameState.playtime + randf_range(22, 40)]); msg("Shop", "Order received: %s, ₹%s. The rider has left the shop." % [q.n, Store.money(q.p)]); GameState.toast.emit("Ordered: " + q.n, "It reaches you in half a minute.")
	show_app("shop")
## Called every moment by daily life: hands over what has arrived.
static func deliver(player: Player) -> void:
	for o in GameState.orders.duplicate():
		if GameState.playtime < float(o[1]): continue
		GameState.orders.erase(o); var q := Goods.info(o[0]); Goods.give(o[0]); msg("Shop", "Delivered: %s. Thank you!" % q.n); Sfx.play("objective", -6); GameState.toast.emit("Delivered: " + q.n, Goods.use(o[0], player) if q.slot in ["phone", "shoes", "outfit", "cap", "eyes", "wrist", "back", "neck", "ears"] else ("Hot food! " + Goods.use(o[0], player) if o[0] in FOOD else "It is in My things on your phone."))
const FOOD := ["dosa", "meals", "biryani", "parotta", "cake", "halwa"]
func _app_food() -> void:
	var v := _title("Food", "From %s, brought to where you are." % (Life.title(main.life.nearest("food", main.player.global_position)) if not main.life.nearest("food", main.player.global_position).is_empty() else "the nearest kitchen")); Store.rows(v, FOOD, func(id): _order(id); show_app("food"), true)
func _app_cab() -> void:
	var P: Vector3 = main.player.global_position; var v := _title("Cab", "₹40 and ₹18 a kilometre. The ride is skipped, the clock is not."); var L: Life = main.life; var to := []
	if GameState.pin != Vector2.INF and Place.at_latlon(GameState.pin) == World.P.id: var q := World.P.roadside(World.P.from_latlon(GameState.pin), 1.0, 0.9); to.append([GameState.pin_name if GameState.pin_name != "" else "Your mark", q])
	for f in L.homes(): if L.is_mine(f): to.append(["Home", Life.front(f, 2.0)])
	for t in ["mall", "clothes", "cinema", "bus", "rail", "hospital", "food", "market", "airport", "ferry"]: var f := L.nearest(t, P); if not f.is_empty(): to.append([Life.title(f), Life.front(f, 2.0)])
	for l in World.P.head.landmarks.slice(0, 8): if l.get("name", "") != "": to.append([l.name, World.P.roadside(Vector3(l.p[0], 0, l.p[2]), 1.0, 0.9)])
	for q in to: var km: float = Vector2(q[1].x - P.x, q[1].z - P.z).length() * 1.3 / 1000; if km > 0.06: var fare := 40 + int(km * 18); _btn(v, q[0], func(): if L.pay(fare, "Cab"): close(); L.cab(q[1], km / 24.0, q[0]), "%.1f km    ₹%d" % [km, fare])
func _app_bank() -> void:
	var b: Dictionary = GameState.bank; var v := _title("Bank", "Savings account" if b.open else "No account yet"); if not b.open: _btn(v, "Open a free account", func(): GameState.bank.open = true; msg("Bank", "Welcome! Your savings account is open."); show_app("bank")); return
	v.add_child(Style.label("₹" + Store.money(b.balance), 40, Color.WHITE, true, 800)); _text(v, "Cash in hand ₹%s" % Store.money(GameState.coins), 15); if GameState.home.size() > 0 and not GameState.home.owned: _text(v, "Rent ₹%d is due on day %d" % [GameState.home.rent, GameState.home.due + 1], 15)
	_text(v, "To take out cash, go to an ATM or a bank.", 14, Style.DIM); for l in b.log: _text(v, "Day %d    %s    %s₹%s" % [l[0] + 1, l[1], "+" if l[2] > 0 else "-", Store.money(l[2])], 14)
func _app_mail() -> void:
	var v := _title("Messages"); if GameState.mail.is_empty(): _text(v, "Nothing yet."); return
	for q in GameState.mail: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0.42), 10, 12)); v.add_child(p); var w := VBoxContainer.new(); p.add_child(w); w.add_child(Style.label("%s    day %d, %02d:%02d" % [q[0], int(q[2]) + 1, int(q[3]), int(fmod(q[3], 1) * 60)], 13, Style.MARI, false, 700)); _text(w, str(q[1]), 15)
func _app_call() -> void:
	var v := _title("Phone"); var L: Life = main.life; var law = main.traffic.law
	_btn(v, "Police  100", func(): close(); _police(), "Report a person who hit you, or pay a fine" if law.stars() == 0 else "Settle this for ₹%d" % (150 * law.stars()))
	_btn(v, "Fire  101", func(): close(); (func(): if main.force.fires.is_empty(): GameState.toast.emit("Fire service", "No fire near you. Do not call for fun.") else: main.force.send("fire_engine", main.force.fires[0].global_position); GameState.toast.emit("Fire service", "The engine is on its way.")).call(), "When something burns")
	main.culture.calls.rows(self, v)
	for q in Reply.contacts(): _btn(v, "%s" % q.name, _ring.bind(q), "%s, %s    %s" % [q.job, Place.index().get(q.place, {"name": ""}).name, q.num])
	_btn(v, "Ambulance  108", func(): close(); L.hospital("The ambulance came in six minutes."), "Takes you to the nearest hospital")
	for q in [["scooter", 150], ["bike", 300], ["car", 700], ["auto", 250], ["sport", 4000], ["bus", 1200]]: _btn(v, "Rent: " + Vehicle.SPECS[q[0]].name, func(): _bring(q[0], q[1]), "Brought beside you    ₹%d" % q[1])
	_btn(v, "Ravi, your friend", func(): _friend(), "What should I do now?")
func _police() -> void:
	var law: Law = main.traffic.law
	if law.stars() > 0: if main.life.pay(150 * law.stars(), "Fine"): law.clear(); GameState.toast.emit("Police", "Fine paid. The case is closed.")
	elif main.force.can_complain():
		var n: String = main.force.attacker.brain.full; if main.force.complain(): GameState.toast.emit("Police", "We are coming for %s. Stay in sight." % n)
	else: GameState.toast.emit("Police", "They are gone already. We will ask around.")
	else: GameState.toast.emit("Police", "Noted. A patrol will pass by.")
## A call to somebody who gave you their number.
func _ring(c: Dictionary) -> void:
	var v := _call_page(c); var b := _brain(c); var h := GameState.hour; Sfx.play("ring", -6)
	if h < 6 or h > 23 or b.r.randf() < 0.12: _text(v, "It rings... and rings. No answer."); _btn(v, "Back", show_app.bind("call")); return
	_text(v, "\"%s\"" % Reply.pick(b, ["%s! Tell me." % Brain.HELLO.get(c.state, "Hello"), "Hello? Ah, it is you! I was just talking about you.", "Quickly, I am on the bus. Say!"])); GameState.count("call")
	for q in [["How are you?", "how"], ["What are you doing now?", "today"], ["Any news?", "news"], ["Tell me a joke", "joke"]]: _btn(v, q[0], func(): _hear(c, Reply.answer(b, {"how": "how are you", "today": "what are you doing", "news": "news", "joke": "joke"}[q[1]])))
	_btn(v, "Come and meet me", _invite.bind(c, b), "If they are in this town"); _btn(v, "Say something of my own", func(): close(); main.typing.open(func(t): open(); app = "call"; _hear(c, Reply.answer(b, t)), "Say it to %s" % c.name)); _btn(v, "Hang up", show_app.bind("call"))
func _call_page(c: Dictionary) -> VBoxContainer:
	app = "call"; for q in _page.get_children(): _page.remove_child(q); q.queue_free()
	return _title(c.name, c.num)
func _brain(c: Dictionary) -> Brain:
	var b: Brain = main.traffic.citizens.by_id.get(int(c.id)); if b == null: for r in main.traffic.residents: if r.id == int(c.id): b = r
	if b == null: b = Brain.make(int(c.id), c.state, c.job); b.name = String(c.name).get_slice(" ", 0); b.full = c.name; b.opinion = 0.6
	return b
func _hear(c: Dictionary, a: Array) -> void: var v := _call_page(c); _text(v, "\"%s\"" % a[0], 18); Voice.say(a[0], int(c.id), bool(c.woman), 1.0, true); _btn(v, "Say more", _ring.bind(c)); _btn(v, "Hang up", show_app.bind("call"))
func _invite(c: Dictionary, b: Brain) -> void:
	if c.place != World.P.id: _hear(c, ["I am in %s, da! Next holiday, surely." % Place.index()[c.place].name]); return
	if main.life.room or is_instance_valid(b.npc) or main.player.vehicle: _hear(c, ["Go out to the street first, I will find you."]); return
	_hear(c, ["Give me one minute. I am round the corner."]); get_tree().create_timer(7.0, false).timeout.connect(func():
		if main.life.room or main.state != main.PLAY: return
		var n: Npc = main.force.step_out(b, World.P.roadside(main.player.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)), 1.0)); b.npc = n; n.say("greet"); GameState.toast.emit(c.name, "is here. Press E beside them to talk."))
# --- the wall, the news, and you -------------------------------------------------------
const POSTS := ["First rain! Whole street smells like childhood.", "Whoever parked in front of my gate: I have your number plate and a lot of time.", "Filter coffee count today: 5. Regrets: 0.", "Lost: one brown slipper, left foot. Near the temple. Sentimental value.", "My son scored 91. I am not shouting. I AM NOT SHOUTING.", "Is there power in your house? Asking from the dark.", "The new flyover saves four minutes. I waited nine to get on it.", "Selling: treadmill. Used once. As a clothes stand, two years.", "Good morning friends. Have a blessed day. (forwarded many times)", "Today I said sorry first. Growth.", "The dosa at %s today. No words. Only butter."]
func _app_feed() -> void: main.feed.app(self)
func _app_inai() -> void: main.culture.dating.app(self)
func _app_times() -> void: main.times.app(self)
func _app_seen() -> void: main.seen.app(self)
func _app_wall() -> void:
	var v := _title("Wall", "People of %s. Everything here is made up." % World.P.head.name); var W: Array = GameState.more.get("wall", [])
	if DirAccess.dir_exists_absolute(PHOTOS): var fs := Array(DirAccess.get_files_at(PHOTOS)).filter(func(f): return f.ends_with(".jpg")); if fs.size() > 0: fs.sort(); _btn(v, "Post my last photo", func(): _post("pic", fs[-1]), "Only inside this game")
	_btn(v, "Write something", func(): close(); main.typing.open(func(t): _post("text", t); open(); show_app("wall"), "What is on your mind?"))
	for q in W.slice(0, 8):
		var p := _card_(v); p.add_child(Style.label("You    day %d" % (int(q.day) + 1), 13, Style.MARI)); if q.k == "pic" and FileAccess.file_exists(PHOTOS + q.t): var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(Image.load_from_file(PHOTOS + q.t)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(W_ - 90, 150); p.add_child(t)
		else: _text(p, str(q.t), 16)
		var likes := mini(400, int((GameState.day - int(q.day)) * 9 + (int(q.seed) % 14) + Reply.contacts().size() * 6)); _text(p, "%d likes    %s" % [likes, ["\"Super da!\"", "\"Where is this?\"", "\"Next time call me also\"", "\"First comment!\""][int(q.seed) % 4]], 13, Style.DIM)
	var r := RandomNumberGenerator.new(); r.seed = hash(World.P.id) + GameState.day * 7; var C: Array = main.traffic.citizens.all; for i in 9: var who: String = C[r.randi() % C.size()].full if C.size() > 0 else "Somebody"; var s: String = POSTS[(r.randi() + i) % POSTS.size()]; var p := _card_(v); p.add_child(Style.label("%s    %d h ago" % [who, i + 1], 13, Style.MARI)); _text(p, s % Life.title(main.life.nearest("food", main.player.global_position)) if s.contains("%s") else s, 16); _text(p, "%d likes" % (r.randi() % 90), 13, Style.DIM)
const W_ := 330
func _card_(v: Control) -> VBoxContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0.42), 10, 12)); v.add_child(p); var w := VBoxContainer.new(); p.add_child(w); return w
func _post(k: String, t: String) -> void:
	var W: Array = GameState.more.get("wall", []); W.push_front({"k": k, "t": t, "day": GameState.day, "seed": randi() % 1000}); while W.size() > 30: W.pop_back()
	GameState.more["wall"] = W; GameState.count("post"); show_app("wall") if on else null
func _app_news() -> void:
	var v := _title("News", World.P.head.name + " today"); var L: Array = main.herald.lines()
	L.append(["%s, day %d of 28" % [Season.NAMES[Season.now()], GameState.day % 28 + 1], ["Fog until nine in the morning.", "Hot from eleven to four. Drink water.", "Rain on most days.", "Clear air and green fields."][Season.now()]])
	var K: Dictionary = main.force.case_; if K.size() > 0: L.append(["Police looking for witnesses", "%s. Anybody who saw something may call 100." % String(Law.WORDS.get(K.what, "An incident")).capitalize()])
	if main.traffic.law.stars() > 0: L.append(["One person wanted", "Police are searching for a person near %s." % World.place_name(main.player.global_position)])
	for q in GameState.more.get("headlines", []).slice(0, 4): L.append(q)
	var r := RandomNumberGenerator.new(); r.seed = hash(World.P.id) + GameState.day; var S := [["Mango prices fall", "\"Finally,\" says everybody."], ["School wins district quiz", "The last question was about the school itself."], ["Cat rescued from water tank", "The cat has declined to comment."], ["Bus 7 on time", "Passengers were not ready."], ["New tea shop opens", "The old tea shop says it is not worried."], ["Startup raises money for an app", "Nobody at the launch could say what it does."]]
	for i in 3: L.append(S[(r.randi() + i) % S.size()])
	for q in L: var p := _card_(v); _text(p, q[0], 17, Style.MARI); _text(p, q[1], 15); if q.size() > 2 and q[2] is Vector3 and q[2] != Vector3.INF: _btn(p, "Show me the way", _way.bind(q[2], str(q[0])))
func _app_kin() -> void:
	var v := _title("Family", "Birthday today: " + ", ".join(Kin.today()) if Kin.today().size() > 0 else "Everybody is well"); for q in Kin.PALS: _btn(v, q[0], func(): close(); main.kin.call_(q[0]), "Your " + q[1])
	if Kin.mate().size() > 0: _btn(v, Kin.mate().n, func(): close(); main.kin.together(), "Married to you" if Kin.wed() else "You are seeing each other")
	for k in Kin.book().kids: _btn(v, k.n, func(): close(); main.kin.child_page(k.n), "Your child")
	_btn(v, "Everything", func(): close(); main.kin.page(), "Meet, invite, marry, birthdays")
func _app_me() -> void:
	var P := Profiles.current(); var B := Body.book(); var v := _title(str(P.name) if P.size() > 0 else (Reply.my_name() if Reply.my_name() != "" else "Me"), "Day %d. You are %s." % [GameState.day + 1, main.body.state()])
	for q in [["Strength", B.fit], ["Weight", B.fat], ["Beard", B.beard], ["Hair", B.hair], ["Clean", 1.0 - B.dirt], ["Teeth", B.teeth], ["Hunger", GameState.hunger], ["Thirst", Living.thirst()], ["Energy", GameState.energy]]: _text(v, "%s   %s%s" % [q[0], "■".repeat(roundi(q[1] * 10)), "□".repeat(10 - roundi(q[1] * 10))], 15)
	_text(v, "Today", 20, Style.MARI); _text(v, main.living.morning_text(), 15); if not Living.book().wounds.is_empty(): _text(v, "Hurt: " + ", ".join(Living.book().wounds.map(func(k): return Living.WOUND[k][0])), 15, Style.VERM)
	var J: Dictionary = main.work.post(); _text(v, "Job: %s at %s, day %d" % [Career.POSTS[J.k][0], J.firm, int(J.days)] if J.size() > 0 else "No office job. Go into any office and ask.", 15); _text(v, "Friends in contacts: %d    Police record: %d" % [Reply.contacts().size(), int(GameState.more.get("record", 0))], 15)
func _friend() -> void: var m: Dictionary = main.missions.mission(); msg("Ravi", (main.hud._obj.text if not m.is_empty() and main.missions.here(main.missions.step()) else "Earn first: open Jobs. Then get a house, buy a good shirt at a real shop and see a film.")); show_app("mail")
func _bring(k: String, fee: int) -> void:
	var P := World.P; var L: Life = main.life; if L.room or main.player.vehicle: GameState.toast.emit("Go to the street", "The vehicle needs a road beside you."); return
	var b := P.nearest(main.player.global_position, 4 if k == "bus" else 8, 4); if b[0] < 0 or b[2] > 60 or P.ewidth(b[0]) < Vehicle.SPECS[k].size.x + 1.2: GameState.toast.emit("No road near you", "Walk to a wider street and call again."); return
	if L.pay(fee, "Rented vehicle"): close(); var v := L.bring(k); if v: GameState.toast.emit(v.spec.name, "It stands at the side of the road. Press F to drive.")

# --- the rest ------------------------------------------------------------------------
func _app_things() -> void:
	var v := _title("My things", "Touch to wear, eat or read."); var l := []; for s in ["phone", "shoes", "cap", "eyes", "wrist", "back", "neck", "ears", "food", "cook", "gift", "read", "home"]: for id in Goods.ITEMS: if Goods.ITEMS[id].slot == s and Goods.owned(id): l.append(id)
	_text(v, "Clothes hang in the wardrobe at home, and under Shop, Dress.", 13, Style.DIM); Store.rows(v, l, func(id): GameState.toast.emit(Goods.info(id).n, Goods.use(id, main.player)); _hand(true); show_app("things"), true)
	for b in v.find_children("*", "Button", true, false): var id: String = b.get_meta("id", ""); if id != "" and not Goods.one_time(id): (b.get_child(b.get_child_count() - 1) as Label).text = "x%d" % Goods.count(id)
func _app_jobs() -> void:
	var L: Life = main.life; var v := _title("Jobs", "%d of 3 shifts done today. Touch one for the way there." % GameState.shifts); for k in L.jobs.jobs:
		var j: Dictionary = L.jobs.jobs[k]; var f := {}; for t in j.at: f = L.nearest(t, main.player.global_position); if not f.is_empty(): break
		if not f.is_empty(): _btn(v, "%s    ₹%d" % [j.title, L.wage(k)], _way.bind(Life.front(f), Life.title(f)), "%s, %d m" % [Life.title(f), Vector2(f.p[0] - main.player.global_position.x, f.p[2] - main.player.global_position.z).length()])
func _app_tasks() -> void:
	var K: Tasks = main.tasks; var v := _title("Tasks", "Three challenges a day. All three pay ₹300 extra."); for q in K.daily(): _text(v, "%s  %s\n%s    ₹%d" % ["DONE" if q[5] else "%s / %d" % [str(int(q[3])) if q[3] == int(q[3]) else "%.1f" % q[3], q[2]], q[1], "Paid" if q[5] else "Reward", q[4]], 16, Style.TEAL.lightened(0.4) if q[5] else Style.CREAM)
	_btn(v, "Stop driving passengers" if K.duty else "Drive passengers", func(): close(); K.toggle(), "In any vehicle on wheels, key Z"); if K.busy(): _btn(v, "Give up: " + K.job.title, func(): close(); K._end(false, "You gave it up."))
	else: _btn(v, "Is anybody looking for help?", func(): close(); K._next = 999.0; GameState.toast.emit("Somebody waves", "Look for the yellow mark.") if K._find_asker() else GameState.toast.emit("Nobody just now", "Walk to a busier street."), "Small favours in the street around you")
	_btn(v, "Competition: " + Contest.INFO[Contest.today()][0], func(): close(); main.contest.page(), "One every day, five others take part")
	_text(v, "Peacock feathers in %s: %d of %d" % [World.P.head.name, Tasks.found().size(), Tasks.FEATHERS], 15); _text(v, "Medals: %d of %d" % [Tasks.medals(), Tasks.MEDALS.size()], 20, Style.MARI)
	for m in Tasks.MEDALS: var n := float(GameState.tally.get(m[0], 0)); _text(v, "%s  %s\n%s, %d of %d" % ["★" if n >= m[1] else "☆", m[2], m[3], int(minf(n, m[1])), m[1]], 14, Style.MARI if n >= m[1] else Style.DIM)
func _app_biz() -> void:
	var K: Tasks = main.tasks; var L: Life = main.life; var me: Vector3 = main.player.global_position; var v := _title("Business", "Own a shop. It pays every morning, and well only with full shelves."); var tot := 0
	for k in GameState.owned: var o: Dictionary = GameState.owned[k]; tot += Trade.earns(k, o); var c := int(Tasks.TRADE[o.t][1] * 0.8 * (1.0 - o.stock)); _btn(v, "%s, %s" % [o.name, Place.index().get(o.place, {"name": o.place}).name], func(): close(); main.trade.manage(k), "Shelves %d%% full.  %s" % [o.stock * 100, "Order goods for ₹%d" % c if c > 0 else "All in order"])
	if tot > 0: _text(v, "Tomorrow about ₹%s" % Store.money(tot), 17, Style.MARI)
	_btn(v, "Taxi, delivery and rental", func(): close(); main.firms.companies(), "Companies that use the vehicles in your garage")
	_text(v, "For sale near you", 20, Style.MARI); var fs: Array = World.P.head.get("facilities", []).filter(func(f): return Tasks.TRADE.has(f.t) and not GameState.owned.has(Tasks.key(f))); var near := func(f): return Vector2(f.p[0] - me.x, f.p[2] - me.z).length()
	fs.sort_custom(func(a, b): return near.call(a) < near.call(b)); var seen := {}
	for f in fs: if seen.get(f.t, 0) < 2 and seen.size() < 12: seen[f.t] = seen.get(f.t, 0) + 1; _btn(v, Life.title(f), func(): if K.buy(f): show_app("biz") else: _way(Life.front(f), Life.title(f)), "₹%s.  About ₹%d a day.  %d m" % [Store.money(Tasks.price(f)), Tasks.TRADE[f.t][1], near.call(f)])
	if fs.is_empty(): _text(v, "Nothing for sale in this place.")
func _app_garage() -> void:
	var K: Tasks = main.tasks; var v := _title("Garage", "Your own vehicles come free of charge, wherever you are.")
	for i in GameState.garage.size():
		var g: Dictionary = GameState.garage[i]; _btn(v, "%s, %s" % [Motors.name_of(g), Tasks.PAINT[int(g.c)][0].to_lower()], func(): _fetch(i), "Bring it here.   Engine stage %d" % int(g.tune))
		_btn(v, "Paint: next colour", func(): if main.life.pay(300, "Paint"): g.c = (int(g.c) + 1) % Tasks.PAINT.size(); _own(i); show_app("garage"), "₹300"); if int(g.tune) < 3: _btn(v, "Tune the engine", func(): if main.life.pay(K.tune_price(g), "Engine tuning"): g.tune = int(g.tune) + 1; _own(i); show_app("garage"), "Stage %d for ₹%s: quicker and faster" % [int(g.tune) + 1, Store.money(K.tune_price(g))])
	_btn(v, "Showroom catalogue", func(): close(); main.motors.page(1), "%d models, papers, exchange" % Motors.CAT.size()); _btn(v, "Sell or see the papers", func(): close(); main.motors.yours(), "What yours are worth"); _text(v, "Buy", 20, Style.MARI); for k in Tasks.PRICE: _btn(v, Vehicle.SPECS[k].name.capitalize(), func(): K.buy_vehicle(k); show_app("garage"), "₹" + Store.money(Tasks.PRICE[k]))
func _own(i: int) -> void: for w in main.vehicles: if is_instance_valid(w) and w.get_meta("own", -1) == i: Tasks.dress(w, GameState.garage[i])
func _fetch(i: int) -> void:
	var P := World.P; if main.life.room or main.player.vehicle: GameState.toast.emit("Go to the street", "The vehicle needs a road beside you."); return
	var b := P.nearest(main.player.global_position, 8, 4); if b[0] < 0 or b[2] > 60 or P.ewidth(b[0]) < Vehicle.SPECS[GameState.garage[i].kind].size.x + 1.2: GameState.toast.emit("No road near you", "Walk to a wider street and call again."); return
	if Firms.at_work(i) != "": GameState.toast.emit("It is out working", "Bring it home first: Business, %s." % Firms.KINDS[Firms.at_work(i)].n); return
	if Cabin.gone(i): GameState.toast.emit("It was stolen", "Tell the police at the station, then wait for a message."); return
	close(); var v: Vehicle = main.tasks.fetch(i); if v: GameState.toast.emit(v.spec.name, "It stands at the side of the road. Press F to drive.")
func _app_home() -> void:
	var L: Life = main.life; var v := _title("Homes", "Flats, houses, villas."); _btn(v, "Compare all homes", func(): close(); main.dwell.offers(), "Size, rooms, price"); _btn(v, "Your houses", func(): close(); main.dwell.estate(), "Sell, let, repair"); for f in L.homes(): _btn(v, "Your home" if L.is_mine(f) else "%s, ₹%d a week" % [Dwell.kind(f)[0], f.rent], _way.bind(Life.front(f), "Your home" if L.is_mine(f) else "House to rent"), "%d m away.%s" % [Vector2(f.p[0] - main.player.global_position.x, f.p[2] - main.player.global_position.z).length(), "" if L.is_mine(f) else " To buy: ₹%s" % Store.money(f.rent * 45)])
	if GameState.home.size() > 0 and GameState.home.place != World.P.id: _btn(v, "Your home is in %s" % Place.index().get(GameState.home.place, {"name": "another place"}).name, func(): var pl: String = GameState.home.place; close(); main.travel(pl), "Travel there")
	if L.homes().is_empty(): _text(v, "No house to rent in this place.")
## The people of this place: who they are and what they do right now.
var _who := 0
func _app_folk() -> void:
	var C: Citizens = main.traffic.citizens; var me: Vector3 = main.player.global_position; var dist := func(b: Brain) -> float: return Vector2(b.pos.x - me.x, b.pos.z - me.z).length()
	if _who == 0 or not C.by_id.has(_who):
		var v := _title("People", "%d people live here. Touch a name to see their day." % C.all.size()); var o := C.all.duplicate(); o.sort_custom(func(a, b): return dist.call(a) < dist.call(b))
		for b in o.slice(0, 30): _btn(v, "%s, %s" % [b.full, b.job], func(): _who = b.id; show_app("folk"), "%s. %d m" % [Citizens.tell(b), dist.call(b)])
		return
	var b: Brain = C.by_id[_who]; var v := _title(b.full, b.job); _btn(v, "Everybody", func(): _who = 0; show_app("folk")); _text(v, "Now %s %s." % [b.name, Citizens.tell(b)], 17)
	var T := []; for q in [["brave", "brave", "careful"], ["temper", "hot-tempered", "calm"], ["kind", "kind", "cool"], ["social", "talkative", "quiet"], ["curious", "curious", "settled"]]: var x: float = b.get(q[0]); if x > 0.62 or x < 0.38: T.append(q[1] if x > 0.62 else q[2])
	_text(v, "Character: %s" % (", ".join(T) if T.size() > 0 else "easy-going"), 15); var F := []; for id in b.family: F.append("%s %s" % [b.family[id], C.by_id[id].name])
	_text(v, "Family: %s" % (", ".join(F) if F.size() > 0 else "lives alone"), 15); var G := []; for id in b.friends: if b.friends[id] > 0.45 and not b.family.has(id) and C.by_id.has(id): G.append(C.by_id[id].name)
	_text(v, "Friends: %s" % (", ".join(G.slice(0, 5)) if G.size() > 0 else "nobody close yet"), 15); _text(v, "Thinks of you: %s" % ("a good friend" if b.opinion > 0.6 else ("likes you" if b.opinion > 0.15 else ("nothing special" if b.opinion > -0.15 else ("does not trust you" if b.opinion > -0.5 else "stay away!")))), 15)
	_btn(v, "Go to %s" % b.name, _way.bind(b.pos, b.name), "%d m from here" % dist.call(b)); _text(v, "Today", 20, Style.MARI); var k := Citizens.due(b)
	for i in b.plan.size(): var q: Array = b.plan[i]; _text(v, "%02d:%02d  %s%s" % [int(q[0]), int(fmod(q[0], 1) * 60), q[2], "" if q[4] in ["home", "the street"] or q[1] == "visit" or q[1] == "field" else ", " + str(q[4])], 15, Style.MARI if i == k else Style.CREAM)
func _app_sky() -> void:
	var v := _title(World.P.head.name, World.P.head.state); var h := GameState.hour; var hill: bool = World.P.head.kind == "hill"; var t := (17.0 if hill else 26.0) + 6.5 * sin((h - 8.5) / 24.0 * TAU) - 3 * Weather.rain; v.add_child(Style.label("%d°" % roundi(t), 84, Color.WHITE, true, 700)); _text(v, Herald.word(Weather.rain) if Weather.rain > 0.3 else ("Clear night" if World.night > 0.6 else "Sunny, some clouds"), 20); _text(v, "Sunrise 06:10     Sunset 18:20\nWeather here is made by the game.", 14, Style.DIM); main.herald.sky_page(self, v)
func _app_music() -> void:
	var v := _title("Music", "Playing: " + Tunes.title(tune) if song >= 0 else "Original music, made for this game"); if song >= 0: _btn(v, "Stop", func(): put_on(""); show_app("music"))
	_btn(v, "My music", show_app.bind("mymusic"), "Your own songs from your computer"); _text(v, "Radio", 20, Style.MARI); for id in Tunes.every(): _btn(v, Tunes.title(id), _choose.bind(id, Tunes.every()), Tunes.RADIO[id][1] if Tunes.RADIO.has(id) else "")
func _app_mymusic() -> void:
	var L := Tunes.find(true); var v := _title("My music", "%d songs" % L.size()); _text(v, "Put mp3, ogg or wav files into this folder. They stay on your computer; the game only plays them.", 15); _text(v, Tunes.folder(), 14, Style.MARI)
	_btn(v, "Open the folder", func(): OS.shell_open(Tunes.folder())); _btn(v, "Look again", show_app.bind("mymusic")); for id in L: _btn(v, Tunes.title(id), _choose.bind(id, L))
func _choose(id: String, L: Array) -> void: _next = L; put_on(id); show_app("music")
## The radio of any vehicle: the next station, then silence. The stations are those of the state you are in, and your own songs.
func radio() -> void:
	if Tunes.mine.is_empty(): Tunes.find()
	var L := Tunes.stations(World.P.head.state if World.P else ""); _next = L; var i := L.find(tune) if song >= 0 else -1; put_on(L[i + 1] if i + 1 < L.size() else ""); if song < 0: GameState.toast.emit("Radio", "Off")
func play(i: int) -> void: _next = Tunes.every(); put_on(_next[i] if i >= 0 else "")
func put_on(id: String) -> void:
	_player.stop(); var st := Tunes.load_(id) if id != "" else null; tune = id if st else ""; song = maxi(0, _next.find(id)) if st else -1
	if st: _player.stream = st; _player.play(); tunes.announce(id, main.hud.map)
	elif id != "": GameState.toast.emit("This file cannot be played", id.get_file())
func _song_over() -> void:
	if song < 0 or _next.is_empty(): return
	if Tunes.RADIO.has(tune) or tune.is_absolute_path() or tune.begins_with("song"): put_on(_next[(_next.find(tune) + 1) % _next.size()])
	else: _player.play()

# --- camera and photos ----------------------------------------------------------------
func _finder(yes: bool) -> void:
	shooting = yes; _find.visible = yes; var P: Player = main.player
	if yes and (P.vehicle or P.air): shooting = false; _find.hide(); app = ""; show_app(""); GameState.toast.emit("Get out first", "The camera needs both hands."); return
	if yes: GameInput.enabled = true; if not Touch.on: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_aim()
	if not yes: GameInput.enabled = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; P.cam.follow_player(); P._emote = "scroll"; P.rig.hold("phone"); P.cam.yaw = P.heading + PI
func _aim() -> void:
	var P: Player = main.player; if not shooting: return
	P._emote = "selfie" if selfie else ""; P.rig.hold("phone" if selfie else ""); P.cam._want = 1.15 if selfie else 0.4; P.cam._height = 1.55; P.cam.yaw = P.heading + (-0.42 if selfie else PI); P.cam.pitch = 0.02
func _shoot_keys() -> void:
	var P: Player = main.player; if selfie: P._emote = "selfie"
	if _busy: return
	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("phone"): _finder(false); show_app("")
	elif GameInput.just("vehicle"): selfie = not selfie; _aim()
	elif GameInput.just("interact") or GameInput.just("punch") or GameInput.just("jump"): snap()
	_find.queue_redraw()
func _draw_finder() -> void:
	if _busy: return
	var s := _find.size; var c := Color(1, 1, 1, 0.8); for x in [0.2, 0.8]: for y in [0.14, 0.82]: var p := Vector2(s.x * x, s.y * y); var a := Vector2(26 if x < 0.5 else -26, 0); var b := Vector2(0, 26 if y < 0.5 else -26); _find.draw_line(p, p + a, c, 3); _find.draw_line(p, p + b, c, 3)
	var t := Touch.say("[E]  Take the photo      [F]  %s      [TAB]  Back" % ("Main camera" if selfie else "Selfie")); var f := Style.font(false, 700); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x; _find.draw_rect(Rect2(s.x / 2 - w / 2 - 16, s.y - 62, w + 32, 38), Color(0, 0, 0, 0.6)); _find.draw_string(f, Vector2(s.x / 2 - w / 2, s.y - 36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
func snap() -> String:
	_busy = true; _find.queue_redraw(); main.hud.hide(); var vp := get_viewport(); var was := vp.scaling_3d_scale; var px: int = Goods.ITEMS[GameState.worn.get("phone", "phone_a")].px; if not Web.on(): vp.scaling_3d_scale = {720: 1.0, 1080: 1.2, 1440: 1.5, 2160: 2.0}[px]
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); vp.scaling_3d_scale = was; main.hud.show(); if px == 720 and im.get_height() > 720: im.resize(im.get_width() * 720 / im.get_height(), 720, Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(PHOTOS); var n := PHOTOS + "%s_%d.jpg" % [World.P.id, int(Time.get_unix_time_from_system())]; im.save_jpg(n, 0.92); _flash.color.a = 0.9; Sfx.play("click", -2, 0.7); _busy = false; GameState.count("photo"); Album.keep(n.get_file(), main); main.contest.photo_taken(); GameState.toast.emit("Photo saved", "See it in Photos on your phone."); return n
var _pic := ""
func _app_pics() -> void:
	var v := _title("Photos"); var fs := DirAccess.get_files_at(PHOTOS) if DirAccess.dir_exists_absolute(PHOTOS) else PackedStringArray(); var l := Array(fs).filter(func(f): return f.ends_with(".jpg")); l.reverse()
	if not Web.on() and DirAccess.dir_exists_absolute(Recorder.DIR): _btn(v, "Open the films (F9 makes one)", func(): OS.shell_open(ProjectSettings.globalize_path(Recorder.DIR)))
	if _pic != "" and FileAccess.file_exists(PHOTOS + _pic):
		var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(Image.load_from_file(PHOTOS + _pic)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(W - 60, 200); v.add_child(t); _text(v, Place.index().get(_pic.get_slice("_", 0), {"name": ""}).name, 15); if Album.of(_pic).size() > 0: _text(v, Album.text(_pic), 14)
		_btn(v, "All photos", func(): _pic = ""; show_app("pics")); if not Web.on(): _btn(v, "Open the folder", func(): OS.shell_open(ProjectSettings.globalize_path(PHOTOS)))
		_btn(v, "Delete this photo", func(): DirAccess.remove_absolute(PHOTOS + _pic); _pic = ""; show_app("pics")); return
	if l.is_empty(): _text(v, "No photos yet. Open the camera."); return
	_btn(v, "Look back", func(): _pic = Album.pick(l); show_app("pics"), "A photo from another day, with who was there")
	var g := GridContainer.new(); g.columns = 2; v.add_child(g); for f in l.slice(0, 12):
		var im := Image.load_from_file(PHOTOS + f); if im == null: continue
		im.resize(134, 76); var b := TextureButton.new(); b.texture_normal = ImageTexture.create_from_image(im); b.pressed.connect(func(): _pic = f; show_app("pics")); g.add_child(b)

# --- a small game -------------------------------------------------------------------------
var _sn: Array = []; var _sd := Vector2i.RIGHT; var _sq := Vector2i.RIGHT; var _sf := Vector2i(9, 4); var _st := 0.0; var _sc: Control; var _sbest := 0
func _app_snake() -> void:
	_sn = [Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8)]; _sd = Vector2i.RIGHT; _sq = _sd; _st = 0; _page.add_child(Style.label("Snake", 28, Style.MARI, true, 800)); _sc = Control.new(); _sc.custom_minimum_size = Vector2(290, 420); _page.add_child(_sc); _sc.draw.connect(_draw_snake); _sc.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: var d: Vector2 = e.position - (Vector2(_sn[0]) + Vector2(0.5, 0.5)) * 19; _turn(Vector2i(int(signf(d.x)), 0) if _sd.x == 0 else Vector2i(0, int(signf(d.y)))))
func _turn(d: Vector2i) -> void: if d != Vector2i.ZERO and d != -_sd: _sq = d
func _snake(dt: float) -> void:
	for q in [["forward", Vector2i.UP], ["back", Vector2i.DOWN], ["left", Vector2i.LEFT], ["right", Vector2i.RIGHT]]: if Input.is_action_just_pressed(q[0]): _turn(q[1])
	_st += dt; if _st < maxf(0.09, 0.22 - _sn.size() * 0.004) or not is_instance_valid(_sc): return
	_st = 0; _sd = _sq; var h: Vector2i = _sn[0] + _sd; h = Vector2i(posmod(h.x, 15), posmod(h.y, 20))
	if h in _sn: _sbest = maxi(_sbest, _sn.size() - 3); Sfx.play("fail", -14); _sn = [Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8)]; _sd = Vector2i.RIGHT; _sq = _sd
	else:
		_sn.push_front(h)
		if h == _sf:
			Sfx.play("coin", -14, 1.3)
			while _sf in _sn: _sf = Vector2i(randi() % 15, randi() % 20)
		else: _sn.pop_back()
	_sc.queue_redraw()
func _draw_snake() -> void:
	_sc.draw_rect(Rect2(0, 0, 285, 380), Color(0.62, 0.72, 0.30)); for i in _sn.size(): _sc.draw_rect(Rect2(Vector2(_sn[i]) * 19 + Vector2.ONE, Vector2(17, 17)), Color(0.10, 0.16, 0.06) if i else Color(0.02, 0.05, 0.02)); 
	_sc.draw_circle((Vector2(_sf) + Vector2(0.5, 0.5)) * 19, 8, Color(0.55, 0.10, 0.06)); _sc.draw_string(Style.font(false, 700), Vector2(2, 404), "Score %d     Best %d" % [_sn.size() - 3, _sbest], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
