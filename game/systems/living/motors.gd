class_name Motors extends Node
## Vehicles you own: the catalogue of the showroom, trims and colours, registration papers, test rides, exchange and sale.
## Makers and models are inventions of this game. A model stands on one of the bodies in Vehicle.SPECS and has its own power, speed and price.
const GROUPS := ["Cycles and electric", "Motorbikes", "Cars", "Work and transport"]
const CAT := {
	"meen": ["Meen City 6", "Kuyil Cycles", "cycle", 0, 900, 1.0, 1.0, "Six gears, bell, carrier. Needs no papers."],
	"vel": ["Vel Sprint", "Kuyil Cycles", "cycle", 0, 2400, 1.3, 1.25, "Light frame for people in a hurry."],
	"minmini": ["Minmini E1", "Oli Electric", "escooter", 0, 11000, 1.0, 1.0, "Silent, cheap to run, flat floor for the rice bag."],
	"minmax": ["Minmini E1 Max", "Oli Electric", "escooter", 0, 15500, 1.22, 1.3, "Bigger battery, screen with the map."],
	"kutti": ["Kutti 110", "Thangam Motors", "scooter", 0, 9000, 1.0, 1.0, "The scooter everybody learned on."],
	"singaram": ["Singaram 150", "Thangam Motors", "vandi", 0, 9000, 1.0, 1.0, "Steel body, gears in the hand, spare wheel behind."],
	"mallige": ["Mallige Family 125", "Thangam Motors", "moped", 0, 10500, 1.0, 1.0, "Big seat, big footboard, forgives everything."],
	"vandu": ["Vandu 150", "Vaigai Bikes", "bike", 1, 18000, 1.0, 1.0, "The commuter that never stops."],
	"kombu": ["Kombu 390 Street", "Kombu", "streetbike", 1, 41000, 1.15, 1.22, "Open trellis frame, upright bars, orange wheels."],
	"kombus": ["Kombu 200", "Kombu", "streetbike", 1, 27000, 0.98, 1.05, "The same looks for a first salary."],
	"minnal": ["Minnal R155", "Minnal", "racer", 1, 33000, 1.10, 1.12, "Full fairing, low bars, happiest above 60."],
	"minnalx": ["Minnal R400", "Minnal", "racer", 1, 62000, 1.32, 1.35, "Track bike with a number plate."],
	"nawab": ["Nawab 350", "Nawab Motorcycles", "cruiser", 1, 38000, 0.95, 0.9, "Slow heart, long chrome pipes, gold lines."],
	"nawabg": ["Nawab 650 Twin", "Nawab Motorcycles", "cruiser", 1, 58000, 1.12, 1.1, "For the road to Ladakh."],
	"kutti800": ["Kutti 800", "Kuruvi Motors", "kutti", 2, 22000, 1.0, 1.0, "Everybody's first car. Starts on the third try, always."],
	"raja": ["Raja Deluxe", "Bharath Heritage", "raja", 2, 44000, 1.0, 1.0, "Round, high and patient. Ministers sat in it."],
	"rani": ["Maharani Classic", "Bharath Heritage", "rani", 2, 56000, 1.0, 1.0, "Long bonnet, four lamps, best in red."],
	"kaadan": ["Kaadan 4×4", "Yaanai", "jeep", 2, 68000, 1.0, 1.0, "No doors, no worries, any road."],
	"chittu": ["Chittu", "Kuruvi Motors", "hatch", 2, 36000, 1.0, 1.0, "Small outside, five inside, parks anywhere."],
	"madhu": ["Madhu", "Kuruvi Motors", "car", 2, 48000, 1.0, 1.0, "The honest family car."],
	"oktav": ["Oktava Rapido", "Oktava", "sedan", 2, 92000, 1.12, 1.15, "Long, quiet, solid doors, boot for a wedding."],
	"yaanai": ["Yaanai 4×4", "Yaanai", "suv", 2, 115000, 1.0, 1.0, "Goes where the road stops."],
	"bavani": ["Bavani 7", "Bavani Automobil", "luxury", 2, 310000, 1.0, 1.0, "Quiet leather, chrome grille, glass roof."],
	"puli": ["Puli GT", "Bavani Automobil", "sport", 2, 420000, 1.0, 1.0, "Two seats and a loud promise."],
	"auto": ["Thozhan Auto", "Thozhan", "auto", 3, 14000, 1.0, 1.0, "Three wheels, a meter and an opinion."],
	"taxi": ["Madhu Taxi", "Kuruvi Motors", "taxi", 3, 52000, 1.0, 1.0, "Yellow and black, with a roof sign."],
	"kutty": ["Kutty Yaanai Load", "Thozhan", "pickup", 3, 34000, 1.0, 1.0, "The small carrier behind every market."],
	"vaan": ["Vaan Cargo", "Thozhan", "van", 3, 58000, 1.0, 1.0, "Delivery van with sliding door."],
	"uzhavan": ["Uzhavan 45", "Uzhavan Tractors", "tractor", 3, 64000, 1.0, 1.0, "Ploughs, pulls, waits for nobody."],
	"thondi": ["Thondi Backhoe", "Mannu Machines", "digger", 3, 185000, 1.0, 1.0, "Digs in front, digs behind."],
	"mannu": ["Mannu Tipper 10", "Mannu Machines", "tipper", 3, 210000, 1.0, 1.0, "Ten tonnes of sand at a time."],
	"lorry": ["Bharath Goods 12", "Bharath Commercial", "lorry", 3, 190000, 1.0, 1.0, "Painted by hand, 'Horn OK Please' included."],
	"nagar": ["Nagar Bus 40", "Bharath Commercial", "bus", 3, 160000, 1.0, 1.0, "Forty seats and standing room for eighty."],
	"yatra": ["Yatra Coach", "Bharath Commercial", "coach", 3, 260000, 1.15, 1.0, "High floor, big glass, night journeys."]}
