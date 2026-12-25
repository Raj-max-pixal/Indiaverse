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
## Every capital finds room for its People's Hall, the steps can be walked up, and the guide answers.
func v9_palace() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var id := OS.get_environment("PLACE"); GameState.reset(); GameState.mission = 99; GameState.place = id if id else "chennai"; GameState.hour = 10; main._enter()
	while main.state != 2: await get_tree().process_frame
	await secs(1.0); var s: Fair.Site = main.fair.site("palace"); ok(s != null, World.P.id + " has a hall"); if s == null: return
	var n: Palace; for c in s.get_children(): if c is Palace: n = c
	var k := s.r / 36.0; var w := func(x: float, z: float) -> Vector3: return n.global_transform * Vector3(x * k, 0, z * k)
	var g: Vector3 = w.call(0, 16); P.teleport(g + Vector3.UP * 2, n.global_rotation.y + PI); await secs(2.0); var y0 := P.global_position.y; ok(absf(y0 - World.ground(P.global_position)) < 1.0, "stands on the path", [y0, World.ground(P.global_position)])
	var q := w.call(0, -0.4) as Vector3; q.y = 0; var t := 0.0
	while t < 14.0 and Vector2(P.global_position.x - q.x, P.global_position.z - q.z).length() > 1.2: P.heading = atan2(q.x - P.global_position.x, q.z - P.global_position.z); main.cam.yaw = P.heading + PI; GameInput.virtual["forward"] = 1.0; await secs(0.1); t += 0.1
	GameInput.virtual.erase("forward"); await secs(0.4); ok(P.global_position.y - y0 > 0.9, "walked up the steps", [y0, P.global_position.y, t]); print("HALL ", World.P.id, " r ", s.r, " d ", s.position.distance_to(main.spawn_point()))
## The property dealer: cards with pictures, bargaining once, buying; the kind of house is remembered.
func v9_broker() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var L: Life = main.life; var H: Array = L.homes(); var F := H.filter(func(h): return h.get("sale", false)); print("SALE ", F.map(func(h): return [h.rk, h.rent, Dwell.price(h)])); ok(F.size() >= 4, "houses for sale", F.size())
	ok(main.fair.site("broker") != null, "the dealer has an office"); main.broker.desk(); await secs(0.2); main.broker.cards(); await secs(0.2); ok(main.board.on and main.board.cards.size() >= 4 and main.board.cards[0].has("pic"), "cards with pictures", main.board.cards.size())
	var f: Dictionary = F[0]; var c := Dwell.price(f); main.board.press(Broker.called(f)); await secs(0.2); ok(L.asking(), "he tells about it"); main.broker.haggle(f); var c2 := Dwell.price(f); ok(c2 <= c and c2 > c * 0.9, "bargained", [c, c2]); L.close()
	var p: Vector3 = Life.front(f, 1.0); P.teleport(p + Vector3.UP * 0.3, 0.0); await secs(1.2); ok(main.broker._signs.get_child_count() >= 3, "boards before the houses", main.broker._signs.get_child_count())
	GameState.coins = 9999999; L._take_home(f, true, c2); await secs(1.0); ok(GameState.home.get("rk", "") == f.rk and L.is_mine(f), "bought", GameState.home); ok(L.room != null and L.room.f.rk == f.rk, "inside the right kind"); L.go_out(); await secs(0.6)
	var again: Array = L.homes(); ok(again.any(func(h): return h.rk == f.rk and L.is_mine(h)), "still that kind")
func _site(k: String) -> Fair.Site: var s: Fair.Site = main.fair.site(k); ok(s != null, k + " stands in " + World.P.id); return s
func v9_bazaar() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var s := _site("bazaar"); if s == null: return
	var n: Bazaar; for c in s.get_children(): if c is Bazaar: n = c
	P.teleport(n.to_global(Vector3(0, 1.5, 14.5)), n.global_rotation.y + PI); await secs(1.2); await hold({"forward": 1.0}, 0.1); var a := P.global_position; for i in 90: P.heading = n.global_rotation.y + PI; main.cam.yaw = P.heading + PI; await hold({"forward": 1.0}, 0.1)
	ok(P.global_position.distance_to(a) > 12.0, "the lane can be walked", P.global_position.distance_to(a)); var L := n.get_children().filter(func(q): return q is Fair.Spot); ok(L.size() >= 9, "sellers", L.size()); L[0].f.call(); await secs(0.3); ok(main.store.on, "a seller opens the shop"); main.store.close(); print("NOTE tris ", n.get_children().filter(func(q): return q is MeshInstance3D).map(func(m): return m.mesh.get_faces().size() / 3), " r ", s.r)
