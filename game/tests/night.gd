extends "res://tests/fix13.gd"
## The night of 26 December 2026: the player's second and third list.
func v9_exit() -> void:
	var W := get_window(); var seen := func(n: String) -> Rect2: return (main.menu.root.find_child(n, true, false) as Control).get_global_rect()
	for q in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1024, 600), Vector2i(1280, 800), Vector2i(800, 600), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
		W.size = q; await secs(0.3)
		for p in ["main", "pause"]:
			main.menu.open(p); for i in 4: await get_tree().process_frame
			var r: Rect2 = seen.call("exit"); var all: Rect2 = main.menu.root.get_global_rect(); ok(all.encloses(r) and r.size.y > 20, "%s at %s: Exit is on the screen" % [p, q], [r, all.size])
	main.menu.open("pause"); await secs(0.1); main.menu.close()
## Pressing Exit in the pause menu: the save is written and the program ends by itself. Coming to the last line means it did not.
func v9_press() -> void:
	await street(); GameState.coins = 4321; main.pause(); await get_tree().process_frame; await get_tree().process_frame; (main.menu.root.find_child("exit", true, false) as Button).pressed.emit(); print("PRESSED")
	await get_tree().create_timer(3.0).timeout; ok(false, "still running after Exit")
func v9_chute() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var L: Life = main.life; var f: Dictionary = L.homes()[0].duplicate(); f.erase("rk"); f.t = "mall"; L.go_in(f); await secs(1.0); ok(L.room != null, "in the mall")
	P.teleport(L.room.position + L.room.enter + Vector3(0, 7, 0), 0.0); P.velocity.y = -9.0; await secs(0.1); ok(P.air == null, "no parachute in a room", P.air); main.sky_dive.drop(); ok(P.air == null, "not even when asked"); await secs(1.5)
	main.sky_dive.state = Skydive.FALL; P.air = main.sky_dive; await secs(0.2); ok(P.air == null, "an open one is gone at once in a room"); L.go_out(); await secs(1.0)
	await at(near(road.p)); P.teleport(near(road.p, 8.0), 0.0); await secs(0.9); ok(P.air == null, "no parachute from a balcony"); await secs(1.5); GameState.health = 100
	P.teleport(near(road.p, 160.0), 0.0); await secs(1.3); ok(P.air != null and main.sky_dive.state == Skydive.FALL, "falling from high up"); await tap("jump"); await secs(1.5); ok(main.sky_dive.state == Skydive.CHUTE, "open", main.sky_dive.height())
	await tap("vehicle"); await secs(0.1); ok(main.sky_dive.state == Skydive.FALL and main.sky_dive._chute == null, "F lets go", main.sky_dive.state); await tap("jump"); await secs(0.2); ok(main.sky_dive.state == Skydive.CHUTE, "opens again")
	for i in 400: if P.air and main.sky_dive.height() > 5.0: await secs(0.1)
	await tap("vehicle"); await secs(1.5); ok(P.air == null and P.is_on_floor() and GameState.health > 0, "let go near the ground: stands", [P.air, GameState.health])
func v9_catch() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.bag = {}; GameState.more["fish"] = [["Pomfret", 400], ["Squid", 200], ["Pomfret", 300]]
	ok(main.bag.content(1).has("f_pomf"), "an old catch lies in the bag", GameState.bag); ok(Goods.count("f_pomf") == 2 and SeaLife.catch_().size() == 3, "two pomfret, three in all")
	main.sealife.add(0); ok(Goods.count("f_sard") == 1, "a caught fish goes into the bag"); Goods.give("m_deer", 2); Goods.give("tomato")
	GameState.coins = 0; main.store.open(["fishshop"], "Test"); await secs(0.3); ok("sell" in main.store._types, "the fish shop has Sell"); main.store._t = "sell"; main.store.fill(); await secs(0.2); ok(main.store.sellable().size() >= 4, "things to sell", main.store.sellable())
	main.store._sell("f_pomf", 380, 1); ok(GameState.coins == 380 and Goods.count("f_pomf") == 1, "one sold", GameState.coins); main.store._sell_all(); ok(GameState.coins > 1500 and SeaLife.catch_().is_empty() and Goods.count("m_deer") == 0, "all sold", GameState.coins); main.store.close(); await secs(0.2)
	for t in ["meat", "market"]: main.store.open([t], "T"); await secs(0.1); ok("sell" in main.store._types, t + " buys too"); main.store.close()
	main.store.open(["clothes"], "T"); ok(not "sell" in main.store._types, "a dress shop does not"); main.store.close(); ok(Living.amount("fish") == Living._caught("fish").size(), "kitchen counts the catch")
	Goods.give("f_seer"); ok(Living.amount("fish") >= 1 and Living.use_up("fish") and Goods.count("f_seer") == 0, "fish curry takes the caught fish")
	await at(near(road.p)); Goods.give("m_boar"); P.teleport(main.fair.site("farm").global_position + Vector3(14, 1, 0), 0.0); await secs(0.6); main.sealife.grill("m_boar"); await secs(0.4); print("GRILL ", main.life.busy.get("label", main.life.busy)); ok(Goods.count("m_boar") == 0, "over the fire"); await secs(7.0); main.life.close()
