extends "res://tests/pic12.gd"
## Pictures of the points reported on 25 December: map, way, signs, seats. --script=pic14 --part=map --out=folder
func snap(n: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/p12_%s.png" % [arg("out", "user://"), n]); print("view ", n)
func map() -> void:
	var N: Compass = main.nav; var P: Player = main.player; await w(4.0); var far: Array = N.places().filter(func(q): return N._flat(P.global_position, q[2]) > 350 and N._flat(P.global_position, q[2]) < 800 and World.P.route(P.global_position, q[2]).size() > 4); N.go(far[0][2], far[0][1]); await w(0.8); await snap("way1")
	var m: Vector3 = main.way[mini(6, main.way.size() - 2)]; var v := Vehicle.make("bike", Transform3D(Basis(), m + Vector3.UP * 0.3)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await w(1.0); v.look_at(Vector3(main.way[1].x, v.global_position.y, main.way[1].z), Vector3.UP, true); await w(1.0); await snap("way2")
	main.pause(); main.menu.open("map"); await w(1.5); main.menu._big.look_at_km(main.menu._big.here(), 900.0); main.menu._search("hospital"); await w(1.0); await snap("map1"); main.menu._big.look_at_km(main.menu._big.here(), 330.0); main.menu._search("food"); await w(1.0); await snap("map2")
func signs() -> void:
	var N: Compass = main.nav; var i := 0
	for k in ["hospital", "police", "beach", "park"]:
		var r := N.find(k); if r.is_empty(): continue
		var q: Vector3 = r[0][2]; var a: Array = World.P.along(World.P.nearest(q, 8, 5)[0], World.P.nearest(q, 8, 5)[1]); var c: Vector3 = a[0]; var d := (c - q); d.y = 0; d = d.normalized() if d.length() > 1 else Vector3(0, 0, 1); var s := q + d * 13.0; P_at(s); await w(1.5); await shot("sign%d" % i, atan2(-d.x, -d.z) + PI, 0.0); i += 1
func P_at(p: Vector3) -> void: main.player.teleport(Vector3(p.x, World.ground(p + Vector3.UP * 0.2) + 0.2, p.z))
func seats() -> void:
	var P: Player = main.player; GameState.pets = [{"kind": "dog", "coat": 1, "name": "Mani", "love": 1.0, "fed": 1.0}]; main.pets.take(0); main.hud.visible = false; var road: Array = World.P.along(World.P.nearest(P.global_position, 5, 2)[0], 8.0)
	for k in ["bike", "scooter", "hatch", "auto"]:
		for kid in ([true, false] if k in ["bike", "scooter"] else [false]):
			P_at(road[0]); await w(0.3); main.pets.mine.beside(); var m := Deeds.Mate.make(P, "kid" if kid else "woman_sari", {}, 0.62 if kid else 1.0); main.add_child(m); m.put(P.global_position + Vector3(1, 0, 1)); await w(0.2)
			var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(road[1].x, road[1].z)), road[0]), Color(0.5, 0.05, 0.06)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await w(0.8)
			var c := Camera3D.new(); add_child(c); c.fov = 42; var o := v.global_position + Vector3.UP * 0.8; var ya: float = v.rotation.y + 0.85; c.global_position = o + Vector3(sin(ya) * 4.4, 0.75, cos(ya) * 4.4) * (1.0 if k in ["bike", "scooter"] else 1.35); c.look_at(o); c.current = true; await w(0.4); await snap("seat_%s%s" % [k, "_kid" if kid else ""]); c.queue_free(); main.cam.cam.current = true
			P.leave_vehicle(); m.queue_free(); main.vehicles.erase(v); v.queue_free(); await w(0.3)
func feast() -> void:
	var s: Fair.Site = main.fair.site("wedding"); if not s: print("view none"); return
	var sp: Array = s.get_children().filter(func(n): return n is Fair.Spot and n.label.begins_with("Sit down")); P_at(sp[0].global_position); await w(1.5); await shot("feast0", PI / 2 + 0.5, -0.2); sp[0].f.call(); for i in 5: main.feast._next(); await w(0.3)
	main.hud.visible = true; await w(0.8); await snap("feast1"); var c := Camera3D.new(); add_child(c); c.fov = 45; c.global_position = main.feast._leaf.global_position + Vector3(0.35, 0.75, 0.5); c.look_at(main.feast._leaf.global_position); c.current = true; await w(0.3); await snap("feast2")