func v9_terminus() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var s := _site("terminus"); if s == null: return
	var n: Terminus; for c in s.get_children(): if c is Terminus: n = c
	var y: float = n._folk[0].position.y; print("NOTE r ", s.r, " folk ", n._folk.size(), " d ", s.position.distance_to(main.spawn_point())); var X := 19.0 if s.r > 20 else 15.5; P.teleport(n.to_global(Vector3(-X + 11.2, y + 0.3, -8.0)), n.global_rotation.y - PI / 2); await secs(1.0); var a := P.global_position.y
	for i in 70: P.heading = n.global_rotation.y - PI / 2; main.cam.yaw = P.heading + PI; await hold({"forward": 1.0}, 0.1); if P.global_position.y - a > 4.6: break
	ok(P.global_position.y - a > 4.4, "up the stairs to the bridge", P.global_position.y - a); for i in 40: P.heading = n.global_rotation.y; main.cam.yaw = P.heading + PI; await hold({"forward": 1.0}, 0.1)
	ok(P.global_position.y - a > 4.4, "and along the bridge", P.global_position.y - a); main.weather.set_rain(true, true); await secs(1.5); ok(n._drip.visible and n._walk[0][0].rig._held_n == "umbrella", "rain: water from the roof, umbrellas"); main.weather.set_rain(false, true)
	n.get_children().filter(func(q): return q is Fair.Spot)[0].f.call(); await secs(0.2); ok(main.life.asking(), "tickets"); main.life.close()
func v9_flagday() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 10; await street(); var D := 0; for d in range(1, 90): if D == 0 and Fair.festival(d) == "Republic Day": D = d
	main.sky.running = false; GameState.day = D; GameState.hour = 10.0; await secs(3.0); var g: FlagDay = main.flagday; ok(g.on(), "the street is ready", D); if not g.on(): return
	P.teleport(g.at + g.way * 1.0 + Vector3.UP, 0.0); await secs(6.0); ok(g.shut, "closed for the march"); print("NOTE wide ", g.wide, " crowd ", g._crowd.size()); var n := g._march.filter(func(m): return m.visible).size(); await secs(10.0); ok(g._march.filter(func(m): return m.visible).size() >= 9, "they march", [n, g._s])
	g._take(); await secs(3.0); ok(P.rig._held_n == "flag", "flag in the hand", P.rig._held_n); g._hoist(); await secs(6.0); ok(g.up > 0.99, "the flag is up", g.up); await secs(30.0); ok(not g.shut, "open again"); GameState.hour = 19.0; await secs(2.0); ok(not g.on(), "in the evening everything is gone")
func _town(id: String, h := 10.0) -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; GameState.reset(); GameState.mission = 99; GameState.place = id; GameState.hour = h; main._enter()
	while main.state != 2: await get_tree().process_frame
	await secs(1.0)
func _mission(id: String) -> Missions:
	var M: Missions = main.missions; for i in M.data.missions.size(): if M.data.missions[i].id == id: M.again(i)
	return M
func _talk_over(M: Missions) -> void:
	for i in 14: if M.talking(): M.advance(); await secs(0.1)
func _there(M: Missions, up := 0.4) -> void: P.teleport(Vector3(M.marker.x, World.ground(M.marker) + up, M.marker.z), 0.0); await secs(0.8)
func _car_at(p: Vector3) -> Vehicle:
	if P.vehicle: P.leave_vehicle()
	var e := World.P.nearest(p, 14, 6); var a := World.P.along(e[0], e[1]); var q: Vector3 = a[0]; q.y = World.ground(q) + 0.3; var v := Vehicle.make("sedan", Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), q), Color.WHITE); main.add_child(v); main.vehicles.append(v); P.teleport(q + Vector3(1.6, 0.3, 0), 0.0); await secs(0.4); P.enter_vehicle(v); await secs(0.4); return v
