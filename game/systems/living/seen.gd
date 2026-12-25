class_name Seen extends Node
## The collection: every town, dish, festival and animal you have met. It fills by itself while you play and remembers the day and the place.
const KIND := {"city": "Towns", "food": "Food", "feast": "Festivals", "animal": "Animals"}
const GOAL := {"city": [3, 8, 15, 30, 60], "food": [5, 12, 25, 45], "feast": [2, 5, 10], "animal": [3, 7, 12, 18]}
const GIFT := 150                       # rupees for the first step of a page, more for each further one
var main: Node
var _t := 0.0
var _tab := "city"
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get_or_add("seen", {}); for k in KIND: if not B.has(k): B[k] = {}
	if not B.has("got"): B["got"] = {}
	return B
## Remembers something; true if it was new.
static func add(kind: String, what: String) -> bool:
	if what == "" or not World.P: return false
	var B: Dictionary = book()[kind]; if B.has(what): B[what][2] = int(B[what][2]) + 1; return false
	B[what] = [GameState.day, World.P.head.name, 1]; if kind != "city": GameState.toast.emit("New in your collection", "%s, number %d under %s." % [name_(kind, what), B.size(), KIND[kind].to_lower()])
	_steps(kind); return true
static func _steps(kind: String) -> void:
	var n: int = book()[kind].size(); var G: Dictionary = book().got
	for i in GOAL[kind].size(): if n >= GOAL[kind][i] and int(G.get(kind, 0)) <= i: G[kind] = i + 1; var p: int = GIFT * (i + 1); GameState.coins += p; Sfx.play("complete", -8); GameState.toast.emit("%d %s in your collection" % [GOAL[kind][i], KIND[kind].to_lower()], "Your grandmother is proud and sends ₹%d." % p)
static func name_(kind: String, id: String) -> String: return Place.index().get(id, {"name": id}).name if kind == "city" else (str(Animal.KINDS.get(id, {"name": id}).name).capitalize() if kind == "animal" else id)
## Everything there is to find on one page.
static func all(kind: String) -> Array:
	match kind:
		"city": return Place.index().keys()
		"feast": return Fair.FESTIVALS.duplicate()
		"animal": return Animal.KINDS.keys()
	var o := []; for f in GoodsMore.FOOD: if not f[1] in o: o.append(f[1])
	for k in book().food: if not k in o: o.append(k)
	return o
func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_t -= dt; if _t > 0: return
	_t = 1.5; look()
func look() -> void:
	add_quiet("city", World.P.id); for id in GameState.visited: if Place.index().has(id): add_quiet("city", id)
	var F: Fair = main.fair; var p: Vector3 = main.player.global_position
	if F.today() != "" and (F.parade.size() > 0 and F.parade.car.global_position.distance_to(p) < 45.0 or main.house.bell.get("kind", "") == "festival"): add_quiet("feast", F.today())
	var e: Vector3 = main.cam.cam.global_position; var f: Vector3 = -main.cam.cam.global_transform.basis.z
	for q in _beasts(p): if (q[0] - e).normalized().dot(f) > 0.55: add_quiet("animal", q[1])
	for v in main.vehicles: if is_instance_valid(v) and v is Horse and v.global_position.distance_to(p) < 14: add_quiet("animal", "horse")
func _beasts(p: Vector3) -> Array:
	var o := []; if main.life.room != null: return o
	for b in main.pets.strays + ([main.pets.mine] if main.pets.mine else []): if is_instance_valid(b) and b.global_position.distance_to(p) < 22: o.append([b.global_position, b.kind])
	for s in main.fair.sites: if s.global_position.distance_to(p) < 45: for b in s.beasts: if is_instance_valid(b[0]) and b[0].global_position.distance_to(p) < 22: o.append([b[0].global_position, b[0].kind])
	return o
static func add_quiet(kind: String, what: String) -> void: if not book()[kind].has(what): add(kind, what)      # seen again and again is not counted
func app(F: Phone) -> void:
	var B := book(); var v := F._title("Collection", "What you have met on your way."); var g := GridContainer.new(); g.columns = 2; v.add_child(g)
	for k in KIND:
		var b := Style.button("%s %d/%d" % [KIND[k], B[k].size(), all(k).size()], 14, func(): _tab = k; F.show_app("seen")); b.custom_minimum_size.x = 132; if k == _tab: b.modulate = Style.MARI
		g.add_child(b)
	var S: Dictionary = B[_tab]; var n: int = int(B.got.get(_tab, 0)); if n < GOAL[_tab].size(): F._text(v, "At %d: ₹%d from your grandmother." % [GOAL[_tab][n], GIFT * (n + 1)], 14, Style.DIM)
	var ks := S.keys(); ks.reverse(); for k in ks.slice(0, 40):
		var p := F._card_(v); var pic := _pic(k); if pic != "": main.feed._photo(p, pic)
		p.add_child(Style.label(name_(_tab, k), 17, Style.MARI, false, 700)); F._text(p, "First on day %d%s%s" % [int(S[k][0]) + 1, ", " + str(S[k][1]) if _tab != "city" else "", ". %d times" % int(S[k][2]) if _tab == "food" and int(S[k][2]) > 1 else ""], 14)
	if S.is_empty(): F._text(v, "Nothing yet. %s" % {"food": "Eat something!", "feast": "Watch a procession on a festival evening.", "animal": "Look at a street dog, or go to the zoo."}.get(_tab, ""))
	var L := all(_tab).filter(func(k): return not S.has(k)); if L.size() > 0: F._text(v, "Not yet: %s%s" % [", ".join(PackedStringArray(L.slice(0, 8).map(func(k): return name_(_tab, k)))), " and %d more." % (L.size() - 8) if L.size() > 8 else "."], 14, Style.DIM)
	if _tab == "feast": for i in range(0, 40): if Fair.festival(GameState.day + i) != "" and not S.has(Fair.festival(GameState.day + i)): F._text(v, "Next new one: %s, %s." % [Fair.festival(GameState.day + i), "today" if i == 0 else "in %d days" % i], 15); break
## Your own photo of it, if you took one.
func _pic(k: String) -> String:
	var A := Album.book(); for f in A: var a: Dictionary = A[f]; if (_tab == "animal" and a.get("animal", "") == k or _tab == "feast" and a.feast == k or _tab == "city" and a.town == name_("city", k)) and FileAccess.file_exists(Phone.PHOTOS + f): return f
	return ""
