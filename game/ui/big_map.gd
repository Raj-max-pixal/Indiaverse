class_name BigMap extends Control
## One map for everything: all of India, the whole Kanyakumari district, and the streets of the place you are in. Drag, wheel, click to put a pin.
signal pinned
signal state_picked(s: String)
var chosen := ""                 # the state whose districts are named
const FAC := {"dealer": ["$", Color("5a2f10")], "hide": ["Q", Color("2c3b2c")], "love": ["♥", Color("b01830")], "court": ["O", Color("b85a10")], "custom": ["♞", Color("8a4a10")], "motors": ["🚗", Color("1a2a50")], "coffee": ["☕", Color("4a2c18")], "pizza": ["P", Color("a83218")], "burger": ["B", Color("b8641a")], "cakes": ["C", Color("a8407a")], "laptops": ["L", Color("1c3c78")], "vegetables": ["V", Color("2c6a24")], "fishshop": ["F", Color("186078")], "meat": ["M", Color("8a1c1c")], "tea": ["T", Color("7a4a18")], "momo": ["N", Color("8a2a50")], "tailor": ["✂", Color("4a3a78")], "shoes": ["S", Color("b0642b")], "jewel": ["◆", Color("b8902a")], "mobile": ["☏", Color("2f6fc0")], "electric": ["E", Color("3f4fa5")], "flower": ["✿", Color("d0417a")], "gift": ["G", Color("b04a9a")], "access": ["A", Color("6a4a9a")], "books": ["B", Color("4e7a5a")], "bakery": ["C", Color("cf7a2a")], "sports": ["O", Color("2a8f9a")], "salon": ["✂", Color("8a4a7a")], "market": ["M", Color("7a9a2a")], "hospital": ["H", Color("e4432d")], "school": ["S", Color("d99a1c")], "college": ["C", Color("a8671c")], "bank": ["₹", Color("2f8f4e")], "atm": ["A", Color("2f8f4e")], "police": ["P", Color("2f4f9f")], "fire": ["F", Color("c2331f")], "govt": ["G", Color("6b5b95")], "fuel": ["O", Color("4c4c55")], "food": ["R", Color("c25a2b")], "cinema": ["V", Color("a83279")], "mall": ["M", Color("a83279")], "clothes": ["T", Color("a83279")], "grocery": ["K", Color("4e8f3a")], "hotel": ["L", Color("3c7f8f")], "pharmacy": ["+", Color("2fa06a")], "office": ["W", Color("55657a")], "library": ["B", Color("8a6a3c")], "gym": ["G", Color("b03a2e")], "radio": ["♪", Color("7a3fa0")], "club": ["D", Color("9a2f86")], "games": ["8", Color("1f7a4a")], "workshop": ["S", Color("5a6b7a")], "arms": ["!", Color("4a3a2a")], "farm": ["Y", Color("6f8f2a")], "stable": ["🐴", Color("7a4a20")], "camp": ["⛺", Color("2e5a3a")], "yard": ["♻", Color("1f6a3a")], "fishmarket": ["F", Color("2a7fa8")], "cricket": ["O", Color("3f8f4a")], "zoo": ["Z", Color("b8702a")], "stage": ["♪", Color("c23a5a")], "wedding": ["♥", Color("d0417a")], "home": ["⌂", Color("e0a020")], "rail": ["R", Color("20303f")], "metro": ["M", Color("7a3fa0")], "bus": ["B", Color("1f7f5f")], "airport": ["✈", Color("1f6fb5")], "ferry": ["F", Color("1f7fa0")]}
var main: Node
var at := Vector2.ZERO           # map km in the middle of the view
var z := 60.0                    # pixels per map km
var only_own := false            # show only what the game made itself
var pin := Vector2.INF
var pin_name := ""
var streets := MapView.new()
var over := Control.new()
var _relief: Texture2D
var _rr := Rect2()
var _drag := false
var _moved := 0.0
var _home := Vector2.ZERO        # the open place, in map km
var _sc := 1000.0                # metres per map km there
var _hits: Array = []            # [screen position, name, map km] of what is drawn, so a click can snap to it
static var _tiles := {}

