class_name Herald extends Node
## Three things that come to you: goods ordered to the house (a rider rings, or the parcel waits at the front door),
## warnings before rain, storm and flood, made from the weather that really comes, and the news of the town for the phone and the TV.
const LEVEL := [[0.9, "Storm"], [0.7, "Heavy rain"], [0.3, "Rain"]]
var main: Node
var _t := 0.0
var _told := -1                         # the change of weather that was told
var _wet := false
var _box: Node3D = null
var _in := false
var _rumble := 20.0
static var low := {}                    # place -> names of the lowest streets
static func parcels() -> Array: return GameState.more.get_or_add("parcels", [])
static func word(v: float) -> String:
	for q in LEVEL: if v >= q[0]: return q[1]
	return "Dry"

# --- goods to the house: {id, at, key, place, state: way|bell|door} ---------------------------------------------------
func can_home() -> bool: return not main.house.f_mine().is_empty()
func to_home(id: String) -> void:
	var q := Goods.info(id); var h := 0.7 + randf() * 0.8; parcels().append({"id": id, "at": House.clock() + h, "key": Dwell.key(main.house.f_mine()), "place": World.P.id, "state": "way"})
	Phone.msg("Shop", "Order received: %s, ₹%s. It comes to your house at about %s." % [q.n, Store.money(q.p), Times.clock((House.clock() + h) * 60.0)]); GameState.toast.emit("Ordered: " + q.n, "To your house, at about %s." % Times.clock((House.clock() + h) * 60.0))
func _due(s: String) -> Array:
	var f: Dictionary = main.house.f_mine(); if f.is_empty(): return []
	return parcels().filter(func(q): return q.place == World.P.id and q.key == Dwell.key(f) and q.state == s)
func _bring() -> void:
	var H: House = main.house; var L := _due("way").filter(func(q): return House.clock() >= float(q.at))
	if L.size() > 0:
		if H.mine():
			if H.bell.is_empty():
				H.ring("Delivery rider", "man_tee", "order", {"n": L.size()}); for q in L: q.state = "bell"
		else:
			for q in L: q.state = "door"
			_drop_note(L.size())
	if H.bell.is_empty() or H.bell.kind != "order": for q in _due("bell"): q.state = "door"
	var home: bool = H.mine(); if home and not _in and _due("door").size() > 0: take()      # you walk in and carry it along
	_in = home; _draw_box()
func _drop_note(n: int) -> void: Phone.msg("Shop", "Nobody opened. %s at your front door, beside the pots." % ("Your parcel waits" if n == 1 else "%d parcels wait" % n)); GameState.toast.emit("Parcel at your door", "The rider left it beside the pots.")
func not_opened() -> void:
	var L := _due("bell"); for q in L: q.state = "door"
	if L.size() > 0: _drop_note(L.size())
## Takes everything that waits, at the door or from the rider's hands.
func take(states := ["door"]) -> int:
	var n := []; for s in states: for q in _due(s): parcels().erase(q); Goods.give(q.id); n.append(Goods.info(q.id).n)
	if n.size() > 0: GameState.count("parcel"); Sfx.play("objective", -6); GameState.toast.emit("Unpacked: " + ", ".join(PackedStringArray(n)), "It is in My things on your phone.")
	_draw_box(); return n.size()
func _draw_box() -> void:
	var n := _due("door").size(); var f: Dictionary = main.house.f_mine(); var near: bool = n > 0 and main.life.room == null and Vector2(f.p[0] - main.player.global_position.x, f.p[2] - main.player.global_position.z).length() < 90.0
	if not near:
		if _box and is_instance_valid(_box): _box.queue_free()
		_box = null; return
	if _box and is_instance_valid(_box): return
	_box = Node3D.new(); main.add_child(_box); var b := MeshBuilder.new(); b.box("paint", Vector3(0, 0.15, 0), Vector3(0.42, 0.30, 0.34), Color(0.66, 0.47, 0.28)); b.box("paint", Vector3(0, 0.302, 0), Vector3(0.07, 0.006, 0.345), Color(0.85, 0.78, 0.62)); var m := MeshInstance3D.new(); m.mesh = b.commit(); _box.add_child(m)
	var p := Vector3.INF; for d in [2.7, -2.7, 0.8]:      # past the pots if the ground is level there, else right at the door
		p = Life.front(f, 0.5) + Vector3(cos(f.yaw), 0, -sin(f.yaw)) * d; p.y = World.ground(p); var y := World.surface(p, 1.0, 1.5); if y != INF: p.y = y
		if absf(p.y - f.p[1]) < 0.6 and not World.P.on_road(p, 0.0): break
	_box.global_position = p; _box.rotation.y = float(f.yaw) + 0.3; var s := Fair.Spot.new(); s.label = "Take your parcel"; s.f = take; _box.add_child(s)

# --- the weather, before it comes -------------------------------------------------------------------------------------
## [minutes until it changes, how much rain then]. The weather system rolls its next change ahead, so this is the truth.
func forecast() -> Array: return main.weather.ahead()
func lows() -> Array:
	if low.has(World.P.id): return low[World.P.id]
	var c: Vector3 = main.spawn_point(); var L := []; for n in World.P.npos: var p: Vector3 = World.P.npos[n]; if absf(p.x - c.x) < 900 and absf(p.z - c.z) < 900: L.append(p)
	L.sort_custom(func(a, b): return a.y < b.y); var o := []; for p in L.slice(0, 60): var s := World.place_name(p); if s != "" and not s in o: o.append(s); if o.size() >= 3: break
	low[World.P.id] = o; return o
