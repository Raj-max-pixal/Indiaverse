extends "res://tests/new.gd"
## The points the player reported on 25 December 2026.
func v9_cars() -> void: await _drive(12.0)
func v9_carsn() -> void: await _drive(23.0)
func _drive(h: float) -> void:
	Settings.v.traffic = 14; Settings.v.npcs = 20; await street(); main.sky.running = false; GameState.hour = h; main.sky.update(); await secs(20.0); var T: Traffic = main.traffic; var way := {}; var here := {}; var slow := 0.0; var all := 0.0
	for i in 90:
		await secs(0.5)
		for c in T.cars:
			var id := c.get_instance_id(); if here.has(id): way[id] = way.get(id, 0.0) + here[id].distance_to(c.global_position)
			all += 1; slow += float(c.speed < 0.3); here[id] = c.global_position
	print("NOTE cars ", T.cars.size(), " standing share ", slow / maxf(1, all), " metres ", way.values().map(func(x): return int(x)))
	for c in T.cars: print("NOTE ", c.kind, " v ", snappedf(c.speed, 0.1), " gap ", snappedf(c._gap, 0.1), " halted ", snappedf(c.halted, 0.1), " red ", c.waiting, " stuck ", snappedf(c.stuck, 0.1), " wreck ", c.wrecked, " far ", int(c.global_position.distance_to(main.player.global_position)))
	ok(T.cars.size() >= 8, "cars at %d o'clock" % int(h), T.cars.size()); ok(slow / maxf(1, all) < 0.45, "they drive", slow / maxf(1, all))
func _bike(k := "bike") -> Vehicle:
	await street(); GameState.health = 100; P._hurt = 0; var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color.RED); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(0.3); return v
func v9_falls() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0
	for q in [[5.0, false, 0.0], [8.0, false, 0.0], [11.0, true, 4.5], [22.0, true, 14.0]]:
		var v: Vehicle = await _bike(); var f := Vector3(sin(v.rotation.y), 0, cos(v.rotation.y)); v.speed = 0.0; v._hurt_by(q[0], f * q[0]); await secs(0.2)
		ok((P.vehicle == null) == q[1], "blow of %.0f m/s: %s" % [q[0], "falls" if q[1] else "stays on"])
		if q[1]:
			for i in 60: if P.rig.rag: await secs(0.1)
			var d := P.global_position.distance_to(v.global_position); ok(d < q[2], "lands %.1f m away" % d, q[2]); ok(P.rig.rag == null, "is up again")
			if d < 4.0:
				P.teleport(v.to_global(Vector3(1.4, 0.2, 0)), 0.0); await secs(0.3); await tap("vehicle"); await secs(0.8); ok(P.vehicle == v and v.tipped == 0.0, "one press of F: upright and in")
				await hold({"forward": 1.0}, 2.0); ok(v.speed > 3.0, "and it drives", v.speed)
		P.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await secs(0.2)
	# F while still lying
	var w: Vehicle = await _bike(); w._hurt_by(11.0, Vector3(sin(w.rotation.y), 0, cos(w.rotation.y)) * 11.0); await secs(0.9); await tap("vehicle"); await secs(0.6); if not P.vehicle: await tap("vehicle"); await secs(0.6)
	ok(P.vehicle == w and P.rig.rag == null and P.rig.visible and not P.rig.top_level, "F right after the fall", [P.vehicle, P.rig.rag])
func v9_lamp() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var W: Wreck = main.wreck
	for k in ["bike", "hatch"]:
		var got := false; var tries := 0; var info := []
		for n in main.world.chunks.values():
			if got or tries > 7: break
			for m in n.get_children():
				if got or tries > 7: break
				if not m.has_meta("tree") or m.get_meta("tree") != "lamp": continue
				for t in m.get_meta("at"):
					if t.y < -500: continue
					var p: Vector3 = n.position + t; if p.distance_to(P.global_position) > 160: continue
					var b := World.P.nearest(p, 9, 3); if b[0] < 0: continue
					tries += 1; var c: Vector3 = World.P.along(b[0], b[1])[0]; var d := (p - c) * Vector3(1, 0, 1); d = d.normalized(); var from := p - d * 4.0; from.y = World.ground(from) + 0.1; await at(from, atan2(d.x, d.z))
					var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), from)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); v.speed = 12.0; v.last_hit = {}; await secs(0.8); info = [v.last_hit, P.vehicle == v]; if v.last_hit.get("broke", false): got = true
					P.rig.rag = P.rig.rag; if P.vehicle: P.leave_vehicle()
					await secs(1.0 if not got else 3.0); main.vehicles.erase(v); v.queue_free(); break
		ok(got, "%s at 43 km/h: the street light breaks" % k, info); ok(W._live.any(func(b): return is_instance_valid(b) and b.mass > 50 and absf(b.global_basis.y.y) < 0.5), "and lies down"); ok(info[1], "the driver stays in or on", info)
func v9_seats() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0
	for k in ["bike", "scooter", "hatch", "auto", "bus"]:
		GameState.pets = [{"kind": "dog", "coat": 1, "name": "Mani", "love": 1.0, "fed": 1.0}]; await street(); main.pets.take(0); main.pets.mine.beside(); var m := Deeds.Mate.make(P, "man_shirt", {}, 1.0); main.add_child(m); m.put(P.global_position + Vector3(1, 0, 1)); await secs(0.3)
		var v: Vehicle = await _bike(k); await secs(0.6); ok(m.ride == v and m.rig.get_parent() == v, k + ": the person gets in"); ok(main.pets.mine.ride == v, k + ": the dog gets in"); ok(Seats.used(v).size() == 2, "two places", Seats.used(v))
		if k != "bus": ok(m.rig.visible and main.pets.mine.rig.is_visible_in_tree() and m.rig.position.distance_to(P.rig.position - Vector3.ZERO) > 0.3, "seen", [m.rig.position, main.pets.mine.rig.position])
		await hold({"forward": 1.0}, 4.0); ok(m.rig.global_position.distance_to(v.global_position) < 6 and v.global_position.distance_to(road.p) > 3, "they stay in while it drives"); P.leave_vehicle(); await secs(0.5); ok(m.ride == null and m.rig.get_parent() == m and m.global_position.distance_to(P.global_position) < 6, "the person gets out"); ok(main.pets.mine.rig.get_parent() == main.pets.mine and main.pets.mine.is_visible_in_tree(), "the dog gets out")
		m.queue_free(); main.vehicles.erase(v); v.queue_free(); await secs(0.2)
	# a passenger who pays
	Settings.v.npcs = 10; var v2: Vehicle = await _bike("hatch"); main.tasks.duty = true; var T: Tasks = main.tasks
	for i in 200:
		if T.job.get("k", "") == "fare": break
		T._next = 0.0; await secs(0.1)
	ok(T.job.get("k", "") == "fare", "somebody waves"); var n: Npc = T._body(); v2.speed = 0; v2.global_position = n.global_position + Vector3(2.5, 0, 0); await secs(1.0); ok(is_instance_valid(T._rider) and T._rider.get_parent() == v2 and T._rider.visible, "sits in the car", T.job.keys()); if is_instance_valid(T._rider): ok(T._rider.position.x > 0.2, "on the seat beside you", T._rider.position)
