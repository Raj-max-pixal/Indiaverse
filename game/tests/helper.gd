extends "res://tests/smoke.gd"
## Tests of the helper in the game. Run: godot --headless --fixed-fps 60 --path game -- --script=helper --part=ask
func H() -> Helper: return main.helper
func _batch(f: String) -> void:
	var good := 0; var n := 0; var t0 := Time.get_ticks_usec(); var worst := 0
	for l in FileAccess.get_file_as_string("res://tests/%s.txt" % f).split("\n", false):
		if l.begins_with("#") or not " = " in l: continue
		var q := l.get_slice(" = ", 0); var want := l.get_slice(" = ", 1).strip_edges().split("|"); var t1 := Time.get_ticks_usec(); var r := H().ask(q); worst = maxi(worst, Time.get_ticks_usec() - t1); n += 1
		if r.id in want: good += 1
		else: printerr("  not right: %s -> %s %s, wanted %s" % [q, r.id, r.get("best", ""), "|".join(want)])
		if String(r.text).strip_edges() == "" or "{" in r.text: ok(false, "a whole answer", "%s: %s" % [q, r.text])
		for d in r.do: if String(d[0]).strip_edges() == "" or "{" in d[0]: ok(false, "a button with words", d)
		main.way = PackedVector3Array()
	ok(n > 0 and good >= n * 0.95, "questions of %s" % f, "%d of %d right = %.1f %%, %.1f ms each, slowest %.1f ms" % [good, n, 100.0 * good / n, (Time.get_ticks_usec() - t0) / 1000.0 / n, worst / 1000.0])
func v9_ask() -> void: _batch("helper_questions")
func v9_ask2() -> void: _batch("helper_questions2")
func v9_nonsense() -> void:
	var bad := 0; var n := 0; GameState.pin = Vector2.INF
	for q in FileAccess.get_file_as_string("res://tests/helper_nonsense.txt").split("\n", false):
		var r := H().ask(q); n += 1; if r.id != "dontknow": bad += 1; printerr("  too sure: %s -> %s %s" % [q, r.id, r.get("best", "")])
	ok(bad == 0, "nonsense gets an honest answer", "%d of %d" % [n - bad, n]); ok(H().ask("asdf qwer").do.size() == 3, "with three topics to touch"); ok(GameState.pin == Vector2.INF, "and no mark on the map")
func _type(k: int, u := 0, down := true) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.unicode = u; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
func _key(k: int, u := 0) -> void: _type(k, u); await secs(0.05); _type(k, u, false); await secs(0.05)
## The petrol bunk: mark, name and blue line belong to the nearest real one; no bunk on the map: says so.
func v9_mark() -> void:
	await at(road.p, road.yaw); var L: Array = main.life.facilities("fuel"); L.sort_custom(func(a, b): return Life.front(a).distance_to(P.global_position) < Life.front(b).distance_to(P.global_position)); GameState.pin = Vector2.INF; main.way = PackedVector3Array(); GameState.hour = 12.0
	var U: HelperUi = main.helper.ui; U.open(); ok(U.on and get_tree().paused and not GameInput.enabled, "the window is open, the game waits"); U.send("petrol bunk enga da iruku"); var r := H().last; var want := Life.front(L[0])
	ok(r.id == "place:fuel", "understood", r.text); ok(GameState.pin != Vector2.INF and World.P.from_latlon(GameState.pin).distance_to(Vector3(want.x, 0, want.z)) < 2.0, "the mark is at the nearest real petrol bunk", [L.size(), Life.title(L[0]), GameState.pin_name])
	ok(GameState.pin_name == Life.title(L[0]), "with its name", GameState.pin_name); ok(main.way.size() > 1 and Vector2(main.way[-1].x - want.x, main.way[-1].z - want.z).length() < 60, "the blue line leads there", main.way.size()); ok(Life.title(L[0]) in r.text, "the answer names it")
	U.close(); ok(not U.on and not get_tree().paused and GameInput.enabled, "closed: the game goes on"); await secs(0.5); ok(main.state == main.PLAY and main.way.size() > 1, "still playing with the way")
	for k in H().book.kinds:
		main.way = PackedVector3Array(); GameState.pin = Vector2.INF; var q := H().place(k, 0); var there := false; for f in main.life.facilities(k): there = true
		if there and not (q.get("marked", false) or q.get("beside", false)): ok(false, "a place that exists is marked", k)
		if q.get("none", false) and (GameState.pin != Vector2.INF or not "no " in q.text): ok(false, "nothing is made up", k)
	var none: Array = []; for k in H().book.kinds: if H().place(k, 0).get("none", false): none.append(k)
	ok(none.size() < 40, "kinds that this map does not have are said honestly", none); var c := H().ask("where is Selvam"); ok(c.id.begins_with("named:Selvam") or c.id == "dontknow", "people of the story", c.text)
	var n := H().ask("kapaleeshwarar temple enga"); ok(n.id.begins_with("named:Kapal"), "a place by its name", n.text); var f: Dictionary = main.life.facilities("salon")[-1]; n = H().ask("where is " + f.n); ok(n.id == "named:" + f.n, "a shop by its name", n.text)
