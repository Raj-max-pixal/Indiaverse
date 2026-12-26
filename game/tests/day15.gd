extends "res://tests/night_world.gd"
## Work of 26 December, driving: cycle hire, mirrors, spray, the garage show.
func v9_hire() -> void:
	var s: Fair.Site = main.fair.site("cycles"); ok(s != null, "a stand for cycles in " + World.P.id, "%d m" % int(s.position.distance_to(main.spawn_point())) if s else ""); if s == null: return
	GameState.coins = 500; P.teleport(s.global_transform * Vector3(0, 0.4, 2.4)); await secs(0.6); ok(main._near != null and main._near.prompt().begins_with("Hire"), "one can ask for a cycle", main._near); await tap("interact"); await secs(2.6)
	var v := Hire.out(main.fair); ok(v != null and GameState.coins == 300, "a cycle, ₹200 stay with the stand", GameState.coins); if v == null: return
	Hire.take(main.fair, s); ok(GameState.coins == 300, "only one at a time"); P.enter_vehicle(v); await secs(0.5); GameInput.virtual = {"forward": 1.0}; await secs(4.0); GameInput.virtual = {}; ok(v.global_position.distance_to(s.global_position) > 6.0, "it rides", v.global_position.distance_to(s.global_position))
	GameState.hour += 1.5; P.leave_vehicle(); await secs(0.4); v.global_position = s.global_transform * Vector3(-4.0, 0.3, 4.0); Hire.back(main.fair, s); await secs(0.2); ok(Hire.out(main.fair) == null and GameState.coins == 460, "two hours cost ₹40, the rest comes back", GameState.coins)
func v9_mirrors() -> void:
	await street(); GameState.more["mirror"] = true; var v := Vehicle.make("car", Transform3D(Basis(Vector3.UP, road.yaw), road.p + Vector3.UP * 0.2), Color.WHITE); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await secs(0.4); main.cam.view = 0; await secs(0.2); ok(main.mirror._side.is_empty() or not main.mirror._side[0][2].visible, "from outside there are no side mirrors")
	main.cam.view = 2; await secs(0.4); var M: Array = main.mirror._side; ok(M.size() == 2 and M[0][2].visible and M[1][2].visible, "two outside mirrors through the driver's eyes"); if M.size() < 2: return
	var f := v.global_basis.z; ok(M[0][1].global_basis.z.dot(f) > 0.9 and v.to_local(M[0][1].global_position).x > 0.5, "the left one hangs on the left and looks back", v.to_local(M[0][1].global_position)); main.cam.view = 0; await secs(0.2); ok(not M[0][2].visible, "gone again outside"); P.leave_vehicle(); GameState.more["mirror"] = false
func v9_spray() -> void:
	await street(); var v := Vehicle.make("car", Transform3D(Basis(Vector3.UP, road.yaw), road.p + Vector3.UP * 0.2), Color.WHITE); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); Weather.rain = 0.0; v.speed = 15.0; ok(Spray.strength(v) == 0.0, "a dry road stays dry"); Weather.rain = 0.9; var hit := false
	for i in 90: v.speed = 14.0; Weather.rain = 0.9; await get_tree().physics_frame; hit = hit or main.spray.jets[0][0].emitting
	ok(hit, "spray behind the wheels in the rain"); Weather.rain = 0.0; await secs(1.0); ok(not main.spray.jets[0][0].emitting, "and none after the rain")
func v9_show() -> void: await _show_("hatch")
func v9_show2() -> void: await _show_("sport")
func v9_show3() -> void: await _show_("suv")
func _show_(kk: String) -> void:
	var s: Node3D = await _near_own("garage"); ok(s != null, "a garage"); if s == null: return
	var G: GaragePage = main.garage_page
	for k in [kk]:
		var v := await _drive_in(k, s, -0.2); await secs(1.2); ok(G.on and Inside.can(v), k + " stands on the plate"); if not G.on: continue
		var body: Node3D; for c in v._model.get_children(): if body == null and c is Node3D and not String(c.name).begins_with("wheel"): body = c
		var y0 := body.position.y; var wy: float = v._wheels[0].global_position.y; G.look_in(); await secs(0.5); ok(G._in.up > 0.05 and body.position.y > y0, "it rises slowly", G._in.up); G._in.up = 0.95; await secs(0.6); ok(body.position.y > y0 + 1.5 and G._in._parts.all(func(q): return q[0].visible), "the body is up, seven parts are seen", G._in._parts.size()); ok(absf(v._wheels[0].global_position.y - wy) < 0.02, "the wheels stay below", v._wheels[0].global_position.y - wy); G.look_in(); await secs(1.6); ok(absf(body.position.y - y0) < 0.001 and not is_instance_valid(G._in), "and down again")
		G.look_in(); await secs(0.8); G.close(); await secs(0.3); ok(absf(body.position.y - y0) < 0.001, "leaving puts the body down"); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await secs(0.4)
	ok(not Inside.can(null), "nothing on the plate, no button")
