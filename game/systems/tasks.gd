class_name Tasks extends Node3D
## Things to do between missions: people in the street who need a hand, taxi work, daily challenges, medals,
## peacock feathers to find, shops to own and vehicles to keep. Nothing here pays for hurting ordinary people.
var main: Node
var player: Player
var job := {}                    # the favour or fare in hand
var asker: Npc = null            # somebody nearby who wants to ask you something
var duty := false                # driving passengers
var _next := 45.0
var _sign := Label3D.new()
var _beam := MeshInstance3D.new()
var _last := Vector3.INF
var _walk := 0.0
var _drive := 0.0
var _t := 0.0
var _feath := {}                 # number -> node
var _rider: CharacterRig = null

# daily: [counter, words, small number, step, reward]
const DAILY := [["talk", "Talk to %d people", 4, 3, 120], ["walk", "Walk or run %d metres", 800, 600, 140], ["drive", "Drive %d kilometres", 2, 1, 180], ["photo", "Take %d photos", 2, 2, 90], ["favour", "Help %d people in the street", 1, 1, 220], ["fare", "Bring %d passengers where they want to go", 2, 1, 260], ["race", "Finish %d races", 1, 1, 260], ["eat", "Eat or drink %d times", 2, 1, 80], ["shift", "Work %d shifts", 1, 1, 200], ["feather", "Find %d peacock feathers", 1, 1, 160], ["ride", "Take a bus or a train %d times", 1, 1, 110], ["goon", "Send %d bullies home", 2, 1, 300], ["buy", "Buy %d things in a shop", 1, 1, 90], ["whole", "Drive %d kilometres without a crash", 1, 1, 240]]
# medals: [counter, how many, title, words, reward]
const MEDALS := [["mission", 1, "First steps", "Finish a mission", 50], ["mission", 5, "Trusted", "Finish 5 missions", 300], ["mission", 15, "The whole story", "Finish 15 missions", 3000], ["talk", 25, "Friendly face", "Talk to 25 people", 200], ["talk", 150, "Everybody's friend", "Talk to 150 people", 1500], ["favour", 5, "Helping hand", "5 favours", 300], ["favour", 25, "Pride of the street", "25 favours", 2000], ["fare", 10, "Meter down", "10 passengers", 500], ["fare", 50, "King of the autos", "50 passengers", 4000], ["goon", 6, "Not in my street", "Send 6 bullies home", 500], ["race", 5, "Racer", "Finish 5 races", 400], ["walk", 10000, "Good shoes", "Walk 10 km", 400], ["walk", 50000, "On foot across India", "Walk 50 km", 3000], ["drive", 50, "Road traveller", "Drive 50 km", 500], ["drive", 300, "Highway heart", "Drive 300 km", 4000], ["photo", 20, "Photographer", "Take 20 photos", 300], ["feather", 12, "Peacock", "Find 12 feathers", 600], ["feather", 60, "Dance of the peacock", "Find 60 feathers", 5000], ["owned", 1, "Shop owner", "Own a business", 200], ["owned", 6, "Business family", "Own 6 businesses", 6000], ["shift", 15, "Hard worker", "Work 15 shifts", 800], ["ride", 15, "Window seat", "15 bus or train trips", 400], ["place", 10, "Traveller", "See 10 places", 800], ["chase", 5, "Fast legs", "Catch 5 runners", 500]]
# kind of shop: [price, a day's profit]
const TRADE := {"workshop": [48000, 1900], "motors": [180000, 6600], "coffee": [18000, 780], "pizza": [26000, 1080], "burger": [22000, 920], "cakes": [17000, 740], "laptops": [60000, 2300], "vegetables": [9000, 420], "fishshop": [11000, 500], "meat": [12000, 540], "tea": [5000, 270], "momo": [8000, 390], "tailor": [10000, 440], "food": [14000, 620], "bakery": [16000, 700], "flower": [6000, 300], "books": [15000, 560], "gift": [12000, 500], "salon": [13000, 580], "mobile": [28000, 1150], "shoes": [24000, 980], "grocery": [22000, 960], "clothes": [36000, 1500], "pharmacy": [30000, 1300], "electric": [38000, 1550], "jewel": [95000, 3600], "hotel": [120000, 4700], "cinema": [150000, 6000], "mall": [320000, 12500], "fuel": [140000, 5300]}
const PRICE := {"scooter": 9000, "bike": 18000, "auto": 14000, "car": 48000, "sport": 260000, "bus": 160000}
const PAINT := [["White", Color(0.86, 0.86, 0.84)], ["Black", Color(0.05, 0.05, 0.06)], ["Red", Color(0.55, 0.04, 0.04)], ["Blue", Color(0.05, 0.14, 0.42)], ["Green", Color(0.05, 0.26, 0.12)], ["Silver", Color(0.50, 0.52, 0.55)], ["Saffron", Color(0.80, 0.30, 0.03)], ["Turquoise", Color(0.03, 0.42, 0.42)], ["Purple", Color(0.26, 0.06, 0.34)], ["Sunset", Color(0.90, 0.16, 0.02)], ["Lime", Color(0.36, 0.62, 0.04)], ["Sky", Color(0.16, 0.46, 0.78)], ["Rose", Color(0.80, 0.20, 0.38)], ["Wine", Color(0.24, 0.01, 0.05)], ["Gold", Color(0.72, 0.48, 0.10)]]

