class_name Compass extends Node3D
## The way to a mark: a blue line that shortens as you go, a new way when you leave it, the next turn in metres, and an end:
## when you are there, the line and the red pin go away. Also the search for kinds of places, and the picture signs above their doors.
var main: Node
var to := Vector3.INF            # where it goes
var name_ := ""
var left := 0.0                  # metres still to go
var turn := ""                   # the next turn in words, "" without one
var turn_in := 0.0
var turn_a := 0.0                # > 0 right
var mins := 0.0
var _mine := PackedVector3Array()
var _t := 0.0
var _off := 0.0
var _card := Control.new()
var _signs: Array[Sprite3D] = []
var _st := 0.0
var _pace := 0.0
func _ready() -> void:
	main.hud._put(_card, 0, 0, 24, 236, 330, 66); _card.draw.connect(_draw_card); _card.hide()
	for i in 10:
		var s := Sprite3D.new(); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.shaded = false; s.pixel_size = 0.0135; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; s.visibility_range_end = 130; s.visibility_range_end_margin = 12; s.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; s.hide(); add_child(s); _signs.append(s)
func on() -> bool: return to != Vector3.INF
func here() -> Vector3: return main.life.out_at if main.life.room and main.life.out_at is Vector3 and main.life.out_at != Vector3.ZERO else main.player.global_position
## Go to p. Marks it with the red pin and draws the way.
func go(p: Vector3, n: String, pin := true) -> bool:
	p.y = World.P.height(p.x, p.z) + 0.25; if pin: GameState.pin = World.P.latlon(p); GameState.pin_name = n
	var w := _route(here(), p); if w.size() < 2: stop(false); return false
	to = p; name_ = n; main.way = w; _mine = w; _off = 0.0; _t = 0.0; _step(); return true
func _route(a: Vector3, b: Vector3) -> PackedVector3Array:
	var w := World.P.route(a, b); if w.size() < 2 and a.distance_to(b) < 90.0: w = PackedVector3Array([a, b])
	return w
func stop(unpin := true) -> void:
	to = Vector3.INF; name_ = ""; left = 0.0; turn = ""; main.way = PackedVector3Array(); _mine = PackedVector3Array(); _card.hide()
	if unpin and World.P and GameState.pin != Vector2.INF and Place.at_latlon(GameState.pin) == World.P.id: GameState.pin = Vector2.INF; GameState.pin_name = ""
func leave_place() -> void: to = Vector3.INF; _mine = PackedVector3Array(); _card.hide(); for s in _signs: s.hide()
func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: _card.hide(); return
	_st -= dt; if _st <= 0: _st = 0.6; _show_signs()
	_t -= dt; if _t > 0: return
	_t = 0.25; _step()
func _step() -> void:
	# somebody else drew a way (a job, a person you asked): lead along that one too
	if main.way.size() < 2: if on() or _mine.size() > 0: to = Vector3.INF; _mine = PackedVector3Array(); _card.hide()
	if main.way.size() < 2: _by_foot(); return
	if _mine.is_empty() or main.way[-1] != _mine[-1]: to = main.way[-1]; name_ = ""; _off = 0.0
	var p := here(); var w: PackedVector3Array = main.way
	if main.race.active() or main.fly.on or main.player.air or main.living.get("outdoors") == null and main.outdoors.trek.size() > 0: _mine = w; _card.hide(); return
	if _flat(p, to) < 11.0 or _flat(p, w[-1]) < (18.0 if main.player.vehicle else 12.0): _arrived(); return
	# where on the line are you
	var bd := INF; var bi := 0; var bp := w[0]
	for i in w.size() - 1:
		var a := Vector2(w[i].x, w[i].z); var b := Vector2(w[i + 1].x, w[i + 1].z); var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b); var d := q.distance_to(Vector2(p.x, p.z)) + i * 0.02
		if d < bd: bd = d; bi = i; var f := a.distance_to(q) / maxf(a.distance_to(b), 0.01); bp = w[i].lerp(w[i + 1], f)
	_off = _off + 0.25 if bd > 32.0 else 0.0
	if _off > 1.5: _off = 0.0; var n := _route(p, to); if n.size() > 1: if _flat(n[-1], w[-1]) < 60.0: n.append(w[-1]) if n[-1] != w[-1] else null; w = n; bi = 0; bp = n[0]
	if bi > 0 or _flat(bp, w[0]) > 2.0: var cut := PackedVector3Array([bp]); cut.append_array(w.slice(bi + 1)); if cut.size() > 1: w = cut
	main.way = w; _mine = w; left = _flat(p, w[0]); for i in range(1, w.size()): left += _flat(w[i], w[i - 1])
	var v: Vehicle = main.player.vehicle; var pace := maxf(absf(v.speed), 8.0) if v else 3.2; _pace = pace if _pace <= 0 else lerpf(_pace, pace, 0.08); mins = left / _pace / 60.0; _next(w); _show()
