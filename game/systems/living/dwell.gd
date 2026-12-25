class_name Dwell extends Node
## Homes and hotels: kinds of home, renting, buying, selling, letting; paint, floor, tiles, sofa; upkeep; hotel rooms by city, class and nights.
## Kept in GameState.more.dwell. Houses stand at doors of real buildings; that they are for sale, and their prices, are invented.
const KINDS := {
	"home": ["Independent house", "medium", "2 rooms, hall, kitchen, bathroom", "TV, study, garage at the street"],
	"flat": ["Flat, one bedroom", "small", "1 room, hall with kitchen, bathroom", "TV, desk, washing machine"],
	"villa": ["Villa, two floors", "luxury", "High hall, dining, 2 rooms upstairs", "Big TV, stair, study, wide kitchen"],
	"pent": ["Flat on the roof", "luxury", "Glass hall, kitchen bar, 1 room", "Big TV, bar, view, desk"]}
const WALLS := [["Cream", Color(0.95, 0.91, 0.82)], ["White", Color(0.95, 0.95, 0.94)], ["Sea green", Color(0.70, 0.86, 0.80)], ["Sky", Color(0.74, 0.84, 0.94)], ["Turmeric", Color(0.96, 0.82, 0.48)], ["Rose", Color(0.94, 0.76, 0.76)], ["Terracotta", Color(0.80, 0.52, 0.38)], ["Slate", Color(0.52, 0.56, 0.62)]]
const FLOORS := [["White marble", Color(0.95, 0.95, 0.95)], ["Red oxide", Color(0.55, 0.18, 0.12)], ["Black granite", Color(0.16, 0.16, 0.18)], ["Athangudi yellow", Color(0.86, 0.66, 0.28)], ["Grey stone", Color(0.62, 0.62, 0.60)], ["Teak brown", Color(0.56, 0.36, 0.22)]]
const TILES := [["White", Color(0.95, 0.96, 0.96)], ["Aqua", Color(0.62, 0.84, 0.86)], ["Mint", Color(0.72, 0.88, 0.74)], ["Peach", Color(0.96, 0.80, 0.68)], ["Midnight", Color(0.18, 0.24, 0.38)]]
const SOFAS := [["Brown", Color(0.46, 0.30, 0.20)], ["Grey", Color(0.36, 0.38, 0.42)], ["Bottle green", Color(0.10, 0.32, 0.22)], ["Maroon", Color(0.42, 0.08, 0.12)], ["Mustard", Color(0.78, 0.55, 0.12)], ["Blue", Color(0.12, 0.24, 0.46)]]
const PARTS := {"wall": ["Walls", WALLS, 1800], "floor": ["Floor", FLOORS, 4200], "tiles": ["Bathroom and kitchen tiles", TILES, 2600], "sofa": ["Sofa and chairs", SOFAS, 3200]}
## name, price for a night, what is in the room
const ROOMS := [["Single room", 450, "Single bed, bathroom"], ["Standard room", 900, "Double bed, TV, bathroom, minibar"], ["Deluxe room", 1900, "Wide bed, big TV, sofa, breakfast"], ["Suite", 4200, "Largest bed, big TV, sofa, breakfast, best view"]]
var main: Node

static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("dwell", {}); for k in ["props", "style", "wear"]: if not B.has(k): B[k] = [] if k == "props" else {}
	GameState.more["dwell"] = B; return B
static func key(f: Dictionary) -> String: return "%s/%d/%d" % [World.P.id if World.P else "", int(f.p[0]), int(f.p[2])]
static func colour(f: Dictionary, part: String, c: Color) -> Color:
	var s: Dictionary = book().style.get(key(f), {}); return PARTS[part][1][int(s[part])][1] if s.has(part) else c
static func trophies() -> Array: return GameState.more.get("trophies", [])
static func win(name_: String, why: String) -> void:
	var T: Array = trophies(); if T.any(func(t): return t[0] == name_): return
	T.append([name_, why, GameState.day]); GameState.more["trophies"] = T; GameState.toast.emit("Trophy: " + name_, why); Sfx.play("complete", -4)