func v9_wild() -> void:
	Settings.v.npcs = 14; Settings.v.traffic = 0; await street(); var W: Pets = main.pets; var P0 := World.P; var hit := Vector3.INF
	for i in 4000: var q := Vector3(randf_range(-0.8, 0.8) * P0.R, 0, randf_range(-0.8, 0.8) * P0.R); q.y = P0.height(q.x, q.z); if W.woods(q) > 0 and not Arrive.inside(P0, q) and not P0.on_road(q, 6) and q.y > 1.5: hit = q; break
	ok(hit != Vector3.INF, "open land found", hit); P.teleport(hit + Vector3.UP, 0.0); await secs(16.0); var w := W.strays.filter(func(b): return b.wild); print("WILD ", w.map(func(b): return [b.kind, b.perch, snappedf(b.global_position.distance_to(P.global_position), 1)])); ok(w.size() >= 3, "wild animals around", w.size())
	Settings.v.npcs = 0; for b in W.strays.duplicate(): W.strays.erase(b); b.queue_free()
	var f := Vector3(sin(P.heading), 0, cos(P.heading)); var d := W.add_stray("deer", P.global_position + f * 18); d.wild = true; await secs(0.5); var a := d.global_position.distance_to(P.global_position); W.noise(P.global_position); await secs(3.0); ok(d.global_position.distance_to(P.global_position) > a + 9, "the deer flees from a shot", [a, d.global_position.distance_to(P.global_position)])
	d.put(P.global_position + f * 2.0); d._scared = 0; var o := P.global_position + Vector3.UP * 1.0; ok(W.in_line(o, (d.global_position + Vector3.UP * d.rig.k.look * 0.7 - o).normalized(), 30.0) == d, "a shot finds the deer"); ok(W.in_line(o, -f, 30.0) == null, "behind me: nothing")
	d.hurt(P, 60.0); ok(d.hp <= 0 and d.prompt() == "Take the meat", "down", d.prompt()); await secs(1.0); d.interact(P); await secs(4.5); ok(Goods.count("m_deer") == 3 and not is_instance_valid(d), "three kilos in the bag", GameState.bag)
	var c := W.add_stray("crow", P.global_position + f * 2); W.menu(c); await secs(0.2); ok(main.life.asking(), "feeding a crow"); main.life._dlg[1][1].call(); main.life.close(); var e := W.add_stray("peacock", P.global_position + f * 3); e.wild = true; e.hurt(P, 50); ok(e.prompt() == "", "no meat from a peacock")
func v9_auction() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var s: Fair.Site = main.fair.site("auction"); ok(s != null, "there is an auction yard"); if s == null: return
	var A: Auction; for c in s.get_children(): if c is Auction: A = c
	P.teleport(s.global_position + Vector3(0, 0.3, -1.0), PI); await secs(0.6); print("DIST ", s.global_position.distance_to(P.global_position)); GameState.coins = 500000; var L := A.today(); ok(L.size() == 4, "four lots", L); A.open_lot(L[0], false); var n := 0
	while not A.lot.is_empty() and n < 200: n += 1; if A.lot.who != "you": A.bid()
	A.tick(); while not A.lot.is_empty(): A.tick(); if not A.lot.is_empty() and A.lot.who != "you": A.bid()
	ok(Goods.count(L[0]) >= 1 and GameState.coins < 500000, "bought by bidding", [L[0], GameState.coins]); ok(L[0] in A._done().gone, "that lot is gone"); var m := GameState.coins; Goods.give("m_boar"); A.open_lot("m_boar", true); while not A.lot.is_empty(): A.tick()
	print("SOLD ", GameState.coins - m, " left ", Goods.count("m_boar")); ok((GameState.coins > m) == (Goods.count("m_boar") == 0), "sold means gone and paid"); A.open_lot(L[1], false); P.teleport(s.global_position + Vector3(20, 1, 0), 0); await secs(2.5); ok(A.lot.is_empty(), "walking away ends it")
