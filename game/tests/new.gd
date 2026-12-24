extends "res://tests/smoke.gd"
## Tests of the systems of version 0.9, each on its own. Run: godot --headless --fixed-fps 60 --path game -- --script=new --part=arms
func npc(p: Vector3, job := "worker", temper := 0.3, brave := 0.5) -> Npc:
	var b := Brain.make(randi() & 0xffffff, World.P.head.state, job); b.temper = temper; b.brave = brave; return main.force.step_out(b, near(p, 0.1))
func play_out(off := -1.0) -> void:
	for i in 900:
		if not main.play.on: return
		if main.play._wait <= 0: main.play.hit((main.play.zone.x + main.play.zone.y) / 2)
		await secs(0.1)
	main.play.stop()
func street() -> void: await at(road.p, road.yaw); main.cam.yaw = road.yaw + PI; main.cam.pitch = -0.05; main.traffic.law.clear(); GameState.health = 100
func v9_arms() -> void:
	Settings.v.npcs = 24; await street(); GameState.coins = 200000; Goods.give("pistol"); Goods.give("ammo_9"); main.arms.take("pistol"); ok(main.arms.drawn(), "pistol in the hand"); main.arms.start_reload(); await secs(2.5); ok(main.arms.mag() > 0, "loaded", main.arms.mag())
	var n := npc(road.p + road.d * 7.0); await secs(0.3); var m0: int = main.arms.mag(); GameInput.virtual = {"aim": 1.0}; await secs(0.6)
	for i in 14:
		if n.dead or n.state == "down": break
		else: await tap("punch"); await secs(0.35)
	GameInput.virtual = {}; ok(main.arms.mag() < m0, "rounds are used", "%d of %d" % [main.arms.mag(), m0]); ok(n.dead or n.state == "down" or n.health < 100, "the shots hit", n.health); if not n.dead: n.die(P, road.d)
	await secs(1.0); ok(n.dead and main.traffic.law.stars() == 1, "one dead: one star", main.traffic.law.stars())
	var c := GameState.coins; P.teleport(n.global_position + road.d * -0.9, road.yaw); await secs(0.3); ok(n.prompt().begins_with("Search"), "a body can be searched", n.prompt()); n.interact(P); await secs(0.2); ok(GameState.coins > c, "loot", GameState.coins - c); var c2 := GameState.coins; n.interact(P); await secs(0.2); ok(GameState.coins == c2, "only once")
	for i in 5: var q := npc(road.p + road.d * (4.0 + i)); await secs(0.1); q.die(P, road.d)
	ok(main.traffic.law.stars() >= 2, "more than five dead: more stars", main.traffic.law.stars()); for i in 5: var q := npc(road.p + road.d * (4.0 + i)); await secs(0.1); q.die(P, road.d)
	ok(main.traffic.law.stars() == 3, "ten dead: three stars", main.traffic.law.stars()); GameState.health = 100; Goods.give("vest"); Goods.use("vest", P); P._hurt = 0; P.damage(20); ok(GameState.health > 88, "the vest takes most of it", GameState.health)
func v9_force() -> void:
	Settings.v.traffic = 0; await street(); var L: Law = main.traffic.law; for i in 11: L.add("kill", true)
	L.report(); ok(L.stars() == 3, "three stars", L.stars()); GameState.health = 100; var kinds := {}; var air := false; var shot := false
	for i in 45:
		await secs(1.0); for u in main.force.units: kinds[u.kind] = 1
		if main.force.heli: air = true
		if GameState.health < 99: shot = true; GameState.health = 100
		if L.stars() == 0: break
	ok(kinds.has("police") or kinds.has("police_bike"), "police vehicles come", kinds.keys()); ok(air, "a helicopter comes"); ok(shot or L.stars() == 0, "they shoot, or catch you", main.life.room != null)
	var f = main.force.burn(road.p + road.d * 20); ok(f != null and main.force.fires.size() == 1, "a fire burns"); L.clear(); main.force.clear(); ok(main.force.units.is_empty() and main.force.fires.is_empty(), "cleared")
