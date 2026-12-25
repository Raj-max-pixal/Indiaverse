extends "res://tests/new.gd"
## 0.12, second half: sitting in vehicles, help on the road, theft. Run: godot --headless --fixed-fps 60 --path game -- --script=v13 --part=cabin
func veh(k: String, off := 4.0) -> Vehicle:
	var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, road.yaw), road.p + road.d * off), Color(0.6, 0.1, 0.1)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); return v
func v9_cabin() -> void:
	Settings.v.traffic = 0; await street(); var C: Cabin = main.cabin; var v := veh("hatch"); var s := Cabin.st(v); s.fuel = 0.5; s.bat = 80.0; await secs(0.2); P.enter_vehicle(v); await secs(0.2); ok(not s.on, "first the starter turns"); await secs(0.8); ok(s.on and v._engine.playing, "then it runs", s.on)
	await hold({"forward": 1.0}, 3.0); ok(absf(v.speed) > 5, "and drives", v.speed); var f0: float = s.fuel; ok(f0 < 0.5, "driving uses fuel", 0.5 - f0); await hold({"back": 1.0}, 2.0); v.speed = 0
	await tap("engine"); await secs(0.2); ok(not s.on and not v._engine.playing, "key off"); await hold({"forward": 1.0}, 1.0); ok(absf(v.speed) < 0.5, "it stays", v.speed); await tap("engine"); await secs(0.8); ok(s.on, "key on")
	s.fuel = 0.0; await secs(0.2); ok(not s.on, "empty tank: it stops"); await tap("engine"); await secs(0.8); ok(not s.on and Cabin.fault(v).contains("empty"), "and does not start", Cabin.fault(v)); ok(C.rows(v)[0][0].begins_with("Call road help"), "help is offered")
	GameState.coins = 5000; for q in C.pump(v): if q[0].begins_with("Fill"): q[1].call(); break
	await secs(4.0); ok(s.fuel == 1.0 and GameState.coins < 5000, "filled at the pump", 5000 - GameState.coins); s.bat = 5.0; await tap("engine"); await secs(0.8); ok(not s.on, "dead battery"); s.bat = 90.0; await tap("engine"); await secs(0.8); ok(s.on, "charged again")
	v._lamp.visible = false; World.night = 0.0; v.set_meta("lamps_on", false); await tap("lights"); await secs(0.1); ok(v._lamp.visible and int(s.beam) == 1, "low beam"); var r: float = v._lamp.spot_range; await tap("lights"); await secs(0.1); ok(v._lamp.visible and v._lamp.spot_range > r * 1.8, "high beam reaches further", [r, v._lamp.spot_range]); await tap("lights"); await secs(0.1); ok(not v._lamp.visible, "off")
	await tap("belt"); ok(s.belt and Cabin.soft(v) < 0.5, "the belt is on"); GameState.health = 100; P._hurt = 0; v._hurt_by(20.0, Vector3.FORWARD); var a := 100 - GameState.health; GameState.health = 100; P._hurt = 0; s.belt = false; v._hurt_by(20.0, Vector3.FORWARD); ok(100 - GameState.health > a * 2, "a crash hurts less with it", [a, 100 - GameState.health]); GameState.health = 100
	s.hand = true; await hold({"forward": 1.0}, 1.0); ok(absf(v.speed) < 0.5, "parking brake holds"); s.hand = false
	for k in Cabin.HORNS: s.horn = k; ok(Sfx.stream(Cabin.horn(v)) != null, "horn " + str(k), Cabin.horn(v))
	for i in 4: await tap("wipers")
	ok(int(s.wipe) == 0, "wipers go round their four steps"); C.seat(v); await secs(0.2); ok(main.life.asking(), "the seat can be moved"); main.life.close(); P.leave_vehicle(); await secs(0.3); ok(C.last == null and v.kind == "hatch", "you get out")
	for k in ["bike", "escooter", "auto", "bus", "cycle", "tractor"]: var w := veh(k, 9.0); P.enter_vehicle(w); await secs(1.2); await hold({"forward": 1.0}, 1.5); ok(absf(w.speed) > 1.0, "starts and rolls: " + k, w.speed); P.leave_vehicle(); await secs(0.1); main.vehicles.erase(w); w.queue_free()
func v9_help() -> void:
	Settings.v.traffic = 4; await street(); GameState.coins = 9000; var C: Cabin = main.cabin; var v := veh("suv"); var s := Cabin.st(v); s.fuel = 0.0; s.bat = 3.0; s.tyres[1] = 0.0; C.road_help(v); ok(GameState.coins == 8550, "paid"); ok(C.help != null, "a pickup sets out"); var d0 := 0.0
	if C.help: d0 = C.help.global_position.distance_to(v.global_position)
	for i in 170: await secs(1.0); if C.towed == null: break
	ok(d0 > 60, "it comes from streets away", d0); ok(s.fuel >= 0.25 and s.bat >= 80 and s.tyres[1] > 0, "everything is put right", [s.fuel, s.bat, s.tyres]); P.enter_vehicle(v); await secs(1.2); ok(s.on, "and it starts"); P.leave_vehicle(); await secs(0.2)
	var at := v.global_position; if main.life.facilities("workshop").size() + main.life.facilities("fuel").size() > 0: C.tow(v); await secs(0.5); ok(v.global_position.distance_to(at) > 5 and P.global_position.distance_to(v.global_position) < 8, "towed to the workshop", v.global_position.distance_to(at))
	GameState.garage = [{"kind": "hatch", "id": "chittu", "trim": 0, "c": 1, "tune": 0, "day": 0}]; var w: Vehicle = main.tasks.fetch(0); await secs(0.2); ok(w != null, "your own vehicle"); if w == null: return
	Garage.state(w).insured = GameState.day + 30; C.taken(0, w); ok(Cabin.gone(0), "stolen"); await secs(0.2); ok(C.reports().size() == 1, "the police desk takes the report"); C.reports()[0][1].call(); GameState.garage[0]["st"]["tracker"] = true; GameState.day += 1; C.morning(); ok(not Cabin.gone(0), "found again with the tracker")
	w = main.tasks.fetch(0); await secs(0.2); C.taken(0, w); C.reports()[0][1].call(); GameState.garage[0]["st"]["tracker"] = false; var b: int = GameState.bank.balance; var n := 0
	for i in 30: GameState.day += 1; n += 1; C.morning(); if GameState.garage.is_empty() or not Cabin.gone(0): break
	ok(GameState.garage.is_empty() and GameState.bank.balance > b or GameState.garage.size() == 1 and not Cabin.gone(0), "found, or the insurance pays", [n, GameState.bank.balance - b])
