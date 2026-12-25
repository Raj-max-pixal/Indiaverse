extends "res://tests/fix13.gd"
## Night work, area "world": doors, map, bridges, garage, yard, vehicles, potholes, petrol, metro.
func _all_places() -> Array: var a: Array = Place.index().keys(); a.sort(); return a
## Every door the game invents or takes from the map, in every place. Loads only the data, not the streets. --only=chennai for one
func v9_w_doors() -> void: await _doors(["chennai", "bengaluru", "nagercoil", "munnar"])
func v9_w_doors1() -> void: await _doors(_all_places().slice(0, 22))
func v9_w_doors2() -> void: await _doors(_all_places().slice(22, 44))
func v9_w_doors3() -> void: await _doors(_all_places().slice(44))
func _doors(a: Array) -> void:
	for q in [main.kerb, main.holes, main.petrol, main.own, main.stunts, main.arms_yellow]: q.process_mode = Node.PROCESS_MODE_DISABLED
	main.traffic.process_mode = Node.PROCESS_MODE_DISABLED; main.process_mode = Node.PROCESS_MODE_DISABLED; process_mode = Node.PROCESS_MODE_ALWAYS
	var keep := World.P; var sum := 0; var bad := []; var none := []
	for id in a:
		var t := Time.get_ticks_msec(); var P := Place.load_place(id); var t1 := Time.get_ticks_msec(); World.P = P; main.life._homes_for = ""; Venues.add(P, main.life); var F: Array = P.head.facilities.filter(func(f): return f.has("yaw")); var here := []
		for f in F + main.life.homes():
			sum += 1; var w := Doors.why(P, Life.at(f), f.yaw); if w != "": here.append("%s%s '%s': %s at %d,%d" % [f.t, " (ours)" if f.get("venue", false) or f.get("guess", 0) else "", f.get("n", ""), w, f.p[0], f.p[2]])
		for k in ["gym", "dealer", "workshop"]: if not F.any(func(f): return f.t == k): none.append(id + ":" + k)
		var own: Array = OwnPlaces.list(P).map(func(q): return q.t); for k in ["mall", "cinema", "park", "dealer", "garage", "vyard"]: if not k in own: none.append(id + ":own " + k)
		if not "lake" in own and not "beach" in own: none.append(id + ":own water")
		print("NOTE ", id, " ", P.head.kind, " doors ", F.size(), " bad ", here.size(), " ms ", Time.get_ticks_msec() - t, " load ", t1 - t, " size ", P.head.own.map(func(b): return "%s %d %d" % [b[4], b[5] * 2, Vector2(b[0] - P.head.spawn[0], b[2] - P.head.spawn[2]).length()])); for h in here: print("NOTE    ", h)
		bad.append_array(here.map(func(h): return id + " " + h)); await get_tree().process_frame
	World.P = keep; main.life._homes_for = ""; print("NOTE none of: ", none); ok(none.is_empty(), "every place has its own mall, theatre, park, water, dealer, garage and yard", none.size()); ok(bad.is_empty(), "every door of %d places can be reached" % a.size(), "%d of %d cannot" % [bad.size(), sum])