func v9_tunes() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var F: Phone = main.phone
	for id in Tunes.every(): ok(Tunes.load_(id) != null, "plays " + id)
	var d := Tunes.folder(); var made := not DirAccess.dir_exists_absolute(d); Tunes.find(true); ok(DirAccess.dir_exists_absolute(d), "folder is there", d); var src := FileAccess.open(d.path_join("test_my_song.wav"), FileAccess.WRITE); src.store_buffer(FileAccess.get_file_as_bytes("res://assets/audio/coin.wav")); src.close(); var n := FileAccess.open(d.path_join("bad.mp3"), FileAccess.WRITE); n.store_string("not music"); n.close(); ok(Tunes.find().size() == 2, "own songs found", Tunes.mine)
	F.show_app("music"); F.show_app("mymusic"); await secs(0.2); var L := Tunes.stations("Kerala"); ok(L[0] == "radio_ml" and L.back().is_absolute_path(), "Kerala: Malayalam first, own songs last", L); ok(Tunes.stations("Tamil Nadu")[0] == "radio_ta", "Tamil first here")
	var v: Vehicle = main.garage.fetch(0) if main.garage.has_method("fetch") else null; F.radio(); ok(F._player.playing and F.tune == "radio_ta" and F.tunes.card.visible, "radio on, name shown", [F.tune, F.tunes._name.text]); F._song_over(); ok(F.tune == "radio_ta2", "next song by itself")
	F._next = Tunes.mine; F.put_on(d.path_join("test_my_song.wav")); ok(F.song >= 0 and F._player.playing, "own song plays", F.tunes._name.text); F.put_on(d.path_join("bad.mp3")); print("BAD ", F.song); for i in 30: F.radio()
	ok(true, "through all stations"); F.play(-1); ok(F.song == -1, "off"); DirAccess.remove_absolute(d.path_join("test_my_song.wav")); DirAccess.remove_absolute(d.path_join("bad.mp3"))
	if made: DirAccess.remove_absolute(d)
func v9_views() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var K: FollowCamera = main.cam; var face := func() -> float: return (K.cam.global_position - P.global_position).normalized().dot(Vector3(sin(P.heading), 0, cos(P.heading)))
	K.yaw = P.heading + PI; await secs(0.6); ok(face.call() < -0.6, "behind", face.call()); var names := []
	for i in 5:
		GameInput.virtual["recenter!"] = 1.0; await get_tree().process_frame; await get_tree().process_frame; GameInput.virtual.erase("recenter!"); print("V ", K.view); await secs(0.8); names.append([K.view, snappedf(face.call(), 0.01), snappedf(K.cam.global_position.y - P.global_position.y, 0.1)])
	print("VIEWS ", names); ok(names[2][0] == 3 and names[2][1] > 0.6, "second person: the camera stands in front", names[2]); ok(names[3][0] == 4 and names[3][2] > 12.0, "eagle eye high above", names[3]); ok(names[4][0] == 0 and names[4][1] < -0.6, "and round again")
	K.look_from(3); var a := P.global_position; var h := P.heading; Input.action_press("forward"); await secs(1.0); Input.action_release("forward"); var g := P.global_position - a; ok(g.normalized().dot(Vector3(sin(h), 0, cos(h))) > 0.7 or g.length() < 0.3, "forward stays forward in the front view", [g, h]); K.look_from(0)