func _ready() -> void:
	clip_contents = true; mouse_filter = Control.MOUSE_FILTER_STOP; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); Geo.ready(); var h: Dictionary = World.P.head
	_relief = load("res://places/india/relief.jpg"); var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://places/india/relief.json")); _rr = Rect2(j.min[0], j.min[1], j.max[0] - j.min[0], j.max[1] - j.min[1])
	_home = Geo.km(h.lat, h.lon); _sc = Geo.scale(h.lat); at = here(); streets.main = main; streets.under = true; add_child(streets); streets.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); streets.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(over); over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; over.draw.connect(_over); _sync(); resized.connect(_sync)
	add_child(mine); mine.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); mine.offset_left = -84; mine.offset_top = -92; mine.offset_right = -22; mine.offset_bottom = -30; mine.pressed.connect(func(): Sfx.play("click", -10); me())
	if GameState.pin != Vector2.INF: pin = Geo.km(GameState.pin.x, GameState.pin.y); pin_name = GameState.pin_name
func here() -> Vector2: var p: Vector3 = main.player.global_position; return _home + Vector2(p.x, p.z) / _sc
func to(k: Vector2) -> Vector2: return (k - at) * z + size / 2
func from(s: Vector2) -> Vector2: return (s - size / 2) / z + at
func metres(k: Vector2) -> Vector3: var q := (k - _home) * _sc; return Vector3(q.x, 0, q.y)
func inside(k: Vector2) -> bool: var m := metres(k); return absf(m.x) < World.P.R and absf(m.z) < World.P.R
var _fly: Tween                    # the flight that runs now: a new one stops the old one
func look_at_km(k: Vector2, zoom: float) -> void:
	if _fly: _fly.kill()
	var tw := create_tween(); _fly = tw; tw.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); var a0 := at; var z0 := z; var far := a0.distance_to(k) * minf(z0, zoom) > 2500.0; var mid := minf(minf(z0, zoom), 900.0 / maxf(a0.distance_to(k), 0.01)) if far else 0.0
	tw.tween_method(func(t: float): z = exp(lerpf(log(z0), log(zoom), t)) if not far else exp(lerpf(log(z0), log(mid), minf(t * 2, 1)) if t < 0.5 else lerpf(log(mid), log(zoom), t * 2 - 1)); at = a0.lerp(k, t if not far else smoothstep(0.3, 0.7, t)); _sync(), 0.0, 1.0, 0.45 if not far else 1.1)
func india() -> void: look_at_km(Geo.km(22.3, 82.0), size.y / 3500.0)
func district() -> void: var d: Dictionary = Geo.detail.kanyakumari; look_at_km(Vector2(d.min[0], d.min[1]) + Vector2.ONE * d.size / 2, size.y / float(d.size) * 1.02)
const CLOSE := 1350.0            # near enough to read the names of the streets
func home() -> void: look_at_km(here(), 420.0)
## Straight to where you stand, without a flight over the country.
func me(fast := false) -> void:
	if fast and _fly: _fly.kill()
	if fast: z = CLOSE; at = here(); _sync()
	else: look_at_km(here(), maxf(z, CLOSE) if z < 4000.0 else CLOSE)
## The round blue button at the lower right.
class Mine extends Button:
	func _init() -> void:
		custom_minimum_size = Vector2(62, 62); focus_mode = Control.FOCUS_NONE; tooltip_text = "Where am I?  [C]"; mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		var c := size / 2; var w := Color.WHITE; draw_circle(c + Vector2(0, 2), 30, Color(0, 0, 0, 0.35)); draw_circle(c, 29, w); draw_circle(c, 26.5, Signs.BLUE.lightened(0.15) if is_hovered() else Signs.BLUE)
		draw_arc(c, 11, 0, TAU, 32, w, 3.0, true); draw_circle(c, 5, w); for k in 4: var d := Vector2(0, -1).rotated(k * PI / 2); draw_line(c + d * 11, c + d * 18, w, 3.0, true)
var mine := Mine.new()
func zoom_by(k: float, m := Vector2.INF) -> void: var c := size / 2 if m == Vector2.INF else m; var q := from(c); z = clampf(z * k, size.y / 4600.0, 6000.0); at = q - (c - size / 2) / z; _sync()
func _sync() -> void:
	at = at.clamp(_rr.position, _rr.end); streets.visible = z > 55 and Rect2(Vector2.ZERO, size).intersects(_square(World.P.head)); streets.at = (at - _home) * _sc; streets.zoom = z / _sc; streets.queue_redraw(); queue_redraw(); over.queue_redraw()