## Works out what is slow to find, and the list of kinds of places for the search in all towns. Writes data/own.json; run all four, then w_doors1..3
func v9_w_bake1() -> void: await _bake(_all_places().slice(0, 18), "1")
func v9_w_bake2() -> void: await _bake(_all_places().slice(18, 36), "2")
func v9_w_bake3() -> void: await _bake(_all_places().slice(36, 52), "3")
func v9_w_bake4() -> void: await _bake(_all_places().slice(52), "4")
func v9_w_bake5() -> void: await _bake(["hampi"], "5")
func v9_w_doors5() -> void: await _doors(["hampi"])
func _bake(a: Array, n: String) -> void:
	for q in [main.kerb, main.holes, main.petrol, main.own, main.stunts, main.arms_yellow]: q.process_mode = Node.PROCESS_MODE_DISABLED
	main.traffic.process_mode = Node.PROCESS_MODE_DISABLED; main.process_mode = Node.PROCESS_MODE_DISABLED; process_mode = Node.PROCESS_MODE_ALWAYS
	var keep := World.P; var out := {}; Doors.raw = true; var none := []
	for id in a:
		var P := Place.load_place(id); World.P = P; main.life._homes_for = ""; var d := {"n": P.elen.size(), "own": P.head.own.map(func(b): return b.map(func(x): return snappedf(x, 0.01) if x is float else x)), "fix": []}
		for f in P.head.facilities.filter(func(f): return f.has("yaw")):
			if Doors.why(P, Life.at(f), f.yaw) == "": continue
			var o := Doors.other(P, Life.at(f)); if o.is_empty(): o = Doors.other(P, Life.at(f), 260.0)
			if o.is_empty(): print("NOTE no door ", id, " ", f.t, " ", f.n, " ", f.p); none.append(f.n); continue
			d.fix.append([snappedf(f.p[0], 0.01), snappedf(f.p[2], 0.01), snappedf(o[0].x, 0.01), snappedf(o[0].y, 0.01), snappedf(o[0].z, 0.01), snappedf(o[1], 0.001)]); print("NOTE moved ", id, " ", f.t, " ", f.n, " ", f.p, " -> ", o[0])
			f.p = [o[0].x, o[0].y, o[0].z]; f.yaw = o[1]
		var s := OwnPlaces.beach_at(P); d["sand"] = [snappedf(s[0].x, 0.1), snappedf(s[0].y, 0.01), snappedf(s[0].z, 0.1), snappedf(s[1].x, 0.001), snappedf(s[1].z, 0.001)] if s.size() > 0 else []
		Venues.add(P, main.life); var K := {}; var c: Array = P.head.spawn
		for f in P.head.facilities.map(func(f): return [f.t, Life.title(f), f.p[0], f.p[2], f.get("own", false)]) + P.head.get("pois", []).map(func(q): return [q[3], q[2], q[0], q[1], false]) + OwnPlaces.list(P).filter(func(q): return not q.t in ["mall", "cinema", "dealer"]).map(func(q): return [q.t, q.n, q.p[0], q.p[2], true]):
			K.get_or_add(f[0], []).append([f[1], roundi(f[2]), roundi(f[3])] + ([1] if f[4] else []))
		for k in K: K[k].sort_custom(func(x, y): return (x.size() > 3 and y.size() < 4) or (x.size() == y.size() and Vector2(x[1] - c[0], x[2] - c[2]).length() < Vector2(y[1] - c[0], y[2] - c[2]).length())); K[k] = K[k].slice(0, 25)
		d["k"] = K; out[id] = d; await get_tree().process_frame
	var fn := "res://data/own.json"; var old = JSON.parse_string(FileAccess.get_file_as_string(fn)) if FileAccess.file_exists(fn) else {}; if not old is Dictionary: old = {}
	old.merge(out, true); var w := FileAccess.open(fn, FileAccess.WRITE); w.store_string(JSON.stringify(old, "", true)); w.close(); World.P = keep; Doors.raw = false; ok(none.is_empty(), "baked %d places" % out.size(), none)

# --- the drive-in garage and the yard ------------------------------------------------------------------------------
func _near_own(k: String) -> Node3D:
	var q: Array = OwnPlaces.list(World.P).filter(func(x): return x.t == k); if q.is_empty(): return null
	main.player.teleport(Vector3(q[0].p[0], q[0].p[1] + 0.3, q[0].p[2]) + Vector3(sin(q[0].yaw), 0, cos(q[0].yaw)) * 6.0, 0.0); for i in 40: await secs(0.25); if main.own.at.has(k): break
	await secs(0.6); return main.own.at.get(k)
func _drive_in(kind: String, s: Node3D, stop: float) -> Vehicle:
	var v := Vehicle.make(kind, Transform3D(Basis(Vector3.UP, s.global_rotation.y + PI), s.to_global(Vector3(0, 0.2, main_half(s) + 3.2))), Color(0.5, 0.05, 0.05)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); Garage.state(v).on = true; Cabin.st(v).fuel = 1.0; await secs(0.3); main.player.enter_vehicle(v); await secs(0.2)
	var t := 0.0; while t < 9.0 and s.to_local(v.global_position).z > stop:
		v.speed = minf(4.0, v.speed + 0.5); await get_tree().physics_frame; t += 1.0 / 60.0
	v.speed = 0.0; return v