func v9_custody() -> void:
	await street(); GameState.coins = 3000; Goods.give("country"); main.traffic.law.add("assault_police", true); main.traffic.law.report(); main.traffic.law.bust(P); await secs(0.6)
	var R: RoomsMore = main.life.room as RoomsMore; ok(R != null and R.kind == "station", "the police station"); ok(R and P.global_position.distance_to(R.position + R.cell) < 1.5, "inside the cell"); ok(GameState.coins < 3000, "a fine", GameState.coins); ok(Goods.count("country") == 0, "the gun is taken")
	var h := GameState.hour + GameState.day * 24.0; await _pick_("Wait for"); await secs(0.8); ok(GameState.hour + GameState.day * 24.0 > h + 1, "hours pass", GameState.hour); ok(main.traffic.law.stars() == 0, "free again"); main.life.go_out(); await secs(0.5); ok(main.life.room == null, "out of the door")
	var n := npc(P.global_position + Vector3(2, 0, 0)); n.brain.full = "Test Person"; main.force.hit_by(n); ok(main.force.can_complain(), "you can complain"); ok(main.force.complain(), "the police take the complaint"); for i in 70: await secs(1.0); if not is_instance_valid(n) or main.force.stats.nabbed > 0: break
	ok(main.force.stats.nabbed > 0, "they arrest that person", main.force.stats)
func _pick_(t: String) -> void:
	for i in main.life._dlg.size(): if str(main.life._dlg[i][0]).begins_with(t): await tap("opt%d" % (i + 1)); return
	ok(false, "answer on offer: " + t, main.life._dlg.map(func(q): return q[0]))
func v9_bag() -> void:
	await street(); GameState.coins = 5000; Goods.give("glucose_b", 2); Goods.give("lathi"); Goods.give("vest"); Goods.give("rodline"); Goods.give("f_mdosa"); main.bag.open(); ok(main.bag.on, "the bag opens"); var n := []
	for i in 6: main.bag.slot = i; main.bag.fill(); n.append(main.bag._items.size())
	ok(n[0] == 1 and n[1] == 1 and n[2] == 1 and n[3] >= 1 and n[4] == 1 and n[5] == 1, "six pockets, each with its things", n); main.bag.slot = 0; main.bag.turn(-1); ok(main.bag.slot == 5, "the wheel goes round"); GameState.hunger = 0.8; main.bag.slot = 1; main.bag.fill(); main.bag.use(); ok(not main.bag.on, "it closes to eat"); await secs(3.5); ok(GameState.hunger < 0.5, "the dosa fills you", GameState.hunger); ok(Goods.count("f_mdosa") == 0, "and is gone")
	main.bag.open(); main.bag.slot = 0; main.bag.fill(); main.bag.use(); ok(main.arms.id == "lathi", "takes the stick"); main.arms.take("")
	var bad := []; for id in Goods.ITEMS: if not (Goods.info(id).has("n") and Goods.info(id).has("slot")): bad.append(id)
	ok(bad.is_empty(), "every thing has a name and a place", "%d things, %d dishes" % [Goods.ITEMS.size(), GoodsMore.FOOD.size()])
func v9_garage() -> void:
	await street(); var G: Garage = main.garage; for k in ["hatch", "suv", "taxi", "police", "moped", "police_bike", "ambulance", "lorry", "fire_engine", "digger", "tractor", "pickup"]:
		var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, road.yaw), road.p + road.d * 4), Color(0.6, 0.1, 0.1)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.3); P.enter_vehicle(v); var a: Vector3 = v.global_position; await hold({"forward": 1.0}, 2.5); ok(v.global_position.distance_to(a) > 3.0, "drives: " + v.spec.name, "%.1f m" % v.global_position.distance_to(a)); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await secs(0.1); P.teleport(road.p, road.yaw)
	var v := Vehicle.make("hatch", Transform3D(Basis(Vector3.UP, road.yaw), road.p + road.d * 4), Color(0.6, 0.1, 0.1)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.3)
	for n in ["door_fl", "door_fr", "door_rl", "door_rr", "hood", "boot"]: G.toggle(v, n); ok(G.open_(v, n), "opens " + n)
	G.close_all(v); var S := Garage.state(v); G.flat(v, 0); ok(S.tyres[0] <= 0 and absf(G.pull(v)) > 0, "a flat tyre pulls the wheel", G.pull(v)); var s0 := G.strength(v); G.dent(v, 14); ok(S.body < 100, "a crash dents it", S.body); ok(v.has_meta("mats"), "and it shows"); G.service(v); await secs(0.2); ok(main.life.asking(), "the workshop makes an offer"); main.life.close(); ok(Garage.plate(v).length() > 6, "a number plate", Garage.plate(v)); ok(s0 <= 1.0, "strength", s0)