func v9_saves() -> void:
	await street(); GameState.coins = 111; main.save(); var p := GameState.PATH; for x in [".bak", ".bak2", ".slot1", ".slot2", ".broken"]: if FileAccess.file_exists(p + x): DirAccess.remove_absolute(p + x)
	ok(Saves.keep(1), "kept in place 1"); GameState.coins = 222; main.save(); ok(FileAccess.file_exists(p + ".bak"), "a copy was put aside"); GameState.load_game(); ok(GameState.coins == 222, "the save is the new one", GameState.coins); ok(Saves.take(1) and GameState.load_game() and GameState.coins == 111, "place 1 comes back", GameState.coins)
	print("      ", Saves.about(Saves.slot(1)), " / ", Saves.about(Saves.slot(2))); ok(not Saves.take(2), "an empty place gives nothing"); GameState.coins = 333; main.save()
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string("{broken"); f.close(); ok(not GameState.load_game(), "a broken file is refused"); ok(Saves.rescue() and GameState.load_game() and GameState.coins > 0, "the copy takes its place", GameState.coins); ok(FileAccess.file_exists(p + ".broken"), "the broken one is kept")
	GameState.tally["foot"] = 0.0; P.teleport(road.p, road.yaw); await hold({"forward": 1.0}, 3.0); ok(float(GameState.tally.get("foot", 0)) > 4, "metres on foot are counted", GameState.tally.get("foot", 0))
	for q in ["saves", "again", "numbers", "controls"]: main.pause(); main.menu.open(q); await get_tree().process_frame; ok(main.menu.page == q, "page " + q); main.resume()
	var M: Missions = main.missions; GameState.done = [M.data.missions[0].id]; GameState.mission = 1; GameState.step = 1; GameState.tally["step_" + M.data.missions[1].id] = 1; GameState.count("mission", 5); M.again(0); ok(M.mission().id == M.data.missions[0].id and GameState.step == 0, "an old mission again"); var c := GameState.coins; var n: int = M.mission().steps.size(); for i in n: M.finish_step(); await secs(0.1)
	ok(GameState.coins - c == int(M.data.missions[0].reward) / 5, "a fifth of the reward", GameState.coins - c); ok(GameState.done.size() == 1 and GameState.mission == 1 and GameState.step == 1, "the story goes on where it was", [GameState.done, GameState.mission, GameState.step])
func v9_tutor() -> void:
	Settings.v.traffic = 0; await street(); var T: Tutor = main.tutor; T.start(); await secs(0.2); ok(T.on and T._box.visible and T._text.text.contains("look"), "the first lesson", T._text.text)
	var seen := []; for k in 300:
		if not T.on: break
		var s: String = Tutor.STEPS[T.i][2]; if T._t > 0: await secs(0.3); continue
		if not s in seen: seen.append(s); print("      ", T._text.text)
		match s:
			"look": main.cam.yaw += 0.6; await secs(0.1)
			"walk": P.teleport(road.p, road.yaw); await hold({"forward": 1.0}, 2.0)
			"run": P.teleport(road.p, road.yaw); await hold({"forward": 1.0, "sprint": 1.0}, 2.0)
			"jump": await tap("jump"); await secs(0.4)
			"view": main.cam.look_from(1); await secs(0.2); main.cam.look_from(0)
			"talk": main.life.ask("Somebody", "Hello", [["Bye", main.life.close]]); await secs(0.2); main.life.close()
			"phone": main.phone.open(); await secs(0.2); main.phone.close()
			"map": main.pause(); main.menu.open("map"); await get_tree().process_frame; await get_tree().process_frame; main.resume()
			"in": var v := veh("hatch"); await secs(0.2); P.enter_vehicle(v); await secs(0.8)
			"drive": await hold({"forward": 1.0}, 1.5)
			"horn": GameInput.virtual = {"horn": 1.0}; await secs(0.2); GameInput.virtual = {}
			"out": P.leave_vehicle(); await secs(0.2)
			"help": main.helper.ui.open(); await get_tree().process_frame; await get_tree().process_frame; main.helper.ui.close()
	ok(not T.on and seen.size() == Tutor.STEPS.size(), "all lessons can be done", seen.size())
