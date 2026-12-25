class_name Rounds extends Node3D
## Who comes to the door: the rubbish vehicle in the morning, with its tune, and the gas vehicle in the day. People bring their two buckets out of their own doors.
## Your own house has rubbish to carry out too, and a gas cylinder that runs empty. The yard outside the town buys what was sorted well.
const TUNE := [0, 4, 7, 12, 11, 7, 4, 7, 9, 7, 5, 4, 2, 4, 0]
const THINGS := [["A banana peel", 0], ["A milk packet, rinsed", 1], ["An old battery", 2], ["Yesterday's rice", 0], ["The newspaper", 1], ["A broken bulb", 2], ["Tea leaves", 0], ["A shampoo bottle", 1], ["Old tablets", 2], ["Coconut shell", 0], ["A biscuit box", 1], ["Dry flowers from the prayer shelf", 0], ["A steel tin with a hole", 1], ["A dead phone charger", 2]]
const BINS := ["Wet, the green one", "Dry, the blue one", "Dangerous, the red box"]
const GAS := 900
const COOKS := 0.08                    # one cylinder is enough for about twelve dishes
var main: Node
var van: Errand = null                 # one at a time is enough for a street
var what := ""
var folk: Array = []                   # who works at a stop now: {p, st, home, t, ...}
var carry := 0                         # bags in your hands
var _slow := 4.0
var _note := 0.0
var _n := 0
var _done := {}                        # what already came today
var _spot: Fair.Spot
var _loader: Interior.Person = null
static func book() -> Dictionary:
	var B := House.book(); if not B.has("gas"): B["gas"] = 1.0; B["trash"] = 1; B["sorted"] = 0
	return B
func morning() -> void:
	var B := book(); _done = {}; B.trash = mini(int(B.trash) + 1, 7); if int(B.trash) == 5: GameState.toast.emit("It smells at home", "Five bags of rubbish. The vehicle comes between seven and eleven, listen for the tune.")
func arrive() -> void: _stop(); _done = {}
func _stop() -> void:
	for q in folk: if is_instance_valid(q.p): q.p.queue_free()
	folk.clear(); if is_instance_valid(van): van.queue_free()
	van = null; what = ""; _loader = null; _spot = null

# --- the round -------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	if carry > 0 and (main.player.vehicle != null or main.player._swim > 0.3): _lay_down()
	if is_instance_valid(van): van.visible = main.life.room == null; _sing(dt); _people(dt)
	_slow -= dt; if _slow > 0: return
	_slow = 5.0; _gas_comes(); if van != null and not is_instance_valid(van): _stop()
	if van != null or main.life.room != null or main.fly.on or main.player.vehicle != null and main.player.pace() > 9.0 or World.P.head.kind in ["ruins", "island"]: return
	var h: float = GameState.hour
	if h > 7.0 and h < 11.0 and int(_done.get("bin", 0)) < 2 and randf() < 0.25: start("bin")
	elif h > 10.0 and h < 18.0 and int(_done.get("gas", 0)) < 2 and randf() < 0.05: start("gas")
## Doors of the street around you, in the order in which one drives past them.
func doors(n: int) -> Array:
	var me: Vector3 = main.player.global_position; var L: Array = []
	for f in World.P.head.facilities + main.life.homes():
		var p := Life.front(f, 0.5); var d := p.distance_to(me); if d < 12 or d > 170 or L.any(func(q): return q.distance_to(p) < 14): continue
		var e := World.P.nearest(p, 7, 2); if e[0] < 0 or World.P.ebridge(e[0]) or World.P.along(e[0], e[1])[0].distance_to(p) > 17: continue
		L.append(p)
	L.sort_custom(func(a, b): return a.distance_to(me) < b.distance_to(me)); L = L.slice(0, n); var o: Array = []; if L.is_empty(): return o
	var c: Vector3 = L.pop_back(); o.append(c)
	while L.size() > 0: L.sort_custom(func(a, b): return a.distance_to(c) < b.distance_to(c)); c = L.pop_front(); o.append(c)
	return o