func _ready() -> void:
	_sign.text = "!"; _sign.font_size = 170; _sign.outline_size = 34; _sign.pixel_size = 0.004; _sign.modulate = Style.MARI; _sign.outline_modulate = Color(0.1, 0.05, 0.08); _sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _sign.no_depth_test = true; add_child(_sign); _sign.hide(); add_child(_beam); _beam.hide(); GameState.counted.connect(_counted)
var deeds := Deeds.new()
func setup(m: Node) -> void: main = m; player = m.player; deeds.setup(self); add_child(deeds); _beam.mesh = m.missions._beam.mesh; _beam.material_override = m.missions._beam.material_override; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func busy() -> bool: return not job.is_empty()
func leave() -> void:            # another place, a hospital bed, a race: whatever was in hand is over
	if busy(): _end(false, "")
	asker = null; _sign.hide(); duty = false; _next = 40.0; for k in _feath: _feath[k].queue_free()
	_feath.clear(); _last = Vector3.INF

# --- daily challenges and medals ------------------------------------------------------
## Three for the day, the same for everybody on that day: [counter, words, needed, done, reward, claimed]
func daily() -> Array:
	var T: Dictionary = GameState.tally; if int(T.get("d_day", -1)) != GameState.day: T["d_day"] = GameState.day; for i in 3: T["d%d" % i] = 0; T["dc%d" % i] = 0
	var r := RandomNumberGenerator.new(); r.seed = 9001 + GameState.day * 77; var o := []; var pool := DAILY.duplicate()
	for i in 3: var q: Array = pool.pop_at(r.randi() % pool.size()); var n: int = q[2] + q[3] * (r.randi() % 3); o.append([q[0], q[1] % n, n, float(T.get("d%d" % i, 0)), int(q[4] * (1.0 + 0.4 * float(n - q[2]) / q[3])), int(T.get("dc%d" % i, 0)) == 1])
	return o
func _counted(what: String, n: float) -> void:
	if not main: return
	var D := daily()
	for i in 3:
		if D[i][0] != what or D[i][5]: continue
		GameState.tally["d%d" % i] = D[i][3] + n
		if D[i][3] + n >= D[i][2]: GameState.tally["dc%d" % i] = 1; GameState.coins += D[i][4]; GameState.toast.emit("Challenge done", "%s   +₹%d" % [D[i][1], D[i][4]]); Sfx.play("complete", -8); if range(3).all(func(k): return int(GameState.tally["dc%d" % k]) == 1): GameState.coins += 300; GameState.toast.emit("All three today", "A bonus of ₹300.")
	var v := float(GameState.tally.get(what, 0))
	for m in MEDALS: if m[0] == what and v >= m[1] and v - n < m[1]: GameState.coins += m[4]; GameState.toast.emit("Medal: " + m[2], "%s   +₹%d" % [m[3], m[4]]); Sfx.play("complete", -6)
