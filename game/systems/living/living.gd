class_name Living extends Node
## Everyday life: thirst, the morning, wounds and their treatment, the fridge, cooking and the machines of the house.
## Kept in GameState.more.living, so it is saved with the game. The numbers come from data/needs.json.
const KEEP := {"thirst": 0.15, "wounds": [], "calm": 0.0, "fridge": {}, "cupboard": {}, "clothes": {}, "floor": 1.0, "ready": {}, "morning": {"day": -1, "did": []}, "rest_day": -1}
## Wounds: [what it is called, how far health comes back by itself, what closes it, price at the doctor]
const WOUND := {"cut": ["A cut", 85.0, ["bandage", "firstaid"], 120], "bruise": ["Bruises", 92.0, ["spray", "firstaid", "tablet_p"], 80], "sprain": ["A sprained ankle", 80.0, ["spray", "firstaid"], 200], "burn": ["A burn", 78.0, ["ointment"], 300], "deep": ["A deep wound", 62.0, [], 900], "bone": ["A broken bone", 55.0, [], 1800]}
const MORNING := [["up", "Get up"], ["teeth", "Brush your teeth"], ["face", "Wash your face"], ["bath", "Take a bath"], ["dress", "Change clothes"], ["food", "Eat breakfast"], ["phone", "Look at the phone"], ["out", "Leave the house"]]
var main: Node
var rules: Dictionary = {}
var shield := false
var _warn := 0
var _outfit := -1

func _ready() -> void: rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/needs.json"))
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("living", {}); for k in KEEP: if not B.has(k): B[k] = KEEP[k].duplicate(true) if KEEP[k] is Dictionary or KEEP[k] is Array else KEEP[k]
	GameState.more["living"] = B; return B

# --- thirst and rest ------------------------------------------------------------------------------
static func thirst() -> float: return float(book().thirst)
func drink(n: float) -> void: var B := book(); B.thirst = clampf(float(B.thirst) - n, 0, 1); _warn = 0 if B.thirst < 0.7 else _warn
## Time passed: h hours of the game's clock.
func hours(h: float, asleep := false) -> void:
	var B := book(); B.thirst = clampf(float(B.thirst) + h * float(rules.thirst_asleep if asleep else rules.thirst_awake) * (1.35 if GameState.hour > 11 and GameState.hour < 16 and not DayNight.indoors else 1.0), 0, 1); B.floor = maxf(0, float(B.floor) - h / 90.0); B.calm = maxf(0, float(B.calm) - h)
	if fresh(): GameState.energy = minf(1, GameState.energy + h * float(rules.tired_awake) * float(rules.fresh_saves_energy))
func fresh() -> bool: var M: Dictionary = book().morning; return int(M.day) == GameState.day and ["teeth", "bath", "food"].all(func(k): return k in M.did)
## After hospital or jail nobody starts again hungry and tired. The levels stand in data/needs.json.
func restore(kind: String) -> void:
	var R: Dictionary = rules[kind]; GameState.health = maxf(GameState.health, float(R.health)); GameState.hunger = minf(GameState.hunger, float(R.hunger)); GameState.energy = maxf(GameState.energy, float(R.energy)); var B := book(); B.thirst = minf(float(B.thirst), float(R.thirst))
func _process(dt: float) -> void:
	if main.state != main.PLAY or get_tree().paused: return
	hours(dt / 60.0); var t := thirst(); var w := 2 if t > 0.95 else (1 if t > 0.75 else 0)
	if w > _warn: GameState.toast.emit("You are thirsty" if w == 1 else "You need water now", "Water, tender coconut or a juice. Every shop has some." if w == 1 else "You get tired twice as fast until you drink.")
	_warn = w; if t > 0.95: GameState.energy = maxf(0, GameState.energy - dt / 60.0 * 0.05)
	if main.store.on: return
	if _outfit != GameState.outfit: _changed()

# --- the morning ------------------------------------------------------------------------------------
func did(k: String) -> void:
	var M: Dictionary = book().morning; if int(M.day) != GameState.day: return
	if k in M.did: return
	M.did.append(k); if fresh() and k in ["teeth", "bath", "food"]: GameState.toast.emit("A good start", "Brushed, bathed and fed: you tire more slowly today.")
func new_morning() -> void:
	var B := book(); B.morning = {"day": GameState.day, "did": ["up"]}; GameState.toast.emit("Morning", "Brush, bathe, eat, or just go. Nothing of it is a must. The list is on the phone, under Me.")
