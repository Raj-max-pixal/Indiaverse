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
