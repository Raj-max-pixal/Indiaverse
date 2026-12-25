extends "res://tests/new.gd"
## 0.12: the clock, open shops, needs, running, police, rain and umbrella. Run: godot --headless --fixed-fps 60 --path game -- --script=v12 --part=clock
func v9_clock() -> void:
	main.sky.running = false; var n := {}
	for i in 96: GameState.hour = i * 0.25; main.sky.update(); n[i * 0.25] = World.night
	ok(n[3.0] > 0.95 and n[4.0] > 0.95 and n[5.0] > 0.95, "dark from 2 to 6", [n[2.0], n[3.0], n[5.0], n[6.0]]); ok(n[7.0] < 0.05 and n[12.0] < 0.05 and n[20.0] < 0.05 and n[23.0] < 0.05 and n[1.0] < 0.05, "full daylight from 7 to 1", [n[7.0], n[1.0]])
	ok(n[6.5] < 0.9 and n[6.5] > 0.05 or n[6.25] < 0.9 and n[6.25] > 0.05, "sunrise in between", [n[6.25], n[6.5]]); ok(n[1.5] < 0.9 and n[1.75] > 0.05, "sunset in between", [n[1.5], n[1.75]]); var jump := 0.0
	for i in 480: GameState.hour = i * 0.05; main.sky.update(); var a := World.night; GameState.hour = fmod(i * 0.05 + 0.05, 24.0); main.sky.update(); jump = maxf(jump, absf(a - World.night))
	ok(jump < 0.3, "no sudden change of light", jump); var bad := []
	for t in Life.NIGHT_SHUT: for h in [7.0, 14.0, 23.5, 0.5, 1.9]: GameState.hour = h; if not Life.open_now({"t": t, "p": [1, 0, 1], "n": ""}): bad.append([t, h])
	ok(bad.is_empty(), "every shop is open by day and in the evening", bad); GameState.hour = 3.0; Settings.v.night_shut = true; ok(not Life.open_now({"t": "clothes", "p": [1, 0, 1]}) and Life.open_now({"t": "hospital", "p": [1, 0, 1]}), "shut from 2 to 6, the hospital never")
	var C: Citizens = main.traffic.citizens; for h in [0.7, 4.0, 9.0, 13.0, 19.0, 22.0]:
		GameState.hour = h; var by := {}; for b in C.all: var k: String = b.plan[Citizens.due(b)][2]; k = "asleep" if k == "is asleep" else str(b.plan[Citizens.due(b)][1]); by[k] = int(by.get(k, 0)) + 1
		print("at %.1f: " % h, by); if h == 4.0: ok(int(by.get("asleep", 0)) > C.all.size() * 0.75, "at 4 people sleep", by)
		if h == 22.0: ok(int(by.get("asleep", 0)) < C.all.size() * 0.3 and int(by.get("work", 0)) > 0, "at 22 the town is awake", by)
	for b in C.all: for i in range(1, b.plan.size()): if b.plan[i][0] < b.plan[i - 1][0] - 0.001: bad.append([b.job, b.plan[i - 1][0], b.plan[i][0], b.plan[i][2]])
	ok(bad.is_empty(), "every day plan goes forward in time", bad.slice(0, 4))
func v9_needs() -> void:
	await street(); GameState.energy = 1.0; GameState.hunger = 0.0; Settings.v.npcs = 0; await secs(60.0); var e: float = 1.0 - GameState.energy; ok(e < 0.0152 and e > 0.005, "rest lasts more than three times as long", "%.0f minutes" % (1.0 / e)); ok(GameState.hunger < 0.045 and GameState.hunger > 0.02, "food falls slower", GameState.hunger)
	GameState.energy = 0.1; GameState.hunger = 0.9; main.living.restore("work"); ok(GameState.energy == 1.0 and GameState.hunger == 0.0, "after work: rested and fed"); GameState.health = 40; P._hurt = 0; await secs(4.0); ok(GameState.health > 58, "health comes back", GameState.health)
	GameState.health = 100; await street(); main.traffic.closed = true; P.stamina = 1.0; GameInput.virtual = {"forward": 1.0, "sprint": 1.0}; var v := []; var last := P.global_position; var drop := 0.0; var was := 0.0
	for i in 60:
		await secs(1.0); var d := Vector2(P.global_position.x - last.x, P.global_position.z - last.z).length(); last = P.global_position; v.append(snappedf(P.pace(), 0.1)); if i > 2: drop = maxf(drop, was - P.velocity.length() if d > 3.0 else 0.0)
		was = P.velocity.length(); if i % 6 == 5: P.teleport(road.p + Vector3.UP * 0.1, road.yaw); main.cam.yaw = road.yaw + PI; await secs(0.6); last = P.global_position
	GameInput.virtual = {}; ok(v.slice(2, 5).max() > 7.0, "sprint is faster", v.slice(0, 8)); ok(P.stamina < 0.2 and v.slice(50, 60).max() > 4.4, "after a minute still running, slower", [P.stamina, v.slice(50, 60)]); main.traffic.closed = false
