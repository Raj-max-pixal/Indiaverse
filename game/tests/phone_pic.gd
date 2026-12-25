extends "res://tests/look.gd"
## Pictures of the new phone pages; the street behind them is left out so that it is quick. --script=phone_pic --out=folder
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func snap_(n: String) -> void:
	await w(0.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/ph_%s.png" % [arg("out", "user://"), n]); printerr("view ", n)
func go() -> void:
	Settings.use_preset("LOW"); Settings.v.adaptive = false; Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.night_shut = false; Settings.apply(); GameState.reset(); GameState.mission = 99; GameState.place = "nagercoil"; GameState.position = Vector3.ZERO; get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != "nagercoil": await get_tree().process_frame
	await w(2.0); var F: Phone = main.phone; main.fair.start_parade(); Seen.add("animal", "dog"); Seen.add("animal", "goat"); await w(3.0); F.open(""); await w(1.0); await snap_("home"); F.show_app("feed"); await snap_("feed")
	var L: Array = Feed.book().posts.filter(func(q): return q.k == "parade"); if L.size() > 0: main.feed._open = L[0].id; F.show_app("feed"); await snap_("watch")
	F.show_app("times"); await snap_("times"); var S: Array = main.times.stations().filter(func(s): return s[0].t == "rail"); if S.size() > 0: main.times._st = S[0][1]; F.show_app("times"); await snap_("trains")
	main.seen._tab = "animal"; F.show_app("seen"); await snap_("seen"); F.close(); await w(0.6); main.feed.go_live(); await w(6.0); await snap_("live"); get_tree().quit()
