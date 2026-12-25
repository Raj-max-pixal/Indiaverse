extends "res://tests/new.gd"
## Hidden places, tea stall talk, offices, letters, the street cup, the way to the hospital.
func v9_hidden() -> void:
	await street(); var W: Whispers = main.whispers; ok(W.nodes.size() >= 4, "hidden places in the town", W.nodes.keys()); var bad := 0
	for k in W.nodes: var p: Vector3 = W.nodes[k].global_position; bad += int(World.P.on_road(p, 1.0) or main.fair._lake(p, 1.0))
	ok(bad == 0, "none on a road or in water"); W.tea(main.player.global_position); ok(main.life.asking() and main.life._dlg.size() == 3, "the tea stall talks"); main.life._dlg[1][1].call(); ok(Whispers._here("heard").size() == 1 and main.way.size() > 1, "a story and a way", main.way.size())
	Whispers._here("heard").append("box"); W.arrive(); var c := GameState.coins; W.visit("box"); await secs(6.0); ok(Whispers.found("box") and GameState.coins == c + 520, "the tin box", GameState.coins - c); ok(GameState.more.has("letter"), "with a letter")
	W._address(); ok(GameState.more.has("letter_to"), "the address"); var q: Array = GameState.more.letter_to; var f: Dictionary = World.P.head.facilities.filter(func(x): return x.p[0] == q[0] and x.p[2] == q[2])[0]; main.player.teleport(Life.front(f, 1.4) + Vector3.UP * 0.3, 0); await secs(2.0); ok(not GameState.more.has("letter_to") and main.life.asking(), "the letter arrives after all"); main.life.close()
	for k in W.nodes: if not Whispers.found(k): W.visit(k)
	await secs(0.3); ok(Whispers._here("found").size() == W.nodes.size(), "all found"); var at: Vector3 = W.nodes.well.global_position if W.nodes.has("well") else Vector3.ZERO; W.arrive(); ok(not W.nodes.has("well") or W.nodes.well.global_position == at, "they stay where they are")
func v9_news() -> void:
	await street(); var W: Whispers = main.whispers; ok(W.news().size() >= 1, "there is news", W.news()); var said := 0
	for d in 40: GameState.day = d; for t in W.news(): if "water tomorrow" in t: said += 1; ok(House.dry_day(d + 1), "true about the water")
	ok(said > 0, "it warns of dry days", said)
func v9_office() -> void:
	await street(); GameState.coins = 5000; var W: Whispers = main.whispers; var f := {"t": "govt", "n": "Town office", "p": [0, 0, 0], "yaw": 0}; W.office(f); main.life._dlg[0][1].call(); await secs(7.5); ok(int(Whispers.book().get("token", -1)) == GameState.day and main.life.asking(), "the number is called"); var g := Goods.count("groceries"); W._ration(); ok(Goods.count("groceries") == g + 2 and GameState.coins == 4940, "the ration"); W._ration(); ok(GameState.coins == 4940, "once a week")
	Growth.of(World.P.id).work = {}; W._report(); ok(Growth.of(World.P.id).work.get("k") == 2, "lamps are ordered"); W.send("Anbu"); W.send("Anbu"); ok(Whispers.book().mail.size() == 1 and GameState.coins == 4925, "one letter"); var l := Kin.love("Anbu"); GameState.day += 2; W.morning(); ok(Whispers.book().mail.is_empty() and Kin.love("Anbu") > l, "an answer comes")
func v9_cup() -> void:
	await street(); var W: Whispers = main.whispers; W.join(); main.board.close(); var c := Whispers.cup(); var n := 0
	while int(c.i) < 6 and n < 9:
		n += 1; var m: Array = Whispers.FIX[int(c.i)]
		if 3 in m: W._score(3, 36, m[0] if m[1] == 3 else m[1], 20)
		else: GameState.day += 1; W.morning()
	ok(int(c.i) == 6 and int(c.pts[3]) == 6, "three matches won", c); var s := 0; for p in c.pts: s += int(p)
	ok(s == 12, "two points for each match", s); W.join(); main.board.close()
	while not 3 in Whispers.FIX[int(Whispers.cup().i)]: W._others()
	W.play_match(); ok(main.play.on, "you bat"); var i0 := int(Whispers.cup().i)
	for i in 8:
		if not main.play.on: break
		main.play.hit((main.play.zone.x + main.play.zone.y) / 2)
	await secs(0.3); ok(not main.play.on and int(Whispers.cup().i) == i0 + 1 and int(Whispers.cup().runs[3]) >= 36, "six sixes count for the cup", Whispers.cup())
func v9_elder() -> void:
	await street(); var D: Deeds = main.tasks.deeds; var w: Array = D.words("elder"); ok(w.size() == 2 and not w[1].is_empty(), "a hospital is found", w[0] if w.size() else "")
