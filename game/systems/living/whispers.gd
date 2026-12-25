class_name Whispers extends Node3D
## What people tell each other: true news at the tea stall, stories of the old ones that lead to hidden places, tokens and forms in the offices, letters to friends,
## and the street cricket cup between four areas. Nothing here is guessed: whatever is said at the tea stall is so in the game.
const PLACES := {
	"well": ["The forgotten well", "Behind the last houses there is a well nobody uses. My grandmother threw a coin in it for every child she wanted. She had nine.", "Coins lie between the stones, green with age.", 260],
	"stone": ["The hero stone", "There is a stone with a man and a bull on it. He stood before the herd, alone, and the thieves went home. Nobody knows his name, but somebody brings flowers.", "The man on the stone looks at you, calm, after five hundred years.", 0],
	"cycle": ["The bicycle in the tree", "The postman leaned his cycle on a small tree and went to war. The tree did not wait. Today it holds the cycle higher than your head.", "The bell still rings when you touch it.", 0],
	"box": ["Under three white stones", "My friend buried a tin box before he left for the ships. Three white stones, he said. I am too old to dig.", "A tin box, and in it old notes, and a letter that was never sent.", 520],
	"wall": ["The painted wall", "One night, seventy years ago, somebody painted a whole sea on a wall far from the sea. No name. We only know it was done in one night.", "Blue, blue, blue, and one small red boat.", 0]}
const AREAS := ["Market Street XI", "Temple Tank Boys and Girls", "Railway Colony", "Your street"]
const RATION := 7
var main: Node
var nodes := {}
var _slow := 2.0
static func book() -> Dictionary: return GameState.more.get_or_add("whispers", {"heard": {}, "found": {}, "mail": [], "cup": {}})
static func _here(k: String) -> Array: return book()[k].get_or_add(World.P.id, [])
static func heard(k: String) -> bool: return k in _here("heard")
static func found(k: String) -> bool: return k in _here("found")

# --- hidden places ----------------------------------------------------------------------------------------------
var _for := ""
func arrive() -> void:
	if World.P and _for == World.P.id and nodes.size() > 0:
		for k in nodes: nodes[k].get_meta("spot").label = _label(k)
		return
	_for = World.P.id if World.P else ""
	for n in nodes.values(): if is_instance_valid(n): n.queue_free()
	nodes = {}; if World.P == null or World.P.head.kind in ["ruins", "island"]: return
	var F: Fair = main.fair; var was: int = F._r.seed; F._r.seed = hash(World.P.id + "hidden")
	for k in PLACES:
		var p: Vector3 = F.free_land(3.0, 90, 900, 0.22); if p == Vector3.INF: continue
		F.taken.append([p, 3.5]); _raise(k, p)
	F._r.seed = was