var _homes: Array = []
func start(k: String) -> bool:
	_stop(); _homes = doors(5 if k == "bin" else 3); if _homes.is_empty(): return false
	var P := World.P; var to: Array[Vector3] = []; for p in _homes: var e := P.nearest(p, 7, 2); to.append(P.along(e[0], e[1])[0])
	var me: Vector3 = main.player.global_position; var from := Vector3.INF
	for i in 24:
		var a := randf() * TAU; var q := World.clamp_pos(me + Vector3(cos(a), 0, sin(a)) * randf_range(95, 135)); var e := P.nearest(q, 7, 2); if e[0] < 0 or P.ebridge(e[0]): continue
		var c: Vector3 = P.along(e[0], e[1])[0]; if c.distance_to(me) > 80 and P.route(c, to[0]).size() > 1: from = c; break
	if from == Vector3.INF: return false
	van = Errand.make(main, "pickup", Color(0.10, 0.42, 0.20) if k == "bin" else Color(0.78, 0.12, 0.08), from, to); what = k; _done[k] = int(_done.get(k, 0)) + 1; van.stopped.connect(_at_stop); van.gone.connect(_stop); _load_up(k); return true
func _load_up(k: String) -> void:
	var b := MeshBuilder.new(); var z := -van.size.z * 0.27
	if k == "bin":
		for s in [-1, 1]: b.box("paint", Vector3(s * 0.36, 1.35, z), Vector3(0.66, 1.0, 1.7), Color(0.08, 0.46, 0.18) if s < 0 else Color(0.08, 0.26, 0.62), "fblr"); b.box("flat", Vector3(s * 0.36, 1.72, z), Vector3(0.58, 0.2, 1.6), Color(0.26, 0.20, 0.12) if s < 0 else Color(0.62, 0.62, 0.58), "t")
		for i in 9: b.box("flat", Vector3(-0.55 + 0.14 * i, 1.84, z + 0.6 * sin(i * 2.1)), Vector3(0.22, 0.16, 0.26), [Color(0.30, 0.42, 0.14), Color(0.70, 0.66, 0.58), Color(0.62, 0.20, 0.14), Color(0.20, 0.36, 0.60)][i % 4], "fblrt", true)
	else: for i in 8: _bottle(b, Vector3(-0.48 + 0.32 * (i % 4), 0.86, z - 0.45 + 0.42 * (i / 4)))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); van.add_child(m); _spot = Fair.Spot.new(); _spot.position = Vector3(0, 0.8, -van.size.z / 2 - 0.5); _spot.f = _talk; _spot.label = "Rubbish vehicle" if k == "bin" else "Gas vehicle"; van.add_child(_spot)
	var l := Label3D.new(); l.text = "CLEAN TOWN" if k == "bin" else "KITCHEN GAS"; l.font = Style.font(false, 800); l.font_size = 64; l.pixel_size = 0.0032; l.outline_size = 0; l.position = Vector3(van.size.x / 2 - 0.02, 1.25, z) if k == "bin" else Vector3(van.size.x / 2 + 0.01, 0.8, z); l.rotation.y = PI / 2; van.add_child(l); var l2 := l.duplicate(); l2.position.x *= -1; l2.rotation.y = -PI / 2; van.add_child(l2)
static func _bottle(b: MeshBuilder, o: Vector3, c := Color(0.72, 0.10, 0.07)) -> void:
	b.lathe("paint", o, [Vector2(0.11, 0), Vector2(0.15, 0.05), Vector2(0.15, 0.42), Vector2(0.10, 0.52), Vector2(0.035, 0.55), Vector2(0.03, 0.60), Vector2(0, 0.60)], 14, c); b.lathe("metal", o + Vector3.UP * 0.55, [Vector2(0.11, 0.0), Vector2(0.11, 0.09), Vector2(0.095, 0.09), Vector2(0.095, 0.0)], 12, Color(0.55, 0.12, 0.10))
func _sing(dt: float) -> void:
	if what != "bin" or van.leaving and van.life > 60: return
	_note -= dt; if _note > 0: return
	_note = 0.24; var i := _n % (TUNE.size() + 12); _n += 1; if i < TUNE.size(): Sfx.at("bell", van.global_position + Vector3.UP * 2, -13, pow(2.0, TUNE[i] / 12.0))