func _square(h: Dictionary) -> Rect2: var c := Geo.km(h.lat, h.lon); var r: float = h.R / Geo.scale(h.lat); return Rect2(to(c - Vector2.ONE * r), Vector2.ONE * 2 * r * z)
func set_pin(k: Vector2, n := "") -> void:
	pin = k; if n == "":
		if inside(k): n = World.P.street_name(metres(k))
		else: var t := Geo.nearest_town(k); n = Geo.names[t[0]] if t[0] >= 0 and t[1] < 12 else "%.4f° N, %.4f° E" % [Geo.latlon(k).x, Geo.latlon(k).y]
	pin_name = n; GameState.pin = Geo.latlon(k); GameState.pin_name = n; over.queue_redraw(); pinned.emit()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _drag = true; _moved = 0; grab_focus()
			else:
				_drag = false; if _moved < 6:
					var b: Array = []; for q in _hits: if q[0].distance_to(e.position) < 13 and (b.is_empty() or q[0].distance_to(e.position) < b[0].distance_to(e.position)): b = q
					var st: String = "" if b.size() > 2 else (Geo.region(from(e.position))[0] if z < 1.3 else ""); if b.size() > 3: st = b[1]
					if st != "": Sfx.play("click", -10); state_picked.emit(st); accept_event(); return
					Sfx.play("click", -10); if b.is_empty(): set_pin(from(e.position))
					else: set_pin(b[2], b[1])
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: zoom_by(1.22 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.82, e.position)
		accept_event()
	elif e is InputEventMouseMotion and _drag: at -= e.relative / z; _moved += e.relative.length(); _sync()
	elif e is InputEventMagnifyGesture: zoom_by(e.factor, e.position)
	elif e is InputEventPanGesture: at += e.delta * 12 / z; _sync()
func _lines(p: PackedVector2Array, c: Color, w: float) -> void: draw_set_transform(size / 2 - at * z, 0, Vector2.ONE * z); draw_multiline(p, c, w / z); draw_set_transform(Vector2.ZERO)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("123e62")); draw_texture_rect(_relief, Rect2(to(_rr.position), _rr.size * z), false); var view := Rect2(Vector2.ZERO, size); draw_rect(view, Color(Style.INK, clampf((z - 8) / 80.0, 0.0, 0.3)))
	if z > 0.7: _lines(Geo.district_lines, Color(0.25, 0.12, 0.10, clampf(z - 0.6, 0.1, 0.4)), 1.0)
	for id in Geo.detail:
		var d: Dictionary = Geo.detail[id]; var n := int(d.n); var s: float = d.size / n; if z < 1.2: continue
		for i in n:
			for j in n:
				var r := Rect2(to(Vector2(d.min[0], d.min[1]) + Vector2(i, j) * s), Vector2.ONE * (s * z + 0.5)); if not r.intersects(view): continue
				var k := "%s_%d_%d" % [id, i, j]; if not _tiles.has(k): _tiles[k] = load("res://places/india/%s.jpg" % k)
				draw_texture_rect(_tiles[k], r, false)
	_lines(Geo.state_lines, Color(0.30, 0.08, 0.10, 0.85), 2.0 if z > 0.6 else 1.4)
	for id in Place.index():
		var h: Dictionary = Place.index()[id]; var r := _square(h); if not r.intersects(view) or r.size.x < 26: continue
		if not (id == World.P.id and streets.visible): draw_texture_rect(Place.picture(id), r, false)
		draw_rect(r, Style.MARI, false, 2.0)
func _name(f: Font, s: Vector2, t: String, fs: int, c: Color, taken: Array[Rect2], centre := false, force := false) -> bool:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var o := s + (Vector2(-w / 2, fs * 0.35) if centre else Vector2(9, fs * 0.35)); var r := Rect2(o - Vector2(3, fs), Vector2(w + 6, fs + 7)); if not force: for q in taken: if q.intersects(r): return false
	taken.append(r); over.draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(Style.INK, 0.92)); over.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c); return true
func _badge(s: Vector2, t: String, big := false) -> void:
	var r := 13.0 if big else 11.0; over.draw_circle(s, r + 1.5, Color(0, 0, 0, 0.30)); over.draw_circle(s, r, Color.WHITE); if Signs.has(t): over.draw_texture_rect(Signs.pic(t), Rect2(s - Vector2.ONE * r * 0.78, Vector2.ONE * r * 1.56), false); return
	var q: Array = FAC[t]; over.draw_circle(s, r - 2, q[1]); var f := Style.font(false, 800)
	if t == "airport": _plane(s, r / 10.0, 0.0, Style.CREAM); return
	var w := f.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; over.draw_string(f, s + Vector2(-w / 2, 4.6), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.CREAM)
func _plane(s: Vector2, k: float, a: float, c: Color) -> void:
	var pts := PackedVector2Array(); var half := [[0, -7.5], [1.2, -5], [1.2, -2], [7.5, 2.2], [7.5, 3.8], [1.2, 1.8], [1.0, 5], [3, 6.6], [3, 7.8], [0, 7.0]]
	for p in half: pts.append(s + Vector2(p[0], p[1]).rotated(a) * k)
	for i in range(half.size() - 2, 0, -1): pts.append(s + Vector2(-half[i][0], half[i][1]).rotated(a) * k)
	over.draw_colored_polygon(pts, c)
