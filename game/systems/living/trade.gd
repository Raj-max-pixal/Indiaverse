class_name Trade extends Node
## Money between people: prices that move with day, weather, festival and demand; the trolley and the till; the tailor; your own shops with staff, reviews and rivals.
const FRESH := ["onion", "tomato", "potato", "greens", "brinjal", "coconutp", "banana", "fruit", "eggs", "chickenp", "muttonp", "fish", "seer", "prawns", "crab", "sardine", "fishes", "groceries"]
static var me: Trade
var main: Node
var cart := {}
var on := false                 # the shelves are open and things go into the trolley
var has_trolley := false
func _ready() -> void: me = self
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("trade", {}); for k in ["sold", "shops"]: if not B.has(k): B[k] = {}
	GameState.more["trade"] = B; return B
## Packets have a printed price. What grows, swims or shines costs more or less every day.
static func factor(id: String) -> float:
	var q := Goods.info(id); var slot: String = q.get("slot", ""); var live: bool = id in FRESH or slot in ["jewel", "neck", "ring"] or id in ["flower", "roses", "jasmine"]; if not live: return 1.0
	var h := hash("%s%d%s" % [id, GameState.day, World.P.id if World.P else ""]); var k := 1.0 + ((absi(h) % 1000) / 1000.0 - 0.5) * 0.24; k += minf(0.4, float(book().sold.get(id, 0.0)) * 0.04)
	if Weather.rain > 0.5 and id in FRESH: k += 0.10
	if Fair.festival(GameState.day) != "": k += 0.15
	return k
static func price(id: String) -> int: var p: int = int(Goods.info(id).p); var k := factor(id) * Growth.relief(); return p if k == 1.0 else maxi(1, roundi(p * k))
func sold(id: String, n := 1) -> void: var S: Dictionary = book().sold; S[id] = float(S.get(id, 0.0)) + n

# --- the trolley ---------------------------------------------------------------------------------------------
func add(id: String) -> void: cart[id] = int(cart.get(id, 0)) + 1; Sfx.play("click", -10)
func total() -> int:
	var s := 0; for id in cart: s += price(id) * int(cart[id])
	return s
func count() -> int:
	var s := 0; for id in cart: s += int(cart[id])
	return s
func line() -> String: return "In the trolley: %d things, ₹%s" % [count(), Store.money(total())]
func shelf(q: Array) -> void:
	if not has_trolley: GameState.toast.emit("Take a trolley first", "They stand beside the way in."); return
	on = true; main.store.open(q[3], str(q[2]).trim_prefix("Shelf: "))
func _process(_dt: float) -> void: if on and not main.store.on: on = false
func till() -> void:
	var L: Life = main.life; if cart.is_empty(): GameState.toast.emit("Till", "Nothing in the trolley yet."); return
	var t := ""; for id in cart.keys().slice(0, 5): t += "%s x%d  ₹%d\n" % [str(Goods.info(id).n).get_slice(",", 0), int(cart[id]), price(id) * int(cart[id])]
	L.ask("Till", t + "Together ₹%s. Bag?" % Store.money(total()), [["Pay and carry it", _pay.bind(false)], ["Pay, and send it to my house · ₹40", _pay.bind(true)], ["Put everything back", func(): cart = {}; GameState.toast.emit("Till", "No problem. Next, please.")], ["One moment", L.close]])
func _pay(send: bool) -> void:
	if send and GameState.home.is_empty(): GameState.toast.emit("No address", "You have no house to send it to."); return
	if not main.life.pay(total() + (40 if send else 0), "Supermarket"): return
	for id in cart:
		sold(id, int(cart[id])); for i in int(cart[id]): Goods.give(id); if send and Living.edible(id): main.living.store_in("fridge" if Goods.info(id).has("cold") else "cupboard", id)
	cart = {}; has_trolley = false; GameState.count("buy"); GameState.toast.emit("Thank you, come again", "It is already in your kitchen." if send else "Two bags, one in each hand."); Sfx.play("coin", -6); if not send: main.living.carry()
## Nobody walks out with an unpaid trolley without being asked.
func leaving() -> bool:
	if cart.is_empty(): has_trolley = false; return false
	var L: Life = main.life; L.ask("Guard", "The bill, please? ₹%s." % Store.money(total()), [["Pay now", _pay.bind(false)], ["Leave the trolley here", func(): cart = {}; has_trolley = false; L.go_out()], ["Run", func(): _run()], ["Stay", L.close]]); return true
func _run() -> void:
	for id in cart: for i in int(cart[id]): Goods.give(id)
	cart = {}; has_trolley = false; main.life.go_out(); main.traffic.crime("rob", main.player, main.player.global_position)

# --- the tailor ------------------------------------------------------------------------------------------------
func tailor() -> void:
	var L: Life = main.life; var W: Dictionary = book().get("stitch", {})
	if W.size() > 0:
		if GameState.day < int(W.day): GameState.toast.emit("Tailor", "Tomorrow morning. The buttons are still missing."); return
		book().erase("stitch"); if not int(W.o) in GameState.wardrobe: GameState.wardrobe.append(int(W.o))
		L.wear(int(W.o)); GameState.toast.emit(Goods.OUTFITS[int(W.o)][0], "It fits as if you had been born in it."); return
	var rows := []; for i in Goods.OUTFITS.size(): if not i in GameState.wardrobe and rows.size() < 12: rows.append({"n": Goods.OUTFITS[i][0], "p": "₹%d" % (700 + i % 5 * 150), "d": "Cloth and stitching. Ready tomorrow", "f": _stitch.bind(i, 700 + i % 5 * 150)})
	main.board.open("The tailor", "Stand straight. Arms up. What shall it be?", rows)
