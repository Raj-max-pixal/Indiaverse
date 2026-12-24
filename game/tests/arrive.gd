extends "res://tests/smoke.gd"
## The bugs of 0.9.0: phone, arriving inside buildings, a home you cannot find. --script=arrive --part=phone|chennai|nagercoil|...
func _ready() -> void:
	main = get_parent(); await secs(0.5); var part := "phone"; for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): part = q.get_slice("=", 1)
	Settings.v.npcs = 40; main.new_game("chennai" if part == "phone" else part); while main.state != 2: await get_tree().process_frame
	P = main.player
	if part == "phone": await phone_and_home()
	else: await place(part)
	print("ARRIVE %s: %d passed, %d failed" % [part, good, bad_]); get_tree().quit()
var good := 0
var bad_ := 0
func check(c: bool, t: String, x: Variant = "") -> void:
	if c: good += 1; printerr("  ok    ", t)
	else: bad_ += 1; printerr("  FAIL  ", t, "  ", x)
func place(id: String) -> void:
	if not Place.index().has(id): print("  (no ", id, ")"); return
	if World.P.id != id: main.travel(id); while main.state != 2: await get_tree().process_frame
	var W: Place = World.P; var L: Array = main.life.facilities() + main.life.homes(); var inn := 0; var off := 0; var far := 0; var fr := 0
	for f in L:
		var s := Arrive.street(W, Life.at(f), f); inn += int(Arrive.inside(W, s[0])); off += int(not W.on_road(s[0], 0.3, -1, true)); far += int(Vector2(s[0].x - f.p[0], s[0].z - f.p[2]).length() > 40); fr += int(Arrive.inside(W, Life.front(f)))
	check(inn == 0, "%s: none of %d doors lands inside a building" % [id, L.size()], inn); check(off <= L.size() / 20, "%s: all on the street" % id, off); print("        more than 40 m from the door: %d   door steps inside a house before the fix: %d" % [far, fr])
	var r := RandomNumberGenerator.new(); r.seed = 5; var b := 0; for i in 300: var s := Arrive.street(W, Vector3(r.randf_range(-W.R, W.R) * 0.95, 0, r.randf_range(-W.R, W.R) * 0.95)); b += int(Arrive.inside(W, s[0]))
	check(b == 0, "%s: 300 clicks anywhere on the map, none inside a building" % id, b)
	# really travel to some of them, and be able to walk
	var pick := []; for t in ["shoes", "jewel", "mall", "food", "hospital", "bus"]: var c: Array = L.filter(func(f): return f.t == t); if c.size() > 0: pick.append(c[0])
	pick = pick.slice(0, 4); if main.life.homes().size() > 0: pick.append(main.life.homes()[0])
	for f in pick:
		check(main.travel_pin(W.latlon(Life.at(f))), "%s: go to %s" % [id, f.t]); while main.state != 2: await get_tree().process_frame
		await secs(0.8); var g := P.global_position; var d := Life.at(f) - g; var look := Vector2(sin(P.heading), cos(P.heading)).dot(Vector2(d.x, d.z).normalized())
		check(not Arrive.inside(W, g) and main.arrive.room_at(g), "   standing free outside", g); check(look > 0.8 or Vector2(d.x, d.z).length() > 20, "   and looking at it, %.0f m off" % Vector2(d.x, d.z).length(), look)
	# put inside a building on purpose
	for q in range(0, W.bi.size() / 6, maxi(1, W.bi.size() / 6 / 3)):
		var o := W.bi[q * 6]; var m := Vector2.ZERO; var n := W.bi[q * 6 + 1]; for i in n: m += W.bv[o + i] / n
		if not Geometry2D.is_point_in_polygon(m, W.bv.slice(o, o + n)) or m.distance_to(Vector2(P.global_position.x, P.global_position.z)) > 1e9: continue
		main.world.focus = P; P.teleport(Vector3(m.x, W.height(m.x, m.y) + 0.3, m.y)); await secs(5.0); check(not Arrive.inside(W, P.global_position) and main.arrive.room_at(P.global_position), "%s: got out of a building" % id, [P.global_position, "above ground", snappedf(P.global_position.y - World.ground(P.global_position), 0.1), "inside", Arrive.inside(W, P.global_position), "room", main.arrive.room_at(P.global_position), main.arrive._in, main.life.room != null])