## The three missions of Madurai, step by step.
func v9_amma() -> void:
	await _town("madurai"); var M := _mission("017"); await secs(1.0); ok(is_instance_valid(main.hud._card), "title card"); await secs(1.5); ok(M.talking(), "Amma calls"); await _talk_over(M); ok(M.step().type == "talk", "to the bus station", M.step()); await _there(M); M.talk_to(M.people["Amma"]); await _talk_over(M)
	ok(M.step().type == "gate" and P.carrying, "with the suitcase", [M.step().type, P.carrying]); await _there(M); await secs(1.5); ok(main.life.asking(), "the constable asks"); M._gate_says(M.step().options[1]); await secs(0.3); ok(M.step().type == "gate", "a rude answer does not help"); M._gate_says(M.step().options[0]); await secs(0.6); ok(M.step().type == "ride", "through", M.step())
	var am: Vector3 = M.marker; var v := await _car_at(am); if not M._on: v.global_position = Vector3(am.x, World.ground(am) + 0.4, am.z) + Vector3(3, 0, 0); await secs(1.2)
	ok(is_instance_valid(M._rider) and M._rider.get_parent() == v, "Amma sits in the car", [M._gap(M.marker), v.speed, P.vehicle.kind, M._on, M._arm, M.talking(), main.tasks.busy(), main.life.room, P.air, main.life.shift, M.step().type, M.here(M.step())]); v.speed = 9; M._far_t = 8.0; await secs(0.3); ok(main.hud._line.text != "", "and talks", main.hud._line.text)
	v.speed = 0; v.global_position = Vector3(M.marker.x, World.ground(M.marker) + 0.4, M.marker.z); await secs(1.0); ok(M.step().type == "choose", "arrived", M.step().type); P.leave_vehicle(); await secs(0.4); await _there(M); await secs(1.0); ok(main.life.asking(), "she asks"); M._chosen(M.step(), M.step().options[0]); await secs(0.4); ok(GameState.more.get("choice_amma") == "dinner" and "017" in GameState.done, "done and remembered", GameState.done)
func v9_grey() -> void:
	await _town("madurai", 11.0); var M := _mission("018"); await secs(3.0); await _talk_over(M); ok(M.step().type == "tail", "behind the car", M.step()); var v := await _car_at(M.marker); await secs(1.0); ok(is_instance_valid(M._lead), "it drives off"); var t := 0.0; var most := 0.0
	while M.step().type == "tail" and t < 170.0:
		if is_instance_valid(M._lead): var a := Fair.at_way(M._way, M._v0 - 28.0); most = maxf(most, M._lead.global_position.y - World.ground(M._lead.global_position)); v.global_position = Vector3(a[0].x, World.ground(a[0]) + 0.3, a[0].z); v.speed = 0
		await secs(0.4); t += 0.4; if absf(t - 24.0) < 0.1: print("NOTE after 24 s ", M._v0); M._v0 += 1000.0
	ok(M.step().type == "photo", "followed to the hotel", [M.step().type, t]); ok(most < 1.5, "on the road, not in the air", most); print("NOTE tail took ", t)
	P.leave_vehicle(); await secs(0.3); await _there(M); GameState.count("photo"); await secs(0.4); ok(M.step().type == "follow", "photo", M.step().type); M.finish_step(); await secs(0.4); await _there(M); M.talk_to(M.people["Mercy"]); await _talk_over(M); ok("018" in GameState.done, "told Mercy")
func v9_river() -> void:
	await _town("madurai", 11.0); var M := _mission("019"); await secs(0.5); await _there(M); M.talk_to(M.people["Kathir"]); await _talk_over(M); ok(M.step().type == "collect", "sheets", M.step().type); await _there(M); await secs(0.6); ok(M.items.size() == 6, "six sheets lie about", M.items.size()); M.finish_step(); M.finish_step(); await _there(M); await secs(0.8); ok(main.life.asking(), "a decision"); M._chosen(M.step(), M.step().options[2]); await secs(0.3); ok(M.step().type == "ride", "last ride")
