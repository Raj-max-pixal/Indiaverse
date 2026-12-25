extends "res://tests/new.gd"
## Living in the house: switches, windows, bell, washing, bills, repairs, pots. Run: godot --headless --fixed-fps 60 --path game -- --script=home1 --part=light
var H: House
var L: Life
var f := {}
func own(kind := "") -> void:
	Settings.v.traffic = 0; await street(); H = main.house; L = main.life; GameState.coins = 90000; GameState.hour = 12.0; GameState.day = 1; var all := L.homes(); f = all[0]
	for h in all: if h.get("rk", "home") == kind: f = h; break
	GameState.home = {"place": World.P.id, "x": f.p[0], "z": f.p[2], "rent": 0, "owned": true, "due": 99}; House.book(); H._time(); L.go_in(f); await secs(0.5)
func go(what: String, n := 0) -> void: var q: Array = L.room.spots.filter(func(s): return s[1] == what)[n]; P.teleport(L.room.position + q[0] + Vector3.UP * 0.05); await secs(0.3); await tap("interact"); await secs(0.3)
func v9_light() -> void:
	await own(); ok(H.mine() and L.room.lamps.size() == H._kit.lamps.size(), "each lamp has a room", [L.room.lamps.size(), L.room.kind])
	for i in H._kit.sw.size():
		await go("h_light", i); ok(L.asking(), "switch %d answers" % i, P.global_position - L.room.position); await _answer("Light off"); await secs(0.4); var n: int = H._kit.sw[i][0][0]; ok(not L.room.lamps[n].visible and H._lids[n].visible, "dark: " + H._kit.lamps[n]); L.close()
	var g0 := House.glow; GameState.hour = DayNight.DUSK + 1.0; await secs(1.0); ok(House.glow < 0.3, "a dark house at night is dark", [House.glow, World.night, GameState.hour, L.asking(), range(5).map(H.lit)]); await go("h_light"); await _answer("Light on"); await secs(0.4); ok(House.glow > 0.3 and L.room.lamps[0].visible, "one lamp helps", [g0, House.glow])
	await go("h_light"); await _answer("Fan"); await secs(0.4); ok(L.room.fan_any and float(L.room._fans[0].get_meta("v", 0.0)) > 0, "the fan turns", L.room._fans[0].get_meta("v", 0.0)); L.close()
	await go("h_light"); await _answer("Air"); await secs(0.4); L.close(); H.warm = 34.0; H._hours(2.0); ok(H.warm < 26, "the AC cools", H.warm); H._all_off(House.of(f)); ok(not H.lit(0) and not House.of(f).ac, "everything off")
	var w := H._shades.size(); ok(w > 0, "windows", w); for i in w: await go("h_win", i); ok(L.asking(), "window %d answers" % i); L.close()
	await go("h_win"); var a: float = H._shades[0][0].scale.x; await _answer("Close the curtains"); await secs(1.6); ok(H._shades[0][0].scale.x > a + 0.5, "curtains close", [a, H._shades[0][0].scale.x]); L.close(); await go("h_win"); await _answer("Open the window"); await secs(1.2); ok(H._shades[0][2].rotation.y < -0.4, "the window swings open", H._shades[0][2].rotation.y); L.close()
	L.go_out(); await secs(1.5); ok(House.glow == 1.0 and H._room == null, "outside nothing is left over", [House.glow, H._room, L.room]); L.go_in(f); await secs(0.5); ok(House.of(f).open.size() == 1 and not L.room.lamps[1].visible, "the house remembers")
func v9_kinds() -> void:
	await own()
	for k in ["flat", "villa", "pent"]:
		L.go_out(); await secs(0.4); var p := {"t": "home", "n": "", "p": f.p, "yaw": f.yaw, "rk": k}; L.go_in(p); await secs(0.5); ok(L.room.kind == k and L.room.lamps.size() == H._kit.lamps.size(), "%s: lamps fit" % k, [L.room.lamps.size(), H._kit.lamps.size()])
		for i in H._kit.sw.size(): await go("h_light", i); ok(L.asking(), "%s switch %d" % [k, i], P.global_position - L.room.position); L.close()
		for w in ["h_iron", "h_rack", "h_sheet"]:
			var q: Array = L.room.spots.filter(func(s): return s[1] == w)[0]; var best := ""; var bd := 9.0; for s in L.room.spots: if s[0].distance_to(q[0]) < bd and s[1] != w and s[1] != "h_fix": bd = s[0].distance_to(q[0]); best = s[1]
			P.teleport(L.room.position + q[0] + Vector3.UP * 0.05); await secs(0.4); ok(bd > 0.3 and P.global_position.distance_to(L.room.position + q[0]) < 0.5, "%s: %s can be reached" % [k, w], [best, bd])
