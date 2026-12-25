extends "res://tests/new.gd"
func v9_plaza() -> void:
	await street(); var s: Fair.Site = main.fair.site("love"); ok(s != null, "the plaza"); var c: Fair.Site = main.fair.site("court"); ok(c != null, "the court"); if s == null or c == null: return
	main.player.teleport(s.global_position + Vector3(0, 1.6, 2.0), PI); await secs(1.5); ok(absf(main.player.global_position.y - s.global_position.y - main.fair._y(s, 0, 0) - 0.09) < 0.25, "you stand on the paving", main.player.global_position.y - s.global_position.y); ok(s.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh is TextMesh).size() == 2, "letters")
	main.player.teleport(c.global_position + Vector3(0, 1.6, 1.0), PI); await secs(1.0); GameState.energy = 1.0; Around._throw(main.fair, c, main.fair._y(c, 0, 0)); ok(main.play.on, "throws"); for i in 5: main.play.hit((main.play.zone.x + main.play.zone.y) / 2); await secs(0.3)
	ok(not main.play.on, "five balls"); await secs(3.5); ok(main.around.get_children().filter(func(n): return n is MeshInstance3D).is_empty(), "the balls are gone again")
func v9_mood() -> void:
	Settings.v.npcs = 14; await street(); await secs(2.0); var n: Npc = main.traffic.people[0]; Around.mood(n, "laugh"); await secs(0.4); ok(n.find_children("*", "Sprite3D", true, false).size() == 1, "a face"); Around.mood(n, "angry"); ok(n.find_children("*", "Sprite3D", true, false).size() == 1, "only one"); await secs(2.6); ok(n.find_children("*", "Sprite3D", true, false).is_empty() and not n.has_meta("mood") and Around._up == 0, "and it goes", Around._up)
	for q in main.traffic.people: Around.mood(q, "shock")
	ok(Around._up <= 8, "never too many", Around._up)
func v9_palm() -> void:
	await street(); var A: Around = main.around; var at := Vector3.INF
	for k in main.world.chunks:
		for m in main.world.chunks[k].get_children(): if at == Vector3.INF and m is MultiMeshInstance3D and m.get_meta("tree", "") == "palm" and m.has_meta("at") and m.get_meta("at").size() > 0: at = main.world.chunks[k].position + m.get_meta("at")[0]
	ok(at != Vector3.INF, "a palm"); if at == Vector3.INF: return
	main.player.teleport(at + Vector3(0.7, 0.3, 0), 0); await secs(1.5); ok(A._spot.label != "", "climb it", A._spot.label); A._go_up(); ok(A.climb.size() > 0, "going up"); if A.climb.is_empty(): return
	GameInput.virtual["move_forward"] = 1.0; GameInput.virtual["forward"] = 1.0; await secs(3.0); ok(A.climb.at > 1.5, "higher", A.climb.at); A.climb.at = A.climb.h; var n := Goods.count("coconut"); for i in 5: A.cut()
	ok(Goods.count("coconut") > n and A.climb.nuts == 3, "three coconuts"); GameInput.virtual.clear(); await secs(0.2); ok(main.player.global_position.y - at.y > 3.0, "really up there", main.player.global_position.y - at.y); GameInput.virtual.clear(); A.climb.stage = 2; await secs(5.0); ok(A.climb.is_empty() and main.life.busy.is_empty() and main.player.is_physics_processing(), "down again"); ok(main.player.global_position.distance_to(at) < 2.5, "at the foot")
func v9_level1() -> void: await street(); _clear_in("")
func v9_level2() -> void: await _open("madurai"); _clear_in("madurai")
func v9_level3() -> void: await _open("nagercoil"); _clear_in("nagercoil")
func _clear_in(id: String) -> void:
	var bad := []; for s in main.fair.sites: if main.fair._busy_ground(s.position, s.r - 1.0): bad.append(s.kind)
	ok(bad.is_empty() and main.fair.sites.size() >= 6, id + ": open-air places keep off bus yards and rails", [bad, main.fair.sites.size()])
func v9_chariot() -> void:
	await street(); GameState.day = 6; GameState.hour = 17.5; ok(main.fair.today() == "Temple car festival", "the day", main.fair.today()); var done := false
	for i in 8: if not done: done = main.fair.start_parade(); if not done: main.player.teleport(main.player.global_position + Vector3(60, 0, 40), 0); await secs(0.3)
	ok(done and main.fair.parade.has("big"), "the car starts"); if not done: return
	var C: Chariot = main.fair.parade.big; ok(C.count >= 60 and C.near.size() >= 6, "a crowd", [C.count, C.near.size()]); var tri := 0; for g in C.groups: tri += g[0].mesh.surface_get_array_index_len(0) / 3 * g[0].instance_count
	ok(tri < 260000, "light enough", tri); main.player.teleport(C._spot.global_position + Vector3(1.4, 0.4, 0), 0); await secs(1.0); var s0: float = main.fair.parade.s; await secs(2.0); ok(main.fair.parade.s - s0 > 0.6, "it rolls", main.fair.parade.s - s0)
	var off := 0.0; for k in 12: var a := Fair.at_way(main.fair.parade.way, main.fair.parade.s + k * 2.5); off = maxf(off, absf(C._y(main.fair.parade.s + k * 2.5) - World.ground(a[0])))
	ok(off < 0.7, "feet on the street", off); GameState.energy = 1.0; C._pull(); ok(main.play.on, "at the rope"); for i in 8: main.play.hit((main.play.zone.x + main.play.zone.y) / 2); await secs(0.25)
	ok(not main.play.on and GameState.tally.get("chariot", 0) > 0, "pulled"); ok(main.life.busy.is_empty(), "free again"); main.fair._stop_parade(); await secs(0.2); ok(not is_instance_valid(C), "gone afterwards")
func v9_sand() -> void:
	main.travel("kanyakumari"); for i in 300:
		await secs(0.2); if main.state == main.PLAY: break
	await secs(0.5); var c: Vector3 = main.spawn_point(); var best := Vector3.INF
	for r in range(20, 1400, 12):
		for i in 24: var p := c + Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24)) * r; p.y = World.P.height(p.x, p.z); if best == Vector3.INF and p.y > 0.7 and p.y < 2.4 and Around.on_sand(p) and absf(World.P.height(p.x + 2, p.z) - p.y) < 0.4 and absf(World.P.height(p.x, p.z + 2) - p.y) < 0.4 and World.P.on_road(p, 2.0) == false: best = p
	ok(best != Vector3.INF, "sand", best); if best == Vector3.INF: return
	main.player.teleport(best + Vector3.UP * 0.3, 0); await secs(2.0); main.player.teleport(best + Vector3.UP * 0.5, 0); await secs(0.6); print("NOTE there ", main.player.global_position); var n0: int = main.around._n; GameInput.virtual["move_forward"] = 1.0; GameInput.virtual["forward"] = 1.0; await secs(3.0); GameInput.virtual.clear(); ok(main.around._n - n0 >= 4, "footprints", main.around._n - n0); print("NOTE at ", main.player.global_position, " from ", best, " sand ", Around.on_sand(main.player.global_position), " floor ", main.player.is_on_floor()); print("NOTE shore ", Sea.shore(best), " y ", best.y)
