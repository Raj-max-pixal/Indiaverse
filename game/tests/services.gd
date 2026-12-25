extends "res://tests/new.gd"
## The rubbish vehicle, the gas cylinder, the yard, and the politics of the town.
func v9_bin() -> void:
	await street(); GameState.hour = 8.0; var R: Rounds = main.rounds; R._done = {"bin": 9, "gas": 9}; ok(R.start("bin"), "the vehicle sets out", R._homes.size()); if R.van == null: return
	var v := R.van; var from := v.global_position; ok(from.distance_to(main.player.global_position) > 60, "from far away", from.distance_to(main.player.global_position)); var hit := 0; var came := 0; var emptied := 0; var road := 0; var n := 0; Engine.time_scale = 3.0
	for i in 500:
		await secs(0.2); if not is_instance_valid(R.van) or R.van.at >= 2: break
		n += 1; var on: bool = World.P.on_road(R.van.global_position, 1.0, -1, true); road += int(on); if not on: var ne := World.P.nearest(R.van.global_position, 11, 1); print("OFF ", R.van.global_position, " i ", R.van._i, " of ", R.van._way.size(), " v ", R.van.speed, " cls ", World.P.ecls(ne[0]), " w ", World.P.ewidth(ne[0]), " d ", World.P.along(ne[0], ne[1])[0].distance_to(R.van.global_position), " hold ", R.van.hold)
		came = maxi(came, R.folk.size()); if R.folk.any(func(q): return q.st == 2): emptied += 1
	Engine.time_scale = 1.0; ok(is_instance_valid(R.van) and R.van.at >= 2, "two stops are served", [R.van.at if is_instance_valid(R.van) else -1, n]); ok(came > 0 and emptied > 0, "people bring their buckets and go home", [came, emptied]); ok(road > n * 0.9, "it stays on the road", [road, n]); hit += 1
	var B := Rounds.book(); B.trash = 3; R.take_out(); ok(R.carry == 3 and main.player.carrying and int(B.trash) == 0, "three bags in your hands"); R._talk(); await secs(0.2); ok(main.life.asking(), "the collector asks")
	for i in 3: R.answer(R._quiz.L[R._quiz.i][1])
	ok(R.carry == 0 and not main.player.carrying and int(B.sorted) == 3, "sorted without a mistake", B.sorted)
func v9_yard() -> void:
	await street(); var R: Rounds = main.rounds; var s: Fair.Site = main.fair.site("yard"); ok(s != null, "a recycling yard"); if s == null: return
	Rounds.book().trash = 2; R.take_out(); var c := GameState.coins; R.yard(); await secs(0.2); main.life._dlg[0][1].call(); ok(GameState.coins == c + 50 and R.carry == 0, "two bags are bought", GameState.coins - c)
	R.sort_job(8, 200, "Yard keeper"); for i in 8: R.answer(R._quiz.L[R._quiz.i][1])
	ok(GameState.coins == c + 250, "an hour of sorting is paid", GameState.coins - c); R.sort_job(8, 200, "Yard keeper"); ok(not main.life.asking(), "only once a day")
func v9_gas() -> void:
	await street(); var R: Rounds = main.rounds; var H: House = main.house; GameState.coins = 9000; GameState.hour = 10.0; var B := Rounds.book(); B.gas = 0.10; R.cooked(); ok(B.gas < 0.04 and not R.flame(), "empty: no flame", B.gas); ok(main.life.asking(), "a new one is offered"); R.order(); ok(B.has("gas_at") and GameState.coins == 8100, "ordered and paid", GameState.coins); R.order(); ok(GameState.coins == 8100, "not twice")
	var h: Dictionary = main.life.homes()[0]; GameState.home = {"place": World.P.id, "x": h.p[0], "z": h.p[2], "rent": 100, "owned": true, "due": 9}; main.life.go_in(H.f_mine()); await secs(3.0); ok(H.mine(), "at home"); var bag: Array = H._room.spots.filter(func(q): return q[1] == "h_bin"); ok(bag.size() == 1, "two buckets by the door"); GameState.hour = 11.5; R._gas_comes(); await secs(0.3); ok(H.bell.size() > 0 and H.bell.kind == "gas", "the gas man rings", H.bell.get("kind")); if H.bell.is_empty(): return
	H.open_door(); await secs(0.2); main.life._dlg[0][1].call(); await secs(0.2); main.life._dlg[0][1].call(); ok(float(B.gas) == 1.0 and not B.has("gas_at"), "a full cylinder", B.gas); ok(R.flame(), "the flame burns"); H.page(); ok(main.board.on, "it stands in the house book"); main.board.close()
	R.start("gas")