func _raise(k: String, p: Vector3) -> void:
	var n := Node3D.new(); add_child(n); n.global_position = p; n.rotation.y = float(hash(k) % 628) * 0.01; nodes[k] = n; var b := MeshBuilder.new(); var stone := Color(0.52, 0.49, 0.43); var S := []; var gy := func(x: float, z: float) -> float: var q := n.to_global(Vector3(x, 0, z)); return World.P.height(q.x, q.z) - p.y
	match k:
		"well":
			b.lathe("flat", Vector3(0, -0.2, 0), [Vector2(1.25, 0), Vector2(1.2, 0.9), Vector2(0.95, 0.95), Vector2(0.92, 0.3)], 20, stone); b.lathe("flat", Vector3(0, 0.12, 0), [Vector2(0.92, 0), Vector2(0, 0.01)], 20, Color(0.05, 0.08, 0.08)); S.append([Vector3(0, 0.4, 0), Vector3(2.2, 1.1, 2.2)])
			for s in [-1, 1]: b.box("wood", Vector3(s * 1.25, 1.1, 0), Vector3(0.14, 2.4, 0.14), Color(0.34, 0.27, 0.20), "fblrt")
			b.box("wood", Vector3(0, 2.2, 0), Vector3(2.8, 0.12, 0.12), Color(0.34, 0.27, 0.20), "fblrtd"); for i in 9: b.box("flat", Vector3(cos(i * 0.9) * 1.6, 0.05, sin(i * 0.9) * 1.6), Vector3(0.3, 0.2, 0.24), stone.darkened(0.08 * (i % 3)), "fblrt")
		"stone":
			b.box("flat", Vector3(0, 0.85, 0), Vector3(1.1, 1.7, 0.24), stone, "fblrt"); b.lathe("flat", Vector3(0, 1.7, 0), [Vector2(0.12, 0), Vector2(0.10, 0.12), Vector2(0, 0.2)], 8, stone); var hi := stone.lightened(0.18); S.append([Vector3(0, 0.85, 0), Vector3(1.1, 1.7, 0.24)])
			b.box("flat", Vector3(-0.2, 1.0, 0.13), Vector3(0.16, 0.5, 0.05), hi, "fblrt"); b.lathe("flat", Vector3(-0.2, 1.27, 0.13), [Vector2(0, 0), Vector2(0.08, 0.05), Vector2(0.08, 0.13), Vector2(0, 0.18)], 9, hi); for s in [-1, 1]: b.box("flat", Vector3(-0.2 + s * 0.05, 0.62, 0.13), Vector3(0.06, 0.32, 0.05), hi, "fblrt")
			b.box("flat", Vector3(-0.02, 1.12, 0.14), Vector3(0.36, 0.05, 0.04), hi, "fblrt"); b.box("flat", Vector3(0.24, 0.72, 0.13), Vector3(0.40, 0.24, 0.05), hi, "fblrt"); for x in [0.09, 0.39]: b.box("flat", Vector3(x, 0.52, 0.13), Vector3(0.05, 0.2, 0.04), hi, "fblrt")
			for i in 8: b.lathe("cloth", Vector3(-0.35 + i * 0.1, 0.02, 0.38 + 0.05 * (i % 2)), [Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0, 0.07)], 7, Color(0.96, 0.55, 0.06) if i % 2 else Color(0.90, 0.20, 0.30))
		"cycle":
			b.lathe("wood", Vector3(0, -0.2, 0), [Vector2(0.42, 0), Vector2(0.27, 0.7), Vector2(0.24, 2.6), Vector2(0.18, 3.6)], 11, Color(0.34, 0.26, 0.18)); S.append([Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6)]); var g := Color(0.16, 0.34, 0.12)
			for i in 7: b.lathe("cloth", Vector3(cos(i * 0.9) * 0.9, 3.0 + 0.35 * (i % 3), sin(i * 0.9) * 0.9), [Vector2(0, 0), Vector2(0.95, 0.35), Vector2(0.85, 0.95), Vector2(0, 1.35)], 9, g.lightened(0.06 * (i % 3)))
			var m := Vehicle.model("cycle", Color(0.42, 0.24, 0.16), false); m.position = Vector3(0.1, 1.75, 0); m.rotation = Vector3(0.18, 0.4, 0.3); n.add_child(m)
		"box": for i in 3: var a := i * TAU / 3; b.lathe("flat", Vector3(cos(a) * 0.7, gy.call(cos(a) * 0.7, sin(a) * 0.7) - 0.05, sin(a) * 0.7), [Vector2(0.26, 0), Vector2(0.24, 0.18), Vector2(0, 0.30)], 8, Color(0.88, 0.87, 0.82))
		"wall":
			b.box("flat", Vector3(0, 1.1, -0.14), Vector3(5.0, 2.4, 0.26), Color(0.72, 0.66, 0.56), "fblrt"); S.append([Vector3(0, 1.1, -0.14), Vector3(5.0, 2.4, 0.26)]); for j in 7: for i in 14: var y := 0.18 + j * 0.27; b.quad("flat", Vector3(-2.4 + i * 0.343, y + 0.05 * sin(i * 0.9 + j), 0.0), Vector3(-2.4 + (i + 1) * 0.343, y + 0.05 * sin((i + 1) * 0.9 + j), 0.0), Vector3(-2.4 + (i + 1) * 0.343, y + 0.27 + 0.05 * sin((i + 1) * 0.9 + j + 1), 0.0), Vector3(-2.4 + i * 0.343, y + 0.27 + 0.05 * sin(i * 0.9 + j + 1), 0.0), Color(0.05, 0.22, 0.45).lerp(Color(0.62, 0.84, 0.90), j / 6.0 if j < 5 else 0.95 - 0.1 * (i % 2)))
			b.quad("flat", Vector3(0.8, 1.16, 0.012), Vector3(1.3, 1.16, 0.012), Vector3(1.45, 1.32, 0.012), Vector3(0.65, 1.32, 0.012), Color(0.80, 0.10, 0.08)); b.quad("flat", Vector3(1.0, 1.34, 0.012), Vector3(1.04, 1.34, 0.012), Vector3(1.04, 1.78, 0.012), Vector3(1.0, 1.78, 0.012), Color(0.30, 0.18, 0.10)); b.quad("flat", Vector3(1.05, 1.38, 0.012), Vector3(1.36, 1.38, 0.012), Vector3(1.06, 1.74, 0.012), Vector3(1.05, 1.74, 0.012), Color(0.96, 0.94, 0.86))
	var mi := MeshInstance3D.new(); mi.mesh = b.commit(); mi.visibility_range_end = 150; n.add_child(mi)
	if S.size() > 0:
		var s := StaticBody3D.new(); s.collision_layer = 16; s.collision_mask = 0; n.add_child(s)
		for q in S: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; c.shape = x; c.position = q[0]; s.add_child(c)
	var sp := Fair.Spot.new(); sp.position = Vector3(0, 0, 1.6 if k in ["well", "cycle"] else (0.9 if k != "box" else 0.0)); sp.position.y = gy.call(sp.position.x, sp.position.z); sp.label = _label(k); sp.f = visit.bind(k); n.add_child(sp); n.set_meta("spot", sp)
