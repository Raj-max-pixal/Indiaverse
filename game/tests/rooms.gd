extends Node
## Pictures of the insides: --script=rooms --only=home,mall --out=folder
var main: Node
const V := {"home": [["hall", "home", Vector3(1.6, 1.7, 4.6), Vector3(-5.5, 0.8, 1.6)], ["tv", "home", Vector3(-2.3, 1.45, 3.3), Vector3(-6.6, 0.9, 2.6)], ["kitchen", "home", Vector3(2.6, 1.7, 4.8), Vector3(6.0, 0.8, 1.2)], ["bath", "home", Vector3(1.0, 1.7, -0.3), Vector3(1.9, 0.7, -4.6)], ["bed", "home", Vector3(-1.0, 1.75, -0.5), Vector3(-5.0, 0.4, -3.8)], ["study", "home", Vector3(3.6, 1.7, -0.4), Vector3(5.6, 0.7, -4.4)]],
	"shops": [["clothes", "clothes", Vector3(1.6, 1.8, 3.6), Vector3(-1.6, 0.9, -2.5)], ["shoes", "shoes", Vector3(1.6, 1.7, 2.6), Vector3(-1.6, 0.7, -3.0)], ["access", "access", Vector3(1.2, 1.7, 2.0), Vector3(-1.4, 0.9, -3.0)], ["jewel", "jewel", Vector3(1.0, 1.7, 2.2), Vector3(-1.6, 0.8, -3.0)], ["mobile", "mobile", Vector3(1.0, 1.7, 2.6), Vector3(-1.6, 0.8, -3.0)], ["electric", "electric", Vector3(1.2, 1.7, 3.2), Vector3(-1.0, 0.9, -3.0)], ["flower", "flower", Vector3(1.4, 1.7, 2.4), Vector3(-1.4, 0.6, -3.0)]],
	"more": [["gift", "gift", Vector3(1.2, 1.6, 2.6), Vector3(-1.4, 0.7, -3.0)], ["books", "books", Vector3(1.6, 1.7, 2.8), Vector3(-1.8, 0.8, -3.0)], ["sports", "sports", Vector3(1.2, 1.6, 2.6), Vector3(-1.4, 0.7, -3.0)], ["bakery", "bakery", Vector3(1.0, 1.7, 2.6), Vector3(-1.0, 0.8, -3.0)], ["salon", "salon", Vector3(1.8, 1.7, 2.6), Vector3(-1.6, 0.8, -3.5)], ["grocery", "grocery", Vector3(1.6, 1.7, 3.0), Vector3(-1.8, 0.5, -2.0)], ["pharmacy", "pharmacy", Vector3(1.6, 1.7, 3.0), Vector3(-0.5, 0.9, -3.0)]],
	"mall": [["mall1", "mall", Vector3(-16.0, 2.0, 1.4), Vector3(4.0, 1.2, -1.5)], ["mall2", "mall", Vector3(1.0, 1.7, 8.0), Vector3(-1.5, 1.6, -4.0)], ["mall3", "mall", Vector3(12.0, 1.7, -1.6), Vector3(14.5, 0.9, 7.0)], ["film", "cinema", Vector3(2.0, 2.6, 7.5), Vector3(0, 2.4, -8.0)], ["film2", "cinema", Vector3(0.2, 1.7, -4.0), Vector3(2.0, 0.8, 8.0)]]}
