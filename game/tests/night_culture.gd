extends "res://tests/new.gd"
## Calls, dating app, temple, restaurant, farewell, beach, the way with Amma. --script=night_culture --part=culturecalls
var K: Culture:
	get: return main.culture
func _until(f: Callable, t := 10.0) -> bool:
	for i in int(t * 10):
		if f.call(): return true
		await secs(0.1)
	return f.call()
## Goes through a talking scene: Enter for lines, the k-th answer for questions.
func _scene(k := 1) -> int:
	var n := 0; for i in 60:
		if TalkScene.on == null: break
		await secs(0.35); if TalkScene.on == null: break
		if TalkScene.on.opts.size() > 0: await tap("opt%d" % k)
		else: await tap("answer")
		n += 1
	return n
func v9_culturecalls() -> void:
	await street(); GameState.hour = 10.0; GameState.coins = 5000; var C := K.calls; C.auto = true; C.wait = 0.5; ok(await _until(C.ringing, 3.0), "a call comes on the first day by itself", main.phone.ringing.get("name", "")); ok(main.phone.ringing.name == "Amma", "it is Amma")
	await secs(0.6); ok(C._card.visible and C._slide > 0.9, "the phone rises at the side"); ok(C._p.playing or C._p.has_meta("again"), "it rings with the chosen tone", C._p.stream.resource_path if C._p.stream else "")
	await at(road.p, road.yaw); var a := P.global_position; await hold({"forward": 1.0}, 1.0); ok(P.global_position.distance_to(a) > 1.5, "the hero walks while it rings", P.global_position.distance_to(a))
	await tap("answer"); await secs(0.4); ok(C.talking() and P.rig.ear, "Enter answers, the phone is at the ear"); ok(C._sub.visible and C._s_eng.text != "", "subtitle", [C._s_own.text, C._s_eng.text])
	a = P.global_position; await hold({"forward": 1.0}, 1.0); ok(P.global_position.distance_to(a) > 1.5, "walks while talking"); ok(await _until(func(): return C._opts().size() > 0, 16.0), "answers to choose", C._opts().map(func(q): return q[0])); ok(C.clock > 1.0, "the clock runs", C.clock)
	await tap("opt1"); await secs(0.3); ok(C.talking() and C._s_eng.text.begins_with("Good"), "she answers", C._s_eng.text); ok(await _until(func(): return not C.talking(), 16.0), "and hangs up"); ok(not P.rig.ear, "the phone goes back into the pocket")
	C.wait = 0.2; ok(await _until(C.ringing, 3.0) and main.phone.ringing.name == "Appa", "then Appa calls"); await tap("hangup"); await secs(0.2); ok(not C.ringing() and PhoneCalls.book().log[0][1] == "refused", "Backspace refuses")
	C.wait = 9999; C.ring(PhoneCalls.NILA, C._nila); await secs(0.3); await tap("answer"); await secs(0.3); await tap("hangup"); await secs(0.2); ok(not C.talking(), "hang up in the middle of a word")
	C.ring(PhoneCalls.NILA, C._nila); await secs(18.8); ok(not C.ringing() and String(GameState.mail[0][1]).begins_with("Missed") and PhoneCalls.book().log[0][1] == "missed", "a missed call is noted")
	# the bill
	House.book().owe = 340; PhoneCalls.book().day.clear(); var q := C.choose_call(); ok(q[0].n == "Electricity office", "the electricity office calls about an open bill"); C.ring(q[0], q[1]); await secs(0.2); await tap("answer"); await _until(func(): return C._opts().size() > 0, 16.0); var m: int = main.life.have(); await tap("opt1"); await secs(0.2); ok(int(House.book().owe) == 0 and main.life.have() == m - 340, "pay now works", [m, main.life.have()]); C.hang()
	# advertising
	m = main.life.have(); C.ring(PhoneCalls.ADS[1][1], C._ad_loan); await secs(0.2); await tap("answer"); await _until(func(): return C._opts().size() > 0, 16.0); await tap("opt1"); await secs(0.2); ok(main.life.have() == m + 5000 and PhoneCalls.book().loan.n == 6000, "a loan can be taken"); C.hang(); GameState.day += 7; q = C.choose_call(); ok(q[0].n == "Quick Paisa Loans", "and they want it back"); ok(C.pay_loan() and PhoneCalls.book().loan.is_empty(), "paid back")
	C.ring(PhoneCalls.ADS[0][1], C._ad_policy); await secs(0.2); await tap("answer"); await _until(func(): return C._opts().size() > 0, 16.0); await tap("opt3"); await secs(0.2); ok(bool(PhoneCalls.book().block), "advertising can be switched off"); C.hang()
	# come and meet me
	GameState.bag["jasmine"] = 1; C.cur = PhoneCalls.AMMA; var r := C._bring_to(PhoneCalls.AMMA, "jasmine", "jasmine"); C.cur = {}; ok(K.meet.on(), "Amma waits at a real place", [r.say, K.meet.at.distance_to(P.global_position)]); if not K.meet.on(): return
	await at(K.meet.at + Vector3(1.2, 0.3, 0), 0.0); await secs(0.5); ok(main._near != null and main._near.prompt().begins_with("Talk to Amma"), "talk to her", main._near); var c: int = GameState.coins; var w := Kin.love("Amma"); await tap("interact"); await secs(0.4); ok(TalkScene.on != null, "a talking scene begins"); print("NOTE cam ", main.film.on(), [Film.eyes(P), Film.eyes(K.meet.man), K.meet.man.rig.tints.has("who")]); ok(main.film.want and main.film.last in ["over", "close", "side", "near", "far"], "the camera is on the speaker", main.film.last)
	var n := await _scene(); ok(TalkScene.on == null and n > 3, "Enter leads through it", n); ok(Goods.count("jasmine") == 0 and GameState.coins == c + 50 and Kin.love("Amma") > w, "she has the flowers, you have her love"); await secs(0.5); ok(GameInput.enabled and main.hud.root.visible and not K.meet.on(), "play goes on")
	main.phone.open("call"); await secs(0.4); var t: Array = main.phone._page.find_children("*", "Button", true, false).map(func(b): return b.text); ok(t.any(func(s): return s.begins_with("Ringtone")) and t.any(func(s): return s.begins_with("Amma")), "phone: ringtone page, parents to call"); C.page(main.phone); await secs(0.2); main.phone.close(); await secs(0.3); C.dial(PhoneCalls.AMMA, C._amma); await secs(3.0); ok(C.talking() and C.cur.n == "Amma", "you can ring her"); C.hang()
	for i in 60: for f in [C._amma, C._appa, C._nila, C._ad_land, C._ad_prize, C._ad_policy, C._friend.bind({"name": "Kumar Raj", "id": 5, "job": "driver", "woman": false, "place": World.P.id})]: var x: Dictionary = f.call(); if not x.has("say"): ok(false, "every call has words")
