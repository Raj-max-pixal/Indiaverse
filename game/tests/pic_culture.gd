extends "res://tests/pic12.gd"
## Pictures of temple, calls, restaurant, farewell, beach. --script=pic_culture --part=culturecall --out=folder
var K: Culture:
	get: return main.culture
func snap(n: String) -> void:
	get_viewport().disable_3d = false; main.sky.update(); for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/pc_%s.png" % [arg("out", "user://"), n]); print("view ", n); get_viewport().disable_3d = true
var _c: Camera3D
func look(n: String, from: Vector3, at: Vector3, fov := 50.0) -> void:
	if _c == null: _c = Camera3D.new(); add_child(_c); _c.far = 1500
	main.hud.visible = false; _c.global_position = from; _c.look_at(at); _c.fov = fov; _c.current = true; await snap(n); main.cam.cam.current = true
func P_at(p: Vector3, yaw := 0.0) -> void: main.player.teleport(Vector3(p.x, World.ground(p + Vector3.UP * 0.2) + 0.2, p.z), yaw)
func settle(t := 1.0) -> void: await w(t); while main.world.pending() > 0: await get_tree().process_frame
func culturecall() -> void:
	main.hud.visible = true; var C := K.calls; C.ring(PhoneCalls.AMMA, C._first); await w(1.2); await snap("call1"); C.answer(); await w(2.0); await snap("call2"); for i in 60: if C._opts().is_empty(): await w(0.3)
	await snap("call3"); C.hang(); K.meet.ask(PhoneCalls.AMMA, K.meet.find("food"), C._handover.bind("jasmine", "jasmine")); GameState.bag["jasmine"] = 1; P_at(K.meet.at + Vector3(1.3, 0, 0.2)); await settle(2.0); K.meet._start(); await w(1.6); await snap("scene1"); TalkScene.on.next(); await w(1.4); await snap("scene2"); TalkScene.on.next(); await w(1.4); await snap("scene3")
	TalkScene.drop(); main.phone.open("call"); await w(1.0); await snap("phonepage")
func _temple_up() -> TempleSite:
	var T := TempleSite.here(main); print("NOTE temple ", T.name_ if T else "none", " ", T.s.position if T else 0, " down ", T.down if T else 0); P_at(T.at(0, 30)); for i in 400: if T.stage < 2: await w(0.1)
	main.world.pending(); return T
func culturetemple() -> void:
	GameState.hour = 9.5; var T := await _temple_up(); P_at(T.at(0, 22)); await settle(1.0); main.hud.visible = false; await look("t_front", T.at(-7, 27, 3.0), T.at(0, 11, 6.0), 62); await look("t_gate", T.at(1.8, 19.0, 1.5), T.at(-0.6, 12, 2.7), 60); T.wear(false); main.player.teleport(T.at(0, 8.0, 0.1), T.face(PI)); await settle(0.6); await look("t_yard", T.at(-7.4, 9.4, 1.9), T.at(1.0, 0, 2.2), 66)
	await look("t_hall", T.at(0.75, 3.6, 1.65), T.at(-0.1, -7, 1.7), 66); T._start_aarti(); await w(1.2); await look("t_shrine", T.at(0.3, -5.6, 1.6), T.at(0, -11, 1.25), 52)
func culturefood() -> void:
	GameState.hour = 12.5; GameState.coins = 5000; var L: Life = main.life; var f := L.nearest("food", main.player.global_position); L.go_in(f); await w(0.6); var q: Array = L.room.spots.filter(func(x): return x[1] == "dine")[0]; K.dining.sit(q[3][0], q[3][1], q[3][2]); main.play.order(f, GoodsMore.FOOD[3]); for i in 80: if K.dining.got < 0.3: await w(0.1)
	main.hud.visible = true; await snap("food1"); L.close(); await look("food2", main.player.global_position + Vector3(1.5, 1.6, -1.3), main.player.global_position + Vector3(0, 0.8, 0), 60)