func _by_foot() -> void:      # a mark without a way: it goes away too when you stand on it
	if GameState.pin == Vector2.INF or Place.at_latlon(GameState.pin) != World.P.id or main.fly.on or main.player.air: return
	if _flat(here(), World.P.from_latlon(GameState.pin)) < 9.0: var n := GameState.pin_name; stop(); GameState.toast.emit("You are there", n)
func _arrived() -> void:
	var n := name_ if name_ != "" else World.place_name(main.player.global_position); var mine := name_ != ""; stop(mine); Sfx.play("coin", -10); GameState.toast.emit("You have arrived", n)
func _next(w: PackedVector3Array) -> void:
	turn = ""; turn_in = 0.0; turn_a = 0.0; var run := _flat(here(), w[0]); var i := 1
	while i < w.size() - 1:
		run += _flat(w[i], w[i - 1]); var j := i; var ahead := 0.0
		while j < w.size() - 1 and ahead < 9: ahead += _flat(w[j + 1], w[j]); j += 1
		var u := w[i] - w[i - 1]; var v := w[j] - w[i]; var a := Vector2(u.x, u.z).angle_to(Vector2(v.x, v.z))
		if absf(a) > 0.7 and Vector2(v.x, v.z).length() > 4 and (absf(a) < 2.4 or run > 12.0):
			var st := World.P.street_name(w[mini(j + 1, w.size() - 1)]); turn = ("Turn %s" % ("right" if a > 0 else "left") if absf(a) < 2.4 else "Turn around") + (" into " + st if st != World.P.head.area and st != "" else ""); turn_in = run; turn_a = a; return
		i += 1
static func dist(m: float) -> String: return "%d m" % (roundi(m / 10.0) * 10 if m >= 50 else maxi(1, roundi(m))) if m < 950 else "%.1f km" % (m / 1000.0)
static func time(m: float) -> String: return "under 1 min" if m < 1.0 else "%d min" % ceili(m)
func _show() -> void:
	var busy: bool = main.player.air != null or main.race.active() or main.player.vehicle is Aeroplane or main.life.room != null
	_card.visible = not busy; _card.queue_redraw()
func _draw_card() -> void:
	var c := _card; var f := Style.font(false, 800); var g := Style.font(false, 600); c.draw_style_box(Style.box(Color("0f6b3c"), 10, 0), Rect2(0, 0, 330, 66)); var o := Vector2(34, 33); var w := Color.WHITE
	if turn == "": c.draw_line(o + Vector2(0, 17), o + Vector2(0, -8), w, 5); c.draw_colored_polygon(PackedVector2Array([o + Vector2(-10, -6), o + Vector2(0, -20), o + Vector2(10, -6)]), w)
	else: var s := 1.0 if turn_a > 0 else -1.0; c.draw_polyline(PackedVector2Array([o + Vector2(-6 * s, 18), o + Vector2(-6 * s, -5), o + Vector2(6 * s, -5)]), w, 5); c.draw_colored_polygon(PackedVector2Array([o + Vector2(5 * s, -15), o + Vector2(19 * s, -5), o + Vector2(5 * s, 5)]), w)
	c.draw_string(f, Vector2(68, 29), dist(turn_in) if turn != "" else "Straight on", HORIZONTAL_ALIGNMENT_LEFT, 120, 24, w); c.draw_string(g, Vector2(68, 52), turn if turn != "" else "to the end of the line", HORIZONTAL_ALIGNMENT_LEFT, 254, 15, Color(1, 1, 1, 0.92))
	var t := "%s  ·  %s" % [dist(left), time(mins)]; c.draw_string(f, Vector2(170, 28), t, HORIZONTAL_ALIGNMENT_RIGHT, 150, 15, Color("bfe8ff"))