## Typing never moves the player and never presses a game key.
func v9_typing() -> void:
	await at(road.p, road.yaw); var U: HelperUi = main.helper.ui; var p0 := P.global_position; await _key(KEY_F1); ok(U.on, "F1 opens it"); await secs(0.2); ok(U.edit.has_focus(), "ready to type")
	for c in "where is the map p o e f": await _key(OS.find_keycode_from_string(c.to_upper()) if c != " " else KEY_SPACE, c.unicode_at(0))
	ok(U.edit.text == "where is the map p o e f", "every letter arrives", U.edit.text); ok(U.on and main.state == main.PLAY and not main.phone.on and not main.menu.root.visible, "no phone, map or pause menu opened"); ok(P.global_position.distance_to(p0) < 0.05, "the player stands still")
	await _key(KEY_QUOTELEFT, 96); ok(U.on, "the second key types while there is text"); U.edit.text = "phone epdi open panrathu"; await _key(KEY_ENTER); ok(H().last.id == "phone", "Enter asks", H().last.text); ok(U.edit.text == "" and U.on, "ready for the next one")
	await _key(KEY_UP); ok(U.edit.text.begins_with("phone epdi"), "UP brings the question back"); await _key(KEY_ESCAPE); await secs(0.2); ok(not U.on and main.state == main.PLAY, "Esc closes only the helper", main.state)
	await _key(KEY_QUOTELEFT, 96); ok(U.on, "the second key opens it too"); await _key(KEY_F1); ok(not U.on, "F1 closes it"); await secs(0.2)
	main.phone.open(); await secs(0.3); main.phone.show_app("help"); ok(U.on and not main.phone.on, "the phone has it as an app"); U.close(); await secs(0.2); ok(GameInput.enabled, "keys work again")
	main.pause(); U.open(); ok(U.on, "from the pause menu"); U.close(); ok(main.state == main.PAUSED and get_tree().paused and not GameInput.enabled, "back in the pause menu"); main.resume(); await secs(0.2)
	main.typing.open(func(_t): pass); await secs(0.2); await _key(KEY_QUOTELEFT, 96); ok(main.typing.on and not U.on, "talking to people is not disturbed"); main.typing.close(); await secs(0.2)
	U.open(); await secs(0.1); U._press("menu:controls"); ok(main.state == main.PAUSED and main.menu.page == "controls", "a button opens the page"); main.resume(); await secs(0.2); U.open(); U._press("phone:jobs"); ok(main.phone.on and main.phone.app == "jobs", "a button opens the app"); main.phone.close(); await secs(0.2)
	U.open(); U._press("save"); ok(U._say.text in ["Saved.", "Save aagiduchu."], "saves", U._say.text); U._press("lighter"); ok(Settings.v.preset == "LOW", "lighter picture"); U._press("mission"); ok(main.way.size() > 1 or main.missions.marker == Vector3.INF, "the way to the mission", U._say.text); U._press("vehicle"); ok(main.way.size() > 0, "the way to a vehicle", U._say.text); U._press("street"); ok(not U.on, "back on the street"); await secs(0.3); ok(GameInput.enabled and not get_tree().paused, "and playing")
	GameState.hunger = 0.3; ok("food 70%" in H().topic("hungry", 0).text, "the needs as the bars show them", H().topic("hungry", 0).text.right(60))
	for l in 3: ok(not "{" in H().keys("{k:phone} {k:helper} {k:punch}", l), "real keys", H().keys("{k:phone} {k:helper} {k:punch} {k:interact} {k:forward}", l))
	H().pad = true; ok(H().key_name("phone") == "CROSS UP", "gamepad names", H().key_name("vehicle")); H().pad = false; Touch.on = true; ok(H().key_name("interact") == "TALK / TAKE", "finger names"); Touch.on = false
	GameInput.rebind("phone", KEY_F7); ok("F7" in H().topic("phone", 0).text, "own keys: the new one is named", H().topic("phone", 2).text.left(20)); GameInput.keys_back(); ok("TAB" in H().topic("phone", 0).text, "and the old one after that")
	var ev := InputEventKey.new(); ev.physical_keycode = KEY_9; var old := InputMap.action_get_events("phone"); InputMap.action_erase_events("phone"); InputMap.action_add_event("phone", ev); ok("9" in H().topic("phone", 0).text, "a changed key shows at once", H().topic("phone", 0).text.left(20)); InputMap.action_erase_events("phone"); for e in old: InputMap.action_add_event("phone", e)
