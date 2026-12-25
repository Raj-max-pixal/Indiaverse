class_name Buddy extends Node3D
## Your girlfriend or boyfriend beside you: walks where you walked, rides behind you or on the next seat, fights off who hits you,
## keeps a lookout and carries a second bag on a big job. A person with an own will: some things are done together, some never.
## Dates at real places belong here too: cafe, beach, park, film, dinner and a long ride.
const PLACES := {"coffee": ["coffee", "bakery", "tea"], "film": ["cinema", "mall"], "dinner": ["food", "hotel"]}
const PILLION := {"scooter": Vector3(0, 0.02, -0.80), "bike": Vector3(0, 0.12, -0.78), "auto": Vector3(0.18, -0.12, -0.92)}
const RIDE := 1400.0                  # metres of a long ride
const CHAT := ["Is that a mango tree? In the middle of town?", "My mother asks what you eat. I said: standing up.", "You walk fast when you think.", "Look at that dog. He owns this street.", "If we win the lottery, we buy that corner house.", "Drink some water, you."]
var main: Node
var along := false
var body: Node3D                      # stands on the ground; the figure sits in it, or in a vehicle
var rig: CharacterRig
var riding: Vehicle = null
var out := {}                         # a date on its way: {k, to, f, step, t, m}
var hits := 0
var _crumbs: Array[Vector3] = []
var _hit := 0.0
var _t := 0.0
var _chat := 30.0
var _warned := 0.0
var _dead := 0
var _asked := false
var _helping := false
var _bub: Bubble
var _yaw := 0.0
var _last := Vector3.INF
func name_() -> String: return str(Kin.mate().get("n", ""))
func arrive() -> void:
	out = {}; riding = null; var again := along; along = false; _free(); if again and Kin.mate().size() > 0: _late = true
var _late := false                    # came to this town with you, but the streets are not ready yet
func _free() -> void:
	if is_instance_valid(rig): rig.queue_free()
	if is_instance_valid(body): body.queue_free()
	rig = null; body = null; _bub = null; riding = null; _crumbs.clear()
func toggle() -> void:
	main.board.close(); if along: Kin.mate().erase("cross"); leave("See you. Eat something."); return
	if Kin.love(name_()) < 0.30: Phone.msg(name_(), "Let us have a coffee first. I hardly know how you laugh."); GameState.toast.emit(name_(), "\"A coffee first, all right?\""); return
	if int(Kin.mate().get("cross", -1)) == GameState.day: GameState.toast.emit(name_(), "\"Not today. I need a quiet evening.\""); return
	come()
func come() -> bool:
	if along or Kin.mate().is_empty(): return along
	if main.life.room: GameState.toast.emit(name_(), "\"I wait at the door outside.\"")
	along = true; _dead = int(GameState.tally.get("kill", 0)); _asked = false; _helping = false; _make(_beside()); say(["Ready! Where to?", "Shoes on. Show me your town."][GameState.day % 2]); GameState.count("along"); return true
func _beside() -> Vector3:
	var P: Player = main.player; var c: Vector3 = main.life.out_at if main.life.room else P.global_position; var q := Pairs.room_at(c - Vector3(sin(P.heading), 0, cos(P.heading)) * 1.8); return q if q != Vector3.INF and q.distance_to(c) < 9.0 else c
func _make(p: Vector3) -> void:
	_free(); body = Node3D.new(); add_child(body); body.global_position = Vector3(p.x, World.ground(p), p.z); var look: String = Kin.mate().look; if not Npc.LOOKS.has(look): look = "man_shirt"
	var h := absi(hash(name_())); var tint := {"skin": Npc.SKINS[h % 4]}; for k in Npc.LOOKS[look]: tint[k] = Npc.LOOKS[look][k][h % Npc.LOOKS[look][k].size()]
	rig = CharacterRig.make(look, tint); body.add_child(rig); _bub = Bubble.on(body, 2.0); var s := Fair.Spot.new(); s.label = "Talk to " + name_(); s.f = _talk; s.position = Vector3(0, 0, 0.5); body.add_child(s); body.set_meta("spot", s)
func say(w: String) -> void:
	if _bub and is_instance_valid(_bub) and riding == null: _bub.put(w, 3.6)
	else: main.hud.toast(name_(), w)
	if is_instance_valid(rig): Voice.say(w, absi(hash(name_())) % 400, str(Kin.mate().get("look", "")).begins_with("woman"), 0.7)