# --- which houses there are -----------------------------------------------------------------------------
func more_homes(H: Array) -> void:
	var bought: Array = main.life._bought()      # a bought villa stays a villa, also when it is first in the list after loading
	for h in H:
		h["rk"] = "home"; for b in bought: if Vector2(h.p[0] - b.x, h.p[2] - b.z).length() < 1.6: var k: String = b.get("rk", {130: "flat", 1450: "villa", 2300: "pent"}.get(int(b.get("rent", 0)), "home")); if k != "home": h["rk"] = k; h["rent"] = int(b.rent)
	var d: Array = main.life.doors(14, 35, 640, 311, 2600.0); var want := ["flat", "villa", "pent"].filter(func(k): return not H.any(func(h): return h.rk == k))
	for q in d:
		if want.is_empty(): break
		if H.any(func(h): return Vector2(h.p[0] - q.p[0], h.p[2] - q.p[2]).length() < 30) or World.P.head.get("facilities", []).any(func(f): return Vector2(f.p[0] - q.p[0], f.p[2] - q.p[2]).length() < 8): continue
		var k: String = want.pop_front(); H.append({"t": "home", "n": "", "p": q.p, "yaw": q.yaw, "c": q.c, "rk": k, "guess": 1, "rent": {"flat": 130, "villa": 1450, "pent": 2300}[k]})
	Broker.more(main.life, H)
static func kind(f: Dictionary) -> Array: return KINDS.get(f.get("rk", "home"), KINDS.home)
static func price(f: Dictionary) -> int:
	var c := int(int(f.rent) * 45 * Growth.price() / 100.0) * 100 if absf(Growth.price() - 1.0) > 0.001 else int(f.rent) * 45
	return int(c * float(Broker.book().get(key(f), 1.0)) / 10.0) * 10 if f.has("p") and Broker.book().has(key(f)) else c
func offers() -> void:
	var rows := []; var me: Vector3 = main.player.global_position
	for f in main.life.homes():
		var K := kind(f); var dist := int(Vector2(f.p[0] - me.x, f.p[2] - me.z).length()); var mine: bool = main.life.is_mine(f)
		rows.append({"n": K[0] + ("   (yours)" if mine else ""), "p": "₹%s" % Store.money(price(f)), "d": "%s, %d m from here. Size: %s\n%s\n%s\nRent ₹%d a week" % [World.P.head.name, dist, K[1], K[2], K[3], f.rent], "c": Style.MARI if mine else Style.TEAL, "f": func(): main.board.close(); main.phone._way(Life.front(f), K[0])})
	if not book().props.is_empty() or not GameState.home.is_empty(): rows.append({"n": "What you own and rent", "d": "Live there, let it, sell it", "f": estate, "c": Style.VERM})
	main.board.open("Homes in " + str(World.P.head.name), "Touch one and the map shows the way. At the door you can rent or buy.", rows)
func offer(f: Dictionary) -> void:
	var L: Life = main.life; var K := kind(f); var c := price(f)
	L.ask("House owner", "%s. %s. %s. ₹%s a week, first week in advance, or ₹%s to buy." % [K[0], K[2], K[3], Store.money(f.rent), Store.money(c)], [["Rent it · ₹%s" % Store.money(f.rent), L._take_home.bind(f, false, int(f.rent))], ["Buy it · ₹%s" % Store.money(c), L._take_home.bind(f, true, c)], ["Look inside first", func(): L.close(); L.go_in(f); GameState.toast.emit("Look around", "The owner waits outside.")], ["Not today", L.close]])
func owns(f: Dictionary) -> bool: return book().props.any(func(h): return h.place == World.P.id and Vector2(h.x - f.p[0], h.z - f.p[2]).length() < 3 and not h.get("let", false))
## Moving on from a bought house: it stays yours.
func keep_old() -> void:
	var h: Dictionary = GameState.home; if h.size() > 0 and h.owned: var q := h.duplicate(); q["let"] = false; q["town"] = Place.index().get(h.place, {"name": h.place}).name; book().props.append(q); GameState.count("estate")
