extends "res://tests/pic12.gd"
func services() -> void:
	await town_()
func rounds() -> void:
	var L: Politics = main.politics; var R: Rounds = main.rounds; var P: Player = main.player; GameState.coins = 9000; R._done = {"bin": 9, "gas": 9}
	GameState.hour = 9.0; R._done = {"bin": 9, "gas": 9}
	R.start("bin"); R.van._begin(R.van.stops[0]); await until_stop(R); var v := R.van; if is_instance_valid(v): P.teleport(v.rear(4.5) + v.fwd().cross(Vector3.UP) * 3.0 + Vector3.UP * 0.3, v.rotation.y); P.cam.yaw = v.rotation.y + PI - 0.5; P.cam.pitch = -0.05; await w(1.5); await shot("bin", P.cam.yaw, P.cam.pitch)
	R._stop(); var s: Fair.Site = main.fair.site("yard"); P.teleport(s.to_global(Vector3(-1.5, 0.3, 6.5)), PI); P.cam.yaw = 0.0; P.cam.pitch = -0.08; await w(1.5); await shot("yard", P.cam.yaw, P.cam.pitch)
func town_() -> void:
	var L: Politics = main.politics; var R: Rounds = main.rounds; var P: Player = main.player; GameState.coins = 9000; R._done = {"bin": 9, "gas": 9}
	while Politics.phase() != 7: GameState.day += 1
	GameState.hour = 16.5; L._seen = {"march": 1, "protest": 1, "meeting": 1}; L.banners(P.global_position); await w(1.0); var ls: Array = L._deco.find_children("*", "Label3D", true, false); var l: Label3D = ls[0]; var f := Vector3(sin(l.rotation.y), 0, cos(l.rotation.y)); P.teleport(l.global_position + f * 4.0 + Vector3(0, -1.3, 0) + f.cross(Vector3.UP) * 1.6, l.rotation.y + PI); P.cam.yaw = l.rotation.y; P.cam.pitch = 0.02; await w(1.6); await shot("banner", P.cam.yaw, P.cam.pitch)
	if L.meeting(): var n: Node3D = L.crowd.node; P.teleport(n.to_global(Vector3(3.6, 0.3, 5.5)), n.rotation.y + PI - 0.4); P.cam.yaw = n.rotation.y - 0.35; P.cam.pitch = -0.02; await w(2.5); await shot("meeting", P.cam.yaw, P.cam.pitch)
	L.booth(); var b: Node3D = L._booth; P.teleport(b.to_global(Vector3(-1.2, 0.3, 4.6)), b.rotation.y + PI); P.cam.yaw = b.rotation.y; P.cam.pitch = -0.04; await w(1.6); await shot("booth", P.cam.yaw, P.cam.pitch); L._clear()
	if L.march(): L.crowd.s = 40.0; await w(0.6); var g: Node3D = L.crowd.folk[0]; var u := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)); P.teleport(g.global_position + u * 6.0 + u.cross(Vector3.UP) * 2.5 + Vector3.UP * 0.3, g.rotation.y + PI); P.cam.yaw = g.rotation.y; P.cam.pitch = -0.03; await w(1.2); await shot("march", P.cam.yaw, P.cam.pitch)
func until_stop(R: Rounds) -> void: for i in 300: await get_tree().process_frame; if not is_instance_valid(R.van) or R.van.hold > 3.0 and R.folk.size() > 0: return
func _at(s: Node3D, x: float, z: float, yaw: float, n: String, pitch := -0.08, sec := 1.4) -> void:
	var P: Player = main.player; var p := s.to_global(Vector3(x, 0, z)); p.y = World.ground(p + Vector3.UP * 3.0) + 0.2; P.teleport(p, yaw + PI); P.cam.yaw = yaw; P.cam.pitch = pitch; await w(sec); await shot(n, yaw, pitch)