func corner() -> void:
	var L: Life = main.life; GameState.pets = [{"kind": "dog", "coat": 1, "name": "Mani", "love": 1.0, "fed": 1.0}, {"kind": "cat", "coat": 2, "name": "Meenu", "love": 1.0, "fed": 1.0}]; GameState.more["petbowl"] = 1.0; main.pets.take(0); var i := 0; main.hud.visible = false
	for f in L.homes().slice(0, 4):
		GameState.home = {}; GameState.coins = 99999; L._take_home(f, false, int(f.rent)); L.go_in(f); await w(1.5); var n: Node3D = L.room.get_node_or_null("PetCorner")
		if n:
			var c := Camera3D.new(); add_child(c); c.fov = 58; c.global_position = n.to_global(Vector3(0.7, 1.35, 2.2)); c.look_at(n.global_position + Vector3.UP * 0.25); c.current = true; await w(0.4); await snap("corner%d" % i); c.queue_free(); main.cam.cam.current = true
		i += 1; L.go_out(); await w(0.3)
func beach() -> void:
	await _sell(); await swim_()
func swimf() -> void: await swim_()
func _sell() -> void:
	var S: SeaLife = main.sealife; var sh := SeaLife.beach(Vector3.ZERO)
	var o := Sea.out(sh); P_at(sh - o * 7.0); for k in 6: S.add(k)
	main.player.heading = atan2(o.x, o.z); await w(1.5); S.sell(); await w(1.0); await shot("fishsell", atan2(o.x, o.z) + PI + 0.5, -0.15); S.pack()
func swim_() -> void:
	var S: SeaLife = main.sealife; var sh := SeaLife.beach(Vector3.ZERO); var o := Sea.out(sh); var p := sh + o * 16.0; main.player.teleport(Vector3(p.x, Sea.height(p) - 0.6, p.z), 0); await w(3.0); for f in S.fish.slice(0, 6): f[5] = randf_range(0.2, 0.6)
	print("NOTE visible ", S.fish.filter(func(x): return x[0].visible).size(), " under ", S.fish.map(func(x): return snappedf(x[0].global_position.y - Sea.height(x[0].global_position), 0.01)))
	var c := Camera3D.new(); add_child(c); c.fov = 60; var me: Vector3 = main.player.global_position; c.global_position = Vector3(me.x, 0, me.z) - o * 3.0 + Vector3.UP * 2.6; c.look_at(Vector3(me.x, 0, me.z) + o * 3.0); c.current = true; await w(0.5); for x in []: print("NOTE f ", x[0].is_visible_in_tree(), " ", x[0].global_position - me, " ", x[0].global_basis.get_scale(), " ", x[0].get_aabb(), " surf ", x[0].mesh.get_surface_count()); for f in S.fish.slice(0, 9): if f[0].global_position.distance_to(me) > 2.5: f[5] = 0.35
	await w(0.12); await snap("fishsea"); c.queue_free(); main.cam.cam.current = true
func morning() -> void:
	if is_instance_valid(main.morning.site): GameState.hour = 6.4; P_at(main.morning.site.global_position + Vector3(4.5, 0, -5.5)); await w(4.0); await shot("morning", atan2(-4.5, 6.5) + PI, -0.12)
## one free camera at a place: looks from "from" at "at"
func look(n: String, from: Vector3, at_: Vector3, fov := 50.0) -> void:
	main.hud.visible = false; var c := Camera3D.new(); add_child(c); c.fov = fov; c.global_position = from; c.look_at(at_); c.current = true; await w(0.5); await snap(n); c.queue_free(); main.cam.cam.current = true
func _site(k: String, from: Vector3, at_: Vector3, n := "") -> void:
	var s: Fair.Site = main.fair.site(k); if not s: print("view no_", k); return
	P_at(s.to_global(Vector3(from.x, 0, from.z + 6.0))); await w(2.0); await look(n if n != "" else "s_" + k, s.to_global(from), s.to_global(at_))
func sites() -> void:
	GameState.hour = 16.0; await _site("shoot", Vector3(-7.0, 3.0, 8.5), Vector3(0.6, 1.2, -1.0)); await _site("love", Vector3(4.5, 2.3, 9.0), Vector3(0, 1.4, -2.0))
func sites2() -> void:
	GameState.hour = 16.0; await _site("cart", Vector3(3.0, 2.0, 5.0), Vector3(0, 0.9, 0)); await _site("shed", Vector3(3.0, 2.0, 5.0), Vector3(0, 0.9, 0))
func wed() -> void:
	GameState.hour = 16.0; await _site("wedding", Vector3(-9.5, 2.6, 5.5), Vector3(-1.5, 1.2, -2.0))
func wildlife() -> void:
	var W: Wild = main.wild; var sh := SeaLife.beach(Vector3.ZERO); var o := Sea.out(sh); var l := o.cross(Vector3.UP); GameState.hour = 9.0; P_at(sh - o * 8.0); await w(1.0); var a := sh + o * 26.0; W._pod_at = a; W._pod_dir = l
	for d in W.pod: d[0].show()
	W.set_process(false); for i in 80: W._swim(1.0 / 60); await get_tree().process_frame
	for q in W.pod.size(): var d: Node3D = W.pod[q][0]; var h := Sea.height(d.global_position); d.global_position.y = h + [0.7, 0.2, 0.9, 0.0][q]; d.rotation.x = [-0.3, 0.5, 0.1, -0.7][q]
	var m: Vector3 = W.pod[0][0].global_position; await look("dolphins", m - o * 9.0 + l * 3.0 + Vector3.UP * 1.6, m - l * 2.0 + Vector3.UP * 0.3, 45); W.set_process(true)
