extends "res://tests/look.gd"
## Pictures of the running game for 0.12: rain, umbrella, rooms, times of day. --script=pic12 --part=umbrella --out=folder
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func shot(n: String, yaw: float, pitch := -0.08) -> void:
	main.cam.yaw = yaw; main.cam.pitch = pitch; main.cam.snap(); main.hud.visible = false; main.sky.running = false; main.sky.update(); get_viewport().disable_3d = false; for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_%s.png" % [arg("out", "user://"), n]); get_viewport().disable_3d = true; print("view ", n)
func go() -> void:
	Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.show_fps = false; Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.night_shut = false; Settings.apply(); GameState.reset(); GameState.mission = 99; GameState.place = arg("place", "chennai"); GameState.position = Vector3.ZERO; GameState.hour = 9.5; get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != GameState.place: await get_tree().process_frame
	while main.world.pending() > 0: await get_tree().process_frame
	await w(1.0); await call(arg("part", "umbrella")); get_tree().quit()
func umbrella() -> void:
	var P: Player = main.player; Settings.v.weather = 2; main.weather.set_rain(true, true); P.rig.hold("umbrella"); await w(2.0); var h: float = P.heading
	await shot("umb_back", h + PI + 0.5); await shot("umb_front", h + 0.6); GameInput.virtual = {"forward": 1.0}; await w(1.0); await shot("umb_walk", h + PI * 0.5); GameInput.virtual = {}
	main.life.go_in(main.life.facilities("hospital")[0]); await w(1.0); await shot("rain_room", main.cam.yaw)
func hours() -> void:
	for t in [3.0, 5.9, 6.4, 7.0, 13.0, 23.0, 0.9, 1.5, 1.9]: GameState.hour = t; main.sky.update(); await w(0.2); await shot("h%04.1f" % t, main.player.heading + PI, 0.05)
func film() -> void:
	main.menu.set_process(false); main.hud.hide(); main.show_film(); var o: Opening = main.opening; o.set_process(false)
	for x in arg("at", "3.5,6.2,7.6,10,13,17,21,27,31").split_floats(","):
		o.t = x; o._step(0.0); for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_film%04.1f.png" % [arg("out", "user://"), x]); print("view film ", x)
func dive() -> void:
	main.dive.begin(); main.dive.set_process(false); main.sky.running = false; main.sky.update()
	for x in [0.5, 1.2, 2.0, 3.0, 4.0, 4.8]:
		main.dive.t = x; main.dive._step(); get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_dive%.1f.png" % [arg("out", "user://"), x]); print("view dive ", x, main.dive._cam.global_position)
func cars() -> void:      # state colours and the view through the eyes
	var P: Player = main.player; var f := Vector3(sin(P.heading), 0, cos(P.heading)); var x := Vector3(f.z, 0, -f.x); var h0: Dictionary = World.P.head; var st: String = h0.state; var i := 0; var L := []
	var c := Camera3D.new(); add_child(c); var o: Vector3 = main.spawn_point() + Vector3(0, 400, 0); c.global_position = o + Vector3(0, 7, 17); c.look_at(o + Vector3(0, 0.6, 0)); c.current = true; main.sky.running = false
	for s in ["Tamil Nadu", "Kerala", "Maharashtra", "Delhi", "Uttar Pradesh", "Karnataka", "Telangana", "Rajasthan"]:
		h0.state = s; for q in 2: var m := Vehicle.model(["auto", "bus"][q]); add_child(m); m.global_position = o + Vector3((i - 3.5) * 3.3, 0, 6.5 - q * 7.0); m.rotation.y = 0.55; L.append(m)
		i += 1
	h0.state = st; get_viewport().disable_3d = false; await w(0.5); for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_livery.png" % arg("out", "user://")); print("view livery"); for m in L: m.queue_free()
	main.cam.cam.current = true; main.cam.look_from(2); main.cam.pitch = -0.1; await w(0.4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_eyes_foot.png" % arg("out", "user://")); print("view eyes_foot")
	for k in ["hatch", "auto", "bike"]:
		var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, P.heading), P.global_position + x * 3.0), Color(0.5, 0.05, 0.06)); main.add_child(v); main.vehicles.append(v); await w(0.1); P.enter_vehicle(v); main.cam.look_from(2); main.cam.pitch = -0.12; await w(0.8); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_eyes_%s.png" % [arg("out", "user://"), k]); print("view eyes_", k); P.leave_vehicle(); await w(0.2); main.vehicles.erase(v); v.queue_free()