static func _label(k: String) -> String: return "" if k == "box" and (found(k) or not heard(k)) else ({"box": "Dig between the white stones", "cycle": "Ring the bell"}.get(k, "Look closer") if not found(k) else PLACES[k][0])
func visit(k: String) -> void:
	var L: Life = main.life; if k == "box" and not found(k): L._do("kneel", 5.0, func(): _find(k)); return
	if k == "cycle": Sfx.play("bell", -6, 1.5)
	if found(k): GameState.toast.emit(PLACES[k][0], PLACES[k][2]); return
	_find(k)
func _find(k: String) -> void:
	_here("found").append(k); var q: Array = PLACES[k]; GameState.coins += int(q[3]); GameState.count("hidden"); Sfx.play("complete", -8); Deeds.add(1); GameState.toast.emit(q[0] + (" · ₹%d" % q[3] if q[3] > 0 else ""), q[2]); main.way = PackedVector3Array(); nodes[k].get_meta("spot").label = _label(k)
	if k == "box": GameState.more["letter"] = World.P.id; Phone.msg("Note to yourself", "The letter in the tin box has an address in this town. A post office would know.")
	if _here("found").size() == PLACES.size(): GameState.coins += 1000; GameState.toast.emit("You know every secret of this town · ₹1000", "The museum pays you for the notes you made.")
## Somebody tells you of a place you do not know yet. "" when there is nothing left to tell.
func tell(seed_: int) -> String:
	var L: Array = nodes.keys().filter(func(k): return not heard(k) and not found(k)); if L.is_empty(): return ""
	var k: String = L[absi(seed_) % L.size()]; _here("heard").append(k); nodes[k].get_meta("spot").label = _label(k); main.way = World.P.route(main.player.global_position, nodes[k].global_position); GameState.toast.emit("A place to look for", PLACES[k][0] + ". The way is on your map."); return PLACES[k][1]