func estate() -> void:
	var rows := []; var h: Dictionary = GameState.home
	if h.size() > 0: rows.append({"n": "Where you live" + ("" if h.owned else " (rented)"), "d": "Upkeep: %s" % _state(h), "c": Style.MARI})
	if h.size() > 0 and h.owned: rows.append({"n": "Sell the house you live in", "p": "₹" + Store.money(worth(h)), "d": "The money goes to your bank", "f": func(): _paid(worth(h), "House sold"); GameState.home = {}; estate()})
	elif h.size() > 0: rows.append({"n": "Give up the rented house", "d": "No more rent", "f": func(): GameState.home = {}; estate()})
	if h.size() > 0: rows.append({"n": "Send the repair man", "p": "₹%d" % _mend(h), "d": "Paint, taps, wires", "f": func(): if main.life.pay(_mend(h), "House repairs"): book().wear[_hk(h)] = 0.0; estate()})
	for i in book().props.size():
		var q: Dictionary = book().props[i]; rows.append({"n": "House in " + str(q.get("town", q.place)), "head": true})
		rows.append({"n": "Move back in", "d": "The other house stays yours" if h.size() > 0 and h.owned else "", "f": func(): book().props.remove_at(i); keep_old(); GameState.home = {"place": q.place, "x": q.x, "z": q.z, "rent": q.rent, "owned": true, "due": q.due}; estate()})
		rows.append({"n": "Take the key back" if q.let else "Let it to a family", "p": "₹%d a day" % (int(q.rent) / 7), "d": "They pay every morning", "f": func(): q.let = not q.let; estate()}); rows.append({"n": "Sell it", "p": "₹" + Store.money(worth(q)), "f": func(): book().props.remove_at(i); _paid(worth(q), "House sold"); estate()})
	main.board.open("Your houses", "%d in all." % (book().props.size() + (1 if h.size() > 0 and h.owned else 0)), rows)
static func _hk(h: Dictionary) -> String: return "%s/%d/%d" % [h.place, int(h.x), int(h.z)]
static func worn(h: Dictionary) -> float: return float(book().wear.get(_hk(h), 0.0))
static func _state(h: Dictionary) -> String: var w := worn(h); return "like new" if w < 0.2 else ("the paint is getting old" if w < 0.5 else ("the tap drips and a lamp flickers" if w < 0.8 else "it needs repair now"))
static func _mend(h: Dictionary) -> int: return maxi(50, int(worn(h) * int(h.rent) * 4.0))
static func worth(h: Dictionary) -> int: return int(int(h.rent) * 45 * Growth.price(h.get("place", "")) * (0.95 - 0.25 * worn(h)))
func _paid(n: int, why: String) -> void: GameState.bank.open = true; GameState.bank.balance += n; main.life.note(why, n); GameState.toast.emit(why, "₹%s went to your bank." % Store.money(n)); Sfx.play("coin", -6)
func morning() -> void:
	var sum := 0; for q in book().props: if q.get("let", false): sum += int(q.rent) / 7
	if sum > 0: GameState.bank.open = true; GameState.bank.balance += sum; main.life.note("House rent received", sum)
	for h in book().props + ([GameState.home] if GameState.home.size() > 0 else []): book().wear[_hk(h)] = minf(1.0, worn(h) + (0.05 if h.get("let", false) else 0.03))
	var S: Dictionary = book().get("stay", {}); if S.size() > 0 and GameState.day > int(S.until): book().erase("stay"); if main.life.room and main.life.room.kind == "hotelroom": GameState.toast.emit("Check out", "Your last night is over. Thank you for staying.")