func _person(look: String, p: Vector3, tint := {}) -> Interior.Person:
	var q := Interior.Person.new(); var t := {"skin": Npc.SKINS[randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][randi() % Npc.LOOKS[look][k].size()]
	t.merge(tint, true); q.rig = CharacterRig.make(look, t); q.add_child(q.rig); q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; q.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(q); q.global_position = p; return q
func _hands(q: Node3D, k: String) -> Node3D:
	var b := MeshBuilder.new()
	if k == "gas": b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.20, 1.52, -0.30)); _bottle(b, Vector3.ZERO)
	else: for s in [-1, 1]: b.lathe("paint", Vector3(s * 0.30, 0.42, 0.06), [Vector2(0, 0), Vector2(0.10, 0), Vector2(0.14, 0.27), Vector2(0.12, 0.27), Vector2(0.10, 0.22), Vector2(0, 0.22)], 12, Color(0.10, 0.52, 0.20) if s < 0 else Color(0.10, 0.30, 0.70))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); q.add_child(m); return m
func _at_stop(i: int) -> void:
	if i >= _homes.size(): return
	var d: Vector3 = _homes[i]; d.y = World.ground(d) + 0.02; var back := van.rear()
	if what == "bin":
		if not is_instance_valid(_loader): _loader = _person("man_shirt", back + van.fwd().cross(Vector3.UP) * 0.8, {"top": Color(0.90, 0.46, 0.05), "bottom": Color(0.16, 0.22, 0.34), "plain": true}); _loader.player = main.player
		_loader.global_position = back + van.fwd().cross(Vector3.UP) * 0.8; _loader.show(); _loader.yaw = van.rotation.y
		var q := _person(["woman_sari", "man_veshti", "woman_kurta", "man_tee", "woman_elder"][(i + GameState.day) % 5], d); folk.append({"p": q, "has": _hands(q, "bin"), "home": d, "to": back - van.fwd().cross(Vector3.UP) * 0.5, "st": 0, "t": 0.0})
	else:
		var q := _person("man_shirt", back, {"top": Color(0.72, 0.14, 0.10), "bottom": Color(0.20, 0.20, 0.24), "plain": true}); folk.append({"p": q, "has": _hands(q, "gas"), "home": back, "to": d, "st": 0, "t": 0.0})
	van.hold = 9.0
## There and back again: to the vehicle and home with empty buckets, or to the door and back with the empty cylinder.
func _people(dt: float) -> void:
	for q in folk.duplicate():
		if not is_instance_valid(q.p): folk.erase(q); continue
		var p: Interior.Person = q.p; p.visible = van.visible; q.t += dt; var goal: Vector3 = q.to if q.st == 0 else q.home; var w := (goal - p.global_position) * Vector3(1, 0, 1)
		if q.st == 1:
			p.act = "wave" if what == "bin" else "talk"; q["rest"] = float(q.rest) - dt; if q.rest < 0: q.st = 2; p.act = ""
		elif w.length() > 0.25: p.go = p.position + w.limit_length(1.0); p.pace = 1.35; p.global_position.y = lerpf(p.global_position.y, World.ground(p.global_position) + 0.02, 1 - exp(-9 * dt)); van.hold = maxf(van.hold, 1.0) if van.hold > 0.0 else van.hold
		elif q.st == 0: q.st = 1; q["rest"] = 2.4; p.go = Vector3.INF; p.yaw = atan2(van.global_position.x - p.global_position.x, van.global_position.z - p.global_position.z); Sfx.at("click", p.global_position, -8, 0.6); _chat(p, q)
		else: p.queue_free(); folk.erase(q)
		if q.t > 60: p.queue_free(); folk.erase(q)
	if is_instance_valid(_loader): _loader.visible = van.visible and van.hold > 0
	if _spot: _spot.label = "" if van.speed > 0.6 else (("Hand over %d bag%s" % [carry, "" if carry == 1 else "s"] if carry > 0 else "Talk to the rubbish collector") if what == "bin" else "Talk to the gas man")