func v9_drinks() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 9000; var B: Dictionary = Living.book(); var bad := []
	for k in ["tea", "stall", "shop"]: B.thirst = 0.8; main._buy(main._offer([k, Vector3.ZERO, 0.0])); if B.thirst > 0.7: bad.append(k)
	ok(bad.is_empty(), "stalls fill the water bar", bad); bad = []
	for id in Goods.ids("drink") + ["water", "juice", "cola", "milk", "coconut", "ors", "capp", "cold_c"]: if Goods.info(id).is_empty(): continue
	for id in Goods.ids("drink") + ["water", "juice", "cola", "milk", "coconut", "ors", "capp", "cold_c"]:
		if Goods.info(id).is_empty(): continue
		B.thirst = 0.8; main.store.open(["drink"], "t"); main.store._pick(id); if B.thirst > 0.55: bad.append([id, B.thirst])
		B.thirst = 0.8; Goods.give(id); Goods.use(id, P); if B.thirst > 0.55: bad.append(["bag", id, B.thirst])
	main.store.close(); ok(bad.is_empty(), "every drink from a shop and from the bag", bad)
func v9_stalls() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 3.0; var kinds := {}; var bad := []; var n := 0
	for q in World.spots:
		if not q[0] in ["shop", "trade"] or q.size() < 4 or kinds.has(q[3]) or n > 12: continue
		n += 1; await at(q[1] + Vector3.UP * 0.1, q[2]); await secs(0.3); if main.life.tick(): continue
		await tap("interact"); await secs(0.3); kinds[q[3]] = main.store.on; if not main.store.on: bad.append(q[3])
		elif main.store._list.get_child_count() < 2: bad.append([q[3], "empty"])
		main.store.close(); main.life.go_out(); await secs(0.1)
	ok(kinds.size() >= 4 and bad.is_empty(), "every shop front sells with E, at 3 in the night", [kinds, bad])
	for t in main.COUNTERS: for s in main.COUNTERS[t][1]: if Goods.ids(s).is_empty(): bad.append([t, s])
	ok(bad.is_empty(), "no empty shelves", bad)
	for id in ["hyderabad", "jaipur", "nagpur", "delhi"]:
		if not Place.index().has(id): continue
		await _open(id); var L: Array = get_tree().get_nodes_in_group("interactable").filter(func(s): return s is Fair.Spot and s.label in ["Spices", "Cloth", "Brass and gifts", "Fruit"]); if L.is_empty(): continue
		for s in L.slice(0, 4): await at(s.global_position + Vector3.UP * 0.1, 0.0); await secs(0.3); ok(main._near == s, id + ": near " + s.label, main._near); await tap("interact"); await secs(0.3); ok(main.store.on and main.store._list.get_child_count() > 1, "E opens " + s.label); main.store.close(); await secs(0.2)
		return
	ok(false, "no bazaar found")
func v9_soft() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var top := {}
	for k in ["bike", "hatch", "suv"]:
		var v: Vehicle = await _bike(k); top[k] = []
		for g in ["road", "grass", "sand"]: main.garage.off_road = g != "road"; v.soft_ = 1.0 if g == "road" else {"bike": 0.6, "hatch": 0.6, "suv": 0.82}[k] if g == "grass" else {"bike": 0.3, "hatch": 0.4, "suv": 0.62}[k]; v.speed = v.spec.top; v.global_position = road.p; top[k].append(v.soft_)
		P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
	await _open("chennai"); for q in World.spots: if q[0] == "wade": await at(q[1] + Sea.out(q[1]) * -14.0 + Vector3.UP * 0.3); break
	var w := Vehicle.make("bike", Transform3D(Basis(), P.global_position)); main.add_child(w); main.vehicles.append(w); P.enter_vehicle(w); var o := Sea.out(w.global_position); w.rotation.y = atan2(o.z, -o.x); w.speed = 20.0; await secs(0.6); var early := w.speed; await hold({"forward": 1.0}, 2.5); print("NOTE sand ", Cabin.ground(w, main.garage.off_road), " ", early, " ", w.speed, " off ", main.garage.off_road, " soft ", w.soft_); ok(main.garage.off_road and w.speed < w.spec.top * 0.45, "sand holds the bike", w.speed)