func beasts() -> void:
	var W: Wild = main.wild; var sh := SeaLife.beach(Vector3.ZERO); var o := Sea.out(sh); var l := o.cross(Vector3.UP); P_at(sh - o * 12.0); W.set_process(false)
	var t := Node3D.new(); W.add_child(t); var tm := MeshInstance3D.new(); tm.mesh = Wild.turtle_mesh(); t.add_child(tm); W.turtle = t; t.set_meta("t", 0.0); var tp := sh - o * 8.0; tp.y = World.ground(tp + Vector3.UP); t.global_position = tp; t.rotation.y = atan2(-o.x, -o.z) + 0.6; W._hatch(); GameState.hour = 9.0; await w(1.0); await look("turtle", tp + o * 1.9 + l * 1.3 + Vector3.UP * 1.1, tp + Vector3.UP * 0.1, 50)
	var c := MeshInstance3D.new(); c.mesh = Wild.croc_mesh(); add_child(c); c.global_position = tp + l * 6.0; c.global_position.y = World.ground(c.global_position + Vector3.UP); await look("croc", c.global_position + Vector3(2.4, 1.3, 2.4), c.global_position + Vector3.UP * 0.2, 50); c.queue_free()
	var f: Array = W.flies[0]; f[0].show(); f[0].global_position = tp + Vector3.UP * 1.0; f[1].rotation.z = 0.5; f[2].rotation.z = -0.5; await look("butterfly", f[0].global_position + Vector3(0.22, 0.2, 0.22), f[0].global_position, 40)
func car() -> void:
	GameState.day = 6; GameState.hour = 17.3; var done := false
	for i in 10:
		if not done: done = main.fair.start_parade()
		if not done: main.player.teleport(main.player.global_position + Vector3(60, 0, 40), 0); await w(0.4)
	if not done: print("view no_car"); return
	var Q: Dictionary = main.fair.parade; await w(2.5); var C: Node3D = Q.car; var a := Fair.at_way(Q.way, Q.s + 17.0); var f: Vector3 = a[1]; var o: Vector3 = a[0]; o.y = C.global_position.y; var up := Vector3.UP
	await look("car", o + up * 3.2 + up.cross(f) * 1.5, C.global_position + up * 3.6, 68); a = Fair.at_way(Q.way, Q.s + 5.0); await look("car2", a[0] + up * 2.3 + up.cross(a[1]) * -3.5, a[0] + a[1] * 6.0 + up * 0.8 + up.cross(a[1]) * 1.0, 60)

func dhaba() -> void:
	GameState.hour = 21.0; var H: Haul = main.haul; H.start(Haul.LOADS[0]); await w(0.5); main.player.leave_vehicle(); var d: Node3D = H.dhaba; P_at(d.to_global(Vector3(0, 0, 5.0))); await w(3.0); await look("dhaba", d.to_global(Vector3(-4.5, 2.2, 7.5)), d.global_position + Vector3.UP * 1.2, 55)
func tunnel() -> void:
	var J: Journey = main.journey; J._begin("coach", "Test", 100, 80.0, "SL", true, func(): pass); J.checked = true; J._call = 999.0; await w(1.0); main.hud.visible = false; await shot("coach_day", PI / 2, 0.0); J.t = 80 * 0.25; J._tun = 1.0; await w(0.3); await shot("coach_tunnel", PI / 2, 0.0)
func colony() -> void:
	GameState.hour = 7.6; for id in ["chennai", "madurai", "coimbatore"]:
		if not main.fair.site("colony"): print("view no colony in ", World.P.id)
	var s: Fair.Site = main.fair.site("colony"); if not s: return
	P_at(s.to_global(Vector3(0, 0, 11))); await w(5.0)
	await look("col1", s.to_global(Vector3(0.6, 2.2, 21.0)), s.to_global(Vector3(0, 4.0, 0)), 62); await look("col2", s.to_global(Vector3(-0.6, 1.9, 9.6)), s.to_global(Vector3(0.6, 2.6, -4)), 68)
	await look("col3", s.to_global(Vector3(-0.8, 1.7, 3.4)), s.to_global(Vector3(3.8, 0.9, 4.8)), 60); await look("col4", s.to_global(Vector3(1.2, 1.8, -1.2)), s.to_global(Vector3(-3.4, 1.4, -5.0)), 60); await look("col5", s.to_global(Vector3(2.6, 1.9, 10.6)), s.to_global(Vector3(7.0, 1.6, 7.4)), 62)