# --- the tea stall ----------------------------------------------------------------------------------------------
## Everything said here is true today or tomorrow.
func news() -> Array:
	var o: Array = []; var d: int = GameState.day; var f := Fair.festival(d + 1); if f != "": o.append("Tomorrow is %s. My wife has been cooking since yesterday." % f)
	if House.dry_day(d + 1): o.append("Fill your buckets tonight. No town water tomorrow.")
	var p := Growth.price(); o.append("Houses here cost %d %% %s than last year. %s" % [absi(roundi((p - 1) * 100)), "more" if p >= 1 else "less", "I should have bought two." if p >= 1 else "Good that I never had money to buy one."])
	var g := Growth.of(World.P.id); if not g.work.is_empty(): o.append("They are building something: %s. %s" % [String(Growth.WORKS[int(g.work.k)][1]).to_lower(), "Ready tomorrow, they say." if int(g.work.done) - d <= 1 else "%d more days." % (int(g.work.done) - d)])
	var h := Politics.phase(); if h >= 5 and h <= 11: o.append("%s days until we vote, and everybody suddenly knows my name." % (11 - h) if h < 11 else "Did you vote? Show me your finger!")
	elif Politics.town().has("leader"): o.append("%s promised us %s. I am counting the days." % [Politics.town().leader, "a lot"])
	var c := cup(); if c.size() > 0: var t := table(); o.append("%s lead the street cup. %s" % [t[0][0], "That is you! Drink something, we need you." if t[0][0] == AREAS[3] else "Somebody must stop them."])
	return o
func tea(at: Vector3) -> void:
	var L: Life = main.life; if L.asking() or main.partner: return
	var o := [["Listen to the others", _listen.bind(at)]]; if nodes.keys().any(func(k): return not heard(k) and not found(k)): o.append(["Is there anything strange around here?", _strange])
	o.append(["Just drink", L.close]); L.ask("Tea stall", "Three glasses, four opinions. There is room on the bench.", o)
var _i := 0
func _listen(at: Vector3) -> void: var N := news(); _i += 1; var t: String = N[_i % N.size()]; main.life.close(); GameState.count("rumour"); Voice.say(t, 40 + _i % 7, false, 1.0, true); main.life.ask("Somebody on the bench", t, [["And what else?", _listen.bind(at)], ["Thank you for the tea talk", main.life.close]])
func _strange() -> void: main.life.close(); var t := tell(GameState.day * 7 + _i); if t != "": Voice.say(t, 61, false, 1.0, true); main.life.ask("An old man with a towel", t, [["I will go and look", main.life.close]])

# --- offices -----------------------------------------------------------------------------------------------------
func office(f: Dictionary) -> void:
	var B := book(); var L: Life = main.life; if int(B.get("token", -1)) != GameState.day: L.ask(Life.title(f), "First the machine: press, take a token, sit. Without a token you do not exist.", [["Take a token", _token.bind(f)], ["Another day", L.close]]); return
	var o := [["Ration: rice, oil and sugar · ₹60", _ration], ["Report a dark street", _report]]; if GameState.more.has("letter") and GameState.more.letter == World.P.id: o.append(["Whose address is on this old letter?", _address])
	o += [["\"Something for the tea?\" asks the clerk", _bribe], ["That is all", L.close]]; L.ask("Counter 3", "Number %d! Name, form, two photos. Or one and a smile." % int(B.no), o)
func _token(f: Dictionary) -> void:
	var L: Life = main.life; var B := book(); L.close(); B["no"] = 40 + absi(hash("%d" % GameState.day)) % 50; var left := 3 + GameState.day % 5; GameState.toast.emit("Token %d" % int(B.no), "Now serving %d. The fan turns slowly." % (int(B.no) - left))
	L._do("phone", 2.0 + left * 0.8, func(): L.skip(left * 0.15); B["token"] = GameState.day; Sfx.play("bell", -10, 1.3); office(f), Vector3.INF, INF, "Waiting. %d people before you" % left)
func _ration() -> void:
	var B := book(); var L: Life = main.life; L.close(); if GameState.day - int(B.get("ration", -99)) < RATION: GameState.toast.emit("Your card is stamped already", "Come again in %d days." % (RATION - GameState.day + int(B.ration))); return
	if not L.pay(60, "Ration"): return
	B["ration"] = GameState.day; Goods.give("groceries"); for id in ["oil", "sugar"]: Living.book().cupboard[id] = int(Living.book().get("cupboard", {}).get(id, 0)) + 1
	GameState.toast.emit("Rice, oil and sugar", "Stamped, signed, stamped again. Groceries for two meals are in your bag, the rest goes home.")
