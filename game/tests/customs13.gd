extends "res://tests/new.gd"
## Kabaddi, kites, the bull, snake boats, the share auto and one day as traffic police.
func _swap(k: String) -> void:
	var C: Customs = main.customs; C.arrive(); if C.what == k: return
	if C.ground: C.ground.free(); C.ground = null
	C.boats = []; var s: Fair.Site = main.fair.site("custom"); C.what = k; C.ground = Node3D.new(); s.add_child(C.ground); C.call("_make_" + k, s)
func _win() -> void:
	for i in 14:
		if not main.play.on: break
		main.play.hit((main.play.zone.x + main.play.zone.y) / 2)
func v9_grounds() -> void:
	await street(); var C: Customs = main.customs; ok(C.what == "bull", "Tamil Nadu has the bull", C.what); var s: Fair.Site = main.fair.site("custom"); ok(s != null, "a ground"); if s == null: return
	main.player.teleport(s.global_position + Vector3(4.6, 1.2, 7.5), 0); var lo := 99.0; var hi := -99.0; for i in 90:
		await secs(0.2); lo = minf(lo, C._bull.position.z); hi = maxf(hi, C._bull.position.z)
	ok(hi - lo > 10.0, "the bull runs", hi - lo); var c := GameState.coins; GameState.energy = 1.0; C._play("bull", 260); ok(main.play.on, "hold on"); _win(); await secs(0.2); ok(GameState.coins == c + 260, "the prize", GameState.coins - c); C._play("bull", 260); _win(); ok(GameState.coins == c + 260, "one prize a day")
	_swap("kabaddi"); await secs(0.2); var z0 := 99.0; var z1 := -99.0; for i in 30: await secs(0.2); z0 = minf(z0, C._raid.position.z); z1 = maxf(z1, C._raid.position.z)
	ok(z0 < -1.8 and z1 > 1.0, "the raider goes in and comes back", [z0, z1]); _swap("kites"); await secs(1.0); var h := INF; for q in C.kites: h = minf(h, q[0].global_position.y - q[1].global_position.y)
	ok(C.kites.size() == 6 and h > 6.0, "six kites are high", h); C._play("kites", 140); _win(); await secs(0.2); ok(int(Customs.book().get("kites", -1)) == GameState.day, "won")
func v9_boats() -> void:
	main.travel("alappuzha"); for i in 300: await secs(0.2); if main.state == main.PLAY: break
	await secs(1.0); var C: Customs = main.customs; ok(C.what == "boats", "Kerala rows", C.what); if C.boats.is_empty(): return
	var sp: Vector3 = C.ground.get_meta("bank"); main.player.teleport(sp + Vector3.UP * 0.3, 0); await secs(1.0); ok(main.player.global_position.distance_to(sp) < 3.0, "one can stand at the bank", main.player.global_position - sp); var a: Vector3 = C.boats[0][0].global_position; await secs(2.0); ok(C.boats[0][0].global_position.distance_to(a) > 1.0, "they move"); var dry := 0
	for q in C.boats: dry += int(World.P.height(q[0].global_position.x, q[0].global_position.z) > q[0].global_position.y - 0.2)
	ok(dry == 0, "on water"); C._join(); ok(main.play.on, "you row"); await secs(0.4); ok(main.player.global_position.distance_to(C.boats[0][0].global_position) < 7.0, "in the boat", main.player.global_position.distance_to(C.boats[0][0].global_position)); _win(); await secs(0.4); ok(main.player.global_position.distance_to(sp) < 4.0 and int(Customs.book().get("boats", -1)) == GameState.day, "first, and back on land")
func v9_auto() -> void:
	await street(); var C: Customs = main.customs; var L: Life = main.life; GameState.hour = 10; GameState.coins = 500; C.share_menu(); ok(L._dlg.size() > 0 or L.asking(), "places to go"); L.close(); var f: Dictionary = {}; for q in World.P.head.facilities: if Vector2(q.p[0] - main.player.global_position.x, q.p[2] - main.player.global_position.z).length() > 250 and Vector2(q.p[0] - main.player.global_position.x, q.p[2] - main.player.global_position.z).length() < 420: f = q; break
	ok(C.share(f, 10) and GameState.coins == 490, "ten rupees"); var a: Vector3 = main.player.global_position; await secs(8.0); ok(main.player.global_position.distance_to(a) > 15.0, "it drives with you inside", main.player.global_position.distance_to(a)); ok(L.asking(), "somebody talks"); L._dlg[0][1].call()
	for i in 400:
		await secs(0.25); if L.asking(): L.close()
		if C.ride == null: break
	ok(C.ride == null and L.busy.is_empty(), "it arrives"); ok(main.player.global_position.distance_to(Life.front(f, 1.6)) < 4.0, "at the right door", main.player.global_position.distance_to(Life.front(f, 1.6)))
func v9_crossing() -> void:
	Settings.v.traffic = 10; await street(); var C: Customs = main.customs; ok(C._post != null, "a crossing"); if C._post == null: return
	main.player.teleport(C._post.global_position + Vector3.UP * 0.5, 0); await secs(4.0); C.begin_duty(); ok(C.duty.size() > 0, "on duty"); var S: Signals = main.traffic._signals; var k: int = C.duty.k; var a: Vector3 = S.axis[k]; ok(S.light(k, a) == 0 and S.light(k, a.cross(Vector3.UP)) == 2, "one street goes, the other waits"); C.duty.side = 1; C._wave(); ok(S.light(k, a) == 2 and S.light(k, a.cross(Vector3.UP)) == 0, "and the other way round")
	for i in 60:
		if i % 15 == 0: print("NOTE cars ", main.traffic.cars.size(), " near ", main.traffic.cars.map(func(c): return int(c.global_position.distance_to(World.P.npos[k]))))
		await secs(1.0); if i % 9 == 8 and C.duty.size() > 0: C.duty.side = 1 - int(C.duty.side); C.duty.turns += 1; C._wave()
	print("NOTE through ", C.duty.get("through"), " angry ", C.duty.get("angry")); ok(int(C.duty.get("through", 0)) >= 4, "vehicles pass", C.duty.get("through")); if C.duty.size() > 0: C.duty.left = 0.1
	await secs(1.0); ok(C.duty.is_empty() and S.hand.is_empty() and main.life.busy.is_empty(), "the day ends"); ok(main.player.is_physics_processing(), "you can walk again")