func _chat(p: Node3D, q: Dictionary) -> void: if what == "bin" and p.global_position.distance_to(main.player.global_position) < 12: Bubble.on(p, 2.0).put(["Wet here, dry there.", "Two buckets, as every day.", "Is there tea in the tank too?"][int(q.t) % 3], 3.0)
# --- your rubbish ------------------------------------------------------------------------------------------
func take_out() -> void:
	var B := book(); var n := mini(int(B.trash), 4); if n <= 0: GameState.toast.emit("The bin is empty", "Enjoy it. It never lasts."); return
	B.trash = int(B.trash) - n; carry = n; main.player.carrying = true; main.player.load_kg = 3.0 * n; GameState.toast.emit("%d bag%s in your hands" % [n, "" if n == 1 else "s"], "Bring them to the vehicle with the tune (7 to 11), or to the recycling yard.")
func _lay_down() -> void: book().trash = int(book().trash) + carry; carry = 0; main.player.carrying = false; GameState.toast.emit("Not with these bags", "You bring the rubbish back home first.")
func _given() -> int: var n := carry; carry = 0; main.player.carrying = false; Sfx.play("complete", -14); GameState.count("rubbish", n); return n
func _talk() -> void:
	van.hold = maxf(van.hold, 25.0); var L: Life = main.life
	if what == "gas": L.ask("Gas man", "Your house? %s" % ("Still %d %% in the cylinder." % roundi(float(book().gas) * 100)), [["A new cylinder · ₹%d" % GAS, order], ["Is it heavy?", func(): L.close(); GameState.toast.emit("Gas man", "Thirty kilos. My wife says I am finally in shape.")], ["Goodbye", L.close]]); return
	if carry <= 0: L.ask("Collector", ["Wet, dry, dangerous. Three words, and the whole hill of rubbish gets smaller.", "This morning somebody threw away a wedding photo. I kept it. Maybe they make up.", "The tune? I hear it in my sleep."][GameState.day % 3], [["Can I help for an hour? · ₹150", func(): sort_job(6, 150, "The collector")], ["Goodbye", L.close]]); return
	sort_job(3, 0, "Collector")
## What goes where? Every right answer counts; a round without a mistake is remembered.
var _quiz := {}
func sort_job(n: int, pay: int, who: String) -> void:
	if pay > 0 and int(book().get("sort_day", -1)) == GameState.day: main.life.close(); GameState.toast.emit(who, "Enough for today. Your nose needs a holiday."); return
	if pay > 0: book()["sort_day"] = GameState.day
	var A: Array = THINGS.duplicate(); A.shuffle(); _quiz = {"L": A.slice(0, n), "i": 0, "ok": 0, "pay": pay, "who": who}; _ask()
func _ask() -> void: main.life.ask(_quiz.who, "%s: where does it go?   %d of %d" % [_quiz.L[_quiz.i][0], _quiz.i + 1, _quiz.L.size()], range(3).map(func(k): return [BINS[k], answer.bind(k)]))
func answer(k: int) -> void:
	var good: bool = _quiz.L[_quiz.i][1] == k; _quiz.ok += int(good); Sfx.play("coin" if good else "fail", -12); if not good: GameState.toast.emit("No: " + BINS[_quiz.L[_quiz.i][1]], _quiz.L[_quiz.i][0])
	_quiz.i += 1; if _quiz.i < _quiz.L.size(): _ask(); return
	main.life.close(); var all: bool = _quiz.ok == _quiz.L.size(); var B := book(); B.sorted = int(B.sorted) + int(_quiz.ok); var had := _given() if carry > 0 else 0
	if _quiz.pay > 0: var p := int(_quiz.pay * _quiz.ok / float(_quiz.L.size())); GameState.coins += p; main.life.skip(1.0); GameState.toast.emit("₹%d from the collector" % p, "%d of %d right." % [_quiz.ok, _quiz.L.size()])
	elif all: Deeds.add(1); GameState.toast.emit("Sorted without a mistake", "\"If everybody was like you, I would be home by ten.\"" if had else "")
	else: GameState.toast.emit("The bags are gone", "%d of %d were in the right bag. The collector sighs and sorts again." % [_quiz.ok, _quiz.L.size()])
	if is_instance_valid(van): van.hold = minf(van.hold, 4.0)

