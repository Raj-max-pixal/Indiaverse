class_name Life extends Node3D
## Daily life: going into buildings, jobs and salary, the bank, a home, food and rest, tickets, and waking up in hospital.
const TITLE := {"motors": "Vehicle showroom", "coffee": "Coffee house", "pizza": "Pizza kitchen", "burger": "Burger shop", "cakes": "Cake shop", "laptops": "Laptop shop", "vegetables": "Vegetable shop", "fishshop": "Fish shop", "meat": "Meat shop", "tea": "Tea shop", "momo": "Snack corner", "tailor": "Tailor", "hospital": "Hospital", "school": "School", "college": "College", "bank": "Bank", "atm": "ATM", "police": "Police station", "fire": "Fire station", "govt": "Government office", "fuel": "Fuel station", "food": "Restaurant", "cinema": "Cinema", "mall": "Shopping mall", "clothes": "Clothes shop", "grocery": "Grocery", "hotel": "Hotel", "pharmacy": "Pharmacy", "office": "Office", "library": "Library", "home": "House", "gym": "Gym", "radio": "Radio station", "club": "Night club", "games": "Games hall", "workshop": "Vehicle workshop", "arms": "Licensed arms shop", "gang": "Shuttered godown", "dealer": "Old and odd things",  "shoes": "Shoe shop", "jewel": "Jewellers", "mobile": "Mobile shop", "electric": "Electronics shop", "flower": "Flower shop", "gift": "Gift shop", "access": "Bags and watches", "books": "Book shop", "bakery": "Bakery", "sports": "Sports shop", "salon": "Salon", "market": "Market", "rail": "Railway station", "metro": "Metro station", "bus": "Bus stand", "airport": "Airport", "ferry": "Ferry jetty"}
const SHOP := {"motors": ["Raja Motors", "Highway Wheels", "Kaveri Auto Plaza"], "coffee": ["Decoction Days", "Kaapi Corner"], "pizza": ["Oven Street", "Woodfire Nadu"], "burger": ["Bun and Co", "Patty Street"], "cakes": ["Butter Lane", "Sweet Seven Cakes"], "laptops": ["Vaanam Computers", "Ezhuthu Digital"], "vegetables": ["Pachai Kaai Kadai", "Green Basket"], "fishshop": ["Kadal Meen Kadai", "Fresh Catch"], "meat": ["Halal Fresh Meat", "Raja Chicken Centre"], "tea": ["Nair Tea Stall", "Aavi Tea"], "momo": ["Himalaya Momos", "Chaat Gali"], "tailor": ["Perfect Tailors", "Oosi Nool Tailoring"], "gym": ["Iron Temple Gym"], "bank": ["Thamarai Bank", "Kaveri Savings Bank", "Bharatham Co-op Bank", "Neelam Bank"], "atm": ["Thamarai Bank", "Neelam Bank"], "food": ["Annai Mess", "Udhayam Tiffin", "Sea Breeze Meals", "Malligai Bhavan", "Star Biryani"], "clothes": ["Kavya Silks", "Pattu House", "Trendz Corner", "Raja Textiles"], "grocery": ["Lakshmi Stores", "Daily Fresh", "Murugan Provisions", "Nalam Mart"], "pharmacy": ["Krishna Medicals", "Nalam Pharmacy", "Care Chemists"], "fuel": ["Bharat Junction Fuels", "Highway Fuels", "Surya Fuels"], "hotel": ["Hotel Sangamam", "Sunrise Residency", "Coconut Grove Inn"], "cinema": ["Raja Talkies", "Vetri Cinemas"], "mall": ["City Centre", "Kumari Plaza"], "shoes": ["Nadai Shoes", "Paadam Footwear"], "jewel": ["Thanga Maligai", "Pon Jewellers"], "mobile": ["Pesi Mobiles", "Kural Phones"], "electric": ["Minnal Digital", "Oli Electronics"], "flower": ["Malli Flowers", "Poo Kadai"], "gift": ["Pattam Toys", "Parisu Gifts"], "access": ["Minuku", "Bag Corner"], "books": ["Ezhuthu Books", "Student Book House"], "bakery": ["Iyengar Corner Bakery", "Sweet Kadai"], "sports": ["Aattam Sports"], "salon": ["Azhagu Salon"], "market": ["Town Market"], "office": ["Sangam Services", "Blue Lotus Tech", "Vaigai Accounts"]}
const TRANSIT := {"rail": ["train", 0.6, 55.0, 30], "bus": ["bus", 0.9, 38.0, 10], "metro": ["metro", 2.0, 32.0, 10], "airport": ["flight", 4.2, 560.0, 1400], "ferry": ["ferry", 3.0, 14.0, 20]}   # word, rupees a km, km/h, least fare
const MENU := [["Idli, 3 pieces", 30, 0.35], ["Masala dosa", 50, 0.5], ["Full meals", 80, 0.9], ["Biryani", 140, 1.0]]
static var current: Life
var main: Node
var player: Player
var jobs: Dictionary
var room: Interior = null
var out_at := Vector3.ZERO               # the street outside the door of the room
var busy: Dictionary = {}                # something that takes a moment: {act, sit, left, done, at, yaw, stand, tv}
var shift: Dictionary = {}               # the job being done now
var _dlg: Array = []                     # what the number keys do: [[label, Callable]]
var _homes: Array = []
var _homes_for := ""
var _last_h := -1.0
var _warn := 0
var _fade := ColorRect.new()
var _beam := MeshInstance3D.new()
var _wake := 0.0
var flight: Aeroplane = null                 # airliner flying us as passengers
var _flight_to: Callable

func _ready() -> void:
	current = self; add_to_group("life"); jobs = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json")); var L := CanvasLayer.new(); L.layer = 4; add_child(L); _fade.color = Color(Style.INK, 0); _fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; L.add_child(_fade)
	var c := CylinderMesh.new(); c.top_radius = 1.6; c.bottom_radius = 1.6; c.height = 26; c.cap_top = false; c.cap_bottom = false; _beam.mesh = c; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _beam.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled; void fragment(){ float y=clamp(UV.y*2.0,0.0,1.0); ALBEDO=vec3(0.10,0.75,0.95); ALPHA=pow(y,3.0)*0.30; }"); add_child(_beam); _beam.hide()
static func shop_name(f: Dictionary) -> String: var a: Array = SHOP.get(f.t, []); return a[absi(hash(Vector2i(int(f.p[0]), int(f.p[2])))) % a.size()] if a.size() > 0 else TITLE.get(f.t, "")
static func title(f: Dictionary) -> String: return Town.state(f).n if Town.state(f).has("n") else f.n if f.get("n", "") != "" else shop_name(f)
const NIGHT_SHUT := ["motors", "coffee", "pizza", "burger", "cakes", "laptops", "vegetables", "fishshop", "meat", "tea", "momo", "tailor", "clothes", "shoes", "jewel", "mobile", "electric", "books", "access", "gift", "sports", "salon", "bank", "govt", "library", "arms", "bakery", "flower", "mall", "gym"]
## Everything is open every day at every hour. Who wants shops that close at night switches it on under Settings, Life.
static func closing() -> bool: return Settings.v.get("night_shut", false)
static func open_now(f: Dictionary) -> bool: return not closing() or not Town.shut(f) and (not f.t in NIGHT_SHUT or not DayNight.dark())
static func at(f: Dictionary) -> Vector3: return Vector3(f.p[0], World.P.height(f.p[0], f.p[2]) + 0.15, f.p[2])
static func front(f: Dictionary, d := 1.3) -> Vector3: var p := at(f) + Vector3(sin(f.yaw), 0, cos(f.yaw)) * d; p.y = World.P.height(p.x, p.z) + 0.25; return p
func facilities(t := "") -> Array: return (World.P.head.get("facilities", []) as Array).filter(func(f): return t == "" or f.t == t)
func nearest(t: String, p: Vector3) -> Dictionary:
	var best := {}; var bd := INF; for f in facilities(t): var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d < bd: bd = d; best = f
	return best

# --- money ---------------------------------------------------------------------
func have() -> int: return GameState.coins + GameState.bank.balance
func note(why: String, n: int) -> void: var l: Array = GameState.bank.log; l.push_front([GameState.day, why, n]); while l.size() > 8: l.pop_back()
## Cash first, the account for the rest. false when both are too small.
func pay(n: int, why: String) -> bool:
	if have() < n: GameState.toast.emit("Not enough money", "%s costs ₹%d. You have ₹%d." % [why, n, have()]); Sfx.play("fail", -10); return false
	var c := mini(n, GameState.coins); GameState.coins -= c; if n > c: GameState.bank.balance -= n - c; note(why, c - n)
	Sfx.play("coin", -6); return true