func leave(why: String) -> void:
	if why != "" and along: GameState.toast.emit(name_(), "\"%s\"" % why)
	along = false; out = {}; _helping = false; _free()
func _talk() -> void:
	var o := [["Where shall we go?", places]]; if out.size() > 0: o = [["Not today after all", func(): _stop(); say("Another day, then.")]]
	o.append(["Tell me something", func(): main.life.close(); say(CHAT[randi() % CHAT.size()]); if _day("told"): Kin.warm(name_(), 0.01)]); o.append(["Go home now, it is late", func(): main.life.close(); leave("Good night. Drive slowly.")]); o.append(["Come, let us walk", main.life.close])
	main.life.ask(name_(), ["I am here. What is the plan?", "Two hands, one bag of peanuts. I am ready."][randi() % 2], o)
static func _day(k: String) -> bool:      # true once a day
	var b: Dictionary = Kin.book().get_or_add("days", {}); if int(b.get(k, -1)) == GameState.day: return false
	b[k] = GameState.day; return true

# --- dates at real places --------------------------------------------------------------------
func where(k: String) -> Dictionary:
	var me: Vector3 = main.life.out_at if main.life.room else main.player.global_position; var best := {}; var bd := INF
	if k == "ride": return {"n": "Any road", "to": me, "d": 0.0}
	if k in ["beach", "park"]:
		for q in main.pairs.spots: if q[1] == k: var d := Vector2(q[0].x - me.x, q[0].z - me.z).length(); if d < bd: bd = d; best = {"n": "", "to": q[0], "d": d}
		if best.is_empty() and k == "park": var s: Fair.Site = main.fair.site("camp"); if s: best = {"n": "The camp under the trees", "to": s.to_global(Vector3(0, 0, s.r * 0.6)), "d": s.global_position.distance_to(me)}
		if best.is_empty(): return {}
		var c := Pairs.room_at(best.to, k); if c == Vector3.INF: c = World.P.roadside(best.to, 1.0, 1.0)
		best.to = c; if best.n == "": best.n = World.place_name(c)
		return best
	for t in PLACES[k]:
		for f in main.life.facilities(t): var d := Vector2(f.p[0] - me.x, f.p[2] - me.z).length(); if d < bd: bd = d; best = {"n": Life.title(f), "to": Life.front(f, 1.8), "d": d}
		if best.size() > 0: return best
	return {}
func places() -> void:
	var rows := []; for k in Kin.DATES:
		var d: Array = Kin.DATES[k]; var w := where(k); var q := {"n": d[0], "p": "₹%d" % d[1] if d[1] > 0 else "free", "d": ("%s, %d metres" % [w.n, int(w.d)] if k != "ride" else "%s sits behind you, one and a half kilometres" % name_()) if w.size() > 0 else "Not in this town", "f": outing.bind(k)}
		Kin._add(rows, q, "Not in this town" if w.is_empty() else ("Tomorrow again" if int(Kin.mate().get("last", -1)) == GameState.day else ""))
	rows.append({"n": "Back", "f": main.kin.together}); main.board.open("Going out with " + name_(), "The real thing: you go there, and it takes as long as it takes.", rows)
func outing(k: String) -> void:
	main.board.close(); var w := where(k); if w.is_empty(): return
	if not along and not come(): return
	out = {"k": k, "to": w.to, "n": w.n, "step": 0, "t": 0.0, "m": 0.0}; _last = Vector3.INF
	if k == "ride": main.missions.objective.emit("Take any vehicle and ride with %s" % name_(), "A long ride")
	else: main.missions.marker = w.to; main.way = World.P.route(main.life.out_at if main.life.room else main.player.global_position, w.to); main.missions.objective.emit("Go to %s together" % w.n, Kin.DATES[k][0])