func v9_gasround() -> void:
	await street(); GameState.hour = 12.0; var R: Rounds = main.rounds; R._done = {"bin": 9, "gas": 9}; ok(R.start("gas"), "the red vehicle"); if R.van == null: return
	var door := 99.0; Engine.time_scale = 3.0
	for i in 500:
		await secs(0.2); if not is_instance_valid(R.van) or R.van.at >= 1: break
		for q in R.folk: door = minf(door, Vector2(q.p.global_position.x - q.to.x, q.p.global_position.z - q.to.z).length())
	Engine.time_scale = 1.0; ok(door < 0.6, "a cylinder is carried to a door", door); ok(is_instance_valid(R.van) and R.van.at >= 1, "and the vehicle drives on")
func _phase(h: int) -> void: while Politics.phase() != h: GameState.day += 1
func v9_vote() -> void:
	await street(); var L: Politics = main.politics; _phase(5); GameState.hour = 9.0; L.morning(); L._slow = 0; await secs(1.0); ok(L._deco != null and int(L._deco.get_meta("n")) >= 3, "banners at the road", L._deco.get_meta("n") if L._deco else -1); ok(L.lines().size() > 0, "the loudspeaker speaks of it")
	var C: Array = Politics.who(); ok(C.size() == 3 and C[0][0] != C[1][0] and C[0][2] != C[1][2] and C[1][2] != C[2][2], "three people, three parties", C); L.help(1, 1); L.help(1, 1); ok(int(Politics.town().help[1]) == 1, "help counts once a day", Politics.town().help)
	_phase(10); L.morning(); ok(Politics.town().has("list"), "the names are fixed"); _phase(11); L.morning(); GameState.hour = 10.0; L._slow = 0; await secs(1.0); ok(L._booth != null, "a booth"); L.vote_menu(); ok(main.life.asking(), "the curtain"); L.vote(1); var ink := int(Politics.town().voted); L.vote_menu(); ok(not main.life.asking() and ink == Politics.round_no(), "one vote only")
	var names := C.map(func(c): return c[0]); GameState.day += 1; ok(Politics.phase() == 0, "the day after"); Growth.of(World.P.id).work = {}; L.morning(); var T: Dictionary = Politics.town(); ok(T.get("leader", "") in names, "somebody won", T.get("leader")); ok(Growth.of(World.P.id).work.size() > 0, "and the promise is being built", Growth.of(World.P.id).work); L._slow = 0; await secs(0.6); ok(L._deco == null, "the banners are gone")
func v9_crowds() -> void:
	await street(); var L: Politics = main.politics; _phase(7); GameState.hour = 18.0; L._seen = {"march": 1, "protest": 1, "meeting": 1}; ok(L.meeting(), "a meeting"); await secs(3.0); ok(L.crowd.folk.size() == 10, "one speaks, nine listen", L.crowd.folk.size()); L._question(0); main.life._dlg[2][1].call(); L._clear(); await secs(0.2)
func v9_march() -> void:
	await street(); var L: Politics = main.politics; _phase(7); GameState.hour = 18.0; L._seen = {"march": 1, "protest": 1, "meeting": 1}
	ok(L.march(), "a march"); await secs(1.0); if L.crowd.is_empty(): return
	var a: Vector3 = L.crowd.folk[0].global_position; L._join(L.crowd.c); Engine.time_scale = 3.0
	for i in 60: await secs(0.4); if L.crowd.is_empty() or float(L.crowd.get("mine", -1)) < 0: break
	for i in 1: main.player.teleport(L.crowd.folk[3].global_position + Vector3(2.5, 0.3, 0), 0)
	for i in 80:
		await secs(0.4); if L.crowd.is_empty() or float(L.crowd.mine) < 0: break
		main.player.teleport(L.crowd.folk[3].global_position + Vector3(2.5, 0.3, 0), 0)
	Engine.time_scale = 1.0; ok(L.crowd.size() > 0 and float(L.crowd.mine) < 0, "you walked with them", L.crowd.get("mine")); ok(L.crowd.size() > 0 and L.crowd.folk[0].global_position.distance_to(a) > 10, "it moves along the street"); L._clear(); await secs(0.2)
	ok(L.protest(), "people with signs"); await secs(2.0); ok(L.crowd.folk.size() == 9, "eight and one officer"); var r := Deeds.respect(); L._sign_it(L.crowd.c); main.life._dlg[0][1].call(); ok(Deeds.respect() == r + 2, "your name on the letter"); L._sign_it(L.crowd.c); ok(not main.life.asking(), "once a day")