func eat(food: float, heal := 25.0) -> void: GameState.count("eat"); GameState.hunger = maxf(0, GameState.hunger - food); main.living.heal(heal); main.living.ate()
func skip(hours: float, asleep := false) -> void:
	main.living.hours(hours, asleep); main.petcare.hours(hours)
	GameState.hour += hours; while GameState.hour >= 24.0: GameState.hour -= 24.0; _new_day()
	main.body.hours(hours); _last_h = GameState.hour; GameState.hunger = minf(1, GameState.hunger + hours * float(main.living.rules.hunger_awake)); main.sky.update()
func _new_day() -> void:
	main.new_day()
	GameState.day += 1; GameState.shifts = 0; Tasks.morning(self)
	if GameState.home.size() > 0 and not GameState.home.owned and GameState.day >= GameState.home.due:
		if have() >= GameState.home.rent: var c := mini(int(GameState.home.rent), GameState.bank.balance); GameState.bank.balance -= c; GameState.coins -= int(GameState.home.rent) - c; note("House rent", -int(GameState.home.rent)); GameState.home.due = GameState.day + 7; GameState.toast.emit("Rent paid", "₹%d for the week." % GameState.home.rent)
		else: GameState.home = {}; GameState.toast.emit("You lost the house", "The rent was due and there was no money left.")

# --- talking to a counter --------------------------------------------------------
## Easy, normal, real life.
static func hard() -> float: return [0.45, 1.0, 1.9][clampi(int(Settings.v.life), 0, 2)]
func asking() -> bool: return not _dlg.is_empty()
func ask(who: String, text: String, opts: Array) -> void: _dlg = opts.slice(0, 5); main.hud.set_dialogue(who, text); main.hud.set_choices(_dlg.map(func(q): return q[0]))
func close() -> void: if asking(): _dlg = []; main.hud.set_dialogue("", ""); main.hud.set_choices([])
func _answer() -> void:
	main.hud.set_prompt("Leave" if shift.get("k", "") != "counter" else "")
	for i in _dlg.size(): if GameInput.just("opt%d" % (i + 1)): Sfx.play("click", -12); var f: Callable = _dlg[i][1]; close(); f.call(); return
	if GameInput.just("interact") and shift.get("k", "") != "counter": close()
func _list(who: String, text: String, items: Array, from := 0) -> void:     # items: [label, Callable]; four at a time
	var o := items.slice(from, from + 4); if from + 4 < items.size(): o.append(["More...", _list.bind(who, text, items, from + 4)])
	elif from > 0: o.append(["Back to the first", _list.bind(who, text, items, 0)])
	ask(who, text, o)

# --- every frame while playing ------------------------------------------------------
## Returns true when it has taken over the prompt line.
func tick() -> bool:
	if _wake > 0: main.hud.set_prompt(""); return true
	if main.play.on: main.play.tick(); return true
	if asking(): _answer(); return true
	if busy.size() > 0: _busy_line(); return true
	if room: return _inside()
	if shift.size() > 0 and shift.k != "counter": if _route(): return true
	if player.vehicle: return false
	var p := player.global_position; var b := {}; var bd := 1.9
	for t in get_tree().get_nodes_in_group("trains"):
		if t.at_halt.size() > 0 and t.doors > 0.6 and t.near(p) < 1.5: main.hud.set_prompt("Board the train"); if GameInput.just("interact"): tickets(t.k)
		if t.at_halt.size() > 0 and t.near(p) < 1.5: return true
	for f in World.P.head.get("facilities", []) + homes():
		var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d < bd and absf(f.p[1] - p.y) < 3.0: bd = d; b = f
		if f.has("lift"):
			for i in 2:
				if f.lift[i].distance_to(p) < 2.3: main.hud.set_prompt("Lift to the platform" if i == 0 else "Lift down to the street"); if GameInput.just("interact"): player.teleport(f.lift[1 - i] + Vector3.UP * 0.1, player.heading)
				if f.lift[i].distance_to(p) < 2.3: return true
	if b.is_empty():
		for q in World.P.head.stops:
			if Vector2(q[0] - p.x, q[2] - p.z).length() < 2.6 and main._near == null: main.hud.set_prompt("Take a town bus · ₹10"); if GameInput.just("interact"): _town_bus()
			if Vector2(q[0] - p.x, q[2] - p.z).length() < 2.6 and main._near == null: return true
		return false
	var mine: bool = b.t == "home" and is_mine(b); main.hud.set_prompt("Go home" if mine else (("House for sale" if b.get("sale", false) else "House to rent · ₹%d a week" % b.rent) if b.t == "home" else ("Use the ATM" if b.t == "atm" else "Go in: " + title(b))))
	if GameInput.just("interact"):
		if b.t == "atm": _bank(shop_name(b))
		elif b.t == "home" and not mine: _offer_home(b)
		elif mine and main.house.outside_door(b): pass
		else: go_in(b)
	return true
func _process(dt: float) -> void:
	if main.state != main.PLAY or get_tree().paused: return
	if _last_h >= 0 and GameState.hour < _last_h - 12: _new_day()
	main.body.hours(dt / 60.0); _last_h = GameState.hour; GameState.hunger = minf(1, GameState.hunger + dt / 60.0 * hard() * float(main.living.rules.hunger_awake)); GameState.energy = clampf(GameState.energy - dt / 60.0 * hard() * float(main.living.rules.tired_awake), 0, 1)
	var w := 2 if GameState.hunger > 0.95 else (1 if GameState.hunger > 0.75 else 0); if w > _warn: GameState.toast.emit("You are hungry" if w == 1 else "You are starving", "Eat at a tea stall, a restaurant or at home." if w == 1 else "Health no longer recovers until you eat.")
	_warn = w; if GameState.energy < 0.12: player.stamina = minf(player.stamina, 0.35)
	if _wake > 0:
		_wake -= dt; player.rig.position = Vector3(0, 0.02, 0); player.rig.down = 1.0; player.rig.rotation = Vector3(-PI / 2, player.heading, 0); player.rig.speed = 0; player.rig.animate(dt)
		if _wake <= 0: _wake = 0; player.rig.down = 0; player.rig.rotation = Vector3.ZERO; player.set_physics_process(true); player.teleport(room.position + room.bed + Vector3(1.0, -0.45, 1.2), 0.0)
	if busy.size() > 0: _busy(dt)
	Phone.deliver(player)
	if flight:
		main.hud.set_prompt(""); main.hud.say_prompt("Flight to %s" % flight.get_meta("to")); if flight.flying and flight.height() > 130: var g := _flight_to; flight.auto = ""; player.want_out = false; player.leave_vehicle(); flight.queue_free(); flight = null; g.call()
	if shift.has("beam"): _beam.global_position = shift.beam + Vector3.UP * 13
	_beam.visible = shift.has("beam") and room == null

# --- rooms -----------------------------------------------------------------------
func go_in(f: Dictionary) -> void:
	if main.missions.talking() or main.race.active(): return
	if not Life.open_now(f): GameState.toast.emit("Closed", "%s opens at 6." % title(f) if not Town.shut(f) else "A new owner is painting. Come back in some days."); return
	_stop_busy(); close(); _blink(); if room: room.queue_free()
	if player.rig._held_n == "umbrella": player.rig.hold("")
	var g := f.duplicate(); var st: Array = main.traffic.staff_of(f); if st.size() > 0: g["staff"] = st[0].name
	room = Interior.make(g); add_child(room); for q in room.staff: q.player = player
	out_at = front(f); DayNight.indoors = true; main.sky.update(); player.teleport(room.position + room.enter, PI); player.cam.pitch = -0.12; main.end_talk(); Sfx.play("click", -8); if f.t == "home": GameState.toast.emit("Home", "Hall with TV, kitchen, bathroom, bedroom and study. The game is saved when you sleep.")
	player.cam._want = _reach(); player.cam.snap(); main.kin.settle()
func go_out(to := Vector3.INF) -> void:
	if not room: return
	if room.f.t == "home": main.living.did("out")
	_stop_busy(); main.store.close(); player.cam.follow_player()
	if _wake > 0: _wake = 0; player.rig.down = 0; player.rig.rotation = Vector3.ZERO; player.set_physics_process(true)
	close(); _blink(); var y: float = room.f.yaw; room.queue_free(); room = null; DayNight.indoors = false; main.sky.update(); player.teleport(out_at if to == Vector3.INF else to, y); main.arrive.soon(); main.traffic.fresh = 2.5