func _report() -> void:
	var B := book(); main.life.close(); if int(B.get("report", -9)) + 3 > GameState.day: GameState.toast.emit("Your paper lies on the pile", "Near the top, says the clerk."); return
	B["report"] = GameState.day; Deeds.add(1); var g := Growth.of(World.P.id); if not g.work.is_empty(): GameState.toast.emit("Written down", "First they finish the other work, then it is your street's turn."); return
	var p: Vector3 = main.fair.free_land(3.4, 20, 400); if p == Vector3.INF: GameState.toast.emit("Written down", "The clerk promises nothing, but writes neatly."); return
	g.work = {"k": 2, "p": [p.x, p.y, p.z], "done": GameState.day + 3}; main.growth.show_(); GameState.toast.emit("It is approved", "Four lamps near %s, in three days. The clerk is as surprised as you." % World.place_name(p))
func _bribe() -> void: main.life.ask("Counter 3", "The clerk looks at the ceiling and moves the drawer a little.", [["No. I would like a receipt for that", func(): main.life.close(); Deeds.add(3); GameState.toast.emit("The drawer closes at once", "Two people in the queue clap.")], ["Give ₹200", func(): main.life.close(); if main.life.pay(200, "Tea"): Deeds.add(-4); GameState.toast.emit("You were not faster", "The whole queue saw it.")]])
func _address() -> void:
	main.life.close(); var f: Dictionary = main.tasks._shop(40, 700); if f.is_empty(): f = main.life.facilities()[0]
	GameState.more["letter_to"] = [f.p[0], f.p[1], f.p[2], Life.title(f)]; GameState.more.erase("letter"); main.way = World.P.route(main.player.global_position, Life.front(f, 1.4)); GameState.toast.emit("A granddaughter lives here", "She works at %s. The way is on your map." % Life.title(f))
func _process(dt: float) -> void:
	_slow -= dt; if _slow > 0 or main.state != main.PLAY or not GameState.more.has("letter_to"): return
	_slow = 0.7; var q: Array = GameState.more.letter_to; var p: Vector3 = main.player.global_position; if main.life.room != null or main.player.vehicle or Vector2(p.x - q[0], p.z - q[2]).length() > 6.0 or main.life.asking(): return
	GameState.more.erase("letter_to"); GameState.coins += 400; Deeds.add(4); GameState.count("letter"); main.way = PackedVector3Array(); Sfx.play("complete", -8); main.life.ask("The granddaughter", "He wrote this to my grandmother? \"Wait for me until the mango tree flowers.\" She did, you know. She waited, and he came. He only forgot the box!", [["What a story", main.life.close]])
## Letters to friends: two days there, two days back, with something in the envelope.
func post(f: Dictionary) -> void:
	var L: Life = main.life; var o: Array = Kin.MEET.slice(0, 3).map(func(q): return ["A letter to %s · ₹15" % q[0], send.bind(q[0])]); if GameState.more.has("letter") and GameState.more.letter == World.P.id: o.push_front(["Whose address is on this old letter?", _address]); o = o.slice(0, 4)
	o.append(["Only looking at the stamps", L.close]); L.ask(Life.title(f), "Stamps, money orders, and patience. What shall it be?", o)
func send(n: String) -> void:
	main.life.close(); var B := book(); if B.mail.any(func(q): return q[0] == n): GameState.toast.emit("One letter is still on the way", "Even %s can only read one at a time." % n); return
	if main.life.pay(15, "Stamp"): B.mail.append([n, GameState.day + 2]); GameState.count("letter"); Sfx.play("click", -8, 0.7); GameState.toast.emit("Into the red box", "It arrives when it arrives. In two days, usually.")
func morning() -> void:
	var B := book(); for q in B.mail.duplicate(): if GameState.day >= int(q[1]): B.mail.erase(q); Kin.warm(q[0], 0.08); Goods.give("jasmine" if GameState.day % 2 else "laddu"); Phone.msg(q[0], ["A letter! A real one, with a stamp! I put it on the wall. Something small is in your bag.", "Nobody writes letters any more. That is why I read it four times."][GameState.day % 2])
	_match_day()