func v9_busjob() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0
	for id in ["chennai", "madurai", "hampi"]:
		await _open(id); var L: Life = main.life; var f := L.facilities("bus"); if f.is_empty(): print("NOTE no bus stand in ", id); continue
		GameState.shifts = 0; GameState.energy = 1.0; await at(Life.front(f[0]), f[0].yaw); L.go_in(f[0]); await secs(1.0); ok(L.job_here("bus").has("bus"), id + ": the stand has the job"); L.start_job("bus", f[0]); await secs(1.5); var v := P.vehicle
		ok(v != null and v.kind == "bus", id + ": you sit in the bus", [v, L.shift.keys()]); if v == null: continue
		ok(L.shift.get("pts", []).size() >= 3, "stops", L.shift.get("pts", []).size()); var p0 := v.global_position; await hold({"forward": 1.0}, 3.0); ok(v.global_position.distance_to(p0) > 4.0, "it drives", v.global_position.distance_to(p0))
		var money: int = GameState.bank.balance; var n: int = L.shift.pts.size()
		for i in n:
			if L.shift.is_empty(): break
			var b: Vector3 = L.shift.beam; v.global_position = Vector3(b.x, World.ground(b + Vector3.UP) + 0.1, b.z); v.speed = 0; var seen: int = L.shift.i; for k in 60: if not L.shift.is_empty() and int(L.shift.i) == seen: v.speed = 0; await secs(0.25)
			if i == 1: ok(main.busrun.on_board > 0, "passengers on board", main.busrun.on_board)
		ok(L.shift.is_empty() and GameState.bank.balance > money, "all stops done, paid", [L.shift.get("i"), GameState.bank.balance - money])
func v9_nav() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; for f in main.life.facilities("hospital") + main.life.facilities("grocery"): pass
	var N: Compass = main.nav; P.teleport(main.spawn_point()); await secs(1.0)
	for q in [["hospital", ["hospital"]], ["Hospit", ["hospital"]], ["petrol", ["fuel"]], ["food", ["food"]], ["atm", ["atm", "bank"]], ["grocery", ["grocery"]], ["temple", ["temple"]], ["beach", ["beach"]], ["bus", ["bus", "stop"]], ["house", ["home"]], ["police", ["police"]], ["market", ["market", "grocery", "vegetables", "fishmarket"]]]:
		var r := N.find(q[0]); ok(r.size() > 0 and r.any(func(x): return x[0] in q[1]) or not N.places().any(func(x): return x[0] in q[1]), "search '%s' finds it" % q[0], r.slice(0, 2)); if r.size() > 1: ok(r[0][3] <= r[-1][3] + 700, "nearest first")
	var far: Array = N.places().filter(func(q): return N._flat(P.global_position, q[2]) > 180 and World.P.route(P.global_position, q[2]).size() > 4); var g: Array = far[0]; ok(N.go(g[2], g[1]), "a way to " + g[1]); await secs(0.8); ok(main.way.size() > 1 and N._card.visible and N.left > 100, "line and card", [main.way.size(), N.left]); ok(GameState.pin != Vector2.INF, "red pin stands")
	var l0 := N.left; var mid: Vector3 = main.way[mini(4, main.way.size() - 2)]; P.teleport(mid + Vector3.UP * 0.3); await secs(0.8); ok(N.left < l0 and N._flat(main.way[0], P.global_position) < 6, "the line gets shorter behind you", [l0, N.left]); print("NOTE ", N.turn, " ", N.turn_in, " ", Compass.time(N.mins))
	var side: Vector3 = World.P.along(World.P.nearest(mid + Vector3(90, 0, 90), 8, 6)[0], 3.0)[0]; P.teleport(side + Vector3.UP * 0.3); await secs(3.0); ok(main.way.size() < 2 or N._flat(main.way[0], P.global_position) < 34, "a new way after leaving it", main.way.size())
	P.teleport(Vector3(g[2].x, World.ground(g[2]) + 0.2, g[2].z)); await secs(1.2); ok(main.way.size() == 0 and GameState.pin == Vector2.INF and not N._card.visible and not N.on(), "there: line and pin are gone", [main.way.size(), GameState.pin, N._flat(P.global_position, g[2])])
	# in a car, stopping on the street before it
	var h: Array = far[-1]; var v: Vehicle = await _bike("hatch"); ok(N.go(h[2], h[1]), "and by car to " + h[1]); await secs(0.4); v.global_position = main.way[-1] + Vector3.UP * 0.3; v.speed = 0; await secs(1.2); ok(main.way.size() == 0 and GameState.pin == Vector2.INF, "gone as well"); P.leave_vehicle(); await secs(0.3)
	# somebody's directions
	main.way = World.P.route(P.global_position, far[0][2]); await secs(0.6); ok(N.on() and N._card.visible, "a way told by a person is led too"); N.stop(); await secs(0.4); ok(not N._card.visible, "stopped")
	main.pause(); main.menu.open("map"); await get_tree().process_frame; main.menu._search("hospital"); var t: Array = main.menu._side.get_children().filter(func(b): return b is Button); ok(t.size() > 0 and t[0].text.to_lower().contains("hospital") and t[0].icon != null, "menu search shows hospitals first", t.map(func(b): return b.text).slice(0, 3)); t[0].pressed.emit(); await get_tree().process_frame; t = main.menu._side.get_children().filter(func(b): return b is Button and b.text.begins_with("Directions")); ok(t.size() == 1, "button Directions"); t[0].pressed.emit(); await secs(0.5); ok(main.state == main.PLAY and main.way.size() > 1, "the way starts")
	var hosp: Array = N.find("hospital"); P.teleport(Vector3(hosp[0][2].x, World.ground(hosp[0][2]) + 0.2, hosp[0][2].z)); await secs(1.2); ok(N._signs.any(func(s): return s.visible and s.texture == Signs.plate("hospital")), "a picture sign above the hospital")
