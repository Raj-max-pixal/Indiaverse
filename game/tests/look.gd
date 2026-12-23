extends Node
## One place, several views with the same light: for comparing pictures before and after a change. --place= --at="x,z,yaw,pitch,hour;..." --tag=
var main: Node
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void: go.call_deferred()
func go() -> void:
	Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.show_fps = false; Settings.apply(); var out := arg("out", "user://"); var id := arg("place", "chennai"); var n := 0
	var L: PackedStringArray = arg("at", "-291,313,270,-0.08,9.5").split(";")
	GameState.reset(); GameState.mission = 99; GameState.place = id; GameState.position = Vector3.ZERO; GameState.hour = 9.5; get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != id: await get_tree().process_frame
	for a in L:
		var q := a.split_floats(","); get_viewport().disable_3d = true; GameState.hour = q[4]; var p := World.P.roadside(Vector3(q[0], 0, q[1]), 1.0) if q.size() > 5 else Vector3(q[0], 0, q[1]); p.y = World.P.height(p.x, p.z) + 0.4
		main.player.teleport(p); await get_tree().create_timer(0.3).timeout
		while main.world.pending() > 0: await get_tree().process_frame
		main.player.teleport(p); for i in 40: await get_tree().physics_frame
		var yaw := PI - deg_to_rad(q[2]); main.cam.yaw = yaw + PI; main.player.heading = yaw; main.cam.pitch = q[3]; main.cam.snap(); main.sky.running = false; main.sky.update(); main.hud.visible = arg("hud", "") != ""
		get_viewport().disable_3d = false; for i in 5: await get_tree().process_frame
		var P: Vector3 = main.player.global_position; print("view %d at %s, ground %.2f, surface %.2f, land %d" % [n, P, World.ground(P), World.surface(P + Vector3.UP, 2, 6), World.P.land_at(P.x, P.z)], " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_viewport().get_texture().get_image().save_png("%s/look_%s%d.png" % [out, arg("tag", ""), n]); n += 1
	for app in arg("phone", "").split(",", false):      # --phone=home,tasks,biz
		main.hud.visible = true; main.phone.open("" if app == "home" else app); await get_tree().create_timer(1.0).timeout; for i in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/phone_%s.png" % [out, app]); main.phone.close(); await get_tree().create_timer(0.5).timeout
	if arg("tris", "") != "": get_tree().paused = true; await tris(get_tree().root, {})
	get_tree().quit()
func tris(r: Node, _u: Dictionary) -> void:      # what the triangles are spent on: hide one group at a time and count again
	var by := {}; var st := [r]
	while st.size() > 0:
		var n: Node = st.pop_back(); st.append_array(n.get_children()); if not n is GeometryInstance3D or not n.is_visible_in_tree(): continue
		var key := str(n.get_meta("tree")) if n.has_meta("tree") else (str(n.name) + " " + str(n.get_parent().name)).replace("@", "").rstrip("0123456789").rstrip("_0123456789"); if by.has(key): by[key].append(n)
		else: by[key] = [n]
	var out := []; var all: int = await _count()
	for k in by:
		for n in by[k]: n.visible = false
		var c: int = await _count(); if all - c > 20000: print("view tri ", [all - c, k, by[k].size()])
		for n in by[k]: n.visible = true
	print("view all ", all, " groups ", by.size())
func _count() -> int:
	for i in 1: await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