func v9_firm() -> void:
	await street(); GameState.coins = 900000; GameState.owned = {}; GameState.more.erase("firms"); GameState.garage = []; var F: Firms = main.firms; var fs := {}; for f in World.P.head.facilities: if Tasks.TRADE.has(f.t) and not fs.has(f.t): fs[f.t] = f
	for t in ["food", "hotel", "grocery", "clothes", "workshop"]: if fs.has(t): ok(main.tasks.buy(fs[t]), "bought: " + t)
	var k := Tasks.key(fs.food); var o: Dictionary = GameState.owned[k]; var s := Trade.shop(k); ok(is_equal_approx(Firms.factor(o, s), 1.0), "nothing touched, nothing changed"); var e := Trade.earns(k, o); s["hours"] = 1; ok(Trade.earns(k, o) > e, "longer hours earn more", [e, Trade.earns(k, o)])
	main.trade.manage(k); await secs(0.2); ok(main.board.press("Working times"), "the page has the hours"); F.menu(k); await secs(0.1); for d in ["meals", "tiffin", "bajji", "juice"]: F.dish(k, d)
	ok(s.menu.size() == 3 and not "meals" in s.menu, "three dishes on the board", s.menu); s["name"] = 0.9; e = Trade.earns(k, o); F.grow(k, Callable()) if false else null; s["level"] = 2; ok(Trade.earns(k, o) > e, "bigger earns more", [e, Trade.earns(k, o)])
	var h := Tasks.key(fs.hotel); var hs := Trade.shop(h); Firms._ask(hs); ok(hs.ask.size() > 0, "people ask for rooms", hs.ask.size()); var b: Dictionary = hs.ask[0]; var bal := GameState.coins + int(GameState.bank.balance); F.accept(h, b); ok(Firms.taken(hs, int(b.from)) == 1 and GameState.coins + int(GameState.bank.balance) > bal, "a booking is taken and paid", b)
	for i in 60: hs.stay.append({"who": "x", "from": int(b.from), "nights": 1}); if Firms.taken(hs, int(b.from)) >= Firms.rooms(hs): break
	hs.ask = [{"who": "Late", "n": 1, "nights": 1, "from": b.from, "pay": 500, "why": ""}]; F.accept(h, hs.ask[0]); ok(hs.ask.size() == 1, "a full house takes nobody more")
	var c := F.complain(k, o.name, "kitchen"); var n0: float = s.name - 0.3; s["name"] = n0; F.answer(c); await secs(0.2); ok(main.life.asking(), "the customer stands there"); await _pick_("I am sorry. It will"); await secs(0.2); ok(s.name > n0 and Firms.book().cases.is_empty(), "an answer helps the name", [n0, s.name])
	F.found_("taxi"); F.found_("delivery"); F.found_("rental"); ok(Firms.book().co.size() == 3, "three permits"); GameState.garage = [{"kind": "auto", "id": "auto", "trim": 0, "c": 1, "tune": 0, "day": 0}, {"kind": "scooter", "id": "kutti", "trim": 0, "c": 1, "tune": 0, "day": 0}, {"kind": "hatch", "id": "chittu", "trim": 0, "c": 1, "tune": 0, "day": 0}]
	F.put("taxi", GameState.garage[0]); F.put("delivery", GameState.garage[1]); F.put("rental", GameState.garage[2]); ok(Firms.fleet("taxi").size() == 1 and Firms.at_work(1) == "delivery", "vehicles at work"); bal = GameState.coins + int(GameState.bank.balance); var mails := GameState.mail.size(); F.morning(); ok(GameState.coins + int(GameState.bank.balance) > bal, "they bring money", GameState.coins + int(GameState.bank.balance) - bal)
	ok(GameState.garage[0].st.engine < 100 and GameState.garage[0].st.km > 50, "and get older"); ok(GameState.mail.size() > mails, "the phone tells you", GameState.mail[0][1]); ok(int(Firms.book().tax) > 0 and s.book.size() == 1, "account book and tax", [Firms.book().tax, s.book])
	GameState.garage[0].st.engine = 35.0; ok(Firms.day_income("taxi", GameState.garage[0]) == 0, "a tired one stays home"); F.accounts(k); await secs(0.1); F.companies(); await secs(0.1); F.company("taxi"); await secs(0.1); ok(main.board.on, "pages open"); main.board.close(); for i in 20: GameState.day += 1; F.morning()
	ok(int(GameState.bank.balance) >= 0 and GameState.day - int(Firms.book().tax_day) <= 14, "unpaid tax is collected"); main.save(); ok(GameState.load_game() and GameState.garage[1].firm == "delivery", "saved and loaded"); for q in ["taxi", "delivery"]: F.company(q); await secs(0.1)
	main.board.close()