func morning_text() -> String:
	var M: Dictionary = book().morning; if int(M.day) != GameState.day: return "Sleep at home to start the day there."
	return "\n".join(MORNING.map(func(q): return ("✓  " if q[0] in M.did else "–  ") + q[1]))

# --- wounds -----------------------------------------------------------------------------------------
## Called for every blow that hurts. fell: a fall or a crash, not a fist or a bullet.
func hurt(n: float, fell: bool) -> void:
	if n < 14: return
	add_wound(("bone" if n > 46 else ("sprain" if n > 20 else "bruise")) if fell else ("deep" if n > 40 else ("cut" if n > 20 else "bruise")))
func add_wound(k: String) -> void:
	var W: Array = book().wounds; if k in W or W.size() >= 4: return
	W.append(k); GameState.toast.emit(WOUND[k][0], "A hospital has to look at it." if WOUND[k][2].is_empty() else "%s helps. Pharmacies sell it, hospitals treat it." % Goods.info(WOUND[k][2][0]).n)
func cap() -> float:
	var c := 100.0
	for k in book().wounds: c = minf(c, float(WOUND[k][1]))
	return 100.0 if float(book().calm) > 0 and c > 70 else c
func heal(n: float) -> void: GameState.health = maxf(GameState.health, minf(cap(), GameState.health + n))
func lame() -> bool: return float(book().calm) <= 0 and (book().wounds as Array).any(func(k): return k in ["sprain", "bone"])
func treat(k: String) -> void: (book().wounds as Array).erase(k)
## Uses a medicine out of the bag. Says what it did.
func medicine(id: String) -> String:
	if Goods.count(id) <= 0: return "There is none left."
	var W: Array = book().wounds; for k in W.duplicate():
		if id in WOUND[k][2]: Goods.take(id); treat(k); heal(20); return "%s: taken care of." % WOUND[k][0]
	if id == "tablet_p": Goods.take(id); book().calm = 6.0; return "The pain goes away for some hours. It does not heal anything."
	if id == "firstaid" and GameState.health < 99: Goods.take(id); heal(100); return "Cleaned, covered, done."
	return "You are not hurt in a way that this helps." if W.is_empty() else "This does not help against %s." % str(WOUND[W[0]][0]).to_lower()
func use_item(id: String) -> String:
	var q := Goods.info(id); match q.slot:
		"med": return medicine(id)
		"care": return brush() if id.begins_with("paste") else ("Hang it in the bathroom, it is used after a bath." if id == "towel" else "Used by itself when you wash.")
		"ingr": return "For the kitchen. Put it in the fridge or the cupboard, or cook with it."
		"house": return "Used at home, at the machine or with the broom."
		"party": return main.kin.party_word() if "kin" in main else "For a party at home."
		"computer": return main.learn.open_laptop(id) if "learn" in main else "A good machine."
		"gear": return main.arms.gear(id) if main.arms.has_method("gear") else "Kept."
	return ""

# --- the bathroom ------------------------------------------------------------------------------------
func paste() -> String:
	for id in ["paste_s", "paste_m", "paste_h", "paste_l"]: if Goods.count(id) > 0: return id
	return ""
func brush() -> String:
	if Goods.count("brush") <= 0: return "You need a toothbrush. Grocery shops and pharmacies have them."
	var id := paste(); if id == "": return "No toothpaste. The small one costs ₹20."
	Goods.take(id); main.player.rig.hold("brush"); (func(): if main.life.room and main.life.room.has_method("run_tap"): main.life.room.run_tap(1.2)).call(); main.life._do("brush", 4.0, func(): main.player.rig.hold(""); Body.book().teeth = 1.0; GameState.count("brush"); did("teeth"); GameState.toast.emit("Fresh", "%s: %d times left." % [Goods.info(id).n.get_slice(",", 0), Goods.count(id)])); return ""
func _basin(q: Array) -> void:
	var L: Life = main.life; var o := [["Brush your teeth", func(): var t := brush(); if t != "": GameState.toast.emit("Teeth", t)], ["Wash your face", func(): L.room.run_tap(2.2); L._do("splash", 2.2, _faced, q[0], -PI / 2)]]
	if Body.book().beard > 0.05: o.append(["Shave", func(): L.room.run_tap(3.0); L._do("splash", 3.0, func(): main.body.shave(); GameState.toast.emit("Smooth", "Only one small cut."), q[0], -PI / 2)])
	o.append(["Done", L.close]); L.ask("Wash basin", "Teeth: %s. %s" % ["clean" if Body.book().teeth > 0.6 else ("could be better" if Body.book().teeth > 0.2 else "not brushed"), "Toothpaste: " + (str(Goods.info(paste()).n) if paste() != "" else "none in the house")], o)