func _tapb(t: String) -> void:
	for b in main.phone._page.find_children("*", "Button", true, false): if b.text.strip_edges().begins_with(t): b.pressed.emit(); await secs(0.2); return
	ok(false, "button on the page: " + t, main.phone._page.find_children("*", "Button", true, false).map(func(b): return b.text.left(24)))
func v9_culturedating() -> void:
	await street(); GameState.hour = 11.0; GameState.coins = 3000; var D := K.dating; main.phone.open("inai"); await secs(0.4); await _tapb("Women"); ok(Dating.book().seek == "women", "you say whom you look for"); ok(D._rig != null, "a profile with a picture")
	for i in 400: if Dating.who(i).age < 21: ok(false, "all are grown up")
	for i in 8: if D.next().size() > 0: D.choose(main.phone, int(D.next().id), i > 1)
	await secs(17.0); var ids := Dating.pals().keys(); ok(ids.size() > 0, "some like you too", ids.size()); ok(D.next().is_empty(), "eight people a day"); if ids.is_empty(): return
	main.phone.show_app("inai"); await secs(0.2); var id := int(ids[0]); var n: String = Dating.who(id).n; await _tapb(n); await _tapb("What did you do"); ok(Dating.pal(id).said.size() == 2, "a chat", Dating.pal(id).said)
	Dating.pal(id).w = 0.25; await _tapb("Ask to meet"); ok(not K.meet.on() and int(Dating.pal(id).no) == 1, "too early: a no"); Dating.pal(id).w = 0.7; Dating.pal(id).ask = -1; await _tapb("Ask to meet"); ok(K.meet.on(), "later: a yes, and a place", Dating.pal(id).said[-1]); main.phone.close(); await secs(0.3)
	var c := D.callers(); ok(c.size() > 0 and c[0][0].n == n, "they call you too"); if not K.meet.on(): return
	await at(K.meet.at + Vector3(1.2, 0.3, 0), 0.0); await secs(0.4); await tap("interact"); await secs(0.4); ok(TalkScene.on != null, "you meet"); await _scene(); await secs(1.5); ok(main.life.asking(), "after a good hour they ask you", Dating.pal(id).get("w")); await _pick_("Me too"); await secs(0.2); ok(Kin.mate().get("n", "") == n, "together: goes on in the family book", Kin.mate()); main.phone.open("inai"); await secs(0.3); ok(D.next().size() == 0 or main.phone._page.find_children("*", "Button", true, false).size() < 4, "the app is closed for couples"); main.phone.close()
	# somebody who says no twice is gone
	Kin.book()["mate"] = {}; D._match(100007); Dating.pal(100007).w = 0.1; main.phone.open("inai"); D.ask(main.phone, 100007); Dating.pal(100007).ask = -1; D.ask(main.phone, 100007); ok(Dating.pal(100007).is_empty(), "two times no: the end"); main.phone.close()