func _blink() -> void: _fade.color.a = 1.0; var t := create_tween(); t.tween_interval(0.12); t.tween_property(_fade, "color:a", 0.0, 0.45)
func _inside() -> bool:
	var best: Array = []; var bd := 1.5; var p := player.global_position - room.position
	var sz: Vector3 = Interior.SIZE[room.kind]; if p.y < -3 or absf(p.x) > sz.x / 2 + 1 or absf(p.z) > sz.z / 2 + 1: player.teleport(room.position + room.enter, PI)
	for q in room.spots: var d := Vector2(q[0].x - p.x, q[0].z - p.z).length() + (9.0 if absf(q[0].y - p.y) > 1.7 else 0.0); if d < bd: bd = d; best = q
	if best.is_empty(): main.hud.set_prompt(""); return true
	var jb := job_here(room.f.t); if best[1] == "work" and jb.is_empty(): main.hud.set_prompt(""); return true
	main.hud.set_prompt(best[2] if best[1] != "work" else "Work here: " + jobs.jobs[jb[0]].title); if not GameInput.just("interact"): return true
	if main.journey.on: main.journey.use(best); return true
	if main.house.use(best): return true
	match best[1]:
		"exit": if not main.trade.leaving() and not main.dwell.leaving(): go_out()
		"counter": _counter(room.f)
		"work": _job_menu(room.f)
		"atm": _bank(shop_name(room.f))
		"platform": go_out(room.f.halt + Vector3.UP * 0.1)
		"apron": _to_apron()
		"sleep": _sleep()
		"wardrobe": _wardrobe()
		"shop":
			if room.f.t == "salon": _barber()
			else: _shop(best)
		"tv", "seat": _watch(best[1] == "seat")
		"bath": _bath()
		"complaint": _complaint()
		"pool", "carrom", "bowling": main.sport.begin(best[1], ["Selvam", "Mani", "Bala", "Ritu"][randi() % 4], randf_range(0.35, 0.7))
		"skywheel": main.sky_wheel.start()
		"gym_run", "gym_lift", "gym_push", "golf", "dance", "sing", "air": main.play.begin(best[1], best)
		"boss": main.shade.dealer() if room.f.t == "dealer" else main.heist.boss()
		"study":
			if main.learn.at_desk(): return true
			_do("read", 3.0, func(): player.rig.hold(""); skip(1.0); GameState.skill += 1; GameState.toast.emit("One hour of study", "Study level %d. Each level adds 2%% to every salary, up to 20%%." % GameState.skill), best[0], PI); player.rig.hold("paper")
		_: main.culture.dining.at_spot(best) or main.petcare.at_spot(best) or main.civic.at_spot(best) or main.living.at_spot(best) or main.dwell.at_spot(best) or main.trade.at_spot(best) or main.shows.at_spot(best) or main.motors.at_spot(best) or main.learn.at_spot(best) or main.kin.at_spot(best) or main.vault.use(best)
	return true
func _barber() -> void:
	ask(title(room.f), "Sit, sit. Your %s. What shall we do?" % ("beard has its own opinions" if Body.book().beard > 0.4 else "hair is winning"), [["Change face, hair or beard", _mirror], ["Shave · ₹40", _cut.bind(40, "Shave", main.body.shave)], ["Haircut · ₹90", _cut.bind(90, "Haircut", main.body.trim)], ["Shave, cut and head massage · ₹180", _cut.bind(180, "The full service", func(): main.body.shave(); main.body.trim(); player.stamina = 1; GameState.energy = minf(1, GameState.energy + 0.1))], ["Not today", close]])
func _mirror() -> void: close(); var q: Array = room.spots.filter(func(w): return w[1] == "shop"); main.store.open(["salon"] + (q[0][3] if q.size() > 0 and q[0].size() > 3 else []), title(room.f))
func _cut(c: int, what: String, f: Callable) -> void: if pay(c, what): _do("", 4.0, func(): f.call(); GameState.toast.emit(what, "You look in the mirror. Not bad at all."), Vector3.INF, INF, "Snip, snip")
func _counter(f: Dictionary) -> void:
	var n := title(f)
	if f.t in TRANSIT: tickets(f.t); return
	match f.t:
		"bank": main.vault.desk(n)
		"food", "hotel", "mall", "club", "games":
			main.play.menu_card(f); return
		"office": main.work.reception(f); return
		"workshop", "fuel":
			var v: Vehicle = null; for w in main.vehicles: if is_instance_valid(w) and main.garage.size_big(w) and w.global_position.distance_to(out_at) < 45 and main.garage.mine(w) and (v == null or w.global_position.distance_to(out_at) < v.global_position.distance_to(out_at)): v = w
			if v: main.garage.service(v)
			else: ask(n, "Bring the vehicle to the door, then we will see.", [["All right", close]])
			return
		"gym": ask(n, "First day? Slowly, slowly. Do ten good ones, not fifty bad ones.", [["Day pass and a protein drink · ₹80", func(): if pay(80, "Gym"): eat(0.15, 15); main.living.drink(0.4)], ["I know what I am doing", close]]); return
		"radio": ask(n, "We need voices. Sit at the desk when the red light is on.", [["Go to the desk", close], ["Ask for a job", _job_menu.bind(f)]]); return
		"hospital": ask(n, "How are you feeling? Consultation is ₹50.", [["I want to see the doctor", main.living.doctor], ["Medicines, please", func(): for q in room.spots: if q[1] == "pharm": main.living.at_spot(q); return], ["Check-up and treatment · ₹50", func(): if pay(50, "Hospital"): heal_all(); skip(0.5); GameState.toast.emit("All better", "Rest well and drink water.")], ["Just visiting", close]])
		"college": main.learn.office(f); return
		"school", "college", "library": ask(n, "Welcome! Sit in on a class? One hour, no fee.", [["Join the class", func(): skip(1.0); GameState.skill += 1; GameState.toast.emit("You learned something", "Study level %d. Each level adds 2%% to every salary, up to 20%%." % GameState.skill)], ["Another day", close]])
		"police": _station_desk(n)
		"govt": main.whispers.office(f)
		"post": main.whispers.post(f)
		_: ask(n, "The officer will see you. Any certificate, any form?", [["Just looking around", close]])

func heal_all() -> void: GameState.health = maxf(GameState.health, main.living.cap())

# --- bank -------------------------------------------------------------------------
func _bank(n: String) -> void:
	var b: Dictionary = GameState.bank; if not b.open: ask(n, "You have no account yet. Opening one is free, and your salary will go into it.", [["Open an account", func(): GameState.bank.open = true; GameState.toast.emit("Account opened", "Savings account at %s." % n); _bank(n)], ["Not now", close]]); return
	var t := "Balance ₹%d.  Cash in hand ₹%d." % [b.balance, GameState.coins]; for i in mini(3, b.log.size()): t += "\nDay %d   %s   %s₹%d" % [b.log[i][0] + 1, b.log[i][1], "+" if b.log[i][2] > 0 else "-", absi(b.log[i][2])]
	ask(n, t, [["Withdraw ₹200", _move.bind(-200, n)], ["Withdraw everything", _move.bind(-b.balance, n)], ["Deposit ₹200", _move.bind(200, n)], ["Deposit everything", _move.bind(GameState.coins, n)], ["Done", close]])
func _move(x: int, n: String) -> void:
	x = clampi(x, -GameState.bank.balance, GameState.coins); if x != 0: GameState.coins -= x; GameState.bank.balance += x; note("Deposit" if x > 0 else "Withdrawal", x); Sfx.play("coin", -8)
	_bank(n)