func _stop() -> void: out = {}; main.missions.marker = Vector3.INF; main.way = PackedVector3Array(); main.missions.begin()
func _dating(dt: float) -> void:
	var P: Player = main.player; var k: String = out.k; if int(out.step) == 0:
		if k == "ride":
			if riding == null or P.vehicle != riding: _last = Vector3.INF; return
			var p := P.global_position; if _last != Vector3.INF: var d := p.distance_to(_last); out.m = float(out.m) + (d if d < 8.0 else 0.0)
			_last = p; main.hud.say_prompt("A long ride   %d of %d metres" % [int(out.m), int(RIDE)]) if int(out.m) % 100 < 12 else null
			if out.m > RIDE and absf(P.vehicle.speed) > 1.0: main.hud.say_prompt("Stop somewhere nice")
			elif out.m > RIDE: _begin_()
		elif P.vehicle == null and P.global_position.distance_to(out.to) < 7.0 and is_instance_valid(body) and body.global_position.distance_to(P.global_position) < 9.0: _begin_()
		return
	out.t = float(out.t) + dt; if is_instance_valid(rig): rig.act = ["talk", "laugh", "", "talk"][int(out.t / 1.6) % 4]
	if out.t > 6.0: var kk: String = out.k; _stop(); rig.act = ""; Kin.mate().last = GameState.day; main.life.skip(1.5); GameState.count("outing"); main.kin.question(kk, 1.35)
func _begin_() -> void:
	var d: Array = Kin.DATES[out.k]; if d[1] > 0 and not main.life.pay(d[1], d[0]): _stop(); say("Next time I bring my purse."); return
	out.step = 1; out.t = 0.0; say({"coffee": "Two filter coffees, strong! And one cake with two forks.", "film": "It starts in five minutes. Hold my popcorn.", "beach": "Take off your shoes. Feel that?", "park": "This bench. It has the best shade in town.", "dinner": "I am so hungry that I read the menu twice.", "ride": "Stop here. Look at that view."}[out.k])

# --- walking, riding ---------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	if _late: _late = false; if Kin.mate().size() > 0: along = true; _make(_beside())
	if not along: return
	if Kin.mate().is_empty() or not is_instance_valid(rig) or not is_instance_valid(body): var was := Kin.mate().size() > 0; _free(); if was: _make(_beside())
	if Kin.mate().is_empty(): along = false; return
	var P: Player = main.player; body.visible = not main.life.room and not P.air; if not body.visible: return
	if riding and (not is_instance_valid(riding) or P.vehicle != riding): _get_off()
	if riding: body.global_position = riding.global_position; rig.sit = 1.0; rig.speed = 0.0; rig.animate(dt)
	else: _walk(dt)
	if out.size() > 0: _dating(dt)
	_t -= dt; if _t <= 0.0: _t = 0.5; _mind()
func _get_on(v: Vehicle) -> void:
	riding = v; body.get_meta("spot").position = Vector3(0, -50, 0); rig.reparent(v, false); rig.act = ""; rig.speed = 0.0; var s = Vehicle.SPECS[v.kind].seat; rig.visible = s != null; rig.scale = Vector3.ONE; rig.rotation = Vector3.ZERO
	if s == null: rig.position = Vector3.ZERO
	elif PILLION.has(v.kind): rig.position = PILLION[v.kind]
	elif v.size.x < 1.0: rig.position = s + Vector3(0, 0.06, -0.42)
	else: var x := Vehicle.seat_xf(v.kind); x.origin.x = -x.origin.x; rig.transform = x
	Sfx.at("click", v.global_position, -8, 0.6)
func _get_off() -> void:
	var at: Vector3 = main.player.global_position; if is_instance_valid(riding): at = riding.to_global(Vector3(-(riding.size.x / 2 + 0.7), 0, -0.3))
	riding = null; if not is_instance_valid(rig): return
	rig.reparent(body, false); rig.transform = Transform3D(); rig.visible = true; rig.sit = 0.0; at.y = World.surface(at + Vector3.UP * 0.5, 1.0, 4.0); if at.y == INF: at.y = World.ground(at)
	body.global_position = at; body.get_meta("spot").position = Vector3(0, 0, 0.5); _crumbs.clear()