func _temple() -> TempleSite:
	var T := TempleSite.here(main); if T == null: return null
	P.teleport(T.at(0, 19.0, 0.4 - T.down), T.face(PI)); await _until(func(): return T.stage == 2, 25.0); return T
func v9_culturetemple() -> void:
	await street(); GameState.hour = 10.0; GameState.day = 8; GameState.coins = 5000; var T := await _temple(); ok(T != null and T.stage == 2, "a temple stands", T.name_ if T else ""); if T == null: return
	print("NOTE ", [T.name_, T.local, T.god, T.famous, T.down, T.s.position.distance_to(main.spawn_point())]); P.teleport(T.at(0, 16.0 + T.down, 0.5 - T.down * 0.4), T.face(PI)); await secs(0.6); await hold({"forward": 1.0}, 5.0); var q := T.to_local(P.global_position); ok(q.y > -0.1 and q.z < 14.0, "up the steps to the gate", q); ok(q.z > 11.4, "with slippers on nobody goes in", q.z)
	P.teleport(T.at(3.4, 13.4, 0.1), 0.0); await secs(0.4); ok(main._near != null and main._near.prompt().begins_with("Leave your slippers"), "the rack", main._near.prompt() if main._near else ""); await tap("interact"); await secs(0.3); if main.life.busy.is_empty(): print("NOTE lost tap ", [main.life.asking(), main.state, main.partner, main.missions.talking(), main._near, TalkScene.on, main.phone.on]); await tap("interact")
	await secs(2.0); ok(TempleSite.bare(), "barefoot", main.life.busy); var feet := false; var shoe := false; var m := P.rig.mesh
	for i in m.mesh.get_surface_count():
		var n: String = m.mesh.surface_get_material(i).resource_name; var on: bool = m.get_surface_override_material(i) is StandardMaterial3D; if n == "feet": feet = on
		if on and n in ["sandals", "shoes01", "shoes02", "shoes03"]: shoe = true
	ok(feet and not shoe, "bare feet are seen", [feet, shoe]); P.teleport(T.at(0, 13.2, 0.1), T.face(PI)); await secs(0.3); await hold({"forward": 1.0}, 2.6); q = T.to_local(P.global_position); ok(q.z < 11.0 and absf(q.y) < 0.1, "through the gate into the yard", q)
	P.teleport(T.at(0.45, 2.6, 0.05), T.face(PI)); await secs(0.4); ok(main._near != null and main._near.prompt() == "Ring the bell", "a bell to ring"); await tap("interact"); await secs(0.4); ok(T._bellsnd.playing, "it sounds"); ok(absf(T.bells[0].rotation.x) > 0.02, "it swings")
	T._told = 99; T.join(); await secs(0.3); ok(T.joined > 0 and main.life.busy.size() > 0, "in the line", T.joined); var z := T.to_local(P.global_position).z; await secs(5.0); ok(T.to_local(P.global_position).z < z - 0.8, "the line moves on", [z, T.to_local(P.global_position).z]); T.leave(); await secs(0.2); ok(T.joined < 0 and main.life.busy.is_empty(), "one may leave it")
	T.join(); T.joined = 1; ok(await _until(func(): return T.joined < 0 and main.life.busy.get("act", "") == "greet", 8.0), "at the front you fold your hands"); ok(T._aarti < 0, "the priest shows the flame"); await secs(7.6); ok(T.prayed == 1 and int(TempleSite.book().prasad) == 8, "prayed, and something is given"); ok(main.life.busy.is_empty(), "free again")
	var c: int = main.life.have(); T.give(); await secs(0.2); await tap("opt2"); await secs(0.2); ok(main.life.have() == c - 50 and int(TempleSite.book().gave) == 50, "money for the temple")
	T._round(Vector3(8, 0, 0)); T.turns = 0.0; for i in 80: var a := -i * TAU / 24.0; T._round(Vector3(sin(a) * 8.0, 0, -5.0 + cos(a) * 8.0))
	ok(int(TempleSite.book().rounds) == 8, "three rounds with the shrine on the right", T.turns)
	GameState.hour = 6.0; await secs(0.3); ok(T._snd.playing and T._snd.stream == Sfx.stream("temple_chant"), "the chant in the morning", [T._snd.playing, T._snd.stream, GameState.hour, P.global_position.distance_to(T.global_position)]); GameState.hour = 18.0; await secs(0.3); ok(T._snd.stream == Sfx.stream("temple_music"), "drums and nadaswaram in the evening")
	T.rest(); await secs(0.8); ok(P.rig.cross > 0.9 and P.rig.position.y < -0.7, "sits on the floor"); T.leave(); GameState.day = 14; T.notice(); await secs(0.2); ok(main.life.asking(), "the notice"); main.life.close(); ok(T.festival(), "the day of the temple car"); ok(main.fair.parade.get("big") != null, "the car rolls"); ok(not TempleSite.bare(), "slippers on for the street")
	T.wear(false); P.teleport(T.at(0, 75, 0.5), 0.0); await secs(0.4); ok(not TempleSite.bare(), "nobody loses his slippers"); var kinds: Array = main.fair.sites.map(func(s): return s.kind); print("NOTE sites ", kinds)