func v9_pets13() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 900; var W: Pets = main.pets; W.clear(); var s := W.add_stray("dog", road.p + road.d * 1.2); s.wait = 60; await secs(0.4); await tap("pet"); ok(main.life.asking() and main.life._dlg.any(func(q): return str(q[0]).begins_with("Biscuits")), "N speaks to a street dog"); main.life.close(); W.adopt(s); await secs(1.0)
	ok(main._near != s, "your own pet is not on E any more"); await tap("pet"); ok(main.life.asking(), "N opens your pet"); main.life.close(); ok("petfood" in Goods.ids("grocery"), "the grocery has pet food"); main.store.open(["grocery"], "Test Stores"); main.store._pick("petfood"); main.store.close(); ok(Goods.count("petfood") == 8, "bought eight meals", Goods.count("petfood")); await secs(1.6); ok(main.life.asking() and main.life._dlg.size() == 5, "the shop asks for stars"); await tap("opt1"); ok(Rate.of("Test Stores") == 5.0, "five stars given", Rate.of("Test Stores"))
	s.own.fed = 0.1; await tap("pet"); await _answer("Give pet food"); ok(s.own.fed == 1.0 and Goods.count("petfood") == 7, "fed from the bag"); GameState.pets.append({"kind": "cat", "coat": 2, "name": "Meenu", "love": 1.0, "fed": 0.1}); var L: Life = main.life
	for f in L.homes():
		GameState.home = {}; GameState.coins = 99999; L._take_home(f, false, int(f.rent)); await at(Life.front(f), f.yaw); L.go_in(f); await secs(1.2); var q: Array = L.room.spots.filter(func(x): return x[1] == "pet_corner"); ok(q.size() == 1, "%s: a corner for the pet" % f.get("rk", "home"), L.room.kind); if q.is_empty(): continue
		P.teleport(L.room.position + q[0][0] + Vector3.UP * 0.1, 0.0); await secs(0.4); ok(P.global_position.distance_to(L.room.position + q[0][0]) < 0.8, "you can stand there", P.global_position - L.room.position); GameState.pets[1].fed = 0.1; GameState.more["petbowl"] = 0.0; await tap("interact"); await _answer("Fill the bowl"); ok(PetCare.bowl() == 1.0 and GameState.pets[1].fed == 1.0, "bowl filled, all fed"); L.go_out(); await secs(0.4); if Goods.count("petfood") < 2: Goods.give("petfood")
func v9_rate() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 5000; var L: Life = main.life; L.cab(road.p + road.d * 6.0, 0.1, "Test"); await secs(1.8); ok(L.asking() and L._dlg[0][0].contains("★★★★★"), "the cab driver asks for five stars"); await tap("opt5"); ok(Rate.of("Cab") == 1.0, "one star is possible too"); L.cab(road.p, 0.1, "Test"); await secs(2.0); ok(not L.asking(), "not twice on one day")
	var c := GameState.coins; var tip: int = main.rate.ridden("Mani", 200, 0, 0.7); ok(tip == 36 and Rate.mine() == 5.0, "good drive, five stars and a tip", tip); tip = main.rate.ridden("Mani", 200, 4, 0.0); ok(tip == 0 and Rate.mine() < 4, "bad drive, few stars", Rate.mine()); ok(GameState.coins == c, "the tip comes with the fare")
	main._buy({"label": "x", "price": 20, "heal": 5, "name": "Sundal", "reply": "", "wet": 0.1}); await secs(1.8); ok(L.asking(), "the food stall asks"); P.teleport(road.p + road.d * 9, 0); await secs(0.5); ok(not L.asking(), "walking on closes it")
func v9_feast() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0
	for id in ["chennai", "madurai", "kochi"]:
		await _open(id); if main.fair.site("wedding"): break
	var s: Fair.Site = main.fair.site("wedding"); ok(s != null, "a wedding in town"); if not s: return
	GameState.hunger = 0.9; Living.book().thirst = 0.8; var c := GameState.coins; var sp: Array = s.get_children().filter(func(n): return n is Fair.Spot and n.label.begins_with("Sit down")); await at(sp[0].global_position + Vector3.UP * 0.1, 0); await secs(0.4); ok(main._near == sp[0], "the seat can be reached", main._near); await tap("interact"); await secs(0.5); ok(main.feast.on and P.rig.sit == 1.0, "you sit at the leaf"); for i in 9: await tap("interact"); await secs(0.3)
	await secs(0.5); ok(not main.feast.on and P.is_physics_processing() and GameState.hunger < 0.05 and Living.thirst() < 0.15 and GameState.coins == c, "all courses, full, and free", [main.feast.on, GameState.hunger, Living.thirst(), GameState.coins - c])
func v9_dealer() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 60000; var D: Shade = main.shade; D.dealer(); ok(main.life._dlg.any(func(q): return str(q[0]).begins_with("Buy")), "he sells too"); var L := D.stock(); ok(L.size() >= 4 and L.has("ammo_9"), "things on the table", L); D.buy_one("ammo_9"); ok(Goods.count("ammo_9") > 0 and D.cost("ammo_9") < 160, "cheap bullets", [Goods.count("ammo_9"), D.cost("ammo_9")]); D.buy_one("country"); ok(Goods.count("country") == 1, "a gun without a paper"); var c := GameState.coins; D.sell_one("country"); ok(Goods.count("country") == 0 and GameState.coins > c, "and he takes it back", GameState.coins - c); main.life.close()
	for q in [["ammo_9", 130], ["pistol", 5000], ["revolver", 6500], ["shotgun", 8500], ["rifle", 12500]]: ok(int(Goods.info(q[0]).p) <= q[1], "%s costs ₹%d" % [Goods.info(q[0]).n, Goods.info(q[0]).p])
func v9_sea13() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("chennai"); var S: SeaLife = main.sealife; GameState.more["fish"] = []; var sh := SeaLife.beach(Vector3.ZERO)
	var o := Sea.out(sh); var p := sh; for i in 60: if Sea.shore(p) < 14 or S.wet(p) < 1.6: p += o * 1.0
	P.teleport(Vector3(p.x, Sea.height(p) - 0.6, p.z), 0); await secs(3.0); print("NOTE sea ", sh, " p ", p, " me ", P.global_position, " shore ", Sea.shore(P.global_position), " wet ", S.wet(P.global_position), " h ", Sea.height(P.global_position), " g ", World.ground(P.global_position), " kind ", Sea.kind, " show ", S._show, " room ", main.life.room); var n := S.fish.filter(func(f): return f[0].visible).size(); ok(n > 10, "fish in the sea around you", n); ok(S.fish.filter(func(f): return f[0].visible).all(func(f): return f[0].global_position.y < Sea.height(f[0].global_position) + 0.9 and f[0].global_position.y > World.ground(f[0].global_position) - 0.1), "in the water, not in the sand")
	var got := false
	for i in 40:
		if S.catch_().size() > 0: got = true; break
		var f: Array = S.fish.filter(func(x): return x[0].visible)[0]; f[0].global_position = P.global_position + Vector3(0.6, 0.5, 0); S._miss = 0.0; await tap("interact"); await secs(0.2)
	ok(got, "one caught by hand", S.catch_()); Goods.give("net"); for k in 5: S.add(k)
	var b := sh; for i in 40: if SeaLife.edge(b, 8.0) < 9.0: b -= o * 1.0
	await at(Vector3(b.x, World.ground(b) + 0.2, b.z), atan2(o.x, o.z)); await secs(1.2); ok(S.offer().get("label", "").begins_with("Your catch"), "on the sand: your catch", S.offer()); GameState.hunger = 0.9; S.grill(); await secs(7.5); ok(GameState.hunger < 0.5, "grilled and eaten", GameState.hunger); await secs(3.5)
	var c := GameState.coins; var had := S.catch_().size(); S.sell(); await secs(40.0); ok(S.catch_().size() < had and GameState.coins > c, "people come and buy", [had, S.catch_().size(), GameState.coins - c]); S.pack(); ok(S.stall.is_empty(), "packed up")