func v9_door() -> void:
	await own(); H.ring("Nila", "woman_kurta", "friend"); await secs(0.4); ok(H.bell.size() > 0 and is_instance_valid(H.bell.fig) and H.bell.fig.global_position.distance_to(Life.front(f, 1.1)) < 0.6, "somebody stands at the real front door"); await go("exit"); ok(L.asking() and L.room != null, "the door asks")
	await _answer("Look"); await secs(0.4); ok(H._view.on and H._view._box.visible, "peephole"); await _answer("Open"); await secs(0.3); ok(not H._view.on and L.asking(), "she says something"); await _answer("Come in"); await secs(0.5); ok(H.guests.size() == 1, "she comes in")
	for i in 30: await secs(1.0); if H.guests.size() > 0 and H.guests[0].state == "here": break
	var g: Dictionary = H.guests[0]; ok(g.state == "here" and g.p.sit == 1.0, "and sits on the sofa", g.p.position); await go("h_guest"); ok(L.asking(), "you can talk"); var fed := await _answer("Make tea"); await secs(3.6); ok(fed and g.get("fed", false), "tea"); await go("h_guest"); await _answer("It is late")
	for i in 30: await secs(1.0); if H.guests.is_empty(): break
	ok(H.guests.is_empty(), "she leaves"); H.ring("Nila", "woman_kurta", "friend"); await secs(0.2); var m: int = GameState.mail.size(); H.bell.t = 0.05; await secs(0.4); ok(H.bell.is_empty() and GameState.mail.size() > m, "ignored: a message comes")
	H.ring("Nila", "woman_kurta", "festival"); await secs(0.2); await go("exit"); await _answer("Open"); await secs(0.2); var c := int(GameState.tally.get("gift_got", 0)); await _answer("Thank you"); await secs(0.2); ok(int(GameState.tally.get("gift_got", 0)) == c + 1, "a festival gift"); L.close()
	for i in 40: H.someone(); H.open_door(); L.close(); H._no_bell(); H.guests = H.guests.filter(func(q): q.p.queue_free(); return false)
	L.go_out(); await secs(0.5); House.book().key = false; ok(H.outside_door(f) and L.asking(), "without a key the door stays shut"); var o := GameState.coins; await _answer("Call a lock"); await secs(0.5); ok(L.room != null and House.book().key and GameState.coins == o - 300, "the locksmith opens it")
func v9_wash() -> void:
	await own(); Living.book().clothes = {"5": [1.0, 0.0], "6": [1.0, 0.0]}; Goods.give("washpow"); var t0: float = House.book().tank; await go("laundry"); await _answer("Start"); await secs(3.0); ok(Living.book().ready.has("wash"), "the machine runs")
	Living.book().ready.wash = 0.0; await go("laundry"); await secs(2.5); ok(int(House.book().wet) > 0 and float(House.book().tank) < t0 - 40, "wet washing, 50 litres gone", [House.book().wet, t0 - float(House.book().tank)]); await go("h_rack"); await secs(5.0); ok(int(House.book().hung) > 0, "it hangs", House.book().hung); await go("h_rack"); await secs(0.5); ok(int(House.book().hung) > 0, "still wet")
	House.book().dry_at = 0.0; await go("h_rack"); await secs(3.4); ok(int(House.book().hung) == 0 and Living.book().clothes.is_empty(), "clean and dry"); await go("h_iron"); ok(L.asking(), "ironing board"); await _answer(Goods.OUTFITS[GameState.outfit][0].left(6)); await secs(5.4); Body.book().dirt = 0.0; ok(House.smart() > 1.0, "ironed clothes: better pay", House.smart())
	GameState.day = 12; await go("h_sheet"); ok(L.asking(), "bed"); await _answer("Marigold"); await secs(5.0); ok(int(House.book().sheet) == 1 and int(House.book().sheet_day) == 12, "a fresh sheet"); ok(main.living.dirty() > 0, "the old one is washing"); await go("sleep"); await secs(0.3); H._slept = true; H._morning(); GameState.day = 30; House.book().sheet_day = 1; GameState.energy = 1.0; H._slept = true; H._morning(); ok(GameState.energy < 0.9, "an old sheet: a bad night", GameState.energy); L.close()