func v9_stuck() -> void:
	Settings.v.helper = true; Settings.v.helper_lang = 1; GameState.more["helper"] = 2; var N: HelpNotice = main.helper.ui.notice; var U: HelperUi = main.helper.ui; N.clock = 1000; N._quiet = 0; await at(road.p, road.yaw); GameState.more["helper"] = 2; U.card.hide()
	await hold({"forward": 1.0}, 5.0); await hold({"back": 1.0}, 3.0); ok(not U.card.visible, "walking freely: no card")
	var box := StaticBody3D.new(); for a in 4: var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = Vector3(3, 4, 0.4); s.position = Vector3(0, 1, 0.8).rotated(Vector3.UP, a * PI / 2); s.rotation.y = a * PI / 2; box.add_child(s)
	box.collision_layer = 0xff; main.add_child(box); box.global_position = P.global_position; GameInput.virtual = {"forward": 1.0}; var t := 0.0; while t < 12 and not U.card.visible: await secs(0.25); t += 0.25
	GameInput.virtual = {}; ok(U.card.visible and t > 5, "walled in: help is offered", "%.1f s, %s" % [t, U._c1.text]); await secs(0.3); await _key(KEY_F1); ok(U.on and H().say_.say.size() > 0 and "nearest street" in U._say.text, "the key opens the right answer", U._say.text.left(60)); U.close(); await secs(0.2)
	await hold({"forward": 1.0}, 9.0); ok(not U.card.visible, "quiet for a long time after that"); box.queue_free(); await secs(0.2)
	N._quiet = 0; N._wait.clear(); for i in 3: GameState.toast.emit("Not enough money", "Test"); await secs(0.2)
	ok(U.card.visible and U._card_id == "money", "the same failure three times", U._card_id); U.card.hide(); for i in 5: GameState.toast.emit("Out of time", "Test"); await secs(0.2)
	ok(not U.card.visible, "only one offer in ten minutes"); N._quiet = 0; N._wait.clear(); N._bad.clear(); N._goal = Vector3.INF; N._away = 0; main.way = PackedVector3Array(); main.missions.marker = P.global_position + road.d * 700; await secs(1.0); N._away = N.FAR_TIME; await secs(0.3)
	ok(U.card.visible and U._card_id == "whatnow", "far from the mission for long", [U._card_id, N._away]); U.card.hide()
	Settings.v.helper = false; N._quiet = 0; N._wait.clear(); for i in 4: GameState.toast.emit("Out of time", "Test"); await secs(0.1)
	ok(not U.card.visible, "switched off in the settings: no card"); U.open(); ok(U.on, "the key still works"); U.close(); Settings.v.helper = true
	GameState.more.erase("helper"); N._quiet = 0; N._bad.clear(); await secs(0.6); ok(U.card.visible and "petrol" in U._c1.text, "the first hint", U._c1.text); U.card.hide(); await secs(1.0); ok(not U.card.visible and GameState.more.has("helper"), "only once"); Settings.v.helper_lang = 0
func v9_ask3() -> void: _batch("helper_questions3")
func v9_ask4() -> void: _batch("helper_questions4")
func v9_ask5() -> void: _batch("helper_questions5")
func v9_ask6() -> void: _batch("helper_questions6")
func v9_ask7() -> void: _batch("helper_questions7")
