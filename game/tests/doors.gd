extends "res://tests/arrive.gd"
## Can every door of a place be opened with a real E press after standing there a while? --script=doors --part=chennai
var _said := []
func _ready() -> void:
	GameState.toast.connect(func(a, b): _said = [a, b])
	main = get_parent(); await secs(0.5); var part := "chennai"; for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): part = q.get_slice("=", 1)
	Settings.v.npcs = 0; Settings.v.traffic = 0; for q in ["night_shut", "events", "attacks"]: Settings.v[q] = false
	main.new_game(part); while main.state != 2: await get_tree().process_frame
	P = main.player; GameState.hour = 11.0; var L: Array = main.life.facilities().filter(func(f): return f.t != "atm"); var step := maxi(1, L.size() / 14); var seen := {}
	for i in L.size():
		var f: Dictionary = L[i]; if seen.has(f.t) and i % step != 0: continue
		seen[f.t] = 1; P.teleport(Life.front(f, 0.6)); main.arrive.soon(); await secs(0.5); await press(KEY_E); await secs(0.25); check(main.life.room != null or main.store.on, "%s %s opens" % [f.t, f.n], [P.global_position.distance_to(Life.front(f)), main.hud._pl.text, _said, main.partner != null, main.life.asking(), main.phone.on, main.state, GameInput.enabled])
		if main.store.on: main.store.close()
		if main.life.room: main.life.go_out()
	print("DOORS %s: %d passed, %d failed" % [part, good, bad_]); get_tree().quit()