# --- the yard ----------------------------------------------------------------------------------------------
func make_yard(s: Fair.Site) -> void:
	var F: Fair = main.fair; var b := MeshBuilder.new(); F._shed(b, -3.2, F._y(s, -3.2, -3.0), -3.0, 4.6, 3.2, 2.6, Color(0.44, 0.47, 0.50)); var r := RandomNumberGenerator.new(); r.seed = 5
	for k in 4:      # paper, bottles, metal, compost, each in its own pen
		var x := 1.0 + (k % 2) * 3.0; var z := -4.0 + (k / 2) * 3.6; var y := F._y(s, x, z); for q in [[Vector3(x, y + 0.4, z - 1.3), Vector3(2.6, 0.8, 0.08)], [Vector3(x - 1.3, y + 0.4, z), Vector3(0.08, 0.8, 2.6)], [Vector3(x + 1.3, y + 0.4, z), Vector3(0.08, 0.8, 2.6)]]: b.box("wood", q[0], q[1], Color(0.42, 0.32, 0.20), "fblrt")
		for i in 46:
			var a := r.randf() * TAU; var d := sqrt(r.randf()) * 1.05; var h := (1.05 - d) * 0.75 * r.randf(); b.xf = Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.6, 0.6)), Vector3(x + cos(a) * d, y + 0.06 + h, z + sin(a) * d))
			match k:
				0: b.box("flat", Vector3.ZERO, Vector3(0.42, 0.10, 0.32), Color(0.74, 0.66, 0.52).lerp(Color(0.86, 0.85, 0.80), r.randf()), "fblrt")
				1: b.lathe("paint", Vector3.ZERO, [Vector2(0.05, 0), Vector2(0.05, 0.16), Vector2(0.018, 0.22), Vector2(0.018, 0.25), Vector2(0, 0.25)], 7, [Color(0.30, 0.55, 0.42), Color(0.72, 0.80, 0.84), Color(0.55, 0.30, 0.12)][i % 3])
				2: b.lathe("metal", Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.10, 0.18), Vector2(0, 0.18)], 9, Color(0.55, 0.52, 0.48).lerp(Color(0.46, 0.26, 0.16), r.randf()))
				3: b.box("flat", Vector3.ZERO, Vector3(0.40, 0.14, 0.40), Color(0.20, 0.14, 0.09).lerp(Color(0.26, 0.32, 0.14), r.randf() * 0.6), "fblrt")
		b.xf = Transform3D()
	b.box("metal", Vector3(-3.0, F._y(s, -3.0, 0.4) + 0.08, 0.4), Vector3(1.0, 0.12, 0.8), Color(0.42, 0.45, 0.48), "fblrt"); b.box("metal", Vector3(-3.0, F._y(s, -3.0, 0.4) + 0.7, 0.05), Vector3(0.08, 1.2, 0.08), Color(0.42, 0.45, 0.48), "fblrt"); b.lathe("paint", Vector3(-3.0, F._y(s, -3.0, 0.4) + 1.2, 0.05), [Vector2(0, 0), Vector2(0.20, 0.03), Vector2(0.20, 0.32), Vector2(0, 0.35)], 14, Color(0.86, 0.84, 0.78))
	F._mesh(s, b); F._sign(s, "Recycling yard", s.r * 0.6, s.r * 0.65, -0.4, 2.8); var g := F._man(s, -3.2, -1.4, 0, "man_shirt", "akimbo", 0, {"top": Color(0.90, 0.46, 0.05), "plain": true}); F._man(s, 2.4, -1.4, PI, "woman_sari", "sweep"); F._voice(s, g, "Paper, bottles, iron! I buy all.|Nothing is rubbish. It is only in the wrong place.|Mind the glass!")
	F._spot(s, -3.0, 1.2, "Recycling yard: scale and work", yard)