func v9_folk() -> void:
	await street(); Settings.v.npcs = 14; await secs(2); var T: Traffic = main.traffic; var C: Citizens = T.citizens; var So: Social = main.social; GameState.more["minds"] = {}; GameState.more.erase("moved"); GameState.more["name"] = "Raj"
	var cir := C.all.filter(func(b): return b.circle.size() > 0); ok(cir.size() > 8, "circles of friends", cir.size()); ok(cir.all(func(b): return b.circle[0].has(b.id) and b.circle[0].size() >= 3), "three or more in each")
	var met := 0; var ok_ := true; 
	for b in C.all:
		if b.plan.any(func(q): return str(q[2]).begins_with("sits with friends")): met += 1
		for i in range(1, b.plan.size()): if b.plan[i][0] < b.plan[i - 1][0]: ok_ = false
	ok(met > 4, "they sit together today", met); ok(ok_, "every plan is in order")
	var d0 := GameState.day; GameState.day = 3; for b in C.all: C.plan(b)
	ok(Fair.festival(3) != "" and C.all.filter(func(b): return b.plan.any(func(q): return "festival lights" in str(q[2]))).size() > 20, "a festival changes the day"); var ill := 0; var up := 0; for d in 20: for b in C.all: ill += int(Social.sick(b, d)); up += int(Social.proud(b, d))
	ok(ill > 3 and ill < C.all.size() * 2, "some fall ill", ill); ok(up > 0, "some are promoted", up); var s: Brain = null; for d in range(1, 40): for b in C.all: if s == null and Social.dice(b, "ill", d, 45) and not b.job in ["tourist", "doctor", "nurse"]: s = b; GameState.day = d
	C.plan(s); ok(s.plan.any(func(q): return "doctor" in str(q[2]) or "fever" in str(q[2])), "the ill one sees a doctor", s.plan.map(func(q): return q[2])); GameState.day = d0; for b in C.all: C.plan(b)
	var n: Npc = null
	for i in 40:
		for q in T.people: if n == null and q.named == "" and q.state == "act" and q.brain.job not in ["police", "street vendor"] and not Social.proud(q.brain, GameState.day) and not Social.sick(q.brain, GameState.day): n = q
		if n: break
		await secs(0.25)
	ok(n != null, "somebody is here"); if n == null: return
	var b: Brain = n.brain; b.trail = PackedVector3Array(); b.opinion = 0.1; ok(not So.refuses(n), "the first time they stop"); Reply.memory(b).stops = [Talk.clock, Talk.clock, Talk.clock, Talk.clock]; ok(So.refuses(n) and b.opinion < 0.1, "the fifth time they do not"); Reply.memory(b).stops = [Talk.clock, Talk.clock, Talk.clock, Talk.clock, Talk.clock, Talk.clock]; ok(So.refuses(n) and Reply.memory(b).has("quarrel"), "then they shout", b.opinion)
	b.opinion = -0.4; ok(So.option(n)[0] == "sorry", "you can say sorry"); var a := So.said(n, "sorry"); ok(a[1] > 0, "it helps", a); ok(So.said(n, "sorry")[1] == 0.0, "once a day"); b.opinion = 0.0; b.kind = 0.9; Reply.memory(b)["quarrel"] = GameState.day; GameState.day += 1; ok("Sorry" in So.opening(n) or Social.sick(b, GameState.day) or Social.proud(b, GameState.day), "next day they say sorry themselves")
	var m := Reply.memory(b); m["friend"] = true; m["phone"] = true; b.opinion = 0.5; ok(So.option(n)[0] == "promise", "a promise can be made"); So.said(n, "promise"); var id: String = m.promise.what; ok(not Social.holding(b), "nothing in the bag yet"); Goods.give(id); ok(So.option(n)[0] == "keep", "now it can be kept", id); var g := Goods.count(id); ok(So.said(n, "keep")[1] > 0.3 and Goods.count(id) == g - 1, "given")
	So.said(n, "promise"); GameState.day += 4; var was := b.opinion; ok("promised" in So.opening(n) and b.opinion < was, "a broken one hurts")
	GameState.day = d0; main.player.teleport(n.global_position + Vector3(1.5, 0.3, 0)); n.state = "talk"; main.converse(n); await secs(0.2); ok(main.partner == n, "the talk opens"); main.end_talk(); var near := 0; for q in T.people: if q.global_position.distance_to(main.player.global_position) < 35: near += 1
	main.fair.power(false); await secs(1.5); ok(main.fair.cut and (So._lamps.size() > 0 or near < 3), "phones light the dark", [So._lamps.size(), near]); main.fair.power(true); await secs(0.4); ok(So._lamps.is_empty(), "and go out")
	var jobs := 0; for i in 14: GameState.day += 1; So.morning()
	for q in Social.moved().values(): jobs += int(q.has("job"))
	ok(jobs > 0 and Social.moved().values().any(func(q): return q.has("home")), "new jobs and new homes", Social.moved().size()); var mk: String = ""; for q in Social.moved(): if Social.moved()[q].has("job"): mk = q
	var want: String = Social.moved()[mk].job; main.save(); GameState.load_game(); await street(); var nb: Brain = main.traffic.citizens.by_id.get(int(mk)); ok(nb != null and nb.job == want, "still so after loading", want)
func v9_chats() -> void:
	await street(); var T: Traffic = main.traffic; Settings.v.npcs = 20; T.fresh = 3
	for h in [9.0, 18.0]:
		GameState.hour = h; T.stats["talked"] = 0; T.stats["began"] = 0; var spoke := 0; for i in 100: await secs(0.5); spoke += T.people.filter(func(n): return n.mood != "").size()
		print("CHATS at ", h, " finished ", T.stats.get("talked", 0), " speaking ", spoke, " people ", T.people.size(), " in talk ", T.people.filter(func(n): return n.action == "chat").size())
