class_name Firms extends Node
## Work of an owner: opening hours, growing a shop, the menu of a kitchen, bookings of a hotel, complaints, the account book and its tax;
## and three companies that use your own vehicles: taxis, deliveries and rental. Everything is settled once a day, in the morning.
var main: Node
const HOURS := [["One shift, 9 to 6", 1.0, 0], ["Two shifts, 7 to 11", 1.35, 35], ["Open day and night", 1.55, 80]]        # crowd, more wages for each person
const KITCHEN := ["food", "tea", "coffee", "pizza", "burger", "momo", "bakery", "cakes"]
## dish: [name, when it sells well, cost beside the usual]
const DISHES := {"meals": ["Full meals on a banana leaf", "", 1.0], "biryani": ["Sunday biryani", "weekend", 1.15], "bajji": ["Hot bajji and ginger tea", "rain", 0.9], "curd": ["Curd rice and pickle", "heat", 0.85], "juice": ["Lime and sugar-cane juice", "heat", 0.8], "soup": ["Pepper rasam and soup", "rain", 0.85], "sweets": ["Fresh sweets", "festival", 1.1], "tiffin": ["Idli, vada, pongal", "", 0.95], "kids": ["Small plates for children", "weekend", 0.9]}
const COOKS := [["No own cook", 0, 0.0], ["A good cook", 160, 0.12], ["A cook people talk about", 380, 0.26]]
const WHAT := {"kitchen": ["The food was cold and I waited half an hour.", "There was a small stone in the rice."], "hotel": ["There was no hot water in the morning.", "The room next door was loud the whole night."], "shop": ["The thing broke on the second day.", "Your person at the counter was rude to my mother.", "I was given the wrong change."], "firm": ["The driver came forty minutes late.", "The parcel was wet.", "The seat was dirty."]}
const PEOPLE := ["Meena", "Farida", "Joseph", "Lakshmi", "Harpreet", "Arjun", "Nazeer", "Shanthi", "Bala", "Ritu", "Thomas", "Gowri"]
const KINDS := {"taxi": {"n": "Taxi company", "p": 3000, "v": ["auto", "taxi", "car", "hatch", "sedan", "suv", "luxury"], "d": "Your autos and cars carry people all day. Each needs a driver.", "drv": 180},
	"delivery": {"n": "Delivery company", "p": 2500, "v": ["cycle", "escooter", "scooter", "moped", "bike", "streetbike", "auto", "pickup", "van", "lorry"], "d": "Food, parcels, furniture. Each vehicle needs a rider.", "drv": 150},
	"rental": {"n": "Vehicle rental", "p": 4000, "v": ["cycle", "escooter", "scooter", "moped", "bike", "streetbike", "racer", "cruiser", "car", "hatch", "sedan", "suv", "luxury", "sport"], "d": "Visitors take them for the day. No drivers, but more wear.", "drv": 0}}
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("firms", {}); for q in [["co", {}], ["cases", []], ["tax", 0], ["tax_day", 0]]: if not B.has(q[0]): B[q[0]] = q[1]
	GameState.more["firms"] = B; return B
static func group(t: String) -> String: return "kitchen" if t in KITCHEN else ("hotel" if t == "hotel" else "shop")
static func level(s: Dictionary) -> int: return int(s.get("level", 1))
static func suits(dish: String) -> float:
	var hot := Season.now() == 1 or Season.heat() > 0.5; match str(DISHES[dish][1]):
		"rain": return 1.5 if Weather.rain > 0.3 or Season.now() == 2 else 0.8
		"heat": return 1.4 if hot and Weather.rain < 0.3 else 0.85
		"weekend": return 1.4 if GameState.day % 7 >= 5 else 0.85
		"festival": return 1.7 if Fair.festival(GameState.day) != "" else 0.95
	return 1.05
## How much more, or less, a shop earns through what is set here; 1.0 when nothing was touched.
static func factor(o: Dictionary, s: Dictionary) -> float:
	var k: float = HOURS[int(s.get("hours", 0))][1] * (1.0 + 0.45 * (level(s) - 1)); var m: Array = s.get("menu", [])
	if m.size() > 0:
		var f := 0.0; for d in m: if DISHES.has(d): f += suits(d) / m.size()
		k *= f * (0.82 + 0.06 * m.size())
	return k * (1.0 + float(COOKS[int(s.get("cook", 0))][2]) if group(o.t) == "kitchen" else 1.0)
