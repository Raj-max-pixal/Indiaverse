class_name Helper extends Node
## Knows the game: keys, places, the mission, needs, money, police, settings. Everything offline: helper.json holds the words,
## helper_say.json the answers, and what changes (keys, places, stars, hours) is read from the running game.
## It never makes anything up: what it does not know, it says so and shows the nearest topics.
var main: Node
var book: Dictionary
var say_: Dictionary
var match_: AskMatch
var ui: HelperUi
var topics := {}
var pad := false              # the last key came from a gamepad
var last := {}                # the last answer
var _names: Array = []        # [name, [words], Vector3] of this map
var _names_for := ""

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; pass
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton: pad = true
	elif e is InputEventKey or e is InputEventScreenTouch: pad = false
func load_book() -> void:
	if match_: return
	book = JSON.parse_string(FileAccess.get_file_as_string("res://data/helper.json")); say_ = JSON.parse_string(FileAccess.get_file_as_string("res://data/helper_say.json"))
	match_ = AskMatch.new(book)
	for t in say_.topics: topics[t.id] = t; t.rules = t.when.map(func(r): return Array(r.split(" ")).map(func(i): return i if book.words.has(i) else "@" + i))

# --- words -----------------------------------------------------------------------
func text(k: String, lang: int, with := {}) -> String: load_book(); return keys(String(say_.say[k][lang]).format(with), lang)
## {k:phone} becomes the key that is set right now, the finger button or the gamepad button.
func keys(t: String, lang := 0) -> String:
	t = t.replace("{bagkey}", "SHIFT + CTRL").replace("{deeds}", str(Deeds.ALL.size())); var i := t.find("{k:")
	while i >= 0: var j := t.find("}", i); t = t.left(i) + key_name(t.substr(i + 3, j - i - 3), lang) + t.substr(j + 1); i = t.find("{k:")
	return t
const FINGER := {"jump": "JUMP", "sprint": "RUN", "punch": "HIT", "interact": "TALK / TAKE", "vehicle": "GET IN", "horn": "HORN", "phone": "PHONE", "map": "MAP", "travel": "GO TO", "events": "RACE", "pause": "II", "helper": "HELP"}
const MOUSE := {1: ["left mouse button", "mouse left button", "மவுஸ் இடது பட்டன்"], 2: ["right mouse button", "mouse right button", "மவுஸ் வலது பட்டன்"], 3: ["middle mouse button", "mouse middle button", "மவுஸ் நடு பட்டன்"]}
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "BACK", JOY_BUTTON_START: "START", JOY_BUTTON_LEFT_STICK: "LEFT STICK PRESS", JOY_BUTTON_RIGHT_STICK: "RIGHT STICK PRESS", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "CROSS UP", JOY_BUTTON_DPAD_DOWN: "CROSS DOWN", JOY_BUTTON_DPAD_LEFT: "CROSS LEFT", JOY_BUTTON_DPAD_RIGHT: "CROSS RIGHT"}
func key_name(a: String, lang := 0) -> String:
	if not InputMap.has_action(a): return a.to_upper()
	if Touch.on and FINGER.has(a): return FINGER[a]
	var board := ""; var stick := ""
	for e in InputMap.action_get_events(a):
		if e is InputEventKey and board == "": var c: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode; board = {KEY_QUOTELEFT: "`", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_ESCAPE: "ESC"}.get(c, OS.get_keycode_string(c).to_upper())
		elif e is InputEventMouseButton and board == "": board = MOUSE.get(e.button_index, ["mouse", "mouse", "மவுஸ்"])[lang]
		elif e is InputEventJoypadButton and stick == "": stick = PAD_NAMES.get(e.button_index, "")
	if pad and stick != "": return stick
	return board if board != "" else a.to_upper()
static func metres(d: float) -> String: return "%d m" % (maxi(roundi(d / 10) * 10, 10)) if d < 950 else "%.1f km" % (d / 1000)
func dir(from: Vector3, to: Vector3, lang: int) -> String:
	load_book(); var a := atan2(to.x - from.x, -(to.z - from.z)); return String(say_.say.dirs[lang]).get_slice("|", posmod(roundi(a / TAU * 8), 8))      # minus z is north