const N := {"n1": [["showroom", "motors", "", Vector3(1.5, 2.2, 6.0), Vector3(-3.0, 0.8, -2.0)], ["showroom2", "motors", "", Vector3(-8.0, 2.4, 6.0), Vector3(4.0, 0.7, -1.0)], ["flat", "home", "flat", Vector3(2.8, 1.8, 3.4), Vector3(-2.0, 0.8, -1.5)], ["villa", "home", "villa", Vector3(6.5, 2.2, 6.0), Vector3(-4.0, 1.4, -2.0)]],
	"n2": [["pent", "home", "pent", Vector3(6.5, 1.9, 5.0), Vector3(-3.0, 0.8, -2.0)], ["lobby", "hotel", "", Vector3(5.6, 1.9, 5.0), Vector3(-2.0, 1.2, -3.0)], ["hroom", "hotel", "hotelroom", Vector3(2.8, 1.8, 1.6), Vector3(-1.6, 0.7, -2.6)], ["upper", "mall", "", Vector3(-14.0, 7.4, 1.4), Vector3(6.0, 6.2, -1.5)]],
	"n3": [["hyper", "mall", "", Vector3(-4.6, 7.4, 4.0), Vector3(-14.0, 6.4, 7.0)], ["coffee", "coffee", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 1.0, -2.5)], ["fish", "fishshop", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.0, 0.9, -2.5)], ["laptops", "laptops", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 0.9, -2.5)]],
	"n6": [["school", "school", "", Vector3(4.2, 2.2, 3.6), Vector3(-1.5, 0.9, 0.0)], ["bankh", "bank", "", Vector3(4.2, 2.2, 3.6), Vector3(-1.5, 0.9, -2.0)]],
	"n5": [["campus", "college", "", Vector3(-1.0, 2.6, 7.2), Vector3(3.0, 0.9, 1.0)], ["class", "college", "", Vector3(-1.4, 2.2, -2.0), Vector3(-7.5, 1.0, -6.0)], ["lab", "college", "", Vector3(11.0, 2.4, -2.0), Vector3(4.0, 0.8, -6.5)], ["canteen", "college", "", Vector3(11.0, 2.4, 2.2), Vector3(6.5, 0.9, 6.5)]],
	"n4": [["pizza", "pizza", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 1.0, -2.5)], ["meat", "meat", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 1.0, -2.5)], ["veg", "vegetables", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 0.8, -2.5)], ["tailor", "tailor", "", Vector3(1.6, 1.8, 3.4), Vector3(-1.6, 1.0, -2.5)]]}