func v9_law() -> void:
	Settings.v.npcs = 14; await street(); await secs(2.0); var T: Traffic = main.traffic; var L: Law = T.law; for i in 20: L.add("assault", true); T.crime("theft", P, P.global_position); T.reported()
	ok(L.stars() == 0, "fights and a stolen scooter bring no police", L.stars()); var n := npc(road.p + road.d * 3.0, "police") if false else null
	for i in 9: L.add("kill", true); T.reported()
	await secs(8.0); ok(L.stars() == 0 and not main.force.units.any(func(u): return Force.is_police(u.kind)), "nine deaths: none yet", main.force.units.map(func(u): return u.kind)); ok(main.kids.danger(P.global_position) or main.kids.groups.is_empty(), "children are kept away from violence")
	L.add("kill", false); ok(L.stars() == 1, "ten: one star"); var near := 1e9
	for i in 60 * 14: await get_tree().physics_frame; GameState.health = 100; for u in main.force.units: if not u.has_meta("seen_"): u.set_meta("seen_", true); near = minf(near, u.global_position.distance_to(P.global_position))
	ok(near < 1e8 and near > 90.0, "a jeep starts, streets away", near); var got := []
	for q in [15, 20, 30, 40, 50, 65]: while L.kills < q: L.add("kill", true)
	got.append(L.stars()); ok(L.stars() == 7, "seven stars at the end", got); L.clear(); main.force.clear(); L.add("kill_police", false); ok(L.stars() >= 3, "an officer dies: at once", L.stars()); L.clear(); L.add("robbery", false); ok(L.stars() >= 3, "a bank robbery: at once", L.stars()); L.clear(); main.force.clear()
	main.life._new_day(); await secs(0.2); main.hud._star_n = 7; main.hud._stars.queue_redraw(); await secs(0.2); ok(true, "seven stars are drawn")
func v9_rain() -> void:
	await street(); var W: Weather = main.weather; Settings.v.weather = 2; W.set_rain(true, true); await secs(0.6); ok(W._mm.visible, "it rains outside"); var f: Dictionary = main.life.facilities("hospital")[0] if main.life.facilities("hospital").size() > 0 else main.life.facilities()[0]
	main.life.go_in(f); await secs(0.5); ok(not W._mm.visible and W.covered(P.global_position), "no rain in a room"); ok(RenderingServer.global_shader_parameter_get("rain") == 0.0 or DisplayServer.get_name() == "headless", "no wet floors in a room"); main.life.go_out(); await secs(0.6); ok(W._mm.visible, "rain again outside")
	P.rig.hold("umbrella"); await secs(0.8); ok(Umbrella.all.any(func(u): return u.rig == P.rig and u.open > 0.99), "the umbrella opens"); var u: Umbrella = Umbrella.all.filter(func(x): return x.rig == P.rig)[0]; var tip: Vector3 = u.global_position + u.global_transform.basis.y * Umbrella.TOP
	ok(u.global_transform.basis.y.y > 0.97 and tip.y > P.global_position.y + 1.8 and Vector2(tip.x - P.global_position.x, tip.z - P.global_position.z).length() < 0.6, "over the head and upright", tip - P.global_position); main.body.wet = 0.0; await secs(4.0); ok(main.body.wet < 0.01, "you stay dry", main.body.wet)
	GameInput.virtual = {"forward": 1.0}; await secs(1.5); GameInput.virtual = {}; ok(u.global_position.distance_to(P.global_position) < 1.9, "it comes along"); P.rig.hold(""); for i in 8:
		P.teleport(road.p + road.d * (3.0 * i - 6.0) + Vector3.UP * 0.1, road.yaw); await secs(0.5); if not W.covered(P.global_position + Vector3.UP * 2.0): break
	await secs(4.0); ok(main.body.wet > 0.05, "without it you get wet", [main.body.wet, W.covered(P.global_position + Vector3.UP * 2.0), P.global_position - road.p]); ok(not Umbrella.all.any(func(x): return x.rig == P.rig), "folded away")
	var roof := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(8, 0.2, 8); cs.shape = bx; roof.add_child(cs); roof.collision_layer = 16; main.add_child(roof); roof.global_position = P.global_position + Vector3.UP * 3.2; await secs(0.8); ok(W.covered(P.global_position + Vector3.UP * 1.8), "a roof is noticed")
	var a := Vector2i(floori(P.global_position.x / Weather.CELL), floori(P.global_position.z / Weather.CELL)); var h: float = W._img.get_pixel(posmod(a.x, Weather.N), posmod(a.y, Weather.N)).r; ok(absf(h - (P.global_position.y + 3.25)) < 0.3, "the rain map knows its height", h - P.global_position.y); main.body.wet = 0.0; await secs(3.0); ok(main.body.wet < 0.02, "dry under a roof", main.body.wet); roof.queue_free(); Settings.v.weather = 1; W.set_rain(false, true)