# --- understanding ---------------------------------------------------------------
## The answer to a question: {id, kind: topic / place / named / town / unsure / dontknow, text, do: [[label, action]], lang, pos}.
func ask(q: String, lang := -1) -> Dictionary:
	load_book(); var R := match_.read(q); var lg: int = lang if lang >= 0 else R.lang; var r := _think(R, lg); r.lang = lg; r.q = q.strip_edges(); last = r; return r
func _think(R: Dictionary, lg: int) -> Dictionary:
	if R.words.is_empty(): return _unknown([], lg)
	var ideas := {}; var lost := 0.0; var alien := false; var strange := PackedStringArray()
	for b in R.bits:
		if b.ideas.has("off_topic") and b.q >= 0.9: alien = true
		if b.ideas.is_empty(): lost += 1.0 if b.w.length() > 2 else 0.4; strange.append(b.w)
		for i in b.ideas: if i != "" and i != "off_topic": ideas[i] = maxf(ideas.get(i, 0.0), b.q)
	var nm := _named(R, strange, ideas); if nm.size() > 0 and not alien: return _to_name(nm, lg)
	if alien: return _unknown([], lg)
	var C := _rank(R, lost); if C.is_empty(): return _unknown([], lg)
	var top: Dictionary = C[0]
	if top.sure < 0.34 or top.score < 0.4: return _unknown(C, lg)
	if top.sure < 0.52: return {"id": "unsure", "kind": "unsure", "best": top.id, "text": text("unsure", lg), "do": _questions(C, lg)}
	return place(top.id.substr(1), lg) if top.id.begins_with("@") else topic(top.id, lg)
func _heavy(i: String) -> float: return 0.5 if match_.weak.has(i) else 1.0
## All topics and kinds of places that could be meant, best first: {id, score, sure}.
func _rank(R: Dictionary, lost: float) -> Array:
	var out: Array = []; var bits: Array = R.bits.filter(func(b): return b.ideas.size() > 0 and not (b.ideas.has("") and b.ideas.size() == 1))
	for t in say_.topics:
		var best := {}
		for rule in t.rules: var c := _cover(bits, rule, lost); if c.size() > 0 and (best.is_empty() or c.score > best.score): best = c
		if best.size() > 0: best.id = t.id; out.append(best)
	var has := {}; for b in bits: for i in b.ideas: has[i] = true
	var seek: bool = ["where", "go", "near", "buy", "shopword", "far", "find"].any(func(x): return has.has(x))
	for k in book.kinds:
		var al: String = book.kinds[k].get("alias", ""); var c := {}
		if k == "hotel" and (has.has("eat") or has.has("hungry")): continue      # a hotel to eat in is a restaurant here
		if has.has("@" + k): c = _cover(bits, ["@" + k], lost, SOFT + ([al] if al != "" else []))
		elif seek and al != "" and has.has(al):
			c = _cover(bits, [al], lost, SOFT); if c.size() > 0: c.score -= 0.12
		elif seek and k == "mobile" and has.has("phone") and (has.has("buy") or has.has("shopword")): c = _cover(bits, ["phone"], lost, SOFT)
		if c.size() > 0: c.score += 0.05 if seek else 0.0; c.id = "@" + k; out.append(c)
	if out.any(func(q): return q.id != "whatnow" and q.score > 0.55): for q in out: if q.id == "whatnow" and not has.has("mission"): q.score -= 0.35      # "to run, what do I do": it is about running
	out.sort_custom(func(a, b): return a.score > b.score); return out