static func medals() -> int: return MEDALS.filter(func(m): return float(GameState.tally.get(m[0], 0)) >= m[1]).size()

# --- every frame ----------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if not main or main.state != 2 or not World.P: return
	_meter(dt); _t -= dt; if _t <= 0: _t = 0.5; _feathers(); _look()
	for k in _feath: _feath[k].rotation.y += dt * 1.4
	if busy(): _work(dt); return
	deeds.greet(dt)
	if is_instance_valid(asker): _sign.global_position = asker.global_position + Vector3.UP * (2.25 + 0.06 * sin(Time.get_ticks_msec() * 0.005))
	if duty: _hail(dt)
	elif _calm(): _next -= dt; if _next <= 0: _next = 6.0; _find_asker()
	if player.vehicle and not player.vehicle is Boat and GameInput.just("duty"): toggle()
func _calm() -> bool: return player.vehicle == null and not player.air and not main.race.active() and not main.fly.on and not main.life.room and main.life.shift.is_empty() and main.traffic.law.stars() == 0 and not main.missions._on and not main.missions.talking() and not is_instance_valid(asker)
func _meter(dt: float) -> void:
	var p := player.global_position; if _last == Vector3.INF or main.life.room or player.air or player.rig.rag: _last = p; return
	var d := Vector2(p.x - _last.x, p.z - _last.z).length(); _last = p; if d > 60 * dt + 1 : return
	if player.vehicle == null: _walk += d
	elif not player.vehicle is Aeroplane: _drive += d; if player.vehicle.get("bumped_") == true: player.vehicle.bumped_ = false; GameState.tally["clean"] = 0.0
	if _walk > 50: GameState.count("walk", _walk); _walk = 0
	if _drive > 100: GameState.count("drive", _drive / 1000); GameState.tally["clean"] = float(GameState.tally.get("clean", 0)) + _drive / 1000; if GameState.tally.clean >= 1.0: GameState.tally["clean"] = 0.0; GameState.count("whole")
	if _drive > 100: _drive = 0
func _look() -> void: if asker != null and (not is_instance_valid(asker) or asker.global_position.distance_to(player.global_position) > 60 or not asker.state in ["act", "task", "stand", "go", "commute"]): asker = null; _sign.hide(); _next = 20.0
func _gap(p: Vector3) -> float: return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()
func _say(t: String) -> void: main.missions.objective.emit(t, job.get("title", "Street work"))
func _point(p: Vector3) -> void: job["to"] = p; main.missions.marker = p; _beam.global_position = p + Vector3.UP * 13; _beam.show()
func _end(ok: bool, why: String) -> void:
	if is_instance_valid(job.get("n")): job.n.set_meta("keep", null)
	var j := job; job = {}; deeds.stop(); if j.k == "deed" and is_instance_valid(j.get("n")): j.n.rig.show(); j.n._t = 0
	if ok and j.k != "deed" and j.k != "fare": Deeds.add(2)
	_beam.hide(); main.way = PackedVector3Array(); main.missions.time_left = -1; main.missions._clear(); player.carrying = false; if is_instance_valid(_rider): _rider.queue_free()
	_rider = null
	_next = randf_range(70, 130); asker = null; _sign.hide()
	if ok and j.k == "fare" and j.has("full"): j.pay = int(j.pay) + main.rate.ridden(j.who.name, int(j.pay), int(j.get("bumps", 0)), clampf(float(j.left) / maxf(1.0, float(j.full)), 0.0, 1.0))
	if ok: GameState.coins += int(j.pay); GameState.count("fare" if j.k == "fare" else "favour"); Sfx.play("coin" if j.k == "fare" else "complete", -5); GameState.toast.emit(j.title, "%s   +₹%d" % [why, j.pay])
	elif why != "": GameState.toast.emit(j.title, why); Sfx.play("fail", -8)
	if ok and j.get("who") is Brain: j.who.opinion = minf(1.0, j.who.opinion + 0.5); j.who.learn({"what": "helped", "text": "Somebody helped me near %s, just like that. Good people still exist." % World.place_name(player.global_position), "you": true, "bad": false, "seen": true, "t": Talk.clock})
	main.missions.begin()

