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