func street1() -> void:
	GameState.hour = 9.5; var F: Fair = main.fair; await _at(F.site("love"), 1.8, 4.2, 0.35, "love", -0.02); await _at(F.site("court"), 2.4, 4.6, 0.35, "court", 0.0)
	var s: Fair.Site = F.site("custom"); await _at(s, 5.6, 5.2, 0.8, "bull", -0.06, 3.0)
	var C: Customs = main.customs; for k in ["kabaddi", "kites"]:
		for n in s.get_children(): if n is Interior.Person or n is MeshInstance3D or n is Fair.Spot or n is Label3D: n.free()
		s.folk.clear(); s.bub = null; C.ground.free(); C.ground = Node3D.new(); s.add_child(C.ground); C.kites = []; C.what = k; C.call("_make_" + k, s); await _at(s, 5.4, 8.6 if k == "kites" else 6.4, 0.6, k, 0.22 if k == "kites" else -0.12, 2.0)
func street2() -> void:
	GameState.hour = 9.5; var P: Player = main.player; var C: Customs = main.customs; if C._post: P.teleport(C._post.global_position + Vector3.UP * 0.5, 0); await w(0.8); C.begin_duty(); P.cam.yaw = float(C._post.get_meta("yaw")) + PI + 0.4; await w(1.5); await shot("crossing", P.cam.yaw, -0.12); C._duty_over(false)
	var f: Dictionary = {}; for q in World.P.head.facilities: var d := Vector2(q.p[0] - P.global_position.x, q.p[2] - P.global_position.z).length(); if d > 250 and d < 420: f = q
	GameState.coins = 500; C.share(f, 10); await w(4.0); main.life.close(); if C.ride: await shot("shareauto", C.ride.rotation.y + PI - 0.5, -0.1); C._get_down(false)
	for k in main.traffic.people.slice(0, 3): Around.mood(k, "laugh")
	var at := Vector3.INF
	for k in main.world.chunks:
		for m in main.world.chunks[k].get_children(): if at == Vector3.INF and m is MultiMeshInstance3D and m.get_meta("tree", "") == "palm" and m.has_meta("at") and m.get_meta("at").size() > 0: at = main.world.chunks[k].position + m.get_meta("at")[0]
	if at != Vector3.INF: P.teleport(at + Vector3(0.7, 0.3, 0.2), 0); await w(1.2); main.around._go_up(); if main.around.climb.size() > 0: main.around.climb.at = main.around.climb.h * 0.7; await w(0.5); await shot("palm", 0.7, 0.05)
func street3() -> void:
	GameState.hour = 9.5; var P: Player = main.player; await _at(main.fair.site("love"), 2.6, 3.2, 0.42, "love", -0.02); var at := Vector3.INF
	for k in main.world.chunks:
		for m in main.world.chunks[k].get_children(): if at == Vector3.INF and m is MultiMeshInstance3D and m.get_meta("tree", "") == "palm" and m.has_meta("at") and m.get_meta("at").size() > 0: at = main.world.chunks[k].position + m.get_meta("at")[0]
	if at != Vector3.INF: P.teleport(at + Vector3(0.7, 0.3, 0.2), 0); await w(1.2); main.around._go_up(); if main.around.climb.size() > 0: main.around.climb.at = main.around.climb.h * 0.7; await w(0.5); await shot("palm", 0.7, 0.05); main.around._down()
	GameState.day = 6; GameState.hour = 17.2; var F: Fair = main.fair; P.teleport(main.spawn_point(), 0); await w(0.8); var done := false; for i in 8: if not done: done = F.start_parade(); if not done: P.teleport(P.global_position + Vector3(60, 0, 40), 0); await w(0.3)
	if not done: return
	F.parade.s = 14.0; await w(1.0); for q in [[24.0, 3.4, "car1", 0.0], [6.0, 4.4, "car2", 0.06]]: var a := Fair.at_way(F.parade.way, F.parade.s + q[0]); var p: Vector3 = a[0] + Vector3.UP.cross(a[1]) * q[1]; var yaw := atan2(-a[1].x, -a[1].z); P.teleport(p + Vector3.UP * 0.4, yaw); P.cam.yaw = yaw + PI + 0.25; await w(1.2); await shot(q[2], P.cam.yaw, q[3])