# --- finding a kind of place ---------------------------------------------------------
const WORDS := {"lake": "lake side water pond beach", "garage": "garage drive-in workshop repair paint tuning wheels", "vyard": "yard sell stolen vehicle car bike", "hospital": "hospital doctor clinic nurse medical emergency ambulance", "pharmacy": "pharmacy medical medicine tablet chemist", "school": "school", "college": "college university study", "bank": "bank money loan", "atm": "atm cash money", "police": "police station law", "fire": "fire station", "govt": "government office licence rto post", "fuel": "petrol fuel diesel bunk gas pump", "food": "food restaurant hotel meals biryani mess eat dosa", "cinema": "cinema theatre movie film", "mall": "mall shopping", "clothes": "clothes dress textile saree shirt shop", "grocery": "grocery supermarket provision vegetables market shop pet food milk", "hotel": "hotel lodge room stay", "library": "library books", "gym": "gym exercise fitness", "club": "club dance party", "games": "games arcade", "workshop": "workshop mechanic garage repair puncture", "arms": "gun arms bullet weapon shop", "dealer": "dealer illegal secret black market", "hide": "drug den illegal hideout gang", "gang": "gang illegal rowdy", "motors": "showroom bike car vehicle buy", "coffee": "coffee cafe", "pizza": "pizza", "burger": "burger", "cakes": "cake", "laptops": "laptop computer", "vegetables": "vegetable fruit market shop", "fishshop": "fish shop", "meat": "meat chicken mutton", "tea": "tea chai stall", "momo": "momo snack chaat", "tailor": "tailor stitch", "shoes": "shoes footwear", "jewel": "jewel gold", "mobile": "mobile phone shop", "electric": "electronics tv", "flower": "flower garland", "gift": "gift toy", "access": "bag watch glasses", "books": "book shop", "bakery": "bakery sweets", "sports": "sports cricket bat", "salon": "salon barber haircut parlour", "market": "market santhai fruit spices", "farm": "farm paddy job", "fishmarket": "fish market sell", "cricket": "playground cricket ground exercise", "zoo": "zoo animals", "stage": "concert stage music", "wedding": "wedding marriage kalyanam free meal", "stable": "horse riding", "camp": "camp climbing trek", "yard": "recycling scrap", "home": "home house rent my", "rail": "railway train station", "metro": "metro station", "bus": "bus stand station", "airport": "airport flight plane", "ferry": "ferry boat jetty", "park": "park garden walk exercise", "beach": "beach sea sand fish swim", "temple": "temple kovil", "church": "church", "mosque": "mosque masjid dargah", "stop": "bus stop", "custom": "festival market", "office": "office job work", "haul": "lorry load truck night job", "shoot": "film shooting actor camera", "love": "love plaza sign selfie", "court": "basketball court", "cart": "food cart stall kitchen", "shed": "old motorbike bike repair shed", "exercise": "exercise yoga morning gym fitness walk", "radio": "radio station fm", "sight": "sight monument famous tourist"}
## Everything on this map as [kind, name, place]. Built once for a place, the changing part on top.
var _all: Array = []
var _for := ""
func places() -> Array:
	var P := World.P; if P == null: return []
	if _for != P.id:
		_for = P.id; _all = []
		for f in main.life.facilities(): _all.append([f.t, Life.title(f), Life.front(f)] + ([true] if f.get("own", false) else []))
		for q in OwnPlaces.list(P): if not q.t in ["mall", "cinema", "dealer"]: _all.append([q.t, q.n, Vector3(q.p[0], 0, q.p[2]), true])
		for q in P.head.get("pois", []): _all.append([q[3] if Signs.has(q[3]) else "sight", q[2], Vector3(q[0], 0, q[1])])
		for s in P.head.get("stops", []): _all.append(["stop", s[4], Vector3(s[0], 0, s[2])])
	var o := _all.duplicate(); for f in main.life.homes(): o.append(["home", "My home" if main.life.is_mine(f) else "House to rent", Life.front(f)])
	for s in main.fair.sites: if is_instance_valid(s): var n: String = BigMap.SITES.get(s.kind, Customs.NAME.get(main.customs.what, "Playground")); o.append([s.kind, n, s.global_position])
	if is_instance_valid(main.haul.boss): o.append(["haul", "Night lorry loads", main.haul.boss.global_position])
	if is_instance_valid(main.morning.site): o.append(["exercise", "Morning exercise", main.morning.site.global_position])
	for q in main.shade.signs(): o.append(["hide", q.n, Vector3(q.p[0], 0, q.p[2])])
	for q in main.identity.made: o.append(["market" if q[0] == "bazaar" else "office", q[2], q[1].global_position])
	return o