# --- home ---------------------------------------------------------------------------
## Three real houses near the start of every place that can be rented. Prices and doors are invented.
func homes() -> Array:
	var P := World.P; if P == null: return []
	if _homes_for == P.id: return _homes
	_homes_for = P.id; _homes = []; var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + 5; var c := Vector2(P.head.spawn[0], P.head.spawn[2]); var cand := []
	for q in P.bi.size() / 6:
		if P.bi[q * 6 + 3] != 0 or P.bi[q * 6 + 2] > 3 or P.bi[q * 6 + 1] < 4: continue
		var v := P.bv[P.bi[q * 6]]; var d := v.distance_to(c); if d > 45 and d < 520: cand.append([absf(d - 130.0) + r.randf() * 90.0, q])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var old := _bought(); if old.size() > 0:      # a house you have bought is always one of them
		for k in cand:
			var o: int = P.bi[k[1] * 6]; var n: int = P.bi[k[1] * 6 + 1]
			for h in old: var hp := Vector2(h.x, h.z); for i in n: if Geometry2D.get_closest_point_to_segment(hp, P.bv[o + i], P.bv[o + (i + 1) % n]).distance_to(hp) < 1.6: k[0] = -999.0
		cand.sort_custom(func(a, b): return a[0] < b[0])
	for k in cand:
		if _homes.size() >= 3: break
		var q: int = k[1]; var o := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; var mid := Vector2.ZERO; var area := 0.0; for i in n: mid += P.bv[o + i] / n; area += P.bv[o + i].cross(P.bv[o + (i + 1) % n]) / 2
		if absf(area) < 45 or absf(area) > 260: continue
		var e := P.nearest(Vector3(mid.x, 0, mid.y), 9, 1); if e[0] < 0 or e[2] > 22: continue
		var rd: Vector3 = P.along(e[0], e[1])[0]; var g := Vector2(rd.x, rd.z); var best := []; for i in n:
			var a := P.bv[o + i]; var b := P.bv[o + (i + 1) % n]; if a.distance_to(b) < 2.6: continue
			var m := (a + b) / 2; var nn := (b - a).orthogonal().normalized(); if nn.dot(m - mid) < 0: nn = -nn
			var s := m.distance_to(g) - 4 * nn.dot((g - m).normalized()); if best.is_empty() or s < best[0]: best = [s, m, nn]
		if best.is_empty() or best[2].dot(g - best[1]) < 0.5: continue
		var p: Vector2 = best[1] + best[2] * 0.7; var w: Vector2 = best[1] + best[2] * 1.6; var ch := P.chunk_of(Vector3(w.x, 0, w.y)); if not P.has_chunk(ch) or P.corners_near(ch, w, 0.9) > 0 or P.on_road(Vector3(p.x, 0, p.y), 0.2) or _homes.any(func(h): return Vector2(h.p[0], h.p[2]).distance_to(p) < 40): continue
		var y := P.height(p.x, p.y); if absf(P.height(w.x, w.y) - y) > 0.6 or P.sea and y < 0.6: continue
		if Doors.why(P, Vector3(p.x, y, p.y), atan2(best[2].x, best[2].y)) != "": continue
		_homes.append({"t": "home", "n": "", "p": [p.x, y, p.y], "yaw": atan2(best[2].x, best[2].y), "rent": int(roundf((140 + absf(area) * 1.6) / 10) * 10), "c": [mid.x, mid.y], "guess": 1})
	main.dwell.more_homes(_homes); MyPlace.more(_homes); _keep_bought(); return _homes
## The houses in this town that are yours: the one you live in and those you own besides.
func _bought() -> Array:
	var o: Array = main.dwell.book().props.filter(func(h): return h.place == World.P.id); if GameState.home.size() > 0 and GameState.home.place == World.P.id: o.append(GameState.home)
	return o
## When the map of a town was drawn anew, a door may have moved: your key then fits the most similar house near by.
func _keep_bought() -> void:
	var used := []
	for h in _bought():
		var hp := Vector2(h.x, h.z); var gap := func(f): return Vector2(f.p[0], f.p[2]).distance_to(hp)
		if _homes.any(func(f): return gap.call(f) < 1.5): continue
		var L: Array = _homes.filter(func(f): return not f in used); if L.is_empty(): continue
		L.sort_custom(func(a, b): return gap.call(a) + absf(a.rent - h.get("rent", 200)) * 0.5 < gap.call(b) + absf(b.rent - h.get("rent", 200)) * 0.5)
		used.append(L[0]); h.x = L[0].p[0]; h.z = L[0].p[2]
## Doors of real buildings around the start: [{p, yaw, c, far, area}], well apart from each other.
func doors(n_want: int, near_: float, far_: float, sd: int, big := 900.0) -> Array:
	var P := World.P; if P == null: return []
	var _out := []; var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + sd; var c := Vector2(P.head.spawn[0], P.head.spawn[2]); var cand := []
	for q in P.bi.size() / 6:
		if P.bi[q * 6 + 3] != 0 or P.bi[q * 6 + 1] < 4: continue
		var v := P.bv[P.bi[q * 6]]; var d := v.distance_to(c); if d > near_ and d < far_: cand.append([r.randf(), q])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	for k in cand:
		if _out.size() >= n_want: break
		var q: int = k[1]; var o := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; var mid := Vector2.ZERO; var area := 0.0; for i in n: mid += P.bv[o + i] / n; area += P.bv[o + i].cross(P.bv[o + (i + 1) % n]) / 2
		if absf(area) < 45 or absf(area) > big: continue
		var e := P.nearest(Vector3(mid.x, 0, mid.y), 9, 1); if e[0] < 0 or e[2] > 22: continue
		var rd: Vector3 = P.along(e[0], e[1])[0]; var g := Vector2(rd.x, rd.z); var best := []; for i in n:
			var a := P.bv[o + i]; var b := P.bv[o + (i + 1) % n]; if a.distance_to(b) < 2.6: continue
			var m := (a + b) / 2; var nn := (b - a).orthogonal().normalized(); if nn.dot(m - mid) < 0: nn = -nn
			var s := m.distance_to(g) - 4 * nn.dot((g - m).normalized()); if best.is_empty() or s < best[0]: best = [s, m, nn]
		if best.is_empty() or best[2].dot(g - best[1]) < 0.5: continue
		var p: Vector2 = best[1] + best[2] * 0.7; var w: Vector2 = best[1] + best[2] * 1.6; var ch := P.chunk_of(Vector3(w.x, 0, w.y)); if not P.has_chunk(ch) or P.corners_near(ch, w, 0.9) > 0 or P.on_road(Vector3(p.x, 0, p.y), 0.2) or _out.any(func(h): return Vector2(h.p[0], h.p[2]).distance_to(p) < 45) or P.head.get("facilities", []).any(func(h): return Vector2(h.p[0], h.p[2]).distance_to(p) < 9): continue
		var y := P.height(p.x, p.y); if absf(P.height(w.x, w.y) - y) > 0.6 or P.sea and y < 0.6: continue
		if Doors.why(P, Vector3(p.x, y, p.y), atan2(best[2].x, best[2].y)) != "": continue      # the step before it may lie inside the house next door
		_out.append({"p": [p.x, y, p.y], "yaw": atan2(best[2].x, best[2].y), "c": [mid.x, mid.y], "far": mid.distance_to(c), "area": absf(area)})
	return _out
func is_mine(f: Dictionary) -> bool:
	if main.dwell.owns(f): return true
	var h: Dictionary = GameState.home; return h.size() > 0 and h.place == World.P.id and Vector2(h.x - f.p[0], h.z - f.p[2]).length() < 3
func _offer_home(f: Dictionary) -> void:
	main.dwell.offer(f); return
func _offer_old(f: Dictionary) -> void:
	var price: int = f.rent * 45; ask("House owner", "Hall with TV, kitchen, bathroom, bedroom and a study. ₹%d a week, first week in advance. Or buy it for ₹%d." % [f.rent, price], [["Rent it · ₹%d" % f.rent, _take_home.bind(f, false, f.rent)], ["Buy it · ₹%d" % price, _take_home.bind(f, true, price)], ["Not today", close]])
func _take_home(f: Dictionary, own: bool, cost: int) -> void: if pay(cost, "House"): main.dwell.keep_old(); GameState.home = {"place": World.P.id, "x": f.p[0], "z": f.p[2], "rent": f.rent, "rk": f.get("rk", "home"), "owned": own, "due": GameState.day + 7}; GameState.toast.emit("Your house" if own else "Rented", "Press M to find it on the map."); go_in(f)
func _sleep() -> void:
	if room.kind == "hotelroom": main.dwell.sleep_here(); return
	_lie(room.bed, func(): _rest(); main.living.new_morning(); main.save(); GameState.toast.emit("Good morning", "Day %d. Game saved." % (GameState.day + 1)))
## Lying down, eyes closed, and up again beside the bed.
func _lie(b: Vector3, f: Callable) -> void:
	var back := player.global_position; var yaw := player.heading; busy = {"lie": true, "act": "", "left": 4.2, "at": room.position + b + Vector3(0, 0, 0.90), "yaw": 0.0, "back": back, "back_yaw": yaw, "line": "Good night"}; _hold_player(); player.cam.yaw = 0.75; player.cam.pitch = -0.42; player.cam._want = 2.6; player.cam.snap()
	var t := create_tween(); t.tween_interval(1.4); t.tween_property(_fade, "color:a", 1.0, 0.9); t.tween_callback(f); t.tween_interval(0.5); t.tween_property(_fade, "color:a", 0.0, 0.9)