func _faced() -> void:
	did("face"); GameState.energy = minf(1, GameState.energy + 0.03); GameState.toast.emit("Fresh", "Cold water wakes you up.")
	if Goods.count("facewash") > 0: Goods.take("facewash"); Body.book().wash = minf(1, Body.book().wash + 0.2)
func after_bath() -> void:
	var soap := Goods.count("soap") > 0; var B := Body.book(); var d: float = B.dirt; main.body.wash(); if not soap: B.dirt = d * 0.3; B.wash = 0.7
	if Goods.count("shampoo") > 0: Goods.take("shampoo"); B.wash = 1.0
	if Goods.count("towel") > 0: main.body.wet = 0.0
	did("bath")

# --- clothes ------------------------------------------------------------------------------------------
## Every outfit keeps its own dirt. Changing puts the dirty one on the chair, it does not clean it.
func _changed() -> void:
	var C: Dictionary = book().clothes; var B := Body.book(); if _outfit >= 0 and _outfit in GameState.wardrobe:
		C[str(_outfit)] = [B.dirt, B.mud]; var n: Array = C.get(str(GameState.outfit), [0.0, 0.0]); B.dirt = float(n[0]); B.mud = float(n[1]); main.body.wet = 0.0; main.body._seen = ""; did("dress")
	_outfit = GameState.outfit
func dirty() -> int:
	var n := 0; var C: Dictionary = book().clothes
	for k in C: if int(k) != GameState.outfit and float(C[k][0]) + float(C[k][1]) > 0.12: n += 1
	return n + (1 if Body.book().dirt + Body.book().mud > 0.12 else 0) + int(House.book().get("wet_sheet", 0))
func _laundry(q: Array) -> void:
	var L: Life = main.life; var R: Dictionary = book().ready
	if R.has("wash"):
		if clock() < float(R.wash): GameState.toast.emit("Washing machine", "Still turning. %d minutes more." % ceili((float(R.wash) - clock()) * 60)); return
		R.erase("wash"); book().clothes = {}; main.body.wash_clothes(); GameState.count("laundry"); GameState.toast.emit("Clean clothes", "Dry, warm and folded."); return
	if dirty() == 0: GameState.toast.emit("Washing machine", "Nothing to wash."); return
	L.ask("Washing machine", "%d dirty set%s. %s" % [dirty(), "" if dirty() == 1 else "s", "Washing powder: %d times." % Goods.count("washpow") if Goods.count("washpow") > 0 else "There is no washing powder."], [["Start · 45 minutes", _machine.bind(q)], ["Not now", L.close]])
func _machine(q: Array) -> void:
	if Goods.count("washpow") <= 0: GameState.toast.emit("No washing powder", "₹65 at the grocery."); return
	Goods.take("washpow"); main.life._do("sweep", 1.6, func(): book().ready["wash"] = clock() + 0.75; GameState.toast.emit("Washing", "Come back in 45 minutes."), q[0], INF, "Loading the machine")
static func clock() -> float: return GameState.day * 24.0 + GameState.hour

# --- fridge, cupboard, stove ------------------------------------------------------------------------------
static func amount(id: String) -> int: return Goods.count(id) + int(book().fridge.get(id, 0)) + int(book().cupboard.get(id, 0)) + _caught(id).size()
static func _caught(id: String) -> Array: return SeaLife.catch_().map(func(q): return q[2]) if id == "fish" else (["m_deer", "m_boar"].filter(func(q): return Goods.count(q) > 0) if id == "muttonp" else (["m_hen"] if id == "chickenp" and Goods.count("m_hen") > 0 else []))
## Takes n from wherever it lies: the bag first, then the kitchen.
static func use_up(id: String, n := 1) -> bool:
	if amount(id) < n: return false
	for i in n:
		if Goods.count(id) > 0: Goods.take(id); continue
		var c := _caught(id); if c.size() > 0: Goods.take(c[0]); continue
		for where in ["fridge", "cupboard"]:
			var S: Dictionary = book()[where]; if int(S.get(id, 0)) <= 0: continue
			S[id] = int(S[id]) - 1; if S[id] <= 0: S.erase(id)
			break
	return true