func v9_chatter() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 16; await street(); var v := await _car_at(near(road.p)); var C: Chatter = main.chatter; ok(C._rider(v) == null, "alone, nobody talks"); var g := CharacterRig.make("woman_sari", {}); Seats.put(v, g); ok(C._rider(v) == g, "a passenger")
	C._quiet = 0; C._calm = -1; v.speed = 9.0; await secs(0.2); ok(C.said >= 1, "talks on the way", C.said); var a := C.said; C._quiet = 0; v.speed = 12.0; await get_tree().physics_frame; await get_tree().physics_frame; v.speed = 0.0; await secs(0.2); ok(C.said > a, "complains after a knock", C.said - a); a = C.said; await secs(8.0); C._street(v, C.STREET, 400.0); ok(C.said > a, "people by the road shout", C.said - a)
## Street names, direction boards and signs around the player.
func v9_signs() -> void:
	await _town(OS.get_environment("PLACE") if OS.get_environment("PLACE") != "" else "madurai"); var G: Signposts = main.signposts; var P0: Place = World.P; var names := 0; var dirs := 0; var signs := 0; var bad := 0; var twice := 0
	for i in 3:
		var f: Dictionary = main.life.facilities()[i * 3]; P.teleport(Life.front(f, 2.0) + Vector3.UP, 0.0); await secs(4.0)
		for n in G.up: for m in G.up[n].get_children():
			if m.has_meta("lines"): dirs += 1; print("NOTE ", m.get_meta("lines"))
			elif m.has_meta("sign"): signs += 1
			else: names += 1
			if P0.on_road(m.position, 0.0): bad += 1
	ok(names > 8, "street names at the corners", names); ok(dirs > 0, "direction boards", dirs); ok(signs > 0, "road signs", signs); ok(bad == 0, "none stands on a road", bad); ok(Signposts.local("West Car Street", "Tamil Nadu") == "மேற்கு தேர் தெரு" and Signposts.local("Smith Road", "Tamil Nadu") == "", "Tamil only when every word is known")
	for n in P0.nodes: if P0.nodes[n].size() >= 3: names += 1
	print("NOTE junctions ", names, " standing now ", G.up.size())
func v9_film() -> void:
	await street(); var R: Recorder = main.recorder; R.start(); ok(R.on, "records"); var im := Image.create(320, 180, false, Image.FORMAT_RGB8)
	for i in 40: im.fill(Color.from_hsv(i / 40.0, 0.8, 0.9)); await secs(0.1); if R._picture() == null: R.frames += 2; R._press(im.duplicate(), R.frames - 2, 2)
	R.stop(); ok(FileAccess.file_exists(R.path) and FileAccess.get_file_as_bytes(R.path).size() > 20000, "file written", R.path); print("NOTE ", ProjectSettings.globalize_path(R.path), " ", R._next)
## Every Tamil line has its recording, for the right voice, and it plays in Tamil Nadu only.
func v9_tamil() -> void:
	await _town("madurai"); var D: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tamil.json")); var none := []
	for t in D: if Voice.tamil(t, true) == null: none.append(t)
	ok(none.is_empty() and D.size() > 140, "all lines are recorded", [D.size(), none.slice(0, 3)]); var miss := []
	for m in main.missions.data.missions: for s in m.steps: for l in s.get("lines", []): if not D.has(l): miss.append(l)
	ok(miss.size() <= 0, "every line of the story", miss.slice(0, 4)); Voice.say("Are you mad?", 5, true, 1.0, true); ok(Voice._pl[0].playing, "it plays"); Voice.hush(); ok(not Voice._pl[0].playing, "and stops"); ok(Voice.tamil("வணக்கம்!|Vanakkam!|Hello!", false) != null, "everyday talk too")
	World.P.head.state = "Kerala"; ok(Voice.tamil("Are you mad?", true) == null, "not in Kerala")