# --- somebody needs a hand --------------------------------------------------------------
const KINDS := ["parcel", "wallet", "way", "bully", "photo", "run", "lift"]
func _find_asker(want := "") -> bool:
	var o: Array = main.traffic.people.filter(func(n): return is_instance_valid(n) and n.named == "" and n.state in ["act", "task", "commute", "go"] and n.brain.opinion > -0.2 and not n.brain.job in ["police", "traffic police", "fisher"] and n.post.is_empty() and _gap(n.global_position) > 6 and _gap(n.global_position) < 45)
	if o.is_empty(): return false
	asker = o[randi() % o.size()]; asker.set_meta("favour", want if want != "" else (KINDS[randi() % KINDS.size()] if randf() < 0.35 else Deeds.next_kind())); _sign.show(); asker.say("hail_auto") if asker.get_meta("favour") == "lift" else asker.bark("Excuse me! One minute!"); return true
func asks(n: Npc) -> bool: return n == asker and is_instance_valid(asker) and not busy()
func _shop(r0: float, r1: float, kinds := []) -> Dictionary:
	var o: Array = World.P.head.get("facilities", []).filter(func(f): return _gap(Life.at(f)) > r0 and _gap(Life.at(f)) < r1 and (kinds.is_empty() or f.t in kinds) and World.P.nearest(Life.at(f), 11, 2)[0] >= 0)
	return o[randi() % o.size()] if o.size() > 0 else {}
func hear(n: Npc) -> void:
	var k: String = n.get_meta("favour"); var b := n.brain; var L: Life = main.life; n._leave(); n.state = "talk"; n._t = 30; n.rig.act = "talk"; var f := {}
	if k == "parcel": f = _shop(90, 420)
	if k == "lift": f = _shop(260, 900)
	if k == "way": f = _shop(80, 500)
	if k in ["parcel", "lift", "way"] and f.is_empty(): k = "photo"
	if Deeds.ALL.has(k):
		var w := deeds.words(k)
		if w.is_empty(): k = "photo"
		else: L.ask(b.name, w[0], [["Yes, I will help", func(): L.close(); if is_instance_valid(n): deeds.begin(k, n, w[1])], ["Sorry, not now", func(): L.close(); asker = null; _sign.hide(); _next = 60.0; n._t = 0]]); return
	var name_: String = Life.title(f) if f.size() > 0 else ""
	if k == "way": _question(n, f); return
	var words: Dictionary = {"parcel": "Could you take this packet to %s? My bus is coming and they close soon." % name_, "wallet": "I dropped my wallet somewhere here! Black leather. Please, help me look.", "bully": "Those boys took money from me again, and they are coming back. Will you stand with me?", "photo": "Would you take a photo of me? With your phone. I will send it to my mother.", "run": "You look fast. A race on foot to the next corner? If you win, the juice is on me.", "lift": "No auto stops today. Could you drive me to %s? I will pay." % name_}
	L.ask(b.name, words[k], [["Yes, of course", func(): L.close(); _accept(k, n, f)], ["Sorry, not now", func(): L.close(); asker = null; _sign.hide(); _next = 60.0; n._t = 0]])
func _question(n: Npc, f: Dictionary) -> void:
	var D := ["north", "east", "south", "west"]; var right := posmod(roundi(atan2(f.p[0] - player.global_position.x, -(f.p[2] - player.global_position.z)) / (PI / 2)), 4); var L: Life = main.life
	var done := func(ok: bool) -> void: L.close(); job = {"k": "way", "title": "Show the way", "pay": 60, "who": n.brain}; n._t = 0; n.rig.act = "greet"; _end(ok, "Right! Thank you." if ok else "They walk off and look puzzled. It was %s." % D[right])
	L.ask(n.brain.name, "I am new here. Which way is %s?   (Your map can help: M)" % Life.title(f), range(4).map(func(i): return ["To the " + D[i], func(): done.call(i == right)]))