# --- the street cup: four areas, six matches, one cup -----------------------------------------------------------------
const FIX := [[0, 1], [2, 3], [0, 2], [1, 3], [0, 3], [1, 2]]
static func cup() -> Dictionary: return book().cup.get(World.P.id, {})
static func table() -> Array: var c := cup(); var o: Array = range(4).map(func(i): return [AREAS[i], int(c.pts[i]), int(c.runs[i])]); o.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[2] > b[2]); return o
func join() -> void: book().cup[World.P.id] = {"i": 0, "pts": [0, 0, 0, 0], "runs": [0, 0, 0, 0], "day": GameState.day}; GameState.toast.emit("The street cup begins", "Four areas, everybody against everybody. Your street plays on this ground."); board()
func board() -> void:
	var c := cup(); var L: Life = main.life; if c.is_empty(): L.ask("The captain", "Four areas, one cup, and my knee is broken. Will you bat for our street?", [["Yes, write us down", func(): L.close(); join()], ["I only watch", L.close]]); return
	if int(c.i) >= FIX.size(): L.ask("The captain", "%s have the cup. Shall we begin again?" % table()[0][0], [["A new cup!", func(): L.close(); join()], ["Not now", L.close]]); return
	var m: Array = FIX[int(c.i)]; var rows: Array = table().map(func(q): return {"n": q[0], "p": "%d points" % q[1], "d": "%d runs" % q[2], "c": Style.MARI if q[0] == AREAS[3] else Style.CREAM}); rows.append({"head": true, "n": "Next: %s against %s" % [AREAS[m[0]], AREAS[m[1]]]})
	rows.append({"n": "Play the match now", "d": "Six balls. The others have made their runs already", "f": func(): main.board.close(); play_match()} if 3 in m else {"n": "Watch it", "d": "One hour under the tree", "f": func(): main.board.close(); L.skip(1.0); _others(); board()}); main.board.open("Street cricket cup", "Four areas, six matches", rows)
static func _runs(i: int, k: int) -> int: return 9 + absi(hash("%s%d%d" % [World.P.id, i, k + int(cup().day)])) % 17
func _others() -> void: var c := cup(); var m: Array = FIX[int(c.i)]; _score(m[0], _runs(m[0], int(c.i)), m[1], _runs(m[1], int(c.i)))
func play_match() -> void:
	var c := cup(); var m: Array = FIX[int(c.i)]; var foe: int = m[0] if m[1] == 3 else m[1]; var need := _runs(foe, int(c.i)); GameState.toast.emit("%s made %d" % [AREAS[foe], need], "Every good hit is a six, the others bring you a run."); main.play.begin("cricket", [], func(sh: float): _score(3, 6 + roundi(sh * 6) * 5, foe, need))
func _score(a: int, ra: int, b: int, rb: int) -> void:
	var c := cup(); c.runs[a] = int(c.runs[a]) + ra; c.runs[b] = int(c.runs[b]) + rb; if ra == rb: c.pts[a] = int(c.pts[a]) + 1; c.pts[b] = int(c.pts[b]) + 1
	else: var w := a if ra > rb else b; c.pts[w] = int(c.pts[w]) + 2
	c.i = int(c.i) + 1; GameState.toast.emit("%s %d, %s %d" % [AREAS[a], ra, AREAS[b], rb], "Nobody won. Tea for all." if ra == rb else "%s win." % AREAS[a if ra > rb else b]); if int(c.i) < FIX.size(): return
	var t := table(); GameState.count("cup"); if t[0][0] == AREAS[3]: GameState.coins += 1500; Deeds.add(6); Sfx.play("cheer", -6); GameState.toast.emit("Your street has the cup · ₹1500", "They carry you to the tea stall, and forget you there."); main.town._news("The cup stays here", "Our street won the cricket cup.")
	else: main.town._news("%s win the street cup" % t[0][0], "Next time, says our captain, and looks at his knee.")
## One match a day is played without you, but never yours.
func _match_day() -> void: var c := cup() if World.P else {}; if c.size() > 0 and int(c.i) < FIX.size() and not 3 in FIX[int(c.i)]: _others()