func _hold_player() -> void: player.set_physics_process(false); player.velocity = Vector3.ZERO; player.global_position = busy.at; player.heading = busy.yaw; player.rig.rotation = Vector3(0, busy.yaw, 0); player.reset_physics_interpolation()
## Does something for a few seconds at a spot (given inside the room), facing yaw, and then f.
func _do(act: String, secs: float, f: Callable, at_ := Vector3.INF, yaw := INF, line := "") -> void:
	busy = {"act": act, "left": secs, "done": f, "at": player.global_position if at_ == Vector3.INF else room.position + at_ + Vector3.UP * 0.02, "yaw": player.heading if yaw == INF else yaw, "line": line}; _hold_player()
func _busy_line() -> void:
	main.hud.set_prompt(""); if busy.has("tv"):
		var t: TvSet = busy.tv; var film: bool = busy.film; main.hud.say_prompt("[E]  To the end of the film        [F]  Leave the seat" if film else "[E]  Next channel  (%s)        [F]  Stand up" % (TvSet.CHANNELS[t.channel] if t.channel >= 0 else "off"))
		if film and GameInput.just("interact"): busy.left = 0.0; return
		if not film and GameInput.just("interact"): t.show_channel(t.channel + 1); Sfx.play("click", -14)
		elif GameInput.just("vehicle") or GameInput.just("jump"):
			if film: busy.erase("done")
			busy.left = 0.0
	elif busy.has("ride"): main.journey.seated()
	elif busy.get("line", "") != "": main.hud.say_prompt(busy.line)
func _busy(dt: float) -> void:
	var r := player.rig; busy.left -= dt; r.act = busy.act; r.speed = busy.get("pace", 0.0); r.sit = busy.get("sit", 0.0); r.cross = r.sit if busy.has("cross") else 0.0; r.position = Vector3(0, (-0.80 if busy.has("cross") else -0.36) * r.sit, 0); r.rotation = Vector3(0, busy.yaw, 0); if busy.has("lie"): r.position = Vector3(0, 0.02, 0); r.down = 1.0; r.rotation.x = -PI / 2
	r.animate(dt); if busy.left > 0: return
	var b := busy; busy = {}; r.act = ""; r.sit = 0.0; r.cross = 0.0; r.down = 0; r.position = Vector3.ZERO; r.rotation = Vector3(0, player.heading, 0); player.set_physics_process(true); player.cam.follow_player(); main.hud.say_prompt(""); if room: player.cam._want = _reach()
	if b.has("back"): player.teleport(b.back, b.back_yaw)
	if b.has("done"): b.done.call()
func _reach() -> float: return 2.5 if room and room.kind in ["home", "store", "flat", "hotelroom"] else 3.2       # the camera stands closer in small rooms
func _stop_busy() -> void: if busy.size() > 0: busy.erase("done"); busy.left = 0.0; _busy(0.0)
func _watch(film: bool) -> void:
	if film: main.shows.enter(); return
	if room.tvs.is_empty() or film and not pay(120, "Cinema ticket"): return
	var t: TvSet = room.tvs[0]; var c: Vector3 = (room as Rooms).sofa; if t.channel < 0: t.show_channel(0)
	busy = {"act": "", "sit": 1.0, "left": INF, "tv": t, "film": film, "at": room.position + c + Vector3.UP * 0.02, "yaw": PI if film else -PI / 2, "back": player.global_position, "back_yaw": PI if film else -PI / 2}
	if film: busy["done"] = func(): skip(2.4); GameState.energy = minf(1, GameState.energy + 0.1); GameState.toast.emit("The end", "Two and a half hours, six songs, one very long fight.")
	else: busy["done"] = func(): GameState.energy = minf(1, GameState.energy + 0.04)
	_hold_player(); player.cam.yaw = busy.yaw + PI; player.cam.pitch = -0.02 if film else -0.05; player.cam._want = 1.5; player.cam._height = 1.25 if film else 1.15; player.cam.snap()
func _bath() -> void:
	var q: Rooms = room; q.spray(true); Sfx.play("splash", -14, 1.3); var back := player.global_position; _do("splash", 6.0, func(): q.spray(false); GameState.energy = minf(1, GameState.energy + 0.12); main.living.heal(15); main.living.after_bath(); skip(0.3); GameState.toast.emit("Fresh and clean", "A bath gives some energy back."), q.shower, 0.6, "Taking a bath"); busy["back"] = back; busy["back_yaw"] = 0.0; player.cam.yaw = 0.15; player.cam.pitch = -0.10; player.cam._want = 2.5; player.cam.snap()
func _cook() -> void:
	if not main.rounds.flame(): return
	var own := "fish" if Goods.count("fish") > 0 else ("groceries" if Goods.count("groceries") > 0 else SeaLife.first()); if own == "" and not pay(30, "Vegetables"): return
	if own != "": Goods.take(own)
	main.rounds.cooked(); _do("sweep", 4.0, func(): _do("eat", 3.0, func(): player.rig.hold(""); eat(1.0 if own != "" else 0.8, 45); skip(0.6); GameState.toast.emit("Meen kuzhambu and rice" if own == "fish" or own.begins_with("f_") else "Forest curry and rice" if own.begins_with("m_") else "Rice, sambar and poriyal", "Nothing beats home food.")); player.rig.hold("plate"); Dining.floor_(main), Vector3.INF, PI / 2, "Cooking"); Sfx.play("rain", -26, 1.6)
func _shop(q: Array) -> void:
	player.teleport(room.position + q[0] + Vector3.UP * 0.03, q[4]); main.store.open(q[3], q[2].trim_prefix("Shop at ") if q[2].begins_with("Shop at ") else (title(room.f) if q[3][0] != "snacks" else "Snack counter"))
func _hotel(f: Dictionary) -> void: main.dwell.desk(f)
func _hotel_old(f: Dictionary) -> void: if pay(600, "Hotel room"): close(); _rest(); main.living.after_bath(); GameState.toast.emit(title(f), "A soft bed, hot water, and it is morning.")
func _rest() -> void: skip(fposmod(6.5 - GameState.hour, 24.0), true); GameState.energy = 1.0; main.living.heal(100); _blink(); player.stamina = 1
func wear(i: int) -> void: GameState.outfit = i; Goods.dress(player)
func _wardrobe() -> void: _list("Wardrobe", "What will you wear?", GameState.wardrobe.map(func(i): return [Goods.OUTFITS[int(i)][0], wear.bind(int(i))]))

# --- hospital --------------------------------------------------------------------------
func hospital(why: String) -> void:
	main.race.stop(); main.sky_dive.stop(); main.fly.stop(); main.end_talk(); main.tasks.leave(); main.missions._clear(); close(); flight = null; if shift.size() > 0: _end_shift(false, "")
	player.air = null; player.leave_vehicle(); GameState.health = 55; main.living.restore("hospital"); main.living.book().wounds = []; main.traffic.law.clear(); main.force.clear(); main.traffic.closed = false
	var h := nearest("hospital", player.global_position); if h.is_empty(): var s: Vector3 = main.spawn_point(); h = {"t": "hospital", "n": "First-aid post", "p": [s.x, s.y, s.z], "yaw": PI - deg_to_rad(World.P.head.look), "guess": 1}
	var fee := 0 if int(PhoneCalls.book().policy) >= GameState.day else mini(have(), 120); var c := mini(fee, GameState.coins); GameState.coins -= c; if fee > c: GameState.bank.balance -= fee - c; note("Hospital bill", c - fee)
	skip(3.0); go_in(h); player.set_physics_process(false); player.global_position = room.position + room.bed + Vector3(0, 0, 0.92); player.velocity = Vector3.ZERO; player.heading = 0.0; player.reset_physics_interpolation(); player.cam.yaw = 0.55; player.cam.pitch = -0.35; player.cam.snap(); _wake = 3.6; Sfx.play("fail", -8)
	GameState.toast.emit(title(h), "%s You were brought here and treated. Bill: ₹%d." % [why, fee])

# --- the police station ---------------------------------------------------------------
func _station_desk(n: String) -> void:
	var o := []; var S: Dictionary = GameState.more.get("summons", {})
	if S.size() > 0: o.append(["I got a letter about %s" % Law.WORDS.get(S.what, "a case"), _questioned.bind(S)])
	if main.traffic.law.stars() > 0: o.append(["I give myself up", func(): main.traffic.law.bust(player)])
	else: o.append(["I came to say sorry and pay the fine · ₹100", func(): if pay(100, "Fine"): main.traffic.law.clear()])
	if Goods.count("licence") == 0: o.append(["Apply for an arms licence · ₹1500", func(): if GameState.more.get("record", 0) > 3: GameState.toast.emit("Refused", "With your record? No.") elif pay(1500, "Arms licence"): GameState.bag["licence"] = 1; GameState.toast.emit("Licence given", "Now the licensed counter will sell to you.")])
	o.append_array(main.cabin.reports()); o.append(["Write a complaint", _complaint]); o.append(["Nothing, sir", close]); ask(n, "Yes, tell me.", o)