const IDLE := {"m": Vector2.ZERO, "down": false, "hit": false, "up": false, "x": 0.0, "y": 0.0, "jump": false}
func inp(o: Dictionary) -> Dictionary: var d := IDLE.duplicate(); d.merge(o, true); return d
func v9_sport() -> void:
	await street(); GameState.coins = 5000; var S: Sport = main.sport; S.set_process(false); var r := []
	S.begin("chess", "Selvam", 0.8, func(x: float): r.append(x)); var C: Sport.Chess = S.g; ok(C.legal(true).size() == 20, "twenty first moves", C.legal(true).size()); var e4 := func(a: int, b: int) -> void: S.advance(0.02, inp({"hit": true, "m": Vector2(200 + (a % 8) * 75 + 30, (a / 8) * 75 + 30)})); S.advance(0.02, inp({"hit": true, "m": Vector2(200 + (b % 8) * 75 + 30, (b / 8) * 75 + 30)}))
	e4.call(52, 36); ok(not C.white and C.b[36] == "P", "pawn to e4"); var t0 := Time.get_ticks_msec(); var worst := 0
	for i in 200: var t := Time.get_ticks_msec(); S.advance(0.05, inp({})); worst = maxi(worst, Time.get_ticks_msec() - t); if C.white: break
	ok(C.white and C.b.filter(func(q): return q != "").size() == 32, "the answer comes", "%d ms, longest step %d ms" % [Time.get_ticks_msec() - t0, worst])
	C.b.fill(""); C.b[4] = "k"; C.b[60] = "K"; C.b[63] = "R"; C.b[56] = "R"; C.moved = {}; C.white = true; ok(C.legal(true).has([60, 62]) and C.legal(true).has([60, 58]), "castling both ways"); var N: Array = Sport.Chess.play(C.b, [60, 62]); ok(N[61] == "R" and N[62] == "K", "the rook comes along"); C.b[13] = "r"; ok(not C.legal(true).has([60, 62]) and C.legal(true).has([60, 58]), "not through an attacked square")
	C.b.fill(""); C.b[0] = "k"; C.b[8] = "p"; C.b[9] = "p"; C.b[63] = "R"; C.b[62] = "K"; C.b[15] = "R"; C.go([63, 7]) if false else null; C.b[1] = ""; C.white = true; C.go([15, 7]); ok(C.over and C.result == 1.0, "back-rank mate is seen", C.line); for i in 60: S.advance(0.05, inp({}))
	ok(not S.on and r == [1.0], "the game closes and reports", r)
	for q in [["pool", 0.9], ["carrom", 0.9]]:
		r.clear(); S.begin(q[0], "Mani", q[1], func(x: float): r.append(x)); var D: Sport.Discs = S.g; D.me = false; D.think = 0; var n0: int = D.L.size(); var shots := 0; var bad := false
		for i in 9000:
			if not S.on or D.over: break
			var was: bool = D.rolling; S.advance(0.03, inp({})); shots += int(D.rolling and not was); D.me = false if not D.rolling else D.me; D.mine = {true: 1, false: 2}
			for b in D.L: if not D.R.grow(2).has_point(b.p): bad = true
		ok(shots > 3 and not bad, "%s: the other side plays, nothing leaves the board" % q[0], [shots, n0, D.L.size()]); ok(D.L.size() < n0, "%s: something is pocketed" % q[0], n0 - D.L.size()); S.quit()
	S.begin("pool", "Mani", 0.5, func(x: float): r.append(x)); var D2: Sport.Discs = S.g; S.advance(0.02, inp({"m": Vector2(900, 300), "down": true, "hit": true})); for i in 30: S.advance(0.02, inp({"m": Vector2(900, 300), "down": true}))
	S.advance(0.02, inp({"m": Vector2(900, 300), "up": true})); ok(D2.rolling and D2.L[0].v.x > 100, "you shoot with the mouse", D2.L[0].v); S.quit()
	ok(Sport.Bowls.score([10, 10, 10, 10, 10, 10, 10]) == 150, "all strikes in five frames: 150"); ok(Sport.Bowls.score([9, 1, 5, 0, 0, 0, 0, 0, 0, 0]) == 20, "a spare counts the next ball"); r.clear(); S.begin("bowling", "Bala", 0.9, func(x: float): r.append(x)); var B: Sport.Bowls = S.g
	for i in 9000:
		if not S.on: break
		if B.me and B.ball.is_empty() and not B.over: B.throw(0.0, 0.012, 0.9, 0.0)
		S.advance(0.04, inp({}))
	ok(r.size() == 1 and B.rolls[0].size() >= 5, "five frames of bowling", [B.rolls, r]); r.clear(); S.begin("archery", "Vetri", 0.5, func(x: float): r.append(x)); var A: Sport.Bow = S.g
	for i in 4000:
		if not S.on: break
		if A.me and A.fly <= 0 and not A.over: A.loose(Vector2(500 - A.wind * 60, 300), 1.0)
		S.advance(0.04, inp({}))
	ok(r == [1.0] and A.shots[0].min() == 10, "six perfect arrows win", A.shots)
	for k in ["badminton", "tabletennis", "volleyball"]:
		r.clear(); S.begin(k, "Sana", 0.5, func(x: float): r.append(x)); var R: Sport.Rally = S.g; var hits := 0; var long := 0
		for i in 16000:
			if not S.on: break
			var y: float = Sport.Rally.FLOOR - 100 if k != "tabletennis" else R.base() - 40; var z: Vector2 = R.lands(R.ball, R.v, y); var x := 0.0; if (R.last == 1 or k == "volleyball") and R.live and k != "tabletennis": x = signf(z.x - 12 - R.p[0].x) if absf(z.x - 12 - R.p[0].x) > 12 else 0.0
			var go: bool = R.can(0) and (R.ball.y > Sport.Rally.FLOOR - 200 or k == "tabletennis"); hits += int(go); S.advance(0.0167, inp({"x": x, "hit": go or not R.live and R.serve == 0 and R.pause < 0.3, "m": Vector2(randf_range(600, 900), 100)})); long = maxi(long, i)
		ok(r.size() == 1 and maxi(R.pts[0], R.pts[1]) == 7, "%s to seven points" % k, [R.pts, hits, "%.0f s" % (long * 0.0167)]); ok(hits > 3, "%s: the ball comes back" % k, hits); S.quit()
	S.set_process(true)