func _accept(k: String, n: Npc, f: Dictionary) -> void:
	if not is_instance_valid(n): return
	var M: Missions = main.missions; job = {"k": k, "who": n.brain, "n": n, "f": f, "home": n.global_position, "pay": 80, "title": {"parcel": "A small errand", "wallet": "The lost wallet", "bully": "Not in my street", "photo": "Smile, please", "run": "To the next corner", "lift": "A lift"}[k], "left": -1.0}; _sign.hide(); M._beam.hide(); M._clear()
	match k:
		"parcel": var to := Life.front(f, 1.4); var d := _gap(to); player.carrying = true; player.load_kg = [5.0, 9.0, 26.0][int(d) % 3]; _point(to); job.left = 45 + d / 2.6; job.pay = int((60 + d * 0.4) * (1.4 if player.load_kg > 20 else 1.0)); main.way = World.P.route(player.global_position, to); _say("Bring the packet to %s" % Life.title(f)); n._t = 0
		"wallet": job.pay = 130; job.left = 150.0; M.scatter("wallet", n.global_position, 1, 34.0); _say("Look for the wallet on the ground nearby"); _beam.hide(); n._t = 160
		"bully": job.pay = 380; _point(World.P.roadside(n.global_position + Vector3(9, 0, 9), 1.0, 0.8)); _say("Send the bullies home"); n._t = 60
		"photo": job.pay = 70; job["mark"] = int(GameState.tally.get("photo", 0)); n._t = 90; n.rig.act = "wave"; n.state = "stand"; _say("Phone, Camera, then [F] for the main camera: take a photo of %s" % n.brain.name)
		"run":
			var P := World.P; var to := Vector3.INF
			for i in 40:
				var a := randf() * TAU; var q := P.roadside(n.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(90, 170), 1.0, 0.9); var w := P.route(n.global_position, q); var l := 0.0; for z in range(1, w.size()): l += w[z].distance_to(w[z - 1])
				if w.size() > 1 and l > 80 and l < 240 and absf(q.y - n.global_position.y) < 8: to = q; break
			if to == Vector3.INF: _end(false, "No good way to run here."); return
			var way := P.route(n.global_position, to); _point(to); job.pay = 150; main.way = way; n.speed = 4.35; n.follow(main.traffic.citizens.beside(way, n.side), to); n._t = 200; n.rig.hold(""); _say("Be first at the marker")
		"lift": var d := _gap(Life.front(f)); job.pay = 60 + int(d * 0.35); job["wait"] = true; n._t = 200; n.state = "stand"; n.rig.act = "hail"; _say("Get any vehicle and stop beside %s" % n.brain.name)
func _body() -> Npc: var n = job.get("n"); return n if is_instance_valid(n) else null
func _work(dt: float) -> void:
	var n := _body(); var M: Missions = main.missions
	if job.left > 0:
		job.left -= dt; M.time_left = job.left; if job.left <= 0: _end(false, "Too late. They could not wait any longer."); return
	if GameState.health <= 0 or main.life.room and job.k != "parcel" or player.air or main.race.active(): _end(false, "You gave it up."); return
	match job.k:
		"parcel": if _gap(job.to) < 3.2 and player.vehicle == null: _end(true, "Delivered to %s." % Life.title(job.f))
		"wallet":
			if not job.has("got"):
				if M._picked(): job["got"] = true; _point(n.global_position if n else job.home); _say("Bring the wallet back")
			else:
				if n: _point(n.global_position)
				if _gap(job.to) < 2.6: _end(true, "Everything is still inside!")
		"bully":
			if n: n._t = 20.0; n.state = "talk" if n.state != "down" else n.state
			if M._brawl(job.to, 2, false, dt): _end(true, "They will not come back here.")
		"photo":
			if not n or n.state == "down": _end(false, "They have gone."); return
			n._t = 20.0; n.state = "stand"; n.rig.act = "wave"; var c := int(GameState.tally.get("photo", 0)); if c > job.mark: job.mark = c; if _gap(n.global_position) < 9 and main.cam.cam.is_position_in_frustum(n.global_position + Vector3.UP * 1.4): _end(true, "Lovely. My mother will frame it.")
		"run":
			if _gap(job.to) < 3 and player.vehicle == null: _end(true, "First! That juice is yours.")
			elif player.vehicle: _end(false, "On foot, I said!")
			elif not n or n.global_position.distance_to(job.to) < 4 or n.state in ["down", "flee"]: _end(false, "They were there before you.")
		"lift", "fare": _lift(n)
		"deed": deeds.tick(dt)