func main_half(s: Node3D) -> float: return (main.own.drive.half.y if s == main.own.at.get("garage") else main.own.yard.half.y)
func v9_w_garage() -> void:
	var s: Node3D = await _near_own("garage"); ok(s != null, "the garage hall is built beside a street", World.P.id); if s == null: return
	var G: GaragePage = main.garage_page; GameState.coins = 900000
	for kind in ["hatch", "bike", "auto"]:
		var v := await _drive_in(kind, s, -0.2); var got := s.to_local(v.global_position); await secs(1.2)
		ok(G.on and G.car() == v, "%s drives through the gate and stands on the plate" % kind, "page %s at %s" % [G.on, got])
		if not G.on: main.player.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await secs(0.3); continue
		for c in ["paint", "wheel", "lamp", "bumper", "spoiler", "tint", "seat", "horn", "engine", "brake", "plate"]:
			if Tuning.KIT.has(c) and not Tuning.fits(v, c): continue
			G.go(0, c); G.pick(3 if c != "horn" else 2); if G.sel == G._now(): G.pick(2)
			var was: int = GameState.coins; var want := G.sel; G.buy(); await secs(2.4); if G._now() != want or GameState.coins >= was: ok(false, "%s: %s is fitted and paid" % [kind, c], [G._now(), want, was - GameState.coins])
		ok(v.get_meta("kit_nodes", []).size() > 0 and v.tune == 3 and Cabin.st(v).horn != "", "%s: colour, wheels, lamps and all others are on it" % kind, [Tuning.of(v), v.tune])
		var st := Garage.state(v); st.engine = 20.0; st.body = 30.0; st.glass = false; st.tyres = [0.0, 100.0, 0.0, 100.0]; var a := GaragePage.condition(v); G.go(2); G.pick(0); G.buy(); await secs(2.4); ok(a < 45 and GaragePage.condition(v) == 100, "%s: repaired from %d%% to 100%%" % [kind, a], GaragePage.condition(v))
		G.close(); await secs(0.4); var y0 := s.to_local(v.global_position).z; ok(main.player.vehicle == v and not G.on, "%s: you sit in it again" % kind)
		var t := 0.0; while t < 8.0 and s.to_local(v.global_position).z < main_half(s) + 1.5: v.speed = 4.0; await get_tree().physics_frame; t += 1.0 / 60.0
		ok(s.to_local(v.global_position).z > main_half(s) + 1.0, "%s drives out through the gate" % kind, [y0, s.to_local(v.global_position).z]); main.player.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await secs(0.2)
	main.player.teleport(s.to_global(Vector3(-3.6, 0.2, 5.6)), 0.0); await secs(0.4); main.own.drive.open(null); G.go(1, "2"); G.pick(1); G.tone = 2; var n: int = GameState.garage.size(); G.buy(); await secs(0.6)
	ok(GameState.garage.size() == n + 1 and G.car() != null and int(G.car().get_meta("own", -1)) == n, "showroom: bought and standing on the plate", G._hello.text); G.go(0, "wheel"); G.pick(2); G.buy(); await secs(2.4)
	var g: Dictionary = JSON.parse_string(JSON.stringify(GameState.garage[n])); ok(int(g.st.kit.wheel) == 2, "the new wheels are kept in the saved vehicle", g.st.get("kit")); G.close(); await secs(0.3); main.player.leave_vehicle()
	GameState.garage[n] = g; var w := Vehicle.make(g.kind, s.global_transform); main.add_child(w); Tasks.dress(w, g); ok(w._model.find_child("rim", true, false) != null, "after loading the wheels are on it again"); w.queue_free()
func v9_w_yard() -> void:
	var s: Node3D = await _near_own("vyard"); ok(s != null, "the yard is built beside a street"); if s == null: return
	var Y: OwnYard = main.own.yard; var v := await _drive_in("sedan", s, 1.5); v.stolen = true; await secs(1.6); ok(main.board.on and not Y.offer.is_empty(), "inside the gate he makes an offer", Y.offer.get("sum")); var c: int = GameState.coins; var sum: int = Y.offer.get("sum", 0)
	main.board.press("Ask for more"); await secs(0.2); sum = Y.offer.get("sum", 0); main.board.press("Sell it"); await secs(0.5); ok(GameState.coins == c + sum and sum > 0 and main.player.vehicle == null and not main.board.on, "sold for cash, you stand beside it", sum); await secs(9.5); ok(not is_instance_valid(v), "the vehicle is gone")
	Y._done = false; var u := await _drive_in("auto", s, 1.5); await secs(1.2); main.board.press("Keep it"); await secs(0.2); ok(main.player.vehicle == u and not main.board.on, "keep it: you still sit in it")

# --- flyovers ------------------------------------------------------------------------------------------------------
func v9_w_fly() -> void:
	for q in [main.kerb, main.holes, main.petrol, main.own, main.stunts, main.arms_yellow]: q.process_mode = Node.PROCESS_MODE_DISABLED
	main.traffic.process_mode = Node.PROCESS_MODE_DISABLED; main.process_mode = Node.PROCESS_MODE_DISABLED; process_mode = Node.PROCESS_MODE_ALWAYS; var worst := []; var hang := []
	for id in ["chennai", "bengaluru", "nagercoil", "madurai", "hyderabad", "mumbai", "delhi", "kochi", "coimbatore"]:
		if not Place.index().has(id): continue
		var P := Place.load_place(id); var walls := 0; var piers := 0; var bare := 0.0; var far := 0.0; var all := 0.0; var t := Time.get_ticks_msec(); hang.append_array(Flyover.hanging(P).map(func(q): return [id] + q))
		for e in P.elen.size():
			if not P.ebridge(e) or P.ecls(e) >= 9: continue
			var o := P.ei[e * 8 + 2]; var run := 0.0; var last := 0.0; var L := P.elen[e]
			for i in range(o, o + P.ei[e * 8 + 3] - 1):
				for q in Flyover.under(P, e, P.ep[i], P.ep[i + 1], run): if q[0] == "wall": walls += 1; last = run
				else: piers += 1; far = maxf(far, 0.0); last = run
				var l := Vector2(P.ep[i].x - P.ep[i + 1].x, P.ep[i].z - P.ep[i + 1].z).length(); run += l; var c := (P.ep[i] + P.ep[i + 1]) / 2; var gap := c.y - P.height(c.x, c.z); all += l
				if gap > 1.0 and gap < Flyover.LOW and not Flyover.wet(P, c) and not Flyover.street(P, c, 0.6, e) and Flyover.under(P, e, P.ep[i], P.ep[i + 1], run - l).is_empty(): bare += l
		print("NOTE ", id, " bridges ", int(all), " m, walls ", walls, " piers ", piers, " bare ramp ", int(bare), " ms ", Time.get_ticks_msec() - t); if bare > 1.0: worst.append([id, bare]); await get_tree().process_frame
	print("NOTE hanging ", hang.size(), " ", hang.slice(0, 14)); ok(worst.is_empty(), "every low ramp stands on walls and earth", worst); ok(hang.is_empty(), "every ramp meets the street", hang.size())