const SITES := {"cycles": "Cycle hire", "exercise": "Morning exercise", "stop": "Bus stop", "park": "Park", "beach": "Beach", "temple": "Temple", "church": "Church", "mosque": "Mosque", "sight": "Sight", "farm": "Paddy farm", "fishmarket": "Fish market", "cricket": "Playground", "zoo": "Zoo", "stage": "Concert stage", "wedding": "Wedding", "club": "Club", "stable": "Riding school", "camp": "Camp and climbing", "yard": "Recycling yard", "love": "Love plaza", "court": "Basketball", "cart": "Food cart", "shed": "Old motorbike", "shoot": "Film shooting", "colony": "Housing colony", "haul": "Night lorry loads", "auction": "Auction yard", "palace": "People's Hall", "broker": "Property dealer", "bazaar": "Market lane", "terminus": "Central bus station"}
func _open_air() -> Array: return main.fair.sites.map(func(s): return {"t": s.kind, "n": SITES.get(s.kind, Customs.NAME.get(main.customs.what, "Playground")) if s.kind != "custom" or main.customs.what != "" else "Meadow", "p": [s.position.x, s.position.y, s.position.z]}) + main.shade.signs() + ([{"t": "exercise", "n": "Morning exercise", "p": [main.morning.site.position.x, 0.0, main.morning.site.position.z]}] if is_instance_valid(main.morning.site) else []) + World.P.head.get("pois", []).filter(func(q): return q[3] in ["park", "beach", "temple", "church", "mosque"]).map(func(q): return {"t": q[3], "n": q[2], "p": [q[0], 0.0, q[1]]})
func _over() -> void:
	var view := Rect2(Vector2(-10, -10), size + Vector2(20, 20)); var taken: Array[Rect2] = []; var f := Style.font(false, 700); _hits.clear(); var lo := from(Vector2.ZERO); var hi := from(size); var ix := Place.index()
	var gp: PackedVector3Array = main.way; if gp.size() > 1 and streets.visible: var pts := PackedVector2Array(); for q in gp: pts.append(to(_home + Vector2(q.x, q.z) / _sc)); over.draw_polyline(pts, Signs.EDGE, 9, true); over.draw_polyline(pts, Color("4c9bff"), 6, true)
	if streets.visible and z > 90:      # what the game made itself comes first and larger
		for q in OwnPlaces.list(World.P):
			var k := _home + Vector2(q.p[0], q.p[2]) / _sc; var s := to(k); if not view.has_point(s): continue
			var big := 17.0 if q.t == "mall" else 14.0; if z < 260: big *= 0.75
			taken.append(Rect2(s - Vector2.ONE * big, Vector2.ONE * big * 2)); Signs.own(over, s, q.t, big); _hits.append([s, q.n, k]); if z > 420: _name(f, s + Vector2(big - 2, 0), q.n, 15, Color("ffe27a"), taken)
	if streets.visible and z > 260 and not only_own:
		for q in World.P.head.get("facilities", []) + main.life.homes() + _open_air():
			if q is Dictionary and q.get("own", false): continue
			if not FAC.has(q.t) and not Signs.has(q.t) or q.t == "atm" and z < 900: continue
			var k := _home + Vector2(q.p[0], q.p[2]) / _sc; var s := to(k); if not view.has_point(s): continue
			var r := Rect2(s - Vector2(11, 11), Vector2(22, 22)); if taken.any(func(o): return o.intersects(r)): continue
			var n: String = q.n if q.n != "" else Life.TITLE.get(q.t, q.t.capitalize()); taken.append(r); _badge(s, q.t); _hits.append([s, n, k]); if q.n != "" and (z > 420 or q.t in ["rail", "bus", "airport", "metro"]): _name(f, s + Vector2(4, 0), q.n, 14, Style.CREAM, taken)
	if z < 0.7:      # the states, in words
		for st in Atlas.states().filter(func(x): return x.length() < 28 and x != "Chandigarh"):
			var q: Array = Atlas.middle(st); var s := to(q[0]); if not view.has_point(s): continue
			if _name(Style.font(true, 800), s, st, 21 if st in Atlas.SOUTH else 17, Style.MARI if st == chosen else Style.CREAM, taken, true): _hits.append([s, st, q[0], "state"])
	elif chosen != "" and z < 14:
		for d in Atlas.districts(chosen): var q: Vector2 = Atlas.districts(chosen)[d]; var s := to(q); if view.has_point(s): _name(Style.font(true, 700), s, d, 15, Color(Style.MARI, 0.8), taken, true)
	for id in ix:                                        # places that are built, always on top
		var h: Dictionary = ix[id]; var r := _square(h); if not r.intersects(view) or r.size.x > 1500: continue
		var k := Geo.km(h.lat, h.lon); var s := to(k); if r.size.x < 26: over.draw_circle(s, 6, Style.INK); over.draw_circle(s, 4.5, Style.MARI); _hits.append([s, h.name, k])
		if z > 0.9 or id in ["kanyakumari", "nagercoil", "chennai", "delhi", "mumbai", "bengaluru", "hyderabad", "kochi", "visakhapatnam", "agra", World.P.id]: _name(Style.font(true, 700), (s if r.size.x < 26 else Vector2(clampf(s.x, 90, size.x - 90), maxf(r.position.y - 9, 14))), h.name, 17, Style.MARI, taken, r.size.x >= 26)
	if z > 0.55:                                         # stations and airports
		var lim := 0 if z < 9 else (1 if z < 24 else 3)
		Geo.each(lo, hi, true, func(i): return _hub(i, lim, f, taken, view))
	var span := maxi((hi - lo).length(), 1); var most: int = 0 if z < 0.75 else (1 if z < 7 else (2 if z < 40 else 3)); var cnt := [0]
	if span < 2300: Geo.each(lo, hi, false, func(i): return _town(i, most, f, taken, view, cnt))
	else: for i in 120: _town(i, 0, f, taken, view, cnt)
	if pin != Vector2.INF:
		var s := to(pin); var a := here(); if not inside(pin): over.draw_dashed_line(to(a), s, Color(Style.CREAM, 0.8), 2.0, 9.0)
		if absf(s.x) + absf(s.y) < 20000.0: Signs.pin(over, s, 13.0); _name(Style.font(true, 800), s + Vector2(8, -25), pin_name, 19, Style.CREAM, taken, false, true)
	var m: Vector3 = main.missions.marker; if m != Vector3.INF: over.draw_circle(to(_home + Vector2(m.x, m.z) / _sc), 9, Style.VERM, false, 3)
	var c := to(here()); var fly: bool = main.player.vehicle is Aeroplane; if fly: over.draw_circle(c, 11, Style.INK); over.draw_circle(c, 9, Style.CREAM); _plane(c, 1.0, PI - main.player.vehicle.rotation.y, Style.VERM)
	else: Signs.me(over, c, PI - main.player.heading)
	var bar := 120.0; var real := bar / z * _sc / 1000.0; var step := pow(10, floorf(log(real) / log(10))); step *= 5.0 if real / step >= 5 else (2.0 if real / step >= 2 else 1.0); var w := bar * step / real; var o := Vector2(20, size.y - 20); over.draw_line(o, o + Vector2(w, 0), Style.INK, 7); over.draw_line(o, o + Vector2(w, 0), Style.CREAM, 3); _name(f, o + Vector2(w, 0), "%d km" % step if step >= 1 else "%d m" % (step * 1000), 15, Style.CREAM, taken, false, true)