## Passengers: stop beside them, wait until they sit, drive with care, stop at the door.
func _lift(n: Npc) -> void:
	var v := player.vehicle
	if job.get("wait", false):
		if not n or n.state in ["down", "flee"]: _end(false, "They have gone."); return
		n._t = 60.0; n.state = "stand"; if _gap(n.global_position) > 130: _end(false, "They found somebody else."); return
		if job.k == "fare": _point(n.global_position)
		if v and not v is Boat and not v is Aeroplane and absf(v.speed) < 0.8 and _gap(n.global_position) < 5.5:
			job.erase("wait"); job["from"] = v; var to := Life.front(job.f, 1.0); var b := World.P.nearest(to, 6, 4); if b[0] >= 0: to = World.P.along(b[0], b[1])[0]
			var r := World.P.route(v.global_position, to); var d := 0.0; for i in range(1, r.size()): d += r[i].distance_to(r[i - 1])
			job["d"] = d; job["left"] = 35.0 + d / 6.5; job["full"] = job.left; job["bumps"] = 0; _point(to); main.way = r; job.erase("n"); _say("Drive to %s" % Life.title(job.f)); GameState.toast.emit(job.who.name, "%s, please. And slowly, slowly!" % Life.title(job.f)); Sfx.play("click", -4, 0.6)
			_rider = CharacterRig.make(n.brain.look, n.rig.tints); Seats.put(v, _rider)
			n._leave(); n.brain.npc = null; main.traffic.people.erase(n); n.queue_free(); asker = null
		return
	if v != job.from:
		job["out"] = job.get("out", 0.0) + get_physics_process_delta_time(); if job.out > 20 or not is_instance_valid(job.from): _end(false, "The passenger got out and walked.")
		return
	job["out"] = 0.0
	if v.get("bumped_") == true:
		v.bumped_ = false; job.bumps += 1; GameState.tally["clean"] = 0.0; if is_instance_valid(_rider): _rider.flinch()
		if job.bumps == 3: GameState.toast.emit(job.who.name, "Aiyo! My back!")
	if _gap(job.to) < 9 and absf(v.speed) < 0.8:
		var quick: float = clampf(job.left / job.full, 0, 1); job.pay = maxi(25, int((35 + job.d * 0.11) * (1.0 + 0.5 * quick) - job.bumps * 12)); if job.k == "lift": job.pay += 50
		_let_out(v); _end(true, "Thank you. %s" % ("Smooth ride!" if job.bumps == 0 else "Next time, use the brakes."))
## The passenger steps out at the kerb side and walks on.
func _let_out(v: Vehicle) -> void:
	var b: Brain = job.who; var n := Npc.make(b); n.mgr = main.traffic; n.player = player; main.traffic.add_child(n); main.traffic.people.append(n); var p := v.to_global(Vector3(v.size.x / 2 + 0.7, 0, 0)); p.y = World.ground(p) + 0.05; n.global_position = p; n._heading = v.rotation.y; b.trail = PackedVector3Array(); b.step = Citizens.due(b); n._resume()

# --- taxi work ---------------------------------------------------------------------------
func toggle() -> void:
	duty = not duty; _next = 2.0; if not duty and busy() and job.k == "fare": _end(false, "You went off duty.")
	GameState.toast.emit("On duty" if duty else "Off duty", "People at the roadside will wave. Stop beside them." if duty else "Drive where you like."); Sfx.play("click", -4, 0.8)