func _new(g: String) -> void:
	GameState.hour = 12.5
	for q in N[g]:
		var p: Vector3 = main.spawn_point(); var F := {"t": q[1], "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}; if q[2] != "": F["rk"] = q[2]
		main.life.go_in(F); var R: Interior = main.life.room; main.player.rig.visible = false; if q[4].y > 5.6: main.player.teleport(R.position + q[4])
		var cam: Camera3D = get_child(0); cam.global_transform = Transform3D(Basis(), R.position + q[3]).looking_at(R.position + q[4]); cam.current = true; await _shot(q[0], 14); print(q[0], " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _fleet() -> void:
	var p: Vector3 = main.spawn_point(); main.life.go_in({"t": "club", "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}); var R: Interior = main.life.room; main.player.rig.visible = false; var cam: Camera3D = get_child(0); var env := OmniLight3D.new(); env.omni_range = 40; env.light_energy = 3; add_child(env); env.global_position = R.position + Vector3(4, 14, 24)
	var ks := ["cycle", "escooter", "cruiser", "streetbike", "racer", "sedan", "luxury", "van", "tipper", "coach"]
	for k in ks:
		var m := Vehicle.model(k, Color(0.55, 0.05, 0.05) if k in ["racer", "cycle"] else (Color(0.05, 0.14, 0.42) if k in ["streetbike", "sedan"] else Color(0.8, 0.8, 0.78)), false); add_child(m); m.global_position = R.position + Vector3(0, 10, 20); var L: float = Vehicle.SPECS[k].size.z; var r := TrafficCar.driver(k, 5); if r: m.add_child(r)
		cam.global_transform = Transform3D(Basis(), m.global_position + Vector3(L * 0.85, 1.0 + L * 0.22, L * 0.95)).looking_at(m.global_position + Vector3(0, 0.6 + L * 0.03, 0)); cam.current = true; await _shot("v_" + k, 3); print(k, " draws"); m.queue_free()
func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + n + "="): return a.get_slice("=", 1)
	return d
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset(arg("preset", "MEDIUM")); Settings.v.adaptive = false; Settings.v.vsync = false; Settings.apply(); get_viewport().disable_3d = true
	while main.state != 0: await get_tree().process_frame
	if arg("only", "") == "out_quarter": var c0 := Camera3D.new(); c0.fov = 66; add_child(c0); main.menu.hide(); GameState.hour = 10; await _out_quarter(); get_tree().quit(); return
	GameState.reset(); GameState.mission = 99; GameState.place = arg("place", "chennai"); GameState.hour = 10; main._enter(); while main.state != 2: await get_tree().process_frame
	var was := ""; var cam := Camera3D.new(); cam.fov = 66; cam.far = 80; add_child(cam); main.hud.hide()
	if arg("only", "") in N: await _new(arg("only", "")); get_tree().quit(); return
	if arg("only", "").begins_with("out_"): await call("_" + arg("only", "")); get_tree().quit(); return
	if arg("only", "") == "fleet": await _fleet(); get_tree().quit(); return
	if arg("only", "") == "ui": await _ui(); get_tree().quit(); return
	if arg("only", "").begins_with("stand_"): await _stand(arg("only", "").trim_prefix("stand_")); get_tree().quit(); return
	if arg("only", "").begins_with("town_"): await _town(arg("only", "").trim_prefix("town_")); get_tree().quit(); return
	if arg("only", "") == "folk": await _folk(); get_tree().quit(); return
	for g in arg("only", "home").split(","):
		for q in V[g]:
			if was != q[1]: var p: Vector3 = main.spawn_point(); main.life.go_in({"t": q[1], "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}); was = q[1]
			var R: Interior = main.life.room; if q[0] == "tv": R.tvs[0].show_channel(int(arg("ch", "0")))
			main.player.rig.visible = false; cam.global_transform = Transform3D(Basis(), R.position + q[2]).looking_at(R.position + q[3]); cam.current = true; for i in 60: await get_tree().physics_frame
			get_viewport().disable_3d = false; for i in 4: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/r_%s.png" % [arg("out", "user://"), q[0]]); print(q[0], " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)); get_viewport().disable_3d = true
	get_tree().quit()
func _shot(n: String, w := 50) -> void:
	for i in w: await get_tree().physics_frame
	get_viewport().disable_3d = false; for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/r_%s.png" % [arg("out", "user://"), n]); get_viewport().disable_3d = true
func _ui() -> void:
	main.hud.show(); main.cam.cam.current = true; GameState.coins = 60000; var P: Player = main.player; P.rig.visible = true; var F: Phone = main.phone
	while main.world.pending() > 0: await get_tree().process_frame
	P.cam.yaw = P.heading + PI + 0.7; P.cam._want = 2.2; F.open(); await _shot("phone"); F.show_app("shop"); F._shop = "mobile"; F.show_app("shop"); await _shot("phone2"); F.show_app("cab"); await _shot("phone3"); F.close()
	for q in ["cap_red", "glasses", "watch_gold", "bag", "chain", "headset", "brown"]: GameState.worn[Goods.ITEMS[q].slot] = q
	GameState.worn.erase("ears"); Goods.dress(P); F.show_app("cam"); F.on = true; F._root.show(); await _shot("selfie"); F.close()
	var p: Vector3 = main.spawn_point(); main.life.go_in({"t": "clothes", "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}); var s: Array = main.life.room.spots.filter(func(q): return q[1] == "shop")[0]; main.life._shop(s); main.store._pick("o8"); await _shot("store"); main.store.close()
	main.life.go_in({"t": "home", "n": "", "p": [p.x, p.y, p.z], "yaw": 0.0}); main.life._watch(false); main.life.room.tvs[0].show_channel(1); for i in 200: await get_tree().physics_frame
	await _shot("watch"); main.life._stop_busy(); main.life._sleep(); await _shot("sleep")
func _stand(id: String) -> void:
	main.travel(id); await get_tree().create_timer(0.5).timeout
	while main.state != main.PLAY or World.P.id != id: await get_tree().process_frame
	var n := 0; main.hud.hide()
	for f in World.P.head.facilities:
		if not f.has("bays") or n > 1: continue
		var q: Array = f.bays; var c := Vector3(q[1], q[2], q[3]); var fw := Vector3(sin(q[4]), 0, cos(q[4])); main.player.teleport(c + fw * 13.0 + Vector3.UP * 0.4, q[4] + PI); main.traffic.fresh = 2.0; for i in 150: await get_tree().physics_frame
		while main.world.pending() > 0: await get_tree().process_frame
		var C := Camera3D.new(); add_child(C); C.fov = 65; C.look_at_from_position(c + fw * 17.0 + Vector3.UP.cross(fw) * 9.0 + Vector3.UP * 4.2, c + Vector3.UP * 1.5); C.current = true; await _shot("stand_%s%d" % [id, n]); n += 1; C.queue_free()
func _town(id: String) -> void:
	main.travel(id); await get_tree().create_timer(0.5).timeout
	while main.state != main.PLAY or World.P.id != id: await get_tree().process_frame
	main.hud.hide(); main.traffic.fresh = 3.0; var k := 0
	for t in ["flower", "clothes", "cinema", "market", "jewel", "food", "mobile"]:
		var f: Dictionary = main.life.nearest(t, main.player.global_position); if f.is_empty() or k > 1: continue
		var w: Vector3 = Life.front(f, 5.0); main.player.teleport(w + Vector3.UP * 0.2, f.yaw + PI); main.cam.yaw = f.yaw; main.cam.pitch = -0.12; main.cam.snap(); for i in 200: await get_tree().physics_frame
		while main.world.pending() > 0: await get_tree().process_frame
		main.cam.cam.current = true; await _shot("%s%d" % [id, k]); print(id, k, " ", f.n); k += 1
func _folk() -> void:
	main.travel("ethamozhi"); await get_tree().create_timer(0.5).timeout
	while main.state != main.PLAY or World.P.id != "ethamozhi": await get_tree().process_frame
	var C: Citizens = main.traffic.citizens; var f: Brain = null; for b in C.all: if b.job == "farmer": f = b; break
	if f: GameState.hour = 9.0; await get_tree().create_timer(0.4).timeout; var w_: Vector3 = f.field + Vector3(6.5, 0, 4.5); w_.y = World.P.height(w_.x, w_.z) + 0.4; main.player.teleport(w_, PI * 1.3); main.cam.yaw = PI * 0.3 + PI; main.cam.pitch = -0.15; main.cam.snap(); main.traffic.fresh = 3.0; for i in 90: await get_tree().physics_frame
	main.hud.hide(); while main.world.pending() > 0: await get_tree().process_frame
	if f and is_instance_valid(f.npc): var d: Vector3 = f.npc.global_position - main.player.global_position; main.cam.yaw = atan2(d.x, d.z) + PI; main.cam.snap(); print("farmer ", f.npc.action, " ", f.npc.state)
	main.cam.cam.current = true; await _shot("folk0"); main.phone.open("folk"); for i in 14: await get_tree().process_frame
	await _shot("folk1"); main.phone._who = f.id if f else C.all[25].id; main.phone.show_app("folk"); for i in 5: await get_tree().process_frame
	await _shot("folk2")

func _see(p: Vector3, off: Vector3, n: String, up := 1.0) -> void:
	print("draws see ", Time.get_ticks_msec())
	var cam: Camera3D = get_child(0); cam.far = 600; cam.global_transform = Transform3D(Basis(), p + off).looking_at(p + Vector3.UP * up); cam.current = true; await _shot(n, 2); print(n, " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
func _go(p: Vector3) -> void:
	print("draws go ", Time.get_ticks_msec())
	main.player.teleport(p + Vector3.UP * 0.3); await get_tree().create_timer(0.3).timeout
	var t0 := Time.get_ticks_msec(); while main.world.pending() > 0 and Time.get_ticks_msec() - t0 < 25000: await get_tree().process_frame
	print("draws loaded ", Time.get_ticks_msec() - t0, " left ", main.world.pending())
	main.player.teleport(Vector3(p.x, World.ground(p + Vector3.UP * 2) + 0.2, p.z)); main.player.rig.visible = false; for i in 6: await get_tree().physics_frame
func _out_kids() -> void:
	GameState.day = 1; GameState.hour = 8.0; for k in ["school", "play"]:
		var n: int = main.kids.groups.size(); for i in 60: if main.kids.add(k): break
		if main.kids.groups.size() == n: print("none ", k); continue
		var g: Kids.Group = main.kids.groups[-1]; g.life = 999; await _go(g.position + Vector3(6, 0, 6))
		var f := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)); await _see(g.position, f * 4.2 + f.cross(Vector3.UP) * 1.4 + Vector3.UP * 1.7, "kids_" + k, 0.7)
func _out_site() -> void:
	GameState.hour = 11.0; for d in [6]:
		GameState.day += d; main.town.grow(); await _go(main.town._site.position + Vector3(9, 0, 9)); await _see(main.town._site.position, Vector3(14, 6, 16), "site%d" % d, 5.0)
func _out_family() -> void:
	var k := Kin.book(); k["mate"] = {"n": "Kavin", "look": "man_formal", "job": "teacher", "trait": "x", "wed": true, "last": 0}; k["kids"] = [{"n": "Kayal", "day": 0, "look": "woman_tee", "marks": 5}]; GameState.hour = 19.0; var h: Dictionary = main.life.homes()[0]; GameState.home = {"place": World.P.id, "x": h.p[0], "z": h.p[2], "rent": 100, "owned": true, "due": 9}
	main.life.go_in(h); main.player.rig.visible = false; for i in 30: await get_tree().physics_frame
	print(main.kin._here.map(func(q): return q[1])); var c: Node3D = main.kin._here[-1][0]; await _see(c.global_position, Vector3(-2.6, 1.7, 2.6), "family", 0.7)
func _out_quarter() -> void:      # every district on an empty plain, without loading streets
	var I: Identity = main.identity; I.clear(); var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.6, 0); sun.light_energy = 1.2; sun.shadow_enabled = true; add_child(sun); var i := 0
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(700, 90); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.34, 0.40, 0.22); g.material_override = gm; add_child(g); g.global_position = Vector3(180, 900, 0)
	for k in Identity.R:
		I._n = Node3D.new(); I.add_child(I._n); I._n.global_position = Vector3(i * 60, 900, 0); I._body = StaticBody3D.new(); I._n.add_child(I._body); I._b = MeshBuilder.new(); I.call("_" + k, Identity.NAME[k][0]); var m := MeshInstance3D.new(); m.mesh = I._b.commit(); I._n.add_child(m); i += 1
	for w in I._folk: w.rig.animate(0.1)
	I.process_mode = Node.PROCESS_MODE_DISABLED; main.player.process_mode = Node.PROCESS_MODE_DISABLED; i = 0; for k in Identity.R: var r: float = Identity.R[k]; await _see(Vector3(i * 60, 900, 0), Vector3(r * 0.55, r * 0.55, r * 1.75), "q_" + k, 7.0 if k in ["techpark", "towers"] else 1.5); i += 1
func _out_deco() -> void:
	GameState.hour = 11.0; var N: Season = main.season; await _go(main.spawn_point()); for f in ["Christmas", "Republic Day", "Onam"]:
		N._slow = 999.0; N.deck(f, main.player.global_position); var c: Node3D = null; for q in N._deco.get_children(): if q is Interior.Person: c = q
		if c: await _see(c.global_position, Vector3(0.3, 1.8, 1.7), "deco_santa", 1.5)
		var at: Vector3 = N._deco.get_meta("at"); var dr: Vector3 = N._deco.get_meta("dir"); await _see(at, dr * 11 + Vector3.UP * 1.9, "deco_" + f.left(3), 4.2)