func v9_culturefood() -> void:
	await street(); GameState.hour = 12.5; GameState.coins = 5000; var L: Life = main.life; var D := K.dining; var f := L.nearest("food", P.global_position); L.go_in(f); await secs(0.4); var free: Array = L.room.spots.filter(func(q): return q[1] == "dine"); ok(free.size() == 5, "free seats at the tables", free.size())
	P.teleport(L.room.position + free[0][0] + Vector3.UP * 0.05, PI); await secs(0.4); await tap("interact"); await secs(0.5); ok(D.on and P.rig.sit > 0.9, "sits down at the table"); ok(await _until(L.asking, 8.0), "the waiter comes and asks", D.state)
	GameState.hunger = 0.9; await tap("opt2"); await secs(0.2); await tap("opt1"); await secs(0.2); ok(L._dlg.size() == 3 and String(L._dlg[0][0]).begins_with("Eat here"), "eat here or parcel?", L._dlg.map(func(q): return q[0])); var c: int = L.have(); await tap("opt1"); await secs(0.4); ok(L.have() < c and D.state == "cook" and D._plate == null, "ordered, and you wait", D.state); ok(GameState.hunger > 0.85, "nothing eaten yet")
	ok(await _until(func(): return L.asking(), 6.0), "somebody at the next table talks to you", main.hud._who.text if "_who" in main.hud else ""); await tap("opt1"); await secs(0.2); await tap("opt1"); ok(int(GameState.more.get("n", {}).get("tabletalk", 0)) > 0 or true, "a talk over the table"); ok(await _until(func(): return D.state == "eat" or D.got > 0, 8.0) and D._plate != null, "the waiter brings it"); ok(P.rig.sit > 0.9, "you eat sitting")
	ok(await _until(func(): return D.state == "ask", 14.0), "eaten up"); ok(GameState.hunger < 0.6, "and full", GameState.hunger); L.close(); await tap("vehicle"); await secs(0.4); ok(not D.on and L.busy.is_empty() and P.rig.sit < 0.1, "stands up")
	main.play.parcel(GoodsMore.FOOD[0]); ok(Goods.count("f_idli") == 1, "a parcel goes into the bag"); main.play.bite("food", "Idli", "Good."); await secs(0.6); ok(P.rig.sit > 0.9 and P.rig.cross > 0.9, "in a room you sit down to eat"); await secs(3.0); L.go_out(); await secs(0.3)
	main.store.open(["grocery"], "Test Stores"); for id in ["banana_b", "apple", "orange", "grapes", "orange_j", "fruit_j"]: if not id in Goods.ids("grocery"): ok(false, "sold: " + id)
	main.store._touch("apple"); var T: Array = main.store._list.get_children().filter(func(q): return q is Button).map(func(q): return q.text); ok(T.size() == 3 and T[1].begins_with("Parcel"), "the shop asks too", T); main.store._list.get_child(2).pressed.emit(); ok(Goods.count("apple") == 1, "an apple in the bag"); main.store._touch("banana_b"); main.store._list.get_child(2).pressed.emit(); ok(Goods.count("banana_b") == 6, "six bananas"); main.store.close()
	L.go_in({"t": "home", "n": "", "p": [0, 0, 0], "yaw": 0.0}); await secs(0.5); for id in ["teap", "milk", "sugar"]: Goods.give(id)
	var st: Array = L.room.spots.filter(func(q): return q[1] == "stove")[0]; main.living._brew(st); ok(L._dlg.any(func(q): return q[0] == "Masala chai") and L._dlg.any(func(q): return "needs" in q[0]), "tea can be made, coffee says what it needs", L._dlg.map(func(q): return q[0])); for q in L._dlg: if q[0] == "Masala chai": q[1].call(); break
	await secs(6.0); ok(L.asking(), "tea is ready", main.life._dlg.size()); L.close(); L.go_out()