func v9_contest() -> void:
	await street(); GameState.coins = 5000; var C: Contest = main.contest; GameState.more.erase("contest"); var seen := {}; for d in 8: GameState.day = d; seen[Contest.today()] = 1
	ok(seen.size() == 8, "eight kinds of competition in eight days"); for d in 8: GameState.day = d; if Contest.today() == "photo": break
	ok(Contest.rivals().size() == 5 and Contest.rivals() == Contest.rivals(), "five others, fixed for the day"); C.page(); await secs(0.1); ok(main.board.press("Take part") and Contest.book().on, "you are in"); var j: int = C.judge(); ok(j >= 0 and j <= 100, "a photo gets points", j); C.photo_taken(); await secs(0.2); ok(Contest.book().done and main.board.on, "the result is shown", Contest.book()); main.board.close()
	for d in range(8, 16): GameState.day = d; if Contest.today() == "hunt": break
	C.enter(); ok(C.spots.size() > 1, "the hunt has clues", C.clue())
	for i in 6:
		if C.spots.is_empty(): break
		P.teleport(C.spots[C.at][0] + Vector3.UP * 0.3); await secs(0.8)
	await secs(0.3); ok(Contest.book().done and int(Contest.book().points) > 80, "found in time", Contest.book()); main.board.close(); for d in range(8, 24): GameState.day = d; if Contest.today() == "cook": break
	C.enter(); await secs(0.2); for i in 3: ok(main.life.asking(), "question %d" % (i + 1)); var D: Array = Contest.DISHES[GameState.day % 3]; await _pick_(D[i + 1][0]); await secs(0.2)
	ok(main.play.on, "then the stove"); while main.play.on: main.play.hit(main.play.zone.x + 0.01)
	await secs(0.2); ok(int(Contest.book().points) >= 95 and int(Contest.book().place) == 1, "a perfect dish wins", Contest.book()); main.board.close()

func v9_film() -> void:      # faces, shots, music, sounds of the town
	await get_tree().process_frame; var F: Film = main.film; var P: Player = main.player; Settings.v.shots = true; Settings.v.npcs = 14; await street(); main.traffic.fresh = 3
	ok(Face.lips("a") > 0.9 and Face.lips("m") == 0.0 and Face.mood("Thank you, friend") == "happy" and Face.mood("Get out, thief!") == "angry", "letters and moods are read")
	var n: Npc = null
	for i in 40:
		await secs(0.5); var L: Array = main.traffic.people.filter(func(o): return is_instance_valid(o) and o.rig.head and o.brain.job != "police"); if L.size() > 0: n = L[0]; break
	ok(n != null, "somebody is there"); if n == null: return
	n._leave(); n.state = "talk"; n._t = 60; P.teleport(n.global_position + Vector3(sin(n._heading), 0.1, cos(n._heading)) * 1.7, n._heading + PI); await secs(0.4)
	var plain: Mesh = n.rig.head.mesh; F.chat(n, "Aah, welcome my friend! Come, have some tea."); var most := 0.0; var smile := 0.0
	for i in 30: await secs(0.05); most = maxf(most, n.rig.head.get_blend_shape_value(0)); smile = maxf(smile, n.rig.head.get_blend_shape_value(1))
	ok(most > 0.3 and smile > 0.4, "the lips move and there is a smile", [most, smile]); F.chat_end(); await secs(0.2); ok(n.rig.head.mesh == plain and n.rig.find_children("*", "Face", false, false).is_empty(), "afterwards the light face is back")
	main.missions.people["Tester"] = n; var seen := {}
	for t in ["Wait. I know you.", "Please don't do that. Run!", "Thank you. Really."]:
		F.line("Tester", t); seen[F.last] = true; await secs(0.9)
	ok(F.k > 0.98 and F.want and seen.size() >= 2, "the story is shown from changing sides", [F.k, seen.keys()]); var c: Camera3D = main.cam.cam; ok(c.global_position.distance_to(F._x.origin) < 0.05, "the camera stands in the shot"); ok(F.clear_(Film.eyes(n), c.global_position), "nothing stands between")
	F.line("", ""); var far := 0.0; var was := c.global_position
	for i in 24: await get_tree().process_frame; far = maxf(far, was.distance_to(c.global_position)); was = c.global_position
	await secs(0.8); ok(F.k == 0.0 and far < 1.2, "and glides back to play without a jump", far); main.missions.people.erase("Tester"); n._t = 0
	var v := Vehicle.make("hatch", Transform3D(Basis(Vector3.UP, P.heading), P.global_position + Vector3(0, 0.1, 0) + P.global_transform.basis.x * 3)); main.add_child(v); main.vehicles.append(v); await secs(0.2); F.shots = 0; P.enter_vehicle(v); await secs(0.3); ok(F.shots == 1 and F.last == "door" or F.shots == 0, "getting in is seen, if there is room for the camera", F.shots)
	GameInput.virtual = {"forward": 1.0}; await secs(0.9); GameInput.virtual = {}; ok(not F.want and F.k == 0.0, "driving off ends it"); P.leave_vehicle(); await secs(1.8)
	Settings.v.shots = false; F.shots = 0; P.enter_vehicle(v); await secs(0.2); ok(F.shots == 0, "the switch in the settings turns it off"); P.leave_vehicle(); Settings.v.shots = true
	GameState.hour = 6.0; ok(F.mood_now()[0] == "song_dawn", "quiet music in the morning", F.mood_now()); GameState.hour = 13.0; ok(F.mood_now()[0] == "", "none at noon", F.mood_now()); main.traffic.law.heat = 2.6; ok(F.mood_now()[0] == "song_chase", "a chase has its own", [F.mood_now(), main.traffic.law.stars()]); await secs(2.5); ok(F.piece == "song_chase" and F.vol > 0.1, "and it comes in slowly", [F.piece, F.vol]); main.traffic.law.heat = 0.0
	for s in Film.TOWN: for q in Film.TOWN[s]: if Sfx.stream(q[0]) == null or q[0] in Sfx.LOOPS: ok(false, "sound", q)
	ok(F.sounds().size() >= 3 and Film.TOWN["Kerala"] != Film.TOWN["Delhi"], "every region has its own sounds")