## The closest first: [kind, name, place, metres].
func find(t: String, most := 12) -> Array:
	t = t.strip_edges().to_lower(); if t.length() < 2: return []
	var p := here(); var a := []; var L := places(); var ks := {}
	for k in WORDS: for w in WORDS[k].split(" "): if w.begins_with(t) or t.length() > 3 and t.begins_with(w) and w.length() > 3 or t.contains(" ") and t.split(" ").has(w) and not w in ["shop", "station", "market"]: ks[k] = 0.0 if WORDS[k].begins_with(t) or t.begins_with(k) or w == t else 1.0; break
	for k in Life.TITLE: if Life.TITLE[k].to_lower().contains(t): ks[k] = 0.0
	if t.contains("mall"): ks = {"mall": 0.0}
	for q in L:
		var n: String = q[1].to_lower(); var by := n.contains(t); if not by and not ks.has(q[0]): continue
		var d := _flat(p, q[2]); a.append([q[0], q[1], q[2], d, d + (0.0 if by or ks[q[0]] == 0.0 else 600.0)])
	a.sort_custom(func(x, y): return x[4] < y[4]); return a.slice(0, most)
# --- pictures above the doors ----------------------------------------------------------
const MAIN := ["exercise", "stop", "hospital", "police", "fire", "bank", "fuel", "hide", "gang", "dealer", "arms", "park", "beach", "bus", "rail", "metro", "airport", "ferry", "school", "college", "cinema", "mall", "market", "hotel", "gym", "wedding", "zoo", "stage", "cricket", "farm", "fishmarket", "camp", "stable", "club", "games", "grocery", "food", "govt", "temple", "church", "mosque", "motors", "workshop", "pharmacy"]
var close: Array = []             # places around you for the small map: [kind, place, ours]
const SMALL := ["hospital", "pharmacy", "police", "fire", "bank", "atm", "fuel", "food", "tea", "coffee", "pizza", "burger", "grocery", "vegetables", "clothes", "shoes", "mobile", "electric", "bakery", "hotel", "mall", "cinema", "gym", "school", "college", "govt", "park", "beach", "temple", "church", "mosque", "bus", "rail", "metro", "airport", "ferry", "stop", "motors", "workshop", "dealer", "arms", "market", "salon", "books", "jewel", "meat", "fishshop", "wedding", "zoo", "club", "games", "tailor", "momo", "cakes"]
func _look_round() -> void:
	close.clear(); if World.P == null: return
	var p := here() if not main.fly.on else (main.fly.spot as Vector3); var a := []
	for q in places():
		var ours: bool = q.size() > 3; var d := _flat(p, q[2]); if d > (900.0 if ours and q[0] == "mall" else (320.0 if ours else 125.0)) or not ours and not q[0] in SMALL: continue
		a.append([d - (1000.0 if ours else 0.0) + (60.0 if q[0] in ["stop", "atm"] else 0.0), q[0], q[2], ours])
	a.sort_custom(func(x, y): return x[0] < y[0]); for e in a:
		if close.size() >= 16: break
		if not close.any(func(c): return _flat(c[1], e[2]) < 15.0): close.append([e[1], e[2], e[3]])
func _show_signs() -> void:
	_look_round()
	var off: bool = not Settings.v.get("signs", true) or main.life.room != null or main.fly.on or main.race.active() or main.missions.talking(); var n := 0
	if not off:
		var p: Vector3 = main.player.global_position; var a := []
		for q in places(): if q[0] in MAIN and q.size() < 4: var d := _flat(p, q[2]); if d < 120.0: a.append([d, q])
		a.sort_custom(func(x, y): return x[0] < y[0])
		for e in a:
			if n >= _signs.size(): break
			var q: Vector3 = e[1][2]; var y := World.ground(q) + 5.4; var at := Vector3(q.x, y, q.z); var hit := false
			for i in n: if _signs[i].global_position.distance_to(at) < 3.0: hit = true
			if hit: continue
			var s := _signs[n]; s.texture = Signs.plate(e[1][0]); s.global_position = at; s.show(); n += 1
	for i in range(n, _signs.size()): _signs[i].hide()