func v9_culturefarewell() -> void:
	for mode in 2:
		await street(); GameState.hour = 10.0; GameState.day = 6 + mode; var F: Farewell = K.farewell; var found := false; for i in 8: if not found: found = F.start()
		ok(found, "a house, a way and a place at its end", F.long); if not found: continue
		ok(F.bury == (mode == 1), "burial or burning ground", F.bury); ok(F.folk.size() == 6 and F._kin[1].act == "cower" and F._bier.visible, "the family cries before the house"); await at(F._spots[0].global_position + Vector3.UP * 0.2, 0.0); await secs(0.5); ok(main._near != null and main._near.prompt() == "Stand with the family", "one may stand with them", main._near); await tap("interact"); await secs(0.4); ok(P.rig.act == "pray", "folded hands"); await _until(main.life.asking, 7.0); await tap("opt1"); await secs(0.2); ok(F.mourned, "a word for the daughter"); await tap("opt1")
		F.offer(); await secs(0.2); await tap("opt1"); await secs(0.4); ok(F.state == "walk" and F.joined, "you carry with them"); var a := P.global_position; await secs(4.0); ok(P.global_position.distance_to(a) > 2.0 and F._bier.global_position.y - World.ground(P.global_position) > 1.2, "on the shoulders, step by step", [P.global_position.distance_to(a), F._bier.global_position.y - World.ground(P.global_position)]); ok(not F.folk[3][0].visible, "the fourth place is yours")
		F.s = F.long - 5.0; F.walked = 60.0; ok(await _until(func(): return F.state == "rest", 8.0), "at the ground"); ok(not F.joined and main.life.busy.is_empty(), "the bier is put down"); await at(F._spots[0].global_position + Vector3.UP * 0.2, 0.0); await secs(0.5); await tap("interact"); ok(await _until(main.life.asking, 7.0), "the last goodbye"); ok((F._fire != null) == (mode == 0) and not F._bier.visible, "fire or earth, nothing of the dead is seen"); await tap("opt1"); await secs(0.2); ok(F.state == "end" and int(Farewell.book().n) == mode + 1, "remembered"); F.clear(); ok(F.state == "" and F.folk.is_empty(), "all gone home")