func v9_grow() -> void:      # prices, crowds, works, children
	await street(); var G: Growth = main.growth; GameState.more.erase("growth"); GameState.more.erase("kin"); GameState.day = 1; GameState.mission = 0; GameState.owned = {}
	var f: Dictionary = main.life.homes()[0]; var p0: int = Dwell.price(f); ok(p0 == int(f.rent) * 45 and Growth.price() == 1.0, "prices begin as before", p0)
	for i in 40: GameState.day += 1; G.morning()
	var calm: float = Growth.price(); ok(calm > 0.85 and calm < 1.25, "a quiet town changes little", calm); GameState.mission = 16; for i in 12: GameState.owned["x%d" % i] = {"place": World.P.id, "t": "tea", "stock": 1.0}
	var seen := {}; for i in 60: GameState.day += 1; G.morning(); seen[snappedf(Growth.crowd(), 0.01)] = true
	ok(Growth.price() > calm + 0.2 and Dwell.price(f) > p0, "shops and good deeds lift the prices", [Growth.price(), Dwell.price(f)]); ok(seen.size() > 5 and seen.keys().max() <= 1.12 and seen.keys().min() >= 0.72, "more or fewer people from day to day", seen.keys())
	var B: Array = Growth.of(World.P.id).built; ok(B.size() >= 4, "public works got finished", B.size()); ok(G._new.get_child_count() >= B.size(), "and stand in the town", G._new.get_child_count()); ok(not B.any(func(q): return World.P.on_road(Vector3(q[1][0], q[1][1], q[1][2]), 1.0)), "none of them on a road")
	ok(Town.book().news.any(func(q): return "Houses cost" in q[0] or q[0] in Growth.WORKS.map(func(w): return w[1]) or "Digging" in q[0]), "the news tell of it"); var K := Kin.book(); K.kids.append({"n": "Kayal", "day": GameState.day, "look": "woman_tee", "marks": 7, "fee": GameState.day + 900}); var st := []; var h0: float = Growth.tall(K.kids[0])
	for i in 80: GameState.day += 1; G._children(); if st.is_empty() or st[-1] != Growth.stage(K.kids[0]): st.append(Growth.stage(K.kids[0]))
	ok(st == ["baby", "child", "teen", "grown"] and K.kids[0].get("job", "") == "engineer", "a child grows up and finds work", [st, K.kids[0].get("job")]); ok(h0 < 0.5 and Growth.tall(K.kids[0]) == 1.0, "and gets tall"); main.kin.page(); await secs(0.1); main.board.close()
	var said: int = main.traffic.residents.filter(func(b): return Growth.remembered(b) != "").size(); ok(said > 5 and said < 60, "some people speak about the story", said); GameState.mission = 0; Growth.book()["story"] = 0; ok(main.traffic.residents.all(func(b): return Growth.remembered(b) == ""), "nobody before it happened"); GameState.owned = {}; K.kids.clear()
func v9_walks() -> void:      # walking styles, loads, own voice, album
	Settings.v.npcs = 12; await street(); main.traffic.fresh = 3; var a := CharacterRig.make("man_shirt"); var b := CharacterRig.make("man_shirt"); a.stride(true, 0.5, 0.3, 0.0, 1); b.stride(false, 1.0, 0.9, 0.0, 2); ok(a.gait[0] < 0.8 and a.gait[3] > 0.1 and b.gait[0] > 1.05 and b.gait[1] > 1.2, "the old and the bold walk differently", [a.gait, b.gait]); a.free(); b.free()
	for i in 20: if main.traffic.people.size() < 8: await secs(0.5)
	var g := {}; for n in main.traffic.people: g[str(n.rig.gait)] = true
	ok(g.size() > 5, "everybody in the street has an own walk", g.size()); var foot := 0.0
	for k in [0.0, 1.0]:
		P.rig.burden = k; P.rig.speed = 1.4; var lo := 9.0; var hi := -9.0; var s: Skeleton3D = P.rig.skel
		for i in 60: P.rig.animate(0.033); P.rig.burden = k; var z: float = s.get_bone_global_pose(s.find_bone("foot_L")).origin.z; lo = minf(lo, z); hi = maxf(hi, z)
		if k == 0.0: foot = hi - lo
		else: ok(hi - lo < foot * 0.85 and hi - lo > 0.1, "short steps with a heavy load", [foot, hi - lo])
	P.carrying = true; P.load_kg = 26.0; await secs(1.0); ok(P.rig.burden > 0.9, "a heavy parcel is felt"); GameInput.virtual = {"forward": 1.0}; await secs(1.5); var slow := P.pace(); P.carrying = false; await secs(1.5); var fast := P.pace(); GameInput.virtual = {}; ok(slow < fast * 0.85 and P.rig.burden == 0.0, "and slows you down", [slow, fast])
	ok(Voice.MINE.size() == 7, "seven voices"); GameState.more["voice"] = 2; ok(Voice.mine() == 2, "one is yours"); GameState.more.erase("album"); GameState.day = 10; GameState.hour = 18.0; var n: Npc = main.traffic.people[0]; n.global_position = P.global_position + Vector3(1.5, 0, 0); n.brain.opinion = 0.9
	Album.keep("x_1.jpg", main); GameState.day = 13; var t := Album.text("x_1.jpg"); ok("3 days ago, in the evening near" in t and n.brain.name in t, "a photo remembers", t); ok(Album.pick(["y.jpg", "x_1.jpg"]) == "x_1.jpg" and Album.text("y.jpg") == "", "looking back prefers another day with friends")
