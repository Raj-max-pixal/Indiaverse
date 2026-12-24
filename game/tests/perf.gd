extends "res://tests/smoke.gd"
## Finds what makes the game hang: rides through the streets and writes down every slow frame. --script=perf [--ngc]
func _ready() -> void:
	main = get_parent(); await secs(0.5); main.new_game("nagercoil" if "--ngc" in OS.get_cmdline_user_args() else "chennai")
	while main.state != 2: await get_tree().process_frame
	P = main.player; Settings.v.npcs = 14; Settings.v.traffic = 7; GameState.hour = 10.0; await secs(4.0)
	await run("standing", 0.0); await run("walking pace", 5.0); await run("driving", 22.0); GameState.hour = 21.0; await secs(1.0); await run("standing at night", 0.0); get_tree().quit()
func run(n: String, v: float) -> void:
	var T: Array[float] = []; var a: Vector3 = main.spawn_point(); var far := a; var bd := 0.0
	for e in range(0, World.P.elen.size(), 7): var q: Vector3 = World.P.along(e, 1.0)[0]; var d := q.distance_to(a); if d > bd and d < 900: bd = d; far = q
	var way: PackedVector3Array = World.P.route(a, far); var s := 0.0; var k := 0; var t0 := Time.get_ticks_usec(); var worst := []; var c0: int = main.world.chunks.size(); var born := 0; var had: Dictionary = main.world.chunks.duplicate()
	for i in (600 if v == 0 else 1200):
		if v > 0 and k < way.size() - 1:
			s += v / 60.0; while k < way.size() - 1 and s > way[k].distance_to(way[k + 1]): s -= way[k].distance_to(way[k + 1]); k += 1
			if k < way.size() - 1: var p := way[k].lerp(way[k + 1], s / maxf(way[k].distance_to(way[k + 1]), 0.01)); p.y = World.ground(p) + 0.3; P.global_position = p; P.velocity = Vector3.ZERO
		await get_tree().process_frame; var t := Time.get_ticks_usec(); var ms := (t - t0) / 1000.0; t0 = t; T.append(ms); var nw := 0; for c in main.world.chunks: if not had.has(c): nw += 1; had[c] = 1
		if ms > 25: worst.append([snappedf(ms, 0.1), "chunk" if nw > 0 else ""])
	var S := T.duplicate(); S.sort(); print("%-18s average %.1f ms   middle %.1f   slowest 1%% %.1f   worst %.1f   over 25 ms: %d %s" % [n, T.reduce(func(x, y): return x + y) / T.size(), S[S.size() / 2], S[int(S.size() * 0.99)], S[-1], worst.size(), str(worst.slice(0, 14))])