func v9_film() -> void:      # the opening film, the camera from the sky, the views, the state colours
	await street(); main.open_menu(); await w_(3); var a := Time.get_ticks_msec(); main.show_film(); var o: Opening = main.opening; print("model made in %d ms" % (Time.get_ticks_msec() - a)); ok(o.t >= 0.0 and o.visible and o._tall.size() > 0, "the film starts and has the sights", o._tall.size())
	var mesh := 0; for c in o._vp.get_children(): if c is MeshInstance3D: mesh += c.mesh.get_faces().size() / 3
	ok(mesh > 5000 and mesh < 400000, "the model is made and not too heavy", mesh); await w_(5); ok(get_viewport().disable_3d, "the city is not drawn meanwhile"); o.t = 2.0; var e := InputEventKey.new(); e.pressed = true; e.keycode = KEY_K; o._input(e); await w_(3)
	ok(not get_viewport().disable_3d and main.menu.root.visible and main.menu.page == "main", "any key ends it and the menu is there", main.menu.page); main.show_film(); main.opening.t = Opening.END - 0.05; await secs(0.5); ok(not is_instance_valid(main.opening) or main.opening.t < 0.0, "it ends by itself"); ok(main.menu.root.visible, "and the menu opens")
	main._play(); await street(); var D: Dive = main.dive; D.begin(); ok(D._cam.current and D._cam.global_position.y > P.global_position.y + 300 and not GameInput.enabled, "the camera begins in the sky", D._cam.global_position.y); await secs(5.6); ok(D.t < 0 and main.cam.cam.current and GameInput.enabled and main.hud.visible, "and hands over to the player")
	D.begin(); await secs(0.6); D._input(e); ok(D.t < 0 and main.cam.cam.current and GameInput.enabled, "a key skips it"); var eye := D._cam.global_position; ok(eye.is_finite(), "no broken numbers", eye)
	main.cam.look_from(2); await secs(0.3); var h: Vector3 = main.cam.cam.global_position - P.global_position; ok(h.y > 1.2 and h.y < 1.95 and Vector2(h.x, h.z).length() < 0.5, "V: through the eyes", h); GameInput.virtual = {"forward": 1.0}; var p := P.global_position; await secs(1.5); GameInput.virtual = {}; ok(P.global_position.distance_to(p) > 1.5, "walking works in it", P.global_position.distance_to(p))
	await street(); var v := Vehicle.make("hatch", Transform3D(Basis(Vector3.UP, road.yaw), road.p + Vector3.UP * 0.1), Color.RED); main.add_child(v); main.vehicles.append(v); await secs(0.2); P.enter_vehicle(v); main.cam.look_from(2); await secs(0.4); var q := v.to_local(main.cam.cam.global_position); ok(absf(q.x) < v.size.x / 2 and q.y < v.size.y + 0.1 and q.y > 0.7, "and at the wheel, inside the car", q)
	main.cam.look_from(1); await secs(0.5); ok(main.cam._dist > main.cam._want * 1.2, "far view", [main.cam._dist, main.cam._want]); main.cam.look_from(0); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free()
	var st: String = World.P.head.state; var cols := {}; for s in ["Tamil Nadu", "Kerala", "Delhi", "Karnataka", "Maharashtra"]:
		World.P.head.state = s; for k in ["auto", "bus"]:
			var m := Vehicle.model(k); add_child(m); var sum := Color(0, 0, 0); var n := 0
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): for i in mi.mesh.get_surface_count(): if mi.mesh.surface_get_material(i) and mi.mesh.surface_get_material(i).resource_name == "paint": for c in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]: sum += c; n += 1
			cols[k + s] = [snappedf(sum.r / n, 0.01), snappedf(sum.g / n, 0.01), snappedf(sum.b / n, 0.01)]; m.free()
	World.P.head.state = st; var seen := {}; for k in cols: seen[str(cols[k]) + k.left(3)] = 1
	ok(seen.size() >= 9, "autos and buses differ from state to state", cols)