func v9_outdoor() -> void:      # horse, camp, own tent, climbing
	await street(); var O: Outdoors = main.outdoors; GameState.coins = 9000; var s: Fair.Site = main.fair.site("stable"); var c: Fair.Site = main.fair.site("camp"); ok(s != null and c != null, "a stable and a camp near the town", [s != null, c != null]); if s == null or c == null: return
	P.teleport(s.to_global(Vector3(0, 0.3, 4)), 0.0); await secs(0.5); var h := O.hire(s); ok(h != null and P.vehicle == h and GameState.coins == 8850, "the horse is hired and mounted")
	GameInput.virtual = {"forward": 1.0}; await secs(3.0); var trot := h.speed; GameInput.virtual = {"forward": 1.0, "sprint": 1.0}; await secs(3.0); var gal := h.speed; var tired := h.wind; GameInput.virtual = {}; ok(trot > 3.0 and trot < 5.0 and gal > 7.0, "trot and gallop", [trot, gal]); ok(P.rig.astride == 1.0 and absf(h.global_position.y - World.P.height(h.global_position.x, h.global_position.z)) < 0.6, "a leg on each side, hooves on the ground")
	await secs(3.0); ok(tired < 0.97 and h.wind > tired and h.speed < 0.5, "it gets its breath back and stands", [tired, h.wind, h.speed]); var hp := GameState.health; h.speed = 10.5; h._crash(Vector3.FORWARD); ok(h.speed == 0.0 and GameState.health == hp, "it refuses a wall, nobody is hurt"); P.leave_vehicle(); h.global_position = h.stable; P.teleport(h.stable + Vector3(3, 0, 0), 0); await secs(5.0); ok(O.horse == null and not is_instance_valid(h) and P.vehicle == null, "back in the stable")
	P.teleport(c.to_global(Vector3(5.0, 0.2, -2.6)), PI); await secs(0.4); O.start_climb(c); ok(O.climb.size() > 0 and O.climb.has("rope"), "on the rope"); var n := 0; O.climb.grip = 1.0
	for i in 600:
		if O.climb.is_empty() or O.climb.fall: break
		GameInput.virtual = {"forward": 1.0} if O.climb.grip > 0.35 or O.climb.holds[O.climb.at][2] <= 0.6 else {}; n += 1; await secs(0.1)
	GameInput.virtual = {}; ok(Outdoors.book().best > 8.0 and O.climb.is_empty(), "the bell on the top rings", [Outdoors.book().best, n]); await secs(0.5); ok(P.is_on_floor() and P.is_physics_processing(), "and you stand on the ground again")
	O.start_climb(c); for i in O.climb.holds.size(): if O.climb.holds[i][2] < 0.4 and O.climb.holds[i][1] > 4.0: O.climb.at = i
	O.climb.grip = 0.01; await secs(4.5); ok(O.climb.is_empty() and GameState.health >= hp, "no strength: the rope catches you", [O.climb.get("fall"), O.climb.get("grip"), P.global_position.y, GameState.health, hp, GameState.coins])
	O.sit_fire(c, Vector3(1.5, 0, 1.75)); await secs(1.0); ok(P.rig.sit == 1.0, "sitting by the fire", [P.rig.sit, main.life.busy.size(), O.climb.size()]); main.life._stop_busy(); GameState.hour = 21.0; var d := GameState.day; O.sleep(c.to_global(Vector3(-5.5, 0, -3)), 1.2); await secs(6.0); ok(GameState.day == d + 1 and GameState.energy > 0.95 and main.life.busy.is_empty(), "a night in the tent", [GameState.day - d, GameState.hour])
	Goods.give("tent"); var said := ""; for k in 60: if not GameState.more.has("camp"): var a := k * 0.7; P.teleport(c.position + Vector3(cos(a), 0, sin(a)) * (13 + k) + Vector3.UP * (World.P.height(c.position.x + cos(a) * (13 + k), c.position.z + sin(a) * (13 + k)) - c.position.y + 0.1), a); said = O.pitch(); if said == "": await secs(4.6)
	ok(GameState.more.has("camp") and Goods.count("tent") == 0 and is_instance_valid(O._tent), "your own tent stands", said); O.arrive(); ok(is_instance_valid(O._tent), "and is there when you come back"); O._pack(); await secs(3.0); ok(Goods.count("tent") == 1 and not GameState.more.has("camp"), "packed again")
func v9_trek_munnar() -> void: await v9_trek("munnar")
func v9_trek_ooty() -> void: await v9_trek("ooty")
func v9_trek(town := "") -> void:
	await street()
	if town != "":
		GameState.place = town; GameState.position = Vector3.ZERO; main._enter(); while main.state != 2 or World.P.id != town: await get_tree().process_frame
	var O: Outdoors = main.outdoors; var c: Fair.Site = main.fair.site("camp"); ok(c != null, "a camp here"); if c == null: return
	var t0 := Time.get_ticks_msec(); var o := O.trail(c.to_global(Vector3(2.6, 0, 4))); print("trail ms ", Time.get_ticks_msec() - t0, " points ", o.size(), " rise ", o[-1].y - o[0].y if o.size() else 0.0, " town ", World.P.id)
	if o.is_empty(): O.start_trek(c); ok(O.trek.is_empty(), "flat land: no trek is offered"); return
	var steep := 0.0; for i in o.size() - 1: steep = maxf(steep, absf(o[i + 1].y - o[i].y) / Vector2(o[i + 1].x - o[i].x, o[i + 1].z - o[i].z).length())
	ok(steep < 1.3, "the path can be walked", steep); O.start_trek(c); ok(O.trek.size() > 0 and main.way.size() > 5, "flags and way")
	for p in O.trek.pts.duplicate(): P.teleport(p + Vector3(0, 0.3, 0), 0); await secs(0.7)
	ok(Outdoors.book().tops.has(World.P.id) and O.trek.is_empty(), "the top is reached and written down", Outdoors.book().tops)
