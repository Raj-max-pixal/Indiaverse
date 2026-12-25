extends "res://tests/fix13.gd"
## Night work, area "world": doors, map, bridges, garage, yard, vehicles, potholes, petrol, metro.
func _all_places() -> Array: var a: Array = Place.index().keys(); a.sort(); return a
## Every door the game invents or takes from the map, in every place. Loads only the data, not the streets. --only=chennai for one
func v9_w_doors() -> void: await _doors(["chennai", "bengaluru", "nagercoil", "munnar"])
func v9_w_doors1() -> void: await _doors(_all_places().slice(0, 22))
func v9_w_doors2() -> void: await _doors(_all_places().slice(22, 44))
func v9_w_doors3() -> void: await _doors(_all_places().slice(44))
func _doors(a: Array) -> void:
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
func _bake(a: Array, n: String) -> void:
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
