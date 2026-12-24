extends "res://tests/new.gd"
## Pictures of the running game for 0.12. --script=pic12 --part=umbrella --out=folder
func shot(n: String) -> void:
	get_viewport().disable_3d = false; main.hud.visible = false; for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; var out := "user://"; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	get_viewport().get_texture().get_image().save_png("%s/p12_%s.png" % [out, n]); print("view ", n); get_viewport().disable_3d = true
func street() -> void: get_viewport().disable_3d = true; Settings.v.weather = 2; await super()
func v9_umbrella() -> void:
	Settings.v.adaptive = false; Settings.v.npcs = 10; GameState.hour = 9.5; await street(); main.weather.set_rain(true, true); main.sky.running = false; main.sky.update(); P.rig.hold("umbrella"); await secs(2.5); main.hud.visible = false
	P.heading = road.yaw; main.cam.yaw = road.yaw + PI + 0.5; main.cam.pitch = -0.1; main.cam.snap(); await secs(0.5); await shot("umb_back"); main.cam.yaw = road.yaw + 0.5; main.cam.snap(); await secs(0.4); await shot("umb_front")
	GameInput.virtual = {"forward": 1.0}; await secs(1.2); await shot("umb_walk"); GameInput.virtual = {}
	var f: Dictionary = main.life.facilities("hospital")[0]; main.life.go_in(f); await secs(1.0); await shot("rain_room"); main.life.go_out()