static func costs(o: Dictionary, s: Dictionary) -> int: return int(HOURS[int(s.get("hours", 0))][2]) * int(s.get("staff", 1)) + (int(COOKS[int(s.get("cook", 0))][1]) if group(o.t) == "kitchen" else 0)
static func grow_price(o: Dictionary, s: Dictionary) -> int: return int(int(o.paid) * 0.45 * level(s) / 100.0) * 100
# --- the pages of one shop -----------------------------------------------------------------
func rows(k: String) -> Array:
	var o: Dictionary = GameState.owned[k]; var s := Trade.shop(k); var again: Callable = main.trade.manage.bind(k); var h := int(s.get("hours", 0)); var r := []; var next := (h + 1) % 3
	for c in book().cases: if c.k == k: r.append({"n": "A complaint from %s" % c.who, "d": c.what, "c": Style.VERM, "f": answer.bind(c, again)})
	r.append({"n": "Working times: " + HOURS[h][0], "d": "Change to: %s%s" % [HOURS[next][0], ", ₹%d a day for each person" % HOURS[next][2] if HOURS[next][2] > 0 else ""], "f": func(): s["hours"] = next; again.call()})
	if level(s) < 4: r.append({"n": "Make it bigger, size %d" % (level(s) + 1), "p": "₹" + Store.money(grow_price(o, s)), "d": "Room for half as many customers again. It needs three stars", "f": grow.bind(k, again)})
	if group(o.t) == "kitchen": r.append({"n": "The menu", "d": ", ".join((s.get("menu", []) as Array).map(func(d): return DISHES[d][0])) if s.get("menu", []).size() > 0 else "Choose three dishes that fit the weather and the day", "f": menu.bind(k)}); var c := (int(s.get("cook", 0)) + 1) % 3; r.append({"n": "Kitchen: " + COOKS[int(s.get("cook", 0))][0], "d": "Change to: %s%s" % [COOKS[c][0], ", ₹%d a day" % COOKS[c][1] if COOKS[c][1] > 0 else ""], "f": func(): s["cook"] = c; again.call()})
	if o.t == "hotel": r.append({"n": "Bookings", "d": "%d of %d rooms taken tonight, %d people ask for a room" % [taken(s, GameState.day), rooms(s), s.get("ask", []).size()], "f": bookings.bind(k)})
	r.append({"n": "Account book", "d": "Money in and out of the last days", "f": accounts.bind(k)}); return r
func grow(k: String, again: Callable) -> void:
	var o: Dictionary = GameState.owned[k]; var s := Trade.shop(k); if float(s.name) < 0.45: GameState.toast.emit("Not yet", "People must like it first: three stars."); return
	if main.life.pay(grow_price(o, s), "Building work"): s["level"] = level(s) + 1; GameState.count("grown"); GameState.toast.emit("Bigger", "%s has a second counter and new shelves." % o.name); again.call()
func menu(k: String) -> void:
	var s := Trade.shop(k); var m: Array = s.get("menu", []); var r := []
	for d in DISHES: r.append({"n": ("✓  " if d in m else "") + DISHES[d][0], "d": {"": "Sells every day", "rain": "Best on rainy days", "heat": "Best on hot days", "weekend": "Best on Saturday and Sunday", "festival": "Best on festival days"}[DISHES[d][1]] + (".  Good today" if suits(d) > 1.2 else ""), "c": Style.TEAL if d in m else Style.INK, "f": dish.bind(k, d)})
	r.append({"n": "Back", "f": main.trade.manage.bind(k)}); main.board.open("The menu", "Three dishes stand on the board outside. %d chosen." % m.size(), r)
func dish(k: String, d: String) -> void:
	var s := Trade.shop(k); var m: Array = s.get("menu", []); if d in m: m.erase(d)
	else: m.append(d); while m.size() > 3: m.pop_front()
	s["menu"] = m; menu(k)
