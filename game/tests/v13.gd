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