func v9_wheel() -> void:
	var W: SkyWheel = main.sky_wheel; GameState.coins = 100; W.start(); await secs(0.2); ok(W.on and GameState.coins == 80, "the machine takes ₹20", GameState.coins); W.set_process(false); W._r.seed = 5
	var t := 0.0; while W.going and t < 60.0: W.roll(0.02, clampf(-W.lean * 5.0 - W.fall * 2.0, -1, 1), not W._planks.any(func(q): return W.way + 0.35 >= q[1] and W.way + 0.35 <= q[2])); t += 0.02
	ok(W.way > 60.0, "a steady hand gets far", int(W.way)); if W.going: W._over()
	W.again(); t = 0.0; while W.going and t < 60.0: W.roll(0.02, 0.0); t += 0.02
	ok(not W.going and W.way < 25.0, "without a hand one falls soon", W.way); ok(GameState.more.get("skywheel", 0) >= 60 and W.won <= 60, "the record stays", GameState.more.get("skywheel", 0)); W.close(); ok(not W.on and main.hud.visible, "back in the hall")
func v9_sink() -> void:
	var s: Fair.Site = main.fair.site("cycles"); P.teleport(s.global_transform * Vector3(0.6, 0.4, 3.2), 0.0); var low := 9.0
	for i in 10: await secs(0.4); var g := World.P.height(P.global_position.x, P.global_position.z); low = minf(low, P.global_position.y - g); print("NOTE y above ground ", snappedf(P.global_position.y - g, 0.01), " ray ", snappedf(World.ground(P.global_position + Vector3.UP * 2.0) - g, 0.01), " floor ", P.is_on_floor(), " site ", snappedf(s.global_position.y - g, 0.01))
	ok(low > -0.1, "the ground beside the stand carries you", low)
func v9_globes() -> void:
	main.menu.open("globes"); await secs(0.2); var g: Globes = main.menu.root.find_children("*", "SubViewportContainer", true, false)[0]; ok(g.ids.size() == Place.index().size() and g.ids[g.at] == World.P.id, "every town has a globe, ours in the middle", g.ids.size())
	var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t0 < 25000 and g._g[g.ids[g.at]].st == 0: await get_tree().process_frame; g._process(0.03); OS.delay_msec(20)
	print("NOTE globe took ", Time.get_ticks_msec() - t0, " read ", g.took); var G: Dictionary = g._g[g.ids[g.at]]; ok(G.st == 1 and G.cars.size() > 3, "streets with traffic stand in the glass", G.cars.size()); if G.cars.is_empty(): return
	var far := 0.0; for c in G.cars: far = maxf(far, Vector2(c[0].position.x, c[0].position.z).length()); 
	ok(far * Globes.K < 0.93, "nothing drives out of the glass", far * Globes.K); var a: Vector3 = G.cars[0][0].position; for i in 10: g._process(0.05)
	ok(G.cars[0][0].position.distance_to(a) > 1.0, "and it moves", G.cars[0][0].position.distance_to(a)); var n := g.at; g.go(1); ok(g.at == n + 1 and g._g.size() == 5, "the next globe", g.ids[g.at])
func v9_bus() -> void:
	await street(); var c := TrafficCar.make("bus", Brain.make(5, "Tamil Nadu", "driver")); add_child(c); ok(BusDress.text(c._model) == str(World.P.head.name), "a bus without a line shows the town", BusDress.text(c._model))
	ok(main.traffic.lines.size() > 0, "bus lines", main.traffic.lines.size()); if main.traffic.lines.size() > 0: var l: Dictionary = main.traffic.lines[0]; BusDress.tell(c._model, l.name, l.ends[1]); ok(BusDress.text(c._model) == l.name + "  " + str(l.ends[1]), "number and place on the board", BusDress.text(c._model))
	var L: Label3D = c._model.get_meta("boards")[0]; var w: float = L.font.get_string_size(L.text, HORIZONTAL_ALIGNMENT_LEFT, -1, L.font_size).x * L.pixel_size * L.scale.x; ok(w <= 1.62, "the words stay on the board", w); c.queue_free()
	var m := Vehicle.model("bus", BusDress.BODY); var names := m.find_children("*", "Label3D", true, false).map(func(x): return x.text); ok(names.size() >= 5 and names.any(func(t): return t in BusDress.NAMES["Tamil Nadu"]), "a private bus has its name on the glass", names); m.free(); var seen := {}; var r := RandomNumberGenerator.new(); for i in 60: seen[Livery.common("bus", r, Color.WHITE)] = 1
	ok(seen.size() == 3, "three kinds of buses on the street", seen.size())