# --- a hotel -------------------------------------------------------------------------------
static func rooms(s: Dictionary) -> int: return 5 + 5 * level(s)
static func taken(s: Dictionary, day: int) -> int: return (s.get("stay", []) as Array).filter(func(b): return day >= int(b.from) and day < int(b.from) + int(b.nights)).size()
func bookings(k: String) -> void:
	var s := Trade.shop(k); var r := []
	for b in s.get("ask", []): r.append({"n": "%s, %d person%s" % [b.who, int(b.n), "" if int(b.n) == 1 else "s"], "p": "₹" + Store.money(int(b.pay)), "d": "From day %d for %d night%s. %s" % [int(b.from) + 1, int(b.nights), "" if int(b.nights) == 1 else "s", b.why], "c": Style.MARI, "f": accept.bind(k, b)})
	if r.is_empty(): r.append({"n": "Nobody asks today", "head": true})
	r.append({"n": "The next days", "head": true}); for d in 5: r.append({"n": "Day %d" % (GameState.day + d + 1), "d": "%d of %d rooms taken" % [taken(s, GameState.day + d), rooms(s)]})
	r.append({"n": "Back", "f": main.trade.manage.bind(k)}); main.board.open("Bookings", "Touch a request to give the room.", r)
func accept(k: String, b: Dictionary) -> void:
	var s := Trade.shop(k); for d in int(b.nights): if taken(s, int(b.from) + d) >= rooms(s): GameState.toast.emit("Full", "On day %d there is no room left." % (int(b.from) + d + 1)); return
	s.ask.erase(b); var st: Array = s.get("stay", []); st.append(b); s["stay"] = st; main.dwell._paid(int(b.pay), "Hotel booking"); Sfx.play("coin", -6); bookings(k)
static func _ask(s: Dictionary) -> void:
	var a: Array = (s.get("ask", []) as Array).filter(func(b): return int(b.from) > GameState.day); var n := 1 + int(float(s.get("name", 0.5)) * 3.5) + (3 if Fair.festival(GameState.day + 1) != "" else 0)
	for i in n:
		if a.size() >= 8: break
		var p := randi() % 4 + 1; var ni := randi() % 3 + 1; a.append({"who": PEOPLE[randi() % PEOPLE.size()], "n": p, "nights": ni, "from": GameState.day + 1 + randi() % 3, "pay": int((620 + 160 * p) * ni * float(s.get("price", 1.0)) / 10.0) * 10, "why": ["Here for a wedding.", "An exam in the morning.", "Temple visit with the family.", "Work for the company.", "Holidays, with a view please."][randi() % 5]})
	s["ask"] = a; s["stay"] = (s.get("stay", []) as Array).filter(func(b): return int(b.from) + int(b.nights) > GameState.day)
# --- complaints ----------------------------------------------------------------------------
func complain(k: String, called: String, g: String) -> Dictionary:
	var L: Array = WHAT[g]; var c := {"k": k, "who": PEOPLE[randi() % PEOPLE.size()], "what": L[randi() % L.size()], "day": GameState.day}; book().cases.append(c); Phone.msg("Customer of " + called, "%s I want an answer. %s" % [c.what, c.who]); return c
func answer(c: Dictionary, then := Callable()) -> void:
	main.board.close(); var fee := 120 + (absi(hash(c.who + c.what)) % 5) * 60
	main.life.ask(c.who, c.what, [["I am sorry. Here is your money back · ₹%d" % fee, func(): if main.life.pay(fee, "Refund"): _settle(c, 0.07, "Thank you. That is how it should be.", then)], ["I am sorry. It will not happen again", _settle.bind(c, 0.02, "All right. I will come once more.", then)], ["That is your own fault", _settle.bind(c, -0.10, "Everybody in the street will hear of this!", then)]])
func _settle(c: Dictionary, d: float, say: String, then: Callable) -> void:
	book().cases.erase(c); var s := _named(c.k); if s.size() > 0: s["name"] = clampf(float(s.get("name", 0.5)) + d, 0.05, 1.0)
	main.life.close(); GameState.toast.emit(c.who, say); GameState.count("answered"); if then.is_valid(): then.call()