func culturebeach() -> void:
	GameState.hour = 16.8; var B: Seaside = K.beach; var id := arg("city", "chennai"); if World.P.id != id: main.travel(id); while main.state != main.PLAY or World.P.id != id: await get_tree().process_frame
	print("NOTE beach ", B.find_now(), " ", B._best); P_at(B.spot(-2, 14.0)); await settle(3.0); await look("b_all", B.spot(-31, 30.0, 7.0), B.spot(2, 14, 1.0), 62); await look("b_carts", B.spot(-15, 10.0, 1.7), B.spot(-18, 20, 1.5), 62)
	await look("b_rides", B.spot(10, 14.0, 1.8), B.spot(9.5, 28, 3.4), 72); await look("b_sea", B.spot(3, 19.0, 2.2), B.spot(-6, -10, 1.6), 62); B.ride("wheel", 0); for i in 80: if B._cab(B._seat).y < 8.0: await w(0.2)
	await look("b_top", B.spot(24, 14.0, 7.5), main.player.global_position + Vector3.UP * 1.0, 50); GameState.hour = 19.6; await w(0.5); await look("b_night", B.spot(-6, 9.0, 1.9), B.spot(4, 26, 2.6), 70)
func culturefarewell() -> void:
	for mode in 2:
		GameState.hour = 10.0; GameState.day = 6 + mode; var F: Farewell = K.farewell; for i in 10: if F.state == "": F.start()
		print("NOTE farewell ", F.state, " ", F.long); if F.state == "": continue
		var X := F._camp.global_transform; if mode == 0: P_at(X * Vector3(0.2, 0, 1.4), F._camp.rotation.y + PI); await settle(2.0); main.player.rig.act = "pray"; await look("f_home", X * Vector3(-3.4, 1.9, 4.6), X * Vector3(0, 0.8, 0), 55); F.carry(); await w(9.0); var c := F._bier.global_position; var d := (F._bier.global_transform.basis.z * Vector3(1, 0, 1)).normalized(); await look("f_walk", c + d * 5.5 + d.cross(Vector3.UP) * 3.0 + Vector3.UP * 0.4, c - Vector3.UP * 0.4, 55)
		else: F.go(); P_at(F._end + Vector3(0, 0, 6))
		F.s = F.long - 3.5; for i in 60: if F.state != "rest": await w(0.2)
		X = F._ground.global_transform; P_at(X * Vector3(0.6, 0, 2.8), F._ground.rotation.y + PI); await settle(2.0); if mode == 0: F._light()
		await w(1.5); await look("f_ground%d" % mode, X * Vector3(-3.6, 2.0, 5.6), X * Vector3(0, 0.9, 0), 58); F.clear()
func culturewalk() -> void:
	GameState.hour = 10.0; GameState.day = 6; var F: Farewell = K.farewell; for i in 10: if F.state == "": F.start()
	F.carry(); await w(3.0); await settle(0.5); F.s = 14.0; F._walk(0.02); for i in 40: F._walk(0.1)
	var c := F._bier.global_position; var d := (F._bier.global_transform.basis.z * Vector3(1, 0, 1)).normalized(); await look("f_walk", c + d * 5.5 + d.cross(Vector3.UP) * 3.0 + Vector3.UP * 0.4, c - Vector3.UP * 0.4, 55)
	F.s = F.long - 3.5; for i in 60: if F.state != "rest": await w(0.1)
	var X := F._ground.global_transform; P_at(X * Vector3(0.6, 0, 2.8), F._ground.rotation.y + PI); await settle(0.5); F._light(); await w(1.2); await look("f_ground0", X * Vector3(-3.6, 2.0, 5.6), X * Vector3(0, 0.9, 0), 58)
func cultureshrine() -> void:
	GameState.hour = 9.5; var T := await _temple_up(); T.wear(false); main.player.teleport(T.at(0.35, -4.2, 0.1), T.face(PI)); await settle(0.4); T._start_aarti(); await w(1.2); await look("t_shrine", T.at(0.3, -5.6, 1.6), T.at(0, -11, 1.25), 52); await look("t_hall", T.at(0.75, 3.6, 1.65), T.at(-0.1, -7, 1.7), 66)