func _stitch(i: int, p: int) -> void: if main.life.pay(p, "Tailor"): book()["stitch"] = {"o": i, "day": GameState.day + 1}; main.board.close(); GameState.toast.emit("Measured", "Come back tomorrow.")

# --- your own shops ----------------------------------------------------------------------------------------------
const SAY := [["The shelves were half empty.", "I waited twenty minutes.", "Dear for what it is."], ["All right. Nothing special.", "Good, but only one person at the counter."], ["Friendly people, fresh goods.", "Best shop in the street.", "My mother sends me only here."]]
static func shop(k: String) -> Dictionary:
	var S: Dictionary = book().shops; if not S.has(k): S[k] = {"staff": 1, "price": 1.0, "name": 0.5, "talk": [], "last": 0}
	return S[k]
## What a shop earns in a day: how many come depends on its name, its price beside the rivals, staff, goods and the day.
static func earns(k: String, o: Dictionary) -> int:
	var s := shop(k); var rivals := 0; if World.P and o.place == World.P.id: for f in World.P.head.get("facilities", []): if f.t == o.t: rivals += 1
	var crowd := (0.55 + 0.9 * float(s.name)) * (1.0 - 0.02 * mini(10, rivals)) * clampf(1.0 + Town.rival(o.t) - float(s.price), 0.4, 1.3) * (1.25 if GameState.day % 7 >= 5 else 1.0) * (1.4 if Fair.festival(GameState.day) != "" else 1.0) * (0.85 if Weather.rain > 0.5 else 1.0); crowd = minf(crowd, 0.65 + 0.45 * int(s.staff))
	return int(Tasks.TRADE[o.t][1] * (0.15 + 0.85 * float(o.stock)) * crowd * float(s.price) * Firms.factor(o, s)) - (int(s.staff) - 1) * 90 - Firms.costs(o, s)
func morning() -> void:
	var S: Dictionary = book().sold; for id in S.keys(): S[id] = float(S[id]) * 0.6 - 0.2; if S[id] <= 0: S.erase(id)
	for k in GameState.owned:
		var o: Dictionary = GameState.owned[k]; var s := shop(k); var good := clampf(0.25 + 0.45 * float(o.stock) + 0.12 * (int(s.staff) - 1) - (float(s.price) - 1.0) * 1.4, 0, 1); s.name = clampf(lerpf(float(s.name), good, 0.25), 0.05, 1.0)
		var i := 0 if good < 0.35 else (1 if good < 0.65 else 2); var r: Array = s.talk; r.push_front([i, SAY[i][randi() % SAY[i].size()], GameState.day]); s.talk = r.slice(0, 4)
func manage(k: String) -> void:
	var o: Dictionary = GameState.owned[k]; var s := shop(k); var e := earns(k, o); var c := int(Tasks.TRADE[o.t][1] * 0.8 * (1.0 - o.stock)); var again := manage.bind(k); var stars := "★".repeat(1 + roundi(float(s.name) * 4))
	var rows := [{"n": "Order goods", "p": "₹%s" % Store.money(c), "d": "Shelves %d%% full" % roundi(o.stock * 100), "f": func(): main.tasks.restock(k); again.call()}, {"n": "Take one more person", "p": "₹90 a day", "d": "%d working now. More people serve more customers" % int(s.staff), "f": func(): s.staff = mini(5, int(s.staff) + 1); again.call()}, {"n": "Let one person go", "d": "The owner alone can run it badly", "f": func(): s.staff = maxi(1, int(s.staff) - 1); again.call()}]
	for q in [[0.85, "Cheap prices", "More come, less on each"], [1.0, "Usual prices", "As in the next street"], [1.2, "High prices", "Fewer come, and they talk about it"]]: rows.append({"n": q[1] + ("   (now)" if is_equal_approx(float(s.price), q[0]) else ""), "d": q[2], "f": func(): s.price = q[0]; again.call()})
	rows.append_array(main.firms.rows(k)); rows.append({"n": "Sell the shop", "p": "₹%s" % Store.money(value(k)), "d": "A good name makes it dearer", "f": func(): var v := value(k); GameState.owned.erase(k); book().shops.erase(k); main.dwell._paid(v, "Shop sold"); main.board.close()}); rows.append({"n": "What customers say", "head": true})
	for t in s.talk: rows.append({"n": ["★★", "★★★", "★★★★★"][int(t[0])], "d": "%s  Day %d" % [t[1], int(t[2]) + 1], "c": [Style.VERM, Style.MARI, Style.TEAL][int(t[0])]})
	main.board.open("%s  %s" % [o.name, stars], "Tomorrow about ₹%s if nothing changes." % Store.money(e), rows)
static func value(k: String) -> int: return int(int(GameState.owned[k].paid) * (0.6 + 0.6 * float(shop(k).name)))
func at_spot(q: Array) -> bool:
	match q[1]:
		"aisle": shelf(q)
		"till": till()
		"trolley": has_trolley = true; GameState.toast.emit("Trolley", "Walk along the shelves, then to the till."); Sfx.play("click", -6)
		"tailor": tailor()
		_: return false
	return true