const SOFT := ["where", "go", "near", "find", "buy", "get", "shopword", "see", "far", "cost", "take", "water", "hungry", "thirsty", "tired", "sleep", "health", "lostway", "big", "mark", "map", "getin", "lights"]
func _cover(bits: Array, need: Array, lost: float, soft := []) -> Dictionary:
	var got := {}; var score := 0.0; var left := 0.0; var sum := 0.0
	for b in bits:
		var fit := ""; for i in b.ideas: if i in need and not got.has(i): fit = i; break
		if fit != "": got[fit] = b.q; score += _heavy(fit) * b.q; sum += _heavy(fit); continue
		if b.ideas.has("") or b.ideas.keys().any(func(i): return i in need): continue      # said twice, or only a small word
		var s := false; for i in b.ideas: if i in soft: s = true; score += 0.35 * b.q; sum += 0.35; break
		if s: continue
		var h := 1.0; for i in b.ideas: h = minf(h, _heavy(i) if i != "whatnow" else 0.25)
		left += h * b.q
	if got.size() < need.size(): return {}
	return {"score": score - left * 0.55 - lost * 0.3, "sure": score / maxf(sum + left * 0.75 + lost * 0.75, 0.01) if sum > 0 else 0.0}

# --- names on this map -------------------------------------------------------------
func _fill_names() -> void:
	var P := World.P; if P == null or _names_for == P.id: return
	_names_for = P.id; _names = []; var seen := {}
	var add := func(n: String, p: Vector3) -> void:
		var w := AskMatch.words_of(n); if w.is_empty(): return
		var id := "%s%d%d" % [n, roundi(p.x / 60), roundi(p.z / 60)]; if seen.has(id): return
		seen[id] = 1; _names.append([n, Array(w).map(func(x): return AskMatch.sound(x)), p, w])
	for f in P.head.get("facilities", []): if f.get("n", "") != "": add.call(f.n, Life.front(f))
	for l in P.head.get("landmarks", []): add.call(l.name, Vector3(l.p[0], 0, l.p[2]))
	for q in P.head.get("pois", []): add.call(q[2], Vector3(q[0], 0, q[1]))
	for s in P.head.get("stops", []): add.call(s[4] + " bus stop", Vector3(s[0], 0, s[2]))
## A name of this map, a person of the story or another town in the question. Only with a word that is not everyday speech.
func _named(R: Dictionary, strange: PackedStringArray, ideas: Dictionary) -> Dictionary:
	var seek: bool = ideas.has("where") or ideas.has("go") or ideas.has("find") or ideas.has("near") or ideas.has("travel") or ideas.has("map") or R.bits.size() <= 3
	if not seek: return {}
	var whole := AskMatch.sound("".join(R.words)); var odd: Array = Array(strange).map(func(x): return AskMatch.sound(x)); var maybe: Array = []; var sure: Array = []; for b in R.bits: if b.q < 1.0 and b.n == 1: maybe.append(b.w); if b.q > 0.86: sure.append(AskMatch.sound(b.w))
	var town := _town(maybe, sure); if town.size() > 0: return town
	if not World.P: return {}
	var P := main.missions.people as Dictionary
	for n in P:
		var a: String = AskMatch.sound(String(n).get_slice(",", 0).get_slice(" ", 0)); if a in odd and is_instance_valid(P[n]): return {"n": String(n).get_slice(",", 0), "p": P[n].global_position, "man": 1}
	_fill_names(); var from: Vector3 = main.player.global_position; var best := {}; var top := 0.0
	var rest: Array = []; for b in R.bits: if not b.ideas.has("") and not b.ideas.keys().any(func(i): return i in SOFT): for w in b.w.split(" "): rest.append(AskMatch.sound(w))
	for q in _names:
		var w: Array = q[1]; var s := 0.0; var miss := 0.0
		if whole.length() > 5 and "".join(w) == whole: s = 9.0
		else:
			if odd.is_empty(): continue
			var o := 0.0; for x in odd: o += _hit(x, w)
			if o < odd.size() * 0.7: continue
			for x in rest: var y := _hit(x, w); s += y * x.length(); miss += (1.0 - y) * x.length()
			if miss * 2 > s: continue
			s -= 0.15 * absi(w.size() - rest.size())
		s -= clampf(from.distance_to(q[2]) / 20000.0, 0, 0.1); if s > top: top = s; best = {"n": q[0], "p": q[2]}
	return best
static func _hit(x: String, w: Array) -> float:
	if x.length() < 3: return 0.0
	if x in w: return 1.0
	if x.length() < 6: return 0.0
	for y in w: if y.length() > 5 and AskMatch.far(x, y, 1.0) <= 1.0: return 0.8
	return 0.0