func _complaint() -> void:
	if main.force.can_complain(): var a: Npc = main.force.attacker; ask("Constable", "%s hit you? Where are they now? We will send a vehicle." % a.brain.full, [["Yes, arrest them", func(): if not main.force.complain(): GameState.toast.emit("Police", "They could not find that person.")], ["Leave it", close]])
	else: ask("Constable", "Who did what, and when? Come within two minutes of a fight, or call 100 from the phone.", [["All right", close]])
## Asked about an old case: the more they have, the harder it is to talk your way out.
func _questioned(S: Dictionary) -> void:
	var cam: String = S.get("cam", ""); ask("Inspector", ("The camera at %s shows somebody like you." % cam) if cam != "" else "Two people described you to us.", [
		["It was me. I am sorry · ₹%d" % S.fine, func(): if pay(int(S.fine), "Fine"): GameState.more.erase("summons"); GameState.toast.emit("Case closed", "You told the truth. Go, and do not come back.")],
		["It was not me", func(): GameState.more.erase("summons"); if randf() < (0.2 if cam != "" else 0.55): GameState.toast.emit("Case closed", "They have nothing more. You can go.") else: custody(1, 0, S.what)],
		["Call my lawyer · ₹900", func(): if pay(900, "Lawyer"): GameState.more.erase("summons"); GameState.toast.emit("Case closed", "The lawyer talked for ten minutes and the inspector gave up.")]])
## Caught: the station, a night or some hours in the lock-up, the fine, and guns stay with the police.
func custody(stars: int, dead: int, why: String) -> void:
	main.race.stop(); main.sky_dive.stop(); main.fly.stop(); main.end_talk(); main.tasks.leave(); main.missions._clear(); close(); flight = null; main.journey.stop(); if shift.size() > 0: _end_shift(false, "")
	player.air = null; player.leave_vehicle(); main.force.clear(); GameState.health = maxf(40, GameState.health); var h := nearest("police", player.global_position)
	if h.is_empty(): var s: Vector3 = main.spawn_point(); h = {"t": "police", "n": "Police outpost", "p": [s.x, s.y, s.z], "yaw": PI - deg_to_rad(World.P.head.look), "guess": 1}
	var fine := mini(have(), 60 * maxi(1, stars) + 350 * mini(dead, 8)); var c := mini(fine, GameState.coins); GameState.coins -= c; if fine > c: GameState.bank.balance -= fine - c
	if fine > 0: note("Police fine", -fine)
	var took := []; for id in GameState.bag.keys(): if Goods.info(id).get("slot", "") in ["weapon", "ammo"] and (Goods.count("licence") == 0 or stars > 1 or id in ["smg", "country"]): took.append(Goods.info(id).n); GameState.bag.erase(id)
	if Shade.seized() > 0: took.append("the sealed packets")
	main.arms.take(""); GameState.more["record"] = int(GameState.more.get("record", 0)) + maxi(1, stars) + dead; go_in(h); var hours := 2.0 + 3.0 * stars + 4.0 * mini(dead, 4)
	var R: RoomsMore = room as RoomsMore; if R and R.cell != Vector3.ZERO: player.teleport(room.position + R.cell, -PI / 2); player.cam.yaw = PI / 2 + 0.5; player.cam.snap()
	Sfx.play("lock", 0, 0.5); GameState.toast.emit("Arrested", "%s for %s. Fine ₹%d.%s" % [title(h), Law.WORDS.get(why, "trouble"), fine, " They kept: " + ", ".join(took.slice(0, 3)) + "." if took.size() > 0 else ""]); jail = hours
	ask("Constable", "Sit quietly. %d hours, then the inspector lets you go." % int(hours), [["Wait for %d hours" % int(hours), _released], ["Call a lawyer · ₹800, out in one hour", _lawyer], ["Ask nicely", _plead]])
func _lawyer() -> void:
	if pay(800, "Lawyer"): jail = 1.0
	_released()
func _plead() -> void:
	if randf() < 0.3: jail = maxf(1.0, jail * 0.5); GameState.toast.emit("The constable", "All right, all right. I will talk to the inspector.")
	_released()
var jail := 0.0
func _released() -> void:
	_blink(); skip(jail); jail = 0.0; main.living.restore("jail"); player.teleport(room.position + Vector3(-0.6, 0.05, 1.4), 0.0); player.cam.snap(); main.missions.begin(); GameState.toast.emit("Released", "The door is behind you. Behave."); main.save()

# --- work ------------------------------------------------------------------------------
func job_here(t: String) -> Array: return jobs.jobs.keys().filter(func(k): return t in jobs.jobs[k].at)
func rank(k: String) -> int: return clampi(int(GameState.jobs.get(k, 0)) / 4, 0, 3)
func wage(k: String) -> int: return int(jobs.jobs[k].pay * (1.0 + 0.35 * rank(k)) * (1.0 + 0.02 * mini(GameState.skill, 10)) * House.smart())
func _job_menu(f: Dictionary) -> void:
	var o := []; for k in job_here(f.t): var j: Dictionary = jobs.jobs[k]; o.append(["%s · ₹%d a shift · %s" % [j.title, wage(k), j.ranks[rank(k)]], start_job.bind(k, f)])
	o.append(["Not now", close]); ask(title(f), "Shift %d of 3 today. Salary goes to your bank account." % (GameState.shifts + 1), o)
func start_job(k: String, f: Dictionary) -> void:
	if GameState.shifts >= 3: GameState.toast.emit("Enough for today", "Three shifts a day is the limit. Sleep, and come back."); return
	if GameState.energy < 0.1: GameState.toast.emit("Too tired to work", "Sleep first, at home or in a hotel."); return
	var j: Dictionary = jobs.jobs[k]; shift = {"id": k, "k": j.type, "f": f, "good": 0, "n": 0, "of": 5}
	match j.type:
		"counter": _task()
		"route": _start_route(j, f)
		"flight": _start_flight()
func _task() -> void:      # one customer at the counter
	if shift.n >= shift.of: _end_shift(true, ""); return
	shift.n += 1; var j: Dictionary = jobs.jobs[shift.id]; var q := _question(j.tasks[randi() % j.tasks.size()]); var o := []; for a in q[2]: o.append([a, _judge.bind(a == q[1], q[1])])
	shift["ans"] = q[1]; o.shuffle(); ask("%s  %d / %d" % [j.ranks[rank(shift.id)], shift.n, shift.of], q[0], o); Sfx.play("talk", -8, randf_range(0.9, 1.2))
	if room and room.staff.size() > 0: room.staff[0].act = "talk"
func _judge(ok: bool, right: String) -> void:
	if shift.is_empty(): return
	if ok: shift.good += 1; Sfx.play("coin", -8, 1.2)
	else: Sfx.play("fail", -12); GameState.toast.emit("Not quite", "Right answer: " + right)
	_task()
func _question(t: String) -> Array:       # [text, right answer, all answers]
	var near := func(n: int, step: int) -> Array:
		var a := [n]; for d in [step, -step, step * 2, step * 3]: if n + d > 0 and a.size() < 4: a.append(n + d)
		return a.map(func(x): return "₹%d" % x)
	match t:
		"change":
			var p := (randi() % 45 + 3) * 10 + 5 * (randi() % 2); var g: int = [100, 200, 500][randi() % 3]; while g <= p: g += 100
			return ["The bill is ₹%d. The customer hands you ₹%d. How much change?" % [p, g], "₹%d" % (g - p), near.call(g - p, 10)]
		"notes": var a := randi() % 6 + 1; var b := randi() % 5 + 1; var c := randi() % 9; var s := a * 500 + b * 200 + c * 50; return ["Count the deposit: %d × ₹500, %d × ₹200, %d × ₹50." % [a, b, c], "₹%d" % s, near.call(s, 100)]
		"balance": var a := (randi() % 80 + 10) * 100; var b := (randi() % 30 + 2) * 50; var c := (randi() % 20 + 1) * 50; return ["Opening balance ₹%d, paid in ₹%d, taken out ₹%d. Closing balance?" % [a, b, c], "₹%d" % (a + b - c), near.call(a + b - c, 50)]
		"order": var x: Array = MENU[randi() % 4]; var y: Array = MENU[randi() % 4]; var n := randi() % 3 + 1; return ["%d × %s at ₹%d and one %s at ₹%d. What is the bill?" % [n, x[0], x[1], y[0], y[1]], "₹%d" % (n * x[1] + y[1]), near.call(n * x[1] + y[1], 10)]
		"platform":
			var r: Array = routes(shift.f.t); if r.size() < 4: r = [["", "Chennai", 0], ["", "Madurai", 0], ["", "Kochi", 0], ["", "Bengaluru", 0]]
			r = r.duplicate(); r.shuffle(); var h := randi() % 12 + 6; var times := []; for i in 4: times.append((h + i) % 24)
			var i := randi() % 4; var s := ""; for k in 4: s += "%s %02d:15%s" % [r[k][1], times[k], ",  " if k < 3 else ""]
			return ["A traveller asks which service leaves at %02d:15.  Board: %s." % [times[i], s], r[i][1], r.slice(0, 4).map(func(q): return q[1])]
	var q: Array = jobs[t][randi() % jobs[t].size()]; return [q[0], q[1], [q[1]] + q[2]]
