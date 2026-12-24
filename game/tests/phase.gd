extends "res://tests/smoke.gd"
## Tests of the life simulation (0.11), each phase on its own. Run: godot --headless --fixed-fps 60 --path game -- --script=phase --part=daily
func reload_() -> void:
	main.save(); await secs(0.2); GameState.reset(); main.continue_game(); await secs(0.3); while main.state != 2: await get_tree().process_frame
	await secs(0.6)
func own_home() -> Dictionary: var h: Dictionary = main.life.homes()[0]; GameState.home = {"place": World.P.id, "x": h.p[0], "z": h.p[2], "rent": 100, "owned": true, "due": 9}; return h
func pick(t: String, wait := 0.2) -> bool:      # answers with the option that starts with t, turning pages
	for i in 12:
		if await _answer(t): await secs(wait); return true
		if not await _answer("More..."): return false
		await secs(0.1)
	return false
## Phase 2 and 10: morning, thirst, kitchen
func v9_daily() -> void:
	var L: Life = main.life; var V: Living = main.living; GameState.coins = 5000; var h := own_home(); L.go_in(h); await secs(0.4)
	Living.book().thirst = 0.2; GameState.hour = 9.0; L.skip(6.0); ok(Living.thirst() > 0.45, "thirst grows with time", Living.thirst()); Goods.give("water"); Goods.use("water", P); ok(Living.thirst() < 0.2, "a bottle of water helps", Living.thirst())
	GameState.hour = 22.0; await _use("sleep"); await secs(5.0); ok(Living.book().morning.day == GameState.day and L.room != null, "the new day starts at home", GameState.day)
	await _use("wash"); await pick("Brush"); ok(Body.book().teeth < 0.9, "no brush, no brushing", Body.book().teeth); Goods.give("brush"); Goods.give("paste_s"); await _use("wash"); await pick("Brush"); await secs(4.4); ok(Body.book().teeth > 0.97 and Goods.count("paste_s") == 9, "brushed, one tenth of the ₹20 tube used", Goods.count("paste_s"))
	Body.book().dirt = 0.8; Goods.give("soap"); Goods.give("towel"); await _use("bath"); await secs(6.6); ok(Body.book().dirt == 0.0 and main.body.wet < 0.05, "washed with soap and dried", [Body.book().dirt, main.body.wet]); await _use("toilet"); await secs(3.6); ok(L.busy.is_empty() and P.is_on_floor(), "the toilet can be used")
	for id in ["rice", "chickenp", "onion", "spice", "oil"]: Goods.give(id)
	var bag0 := GameState.bag.duplicate(); await _use("fridge"); await pick("Put in"); await secs(0.2); L.close(); ok(Goods.count("chickenp") == 0 and int(Living.book().fridge.get("chickenp", 0)) == int(bag0.chickenp), "groceries lie in the fridge", Living.book().fridge)
	await _use("stove"); ok(await pick("Chicken biryani"), "biryani can be cooked"); await secs(5.6); ok(await pick("Keep it"), "cooked"); ok(int(Living.book().fridge.get("biryani", 0)) == 3 and int(Living.book().fridge.chickenp) == int(bag0.chickenp) - 1, "three plates kept, one portion used", Living.book().fridge)
	GameState.hunger = 0.9; GameState.hour = 8.0; await _use("micro"); await pick("Warm"); await secs(7.0); ok(GameState.hunger < 0.1 and int(Living.book().fridge.biryani) == 2, "warmed and eaten", GameState.hunger); ok(V.fresh(), "brushed, bathed, fed", Living.book().morning.did)
	GameState.wardrobe = [0, 1]; Body.book().mud = 0.7; Body.book().dirt = 0.5; L.wear(1); await secs(0.2); ok(Body.book().mud == 0.0 and V.dirty() == 1, "the clean shirt is clean, the muddy one waits", V.dirty()); L.wear(0); await secs(0.2); ok(Body.book().mud > 0.6, "mud stays on it until it is washed"); L.wear(1); await secs(0.2)
	Goods.give("washpow"); await _use("laundry"); await pick("Start"); await secs(2.0); await _use("laundry"); ok(Living.book().ready.has("wash"), "the machine is running"); L.skip(1.0); await _use("laundry"); ok(V.dirty() == 0, "clean after 45 minutes"); L.close()
	Living.book().floor = 0.2; await _use("mop"); await secs(6.5); ok(Living.book().floor > 0.8, "swept", Living.book().floor)
	var fr := str(Living.book().fridge); var th := Living.thirst(); await reload_(); ok(main.life.room != null and main.life.room.f.t == "home", "loading brings you back into the house"); ok(int(Living.book().fridge.biryani) == 2 and absf(Living.thirst() - th) < 0.05, "fridge and thirst are saved", [fr, Living.book().fridge])
	main.life.go_out(); await secs(0.5); await at(road.p, road.yaw); var v := Vehicle.make("car", Transform3D(Basis(Vector3.UP, road.yaw), road.p), Color(0.2, 0.3, 0.6)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(1.0); var vp := v.global_position; await reload_(); ok(P.vehicle != null and P.vehicle.kind == "car" and P.vehicle.global_position.distance_to(vp) < 3.0, "loading brings you back to the wheel", P.global_position.distance_to(vp))
## Phase 3: wounds, medicine, hospital, jail
func v9_health() -> void:
	var L: Life = main.life; var V: Living = main.living; await at(road.p, road.yaw); GameState.coins = 9000; GameState.health = 100; P._hurt = 0; P.damage(30); ok("cut" in Living.book().wounds, "a hard blow leaves a cut", Living.book().wounds); P._hurt = 0; await secs(12); ok(GameState.health <= 85.5 and GameState.health > 80, "health comes back only so far", GameState.health)
	ok(Goods.use("spray", P) != "" and "cut" in Living.book().wounds, "the wrong medicine does nothing"); Goods.give("bandage"); Goods.use("bandage", P); ok(not "cut" in Living.book().wounds, "the bandage closes it"); await secs(8); ok(GameState.health > 95, "and health comes back", GameState.health)
	V.add_wound("bone"); ok(main.body.slow() < 0.7, "a broken bone makes you limp"); Goods.give("tablet_p"); Goods.use("tablet_p", P); ok(main.body.slow() > 0.85, "a tablet takes the pain away for a while"); await _fake("hospital"); var c := GameState.coins; await _use("doctor"); ok(await pick("Treat everything"), "the doctor treats"); await secs(4.6); ok(Living.book().wounds.is_empty() and GameState.coins == c - 1800, "healed and paid", c - GameState.coins)
	await _use("doctor"); ok(await pick("Medical cert"), "certificate"); ok(GameState.more.get("fit_paper", 0) > GameState.day + 100, "valid for half a year"); await _use("pharm"); ok(main.store.on and "bandage" in Goods.ids("pharmacy"), "the hospital pharmacy sells"); main.store.close()
	GameState.hunger = 0.95; Living.book().thirst = 0.95; GameState.energy = 0.05; L.go_out(); await secs(0.4); L.hospital("Test."); await secs(4.5); ok(GameState.hunger <= 0.4 and Living.thirst() <= 0.3 and GameState.energy >= 0.7 and GameState.health >= 80, "after hospital: fed, rested, not thirsty", [GameState.hunger, Living.thirst(), GameState.energy, GameState.health])
	L.go_out(); await secs(0.4); GameState.hunger = 0.95; Living.book().thirst = 0.95; GameState.energy = 0.05; main.traffic.law.add("assault_police", true); main.traffic.law.report(); main.traffic.law.bust(P); await secs(0.6); await pick("Wait"); await secs(0.4); ok(GameState.hunger <= 0.45 and Living.thirst() <= 0.3 and GameState.energy >= 0.6, "after jail: levels from the settings file", [GameState.hunger, Living.thirst(), GameState.energy])
	L.go_out(); await secs(0.3); GameState.coins = 0; GameState.bank.balance = 0; V.add_wound("deep"); await _fake("hospital"); await _use("doctor"); ok(await pick("I cannot pay"), "nobody is sent away"); ok(Living.book().wounds.is_empty(), "treated without money")
## Phase 4: long rifle, parts, care, shield, locker, police at an accident
func v9_arms4() -> void:
	main.force._amb = 9999.0; await at(road.p, road.yaw); main.cam.yaw = road.yaw + PI; GameState.coins = 900000; for id in ["licence", "sniper", "ammo_sn", "pistol", "ammo_9", "part_mag", "part_sight", "part_grip", "cleankit", "shield"]: Goods.give(id)
	ok("sniper" in Goods.ids("arms") and "shield" in Goods.ids("arms"), "the licensed counter has them"); var A: Arms = main.arms; A.take("sniper"); A.start_reload(); await secs(2.4); ok(A.mag() == 4, "four long rounds", A.mag()); var fov: float = main.cam.cam.fov; GameInput.virtual = {"aim": 1.0}; await secs(0.5); ok(main.cam.cam.fov < 30, "looks through the scope", main.cam.cam.fov)
	var n := npc_(road.p + road.d * 45.0); await secs(0.2); A.fire(); await secs(0.2); GameInput.virtual = {}; await secs(1.0); ok(absf(main.cam.cam.fov - fov) < 8, "and back", main.cam.cam.fov); if is_instance_valid(n): main.traffic.people.erase(n); n.queue_free()
	main.traffic.law.clear(); A.take("pistol"); Goods.use("part_mag", P); A.start_reload(); await secs(2.0); ok(A.mag() == 18, "the long magazine holds 18", A.mag()); Goods.use("part_sight", P); ok(A.has_part("part_sight") and Goods.count("part_sight") == 0, "sight fitted")
	for i in 40: A.soil()
	ok(A.grime() > 0.3, "shooting makes it dirty", A.grime()); Goods.use("cleankit", P); ok(A.grime() == 0.0, "cleaned")
	A.take(""); Goods.use("shield", P); await secs(0.2); ok(A.shield and P.rig._held_n == "shield", "shield in the hand"); GameState.health = 100; P._hurt = 0; P.damage(40); ok(GameState.health > 88, "the shield takes most of it", GameState.health); Goods.use("shield", P)
	var h := own_home(); main.life.go_in(h); await secs(0.3); await _use("locker"); await pick("Put in: 9 mm"); main.life.close(); ok(Goods.count("pistol") == 0 and int(Arms.book().locker.get("pistol", 0)) == 1, "locked away", Arms.book().locker); await reload_(); ok(int(Arms.book().locker.get("pistol", 0)) == 1 and "part_mag" in Arms.book().parts.pistol, "locker and parts are saved")
	main.life.go_out(); await secs(0.3); await at(road.p, road.yaw); main.traffic.law.clear(); main.force.clear(); main.force.accident(road.p + road.d * 6.0, 6.0); var came := false; for i in 75:
		await secs(1.0); if int(main.force.stats.get("reports", 0)) > 0: came = true; break
	ok(came, "a patrol drives to the accident and writes a report", main.force.stats)
func npc_(p: Vector3) -> Npc: return main.force.step_out(Brain.make(randi() & 0xffffff, World.P.head.state, "worker"), near(p, 0.1))
