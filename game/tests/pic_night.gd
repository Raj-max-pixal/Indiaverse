extends Node
## Pictures of the night's work. --part= --out=
var main: Node
var out := "user://"
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func shot(n: String) -> void: await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/n_%s.png" % [out, n]); print("view ", n)
func go() -> void:
	var part := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = a.substr(7)
	while main.state != 0: await get_tree().process_frame
	await call("p_" + part); get_tree().quit()
func p_menu() -> void:
	GameState.reset(); main.new_game(); while main.state != 2: await get_tree().process_frame
	main.pause(); await shot("pause"); main.menu.open("main"); await shot("main")
var C: Camera3D
func _start(place := "", hour := 10.0) -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; GameState.reset(); if place != "": GameState.place = place
	main.new_game(place if place != "" else "chennai"); while main.state != 2: await get_tree().process_frame
	print("IN ", Time.get_ticks_msec()); GameState.hour = hour; await get_tree().create_timer(3.0).timeout
func _look(from: Vector3, to: Vector3, fov := 60.0) -> void:
	if C == null: C = Camera3D.new(); add_child(C)
	C.fov = fov; C.global_position = from; C.look_at(to); C.make_current()
func p_auction() -> void:
	await _start(); var s: Fair.Site = main.fair.site("auction"); var o := s.global_position; print("A ", Time.get_ticks_msec()); main.player.teleport(o + Vector3(0, 0.3, -1.0), PI); await get_tree().create_timer(3.0).timeout; print("B ", Time.get_ticks_msec(), " ", Engine.get_frames_drawn())
	_look(o + Vector3(6, 2.6, 9), o + Vector3(0, 1.2, -1)); await shot("auction_a"); _look(o + Vector3(2.4, 1.9, 0.9), o + Vector3(-0.3, 1.2, -3)); await shot("auction_b")
func p_wild() -> void:
	await _start(); var P0 := World.P; var W: Pets = main.pets; var p: Vector3 = main.player.global_position; var f := Vector3(sin(main.player.heading), 0, cos(main.player.heading)); var k := 0
	for i in 400:
		if W.strays.any(func(b): return b.perch): break
		W._on_roof(p + Vector3(randf_range(-50, 50), 0, randf_range(-50, 50)))
	for b in W.strays: if b.perch: _look(b.global_position + (p - b.global_position).normalized() * 4 + Vector3.UP * 1.0, b.global_position + Vector3.UP * 0.2, 45); await shot("roof"); break
	var s: Fair.Site = main.fair.site("farm"); var o := s.global_position + Vector3(s.r + 8, 0, 0); o.y = P0.height(o.x, o.z); main.player.teleport(o + Vector3(0, 1, 9), PI)
	for q in [["deer", 0, 0], ["deer", 2, 1], ["peacock", -2, 2], ["pig", 4, -2], ["elephant", -6, -5], ["hen", 1, 3]]: var b := W.add_stray(q[0], o + Vector3(q[1], 0, q[2])); b.wild = true; b.wait = 60
	await get_tree().create_timer(0.8).timeout; _look(o + Vector3(1, 1.9, 9), o + Vector3(0, 0.8, 0), 55); await shot("wild")