const TRIM := [["Base", 1.0, 1.0, "What it needs"], ["Plus", 1.14, 1.05, "Alloys, better seat, a little more power"], ["Top", 1.32, 1.12, "Everything in the brochure"]]
const FREE := ["cycle"]              # needs no registration
var main: Node
var _due := -1                       # bought inside: stands outside when you come out
var _trial: Vehicle = null
var _left := 0.0

static func of(g: Dictionary) -> String:
	if CAT.has(g.get("id", "")): return g.id
	for k in CAT: if CAT[k][2] == g.kind: return k
	return ""
static func name_of(g: Dictionary) -> String: var k := of(g); return (CAT[k][0] + ("" if int(g.get("trim", 0)) == 0 else " " + TRIM[int(g.trim)][0])) if k != "" else Vehicle.SPECS[g.kind].name.capitalize()
static func price(id: String, trim := 0) -> int: return int(round(CAT[id][4] * TRIM[trim][1] / 100.0)) * 100
static func new_price(g: Dictionary) -> int: var k := of(g); return price(k, int(g.get("trim", 0))) if k != "" else 20000
## What somebody pays for a used one: kilometres, days, dents and the engine count.
static func worth(g: Dictionary) -> int:
	var s: Dictionary = g.get("st", {}); var f: float = 0.80 * pow(0.985, maxi(0, GameState.day - int(g.get("day", GameState.day)))) * (1.0 - clampf(float(s.get("km", 0)) / 90000.0, 0, 0.5)) * (0.45 + 0.35 * float(s.get("engine", 100)) / 100.0 + 0.20 * float(s.get("body", 100)) / 100.0)
	return int(new_price(g) * maxf(0.12, f)) + int(g.get("tune", 0)) * int(new_price(g) * 0.05)
static func fees(id: String, trim: int) -> int: return 0 if CAT[id][2] in FREE else int(price(id, trim) * 0.08) + 250
static func cover(id: String, trim: int) -> int: return maxi(300, int(price(id, trim) * 0.03))
## Everything of a vehicle that was bought: colour, engine work, trim, and the state it was left in.
static func dress(v: Vehicle, g: Dictionary) -> void:
	var fresh := not g.has("st")
	if fresh: var s := Garage.FRESH.duplicate(true); s.plate = Garage.plate(v); s.service = 5000.0; s.psi = 100.0; s.cool = 100.0; g["st"] = s
	for k in Garage.FRESH: if not g.st.has(k): g.st[k] = Garage.FRESH[k]
	v.set_meta("st", g.st); v.set_meta("called", name_of(g))
	var id := of(g); if id != "":
		var t: int = int(g.get("trim", 0)); v.spec = Vehicle.SPECS[g.kind].duplicate(); v.spec.top *= CAT[id][5] * TRIM[t][2]; v.spec.acc *= CAT[id][6] * TRIM[t][2]; v.spec.name = name_of(g)
	if not fresh and v.is_inside_tree(): (v.get_parent().garage as Garage).look(v)
	Tuning.fit(v)