static func edible(id: String) -> bool: return Goods.info(id).get("slot", "") in ["food", "ingr", "cook"]
func store_in(where: String, id: String, n := -1) -> void:
	var k := Goods.count(id) if n < 0 else mini(n, Goods.count(id)); if k <= 0: return
	Goods.take(id, k); var S: Dictionary = book()[where]; S[id] = int(S.get(id, 0)) + k
func take_out(where: String, id: String, n := 1) -> void:
	var S: Dictionary = book()[where]; var k := mini(n, int(S.get(id, 0))); if k <= 0: return
	S[id] = int(S[id]) - k; if S[id] <= 0: S.erase(id)
	GameState.bag[id] = Goods.count(id) + k
func _box_menu(where: String, q: Array) -> void:
	var L: Life = main.life; var S: Dictionary = book()[where]; var cold := where == "fridge"; var o := []
	if cold: o.append(["Drink cold water", func(): main.player.rig.hold("glass"); L._do("drink", 3.0, func(): main.player.rig.hold(""); drink(0.6); heal(10); GameState.toast.emit("Cold water", "That helps."), q[0], PI)])
	var mine := GameState.bag.keys().filter(func(id): return Living.edible(id) and (cold or not Goods.info(id).has("cold"))); if mine.size() > 0: o.append(["Put in what you carry (%d)" % mine.size(), _put_in.bind(where, mine, q)])
	for id in S.keys(): o.append(["%s  x%d" % [Goods.info(id).n, int(S[id])], _box_item.bind(where, id, q)])
	L._list("Fridge" if cold else "Cupboard", "Empty." if S.is_empty() else "%d different things." % S.size(), o if o.size() > 0 else [["Close", L.close]])
func _put_in(where: String, mine: Array, q: Array) -> void:
	for id in mine: store_in(where, id)
	Sfx.play("click", -10, 0.7); GameState.toast.emit("Stored", "It stays there until you take it."); _box_menu(where, q)
func _box_item(where: String, id: String, q: Array) -> void:
	var L: Life = main.life; var i := Goods.info(id); var o := []; if i.slot == "food": o.append(["Eat it", func(): take_out(where, id); _eat(id, false)]); if i.get("eat", 0.0) >= 0.3: o.append(["Warm it in the microwave", func(): take_out(where, id); _warm(id)])
	o.append(["Put one in the bag", func(): take_out(where, id); _box_menu(where, q)]); o.append(["Back", _box_menu.bind(where, q)]); L.ask(i.n, "%d left." % int(book()[where].get(id, 0)), o)
func _eat(id: String, warm: bool) -> void:
	var i := Goods.info(id); var P: Player = main.player; P.rig.hold("glass" if i.get("k", "") == "drink" else "plate"); if Goods.count(id) <= 0: return
	Goods.take(id); main.life._do("drink" if i.get("k", "") == "drink" else "eat", 3.2, func(): P.rig.hold(""); main.life.eat(i.get("eat", 0.2) * (1.15 if warm else 1.0), i.get("heal", 15)); drink(GoodsNew.wets(id)); GameState.toast.emit(i.n, "Hot and good." if warm else "Eaten."), Vector3.INF, INF, i.n); Dining.floor_(main)
func _warm(id: String) -> void:
	var L: Life = main.life
	for s in L.room.spots: if s[1] == "micro": L._do("sweep", 2.4, func(): Sfx.play("coin", -10, 1.6); _eat(id, true), s[0], PI / 2, "Microwave: two minutes"); return
	_eat(id, true)
func can_cook(r: Array) -> Array:      # what is missing
	return r[1].keys().filter(func(id): return amount(id) < int(r[1][id]))
func _stove(q: Array) -> void:
	var L: Life = main.life; var o := []; var ready := Recipes.ALL.filter(func(r): return can_cook(r).is_empty()); var near := Recipes.ALL.filter(func(r): return can_cook(r).size() == 1)
	o.append(["Rice and vegetables, quickly" + ("" if Goods.count("groceries") + Goods.count("fish") > 0 else " · ₹30"), L._cook])
	o.append(["Make tea or coffee", _brew.bind(q)])
	for r in ready: o.append([r[0], cook.bind(r, q)])
	for r in near: o.append(["%s  (needs %s)" % [r[0], str(Goods.info(can_cook(r)[0]).n).get_slice(",", 0).to_lower()], func(): GameState.toast.emit(r[0], "Still missing: %s." % Goods.info(can_cook(r)[0]).n)])
	L._list("Stove", "%d dishes possible with what is in the house." % ready.size(), o)
