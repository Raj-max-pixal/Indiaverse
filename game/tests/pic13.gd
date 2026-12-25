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
