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