# --- vehicles to find, and holes in the road -----------------------------------------------------------------------
func v9_w_kerb() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 7; var few := []; main.life.leave_place()
	for id in ["chennai", "munnar", "ethamozhi", "rameswaram"]:
		await _open(id); Settings.v.traffic = 7; var P := World.P; var c := Vector3(P.head.spawn[0], 0, P.head.spawn[2]); var r := RandomNumberGenerator.new(); r.seed = 4; var t := 0
		for i in 60:
			var e := r.randi() % P.elen.size(); var a := P.along(e, P.elen[e] * 0.5); if t >= 4 or P.ecls(e) < 5 or P.ecls(e) > 8 or P.ebridge(e) or P.elen[e] < 30 or a[0].distance_to(c) > 1100: continue
			t += 1; await at(Vector3(a[0].x, P.height(a[0].x, a[0].z) + 0.2, a[0].z), 0.0); await secs(7.0); var n: int = main.vehicles.filter(func(v): return is_instance_valid(v) and not v is Boat and not v is Aeroplane and v.global_position.distance_to(main.player.global_position) < 140).size()
			print("NOTE ", id, " street class ", P.ecls(e), " width ", P.ewidth(e), " parked near ", n, " driving ", main.traffic.cars.filter(func(x): return x.global_position.distance_to(main.player.global_position) < 200).size()); if n < 3: few.append([id, a[0], n])
	ok(few.size() <= 1, "vehicles stand near you in small streets too", few)
	var K: Kerb = main.kerb; var q: Array = K.parked[0] if K.parked.size() > 0 else []; ok(q.size() > 0, "one to take"); if q.is_empty(): return
	var v: Vehicle = q[0]; main.player.teleport(v.global_position + Vector3(1.6, 0.2, 0), 0.0); await secs(0.4); main.player.enter_vehicle(v); await secs(0.6); ok(main.player.vehicle == v and not K.parked.any(func(m): return is_instance_valid(m[0]) and m[0] == v), "taken: it is not cleared away any more")
func v9_w_holes() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var N := {}
	for id in ["chennai", "nagercoil", "ethamozhi", "munnar"]:
		var P := Place.load_place(id); var n := 0; var wet := 0; var len_ := 0.0
		for e in P.elen.size():
			if P.ecls(e) <= 8 and P.ecls(e) > 0: len_ += P.elen[e]
			for q in Potholes.of(P, e): n += 1; wet += int(q[3])
		N[id] = n / len_ * 100.0; print("NOTE holes ", id, " ", n, " wet ", wet, " per 100 m ", snappedf(N[id], 0.01))
	ok(N["ethamozhi"] > N["chennai"] * 2.5, "many in the village, few in the city", N); await _open("ethamozhi"); var P := World.P
	var H: Potholes = main.holes; var best := []
	for e in P.elen.size(): if best.is_empty() and P.ewidth(e) >= 4.5 and P.elen[e] > 60: for q in Potholes.of(P, e): var a := P.nearest(q[0], 8, 1); if a[0] == e and a[1] > 25 and a[1] < P.elen[e] - 25: best = [e, a[1], q]
	ok(best.size() > 0, "a hole on a longer street"); if best.is_empty(): return
	for k in ["hatch", "bike"]:
		var s := P.along(best[0], best[1] - 11.0); var d: Vector3 = ((best[2][0] as Vector3) - s[0]) * Vector3(1, 0, 1); d = d.normalized(); var side: Vector3 = Vector3.UP.cross(d) * (0.0 if k == "bike" else Vehicle.SPECS[k].size.x * 0.4); var o: Vector3 = best[2][0] - d * 11.0 - side; await at(o + Vector3.UP * 0.3); var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), o + Vector3.UP * 0.1)); main.add_child(v); main.vehicles.append(v); Garage.state(v).on = true; Cabin.st(v).fuel = 1.0; await secs(0.2); main.player.enter_vehicle(v); await secs(0.2)
		var h0 := H.hits; var low := 99.0; var hop := 0.0; v.speed = 8.0; for i in 150: await get_tree().physics_frame; low = minf(low, v.speed) if H.hits > h0 else low; hop = maxf(hop, absf(v._hop)); if v.global_position.distance_to(o) > 16: break
		ok(H.hits > h0 and hop > 0.02, "%s is shaken by the hole" % k, [H.hits - h0, hop, low]); main.player.leave_vehicle(); main.vehicles.erase(v); v.queue_free()

