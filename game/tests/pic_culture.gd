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