func v9_morning13() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var n := 0
	for id in ["chennai", "munnar", "madurai"]:
		if not Place.index().has(id): continue
		GameState.hour = 6.0; await _open(id); var M: Morning = main.morning; if not is_instance_valid(M.site): print("NOTE no place in ", id); continue
		n += 1; GameState.hour = 6.0; var s: Node3D = M.site.get_children().filter(func(x): return x is Fair.Spot)[0]; await at(s.global_position + Vector3.UP * 0.1, 0); await secs(2.5); ok(M.folk.size() >= 6, id + ": people exercise at six", M.folk.size()); ok(main._near is Fair.Spot, "spot reached"); if n > 1: continue
		GameState.energy = 0.5; var e := GameState.energy; await tap("interact"); await _answer("Sun salutation"); await secs(10.0); ok(GameState.energy > e, "morning bonus", GameState.energy); GameState.hour = 14.0; await secs(2.0); ok(M.folk.is_empty(), "nobody at two")
	ok(n >= 2, "places with exercise", n)
func v9_towed() -> void:
	Settings.v.traffic = 7; Settings.v.npcs = 0; await street(); GameState.hour = 23.0; await secs(9.0); var T: Traffic = main.traffic; var n := T.cars.size(); ok(n >= 5, "seven cars at night", n)
	var c0: TrafficCar = T.cars[0]; c0.knock(Vector3(5, 0, 0), 0.2); ok(not c0.wrecked, "a small bump does not end the drive"); for c in T.cars: if c != c0: c.knock(Vector3(12, 0, 0), 0.5)
	ok(T.cars.filter(func(c): return c.wrecked).size() >= 4, "a big crash does"); await secs(8.0); ok(is_instance_valid(c0) and (c0.speed > 0.5 or c0.waiting), "the bumped one drives on", c0.speed if is_instance_valid(c0) else -1); await secs(20.0); var go := T.cars.filter(func(c): return not c.wrecked).size(); ok(go >= 5, "new cars came while the wrecks stood there", go); await secs(8.0); var left := T.cars.filter(func(c): return c.wrecked).size(); ok(left < 4, "wrecks out of sight are gone", left)
func v9_cart() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 90000; var V: Ventures = main.ventures; var s: Fair.Site = main.fair.site("cart"); ok(s != null, "a food cart in the town"); if not s: return
	await at(near(s.global_position + Vector3(0, 0, 2.2))); V.offer(); await _answer("I promise"); ok(Ventures.yours() and GameState.coins == 88200, "bought", GameState.coins); await secs(0.4); for r in Recipes.ALL: for id in r[1]: Goods.give(id)
	ok(V.dishes().size() > 0, "something to cook", V.dishes().size()); V.cook(V.dishes()[0]); await secs(0.3); ok(main.play.on, "at the stove"); await play_out(); var c := GameState.coins; ok(V._serve.size() > 0, "plates are ready", V._serve); await secs(24.0); ok(GameState.coins > c and Ventures.cart().plates > 2, "people eat and pay", [GameState.coins - c, Ventures.cart().plates])
	for i in 60: if V._serve.is_empty(): break
	Ventures.cart().plates = 200; V.grow(); ok(Ventures.level() == 1, "tables"); V.grow(); await secs(0.5); ok(Ventures.level() == 2, "a restaurant"); c = GameState.coins; GameState.day += 1; V.new_day(); ok(GameState.coins > c, "works without you", GameState.coins - c); main.save(); GameState.more = {}; GameState.load_game(); ok(Ventures.level() == 2 and main.fair.site("cart") != null, "saved")
func v9_shed() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 20000; var V: Ventures = main.ventures; var s: Fair.Site = main.fair.site("shed"); ok(s != null, "a shed with a cloth in it"); if not s: return
	await at(near(s.global_position + Vector3(0, 0, 2.4))); V.bike(); await _answer("I will try"); for i in 8: Ventures.shed().day = -1; if main.life.asking(): main.life.close()
	for i in 24:
		if Ventures.shed().own: break
		Ventures.shed().day = -1; V.bike(); await _answer("Do it"); await secs(0.3); if main.play.on: await play_out(); await secs(0.4)
		else: await secs(5.6)
	ok(Ventures.shed().own and GameState.garage.any(func(g): return g.get("old", false)), "eight steps, it runs and is yours", Ventures.shed())
func v9_flood() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("chennai"); var V: Ventures = main.ventures; main.fair.flood = 0.9; ok(V.start_rescue(), "three animals wait"); if V.stranded.is_empty(): return
	P.teleport(V.stranded[0][3] + Vector3.UP * 0.5, 0); await secs(4.0)
	for i in 3: var q: Array = V.stranded[i]; main.fair.flood = 0.9; P.teleport(q[2].global_position + Vector3.UP * 0.3, 0); await secs(2.0); ok(main._near == q[2], "reachable %d" % i, [main._near, P.global_position - q[2].global_position, P.vehicle, main.life.busy]); V.lift(q); ok(V.held != null and P.carrying, "carried"); await secs(0.3); P.teleport(V.man.global_position + Vector3(2.0, 0.4, 0), 0); await secs(0.4); V.hand()
	ok(V.saved == 3 and not P.carrying, "all three safe", V.saved)