# --- old saloons, jeep, scooter, liveries, bike tricks, digger -----------------------------------------------------------
func _long() -> Array:      # a straight, wide enough street to drive on: [start, direction, edge]
	var P := World.P; var b := []; var bl := 0.0
	for e in P.elen.size():
		if P.ebridge(e) or P.ecls(e) > 7 or P.ecls(e) == 0 or P.ewidth(e) < 5.0 or P.elen[e] < 70: continue
		var a := P.along(e, 4.0); var z := P.along(e, P.elen[e] - 4.0); var st: float = a[0].distance_to(z[0]) / (P.elen[e] - 8.0); var s: float = P.elen[e] if st > 0.995 and P.elen[e] < 400 else 0.0; if s > bl: bl = s; b = [a[0], (z[0] - a[0]).normalized(), e]
	return b
func _sit(k: String, o: Vector3, d: Vector3, tint := Color.WHITE) -> Vehicle:
	await at(o + Vector3.UP * 0.3); var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), Vector3(o.x, World.ground(o + Vector3.UP), o.z)), tint); main.add_child(v); main.vehicles.append(v); Garage.state(v).on = true; Cabin.st(v).fuel = 1.0; await secs(0.2); main.player.enter_vehicle(v); await secs(0.3); return v
func _off(v: Vehicle) -> void: GameInput.virtual.clear(); if main.player.vehicle: main.player.leave_vehicle()
func v9_w_cars() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; main.life.leave_place(); var s := _long(); ok(s.size() > 0, "a straight street"); if s.is_empty(): return
	for k in ["raja", "rani", "kutti", "jeep", "vandi"]:
		var v: Vehicle = await _sit(k, s[0], s[1], Color(0.6, 0.05, 0.05)); var a := v.global_position; GameInput.virtual = {"forward": 1.0}; await secs(4.0); var d := v.global_position.distance_to(a); GameInput.virtual.clear(); var need: bool = Motors.CAT.keys().any(func(i): return Motors.CAT[i][2] == k)
		var hd: Vector3 = main.player.rig.skel.global_transform * main.player.rig.skel.get_bone_global_pose(main.player.rig._b.head).origin; ok(d > 14 and v._wheels.size() >= 2 and need, "%s drives and is in the showroom" % k, [d, v._wheels.size(), need, v.to_local(hd)]); _off(v); main.vehicles.erase(v); v.queue_free()
	var g := Vehicle.make("auto", Transform3D(), Livery.GREEN); main.add_child(g); var y := Vehicle.make("auto", Transform3D(), Color.WHITE); main.add_child(y); var col := func(v: Vehicle) -> Color:
		var c := Color.BLACK; var n := 0
		for mi in v._model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i) and mi.mesh.surface_get_material(i).resource_name == "paint" and mi.name != "lite": for q in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]: c += q; n += 1
		return c / maxf(n, 1)
	var cg: Color = col.call(g); var cy: Color = col.call(y); ok(cg.g > cg.r * 1.5 and cy.r > cy.g, "green auto beside the yellow one", [cg, cy]); g.queue_free(); y.queue_free(); var J := 0; var r := RandomNumberGenerator.new(); r.seed = 3; for i in 40: J += int(Livery.same(Livery.common("bus", r, Color.WHITE), Livery.BLUE))
	ok(J > 8 and J < 32, "some buses are blue and white", J)
func v9_w_bike() -> void:
	Settings.v.npcs = 14; Settings.v.traffic = 0; main.life.leave_place(); var s := _long(); var ST: Stunts = main.stunts; var P: Player = main.player
	for k in ["bike", "scooter", "vandi", "racer", "cruiser", "streetbike", "cycle", "moped"]:
		var v: Vehicle = await _sit(k, s[0], s[1]); await secs(0.4); var worst := 0.0
		for sd in ["L", "R"]: var hand: Vector3 = P.rig.skel.global_transform * P.rig.skel.get_bone_global_pose(P.rig._b["hand_" + sd]).origin; var g: Vector3 = Stunts.GRIP[k] * Vector3(1.0 if sd == "L" else -1.0, 1, 1); worst = maxf(worst, (v.global_transform * v.sway() * g).distance_to(hand))
		ok(worst < 0.17, "hands on the bars of the " + k, worst); _off(v); main.vehicles.erase(v); v.queue_free()
	var v: Vehicle = await _sit("bike", s[0], s[1]); GameInput.virtual = {"forward": 1.0}; await secs(2.6); GameInput.virtual = {"forward": 1.0, "dodge_left": 1.0}; await secs(0.65); var hi := v.lift; var wf: Node3D = v._wheels.filter(func(w): return w.name == "wheel_f")[0]; var h := wf.global_position.y - World.ground(wf.global_position); GameInput.virtual = {"forward": 0.6}; await secs(0.9); ok(hi > 0.5 and h > 0.75 and absf(v.lift) < 0.05 and P.vehicle == v, "front wheel up and down again", [hi, h, v.lift]); ok(ST.tricks().wheelie > 4.0, "metres are counted", ST.tricks())
	v.speed = 14.0; GameInput.virtual = {"dodge_right": 1.0}; await secs(0.45); ok(v.lift < -0.35, "on the front wheel", v.lift); GameInput.virtual.clear(); await secs(1.0)
	v.global_position = s[0] + Vector3.UP * 0.1; v.rotation.y = atan2(s[1].x, s[1].z); v.speed = 9.0; GameInput.virtual = {"dodge_left": 1.0, "forward": 1.0}; await secs(2.2); ok(P.vehicle == null and int(ST.tricks().falls) >= 1, "held too long: it goes over", [ST.tricks()]); GameInput.virtual.clear(); await secs(0.5)