func v9_journey() -> void:
	Settings.v["rides"] = true; await street(); GameState.coins = 9000; var L: Life = main.life; var T := L.facilities("hospital"); if T.is_empty(): T = L.facilities("food")
	main.journey.town(T[0], 10, 0.2, "bus"); await secs(0.6); ok(main.journey.on and L.room.kind == "bus", "inside a town bus"); var seat := []; for q in L.room.spots: if q[1] == "ride_seat": seat = q; break
	ok(seat.size() > 0, "a free seat"); main.journey.use(seat); await secs(0.5); ok(L.busy.has("ride") and P.rig.sit > 0.5, "you sit"); for i in 30: await secs(0.5); if L.asking(): break
	ok(L.asking(), "the conductor comes"); var c := GameState.coins; await _pick_("One ticket"); await secs(0.3); ok(GameState.coins == c - 10 and main.journey.paid, "you pay ten rupees", c - GameState.coins); for i in 100:
		if not main.journey.on: break
		await secs(0.6); if L.asking(): L.close()
	ok(not main.journey.on and L.room == null, "and arrive"); ok(P.global_position.distance_to(Life.front(T[0])) < 12, "at the right door", P.global_position.distance_to(Life.front(T[0])))
	for k in ["GEN", "SL", "3A", "2A", "1A"]:
		var done := [false]; main.journey._begin("coach", "Test", 100, 40.0, k, true, func(): done[0] = true); await secs(0.5); var b := []; for q in L.room.spots: if q[1] == "berth": b = q; break
		ok(L.room.kind == "coach" and (b.size() > 0) == (k != "GEN"), "a coach, class " + k, L.room.spots.size())
		if b.size() > 0: main.journey.use(b); await secs(0.3); main.journey.t = 39.0; await secs(2.0); ok(done[0], "arrives lying down")
		else: main.journey.stop(); L.go_out()
	main.journey._begin("plane", "Test", 100, 40.0, "ECO", true, func(): pass); await secs(32.0); ok(L.room.kind == "plane", "inside a plane"); ok(main.journey.checked, "the crew speaks", main.journey.log_); main.journey.stop(); L.go_out()