# --- the pages -----------------------------------------------------------------
func page(group := 0) -> void:
	var tabs := []; for i in GROUPS.size(): tabs.append([GROUPS[i], page.bind(i), i == group])
	tabs.append(["Yours", yours, false]); var rows := []
	for id in CAT:
		var q: Array = CAT[id]; if q[3] != group: continue
		var S: Dictionary = Vehicle.SPECS[q[2]]; rows.append({"n": q[0], "p": "₹" + Store.money(q[4]), "d": "%s.  %d km/h.  %s" % [q[1], S.top * q[5] * 3.6, q[7]], "c": Tasks.PAINT[absi(hash(id)) % 9][1], "f": model.bind(id)})
	main.board.open("Vehicles", "Choose a model, then trim, colour and papers. Every maker here was invented for this game.", rows, tabs)
func model(id: String) -> void:
	var q: Array = CAT[id]; var S: Dictionary = Vehicle.SPECS[q[2]]; var rows := []
	for i in TRIM.size(): rows.append({"n": "%s %s" % [q[0], TRIM[i][0]], "p": "₹" + Store.money(price(id, i)), "d": "%s.  %d km/h" % [TRIM[i][3], S.top * q[5] * TRIM[i][2] * 3.6], "f": colours.bind(id, i)})
	rows.append({"n": "Test ride", "p": "free", "d": "Three minutes on the street outside", "f": trial.bind(id), "c": Style.MARI}); rows.append({"n": "Back to all vehicles", "f": page.bind(int(q[3]))}); main.board.open(q[0], "%s.  %s" % [q[1], q[7]], rows)
func colours(id: String, trim: int) -> void:
	var rows := []; for i in Tasks.PAINT.size(): rows.append({"n": Tasks.PAINT[i][0], "c": Tasks.PAINT[i][1], "d": "In stock" if (absi(hash(id)) + i) % 3 else "One left", "f": papers.bind(id, trim, i, false, -1)})
	rows.append({"n": "Back", "f": model.bind(id)}); main.board.open(CAT[id][0], "Which colour?", rows)
func papers(id: String, trim: int, col: int, ins: bool, swap: int) -> void:
	var fee := fees(id, trim); var old: int = worth(GameState.garage[swap]) if swap >= 0 and swap < GameState.garage.size() else 0; var sum: int = price(id, trim) + fee + (cover(id, trim) if ins else 0) - old
	var rows := [{"head": true, "n": "The bill"}, {"n": "%s %s, %s" % [CAT[id][0], TRIM[trim][0], Tasks.PAINT[col][0].to_lower()], "p": "₹" + Store.money(price(id, trim)), "d": "Showroom price"}]
	if fee > 0: rows.append({"n": "Registration and road tax", "p": "₹" + Store.money(fee), "d": "Number plate today, the certificate comes tomorrow"}); rows.append({"n": "Insurance for 30 days: %s" % ("yes" if ins else "no"), "p": "₹" + Store.money(cover(id, trim)), "d": "Touch to change", "f": papers.bind(id, trim, col, not ins, swap)})
	for i in GameState.garage.size(): var g: Dictionary = GameState.garage[i]; rows.append({"n": ("Giving in: " if swap == i else "Give in: ") + name_of(g), "p": "−₹" + Store.money(worth(g)), "d": "Exchange your old one. Touch to change", "f": papers.bind(id, trim, col, ins, -1 if swap == i else i)})
	rows.append({"n": "Pay and take the keys", "p": ("₹" + Store.money(sum)) if sum >= 0 else "you get ₹" + Store.money(-sum), "c": Style.MARI, "f": buy.bind(id, trim, col, ins, swap)}); rows.append({"n": "Back", "f": colours.bind(id, trim)}); main.board.open("Papers", "Read before you sign.", rows)
func buy(id: String, trim: int, col: int, ins: bool, swap: int) -> bool:
	var old: int = worth(GameState.garage[swap]) if swap >= 0 and swap < GameState.garage.size() else 0; var sum: int = price(id, trim) + fees(id, trim) + (cover(id, trim) if ins else 0) - old
	if sum > 0 and not main.life.pay(sum, CAT[id][0]): return false
	if sum < 0: main.dwell._paid(-sum, "Exchange")
	if old > 0: _gone(swap)
	var s := Garage.FRESH.duplicate(true); s.plate = "" if CAT[id][2] in FREE else number(); s.service = 5000.0; s.psi = 100.0; s.cool = 100.0; if ins: s.insured = GameState.day + 30
	GameState.garage.append({"kind": CAT[id][2], "id": id, "trim": trim, "c": col, "tune": 0, "day": GameState.day, "reg": s.plate, "st": s}); GameState.count("vehicle"); Sfx.play("complete", -6); main.board.close()
	Phone.msg("Transport office", "%s is registered to you as %s. The certificate is in your phone." % [CAT[id][0], s.plate]) if s.plate != "" else Phone.msg("Kuyil Cycles", "First service of your cycle is free. Ring the bell!")
	_due = GameState.garage.size() - 1; GameState.toast.emit("The keys are yours", "It stands outside at the road." if main.life.room else "Call it with the phone: Garage."); if GameState.garage.size() >= 3: Dwell.win("Three in the garage", "owning three vehicles")
	return true