func v9_bills() -> void:
	await own(); var B := House.book(); B.at = House.clock(); B.tank = 500.0; var k0: float = B.kwh; H._hours(10.0); ok(float(B.kwh) > k0, "the meter counts", B.kwh); var lamps: float = B.kwh - k0; H._all_off(House.of(f)); k0 = B.kwh; H._hours(10.0); ok(float(B.kwh) - k0 < lamps * 0.6, "less with everything off", [lamps, float(B.kwh) - k0])
	B.bill_day = GameState.day - 7; H._morning(); ok(int(B.owe) > 0, "a bill", B.owe); var o: int = B.owe; H.page(); await secs(0.2); ok(main.board.on, "the house book opens"); main.board.close(); B.owe_day = GameState.day - 5; H._morning(); ok(B.off and not H.power(), "late: no power"); await secs(0.4); ok(not L.room.lamps[0].visible, "lamps are dark"); ok(H.pay_bill() and H.power() and int(B.owe) == 0, "paid: power again", o)
	B.tank = 1.0; ok(H.use([Vector3.ZERO, "bath", "", null, 0.0]), "no water, no bath"); var d := 3; while not House.dry_day(d): d += 1
	GameState.day = d; H._day = d; H._morning(); ok(float(B.tank) < 5, "dry day: the tank stays empty", d); while House.dry_day(d): d += 1
	GameState.day = d; H._day = d; H._morning(); ok(float(B.tank) >= 1000, "next morning it is full"); B.fault = {}; B.at = House.clock(); H.break_("tap"); await secs(0.4); ok(H._things.drip.emitting, "the tap drips", [B.fault, B.tank, H.home(), H.fault("tap")]); GameState.hour = 12.0; H.call_worker(); H._call_t = 0.1; await secs(0.5); ok(H.bell.get("kind", "") == "worker", "the plumber rings"); await go("exit"); await _answer("Open"); await secs(0.3); L.close(); var c := GameState.coins
	for i in 50: await secs(1.0); if B.fault.is_empty(): break
	ok(B.fault.is_empty() and GameState.coins == c - 350, "he mends it and is paid", c - GameState.coins); H.break_("light"); 
	for i in 12:
		if B.fault.is_empty(): break
		H._self("light", Vector3.INF); await secs(6.6)
	ok(B.fault.is_empty(), "you can mend it yourself"); var u := GameState.coins; H.buy("tank2"); await secs(0.5); ok(House.has_up("tank2") and H.full() == 2000.0 and GameState.coins == u - 6500, "a second tank"); main.fair.cut = true; ok(not H.power(), "power cut"); H.buy("inverter"); ok(H.power(), "the battery helps"); main.fair.cut = false
	var j := JSON.stringify(GameState.more.house); ok(JSON.parse_string(j) != null, "can be saved", j.length())
func v9_pots() -> void:
	await own(); L.go_out(); await secs(1.0); ok(H._pots != null and H._pots.get_child_count() >= 2, "pots at the door", H._pots.get_child_count() if H._pots else 0); if H._pots == null or H._pots.get_child_count() == 0: return
	var n: House.Pot = H._pots.get_child(0); ok(n.prompt().begins_with("Plant"), "empty pot", n.global_position); n.interact(P); await secs(0.2); await _answer("Spinach"); await secs(3.6); ok(n.q.k != "", "planted", n.q)
	var q0: Dictionary = n.q; for i in 6: q0.wet = GameState.day; GameState.day += 1; H._day = GameState.day; H._morning(); await secs(0.4)
	n = H._pots.get_child(0); ok(float(n.q.g) >= 1.0, "it has grown", n.q); var had := Goods.count(HouseKit.PLANTS[n.q.k][2]); n.interact(P); await secs(3.0); ok(Goods.count(HouseKit.PLANTS[n.q.k][2]) > had, "picked", HouseKit.PLANTS[n.q.k][2])
func v9_tv() -> void:
	await own(); var T: TvSet = L.room.tvs[0]; L._watch(false); await secs(1.0)
	for i in TvSet.CHANNELS.size(): T.show_channel(i); await secs(1.5); ok(T.channel == i and T._snd.stream != null and (T._who.size() > 0 or i == 1), "channel " + TvSet.CHANNELS[i], T._who.size())
	GameState.day = 3; while not House.dry_day(GameState.day + 1): GameState.day += 1
	ok(TvMore.notices()[1].contains("no town water"), "the weather channel tells of the real water cut", TvMore.notices()); House.book().off = true; await secs(0.6); ok(T.channel < 0, "no power, no television")