func _warn() -> void:
	var F := forecast(); var m: float = F[0]; var to: float = F[1]; var id: int = F[2]
	if to > 0.3 and Weather.rain < 0.3 and m < 45.0 and m > 1.0 and id != _told:
		_told = id; warn(to, m)
	var now := Weather.rain > 0.3; if now != _wet:
		_wet = now; if not now: Phone.msg("Weather office", "The rain is over. Umbrellas may rest, puddles may not.")
	if main.weather.target >= 0.9 and Weather.rain > 0.7 and Settings.persist: _rumble -= 1.0; if _rumble <= 0: _rumble = randf_range(12, 34); Sfx.play("cracker", -13, 0.28)
func warn(to: float, m: float) -> void:
	var at := Times.clock(Times.now() + m); var t := "%s from about %s." % [word(to), at]; var w := {"Rain": "Take an umbrella and bring in the washing.", "Heavy rain": "Low streets get water, first near %s. Ride slowly." % ", ".join(PackedStringArray(lows())), "Storm": "Stay inside if you can. Water will stand near %s. Do not walk or drive through it." % ", ".join(PackedStringArray(lows()))}.get(word(to), "") as String
	Phone.msg("Weather office", t + " " + w); GameState.toast.emit(("Flood warning: " if to >= 0.7 else "Weather: ") + word(to).to_lower() + " in %d minutes" % int(m), w); if to >= 0.7: Sfx.play("beep", -8, 0.8)
	if to >= 0.7: main.feed.event("warn", "warn%d_%d" % [GameState.day, int(GameState.hour)], Vector3.INF, "Weather office", t + " " + w)
func sky_page(F: Phone, v: Control) -> void:
	var q := forecast(); F._text(v, "What comes", 20, Style.MARI); var m: float = q[0]; var to: float = q[1]
	F._text(v, ("Rain stays all day." if to > 0.3 else "It stays dry.") if m < 0 else ("%s from about %s, in %d minutes." % [word(to), Times.clock(Times.now() + m), int(m)] if to > 0.3 else ("It stops at about %s." % Times.clock(Times.now() + m) if Weather.rain > 0.3 else "Dry until at least %s." % Times.clock(Times.now() + m))))
	if main.fair.flood > 0.2 or to >= 0.7 and m < 60: F._text(v, "Flood: %s" % ("water stands in the low streets now" if main.fair.flood > 0.2 else "possible") + ". Lowest: " + ", ".join(PackedStringArray(lows())), 15, Style.VERM.lightened(0.35))
	F._text(v, "The season is %s: rain on %d of 100 changes." % [Season.NAMES[Season.now()].to_lower(), int(Season.WET[Season.now()] * 100)], 14, Style.DIM)

# --- the news --------------------------------------------------------------------------------------------------------------
## What is true in this town today, the most important first: [headline, text, place or INF].
func lines() -> Array:
	var L := []; var F: Fair = main.fair; var q := forecast()
	if q[1] >= 0.7 and q[0] > 0 and q[0] < 60 and Weather.rain < 0.3: L.append(["%s is coming" % word(q[1]), "From about %s. Low streets first: %s." % [Times.clock(Times.now() + q[0]), ", ".join(PackedStringArray(lows()))]])
	for p in Feed.book().posts: if p.k in ["fire", "fight", "crash", "parade"] and main.feed.on_now(p): L.append(["Now: %s" % Feed.WORD[p.k].to_lower(), "Near %s, %s." % [World.place_name(main.feed.where(p)), Feed.ago(p.h)], main.feed.where(p)])
	if F.today() != "": L.append([F.today(), "%s The procession starts after half past four." % Fair.WISH[F.today()]])
	else: for i in range(1, 4): if Fair.festival(GameState.day + i) != "": L.append(["%s in %d day%s" % [Fair.festival(GameState.day + i), i, "" if i == 1 else "s"], "Sweet shops are taking orders already."]); break
	if Weather.rain > 0.3: L.append([word(Weather.rain), "Low streets are under water. Ride slowly." if F.flood > 0.3 else "Carry an umbrella."])
	for n in Town.book().news: if n[3] == World.P.id and GameState.day - int(n[2]) < 5: L.append([n[0], n[1]])
	if F.cut: L.append(["Power cut", "The board says one hour. The board always says one hour."])
	if F.works and is_instance_valid(F.works): L.append(["Road works", "One lane near %s is closed." % World.place_name(F.works.global_position), F.works.global_position])
	if House.dry_day(GameState.day + 1): L.append(["No water tomorrow", "Repair at the main pipe. Fill your tank and use little."])
	L.append([Contest.INFO[Contest.today()][0], "Today, open for everybody. See Tasks on your phone."]); return L
## Short lines for the reader on TV and for the band below.
var _tv := []
var _tv_at := -99999
func tv() -> Array:
	if Time.get_ticks_msec() - _tv_at > 5000 or _tv.is_empty(): _tv_at = Time.get_ticks_msec(); _tv = _short()
	return _tv
func _short() -> Array: return lines().map(func(q): return str(q[0]) if str(q[0]).length() > 24 or q[1] == "" else "%s: %s" % [q[0], str(q[1]).get_slice(".", 0)])

func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_t -= dt; if _t > 0: return
	_t = 1.0; if parcels().size() > 0 or _box: _bring()
	else: _in = main.house.mine()
	_warn()