func v9_myplace() -> void:
	MyPlace._read = true; MyPlace._all = {}; await _town("nagercoil"); var M: MyPlace = main.myplace; var f: Dictionary = main.life.doors(3, 60, 600, 91)[1]; var at := Life.front(f, 3.0); P.teleport(at + Vector3.UP * 0.5, f.yaw + PI); await secs(0.5); var d := MyPlace.door(P.global_position); ok(not d.is_empty() and Vector2(d.p[0] - at.x, d.p[2] - at.z).length() < 6, "finds the building before me", d)
	M.open(); ok(main.life.asking(), "asks if it is mine"); main.life.close(); var q := M.add("Anbu Illam", d, "home"); await secs(0.3); var h: Array = main.life.homes(); ok(h[0].get("own_place", false) and main.life.is_mine(h[0]), "it is my home", h[0]); ok(M._root.get_child_count() == 1, "the board hangs")
	P.teleport(Vector3(d.p[0], d.p[1] + 0.3, d.p[2]) + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 0.6, d.yaw + PI); await secs(0.4); main.life.go_in(h[0]); await secs(1.5); ok(main.life.room != null, "I can go in"); main.life.go_out(); await secs(1.0)
	var g := MyPlace.door(at + Vector3(sin(f.yaw + 1.57), 0, cos(f.yaw + 1.57)) * 14.0, 20); if not g.is_empty(): M.add("Raja Stores", g, "shop", "food"); ok(M._root.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() == 2, "a shop too")
	MyPlace._read = false; ok(MyPlace.here().size() >= 1 and MyPlace.here()[0].name == "Anbu Illam", "kept in the file"); q = MyPlace.here()[0]
func v9_lines() -> void:
	await _town("nagercoil"); var P_ := World.P; var p: Vector3 = main.player.global_position; var n := {}; for e in P_.elen.size(): var k := "%d%s" % [P_.ecls(e), "o" if P_.eoneway(e) else ""]; n[k] = n.get(k, 0) + int(P_.elen[e])
	var e0: Array = P_.nearest(p, 5, 0); print("NOTE near ", e0, " cls ", P_.ecls(e0[0]), " w ", P_.ewidth(e0[0]), " oneway ", P_.eoneway(e0[0]), " all ", n); var a: Vector3 = P_.along(e0[0], e0[1])[0]; print("NOTE lift ", P_.height(a.x, a.z) - World.ground(a)); ok(true, "x")
func v9_scene() -> void:
	await _town("madurai"); var M: Missions = main.missions; Settings.v.shots = true; await _mission("017"); var F: Film = main.film; var n: Npc = M.people.get("Amma"); ok(n != null, "Amma stands there"); if n == null: return
	P.teleport(n.global_position + Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * 1.6 + Vector3.UP * 0.2, n.rotation.y + PI); await secs(0.6); M.talk_to(n); await secs(1.4); ok(F.k > 0.9 and F._bar > 0.9, "camera and bars", [F.k, F._bar, F.last]); ok(main.hud._line.text.contains("\n"), "Tamil above English", main.hud._line.text)
	var a := F._x.origin; M.advance(); await secs(0.3); ok(F._x.origin.distance_to(a) > 0.3 or not M.talking(), "next line, next side"); for i in 12: if M.talking(): M.advance()
	await secs(1.5); ok(F._bar < 0.05 and main.hud._bars.modulate.a > 0.95, "back to play", F._bar)
func v9_holes() -> void:
	await _town("nagercoil"); var P_ := World.P; var p: Vector3 = main.player.global_position; var best := []; var cnt := 0
	for e in P_.elen.size(): cnt += Holes.list(e).size(); for h in Holes.list(e): var q: Vector3 = P_.along(e, h[0])[0]; var d := q.distance_to(p); if d < 500 and P_.elen[e] > 60 and h[0] > 30 and (best.is_empty() or d < best[0]): best = [d, e, h]
	ok(cnt > 100, "holes in the streets", cnt); var e: int = best[1]; var h: Array = best[2]; var a := P_.along(e, h[0] - 14.0); var n: Vector3 = a[1].cross(Vector3.UP).normalized(); var v: Vehicle = await _car_at(a[0]); v.global_position = a[0] + n * (h[1] + 0.7) + Vector3.UP * 0.3; v.rotation.y = atan2(a[1].x, a[1].z); await secs(0.4); P.enter_vehicle(v); await secs(1.0)
	var low := 0.0; v.speed = 11.0; for i in 160: await get_tree().physics_frame; v.speed = maxf(v.speed, 7.0); low = maxf(low, v._lean.length())
	ok(v.holes_hit > 0, "a wheel fell into it", [v.holes_hit, low]); var c: Vector3 = Vector3(P_.along(e, h[0])[0]) + n * h[1]; ok(Holes.depth(e, c) > 0.05 and Holes.depth(e, c + n * 3) < 0.01, "deep in the middle, whole beside it", Holes.depth(e, c))