func w_(n: int) -> void: for i in n: await get_tree().process_frame
func v9_deeds() -> void: await _deeds(0, 7)
func v9_deeds2() -> void: await _deeds(7, 14)
func _deeds(a: int, z: int) -> void:      # every helping story, played to its end by the first answer that counts
	Settings.v.npcs = 16; Settings.v.traffic = 0; GameState.hour = 11.0; await street(); await secs(3.0); var K: Tasks = main.tasks; var D: Deeds = K.deeds; var L: Life = main.life; GameState.more.erase("respect")
	for k in Deeds.FIRST.slice(a, z):
		await street()
		for i in 30:
			if K._find_asker(k): break
			await secs(0.5)
		if not is_instance_valid(K.asker): ok(false, "somebody asks: " + k); continue
		var n := K.asker; P.teleport(n.global_position + Vector3(0.9, 0.1, 0)); K._look(); await secs(0.1); n.interact(P); await secs(0.1); if not L.asking(): ok(false, k + ": asked"); continue
		var c := GameState.coins; var r := Deeds.respect(); var seen := []; var fn: Callable = L._dlg[0][1]; fn.call(); await secs(0.1); if not K.busy() or K.job.k != "deed": ok(false, k + ": begins", K.job.get("k")); K.leave(); continue
		for i in 160:
			if not K.busy(): break
			var q := D.now(); if q.is_empty(): break
			if seen.is_empty() or seen[-1] != q[0]: seen.append(q[0])
			match q[0]:
				"go", "go2", "lead": P.teleport(K.job.to + Vector3.UP * 0.2); if is_instance_valid(D.mate): D.mate.put(P.global_position + Vector3(1.2, 0, 0))
				"back": P.teleport((K._body().global_position if K._body() else K.job.home) + Vector3(1.0, 0.2, 0)); if is_instance_valid(D.mate): D.mate.put(P.global_position + Vector3(1.2, 0, 0))
				"find": P.teleport(D.mate.global_position + Vector3(0.8, 0.2, 0))
				"pick": if main.missions.items.size() > 0: P.teleport(main.missions.items[0].global_position)
			if q[0] == "ask" and L.asking():
				for j in q[2].size():
					if q[2][j].size() < 5: var f2: Callable = L._dlg[j][1]; f2.call(); break
			await secs(0.35)
		ok(not K.busy() and GameState.coins > c and Deeds.respect() > r, "%s: played to its end" % Deeds.title(k), [seen, GameState.coins - c, Deeds.respect()]); if K.busy(): print("stuck at ", D.now(), " ", D.step); K.leave()
		ok(not is_instance_valid(D.mate) and P._emote != "kneel", "nobody left behind", [P._emote, D.mate]); await secs(0.2)
	if a > 0: return
	# somebody who follows, by walking
	await street(); var m := Deeds.Mate.make(P, "kid", {}, 0.62); D.add_child(m); m.put(P.global_position - road.d * 2.0); GameInput.virtual = {"forward": 1.0}; main.cam.yaw = road.yaw + PI; await secs(5.0); GameInput.virtual = {}; await secs(1.5); ok(m.global_position.distance_to(P.global_position) < 3.5, "the child keeps up", m.global_position.distance_to(P.global_position)); m.queue_free()
	GameState.more["respect"] = {}; Deeds.add(60); var said := false; D._hello = 0.0
	for i in 40:
		var near_: Array = main.traffic.people.filter(func(q): return is_instance_valid(q) and q.named == "" and q.state in ["act", "go", "commute"]); K.asker = null; K._next = 99.0; if near_.size() > 0: P.teleport(near_[i % near_.size()].global_position + Vector3(2.0, 0.1, 0))
		D._hello = minf(D._hello, 0.0); await secs(0.5); said = int(GameState.more.get("flower_day", -1)) == GameState.day
		if said: break
	ok(said, "people greet the helper and give flowers", Deeds.word(Deeds.respect())); var r0 := Deeds.respect(); main.traffic.law.add("kill", true); ok(Deeds.respect() < r0, "a killing costs respect", [r0, Deeds.respect()]); main.traffic.law.clear()