func v9_wild() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("chennai"); var W: Wild = main.wild; GameState.hour = 21.5; var sh := SeaLife.beach(Vector3.ZERO); var o := Sea.out(sh); await at(near(sh - o * 12.0), atan2(o.x, o.z))
	for i in 60:
		if W.turtle and W.pod[0][0].visible: break
		W._look(P.global_position, true)
		await secs(0.5)
	print("NOTE hour ", GameState.hour, " shore ", Sea.shore(P.global_position), " side ", Sea.shore(P.global_position + o.cross(Vector3.UP) * 14.0), " q ", Sea.shore(P.global_position + o.cross(Vector3.UP) * 14.0 - o * 10.0), " out ", o, " ", Sea.out(P.global_position), " room ", main.life.room, " state ", main.state); ok(W.pod[0][0].visible, "dolphins far out"); var hi := -9.0; for i in 40: await secs(0.1); hi = maxf(hi, W.pod[0][0].global_position.y - Sea.height(W.pod[0][0].global_position))
	ok(hi > 0.5, "they jump", hi); ok(W.turtle != null, "a turtle on the night beach"); if W.turtle: await at(near(W.turtle.global_position + Vector3(1.0, 0, 0.6))); await secs(1.6); ok(W._spot.label != "", "watch her"); W._use(); await secs(7.0); ok(W.babies.size() > 0, "small ones run to the sea", W.babies.size()); await secs(3.0)
	GameState.hour = 11.0; await street(); await secs(4.0); var n := W.flies.filter(func(f): return f[0].visible).size(); print("NOTE butterflies in the street ", n); var g := Vector3.INF; var P0 := World.P; for i in 900: var q := Vector3(randf_range(-600, 600), 0, randf_range(-600, 600)); if P0.land_at(q.x, q.z) & 15 == 1 and not P0.on_road(q, 8) and not Arrive.inside(P0, q) and P0.height(q.x, q.z) > 1.0: g = q; break
	await at(near(g)); await secs(8.0); n = W.flies.filter(func(f): return f[0].visible).size(); ok(n >= 3, "butterflies over the grass", n)
func v9_croc() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var W: Wild = main.wild; var ids := Place.index().keys().filter(func(id): return absi(hash(id)) % 3 == 0 and FileAccess.file_exists(Place.path_of(id, ".sea"))); print("NOTE towns ", ids); var n := 0
	for id in ids:
		if W.croc or n > 3: break
		n += 1; await _open(id); print("NOTE ", id, " water ", Sea.kind, " croc ", W.croc)
	ok(W.croc != null, "a crocodile at some river"); if W.croc: var h := GameState.health; await at(W.croc.global_position + Vector3(1.6, 0.4, 0)); await secs(1.5); ok(GameState.health < h, "it is dangerous", GameState.health)
func v9_wetday() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 18.0; main.weather.set_rain(true, true); ok(Monsoon.wet(), "it rains"); var M: Monsoon = main.monsoon; var side: Vector3 = Vector3.UP.cross(road.d); await at(near(road.p + side * (World.P.ewidth(road.e) / 2 + 0.3))); await secs(0.5); ok(M.offer().get("label", "").begins_with("Fold"), "a paper boat at the kerb", M.offer())
	M.fold(); await secs(3.6); ok(M.boats.size() == 1, "it sails"); if M.boats.size() > 0: var a: Vector3 = M.boats[0][0].global_position; await secs(3.0); ok(M.boats[0][0].global_position.distance_to(a) > 2.0, "down the water", M.boats[0][0].global_position.distance_to(a))
	ok(Monsoon.stall({"label": "x"}).has("bajji"), "hot bajji"); main.weather.set_rain(false, true); ok(not Monsoon.stall({"label": "x"}).has("bajji"), "only when it rains")
func v9_shoot() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; for id in ["chennai", "madurai", "kochi"]:
		await _open(id); if main.fair.site("shoot"): break
	var S0: Shoot = main.shoot; var s: Fair.Site = main.fair.site("shoot"); ok(s != null, "a film set"); if not s: return
	await at(near(s.global_position + Vector3(2.0, 0, 3.9))); var c := GameState.coins; S0.ask(); await _answer("Yes! As extra"); ok(S0.take.get("k", -1) == 0, "action"); main.cam.yaw = P.heading + PI
	await hold({"forward": 1.0}, 1.0); for i in 14: if S0.take.size() > 0: main.cam.yaw = atan2(S0.take.to.x - P.global_position.x, S0.take.to.z - P.global_position.z) + PI; await hold({"forward": 1.0}, 0.7)
	ok(S0.take.is_empty() and GameState.coins == c + 400, "walked past, paid", [GameState.coins - c, S0.take]); S0.ask(); ok(main.life._dlg.size() == 1, "one film a day"); main.life.close()
	Shoot.book().done = 2; Shoot.book().day = -1; S0.start(1); ok(S0.take.get("k", -1) == 1 and P.vehicle != null, "the stunt", S0.take.keys()); if S0.take.size() > 0: S0.take.top = 70.0; await secs(0.5); P.vehicle.global_position = S0.take.to + Vector3.UP * 0.3; await secs(0.5); ok(GameState.coins == c + 2200, "stunt paid", GameState.coins - c)
	if P.vehicle: P.vehicle.speed = 0; P.leave_vehicle()
	Shoot.book().done = 5; Shoot.book().day = -1; await secs(0.6); S0.start(2); for i in 3: await secs(0.4); ok(main.life.asking(), "scene %d" % (i + 1)); var m: String = S0.take.q[1]; S0._said(m); await secs(2.9)
	ok(S0.take.is_empty() and GameState.coins == c + 8700 and Shoot.book().list.size() == 1, "the hero", GameState.coins - c)