## A cup at home: what is missing is said, and the shop that has it.
func _brew(q: Array) -> void:
	var o := []; for r in Recipes.ALL: if r[2] in ["f_chai", "f_fcoffee"]: var need: Array = can_cook(r); o.append([r[0] if need.is_empty() else "%s  (needs %s)" % [r[0], ", ".join(need.map(func(id): return str(Goods.info(id).n).get_slice(",", 0).to_lower()))], cook.bind(r, q) if need.is_empty() else func(): GameState.toast.emit(r[0], "The grocery has tea powder, coffee powder, milk and sugar.")])
	o.append(["Back", _stove.bind(q)]); main.life.ask("Tea or coffee", "Boil the milk, watch it, do not look at the phone.", o)
func cook(r: Array, q: Array) -> void:
	var L: Life = main.life; if not can_cook(r).is_empty() or not main.rounds.flame(): return
	main.rounds.cooked()
	for id in r[1]: use_up(id, int(r[1][id]))
	GameState.count("cook"); L._do("sweep", 5.0, func():
		L.skip(0.6); var B := book(); B.fridge[r[2]] = int(B.fridge.get(r[2], 0)) + int(r[3])
		L.ask(r[0], "%d plate%s ready." % [int(r[3]), "" if int(r[3]) == 1 else "s"], [["Eat now", func(): take_out("fridge", r[2]); _eat(r[2], true)], ["Keep it in the fridge", L.close]]), q[0], PI / 2, "Cooking: " + r[0]); Sfx.play("rain", -26, 1.6)
func ate() -> void: if GameState.hour < 12: did("food")

# --- the ways into it: spots in rooms -----------------------------------------------------------------------
## The rooms call this for every spot that Life does not know itself. true when it was used.
func at_spot(q: Array) -> bool:
	match q[1]:
		"wash": _basin(q)
		"fridge": _box_menu("fridge", q)
		"cupboard": _box_menu("cupboard", q)
		"stove": _stove(q)
		"micro": _micro()
		"laundry": _laundry(q)
		"toilet": main.life._do("", 3.0, func(): GameState.toast.emit("", "Wash your hands."), q[3], INF if q.size() < 5 else -PI / 2, "Give me a minute"); main.life.busy["sit"] = 1.0
		"locker": main.arms.locker()
		"mop": _mop(q)
		"doctor": doctor()
		"pharm": main.life._shop([q[0], "shop", "Pharmacy", ["pharmacy"], q[4]])
		"ward": _admit()
		_: return false
	return true
func _micro() -> void:
	var o := []; for id in book().fridge.keys(): if Goods.info(id).slot == "food" and Goods.info(id).get("eat", 0.0) >= 0.3: o.append(["Warm %s" % Goods.info(id).n, func(): take_out("fridge", id); _warm(id)])
	if o.is_empty(): GameState.toast.emit("Microwave", "Nothing cooked in the fridge to warm up."); return
	main.life._list("Microwave", "Which one?", o)
func _mop(q: Array) -> void:
	main.player.rig.hold("broom"); main.life._do("sweep", 6.0, _mopped, q[0], INF, "Cleaning the house")
func _mopped() -> void:
	main.player.rig.hold(""); var ph := Goods.count("phenyl") > 0; if ph: Goods.take("phenyl")
	book().floor = 1.0 if ph else 0.85; main.life.skip(0.4); GameState.count("clean"); GameState.toast.emit("The house shines" if ph else "Swept", "You could eat from this floor." if ph else "With floor cleaner it would shine.")

# --- hospital -------------------------------------------------------------------------------------------------
func doctor() -> void:
	var L: Life = main.life; var W: Array = book().wounds; var o := []; var sum := 0; for k in W: sum += int(WOUND[k][3])
	var t := "Nothing broken, nothing burning. %s" % ("Drink more water." if thirst() > 0.5 else ("Eat something proper." if GameState.hunger > 0.6 else ("Sleep more." if GameState.energy < 0.4 else "You are healthier than I am.")))
	if W.size() > 0: t = "%s. This has to be treated." % " and ".join(W.map(func(k): return str(WOUND[k][0]).to_lower())).capitalize(); o.append(["Treat everything · ₹%d" % sum, func(): if L.pay(sum, "Treatment"): _treated()])
	if W.size() > 0 and L.have() < sum: o.append(["I cannot pay that", func(): _free_care()])
	if W.is_empty() and GameState.health < 99: o.append(["Check-up · ₹50", func(): if L.pay(50, "Hospital"): GameState.health = 100; L.skip(0.5); GameState.toast.emit("All better", "Rest well and drink water.")])
	o.append(["Medical certificate · ₹100", _paper])
	if W.has("bone") or W.has("deep") or GameState.energy < 0.3: o.append(["Stay for the night · ₹400", _admit])
	o.append(["Thank you, doctor", L.close]); L.ask("Doctor", t, o)