static func number() -> String:
	var c: String = {"Tamil Nadu": "TN", "Kerala": "KL", "Karnataka": "KA", "Andhra Pradesh": "AP", "Telangana": "TS", "Puducherry": "PY", "Maharashtra": "MH", "Delhi": "DL", "Goa": "GA", "Gujarat": "GJ", "Rajasthan": "RJ", "West Bengal": "WB", "Punjab": "PB", "Uttar Pradesh": "UP"}.get(World.P.head.state if World.P else "", "IN")
	return "%s %02d %s%s %04d" % [c, randi() % 80 + 1, char(65 + randi() % 26), char(65 + randi() % 26), randi() % 9000 + 1000]
func _gone(i: int) -> void:      # sold: the numbers of the others move up
	for v in main.vehicles.duplicate():
		if not is_instance_valid(v): continue
		var o: int = v.get_meta("own", -1); if o == i:
			if main.player.vehicle == v: main.player.leave_vehicle()
			main.vehicles.erase(v); v.queue_free()
		elif o > i: v.set_meta("own", o - 1)
	GameState.garage.remove_at(i)
func yours() -> void:
	var tabs := []; for i in GROUPS.size(): tabs.append([GROUPS[i], page.bind(i), false])
	tabs.append(["Yours", yours, true]); var rows := []
	for i in GameState.garage.size():
		var g: Dictionary = GameState.garage[i]; var s: Dictionary = g.get("st", {}); rows.append({"n": name_of(g), "p": "₹" + Store.money(worth(g)), "c": Tasks.PAINT[int(g.c)][1], "d": "%s  %d km, engine %d%%, body %d%%" % [s.get("plate", "not driven yet"), s.get("km", 0), s.get("engine", 100), s.get("body", 100)], "f": one.bind(i)})
	if rows.is_empty(): rows.append({"head": true, "n": "You own no vehicle yet."})
	main.board.open("Your vehicles", "What each would bring today is on the right.", rows, tabs)
func one(i: int) -> void:
	var g: Dictionary = GameState.garage[i]; var id := of(g); var s: Dictionary = g.get("st", {}); var rows := [{"n": "Sell it", "p": "₹" + Store.money(worth(g)), "d": "A dealer takes it today", "c": Style.VERM, "f": sell.bind(i)}]
	rows.append({"n": "Registration certificate", "d": "%s\nOwner: %s.  Insurance: %s" % [s.get("plate", "-"), "you", ("until day %d" % (int(s.insured) + 1)) if int(s.get("insured", 0)) > GameState.day else "none"]}); if id != "": rows.append({"n": "Exchange for a new one", "f": page.bind(int(CAT[id][3]))})
	rows.append({"n": "Back", "f": yours}); main.board.open(name_of(g), "Bought on day %d for about ₹%s." % [int(g.get("day", 0)) + 1, Store.money(new_price(g))], rows)
func sell(i: int) -> int: var n := worth(GameState.garage[i]); _gone(i); main.dwell._paid(n, "Vehicle sold"); GameState.toast.emit("Sold", "₹%s. They wave as they drive off." % Store.money(n)); yours(); return n
func trial(id: String) -> void:
	main.board.close(); if main.life.room: main.life.go_out()
	if is_instance_valid(_trial) and main.player.vehicle != _trial: main.vehicles.erase(_trial); _trial.queue_free()
	_trial = main.life.bring(CAT[id][2]); if _trial: Motors.dress(_trial, {"kind": CAT[id][2], "id": id, "c": 0, "tune": 0}); _left = 180.0; GameState.toast.emit("Test ride", "Three minutes. Bring back all the wheels.")
	else: GameState.toast.emit("No road here", "Ask at a showroom on a wider street.")
func _process(dt: float) -> void:
	if main.state != main.PLAY: return
	if _due >= 0 and main.life.room == null and not main.player.vehicle: var i := _due; _due = -1; if i < GameState.garage.size(): main.tasks.fetch(i)
	if _left > 0.0:
		_left -= dt; if _left <= 0.0 and is_instance_valid(_trial):
			if main.player.vehicle == _trial: main.player.leave_vehicle()
			main.vehicles.erase(_trial); _trial.queue_free(); _trial = null; GameState.toast.emit("Test ride over", "The showroom took it back.")
func at_spot(q: Array) -> bool:
	match q[1]:
		"motors": page(int(q[3]) if q[3] != null else 2)
		"model": model(q[3])
		_: return false
	return true