func v9_w_digger() -> void:
	Settings.v.npcs = 20; Settings.v.traffic = 0; main.life.leave_place(); var s := _long(); var D: DiggerArms = main.arms_yellow; var v: Vehicle = await _sit("digger", s[0] + s[1] * 20.0, s[1]); var A := DiggerArms.parts(v); await secs(0.3)
	var tip := func() -> float: return A.n_shovel.global_position.y - v.global_position.y
	var y0: float = tip.call(); GameInput.virtual = {"dodge_left": 1.0}; await secs(2.0); GameInput.virtual.clear(); await secs(0.1); ok(tip.call() > y0 + 1.0, "the front shovel goes up", [y0, tip.call()]); GameInput.virtual = {"dodge_right": 1.0}; await secs(2.6); GameInput.virtual.clear(); await secs(0.1); ok(tip.call() < y0 + 0.1, "and down", tip.call())
	for n in main.traffic.people: if n.global_position.distance_to(v.global_position) < 6: n.global_position += Vector3(9, 0, 0)
	GameInput.virtual = {"stance!": 1.0}; await secs(0.1); GameInput.virtual.clear(); await secs(0.1); ok(A.rear, "X changes to the back arm"); var low := 99.0; GameInput.virtual = {"kick!": 1.0}; await secs(0.1); GameInput.virtual.clear(); var seen := false; var look := 0
	for i in 160: await secs(0.1); low = minf(low, A.n_scoop.global_position.y - v.global_position.y); seen = seen or A.load_back.visible; look = maxi(look, main.traffic.people.filter(func(n): return is_instance_valid(n) and n.state in ["watch", "film"]).size()); if D.step < 0 and i > 20: break
	ok(low < 0.45 and seen and D.heaps.size() == 1 and D.holes.size() == 1 and D.step < 0, "it digs: scoop in the ground, earth in it, a heap beside", [low, seen, D.heaps.size(), D.holes.size(), D.step]); ok(look >= 1, "people stand and look", [look, main.traffic.people.size()])
	GameInput.virtual = {"stance!": 1.0}; await secs(0.1); GameInput.virtual.clear(); var h: Vector3 = D.heaps[0][0].global_position; var d: Vector3 = s[1]; v.global_position = Vector3(h.x, v.global_position.y, h.z) - d * 6.0; v.rotation.y = atan2(d.x, d.z); GameInput.virtual = {"dodge_right": 1.0, "forward": 0.6}; for i in 60: await secs(0.1); if A.front_load > 0.3: break
	GameInput.virtual.clear(); ok(A.front_load > 0.3, "the shovel takes the heap", A.front_load); v.speed = 0.0; GameInput.virtual = {"kick!": 1.0}; await secs(0.1); GameInput.virtual.clear(); await secs(0.5); ok(A.front_load == 0.0 and D.heaps.size() >= 1 and A.tip > 0.4, "K tips it out", [A.front_load, D.heaps.size(), A.tip]); _off(v)