func _hail(dt: float) -> void:
	if player.vehicle == null: if _next < -30: toggle()
	_next -= dt; if _next > 0 or player.vehicle == null or player.vehicle is Boat or player.vehicle is Aeroplane: return
	_next = 1.0; var P := World.P; var v := player.vehicle; var fw := Vector3(sin(v.rotation.y), 0, cos(v.rotation.y)); var f := _shop(220, 1400); if f.is_empty(): return
	for i in 30:
		var q := P.roadside(v.global_position + fw * randf_range(35, 130) + fw.cross(Vector3.UP) * randf_range(-50, 50), 1.0 if randf() < 0.5 else -1.0, 0.7); var b := P.nearest(q, 8, 1); if b[0] < 0 or P.ewidth(b[0]) < 3.2 or P.on_road(q, -0.2) or q.distance_to(v.global_position) < 25: continue
		var o: Array = main.traffic.residents.filter(func(r): return not r.away() and not r.job in ["police", "street vendor", "fisher"]); if o.is_empty(): return
		var br: Brain = o[randi() % o.size()]; br.visitor = false; br.trail = PackedVector3Array(); br.step = Citizens.due(br); var n := Npc.make(br); n.mgr = main.traffic; n.player = player; main.traffic.add_child(n); main.traffic.people.append(n); n.global_position = q; n.e = b[0]; n.s = b[1]; n.state = "stand"; n._t = 90; n.set_meta("keep", true); n.rig.act = "hail"; var t := v.global_position - q; n._heading = atan2(t.x, t.z)
		job = {"k": "fare", "title": "Passenger", "pay": 0, "who": br, "n": n, "f": f, "home": q, "left": -1.0, "wait": true}; main.missions._beam.hide(); main.missions._clear(); _point(q); _say("Somebody is waving. Stop beside them."); return

# --- peacock feathers -----------------------------------------------------------------------
const FEATHERS := 12
static func feather_at(i: int) -> Vector3:
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + i * 7919; var c := Vector3(P.head.spawn[0], 0, P.head.spawn[2]); var reach := minf(P.R * 0.6, 120.0 + i * 70.0)
	for k in 60:
		var q := c + Vector3(r.randf_range(-reach, reach), 0, r.randf_range(-reach, reach)); if absf(q.x) > P.R - 60 or absf(q.z) > P.R - 60: continue
		var b := P.nearest(q, 11, 2); if b[0] < 0 or P.ecls(b[0]) > 10 or P.ebridge(b[0]): continue
		var p := P.roadside(q, 1.0 if k % 2 else -1.0, 0.9); if not P.on_road(p, -0.2) or k > 45: return p
	return P.roadside(c, 1.0)
static func found() -> Array: return GameState.feathers.get(World.P.id, [])
var _fat: Array[Vector3] = []; var _fid := ""
func _feathers() -> void:
	if _fid != World.P.id: _fid = World.P.id; _fat.clear(); for i in FEATHERS: _fat.append(feather_at(i))
	for i in FEATHERS:
		var d := _gap(_fat[i]); var have: bool = found().any(func(x): return int(x) == i)
		if d < 70 and not have and not _feath.has(i): _feath[i] = _feather(_fat[i])
		elif _feath.has(i) and (d > 90 or have): _feath[i].queue_free(); _feath.erase(i)
		if d < 1.7 and not have and player.vehicle == null and not main.life.room: GameState.feathers[World.P.id] = found() + [i]; GameState.coins += 25; Sfx.play("coin", -3, 1.4); GameState.toast.emit("Peacock feather", "%d of %d in %s   +₹25" % [found().size(), FEATHERS, World.P.head.name]); GameState.count("feather"); if found().size() == FEATHERS: GameState.coins += 1200; GameState.toast.emit("All feathers of %s" % World.P.head.name, "+₹1200"); Sfx.play("complete", -4)