func v9_speak() -> void:
	await street(); var n := npc(road.p + road.d * 1.4, "clerk", 0.2, 0.4); n.brain.name = "Kavya"; n.brain.full = "Kavya R"; n.brain.look = "woman_kurta"; await secs(0.3); var b := n.brain
	var say := func(t: String) -> String: return Reply.answer(b, t)[0]
	for q in [["What is your name?", "name", "Kavya"], ["my name is Raj", "", "Raj"], ["how old are you", "age", ""], ["enna velai panringa", "job", "clerk"], ["Do you know a good place to eat dosa", "food", ""], ["what is 5 and why", "", ""], ["you are an idiot", "insult", ""], ["sorry", "sorry", ""], ["are you a robot?", "robot", ""], ["tell me a joke", "joke", ""], ["how is the weather", "weather", ""], ["who won the match yesterday", "cricket", ""]]:
		var a: String = say.call(q[0]); ok((q[1] == "" or Reply.intent(q[0]) == q[1]) and a != "" and (q[2] == "" or a.contains(q[2])), "\"%s\"" % q[0], "[%s] %s" % [Reply.intent(q[0]), a])
	b.opinion = 0.5; ok(say.call("do you remember me?").contains("Raj") or say.call("who am i").contains("Raj"), "remembers your name", Reply.memory(b).facts); main.converse(n); await secs(0.2); var A: Array = main._asks(n); ok(A.size() >= 7, "seven things to say", A.map(func(q): return q[0])); await tap("opt6"); await secs(0.2); ok(main.hud._you.visible, "your own words are shown", main.hud._you.text)
	b.opinion = 0.9; Reply.befriend(b); ok(Reply.memory(b).get("friend", false), "friends"); Reply.number(b); ok(Reply.contacts().size() == 1 or not Reply.memory(b).get("phone", false), "their number is saved", Reply.contacts()); await tap("opt7"); await secs(0.2); ok(main.typing.on, "a line to type in"); main.typing.send("What is your dream?"); await secs(0.3); ok(main.partner == n and main.hud._line.text != "", "they answer what you typed", main.hud._line.text); main.end_talk()
	if Reply.contacts().size() > 0: main.phone.open(); main.phone.show_app("call"); main.phone._ring(Reply.contacts()[0]); ok(main.phone.app == "call", "you can call them"); for a in ["wall", "news", "me"]: main.phone.show_app(a); ok(main.phone._page.get_child_count() > 1, "phone page: " + a)
	main.phone.close(); main.save(); var m := GameState.more.duplicate(true); GameState.more = {}; GameState.load_game(); ok(GameState.more.get("name", "") == "Raj" and GameState.more.minds.size() > 0, "all of it is saved")
func v9_play() -> void:
	await street(); GameState.coins = 9000; GameState.energy = 1.0; var L: Life = main.life
	for t in ["gym", "games", "club", "radio", "workshop", "gang", "arms", "police", "fire", "office"]:
		var f := L.nearest(t, P.global_position); if f.is_empty(): ok(false, "there is a place: " + t); continue
		L.go_in(f); await secs(0.4); ok(L.room != null, "inside: " + Life.title(f), L.room.kind if L.room else ""); var todo := []
		if L.room: for q in L.room.spots: if Play.GAMES.has(q[1]) and not q[1] in todo: todo.append(q[1]); GameState.energy = 1; main.play.begin(q[1], q); await secs(0.2); await play_out()
		if L.room: ok(not main.play.on, "played there", L.room.spots.map(func(q): return q[1])); L._counter(f); ok(L.asking() or main.store.on or f.t in ["fire"], "somebody serves you"); main.store.close(); L.close(); L.go_out()
		await secs(0.3)
	var f := L.nearest("food", P.global_position); L.go_in(f); await secs(0.3); GameState.hunger = 0.9; L._counter(f); ok(L.asking(), "a menu card"); main.play.dishes(f, "tiffin"); ok(L._dlg.size() >= 4, "dishes on offer", L._dlg.map(func(q): return q[0])); main.play.order(f, GoodsMore.FOOD[3]); await secs(8.0); ok(GameState.hunger < 0.6, "you eat at the table", GameState.hunger); L.go_out()
func v9_career() -> void:
	await street(); var L: Life = main.life; var W: Career = main.work; var f := L.nearest("office", P.global_position); L.go_in(f); await secs(0.3); GameState.outfit = 1; W.interview(f, "engineer"); for i in 3: for j in L._dlg.size(): if L._dlg[j][0] == W._q[W._n - 1][1]: L._dlg[j][1].call(); break
	ok(W.post().size() > 0, "hired as an engineer", W.post()); L.close(); GameState.hour = 9.5; W.work(f); await secs(0.2); ok(main.play.on, "at the desk"); await play_out()
	ok(GameState.bank.balance > 0 and int(W.post().days) == 1, "a day's pay", GameState.bank.balance); L.go_out(); await secs(0.2)
	main.heist.start("carry"); ok(P.carrying and main.heist.job.size() > 0, "a job from the gang"); P.teleport(near(main.heist.job.to), 0); await secs(0.6); ok(main.heist.trust() == 1, "delivered", GameState.coins); GameState.more["gang"] = 3; main.heist.begin_heist(); ok(main.heist.plan.size() > 0, "a heist is planned", main.heist.plan.get("step", -1)); main.heist.drop("")
