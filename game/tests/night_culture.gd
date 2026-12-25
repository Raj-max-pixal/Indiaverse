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