func _end_shift(ok: bool, why: String) -> void:
	var s := shift; shift = {}; _beam.hide(); close(); main.way = PackedVector3Array(); if not ok:
		if why != "": GameState.toast.emit("Shift over", why); Sfx.play("fail", -8)
		main.missions.begin(); return
	var share: float = 0.4 + 0.6 * float(s.good) / s.of; var got := int(roundf(wage(s.id) * share)); var before := rank(s.id); GameState.jobs[s.id] = int(GameState.jobs.get(s.id, 0)) + (1 if share > 0.6 else 0); GameState.shifts += 1; GameState.count("shift")
	if not GameState.bank.open: GameState.bank.open = true; GameState.toast.emit("Salary account opened", "Your employer opened a bank account for you.")
	GameState.bank.balance += got; note("Salary, " + jobs.jobs[s.id].title, got); if s.k == "counter": skip(2.5)
	else: skip(0.5)
	Sfx.play("complete", -5); main.hud.big_done("Shift done", "%d of %d right.  ₹%d paid into your bank." % [s.good, s.of, got]); main.living.restore("work"); if rank(s.id) > before: GameState.toast.emit("Promoted!", "You are now %s." % jobs.jobs[s.id].ranks[rank(s.id)])
	main.missions.begin(); main.save()
func _start_route(j: Dictionary, f: Dictionary) -> void:
	if room: go_out()
	var P := World.P; var from := player.global_position; var pts: Array = []; var r := RandomNumberGenerator.new(); r.randomize(); var foot: bool = j.vehicle == ""; var mx := 5 if j.vehicle == "bus" else 8
	for k in 160:
		if pts.size() >= int(j.stops): break
		var last: Vector3 = pts[-1] if pts.size() > 0 else from; var a := r.randf() * TAU; var d := r.randf_range(50, 110) if foot else r.randf_range(140, 330); var q := World.clamp_pos(last + Vector3(cos(a), 0, sin(a)) * d); var e := P.nearest(q, mx, 2); if e[0] < 0 or e[2] > 40 or P.ebridge(e[0]): continue
		var at_: Vector3 = P.along(e[0], e[1])[0]; if pts.any(func(o): return o.distance_to(at_) < 40) or P.route(last, at_).size() < 2: continue
		pts.append(at_)
	if pts.size() < 2: _end_shift(false, "No route could be made here."); return
	shift["pts"] = pts; shift.of = pts.size(); shift["i"] = 0; var L := 0.0; var a := from; for q in pts: L += _len(P.route(a, q)); a = q
	shift["left"] = 60.0 + L / (1.9 if foot else (5.0 if j.vehicle == "bus" else 7.5)) + (12.0 * pts.size() if j.vehicle == "bus" else 0.0); if not foot: _spawn(j.vehicle, from)
	_next_stop(); GameState.toast.emit(j.title, "%d stops. Follow the blue line on the map." % pts.size())
func _len(r: PackedVector3Array) -> float:
	var l := 0.0; for i in range(1, r.size()): l += r[i].distance_to(r[i - 1])
	return l
func _spawn(k: String, from: Vector3) -> void:
	var P := World.P; var b := P.nearest(from, 5 if k == "bus" else 8, 4); if b[0] < 0: b = P.nearest(from, 8, 8)
	if b[0] < 0: _end_shift(false, "No road near here for the bus."); return
	var q := P.along(b[0], clampf(b[1], minf(8, P.elen[b[0]] / 2), P.elen[b[0]] - minf(8, P.elen[b[0]] / 2))); var t: Vector3 = q[1]; var p: Vector3 = q[0] + Vector3.UP.cross(t).normalized() * maxf(0, P.ewidth(b[0]) / 2 - Vehicle.SPECS[k].size.x / 2 - 0.3); p.y = World.ground(p) + 0.1; for c in main.traffic.cars.duplicate(): if c.global_position.distance_to(p) < 14: main.traffic.cars.erase(c); c.queue_free()
	for v in main.vehicles.duplicate(): if is_instance_valid(v) and v.global_position.distance_to(p) < Vehicle.SPECS[k].size.z / 2 + 4 and v != player.vehicle: v.queue_free(); main.vehicles.erase(v)
	var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), p)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); shift["v"] = v; player.teleport(p + Vector3.UP.cross(t).normalized() * (v.size.x / 2 + 0.8) + Vector3.UP * 0.2, atan2(t.x, t.z)); player.enter_vehicle(v); v.reset_physics_interpolation()
func _next_stop() -> void:
	shift["beam"] = shift.pts[shift.i]; if shift.id == "bus": main.busrun.stop(shift)
	main.way = World.P.route(player.global_position, shift.beam); main.missions.objective.emit("Stop %d of %d. Halt inside the blue light." % [shift.i + 1, shift.of], jobs.jobs[shift.id].title)
func _route() -> bool:
	var j: Dictionary = jobs.jobs[shift.id]
	if shift.k == "flight": return false
	shift.left -= get_process_delta_time(); main.missions.time_left = maxf(0, shift.left)
	if shift.left <= 0:
		main.missions.time_left = -1; if shift.good > 0: _end_shift(true, "")
		else: _end_shift(false, "Time ran out.")
		return false
	var p := player.global_position; var d := Vector2(p.x - shift.beam.x, p.z - shift.beam.z).length(); var ok: bool = d < 3.5 if j.vehicle == "" else d < 11 and player.vehicle != null and player.vehicle == shift.get("v") and absf(player.vehicle.speed) < 1.2
	if j.vehicle != "" and d < 30 and player.vehicle != null and not ok: main.hud.set_prompt("", "Get out" if absf(player.vehicle.speed) < 6 else ""); 
	if ok and shift.id == "bus" and not main.busrun.served(shift): return false
	if ok:
		shift.good += 1; shift.i += 1; Sfx.play("coin", -6); if shift.i >= shift.pts.size(): main.missions.time_left = -1; _end_shift(true, "")
		else: _next_stop()
	return false
# --- flying ------------------------------------------------------------------------------
func _to_apron() -> void:
	var b: Node3D = null; for v in main.vehicles: if is_instance_valid(v) and v is Aeroplane and v.kind == "plane": b = v; break
	go_out(b.global_position + b.global_basis * Vector3(3.2, 0.3, 0) if b else Vector3.INF); GameState.toast.emit("On the apron", "Press F beside any aircraft to fly it.")
## Puts the player in an aircraft at the start of the runway, or in the air where there is none.
func fly_from_here(k := "plane") -> Aeroplane:
	if room: go_out()
	player.leave_vehicle(); var s := Aeroplane.strip(World.P); var p: Aeroplane
	if s.is_empty() or k == "airliner" and float(Vector2(s[3].a[0] - s[3].b[0], s[3].a[2] - s[3].b[2]).length()) < 1700:
		p = Aeroplane.make_plane(k, Transform3D(Basis(Vector3.UP, player.heading), Vector3.ZERO)); _add(p); p.launch_at(Vector3(player.global_position.x, World.ground(player.global_position) + 420, player.global_position.z), player.heading, p.d.top * 0.62); p.home = Transform3D(Basis(), main.spawn_point() + Vector3(0, -900, 0)); GameState.toast.emit("In the air", "There is no runway here, so you start at 420 m.")
	else: p = Aeroplane.make_plane(k, Transform3D(Basis(Vector3.UP, s[1]), s[0] + s[2] * (p_len(k) + 8.0) + Vector3.UP * 0.05)); _add(p)
	player.global_position = p.global_position; main.world._tick = 0; player.enter_vehicle(p); player.cam.yaw = p.rotation.y + PI; player.cam.snap(); return p