func v9_fair() -> void:
	await street(); var F: Fair = main.fair; ok(F.sites.size() >= 3, "open-air places", F.sites.map(func(s): return "%s %dm" % [s.kind, int(s.position.distance_to(main.spawn_point()))]))
	for s0 in F.sites: var s: Node3D = s0; await at(near(s.global_position + Vector3(0, 0, s.r * 0.5))); await secs(0.6); var sp := s.get_children().filter(func(c): return c is Fair.Spot); ok(sp.size() > 0 and s.visible and s.folk.size() > 0, "life at the " + s.kind, "%d people, %d animals" % [s.folk.size(), s.beasts.size()])
	var s := F.site("farm")
	if s:
		Fair.field().st = 0; Goods.give("seeds"); await at(near(s.global_position + Vector3(3, 0, -3))); F._field_work(); await play_out()
		ok(int(Fair.field().st) == 1, "sown"); GameState.day += 1; F.new_day(); GameState.day += 1; F.new_day(); ok(int(Fair.field().st) == 3, "ripe after two days", Fair.field()); F._field_work(); await play_out()
		ok(Goods.count("rice") > 0, "harvest", Goods.count("rice"))
	await street(); ok(F.start_parade(), "a procession"); var a: Vector3 = F.parade.car.global_position; await secs(4); ok(F.parade.size() > 0 and F.parade.car.global_position.distance_to(a) > 1.5, "it walks"); ok(F.road_works(), "road works"); F.power(false); ok(F.cut, "power cut"); F.power(true); F.fireworks(P.global_position); Weather.rain = 1.0; F.flood = 1.0; await secs(0.5); ok(F._water.visible, "water in the low street"); Weather.rain = 0.0
func v9_self() -> void:
	await street(); var B := Body.book(); main.body.hours(24 * 6); await secs(1.2); ok(B.beard > 0.5 and B.teeth < 0.1, "six days: a beard, bad teeth", main.body.state()); main.body.shave(); ok(B.beard == 0, "shaved"); main.body.wash(); ok(B.dirt == 0, "washed"); var f: float = B.fit; main.body.train(0.1); ok(B.fit > f, "stronger"); main.body.hurt(30); ok(main.body.slow() < 0.8, "limping")
	var X := Profiles.file; Profiles.file = "user://profiles_test.json"; DirAccess.remove_absolute(Profiles.file); ok(Profiles.create("Asha", "1234") == "", "a new player"); var p1: String = GameState.PATH; ok(Profiles.create("Asha", "") != "", "no second one of that name"); ok(Profiles.create("Ravi", "") == "" and GameState.PATH != p1, "an own saved game", GameState.PATH); ok(Profiles.login("Asha", "9999") != "" and Profiles.login("asha", "1234") == "", "the PIN counts"); Profiles.logout(); ok(GameState.PATH == "user://save.json", "the guest keeps the old save"); DirAccess.remove_absolute(Profiles.file); Profiles.file = X; Profiles.use()
func v9_beasts() -> void:
	await street(); var M: Pets = main.pets; for k in Animal.KINDS: var b := M.add_stray(k, near(road.p + road.d * 5)); await secs(0.3); ok(is_instance_valid(b) and b.title() != "", "animal: " + k, b.title()); b.hurt(P, 10); await secs(0.2); M.strays.erase(b); b.queue_free()
	Settings.v["attacks"] = true; var d := M.add_stray("buffalo", near(road.p + road.d * 6)); GameState.health = 100; d.angry = 9.0; for i in 10: await secs(0.6); if GameState.health < 95: break
	ok(GameState.health < 95, "a buffalo can hurt", GameState.health); Settings.v["attacks"] = false