func _named(k: String) -> Dictionary: return book().co.get(k, {}) if KINDS.has(k) else (Trade.shop(k) if GameState.owned.has(k) else {})
# --- the account book ------------------------------------------------------------------------
static func note(s: Dictionary, got: int, spent: int) -> void: var b: Array = s.get("book", []); b.push_front([GameState.day, got, spent]); s["book"] = b.slice(0, 7)
func accounts(k: String) -> void:
	var s := _named(k); var r := []; var sum := 0; for q in s.get("book", []): sum += int(q[1]) - int(q[2]); r.append({"n": "Day %d" % (int(q[0]) + 1), "p": "₹" + Store.money(int(q[1]) - int(q[2])), "d": "In ₹%s, wages and costs ₹%s" % [Store.money(int(q[1])), Store.money(int(q[2]))]})
	if r.is_empty(): r.append({"n": "The first page is written tomorrow morning", "head": true})
	r.append({"n": "Business tax to pay", "p": "₹" + Store.money(int(book().tax)), "d": "Six rupees of every hundred earned. Pay before day %d" % (int(book().tax_day) + 15) if int(book().tax) > 0 else "Nothing is open", "c": Style.MARI, "f": func(): if int(book().tax) > 0 and main.life.pay(int(book().tax), "Business tax"): book().tax = 0; book().tax_day = GameState.day; accounts(k)})
	r.append({"n": "Back", "f": company.bind(k) if KINDS.has(k) else main.trade.manage.bind(k)}); main.board.open("Account book", "The last days together: ₹%s" % Store.money(sum), r)
# --- companies with your own vehicles ---------------------------------------------------------
func companies() -> void:
	var r := []; for k in KINDS: var on: bool = book().co.has(k); r.append({"n": KINDS[k].n, "p": "" if on else "₹" + Store.money(KINDS[k].p), "d": "%d vehicles at work" % fleet(k).size() if on else KINDS[k].d, "c": Style.TEAL if on else Style.INK, "f": company.bind(k) if on else found_.bind(k)})
	main.board.open("Your companies", "They use the vehicles in your garage. A permit is paid once.", r)
func found_(k: String) -> void:
	if not main.life.pay(KINDS[k].p, KINDS[k].n): return
	book().co[k] = {"name": 0.5, "book": []}; GameState.count("company"); Sfx.play("complete", -6); Phone.msg("Transport office", "The permit for your %s is ready. Put vehicles to work." % KINDS[k].n.to_lower()); company(k)
static func fleet(k: String) -> Array: return GameState.garage.filter(func(g): return g.get("firm", "") == k)
static func at_work(i: int) -> String: return str(GameState.garage[i].get("firm", "")) if i < GameState.garage.size() else ""
static func day_income(k: String, g: Dictionary) -> int:
	var s: Dictionary = g.get("st", {}); var e := float(s.get("engine", 100.0)); if e < 40.0 or g.has("gone"): return 0
	var c: Dictionary = book().co.get(k, {}); var p := float(Motors.new_price(g)); var base: float = {"taxi": 330.0 + p * 0.0045, "delivery": 270.0 + p * 0.0040, "rental": 40.0 + p * 0.0125}[k]; return int(base * (0.55 + 0.9 * float(c.get("name", 0.5))) * (0.6 + 0.4 * e / 100.0) * (1.25 if k == "rental" and GameState.day % 7 >= 5 else 1.0))
static func fix_price(g: Dictionary) -> int: var s: Dictionary = g.get("st", {}); return int((100.0 - float(s.get("engine", 100))) * 22 + (100.0 - float(s.get("body", 100))) * 14)
func company(k: String) -> void:
	var K: Dictionary = KINDS[k]; var c: Dictionary = book().co[k]; var r := []; var sum := 0
	for q in book().cases: if q.k == k: r.append({"n": "A complaint from %s" % q.who, "d": q.what, "c": Style.VERM, "f": answer.bind(q, company.bind(k))})
	for g in GameState.garage:
		if not g.kind in K.v: continue
		var mine: bool = g.get("firm", "") == k; var inc := day_income(k, g); if mine: sum += inc - int(K.drv)
		var other: String = g.get("firm", ""); r.append({"n": ("✓  " if mine else "") + Motors.name_of(g), "p": "₹%d a day" % inc, "d": ("At work. " if mine else ("Works for your %s. " % KINDS[other].n.to_lower() if KINDS.has(other) else "In the garage. ")) + ("Engine %d%%." % int(g.get("st", {}).get("engine", 100))) + (" Driver ₹%d a day." % K.drv if K.drv > 0 else ""), "c": Style.TEAL if mine else Style.INK, "f": put.bind(k, g)})
		if fix_price(g) > 400 and mine: r.append({"n": "Repair " + Motors.name_of(g), "p": "₹" + Store.money(fix_price(g)), "d": "Tired vehicles earn less and customers complain", "f": func(): if main.life.pay(fix_price(g), "Repairs"): g.st.engine = 100.0; g.st.body = 100.0; company(k)})
	if r.is_empty(): r.append({"n": "None of your vehicles fits", "d": "Buy one in the showroom first", "head": true})
	r.append({"n": "Account book", "f": accounts.bind(k)}); r.append({"n": "All companies", "f": companies}); main.board.open("%s  %s" % [K.n, "★".repeat(1 + roundi(float(c.name) * 4))], "Tomorrow about ₹%s. Touch a vehicle to send it to work or bring it home." % Store.money(sum), r)
