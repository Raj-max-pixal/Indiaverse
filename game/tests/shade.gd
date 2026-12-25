extends "res://tests/new.gd"
## Hideouts, the dealer in old things, lost gold, couples in the street, dating at real places, locked doors.
## Run: godot --headless --fixed-fps 60 --path game -- --script=shade --part=hide
func quiet() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 0; await street(); main.force.clear(); for o in main.traffic.people.duplicate(): main.traffic.people.erase(o); o.queue_free()
	GameState.more.erase("shade"); main.shade._day = -1; main.shade._in = -1; GameState.coins = 5000
func keep(n: Npc) -> Npc: n.set_meta("keep", true); return n
func wanted(n: int) -> void: var L: Law = main.traffic.law; L.heat = Law.STEPS[n - 1] + 0.3; L._seen = 14.0; L._spot(); L._note()
func v9_hide() -> void:
	await quiet(); var S: Shade = main.shade; var L: Law = main.traffic.law; ok(S.holes.size() == 3, "three hideouts near the town", S.holes.map(func(q): return "%d m" % q.p.distance_to(main.spawn_point()))); if S.holes.is_empty(): return
	ok(S.holes.all(func(q): return not World.P.on_road(q.p, 0.5)), "none stands on a road"); ok(S.signs().is_empty(), "not on the map before you know them")
	var h: Vector3 = S.holes[0].p; await at(near(h) + Vector3(0, 0.1, 0)); await secs(0.8); ok(S.knows(0) and S.signs().size() == 1, "found by walking there, now on the map")
	# without a hideout the case goes on; with one it cools down
	var side := World.P.roadside(h + Vector3(40, 0, 40), 1.0, 1.0); await at(near(side)); wanted(3); main.force.send("police", Vector3.INF, P); await secs(1.0); ok(L.stars() == 3 and main.force.units.size() > 0, "three stars, a patrol drives", main.force.units.size())
	await at(near(h) + Vector3(0, 0.1, 0)); await secs(0.6); ok(S.hid, "nobody saw you go in"); ok(L.last_at.distance_to(h) > 40.0, "they search somewhere else", int(L.last_at.distance_to(h)))
	var cop := keep(npc(h + Vector3(5, 0, 5), "police")); cop._start("arrest", P, h); var most := 0.0; var closest := 999.0; var t := 0.0; var sent: int = main.force.stats.sent
	while L.stars() > 0 and t < 40.0:
		await secs(0.5); t += 0.5; most = maxf(most, L.heat); for u in main.force.units: closest = minf(closest, u.global_position.distance_to(h))
	ok(L.stars() == 0 and t < 30.0, "the search cools down", "%.1f s" % t); ok(main.life.room == null and L.busts == 0, "nobody arrested you"); ok(closest > 15.0, "no patrol came in", closest); ok(main.force.stats.sent == sent, "nobody new was sent"); ok(cop.global_position.distance_to(h) > 6.0, "an officer near walks away", cop.global_position.distance_to(h))
	# seen going in
	for o in main.traffic.people.duplicate(): main.traffic.people.erase(o); o.queue_free()
	main.force.clear(); await street(); await secs(0.5); wanted(2); await at(near(h) + Vector3(0, 0.1, 0)); main.traffic.law.clear(); await secs(0.3)
	await street(); await secs(0.4); var f: Vector3 = (S.holes[0].node as Node3D).global_transform.basis.z; var c2 := keep(npc(h + f * 9.0, "police")); P.teleport(near(h) + Vector3(0, 0.1, 0), 0); wanted(2); await secs(0.5); ok(S.burnt(0) and not S.hid, "seen by an officer: burnt", [S.burnt(0), S.hid, S.eyes()]); main.traffic.people.erase(c2); c2.queue_free()
	await street(); await secs(0.4); P.teleport(near(h) + Vector3(0, 0.1, 0), 0); wanted(2); await secs(1.0); ok(not S.hid, "it does not hide you today"); GameState.day += 1; GameState.hour += 0.5; await secs(0.5); wanted(2); await secs(0.5); ok(S.hid, "tomorrow it does again")
	L.add("robbery", false); await secs(0.4); ok(not S.hid and S.burnt(0), "a loud crime inside burns it"); L.clear()
	await street(); await secs(0.3); S.arrive(); ok(S.knows(0) and S.holes[0].p.distance_to(h) < 0.1, "the same place next time")