func v9_guests() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.coins = 5000; GameState.bag = {}; Goods.give("teddy"); var F: Feast = main.feast; F.bless(); ok(main.life._dlg.size() == 4, "gifts to choose", main.life._dlg.size()); await _answer("Give the teddy"); await secs(2.8); ok(Goods.count("teddy") == 0 and Feast.book().thanks.size() == 1, "given"); F.bless(); ok(main.life._dlg.size() == 1, "once a day"); main.life.close()
	F.guests(); await _answer("May your rice"); ok(Feast.book().list.size() == 1, "in the guest book"); GameState.day += 2; F.new_day(); ok(Feast.book().thanks.is_empty(), "thanks by phone")
func v9_railway() -> void:
	await street(); GameState.coins = 900; var J: Journey = main.journey; J._begin("coach", "Test", 100, 80.0, "SL", true, func(): pass); J.checked = true; J._call = 999.0; await secs(1.0); var dark := 0.0
	J.t = 80 * 0.23; J.speed = 1.4; for i in 20: await secs(0.3); dark = maxf(dark, J._tun)
	ok(dark > 0.9 and "tunnel" in J.log_, "a tunnel", dark); await secs(6.0); ok(J._tun < 0.1, "light again", J._tun); main.life.close(); J.t = maxf(J.t, 80 * 0.57)
	for i in 40: if not main.life.asking(): await secs(0.3)
	ok("station" in J.log_ and J.speed < 0.06, "it stops at a small station", J.speed); GameState.hunger = 0.6 if "hunger" in GameState else 0.0; var c := GameState.coins; await _answer("Banana leaf"); await secs(0.4); ok(GameState.coins == c - 40, "curd rice through the window", c - GameState.coins); await secs(18.0); ok(J.speed > 0.3, "and goes on", J.speed); J.stop()
func v9_forest() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var F: Forest = main.forest; for id in ["ooty", "kodaikanal", "munnar", "yercaud"]:
		if Place.index().has(id): await _open(id); if main.fair.site("camp") and Forest.hills(): break
	var s: Fair.Site = main.fair.site("camp"); ok(s != null and s.get_children().any(func(n): return n is Fair.Spot and "forest guard" in n.label), "the guard stands at the camp", World.P.id); if not s: return
	await at(near(s.to_global(Vector3(-3.0, 0, 5.4)))); var c := GameState.coins; F.ask(); await _answer("Yes"); ok(F.herds.size() >= 2 and F.snares.size() >= 2, "herds and snares", [F.herds.size(), F.snares.size()]); ok(main.way.size() > 1 or main.nav.name != "", "the map leads", main.way.size())
	for h in F.herds.duplicate(): await at(near(h[0].global_position + Vector3(26, 0, 0))); await secs(0.4)
	ok(F.herds.all(func(h): return h[1]), "counted from thirty steps"); var hp := GameState.health; await at(near(F.herds[0][0].global_position + Vector3(6, 0, 0))); await secs(0.4); ok(GameState.health < hp, "too near is dangerous", GameState.health)
	for q in F.snares.duplicate(): await at(near(q.global_position + Vector3(0.8, 0, 0))); q.f.call(); await secs(3.4)
	ok(F.snares.is_empty() and F.thief != null, "a man runs"); if F.thief == null: return
	var a := F.thief.global_position; await secs(2.0); ok(F.thief and F.thief.global_position.distance_to(a) > 4.0, "he really runs", F.thief.global_position.distance_to(a)); P.teleport(F.thief.global_position + Vector3(1.0, 0.2, 0), 0); await secs(0.15); ok(F._spot_t.label != "", "stop him"); F._caught(); await _answer("Give me the wire"); await secs(0.3); ok(not F.on and GameState.coins == c + Forest.PAY, "paid", GameState.coins - c)
func v9_haul() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("nagercoil"); var H: Haul = main.haul; ok(is_instance_valid(H.boss), "the load agent has a place"); if not is_instance_valid(H.boss): return
	await at(near(H.boss.to_global(Vector3(0, 0, 2.2)))); GameState.hour = 14.0; H.ask(); ok(main.life._dlg.size() == 1, "by day there is no load"); main.life.close(); GameState.hour = 22.0; GameState.energy = 0.9; var c := GameState.coins; H.ask(); await _answer("Give me the key"); await secs(0.6)
	ok(H.run.size() > 0 and P.vehicle != null and P.vehicle.kind == "lorry" and main.way.size() > 1, "at the wheel, with a way", main.way.size()); if H.run.is_empty(): return
	var a := Vector2(H.run.to.x - P.global_position.x, H.run.to.z - P.global_position.z).length(); ok(a > 250 and is_instance_valid(H.dhaba), "the dhaba is a drive away", a); H.run.sleepy = 0.95; var dark := 0.0; for i in 80: await secs(0.1); dark = maxf(dark, H._fade.color.a)
	ok(dark > 0.2, "eyes fall shut", dark); var v: Vehicle = P.vehicle; P.leave_vehicle(); var d := H.dhaba.to_global(Vector3(-0.4, 0, 2.4)); await at(near(d)); await secs(1.0); ok(P.is_on_floor() and H._spot.label != "", "at the dhaba", P.global_position.distance_to(d)); GameState.hunger = 0.8; H._use(); await _answer("Dal and hot"); await secs(0.4); ok(H.run.k == 1 and GameState.hunger < 0.5 and H.run.sleepy < 0.6, "eaten, awake", [H.run.k, GameState.hunger, H.run.sleepy])
	P.enter_vehicle(v); await secs(1.0); v.speed = 0.0; v.global_position = near(H.run.to) + Vector3.UP * 0.4; await secs(1.0); ok(H.run.is_empty() and GameState.coins > c + 1000, "paid before sunrise", GameState.coins - c)