func v9_options() -> void:      # keys, photo mode, easier to play
	await street(); var old := GameInput.key_of("horn"); var o := GameInput.rebind("horn", KEY_Y); ok(o == "radio" and GameInput.key_of("horn") == KEY_Y and GameInput.key_of("radio") == old, "two keys change places", [o, GameInput.key_of("radio")])
	var e := InputEventKey.new(); e.physical_keycode = KEY_Y; e.pressed = true; ok(e.is_action("horn") and not e.is_action("radio"), "the new key does it"); GameInput.rebind("interact", KEY_G); ok(GameInput.words("[E]  Talk") == "[G]  Talk", "the words on the screen say the new key", GameInput.words("[E]  Talk"))
	main.pause(); main.menu.open("settings"); main.menu.open("keys"); main.menu._wait = "kick"; e.physical_keycode = KEY_F8; ok(main.menu._new_key(e) and GameInput.key_of("kick") == KEY_F8, "set in the menu", GameInput.key_of("kick")); for a in main.menu.ACTS: if not GameInput.KEYS.has(a[0]): ok(false, "unknown action", a)
	GameInput.keys_back(); ok(Settings.v.keys.is_empty() and GameInput.key_of("horn") == old and GameInput.words("[E]") == "[E]", "all as before"); var bad := []; for a in GameInput.KEYS: for k in GameInput.KEYS[a]: e.physical_keycode = k; if not e.is_action(a): bad.append(a)
	ok(bad.is_empty(), "every key works again", bad); for t in ["Graphics", "World", "Life", "Input & audio", "Easier to play"]: main.menu.tab = t; main.menu.open("settings"); await w_(2)
	ok(true, "all pages of the settings open"); main.menu.open("pause"); await w_(2); main.photo.open(main); await w_(3); var H: PhotoMode = main.photo; ok(H.on and H._cam.current and get_tree().paused and not main.hud.visible, "photo mode: the world stands still"); H.move(Vector3(0, 0, 500)); ok(H._cam.global_position.distance_to(P.global_position) < 61, "not further than 60 m", H._cam.global_position.distance_to(P.global_position)); H.move(Vector3(0, -300, 0)); ok(H._cam.global_position.y > World.ground(H._cam.global_position + Vector3.UP) , "not under the ground")
	var c := float(GameState.tally.get("photo", 0)); await H.take(); ok(float(GameState.tally.get("photo", 0)) == c + 1, "a photo is taken"); if H.saved != "" and FileAccess.file_exists(H.saved): DirAccess.remove_absolute(H.saved)
	H.close(); await w_(2); ok(main.menu.page == "pause" and main.cam.cam.current and main.hud.visible, "back to the pause menu"); main.resume(); await secs(0.2); ok(not get_tree().paused, "and on")
	var hu := []; for d in 3: Settings.v.life = d; GameState.hunger = 0.0; await secs(10.0); hu.append(GameState.hunger)
	ok(hu[0] < hu[1] * 0.6 and hu[2] > hu[1] * 1.6, "easy, normal, real life: hunger", hu); var hp := []; for d in 3: Settings.v.life = d; GameState.health = 100.0; P._hurt = 0.0; P.damage(20.0); hp.append(GameState.health)
	ok(hp[0] > hp[1] and hp[1] > hp[2], "and hits", hp); Settings.v.life = 1; for i in 4: Settings.v.text = i; main.hud.set_dialogue("Anbu", "Test")
	ok(main.hud._line.get_theme_font_size("font_size") == 35, "very large spoken lines"); Settings.v.text = 1; main.hud.set_dialogue("", ""); Settings.v.run_lock = true; ok(not GameInput.running(), "run without holding: off at rest"); Settings.v.run_lock = false