func _feather(p: Vector3) -> Node3D:
	var b := MeshBuilder.new(); b.lathe("flat", Vector3(0, -0.45, 0), [Vector2(0.012, 0), Vector2(0.008, 0.9)], 5, Color(0.85, 0.80, 0.62))
	for q in [[0.17, 0.27, Color(0.05, 0.36, 0.16)], [0.115, 0.18, Color(0.62, 0.42, 0.08)], [0.075, 0.115, Color(0.02, 0.42, 0.62)], [0.04, 0.06, Color(0.03, 0.05, 0.30)]]:
		for i in 14: var a := TAU * i / 14; var c := TAU * (i + 1) / 14; for z in [1, -1]: var h: float = 0.004 * z * (1 + 0.2 / q[0]); b.quad("flat", Vector3(0, 0.30, h), Vector3(cos(a) * q[0], 0.30 + sin(a) * q[1], h), Vector3(cos(c) * q[0], 0.30 + sin(c) * q[1], h), Vector3(0, 0.30, h), q[2]) if z > 0 else b.quad("flat", Vector3(0, 0.30, h), Vector3(cos(c) * q[0], 0.30 + sin(c) * q[1], h), Vector3(cos(a) * q[0], 0.30 + sin(a) * q[1], h), Vector3(0, 0.30, h), q[2])
	var n := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.rotation.z = 0.25; n.add_child(m); add_child(n); n.global_position = Vector3(p.x, World.ground(p) + 1.05, p.z); return n

# --- shops of your own ------------------------------------------------------------------------
static func key(f: Dictionary) -> String: return "%s/%d/%d" % [World.P.id, int(f.p[0]), int(f.p[2])]
static func price(f: Dictionary) -> int: return int(TRADE[f.t][0] * (0.9 + 0.2 * (absi(hash(key(f))) % 100) / 100.0) * Growth.price() / 100.0) * 100
func buy(f: Dictionary) -> bool:
	if GameState.owned.has(key(f)) or not main.life.pay(price(f), "Business: " + Life.title(f)): return false
	GameState.owned[key(f)] = {"t": f.t, "name": Life.title(f), "place": World.P.id, "stock": 1.0, "paid": price(f)}; GameState.count("owned"); GameState.toast.emit("It is yours", "%s earns about ₹%d a day while the shelves are full." % [Life.title(f), TRADE[f.t][1]]); Sfx.play("complete", -5); return true
func restock(k: String) -> bool:
	var o: Dictionary = GameState.owned[k]; var c := int(TRADE[o.t][1] * 0.8 * (1.0 - o.stock)); if c <= 0: return true
	if not main.life.pay(c, "Goods for " + o.name): return false
	o.stock = 1.0; return true
## Every morning the shops pay in what they earned; empty shelves earn little.
static func morning(L: Life) -> int:
	var sum := 0; for k in GameState.owned: var o: Dictionary = GameState.owned[k]; if TRADE.has(o.t): sum += maxi(0, Trade.earns(k, o)); o.stock = maxf(0.0, float(o.stock) - 0.22)
	if sum > 0: GameState.bank.open = true; GameState.bank.balance += sum; L.note("Your shops", sum); GameState.toast.emit("Your shops", "₹%d came in from %d %s." % [sum, GameState.owned.size(), "shop" if GameState.owned.size() == 1 else "shops"])
	return sum

# --- vehicles of your own -----------------------------------------------------------------------
func buy_vehicle(k: String) -> bool:
	if not main.life.pay(PRICE[k], Vehicle.SPECS[k].name): return false
	GameState.garage.append({"kind": k, "c": 0, "tune": 0}); GameState.count("vehicle"); Sfx.play("complete", -6); return true
func fetch(i: int) -> Vehicle:
	for v in main.vehicles.duplicate(): if is_instance_valid(v) and v.get_meta("own", -1) == i and v != player.vehicle: main.vehicles.erase(v); v.queue_free()
	var g: Dictionary = GameState.garage[i]; var v: Vehicle = main.life.bring(g.kind); if v: v.set_meta("own", i); dress(v, g)
	return v
static func dress(v: Vehicle, g: Dictionary) -> void: v.repaint(PAINT[clampi(int(g.c), 0, PAINT.size() - 1)][1]); v.tune = int(g.tune); Motors.dress(v, g)
func tune_price(g: Dictionary) -> int: return int(Motors.new_price(g) * [0.10, 0.18, 0.30, 0.0][clampi(int(g.tune), 0, 3)])