func put(k: String, g: Dictionary) -> void:
	if g.get("firm", "") == k: g.erase("firm")
	else:
		if g.has("gone"): GameState.toast.emit("It was stolen", "First the police must find it."); return
		if not g.has("st"): var s := Garage.FRESH.duplicate(true); s.plate = str(g.get("reg", Motors.number())); s.service = 5000.0; g["st"] = s
		g["firm"] = k; var i: int = GameState.garage.find(g); for v in main.vehicles.duplicate(): if is_instance_valid(v) and v.get_meta("own", -1) == i and v != main.player.vehicle: main.vehicles.erase(v); v.queue_free()
	Sfx.play("click", -8); company(k)
# --- every morning ------------------------------------------------------------------------
func morning() -> void:
	var B := book(); var all := 0; var lines := []
	for k in GameState.owned:
		var o: Dictionary = GameState.owned[k]; if not Tasks.TRADE.has(o.t): continue
		var s := Trade.shop(k); var net := Trade.earns(k, o); var c := costs(o, s) + (int(s.staff) - 1) * 90; note(s, net + c, c); all += maxi(0, net); if o.t == "hotel": _ask(s); if s.ask.size() > 0: lines.append("%d ask for a room in %s" % [s.ask.size(), o.name])
		if randf() < 0.05 + 0.25 * (1.0 - float(s.name)) and not B.cases.any(func(q): return q.k == k): complain(k, o.name, group(o.t))
	for k in B.co:
		var c: Dictionary = B.co[k]; var got := 0; var out := 0; var tired := 0; for g in fleet(k):
			var inc := day_income(k, g); got += inc; out += int(KINDS[k].drv); var s: Dictionary = g.get("st", {}); if inc == 0: tired += 1; continue
			s["km"] = float(s.get("km", 0)) + randf_range(60, 140); s["engine"] = maxf(30.0, float(s.get("engine", 100)) - (2.2 if k == "rental" else 1.3)); s["dirt"] = minf(1.0, float(s.get("dirt", 0)) + 0.15); if randf() < (0.08 if k == "rental" else 0.04): s["body"] = maxf(20.0, float(s.get("body", 100)) - randf_range(8, 25)); lines.append("%s has a new dent" % Motors.name_of(g))
		if fleet(k).is_empty(): continue
		c["name"] = clampf(lerpf(float(c.name), 0.85 if tired == 0 else 0.25, 0.10), 0.05, 1.0); note(c, got, out); var net := got - out; main.dwell._paid(net, KINDS[k].n) if net > 0 else null; all += maxi(0, net); lines.append("%s: ₹%d" % [KINDS[k].n, net])
		if tired > 0: lines.append("%d vehicles are too tired to work" % tired)
		if randf() < 0.10 and not B.cases.any(func(q): return q.k == k): complain(k, KINDS[k].n, "firm")
	for q in B.cases.duplicate():      # nobody answered for two days: people talk
		if GameState.day - int(q.day) >= 2: B.cases.erase(q); var s := _named(q.k); if s.size() > 0: s["name"] = clampf(float(s.get("name", 0.5)) - 0.08, 0.05, 1.0); lines.append("%s got no answer and tells everybody" % q.who)
	if all > 0: if int(B.tax) == 0: B.tax_day = GameState.day
	B.tax = int(B.tax) + int(all * 0.06)
	if int(B.tax) > 0 and GameState.day - int(B.tax_day) == 10: Phone.msg("Tax office", "₹%s of business tax are open. Pay within four days." % Store.money(int(B.tax)))
	if int(B.tax) > 0 and GameState.day - int(B.tax_day) > 14: var fine := int(int(B.tax) * 1.25); GameState.bank.balance = maxi(0, int(GameState.bank.balance) - fine); Phone.msg("Tax office", "The tax was not paid in time. ₹%s was taken from your bank, with a fine." % Store.money(fine)); B.tax = 0; B.tax_day = GameState.day
	if lines.size() > 0: Phone.msg("Your business", ". ".join(lines) + ".")