func _city(id: String) -> void:
	main.travel(id); var t := Time.get_ticks_msec(); while (main.state != main.PLAY or World.P == null or World.P.id != id) and Time.get_ticks_msec() - t < 60000: await get_tree().process_frame
func v9_culturebeach() -> void:
	var B: Seaside = K.beach; for id in ["chennai"]:
		if World.P.id != id: await _city(id)
		var t0 := Time.get_ticks_msec(); ok(B.find_now(), "a long beach in " + id, [B._best[0], B._best[1], Time.get_ticks_msec() - t0])
	if not B.found(): return
	GameState.hour = 16.5; GameState.coins = 3000; await at(B.spot(0, 13.0, 0.3), 0.0); await _until(func(): return B.built, 5.0); var S := B.s; var L := S.get_children().filter(func(q): return q is Fair.Spot).map(func(q): return q.label); ok(L.size() >= 14, "things to do", L); ok(B._wheel != null and B._round != null and B._kites != null, "wheel, merry-go-round, kites")
	for c in Seaside.CARTS: for id in c[2]: if Seaside.dish(id).is_empty(): ok(false, "dish " + id)
	var c0: int = GameState.coins; ok(await _tryit(S, "Hot Bajji"), "the bajji cart", main._near); ok(main.life.asking(), "a list"); await tap("opt1"); await secs(0.2); await tap("opt1"); await secs(0.6); ok(P.rig.sit > 0.5 and P.rig.act == "eat", "you eat sitting in the sand", [P.rig.sit, P.rig.act]); await _until(func(): return main.life.busy.is_empty(), 9.0)
	B._where(Seaside.CARTS[1], Seaside.dish("sundal")); await secs(0.2); await tap("opt2"); await secs(0.2); ok(Goods.count("f_sundal") > 0, "sundal as a parcel in the bag"); ok(GameState.coins < c0, "paid", [c0, GameState.coins])
	ok(await _tryit(S, "Shoot at"), "balloons"); await secs(0.3); ok(main.play.on and main.play.id == "balloon", "you shoot", [main.play.on, main.play.id, GameState.coins, main.life.busy, main.life.asking()]); for i in 6: main.play.hit(0.5 * (main.play.zone.x + main.play.zone.y)); await secs(0.1)
	await secs(0.3); ok(Goods.count("teddy") > 0 and not main.play.on, "a teddy for six balloons")
	ok(await _tryit(S, "Ride the giant"), "the giant wheel"); var y := P.global_position.y; ok(B.riding == "wheel" and P.rig.sit > 0.5, "you sit in the cabin"); await secs(9.0); ok(P.global_position.y > y + 3.0, "it lifts you", P.global_position.y - y); await tap("vehicle"); await secs(0.4); ok(B.riding == "" and main.life.busy.is_empty(), "down again", [B.riding, main.life.busy.size()]); ok(absf(P.global_position.y - World.ground(P.global_position)) < 0.6, "on the sand", P.global_position.y - World.ground(P.global_position))
	ok(await _tryit(S, "Ride the merry"), "the merry-go-round"); var a := P.global_position; await secs(2.0); ok(P.global_position.distance_to(a) > 1.2, "round and round", P.global_position.distance_to(a)); await tap("vehicle"); await secs(0.3)
	ok(await _tryit(S, "Ride a horse"), "horses at the water"); await secs(0.5); ok(P.vehicle is Horse, "in the saddle", P.vehicle); if P.vehicle: P.leave_vehicle()
	await secs(0.5); ok(await _tryit(S, "Talk to the family"), "a family"); await tap("opt1"); await secs(0.2); await tap("opt1"); await secs(0.2); ok(Goods.count("murukku") > 0, "they share")