func v9_dealer() -> void:
	await quiet(); var S: Shade = main.shade; var L: Life = main.life; var D := L.facilities("dealer"); ok(D.size() == 1, "one dealer in this town", D.size()); if D.is_empty(): return
	ok(BigMap.FAC.has("dealer") and Life.title(D[0]) != "", "his sign and his name", Life.title(D[0])); await at(Life.front(D[0])); L.go_in(D[0]); await secs(0.8); ok(L.room != null and L.room.kind == "den", "his room"); var sp: Array = L.room.spots.filter(func(q): return q[1] == "boss"); ok(sp.size() > 0, "somebody to talk to"); P.teleport(L.room.position + sp[0][0] + Vector3.UP * 0.05); await secs(0.3); await tap("interact"); await secs(0.2); ok(L.asking() and str(L._dlg[0][0]).begins_with("Sell small"), "he listens", L._dlg.map(func(q): return q[0]))
	Goods.give("g_ring", 2); Goods.give("packet", 9); Goods.give("stone"); var c := GameState.coins; S.sell_one("g_ring"); ok(GameState.coins - c == S.price("g_ring") and Goods.count("g_ring") == 1, "he buys gold", GameState.coins - c); S.sell_one("stone"); for i in 9: S.sell_one("packet")
	ok(GameState.coins - c <= Shade.PAY_A_DAY and Goods.count("packet") > 0, "his box is empty after a while", GameState.coins - c); ok(Goods.use("packet", P).begins_with("This is only") and Goods.count("packet") > 0, "a packet cannot be used"); L.close(); S.tip(); ok(range(3).any(func(i): return S.knows(i)), "he tells a hideout for money"); L.go_out(); await secs(0.6)
	# a stolen vehicle
	var v := Vehicle.make("hatch", Transform3D(Basis(), Life.front(D[0], 5.0) + Vector3.UP * 0.2), Color(0.5, 0.1, 0.1)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.2); ok(S.hot().is_empty(), "he does not buy your own things"); v.stolen = true; var n: int = main.vehicles.size(); c = GameState.coins; var p1 := S.offer(v); S.sell_vehicle(v); await secs(0.1); ok(GameState.coins - c == p1 and main.vehicles.size() == n - 1, "he buys a stolen one", p1); Shade.today().cars = 2; ok(int(Shade.today().cars) == Shade.CARS_A_DAY, "two a day")
	S.vehicles_(); L.close()
	# his errands
	var H: Heist = main.heist; H.deal("fetch"); ok(H.job.k == "fetch" and main.missions.marker != Vector3.INF, "an errand: a packet"); for id in ["packet"]: GameState.bag.erase(id)
	await at(near(H.job.to)); await secs(0.5); ok(H.job.met and Goods.count("packet") == 1, "you have the packet"); c = GameState.coins; await at(near(H.job.door)); await secs(0.5); ok(H.job.is_empty() and GameState.coins > c and S.trust() == 1 and Goods.count("packet") == 0, "delivered and paid", GameState.coins - c)
	H.deal("swipe"); var k: String = H.job.kind; v = Vehicle.make(k, Transform3D(Basis(), near(H.job.door, 0.3) + Vector3(0, 0, 0)), Color.WHITE); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(0.4); ok(not H.job.met, "your own %s does not count" % k); v.stolen = true; c = GameState.coins; await secs(1.0); ok(H.job.is_empty() and GameState.coins > c, "the right vehicle, paid", GameState.coins - c); await secs(0.3); ok(P.vehicle == null, "and you stand on the street")
	H.deal("parley"); await at(near(H.job.to) + Vector3(2.0, 0, 0)); await secs(0.8); ok(H.job.met and H.job.foes.size() == 3 and L.asking(), "a boss with two helpers talks to you", H.job.get("foes", []).size()); c = GameState.coins; await _pick_("Because he sends"); await secs(0.3); ok(H.job.is_empty() and GameState.coins > c and S.trust() == 3, "settled with words", GameState.coins - c)
	H.deal("parley"); await at(near(H.job.to) + Vector3(2.0, 0, 0)); await secs(0.8); await _pick_("Because I say"); await secs(0.4); ok(H.job.has("war") and H.job.foes.any(func(q): return is_instance_valid(q) and q.state == "fight"), "or with fists"); for q in H.job.foes: if is_instance_valid(q): q.brain.health = 5; q.on_punched(P)
	await secs(0.6); ok(H.job.is_empty(), "won", H.job.keys()); main.traffic.law.clear(); S.dealer(); L.close()
func v9_loot() -> void:
	await quiet(); var S: Shade = main.shade; await secs(0.5); ok(S._at.size() >= 5, "things lie about today", S._at.map(func(q): return q[1])); var got := 0; var bag := func() -> int: return Shade.FIND.keys().reduce(func(a, id): return a + Goods.count(id), 0)
	for q in S._at.duplicate(): await at(q[0] + Vector3(1.0, 0.1, 0)); await secs(0.7); got = bag.call()
	ok(got == Shade.FINDS_A_DAY and Shade.left() == 0, "four a day, not more", got); ok(S.lying.is_empty(), "the rest is gone for today", S.lying.size()); var a0: Array = S._at.duplicate(); GameState.day += 1; await secs(0.5); ok(Shade.left() == 4 and S._at != a0, "other things tomorrow")
	# rich people
	await street(); var b: Brain = null; for i in 400: var q := Brain.make(1000 + i, World.P.head.state, "shopkeeper"); if Shade.rich(q): b = q; break
	ok(b != null, "some people are rich"); var st := Brain.make(5, World.P.head.state, "student"); ok(not Shade.rich(st), "students never"); GameState.more["loot"] = [GameState.day, 0]; GameState.day += 1
	var n: Npc = main.force.step_out(b, P.global_position + Vector3(1.0, 0, 1.0)); keep(n); await secs(0.8); ok(n.get_meta("shine", false) and n.rig.skel.get_children().any(func(c): return c.has_meta("worn")), "a gold chain you can see"); n.state = "down"; n.brain.health = 80; var c1 := Goods.count("g_chain"); main.traffic.search(n); ok(Goods.count("g_chain") == c1 + 1, "gold in the pocket search"); ok(int(GameState.more.loot[1]) >= 420, "it counts for the day's limit", GameState.more.loot)
	var sum := 0; var hit := 0; for i in 12: var m := npc(P.global_position + Vector3(2, 0, 0), "shopkeeper"); m.state = "down"; m.brain.health = 80; var c := GameState.coins; var g := Goods.count("g_chain"); main.traffic.search(m); sum += GameState.coins - c + (Goods.count("g_chain") - g) * 420; hit += 1; main.traffic.people.erase(m); m.queue_free()
	ok(sum + int(420) <= 600, "robbing twelve more brings nearly nothing", sum); Goods.give("packet", 3); main.traffic.law.add("assault_police", true); main.traffic.law.bust(P); await secs(0.5); ok(Goods.count("packet") == 0, "the police keep sealed packets"); main.life.close(); main.life.go_out()