func _town(raw_: Array, sure: Array) -> Dictionary:
	if raw_.is_empty(): return {}
	var odd := raw_.map(func(x): return AskMatch.sound(x))
	for x in odd.duplicate(): for e in ["iku", "uku", "ku", "la", "il", "le"]: if x.ends_with(e) and x.length() - e.length() > 3: odd.append(x.left(-e.length())); break
	var T: Dictionary = book.towns; var I := Place.index()
	for x in raw_:
		for y in T: if (x == y or x.length() > 5 and x.begins_with(y)) and I.has(T[y]): return {"town": T[y], "n": I[T[y]].name}
	for id in I:
		var w: Array = Array(AskMatch.words_of(I[id].name)).map(func(x): return AskMatch.sound(x)); if w.is_empty(): continue
		for x in odd:
			if x.length() < 3: continue
			var y: String = w[0]; if x == y or x == AskMatch.sound(id) or x.length() > 4 and not x in sure and AskMatch.far(x, y, 1.0) <= (0.5 if x.length() < 7 else 1.0) or y.length() > 4 and x.begins_with(y) and x.length() - y.length() <= 4: return {"town": id, "n": I[id].name}
	return {}
func _to_name(n: Dictionary, lg: int) -> Dictionary:
	if n.has("town"):
		if World.P and n.town == World.P.id: return {"id": "town:" + n.town, "kind": "town", "text": text("townhere", lg, {"name": n.n}), "do": [[_b("b_menu", lg, {"page": "Map"}), "menu:map"]]}
		return {"id": "town:" + n.town, "kind": "town", "text": text("town", lg, {"name": n.n}), "do": [[_b("b_menu", lg, {"page": "Travel"}), "menu:travel"], [_b("b_place", lg, {"kind": book.kinds.rail.n[lg]}), "place:rail"]]}
	var r := _way_to(n.n, n.p, text("named", lg, _far(n.p, lg, {"name": n.n})), lg); r.id = "named:" + n.n; r.kind = "named"; return r

# --- places ------------------------------------------------------------------------
## The nearest real one of a kind on this map: {n, p, f} or empty.
func nearest(k: String, from: Vector3) -> Dictionary:
	var P := World.P; if P == null: return {}
	var best := {}; var bd := INF; var L: Array = []
	match k:
		"temple", "church", "mosque", "beach", "park": for q in P.head.get("pois", []): if q[3] == k: L.append({"n": q[2], "p": Vector3(q[0], 0, q[1])})
		"stop": for s in P.head.get("stops", []): L.append({"n": s[4], "p": Vector3(s[0], 0, s[2])})
		"tea": for s in World.spots: if s[0] == "tea": L.append({"n": "", "p": s[1]})
		"farm", "fishmarket", "cricket", "zoo": for s in main.fair.sites: if is_instance_valid(s) and s.kind == k: L.append({"n": "", "p": s.global_position})
	for f in main.life.facilities(k): if not Town.shut(f): L.append({"n": Life.title(f), "p": Life.front(f), "f": f})
	if L.is_empty() and k == "cinema": for q in P.head.get("pois", []): if q[3] == "cinema": L.append({"n": q[2], "p": Vector3(q[0], 0, q[1])})
	for q in L: var d := Vector2(q.p.x - from.x, q.p.z - from.z).length(); if d < bd: bd = d; best = q
	if best.size() > 0: best.d = bd; best.p.y = P.height(best.p.x, best.p.z) + 0.25
	return best
func playing() -> bool: return World.P != null and main.state in [main.PLAY, main.PAUSED]
func outside() -> Vector3: return main.life.out_at if main.life.room and main.life.out_at is Vector3 and main.life.out_at != Vector3.ZERO else main.player.global_position
func _far(p: Vector3, lg: int, more := {}) -> Dictionary:
	var o := outside(); var r := {"dist": metres(Vector2(p.x - o.x, p.z - o.z).length()), "dir": dir(o, p, lg)}; r.merge(more); return r