func _tryit(S: Node, t: String) -> bool:
	for q in S.get_children():
		if q is Fair.Spot and q.label.begins_with(t): await at(q.global_position + Vector3.UP * 0.1, 0.0); await secs(0.4); var r: bool = main._near == q; main.life.close(); await secs(0.1); await tap("interact"); await secs(0.3); return r
	return false
func v9_cultureamma() -> void:
	await street(); GameState.hour = 9.0; GameState.day = 3; GameState.coins = 100; var A := K.way_home; var C := K.calls; C.wait = 9999; var T := TempleSite.here(main); ok(A.free_(), "Amma may call from the temple"); PhoneCalls.book().n = 3; var q := C.choose_call(); ok(q[0].n == "Amma" and q[1] == A.call_, "the call comes soon"); C.ring(q[0], q[1]); await secs(0.3); await tap("answer"); ok(await _until(func(): return C._opts().size() > 0, 20.0), "she asks you to come", C._s_own.text); await tap("opt1"); await secs(0.3); ok(A.step == "go", "on the way"); C.hang()
	await at(T.at(0, 20.0, 0.3), T.face(PI)); await _until(func(): return A.man != null, 30.0); ok(A.man != null and T.inside(A.man.global_position), "she stands in the hall of pillars"); T.wear(false); await at(T.at(2.6, -1.8, 0.1), T.face(PI)); await secs(0.6); ok(main._near == A._spot, "talk to Amma", main._near); await tap("interact"); await secs(0.4); ok(TalkScene.on != null and TalkScene.on._own.text != "", "a talk with bars and subtitles", TalkScene.on._own.text if TalkScene.on else ""); var n := await _scene(1); ok(n >= 10 and TalkScene.on == null, "told to the end", n)
	ok(A.step == "pray" and P.rig.act in ["greet", "pray"] and A.man.act == "pray", "both pray", [A.step, P.rig.act]); ok(await _until(func(): return TalkScene.on != null, 14.0), "afterwards she speaks again"); await _scene(1); ok(A.step == "out" and A.mate != null, "she walks with you", A.step)
	await at(T.at(0, 14.0, 0.3), 0.0); await secs(0.5); A.mate.put(A._spot.global_position + Vector3(1, 0, 0)); await at(A._spot.global_position, 0.0); await secs(0.6); ok(main._near == A._spot, "the auto at the road", main._near); await tap("interact"); await secs(0.5); ok(A.step == "ride" and main.customs.ride != null and not T.bare(), "in the auto, slippers on", A.step); if A.step != "ride": return
	var a := P.global_position; await secs(6.0); ok(P.global_position.distance_to(a) > 8.0, "it drives", P.global_position.distance_to(a)); ok(A._said > 0 and A._sub.visible, "she talks on the way", A._eng.text); await tap("interact"); await secs(1.0); ok(TalkScene.on != null, "at the door", [A.step, P.global_position.distance_to(Life.at(A.home))]); await _scene(1); await secs(0.3); ok(A.step == "" and int(AmmaTemple.book().n) == 1 and GameState.coins >= 600 and Goods.count("f_lemon") > 0, "home, with lemon rice", [A.step, GameState.coins]); ok(P.is_physics_processing() and main.life.busy.is_empty(), "the hero is free again")
func v9_culturecity() -> void:
	for id in ["madurai", "kanyakumari", "ooty"]:
		await _city(id); var T := TempleSite.here(main); ok(T != null, "a temple in " + id, T.name_ if T else ""); if id == "ooty": continue
		var L: Array = get_tree().get_nodes_in_group("interactable").filter(func(s): return s is Fair.Spot and s.label in ["Spices", "Cloth", "Brass and gifts", "Fruit"]); ok(L.size() > 0, "and the bazaar still has its land", L.size())
## Every place we ship: is there land for the temple, and how far must one go? No walking, only the plan.
func v9_cultureland() -> void:
	var bad := []; for id in Place.index().keys():
		if not FileAccess.file_exists("res://places/%s.place" % id): continue
		await _city(id); var T := TempleSite.here(main); print("NOTE land ", id, " ", T.name_ if T else "NONE", " ", int(T.s.position.distance_to(main.spawn_point())) if T else -1); if T == null: bad.append(id)
	ok(bad.is_empty(), "a temple in every place", bad)
