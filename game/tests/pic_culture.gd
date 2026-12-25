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