func yard() -> void:
	var L: Life = main.life; var n := carry; var o := []
	if n > 0: o.append(["Put %d bag%s on the scale" % [n, "" if n == 1 else "s"], func(): var got := 25 * _given(); GameState.coins += got; L.close(); GameState.toast.emit("₹%d for paper and bottles" % got, "The wet part becomes earth for the gardens.")])
	o += [["Sort for an hour · up to ₹200", func(): sort_job(8, 200, "Yard keeper")], ["Buy compost for your pots · ₹20", func(): L.close(); if L.pay(20, "Compost"): _compost()], ["Goodbye", L.close]]
	L.ask("Yard keeper", "Everything here was in somebody's bin yesterday.", o)
func _compost() -> void:
	var n := 0
	for p in House.book().pots.values(): for q in p: if q.k != "": q.g = minf(1.0, float(q.g) + 0.25); n += 1
	GameState.toast.emit("A sack of good earth", "%d of your plants grow faster now." % n if n else "Plant something at home first, it keeps.")

# --- your gas ----------------------------------------------------------------------------------------------
## Called before every dish. false: the flame goes out.
func flame() -> bool:
	var B := book(); if float(B.gas) >= COOKS * 0.5: return true
	var L: Life = main.life; Sfx.play("fail", -12); if B.has("gas_at"): GameState.toast.emit("The flame is out", "The new cylinder is on its way."); return false
	L.ask("The flame goes out", "The gas cylinder is empty. Of course now, with the onions already cut.", [["Order a new one · ₹%d" % GAS, order], ["Eat something cold", L.close]]); return false
func cooked() -> void: var B := book(); var was: float = B.gas; B.gas = maxf(0.0, was - COOKS); if was > 0.2 and B.gas <= 0.2: GameState.toast.emit("The gas is nearly empty", "Two more dishes, perhaps. The house book by the door orders a new one.")
func order() -> void:
	var L: Life = main.life; L.close(); var B := book(); if B.has("gas_at"): GameState.toast.emit("Already ordered", "It comes today or tomorrow, between eight and eight."); return
	if not L.pay(GAS, "Gas cylinder"): return
	var t := House.clock() + 1.0; var h := fmod(t, 24.0); if h > 20.0: t += 32.0 - h
	elif h < 8.0: t += 8.0 - h
	B["gas_at"] = t; Phone.msg("Kitchen Gas", "Your order is booked. We ring the bell. Please have the empty cylinder ready."); GameState.toast.emit("Ordered", "The gas vehicle comes %s." % ("in about an hour" if t - House.clock() < 1.5 else "tomorrow morning"))
func _gas_comes() -> void:
	var B := book(); if not B.has("gas_at") or House.clock() < float(B.gas_at): return
	var H: House = main.house
	if H.mine() and H.bell.is_empty(): H.ring("Gas delivery", "man_shirt", "gas"); B.gas_at = House.clock() + 1.5; return
	if not H.home(): B.erase("gas_at"); B.gas = 1.0; Phone.msg("Lakshmi, next door", "The gas man was here. I let him in with the spare key, the cylinder is connected." if B.get("spare", false) else "The gas man was here and you were out. I took the cylinder, my nephew has connected it.")
## At the open door: the careful look at the seal is worth it one time in four.
func handover(say: Callable, done: Callable) -> void:
	var bad := absi(hash("gas%d" % GameState.day)) % 4 == 0
	var look := func(): _checked(say, done, bad)
	say.call("Gas delivery", "Kitchen gas! Thirty kilos and three floors, at least it feels like three.", [["Let me see the seal and the ring first", look], ["Just connect it", func(): fitted(not bad); done.call()]])
func _checked(say: Callable, done: Callable, bad: bool) -> void:
	if bad: say.call("Gas delivery", "Hm. You are right, this one hisses. I bring the other one. Good eyes!", [["Better so", func(): fitted(true); done.call()]])
	else: say.call("Gas delivery", "Seal good, ring good, weight good. Sign here.", [["Thank you, and some water for you", func(): fitted(true); done.call()]])
func fitted(fine: bool) -> void:
	var B := book(); B.erase("gas_at"); B.gas = 1.0 if fine else 0.55; Sfx.play("complete", -12); GameState.count("gas")
	GameState.toast.emit("The new cylinder is connected" if fine else "It smelled of gas for a moment", "Blue flame, good for about twelve dishes." if fine else "You closed the valve, opened the windows and changed the ring. Half of it is gone. Next time look first.")