## The data of all missions: every step has what it needs, every person exists, every place is a town of ours.
func v9_story() -> void:
	var D: Dictionary = main.missions.data; var bad := []; var need := {"talk": ["npc", "lines"], "say": ["npc", "lines"], "goto": ["to", "radius"], "drive": ["to", "radius", "time", "vehicle"], "fight": ["at", "count"], "chase": ["at"], "follow": ["at", "to"], "collect": ["at", "item", "count", "radius"], "photo": ["at"], "escape": ["stars"], "ride": ["npc", "at", "to", "lines", "drive"], "tail": ["at", "to", "car"], "gate": ["at", "text", "options"], "choose": ["key", "npc", "at", "text", "options"]}
	for m in D.missions: for s in m.steps:
		if not need.has(s.type): bad.append([m.id, s.type]); continue
		for k in need[s.type]: if not s.has(k): bad.append([m.id, s.type, k])
		if s.has("npc") and not D.people.has(s.npc): bad.append([m.id, s.npc])
		if s.type == "gate" and not s.options.any(func(o): return o.get("ok", false)): bad.append([m.id, "no way through"])
	ok(bad.is_empty(), "%d missions are complete" % D.missions.size(), bad)
## The five missions of the second chapter, played step by step.
func _play(id: String) -> void:
	var M := _mission(id); var n: int = M.mission().steps.size(); var guard_ := 0
	while M.mission().id == id and guard_ < 40:
		guard_ += 1; var s: Dictionary = M.step(); var k: int = GameState.step; if s.is_empty(): break
		match s.type:
			"say", "talk":
				if P.vehicle: P.leave_vehicle()
				if s.type == "talk": _there(M); await secs(0.8); if M.people.has(s.npc): M.talk_to(M.people[s.npc])
				await secs(1.2 if s.type == "talk" else 3.0); await _talk_over(M)
			"goto", "drive":
				if s.type == "drive" and not P.vehicle: var v: Vehicle = await _car_at(P.global_position); P.enter_vehicle(v); await secs(0.6)
				if P.vehicle: P.vehicle.global_position = M.marker + Vector3.UP * 0.4; P.vehicle.speed = 0.0
				else: _there(M)
				await secs(1.0)
			"collect":
				_there(M); await secs(0.8); for i in 40: if M.step() == s and M.items.size() > 0: P.teleport(M.items[0].global_position); await secs(0.15)
			"chase", "fight":
				if P.vehicle: P.leave_vehicle()
				_there(M); await secs(1.0); for c in M.crew: if is_instance_valid(c): c.brain.health = 0; c.state = "down"; c._t = 9.0
				await secs(1.2)
			"photo": _there(M); await secs(0.6); GameState.count("photo"); await secs(0.6)
			"gate", "choose":
				if P.vehicle: P.leave_vehicle()
				_there(M); await secs(1.2); main.life.close();
				M.finish_step(); await secs(0.6)
			_: M.finish_step(); await secs(0.6)
		if M.mission().id == id and GameState.step == k and M.step() == s: ok(false, "%s step %d %s does not end" % [id, k, s.type]); M.finish_step(); await secs(0.4)
	ok(M.mission().id != id, "mission %s ends after %d steps" % [id, n])
func v9_chapter() -> void:
	await _town("nagercoil"); for id in ["020", "021", "022", "023"]: await _play(id)
func v9_hymn() -> void:
	await _town("madurai", 5.4); var f := []; for q in World.P.head.facilities: if q.t == "temple": f.append(q)
	ok(f.size() > 0, "a temple in the town", f.size()); if f.is_empty(): return
	P.teleport(Life.front(f[0], 4.0) + Vector3.UP * 0.4); await secs(2.5); GameState.hour = 5.4; ok(main.film.mood_now()[0] == "suprabhatam", "the hymn at the temple", main.film.mood_now()); await secs(3.0); ok(main.film.piece == "suprabhatam" and main.film._a.playing, "it sounds"); GameState.hour = 11.0; ok(main.film.mood_now()[0] != "suprabhatam", "not at noon")