func v9_buswhy() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await _open("nagercoil"); var T: Traffic = main.traffic; var l: Dictionary = T.lines[0]; for x in T.lines: if x.to[1][x.nodes[0]] < l.to[1][l.nodes[0]]: l = x
	var c := TrafficCar.make("bus", Brain.make(5, World.P.head.state, "driver")); c.mgr = T; c.line = l; c.heading_to = 1; T.add_child(c); var q := -1; for x in World.P.nodes[l.nodes[0]]: if TrafficCar.usable(World.P, x, "bus") and l.to[1].has(World.P.enode(x / 2, 1 - x % 2)): q = x
	c.start(q / 2, 1 if q % 2 == 0 else -1, 0.5); T.set_physics_process(false)
	for i in 110:
		P.teleport(c.global_position + Vector3(12, 0.5, 12)); await secs(0.2)
		if i == 100: print("NOTE gap ", c._gap, " halted ", c.halted, " wait ", c.waiting, " wreck ", c.wrecked, " curve ", c._curve.size(), " near ", main.vehicles.filter(func(v): return v.global_position.distance_to(c.global_position) < 25).map(func(v): return [v.kind, c.to_local(v.global_position)]), " npc ", get_tree().get_nodes_in_group("npc").filter(func(v): return v.global_position.distance_to(c.global_position) < 15).size(), " units ", main.force.units.size(), " cars ", T.cars.size())
		if i % 25 == 0 and i < 110: print("NOTE ", i, " e ", c.e, " s ", snappedf(c.s, 0.1), " len ", snappedf(World.P.elen[c.e], 0.1), " v ", snappedf(c.speed, 0.1), " left ", l.to[1].get(World.P.enode(c.e, 1 if c.dirn > 0 else 0), -1), " pos ", c.global_position)
func v9_moved() -> void:
	for id in ["puducherry", "warangal"]: await _open(id); ok(World.P.id == id and P.is_on_floor(), id + " opens from the second folder")
func v9_mount() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street()
	for k in ["bike", "cruiser", "scooter", "hatch", "auto"]:
		for turned in [false, true]:
			await at(near(road.p)); var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, road.yaw), near(road.p) + Vector3.UP * 0.3)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.3); P.enter_vehicle(v)
			if turned: await secs(0.3); v.rotation.y += 1.5
			var t := 0.0; var off := INF
			while t < 4.0:
				await secs(0.1); t += 0.1; var q := v.to_local(P.rig.global_position); off = Vector2(q.x, q.z).length(); if maxf(P.rig.sit, P.rig.astride) > 0.95 and off < 1.2 and P.rig.visible: break
			ok(t < 3.0, "%s%s: seated after %.1f s" % [k, ", turned meanwhile" if turned else "", t], [off, P.rig.sit, P.rig.astride]); P.leave_vehicle(); await secs(0.6); main.vehicles.erase(v); v.queue_free(); await secs(0.2)
func v9_colony() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var n := 0
	for id in ["madurai", "coimbatore", "thanjavur", "chennai"]:
		await _open(id); if main.fair.site("colony"): n += 1
	ok(n >= 2, "colonies in the towns", n); var s: Fair.Site = main.fair.site("colony"); if not s: return
	var C: Colony = s.get_node("colony"); GameState.hour = 7.6; GameState.coins = 5000; Colony.book().day = -1; await at(near(s.to_global(Vector3(0, 0, 8.6)))); await secs(1.0)
	var tri := 0; for m in s.get_children(): if m is MeshInstance3D and m.mesh is ArrayMesh: for k in m.mesh.get_surface_count(): tri += m.mesh.surface_get_array_index_len(k) / 3
	ok(tri < 40000 and C.took < 1500, "not too heavy", [tri, C.took])
	ok(C.cast.filter(func(q): return q[0].visible).size() >= 12, "the morning people", C.cast.filter(func(q): return q[0].visible).size()); var kid: Interior.Person = C._pair[1]; var z := kid.position.z; await secs(1.5); ok(kid.position.z > z + 0.5, "the child walks to school", kid.position.z - z)
	ok(main.vehicles.filter(func(v): return v.global_position.distance_to(s.global_position) < 14).size() >= 4, "parked vehicles"); var bird: Array = C._birds[0]; await at(near(s.to_global(Vector3(0, 0, 2.0)))); await secs(1.5); ok(bird[2] > 0.5, "pigeons fly up", bird[2])
	C.papers(); await _answer("Give me the papers"); ok(int(C.job.left) == 6, "six papers"); await secs(0.2); ok(Colony.hands, "the hand is busy"); var c := GameState.coins
	for i in 6:
		var g: Vector3 = s.to_global(C._goal[i][0]); var st := s.to_global(Vector3(-signf(C._goal[i][0].x) * 1.0, 0, C._goal[i][0].z)); await at(near(st)); var cam := P.get_viewport().get_camera_3d()
		if i < 5: cam.look_at(g)
		else: cam.look_at(cam.global_position + Vector3(0.2, 3, 0.2))
		ok(C.throw(), "thrown %d" % i); await secs(1.0)
	ok(C.job.is_empty() and GameState.coins == c + 125, "five land, one does not", [GameState.coins - c, C.job]); C.papers(); ok(main.life._dlg.size() == 1, "once a day"); main.life.close(); await secs(0.2); ok(not Colony.hands, "hands free again")
	GameState.bag = {}; C.flowers(); await _answer("Jasmine"); ok(Goods.count("jasmine") == 1, "jasmine"); C._tie(); await secs(4.6); ok(Goods.count("jasmine") == 2, "tied one"); var B: Dictionary = Living.book(); B.thirst = 0.3; C._melon(); await secs(2.8); ok(B.thirst != 0.3, "melon is wet", B.thirst)
	c = GameState.coins; C.wash(); await secs(5.6); ok(GameState.coins == c + 60, "car washed"); C.pray(); await secs(4.6); ok(main.life.busy.is_empty(), "prayed"); C.milk(); ok(Goods.count("bread") == 1, "milk"); GameState.hour = 13.0; await secs(0.5); ok(C.cast.filter(func(q): return q[0].visible).size() <= 3, "quiet at noon")
	await at(near(s.to_global(Vector3(0, 0, 16.0)))); main.cam.yaw = PI * 0; var z0 := s.to_local(P.global_position).z; await hold({"forward": 1.0}, 5.0); ok(s.to_local(P.global_position).z < z0 - 6 or s.to_local(P.global_position).z > z0 + 6, "in through the gate", s.to_local(P.global_position))