func _hub(i: int, lim: int, f: Font, taken: Array[Rect2], view: Rect2) -> bool:
	if Geo.hk[i] > lim: return false
	var s := to(Geo.hv[i]); if not view.has_point(s) or z > 260 and inside(Geo.hv[i]): return true
	var r := Rect2(s - Vector2(9, 9), Vector2(18, 18)); for q in taken: if q.intersects(r): return true
	taken.append(r); _badge(s, Geo.HUB[Geo.hk[i]]); _hits.append([s, Geo.hubs[i], Geo.hv[i]]); if z > (3.0 if Geo.hk[i] == 0 else 22.0): _name(f, s + Vector2(4, 0), Geo.hubs[i], 13, Color("cfe6ff"), taken)
	return true
func _town(i: int, most: int, f: Font, taken: Array[Rect2], view: Rect2, cnt: Array) -> bool:
	var k := Geo.pk[i]; if k > most or cnt[0] > 260: return false
	var s := to(Geo.pv[i]); if not view.has_point(s) or z > 900: return true
	if _name(f, s, Geo.names[i], [17, 15, 13, 12][k], [Style.CREAM, Style.CREAM, Color("e9dcc8"), Color("d8cab8")][k], taken): cnt[0] += 1; over.draw_circle(s, 4 if k < 2 else 3, Style.INK); over.draw_circle(s, 2.6 if k < 2 else 1.8, Style.CREAM); _hits.append([s, Geo.names[i], Geo.pv[i]])
	return true