func _walk(dt: float) -> void:
	var P: Player = main.player; var me := P.global_position; var d := body.global_position.distance_to(me); var v := P.vehicle
	if v and not v is Boat and not v is Aeroplane and not v is Horse and not v.kind in ["digger", "cycle"]: if d < 6.0 + v.size.z / 2: _get_on(v); return
	if d > 55.0 and (v == null or absf(v.speed) < 1.0):      # took an auto and is there again
		var q := _beside(); body.global_position = Vector3(q.x, World.ground(q), q.z); _crumbs.clear(); if v == null: say("I took an auto. You owe me forty rupees.")
		return
	var foe := _foe(); if _crumbs.is_empty() or _crumbs[-1].distance_to(me) > 0.8: if v == null: _crumbs.append(me); if _crumbs.size() > 160: _crumbs.pop_front()
	var goal := body.global_position; var go := 0.0; _hit -= dt
	if foe:
		goal = foe.global_position; if goal.distance_to(body.global_position) > 1.1: go = 5.0
		elif _hit <= 0.0: _hit = 1.0; rig.punch(); Sfx.at("swing", body.global_position, -8); foe.on_punched(self, 0.75); hits += 1
	elif d > 2.0 and _crumbs.size() > 1:
		while _crumbs.size() > 1 and _crumbs[0].distance_to(body.global_position) < 0.5: _crumbs.remove_at(0)
		for i in range(_crumbs.size() - 1, 0, -1): if _crumbs[i].distance_to(body.global_position) < 1.2: _crumbs = _crumbs.slice(i); break      # a shorter way on the same trail
		goal = _crumbs[0]; go = 1.4 if d < 3.0 else (3.4 if d < 7.0 else 6.4)
	var w := (goal - body.global_position) * Vector3(1, 0, 1); if go > 0.0 and w.length() > 0.05: body.global_position += w.limit_length(go * dt); _yaw = atan2(w.x, w.z)
	elif foe: _yaw = atan2(w.x, w.z)
	else: var f := (me - body.global_position); _yaw = atan2(f.x, f.z) if d < 4.0 else _yaw
	var y := World.surface(body.global_position, 0.9, 3.0); if y == INF: y = World.ground(body.global_position)
	body.global_position.y = move_toward(body.global_position.y, y, dt * 5.0) if absf(y - body.global_position.y) < 2.0 else y
	rig.rotation.y = lerp_angle(rig.rotation.y, _yaw, 1 - exp(-9 * dt)); rig.speed = move_toward(rig.speed, go if w.length() > 0.05 else 0.0, dt * 14); if int(out.get("step", 0)) == 0: rig.act = ""
	rig.animate(dt)

# --- a person with an own will ------------------------------------------------------------------
## Who is hitting you right now. Never an officer.
func _foe() -> Npc:
	var F: Force = main.force; if main.player.vehicle: return null
	if is_instance_valid(F.attacker) and F.attacker.state == "fight" and not F.attacker.dead and F.attacker.brain.job != "police" and F.attacker.global_position.distance_to(main.player.global_position) < 12.0: return F.attacker
	for n in main.heist.job.get("foes", []): if _helping and is_instance_valid(n) and n.state == "fight" and not n.dead and n.global_position.distance_to(main.player.global_position) < 8.0: return n
	return null
func on_punched(_by: Node3D, _p := 1.0, _d := false) -> void: rig.flinch(); if _day("bruise"): say("Ow! Now I am angry.")
func working() -> bool: return main.heist.job.size() > 0 or main.heist.plan.size() > 0
## A second pair of hands on the big job.
func hands() -> float: return 1.25 if along and _helping else 1.0
func _mind() -> void:
	var k := int(GameState.tally.get("kill", 0)); if k > _dead: Kin.warm(name_(), -0.25); Kin.mate()["cross"] = GameState.day; leave("What did you do? I do not know you. Do not call me today."); return
	if working() and not _asked:
		_asked = true; if Kin.love(name_()) >= 0.6: _helping = true; say("I do not like it. But I am not letting you go alone.")
		else: leave("That is your business, not mine. Call me when you are done."); return
	elif not working(): _asked = false; _helping = false
	_warned -= 0.5; if _helping and _warned <= 0.0:
		var c: Vector3 = main.player.global_position; var near: bool = main.traffic.people.any(func(o): return o.brain.job == "police" and not o.dead and o.global_position.distance_to(c) < 60.0) or main.force.units.any(func(u): return Force.is_police(u.kind) and not u.leaving and u.global_position.distance_to(c) < 140.0)
		if near: _warned = 25.0; main.traffic.stats["warned"] = int(main.traffic.stats.get("warned", 0)) + 1; say("Khaki is coming! Look natural. No, more natural.")
	_chat -= 0.5; if _chat <= 0.0 and out.is_empty() and not working() and _foe() == null: _chat = randf_range(45, 90); say(CHAT[randi() % CHAT.size()])