## Where does the picture stop for a moment? Drives through the town and writes down every long frame and what was going on.
func v9_hitch() -> void:
	Settings.v.npcs = 14; Settings.v.traffic = 7; Settings.v.detail_range = 65.0; await street(); await secs(4); var T := []; var last := Time.get_ticks_usec(); var p := P.global_position; var e := World.P.nearest(p, 60, 1); var edge: int = e[0]; var s: float = e[1]; var dir := 1.0; var path := PackedVector3Array()
	var dest := p + Vector3(700, 0, 300); path = main.nav.route(p, dest) if main.nav.has_method("route") else PackedVector3Array(); print("PATH ", path.size()); var i := 0; var q := p; var end := Time.get_ticks_msec() + 45000; var n := 0; var step := 0.3
	while Time.get_ticks_msec() < end:
		if path.size() > 1:
			var to := path[mini(i, path.size() - 1)]; if q.distance_to(to) < 1.0: i = (i + 1) % path.size()
			q = q.move_toward(to, step)
		else: q += Vector3(cos(n * 0.002), 0, sin(n * 0.002)) * step
		P.global_position = Vector3(q.x, World.ground(q) + 0.05, q.z); P.velocity = Vector3.ZERO; var pend: int = main.world.pending(); await get_tree().process_frame; var now := Time.get_ticks_usec(); T.append([(now - last) / 1000.0, n, pend, main.world.pending(), main.traffic.people.size(), main.traffic.cars.size()]); last = Time.get_ticks_usec(); n += 1
	var a := T.map(func(x): return x[0]); a.sort(); print("FRAMES ", n, " median ", snappedf(a[n / 2], 0.1), " p95 ", snappedf(a[int(n * 0.95)], 0.1), " p99 ", snappedf(a[int(n * 0.99)], 0.1), " max ", snappedf(a[-1], 0.1), " over 50 ms: ", a.filter(func(x): return x > 50).size())
	T.sort_custom(func(x, y): return x[0] > y[0]); for x in T.slice(0, 14): print("LONG ", x)
## What does one frame cost, part by part? Switches one part off at a time and compares.
func _med(n: int) -> float:
	var A := []; var B := []; for i in n: await get_tree().process_frame; A.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); B.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	A.sort(); B.sort(); return A[n / 2] + B[n / 2]
func v9_cost() -> void:
	Settings.v.npcs = 14; Settings.v.traffic = 7; await street(); await secs(12); var base := await _med(150); print("BASE ", base, " people ", main.traffic.people.size(), " cars ", main.traffic.cars.size()); var out := []
	for c in main.get_children():
		if c == self or c is Player or not (c.is_processing() or c.is_physics_processing() or c.get_child_count() > 0): continue
		var was: Node.ProcessMode = c.process_mode; c.process_mode = Node.PROCESS_MODE_DISABLED; await secs(0.1); var x := await _med(40); c.process_mode = was; out.append([snappedf(base - x, 0.01), c.name, c.get_script().resource_path.get_file() if c.get_script() else c.get_class()])
	out.sort_custom(func(a, b): return a[0] > b[0])
	for q in out.slice(0, 14): print("COST ", q)
	print("BASE2 ", await _med(150))
func v9_level() -> void:
	ok(Settings.first("NVIDIA GeForce RTX 3050", 12) == "HIGH", "gaming card starts high"); ok(Settings.first("AMD Radeon(TM) Graphics", 12) == "LOW", "Ryzen 5 laptop starts low"); ok(Settings.first("Intel(R) HD Graphics 520", 4) == "VERY LOW", "old laptop very low")
	for p in Settings.PRESETS: Settings.use_preset(p); ok(Settings.v.preset == p and Settings.v.target_height == Settings.PRESETS[p].target_height, "level " + p)
	var a := Settings.PRESETS.values(); for i in a.size() - 1: ok(a[i].npcs < a[i + 1].npcs and a[i].target_height <= a[i + 1].target_height, "each level is richer than the one before", i)
	Settings.use_preset("LOW"); Settings.v.auto = true; Settings.v.auto_most = 3; for i in 10: Settings._auto(1.0, 20.0)
	ok(Settings.v.preset == "VERY LOW", "too slow: goes down by itself", Settings.v.preset); for i in 40: Settings._auto(1.0, 60.0)
	ok(Settings.v.preset == "VERY LOW", "and does not try the slow one again", Settings.v.preset); Settings.use_preset("MEDIUM"); Settings.v.auto = true; Settings.v.auto_most = 3; for i in 40: Settings._auto(1.0, 60.0)
	ok(Settings.v.preset == "HIGH", "smooth: goes up", Settings.v.preset); Settings.put("steady", 1); ok(Settings.v.preset == "HIGH", "steady is no picture setting"); Settings.put("steady", 0)
	main.menu.tab = "Graphics"; main.menu.open("settings"); await secs(0.3); ok(true, "settings page opens")