# --- the look of the house ----------------------------------------------------------------------------------
func change() -> void:
	var f: Dictionary = main.life.room.f; if not main.life.is_mine(f): GameState.toast.emit("Not your house", "First rent or buy it."); return
	var rows := []; for p in PARTS: rows.append({"n": PARTS[p][0], "p": "₹%s" % Store.money(PARTS[p][2]), "d": "Now: " + _now(f, p), "c": colour(f, p, Color(0.8, 0.75, 0.65)), "f": _choose.bind(p)})
	var h: Dictionary = GameState.home; if h.size() > 0: rows.append({"n": "Upkeep", "p": "₹%d" % _mend(h), "d": _state(h).capitalize(), "f": func(): if main.life.pay(_mend(h), "House repairs"): book().wear[_hk(h)] = 0.0; change()})
	rows.append({"n": "Furniture and things for the wall", "d": "Television, loudspeaker and more: electronics and gift shops.\nWhat you buy stands in the hall by itself."}); main.board.open("Your house", "Workers come at once and are done when you turn round.", rows)
func _now(f: Dictionary, p: String) -> String: var s: Dictionary = book().style.get(key(f), {}); return PARTS[p][1][int(s[p])][0].to_lower() if s.has(p) else "as it was built"
func _choose(p: String) -> void:
	var rows := []; for i in PARTS[p][1].size(): var q: Array = PARTS[p][1][i]; rows.append({"n": q[0], "c": q[1], "p": "₹%s" % Store.money(PARTS[p][2]), "f": _set_part.bind(p, i)})
	main.board.open(PARTS[p][0], "Which colour?", rows, [["Back", change]])
func _set_part(p: String, i: int) -> void:
	if not main.life.pay(PARTS[p][2], PARTS[p][0]): return
	var f: Dictionary = main.life.room.f; var S: Dictionary = book().style; var s: Dictionary = S.get(key(f), {}); s[p] = i; S[key(f)] = s; main.board.close(); refresh(); GameState.count("decor"); GameState.toast.emit(PARTS[p][0], "%s. It looks like another house." % PARTS[p][1][i][0])
## Builds the room again around the player.
func refresh() -> void:
	var L: Life = main.life; var f: Dictionary = L.room.f; var old: Interior = L.room; var n := Interior.make(f); L.room = n; L.add_child(n); old.queue_free(); for q in n.staff: q.player = main.player
func show_trophies() -> void:
	var T := trophies(); main.board.open("Trophies and certificates", "%d so far." % T.size() if T.size() > 0 else "The shelf is empty. Win a race, get a promotion, pass a course.", T.map(func(t): return {"n": t[0], "d": t[1], "p": "Day %d" % (int(t[2]) + 1), "c": Style.MARI}))

# --- hotels --------------------------------------------------------------------------------------------------
static func night(f: Dictionary, c: int) -> int: return int(roundf(ROOMS[c][1] * (0.85 + 0.4 * (absi(hash(key(f))) % 100) / 100.0) * (1.25 if GameState.day % 7 >= 5 else 1.0) / 10.0)) * 10
func stay_at(f: Dictionary) -> Dictionary: var S: Dictionary = book().get("stay", {}); return S if S.size() > 0 and S.place == World.P.id and Vector2(S.x - f.p[0], S.z - f.p[2]).length() < 3 and GameState.day <= int(S.until) else {}
func desk(f: Dictionary) -> void:
	var S := stay_at(f); var rows := []; if S.size() > 0: rows.append({"n": "Go up to room %d" % int(S.no), "d": "%s, until day %d" % [ROOMS[int(S.cat)][0], int(S.until) + 1], "c": Style.MARI, "f": func(): main.board.close(); lift()})
	for c in ROOMS.size(): rows.append({"n": ROOMS[c][0], "d": "%s\n%s · %s" % [ROOMS[c][2], str(World.P.head.name), Life.title(f)], "p": "₹%s a night" % Store.money(night(f, c)), "f": _nights.bind(f, c)})
	rows.append({"n": "Food and drink", "d": "The restaurant is on this floor", "f": func(): main.board.close(); main.play.menu_card(f)}); main.board.open(Life.title(f), "Welcome. Which room, and for how many nights? Weekends cost more.", rows)