func place(k: String, lg: int) -> Dictionary:
	load_book(); var nm: String = book.kinds[k].n[lg]; var r := {"id": "place:" + k, "kind": "place", "do": []}
	if not playing(): r.text = text("notplaying", lg); return r
	var q := nearest(k, outside())
	if q.is_empty():
		r.none = true; r.text = text("none", lg, {"kind": nm, "town": World.P.head.name}); var to := PackedStringArray()
		for id in Place.index(): if id != World.P.id and k in Place.index()[id].get("has", []) and to.size() < 3: to.append(Place.index()[id].name)
		if to.size() > 0: r.text += " " + text("noneother", lg, {"towns": ", ".join(to)}); r.do = [[_b("b_menu", lg, {"page": "Travel"}), "menu:travel"]]
		if k in ["food", "coffee", "pizza", "burger", "cakes", "momo", "bakery"]: r.do.append([_b("b_app", lg, {"app": "Food"}), "phone:food"])
		elif k in ["laptops", "mobile", "clothes", "shoes", "gift", "electric", "books", "flower"]: r.do.append([_b("b_app", lg, {"app": "Shop"}), "phone:shop"])
		return r
	var w := _way_to(q.n if q.n != "" else nm, q.p, text("place", lg, _far(q.p, lg, {"kind": nm, "name": q.n})) if q.n != "" else text("named", lg, _far(q.p, lg, {"name": nm.left(1).to_upper() + nm.substr(1)})), lg); w.merge(r, false); w.near = q
	if q.has("f"): w.text += " " + (text("closed", lg) if not Life.open_now(q.f) else text("goin", lg))
	return w
## Marks a real spot on the map and starts the blue line.
func _way_to(name_: String, p: Vector3, t: String, lg: int) -> Dictionary:
	if not playing(): return {"text": text("notplaying", lg), "do": []}
	var o := outside(); if Vector2(p.x - o.x, p.z - o.z).length() < 15: return {"text": text("here", lg, {"name": name_}), "do": [], "pos": p, "beside": true}
	var line := guide(name_, p); t += " " + text("marked" if line else "markonly", lg); if main.life.room: t += " " + text("inroom", lg) + " " + text("outfirst", lg)
	return {"text": t, "do": [], "pos": p, "marked": true}
func guide(name_: String, p: Vector3) -> bool:
	GameState.pin = World.P.latlon(p); GameState.pin_name = name_; main.way = World.P.route(outside(), p); return main.way.size() > 1

# --- topics --------------------------------------------------------------------------
func topic(id: String, lg: int) -> Dictionary:
	load_book(); var t: Dictionary = topics[id]; var r := {"id": id, "kind": "topic", "text": keys(t[["en", "tl", "ta"][lg]], lg), "do": []}
	for d in t.get("do", []): if d != "menu:webcam" or not Web.on(): r.do.append([_do_name(d, lg), d])
	if t.has("live"): _live(t.live, r, lg)
	return r
func question(id: String, lg: int) -> String: load_book(); return book.kinds[id.substr(1)].n[lg].capitalize() if id.begins_with("@") else topics[id].q[lg]
func _questions(C: Array, lg: int) -> Array:
	var r: Array = []; for c in C: if r.size() < 3 and c.score > 0.3 and c.sure > 0.3 and (c.id.begins_with("@") or not topics[c.id].has("hide")): r.append([question(c.id, lg), "ask:" + c.id])
	for id in say_.start: if r.size() < 3 and not r.any(func(x): return x[1] == "ask:" + id): r.append([question(id, lg), "ask:" + id])
	return r
func _unknown(C: Array, lg: int) -> Dictionary: return {"id": "dontknow", "kind": "dontknow", "text": text("dontknow", lg), "do": _questions(C, lg)}
func _b(k: String, lg: int, with := {}) -> String: return text(k, lg, with)
func _do_name(d: String, lg: int) -> String:
	var a := d.get_slice(":", 0); var b := d.get_slice(":", 1) if ":" in d else ""
	match a:
		"place": return _b("b_place", lg, {"kind": book.kinds[b].n[lg]})
		"phone": return _b("b_phone", lg) if b == "" else _b("b_app", lg, {"app": app_name(b)})
		"menu": return _b("b_menu", lg, {"page": {"events": "Races", "robot": "Test robot", "webcam": "Webcam setup", "keys": "Change the keys", "photo": "Photo mode"}.get(b, b.get_slice("/", 0).capitalize())})
	return _b("b_" + a, lg)