func cabin() -> void:      # behind the wheel in the rain, with the panel
	var P: Player = main.player; main.sky.running = false; GameState.hour = 9.0; main.sky.update(); var v := Vehicle.make("hatch", Transform3D(Basis(Vector3.UP, P.heading), P.global_position), Color(0.5, 0.05, 0.06)); main.add_child(v); main.vehicles.append(v); await w(0.1); P.enter_vehicle(v); main.cam.look_from(2); main.cam.pitch = -0.1; await w(1.0)
	Settings.v.weather = 2; main.weather.set_rain(true, true); await w(0.6); await _snap("cab_rain"); Cabin.st(v).wipe = 2; main.cabin.set_physics_process(false); main.cabin._w = 0.72; main.cabin._wash(v, 0.0); print("view box ", Cabin.screen(v), " st ", Cabin.st(v).wipe, " ps ", v.get_meta("mats")[1].get_shader_parameter("ps")); for i in 4: await get_tree().process_frame
	await _snap("cab_wipe"); main.cabin.set_physics_process(true); main.cam.look_from(0); main.cam.yaw = v.rotation.y + 0.5; main.cam.snap(); await w(0.3); await _snap("cab_out")
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_%s.png" % [arg("out", "user://"), n]); print("view " + n)
func sport() -> void:      # the sports ground
	await go()
	var s: Fair.Site = main.fair.site("club"); print("view club ", s != null); if s == null: return
	main.player.teleport(s.position + Vector3(1.5, 0.5, 11)); main.cam.yaw = 0.35; main.player.heading = main.cam.yaw + PI; main.cam.pitch = -0.12; await w(2.5); _snap("sp_ground"); main.cam.yaw = -0.5; await w(1.0); _snap("sp_ground2")
func outdoor() -> void:      # horse, camp, climbing
	var O: Outdoors = main.outdoors; var P: Player = main.player; GameState.coins = 9000; var s: Fair.Site = main.fair.site("stable"); P.teleport(s.to_global(Vector3(0, 0.3, 6)), PI); await _ready_here(); await shot("stable", 0.3, -0.2); var h := O.hire(s); await w(0.5); await shot("horse_side", h.rotation.y + PI / 2 + PI, -0.05); GameInput.virtual = {"forward": 1.0}; await w(1.2); await shot("horse_front", h.rotation.y + 0.5, -0.02); GameInput.virtual = {}; P.leave_vehicle()
	await outdoor2()
func outdoor2() -> void:
	var O: Outdoors = main.outdoors; var P: Player = main.player; GameState.coins = 9000
	var c: Fair.Site = main.fair.site("camp"); P.teleport(c.to_global(Vector3(3.5, 0.3, 6.5)), PI); await _ready_here(); await shot("camp", 0.2, -0.2); O.start_climb(c); GameInput.virtual = {"forward": 1.0}; for i in 90: await get_tree().physics_frame
	GameInput.virtual = {}; await shot("climb", 0.5, 0.0); O._end_climb(); GameState.hour = 23.0; O.sit_fire(c, Vector3(1.5, 0, 1.75)); await w(0.5); await shot("campfire", 2.6, -0.15)
func _ready_here() -> void:
	await w(0.5); while main.world.pending() > 0: await get_tree().process_frame
	await w(0.5)