func _paper() -> void:
	if not book().wounds.is_empty(): GameState.toast.emit("The doctor", "First get well, then you get your paper."); return
	if main.life.pay(100, "Medical certificate"): GameState.more["fit_paper"] = GameState.day + 180; GameState.toast.emit("Certificate", "Fit for work, good for 180 days. Some offices ask for it.")
func _treated() -> void:
	var L: Life = main.life; L._do("", 4.0, func(): book().wounds = []; main.body.limp = 0; GameState.health = maxf(GameState.health, 90); L.skip(1.0); GameState.count("treated"); GameState.toast.emit("Treated", "Cleaned, stitched and covered. One hour."), Vector3.INF, INF, "The doctor is treating you")
## A government hospital sends nobody away: slower, no bill.
func _free_care() -> void: book().wounds = []; main.life.skip(5.0); GameState.health = maxf(GameState.health, 75); GameState.toast.emit("Treated", "Five hours in the queue, but no bill.")
func _admit() -> void:
	var L: Life = main.life; if not L.pay(400, "Hospital bed"): return
	L._lie(L.room.bed , func(): L._rest(); book().wounds = []; main.body.limp = 0; restore("hospital"); GameState.health = 100; GameState.toast.emit("Good morning", "The nurse says you can go home."))

# --- the saved place ---------------------------------------------------------------------------------------------
## Written with every save: inside the own house, or at the wheel of which vehicle.
func remember() -> void:
	var L: Life = main.life; var P: Player = main.player; GameState.more.erase("where")
	if L.room:
		if L.room.f.t == "home" and L.is_mine(L.room.f): GameState.more["where"] = {"k": "home", "p": [L.room.f.p[0], L.room.f.p[2]]}
		elif L.room.kind == "hotelroom": GameState.more["where"] = {"k": "hotel"}
	elif P.vehicle and not P.vehicle is Horse and not P.vehicle is Aeroplane and not P.vehicle is Boat and not L.shift.has("v") and not main.race.active():
		var v: Vehicle = P.vehicle; var p := v.global_position; GameState.more["where"] = {"k": "car", "v": v.kind, "p": [p.x, p.y, p.z], "yaw": v.rotation.y, "own": v.get_meta("own", -1), "tint": v.tint.to_html(false)}
func back_in() -> void:
	var W: Dictionary = GameState.more.get("where", {}); GameState.more.erase("where"); if W.is_empty(): return
	if W.k == "home":
		for h in main.life.homes(): if main.life.is_mine(h) and (not W.has("p") or Vector2(h.p[0] - W.p[0], h.p[2] - W.p[1]).length() < 3): main.life.go_in(h); return
	elif W.k == "hotel":
		for f in World.P.head.get("facilities", []): if f.t == "hotel" and not main.dwell.stay_at(f).is_empty(): var S: Dictionary = main.dwell.stay_at(f); var g: Dictionary = f.duplicate(); g["rk"] = "hotelroom"; g["cat"] = int(S.cat); g["no"] = int(S.no); main.life.go_in(g); return
	elif Vehicle.SPECS.has(W.v):
		var v := Vehicle.make(W.v, Transform3D(Basis(Vector3.UP, float(W.yaw)), Vector3(W.p[0], maxf(W.p[1], World.ground(Vector3(W.p[0], W.p[1], W.p[2]))) + 0.1, W.p[2])), Color(str(W.tint))); v.process_mode = Node.PROCESS_MODE_PAUSABLE
		for o in main.vehicles.duplicate(): if is_instance_valid(o) and o.global_position.distance_to(v.position) < 4.5: main.vehicles.erase(o); o.queue_free()
		main.add_child(v); main.vehicles.append(v); if int(W.own) >= 0 and int(W.own) < GameState.garage.size(): v.set_meta("own", int(W.own)); Tasks.dress(v, GameState.garage[int(W.own)])
		main.player.enter_vehicle(v)
## Two shopping bags in the hand for the way home.
func carry() -> void: main.player.rig.hold("bags"); get_tree().create_timer(40.0, false).timeout.connect(func(): if main.player.rig._held_n == "bags": main.player.rig.hold(""))