func press(k: int) -> void:      # a real key press, as Windows and the browser send it
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; Input.parse_input_event(e)
		for i in 6: await get_tree().process_frame
func real_keys() -> void:
	for k in [KEY_O, KEY_TAB]:
		var n := OS.get_keycode_string(k); await press(k); check(main.phone.on and main.state == main.PLAY, n + " key takes the phone out"); await secs(0.6); check(main.phone.on, n + ": it stays out")
		await press(k); check(not main.phone.on and main.state == main.PLAY, n + " key again puts it away")
		await press(k); check(main.phone.on, n + " and out again"); await press(KEY_ESCAPE); check(not main.phone.on and main.state == main.PLAY, "Esc closes the phone, not the game"); await secs(0.3)
	await press(KEY_ESCAPE); check(main.state == main.PAUSED, "Esc in the street opens the pause menu"); await press(KEY_ESCAPE); check(main.state == main.PLAY, "and closes it")
	main.bag.open(); await secs(0.3); await press(KEY_ESCAPE); check(not main.bag.on and main.state == main.PLAY, "Esc closes the bag, not the game")
	await press(KEY_M); check(main.state == main.PAUSED, "M opens the map", main.menu.page); await press(KEY_M); check(main.state == main.PLAY, "M closes it")
	var f: Dictionary = main.life.nearest("shoes", P.global_position); P.teleport(Life.front(f, 0.8)); GameState.hour = 11.0; await secs(2.5); main.end_talk()
	for n in main.traffic.people: if n.global_position.distance_to(P.global_position) < 4: n.global_position.x += 30
	await secs(0.2); await press(KEY_E); await secs(1.5); check(main.life.room != null, "E goes into the shop", main.hud._pl.text); check(main.state == main.PLAY, "without a pause menu")
	if main.life.room: main.life.go_out(); await secs(0.5)
	await secs(0.3)
func phone_and_home() -> void:
	await secs(3.0); await real_keys()
	for i in 3: await tap("phone"); await secs(0.4); check(main.phone.on and main.state == main.PLAY, "phone opens, no pause menu"); check(not main.hud._phone_icon.visible, "icon hidden while it is out"); main.phone.close(); await secs(0.5); check(main.hud._phone_icon.visible, "icon in sight")
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; main.hud._tap_phone(e); check(main.phone.on, "a click on the icon opens it"); main.phone.close()
	main.notification(NOTIFICATION_APPLICATION_FOCUS_OUT); if main.state != main.PLAY: main.resume()
	var h: Dictionary = main.life.homes()[0]; GameState.coins = 99999; GameState.home = {"place": World.P.id, "x": h.p[0], "z": h.p[2], "rent": 100, "owned": true, "due": 9}; P.teleport(Arrive.street(World.P, Life.at(h), h)[0]); await secs(1.0)
	var t: Array = main.guide._root.find_children("*", "Label3D", true, false).filter(func(l): return l.text.contains("MY HOME")); check(t.size() >= 1, "MY HOME is written at the house", t.size()); check(main.guide._root.find_children("*", "Label3D", true, false).any(func(l): return l.text == "HOUSE TO RENT"), "the others say HOUSE TO RENT")
	P.teleport(main.spawn_point()); await secs(1.0); check(main.guide._home.visible and main.guide._home.text.begins_with("MY HOME"), "floating MY HOME with the distance", main.guide._home.text)
	GameState.pin = World.P.latlon(P.global_position + Vector3(80, 0, 0)); GameState.pin_name = "Mark"; await secs(0.5); check(main.guide._pin.visible, "floating name over the mark", main.guide._pin.text)