static func app_name(b: String) -> String:
	for q in Phone.APPS: if q[0] == b: return q[1]
	return b.capitalize()
func _live(k: String, r: Dictionary, lg: int) -> void:
	var L := PackedStringArray(); var P: Vector3 = main.player.global_position
	if not playing(): if k in ["mission", "where", "home", "money", "time", "needs"]: r.text = (r.text + " " + text("notplaying", lg)).strip_edges()
	if not playing(): return
	match k:
		"mission": r.text = mission_line(lg); if main.missions.marker == Vector3.INF or main.race.active(): r.do = []
		"needs": L = [r.text, text("needs", lg, {"food": roundi((1.0 - GameState.hunger) * 100), "water": roundi((1.0 - Living.thirst()) * 100), "rest": roundi(GameState.energy * 100), "health": roundi(GameState.health)})]
		"money": var m := text("money", lg, {"cash": GameState.coins, "bank": int(GameState.bank.balance)}); L = [r.text, m] if r.text != "" else [m]
		"police": var n: int = main.traffic.law.stars(); L = [text("stars", lg, {"n": n}) if n > 0 else text("nostars", lg), r.text]
		"respect":
			var w := String(say_.say.r_words[lg]).split("|"); var n := Deeds.respect(); var i := 0; for q in [-50, -20, 20, 50, 80]: i += int(n > q if q < 0 else n >= q)
			L = [r.text, text("respect", lg, {"town": World.P.head.name, "word": w[i]})]
		"where": L = [text("where", lg, {"town": World.P.head.name, "street": World.place_name(outside())})]; if main.life.room: L.append(text("inroom", lg))
		"time": L = [text("time", lg, {"time": "%d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60)], "day": GameState.day}), r.text]
		"slow": L = [r.text, text("fps", lg, {"fps": roundi(Engine.get_frames_per_second()), "preset": String(Settings.v.preset).capitalize()})]
		"home": r.text = _home(lg, r)
		"vehicle": var v := near_vehicle(); L = [r.text]; if v: L.append(text("vehicle", lg, _far(v.global_position, lg, {"name": v.spec.name})))
		"stuck": if main.missions.marker != Vector3.INF: r.do.append([_do_name("mission", lg), "mission"])
		_: return
	if L.size() > 0: r.text = " ".join(L).strip_edges()
func near_vehicle() -> Vehicle:      # not planes, boats or the one you sit in
	var b: Vehicle = null; var bd := 700.0; var o := outside()
	for v in main.vehicles: if is_instance_valid(v) and v != main.player.vehicle and not v is Aeroplane and not v is Boat: var d: float = v.global_position.distance_to(o); if d < bd: bd = d; b = v
	return b
func my_home() -> Dictionary:
	for h in main.life.homes(): if main.life.is_mine(h): return h
	return {}
func _home(lg: int, r: Dictionary) -> String:
	var h := my_home(); if h.size() > 0: return text("home", lg, _far(Life.front(h), lg))
	var b := {}; var bd := INF; for q in main.life.homes(): var d: float = Life.front(q).distance_to(outside()); if d < bd: bd = d; b = q
	if b.is_empty(): r.do = [[_b("b_app", lg, {"app": "Homes"}), "phone:home"]]; return text("nohomes", lg)
	return text("nohome", lg, _far(Life.front(b), lg))
## What to do now, from the running step.
func mission_line(lg: int) -> String:
	var M: Missions = main.missions
	if main.race.active(): return text("m_race", lg)
	if main.life.shift: return text("m_shift", lg, {"goal": main.hud._obj.text})
	if main.tasks.busy(): return text("m_task", lg, {"goal": String(main.tasks.job.get("title", main.hud._obj.text))})
	var s := M.step(); if s.is_empty(): return text("m_free", lg)
	var L := PackedStringArray([text("mission", lg, {"title": M.mission().title, "goal": s.objective.trim_suffix(".")})]); var w := {"who": String(s.get("npc", "")).get_slice(",", 0), "what": _ride_name(s), "name": ""}
	if not M.here(s): w.name = Place.index().get(s.get("place", "chennai"), {}).get("name", s.get("place", "chennai")); L.append(text("m_travel", lg, w)); return " ".join(L)
	L.append(text("m_" + s.type, lg, w) if say_.say.has("m_" + s.type) else "")
	if M.marker != Vector3.INF: L.append(text("dist_way", lg, _far(M.marker, lg)))
	return " ".join(L).strip_edges()
func _ride_name(s: Dictionary) -> String: var k = s.get("vehicle", s.get("kind", "")); return "the " + String(Vehicle.SPECS[k].name) if k is String and Vehicle.SPECS.has(k) else "a vehicle"

# --- doing ---------------------------------------------------------------------------
## Does what a button of an answer says. Gives back a new answer to show, or an empty one when the window should close.
func act(d: String, lg: int) -> Dictionary:
	var a := d.get_slice(":", 0); var b := d.get_slice(":", 1) if ":" in d else ""; var note := func(k: String) -> Dictionary: return {"id": d, "kind": "done", "text": text(k, lg), "do": []}
	match a:
		"ask": return place(b.substr(1), lg) if b.begins_with("@") else topic(b, lg)
		"place": return place(b, lg)
		"save": return note.call("done_save" if main.save() else "done_fail") if playing() else note.call("notplaying")
		"lighter": Settings.use_preset("LOW"); return note.call("done_light")
		"menu" when not playing() and b in ["pause", "events", "pets", "robot", "photo"]: return note.call("notplaying")
		"menu": ui.leave_to(func(): _menu(b)); return {}
	if not playing(): return note.call("notplaying")
	match a:
		"mission":
			var m: Vector3 = main.missions.marker; if m == Vector3.INF or main.race.active(): return topic("whatnow", lg)
			var r := _way_to(main.missions.mission().get("title", "Mission"), m, mission_line(lg), lg); r.id = "way:mission"; r.kind = "done"; if r.get("beside", false): r.text = mission_line(lg)
			return r
		"home":
			var h := my_home(); if h.is_empty(): for q in main.life.homes(): if h.is_empty() or Life.front(q).distance_to(outside()) < Life.front(h).distance_to(outside()): h = q
			if h.is_empty(): return topic("home", lg)
			var r := _way_to("Home" if main.life.is_mine(h) else "House to rent", Life.front(h), _home(lg, {}), lg); r.id = "way:home"; r.kind = "done"; return r
		"vehicle":
			var v := near_vehicle(); if not v: return topic("vehicle_get", lg)
			var r := _way_to(v.spec.name, v.global_position, text("vehicle", lg, _far(v.global_position, lg, {"name": v.spec.name})), lg); r.id = "way:vehicle"; r.kind = "done"; return r
		"street":
			if main.missions.talking() or main.race.active() or main.player.air or main.fly.on or main.life.jail > 0 or main.life.flight: return note.call("notnow")
			ui.leave_to(_to_street); return {}
		"phone": ui.leave_to(func(): _phone(b)); return {}
		"bag": ui.leave_to(func(): if main.can_phone(): main.bag.open()); return {}
	return {}
func _to_street() -> void:
	if main.life.room: main.life.go_out(); return
	main.player.leave_vehicle(); main.arrive.let_out(false)
func _menu(p: String) -> void:
	if main.state == main.PLAY: main.pause()
	if p.begins_with("settings/"): main.menu.tab = p.get_slice("/", 1); p = "settings"
	if p == "photo": main.photo.open(main); return
	main.menu.open(p)
func _phone(app: String) -> void:
	if main.state == main.PAUSED: main.resume()
	if not main.can_phone(): GameState.toast.emit("Phone stays in your pocket", "Finish what you are doing first."); return
	main.phone.open(); if main.phone.on and app != "": main.phone.show_app(app)