# --- the map and its search ----------------------------------------------------------------------------------------------
func v9_w_map() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await at(main.spawn_point(), 0.0); await secs(2.0); var N: Compass = main.nav
	ok(N.close.size() >= 3 and N.close.all(func(q): return q.size() >= 3), "the small map has places around you", N.close.size()); main.pause(); main.menu.open("map"); for i in 12: await get_tree().process_frame
	var M: Menu = main.menu; var B: BigMap = M._big; ok(B.z > 1000.0 and B.at.distance_to(B.here()) < 0.02 if "at" in B else B.z > 1000.0, "opens where you are, streets readable", B.z); B.look_at_km(B.here() + Vector2(300, 200), 20.0); for i in 4: await get_tree().process_frame
	var e := InputEventKey.new(); e.pressed = true; e.keycode = KEY_HOME; e.physical_keycode = KEY_HOME; Input.parse_input_event(e); for i in 90: await get_tree().process_frame
	ok(B.z > 1000.0, "the key brings you back to your place", B.z); B.look_at_km(B.here() + Vector2(300, 200), 20.0); var btn := B.find_children("*", "", true, false).filter(func(n): return n is BaseButton and n.is_visible_in_tree()); ok(btn.size() > 0, "the round button is there"); if btn.size() > 0: btn[0].pressed.emit(); for i in 90: await get_tree().process_frame
	ok(B.z > 1000.0, "the button too", B.z)
	for q in [["shopping mall", ["mall"]], ["gym", ["gym", "exercise"]], ["petrol", ["fuel"]]]:
		M._search(q[0]); await get_tree().process_frame; var F: Array = M._side.get_children().filter(func(c): return c.has_meta("found")).map(func(c): return c.get_meta("found")); var towns := {}; for f in F: towns[f[3]] = 1
		ok(towns.size() >= 15 and F.all(func(f): return f[0] in q[1]) and N.find(q[0]).all(func(f): return f[0] in q[1] or f[1].to_lower().contains(q[0])), "search '%s' finds it in many towns" % q[0], [towns.size(), F.size(), N.find(q[0]).map(func(f): return f[0])])
	var all := Kinds.find(["mall"], "", true, "", 5); var have := {}; for f in all: have[f[3]] = 1
	ok(have.size() == Place.index().size(), "every town has its own mall in the list", [have.size(), Place.index().size()]); M._f_city.select(M._towns.find("madurai")); M._f_kind.select(1); M._filter(); await get_tree().process_frame; var G: Array = M._side.get_children().filter(func(c): return c.has_meta("found")); ok(G.size() > 0 and G.all(func(c): return c.get_meta("found")[3] == "madurai" and c.get_meta("found")[0] == "mall"), "town and kind filter", G.size())
	M._f_own.button_pressed = true; M._f_kind.select(0); M._filter(); G = M._side.get_children().filter(func(c): return c.has_meta("found")); ok(B.only_own and G.size() >= 6 and G.all(func(c): return c.get_meta("found")[4]), "only the special places", G.size()); if G.size() > 0: G[0].pressed.emit(); for i in 60: await get_tree().process_frame
	ok(GameState.pin != Vector2.INF and B.z > 900, "a result jumps there and sets the mark", [GameState.pin, B.z]); main.resume(); main.open_menu(); main.menu.open("map"); for i in 6: await get_tree().process_frame
	main.menu._search("shopping mall"); await get_tree().process_frame; ok(main.menu._side.get_children().any(func(c): return c.has_meta("found")), "also from the main menu")
func v9_w_petrol() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; main.life.leave_place(); var P: Player = main.player; var none := []; var n := 0
	for id in ["chennai", "nagercoil", "madurai", "coimbatore", "tiruppur", "kanyakumari", "delhi", "hyderabad", "kochi", "salem"]:
		if not Place.index().has(id): continue
		var Q := Place.load_place(id) if id != World.P.id else World.P
		for f in Q.head.get("facilities", []):
			if f.t == "fuel" and f.has("yaw"): n += 1; if Petrol.spot(Q, f).is_empty(): none.append(id + " " + str(f.p))
	ok(n >= 5 and none.size() <= n * 0.1, "a pump stands at nearly every petrol bunk", [n, none]); var T: Petrol = main.petrol
	if T.stands.is_empty(): await _open("nagercoil")
	ok(T.stands.size() > 0, "a pump in this town"); if T.stands.is_empty(): return
	var s: Dictionary = T.stands[0]; var b := World.P.nearest(s.p, 8, 3); var a := World.P.along(b[0], b[1]); GameState.coins = 900
	for k in ["bike", "hatch"]:
		var side: Vector3 = Vector3.UP.cross(a[1]).normalized(); if side.dot(s.p - a[0]) < 0: side = -side
		var o: Vector3 = a[0] + side * (World.P.ewidth(b[0]) / 2 - Vehicle.SPECS[k].size.x / 2 - 0.2); o.y = World.P.height(o.x, o.z) + 0.05; await at(s.p + Vector3(sin(s.yaw), 0.2, cos(s.yaw)) * 1.2); await secs(1.0); var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z)), o), Color(0.6, 0.05, 0.05)); main.add_child(v); main.vehicles.append(v); Cabin.st(v).fuel = 0.4; var m0 := GameState.coins; await secs(0.3)
		var of := T.offer(); ok(String(of.get("label", "")).begins_with("Take the hose"), "the pump offers the hose for the " + k, of.get("label", "")); if not of.has("call"): return
		of.call.call(); await secs(2.0); var r1: String = s.rs.text; await secs(1.0); ok(T.filling and s.rs.text != r1 and P.rig._held_n == "nozzle" and T._hose.visible and P.global_position.distance_to(v.global_position) < 2.6, "hose in the hand, numbers run", [r1, s.rs.text, P.global_position.distance_to(v.global_position)])
		for i in 200 if k == "bike" else 0: await secs(0.1); if not T.filling: break
		if k == "hatch": await tap("interact"); await secs(0.2)
		var f: float = Cabin.st(v).fuel; ok(not T.filling and main.life.busy.is_empty() and (f > 0.995 if k == "bike" else f > 0.42 and f < 0.99) and GameState.coins < m0 and absi(m0 - GameState.coins - ceili(T.got * Petrol.RATE)) <= 1, "full or stopped, and paid" , [f, m0 - GameState.coins, T.got]); main.vehicles.erase(v); v.queue_free(); await secs(0.4)