func p_len(k: String) -> float: return Vehicle.SPECS[k].size.z / 2
func _add(p: Aeroplane) -> void: p.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(p); main.vehicles.append(p)
func _start_flight() -> void:
	var p := fly_from_here("plane"); var s := Aeroplane.strip(World.P); var c: Vector3 = s[0]; var t: Vector3 = s[2]; var n := t.cross(Vector3.UP); shift["v"] = p; shift.of = 3; shift.good = 0; shift["i"] = 0; shift["pts"] = [c + t * 2600 + n * 500, c + t * 1300 + n * 1900]; for i in 2: shift.pts[i] = Vector3(clampf(shift.pts[i].x, -Aeroplane.limit() * 0.85, Aeroplane.limit() * 0.85), 0, clampf(shift.pts[i].z, -Aeroplane.limit() * 0.85, Aeroplane.limit() * 0.85))
	shift["beam"] = shift.pts[0]; main.missions.objective.emit("Take off and fly over the first marker.", "Cargo pilot")
func _physics_process(_dt: float) -> void:
	if shift.get("k", "") != "flight" or not is_instance_valid(shift.get("v")): return
	if player.vehicle != shift.v: _end_shift(false, "You left the aircraft."); return
	if shift.i < 2 and Vector2(player.global_position.x - shift.beam.x, player.global_position.z - shift.beam.z).length() < 260: shift.i += 1; shift.good += 1; Sfx.play("coin", -4); shift["beam"] = shift.pts[1] if shift.i == 1 else Aeroplane.strip(World.P)[0]; main.missions.objective.emit("Now the second marker." if shift.i == 1 else "Cargo dropped. Land on the runway.", "Cargo pilot")
func landed(p: Aeroplane, _hard: float, paved: bool) -> void:
	if shift.get("k", "") == "flight" and p == shift.get("v") and shift.i >= 2:
		if paved: shift.good = 3
		_end_shift(true, "")

# --- tickets ------------------------------------------------------------------------------
## Places that can be reached by this kind of transport: [id, name, km], nearest first.
func routes(t: String) -> Array:
	var P := World.P; var o := []; var ix := Place.index(); var me := Vector2(P.head.lat, P.head.lon); for id in ix: if id != P.id and (t in ix[id].get("has", []) or t == "bus"): var km := Geo.dist(me, Vector2(ix[id].lat, ix[id].lon)); if km > 3 and km < {"bus": 420.0, "ferry": 60.0, "airport": 4000.0}.get(t, 4000.0): o.append([id, ix[id].name, km * (1.25 if t != "airport" else 1.0)])
	o.sort_custom(func(a, b): return a[2] < b[2]); return o
func tickets(t: String) -> void:
	if t == "metro" and main.journey.wants(): main.journey.metro.counter(); return
	var T: Array = TRANSIT[t]; var o := []; var P := World.P; var p := player.global_position if not room else out_at
	if t in ["rail", "metro", "bus"]:
		for f in facilities(t): if f.n != "" and Vector2(f.p[0] - p.x, f.p[2] - p.z).length() > 250: var km: float = Vector2(f.p[0] - p.x, f.p[2] - p.z).length() / 1000.0; o.append(["%s · %.1f km · ₹%d" % [f.n, km, T[3]], _ride_to.bind(f, T[3], 0.1 + km / T[2], t)])
	if t != "metro": for r in routes(t): var fare := maxi(T[3], int(roundf(r[2] * T[1] / 5) * 5)); var h: float = 0.3 + r[2] / T[2]; o.append(["%s · %d km · %dh %02dm · ₹%d" % [r[1], r[2], int(h), int(fmod(h, 1) * 60), fare], _go.bind(r[0], t, fare, h)])
	if t == "airport": o.insert(0, ["Hire a small plane and fly it yourself · ₹300", func(): if pay(300, "Aircraft hire"): fly_from_here("plane")])
	if o.is_empty(): ask(TITLE[t], "No services from here today.", [["All right", close]])
	else: _list(TITLE[t] + " tickets", "Where to? You have ₹%d." % have(), o)
func _ride_to(f: Dictionary, fare: int, h: float, k := "") -> void:
	if main.journey.wants() and k != "metro": main.journey.town(f, fare, h, k); return
	if not pay(fare, "Ticket"): return
	_ride_done(f, h)
func _ride_done(f: Dictionary, h: float) -> void:
	GameState.count("ride"); var w := front(f); if room: go_out()
	_blink(); skip(h); player.teleport(f.halt + Vector3.UP * 0.15 if f.has("halt") else w, f.yaw); main.arrive.soon(); main.traffic.fresh = 2.5; GameState.toast.emit(title(f), "You have arrived.")
func _go(id: String, t: String, fare: int, h: float) -> void:
	if main.journey.wants() and t in ["rail", "bus", "airport"]: main.journey.far(id, t, fare, h); return
	_go_seen(id, t, fare, h)
func _go_seen(id: String, t: String, fare: int, h: float) -> void:
	if not pay(fare, "Ticket to " + Place.index()[id].name): return
	GameState.count("ride")
	var fin := func(): skip(h); GameState.arrive = t; main.travel(id)
	if t != "airport" or Aeroplane.strip(World.P).is_empty(): fin.call(); return
	flight = fly_from_here("airliner"); flight.auto = "takeoff"; flight.set_meta("to", Place.index()[id].name); _flight_to = fin; if flight.flying: flight.auto = ""; flight.queue_free(); flight = null; fin.call()
func _town_bus() -> void:
	var o := []; var p := player.global_position; var seen := {}; for t in ["home", "bus", "rail", "airport", "hospital", "metro", "college", "mall"]:
		var f: Dictionary = nearest(t, p); if t == "home": for h in homes(): if is_mine(h): f = h
		if not f.is_empty() and Vector2(f.p[0] - p.x, f.p[2] - p.z).length() > 150: o.append(["Home" if t == "home" else title(f), _ride_to.bind(f, 10, 0.25)]); seen[title(f)] = true
	for q in World.P.head.stops: var n: String = str(q[4]); if n != "" and not seen.has(n) and Vector2(q[0] - p.x, q[2] - p.z).length() > 200: seen[n] = true; o.append([n, _ride_to.bind({"t": "bus", "n": n, "p": [q[0], q[1], q[2]], "yaw": q[3]}, 10, 0.2)])
	o.push_front(["A share auto with others", main.customs.share_menu])
	if o.size() < 2: GameState.toast.emit("No bus now", "This stop has no other service."); return
	_list("Town bus", "Where to? ₹10 anywhere in town.", o)
## Called when a place opens: stand at the right station, terminal or pin.
func arrive() -> void:
	var t: String = GameState.arrive; GameState.arrive = ""; if t == "": return
	var f := nearest(t, main.spawn_point()); if f.is_empty(): return
	GameState.position = front(f); GameState.yaw = f.yaw
func leave_place() -> void: busy = {}; main.store.close(); main.phone.close(); main.bag.close(); main.journey.stop(); main.play.stop(); close(); shift = {}; flight = null; _wake = 0; player.rig.down = 0; _homes_for = ""; DayNight.indoors = false; if room: room.queue_free(); room = null

# --- what the phone asks for -------------------------------------------------------------
func cab(to: Vector3, hours: float, name_: String) -> void:
	if room: go_out()
	player.leave_vehicle(); _blink(); skip(hours); main.traffic.fresh = 2.5; player.teleport(to, player.heading); main.arrive.soon(); main.world._tick = 0; GameState.toast.emit("You are here", name_); main.rate.after("ride", "Cab", ["Selvam, driver", "Bala, driver", "Imran, driver", "Devi, driver"].pick_random())
## A hired vehicle at the side of the nearest road.
func bring(k: String) -> Vehicle:
	var P := World.P; var b := P.nearest(player.global_position, 4 if k == "bus" else 8, 4); if b[0] < 0: return null
	var q := P.along(b[0], clampf(b[1] + 4.0, minf(6, P.elen[b[0]] / 2), P.elen[b[0]] - minf(6, P.elen[b[0]] / 2))); var t: Vector3 = q[1]; var p: Vector3 = q[0] + Vector3.UP.cross(t).normalized() * maxf(0, P.ewidth(b[0]) / 2 - Vehicle.SPECS[k].size.x / 2 - 0.35); p.y = World.ground(p) + 0.1; var L: float = Vehicle.SPECS[k].size.z / 2
	for c in main.traffic.cars.duplicate(): if c.global_position.distance_to(p) < L + 5: main.traffic.cars.erase(c); c.queue_free()
	for v in main.vehicles.duplicate(): if is_instance_valid(v) and v.global_position.distance_to(p) < L + v.size.z / 2 + 0.5: v.queue_free(); main.vehicles.erase(v)
	var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), p)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); v.reset_physics_interpolation(); return v
