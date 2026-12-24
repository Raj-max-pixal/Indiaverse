extends "res://tests/arrive.gd"
## Wanted level and where the police come from. --script=police --part=chennai
func _ready() -> void:
	main = get_parent(); await secs(0.5); var id := "chennai"; for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): id = q.get_slice("=", 1)
	Settings.v.npcs = 12; Settings.v.traffic = 0; main.new_game("chennai"); while main.state != 2: await get_tree().process_frame
	if World.P.id != id: main.travel(id); while main.state != 2: await get_tree().process_frame
	P = main.player; await secs(2.0); var L: Law = main.traffic.law; var F: Force = main.force; var T: Traffic = main.traffic
	L.add("assault", false); check(L.stars() == 0, "nobody saw it: no star"); T.reported(); check(L.stars() == 0, "a call about a fight: nobody comes", L.stars())
	for i in 12: L.add("assault", true)
	check(L.stars() == 0, "fists alone bring no police", L.stars()); for i in 10: L.add("kill", true)
	check(L.stars() == 1, "ten deaths: one star", L.stars())
	var seen := {}; var first := 1e9; var t := 0.0; var bad := 0; var cops := {}
	for i in 60 * 45:
		await get_tree().physics_frame; t += 1.0 / 60; GameState.health = 100; L._seen = 20
		for o in T.people:
			if is_instance_valid(o) and o.brain.job == "police" and not cops.has(o.get_instance_id()): cops[o.get_instance_id()] = 1; var by: bool = F.units.any(func(u): return u.global_position.distance_to(o.global_position) < 8.0); if not by and t > 0.5: bad += 1
		for u in F.units: if not seen.has(u.get_instance_id()): seen[u.get_instance_id()] = u.global_position.distance_to(P.global_position); first = minf(first, t)
		if main.life.room: break
	check(seen.size() >= 1 and seen.values().min() > 90.0, "a unit starts streets away, never next to you", seen.values()); check(first > 4.0, "and not at once", first); check(bad == 0, "no officer appears without a vehicle", bad)
	check(main.life.room != null, "they reach you by road and arrest you", "%d units, %.0f s" % [seen.size(), t])
	if main.life.room: main.life.close(); main.life.go_out(); await secs(0.6)
	L.clear(); F.clear(); L.heat = 3.0; L._seen = 0.0; L.blind = 30.0; L._note(); await secs(2.0); check(L.stars() < 3, "out of sight they lose track", L.heat)
	L.clear(); for q in [[9, 0], [10, 1], [15, 2], [20, 3], [30, 4], [40, 5], [50, 6], [65, 7]]:
		while L.kills < q[0]: L.add("kill", true)
		check(L.stars() == q[1], "%d dead: %d stars" % q, L.stars())
	F.clear(); P.set_physics_process(false); var kinds := {}; var most := 0
	for i in 60 * 14: await get_tree().physics_frame; GameState.health = 100; most = maxi(most, F.units.size()); L._seen = 20; L.heat = 9.4; for u in F.units: kinds[u.kind] = 1
	check(kinds.has("special") and F.heli != null or main.life.room != null, "seven stars: special unit and helicopter", [kinds.keys(), most]); check(most <= 8, "never more than eight vehicles", most)
	print("ARRIVE police %s: %d passed, %d failed" % [id, good, bad_]); get_tree().quit()