## The metro: which stations, buying, riding, ordering, getting out half way and at the end.
func v9_w_metro() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.rides = true; await _open(OS.get_environment("CITY") if OS.get_environment("CITY") != "" else "chennai"); var L: Life = main.life; var J: Journey = main.journey; var M: Metro = J.metro; var P: Player = main.player
	var F: Array = L.facilities("metro").filter(func(f): return f.n != ""); var most: Dictionary = {}; var from: Dictionary = {}; var to: Dictionary = {}
	for a in F: for b in F: if a.n != b.n and Vector2(a.p[0] - b.p[0], a.p[2] - b.p[2]).length() > 200: var q: Dictionary = Metro.route(main.hubs, F, a, b); if q.stops.size() > most.get("stops", []).size() or q.stops.size() == most.get("stops", []).size() and q.goal > most.goal and a.has("halt"): most = q; from = a; to = b
	print("NOTE stations ", F.map(func(f): return [f.n, f.has("halt")]), " route ", from.get("n"), " to ", to.get("n"), " by ", most.get("stops", []).map(func(f): return f.n), " goal ", most.get("goal")); ok(most.get("stops", []).size() >= 1, "a way between stations"); if most.is_empty(): return
	GameState.coins = 500; L.go_in(from); await secs(0.4); L.tickets("metro"); await secs(0.3); ok(L.asking(), "the counter sells tokens"); var n0 := GameState.coins; var got := false
	for k in 6: for o in L._dlg.duplicate(): if String(o[0]).begins_with(to.n) and not got: got = true; o[1].call(); break
	for k in 4: if not got: await _pick_("More"); for o in L._dlg.duplicate(): if String(o[0]).begins_with(to.n) and not got: got = true; o[1].call(); break
	await secs(0.3); ok(got and (M.token.get("to", {}).get("n", "") == to.n or M.stops.size() > 0 and J.to_name == to.n) and GameState.coins == n0 - Metro.price(most.goal + 1), "paid, the token is in the hand", [got, n0 - GameState.coins])
	if from.has("halt"): await _pick_("To the platform"); await secs(0.4); ok(L.room == null and P.global_position.distance_to(from.halt) < 4.0, "on the platform", P.global_position.distance_to(from.halt)); L.tickets("metro")
	await secs(0.6); ok(J.on and L.room != null and L.room.kind == "metro", "inside the train"); if not J.on: return
	ok(M.halted() and M.open > 0.5, "doors stand open at first", M.open); var seat: Array = L.room.spots.filter(func(q): return q[1] == "metro_seat")[0]; J.use(seat); await secs(0.4); ok(J.sat and P.rig.sit > 0.5, "you sit"); for k in 12: await secs(1.0); if not M.halted(): break
	ok(not M.halted(), "it leaves"); var w0 := M._way; await secs(5.0); ok(M._way > w0 + 2.0 and M.open < 0.05, "it drives with closed doors", [M._way - w0, M.open]); L.close(); await secs(0.2); var c0 := GameState.coins; if not L.asking(): await tap("dodge_right")
	ok(L.asking(), "you can order"); await _pick_("Filter coffee"); await secs(7.0); ok(GameState.coins == c0 - 15 and P.rig._held_n == "glass", "the coffee comes and is paid", [c0 - GameState.coins, P.rig._held_n]); M._came = true
	var names := []; var ends: String = most.stops[-1].n; var hall := 0.0; for k in 900:
		await secs(0.25); if not J.on: break
		if M.halted() and not M.at_.n in names: names.append(M.at_.n); hall = 0.0
		if L.asking(): L.close()
		if M.halted() and M.open > 0.9 and M.at_.n == to.n and to.n != ends: await tap("interact"); await secs(0.3)
	ok(not J.on and L.room == null and names.size() == most.goal + 1, "it stops at every station up to yours", names); ok(P.global_position.distance_to(to.get("halt", Life.front(to))) < 5.0, "you stand at your station", P.global_position.distance_to(to.get("halt", Life.front(to))))
	M.token = {"from": from, "to": to, "fare": 10}; M.board(); await secs(1.0); var dz := L.room.spots.filter(func(q): return q[1] == "metro_door"); M.u = Metro.HOLD - 0.1; await secs(1.0); ok(not M.halted(), "again on the way"); J.use(dz[0]); await secs(0.2); ok(J.on, "no getting out while it moves"); M.u = M.long - 1.0; await secs(3.2); ok(M.halted() and M.open > 0.5, "doors open", M.open); L.close(); var first: Dictionary = M.at_; J.use(dz[0]); await secs(0.4); ok(not J.on and L.room == null and P.global_position.distance_to(first.get("halt", Life.front(first))) < 5.0, "out at the first station", first.n)