func _nights(f: Dictionary, c: int) -> void:
	var rows := []; for n in [1, 2, 3, 5, 7]: var p := int(night(f, c) * n * (1.0 if n < 5 else 0.9)); rows.append({"n": "%d night%s" % [n, "" if n == 1 else "s"], "p": "₹" + Store.money(p), "d": "10% off" if n >= 5 else "", "f": _book_room.bind(f, c, n, p)})
	main.board.open(ROOMS[c][0], ROOMS[c][2], rows, [["Back", desk.bind(f)]])
func _book_room(f: Dictionary, c: int, n: int, p: int) -> void:
	if not main.life.pay(p, "Hotel, %d night%s" % [n, "" if n == 1 else "s"]): return
	book()["stay"] = {"place": World.P.id, "x": f.p[0], "z": f.p[2], "cat": c, "no": 100 * (c + 2) + absi(hash(key(f))) % 20 + 2, "until": GameState.day + n - (1 if GameState.hour < 5 else 0)}; GameState.count("hotel"); main.board.close(); GameState.toast.emit("Room %d" % int(book().stay.no), "Your key. The lift is behind you, on the right."); GameState.more["breakfast"] = c >= 2
func lift() -> void:
	var L: Life = main.life; var S := stay_at(L.room.f); if S.is_empty(): GameState.toast.emit("Lift", "Guests only. Ask at the reception."); return
	var f: Dictionary = L.room.f.duplicate(); f["rk"] = "hotelroom"; f["cat"] = int(S.cat); f["no"] = int(S.no); f.erase("staff"); _ride(func(): L.go_in(f); GameState.toast.emit("Floor %d" % (int(S.cat) + 2), "Room %d is straight ahead." % int(S.no)))
func _ride(f: Callable) -> void:
	var r := main.life.room as RoomsNew; r.lift_doors(true); Sfx.play("click", -6, 1.6); main.life._do("", 1.3, f, Vector3.INF, INF, "The lift is coming")
## The way out of a hotel room leads to the lobby, not to the street.
func leaving() -> bool:
	var L: Life = main.life; if L.room.kind != "hotelroom": return false
	var f: Dictionary = L.room.f.duplicate(); f.erase("rk"); L.go_in(f); L.player.teleport(L.room.position + Vector3(1.6, 0.05, -3.4), 0.0); return true
func sleep_here() -> void:
	var L: Life = main.life; if stay_at(L.room.f).is_empty(): GameState.toast.emit("Your nights are over", "Ask at the reception for one more."); return
	L._lie(L.room.bed, _morning_here)
func _morning_here() -> void:
	main.life._rest(); main.save(); if not GameState.more.get("breakfast", false): GameState.toast.emit("Good morning", "Game saved."); return
	GameState.hunger = minf(GameState.hunger, 0.15); main.living.drink(0.4); GameState.toast.emit("Good morning", "Idli, vada and coffee came to the room. Game saved.")
func minibar() -> void:
	var L: Life = main.life; L._list("Minibar", "Everything costs a little more here.", [["Water · ₹40", _mini.bind(40, "Water", 0.0, 0.5)], ["Cola · ₹80", _mini.bind(80, "Cola", 0.05, 0.35)], ["Cashew nuts · ₹150", _mini.bind(150, "Cashew nuts", 0.2, 0.0)], ["Chocolate · ₹120", _mini.bind(120, "Chocolate", 0.15, 0.0)]])
func _mini(c: int, n: String, e: float, w: float) -> void: if main.life.pay(c, "Minibar"): GameState.hunger = maxf(0, GameState.hunger - e); main.living.drink(w); GameState.toast.emit(n, "Finished in a moment.")
func at_spot(q: Array) -> bool:
	match q[1]:
		"hotel": desk(main.life.room.f)
		"lift": lift()
		"minibar": minibar()
		"house": change()
		"trophies": show_trophies()
		"mall_lift": var up: bool = q[0].y < 2; main.player.set_meta("lift", true); _ride(func(): main.player.teleport(main.life.room.position + Vector3(q[0].x - 0.3, RoomsNew.UP + 0.05 if up else 0.05, q[0].z), -PI / 2))
		_: return false
	return true
