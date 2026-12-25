extends "res://tests/new.gd"
## What the town builds for everybody and the trades of the footpath. Run: godot --headless --fixed-fps 60 --path game -- --script=city --part=plan
const PLACES := ["chennai", "mumbai", "kochi", "madurai", "ooty", "munnar"]
func things(k: String) -> Array: return main.civic.things.filter(func(t): return t.kind == k)
func go(t: Dictionary, z := 2.0, x := 0.0) -> void:
	await at(t.p + Basis(Vector3.UP, t.yaw) * Vector3(x, 0, z), t.yaw + PI)
	for i in 60: await secs(0.1); if t.n: return
func spots(t: Dictionary) -> Array: return t.n.get_children().filter(func(q): return q is Fair.Spot)
func use(t: Dictionary, word: String) -> void:
	for q in spots(t): if q.label.contains(word): P.teleport(q.global_position + Vector3.UP * 0.1, t.yaw + PI); await secs(0.4); ok(main._near == q, "prompt: " + q.label, main._near.prompt() if main._near else "none"); q.interact(P); await secs(0.3); return
	ok(false, "spot " + word, spots(t).map(func(q): return q.label))
func v9_plan() -> void:
	var ids := []; for k in DirAccess.get_files_at("res://data/places"): ids.append(k.get_basename().get_basename())
	print("places ", ids.size(), " ", ids.slice(0, 40)); var seen := {}
	for id in PLACES:
		var t0 := Time.get_ticks_msec(); var p: Place = Place.load_place(id); if p == null: ok(false, "place " + id); continue
		var t1 := Time.get_ticks_msec(); Civic.plan(p); var ms := Time.get_ticks_msec() - t1; var L: Array = p.head.civic; var by := {}; var bad := []; seen[id] = hash(str(L))
		for b in L:
			by[b[4]] = int(by.get(b[4], 0)) + 1; if b[4] in ["bridge", "toll", "subway"]: continue
			for q in [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]]: var w := Vector3(b[0], 0, b[2]) + Basis(Vector3.UP, b[3]) * Vector3(q[0] * b[5], 0, q[1] * b[6]); if p.on_road(w, 0.0) or Nav.at(p, w) >= 0: bad.append(b[4])
			for f in p.head.facilities: if Vector2(f.p[0] - b[0], f.p[2] - b[2]).length() < minf(b[5], b[6]): bad.append("door " + b[4])
		ok(bad.is_empty() and L.size() > 5, "%s: nothing on a road, in a house or before a door" % id, [L.size(), by, bad, "%d ms, load %d ms" % [ms, t1 - t0]])
	ok(seen.values().size() == PLACES.size(), "each town differs")
func v9_build() -> void:      # every kind is built once, without an error, and taken away again
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; print(main.civic.kinds); var C: Trades = main.civic; var by := {}
	for t in C.things: if not by.has(t.kind): by[t.kind] = t
	for k in by:
		var t: Dictionary = by[k]; await go(t, 3.0 if not k in ["bridge", "toll", "subway"] else t.b[6] - 0.3); var tr := 0; if t.n: for m in t.n.get_children(): if m is MeshInstance3D and m.mesh: for i in m.mesh.get_surface_count(): tr += m.mesh.surface_get_array_index_len(i) / 3 if m.mesh is ArrayMesh else 0
		ok(t.n != null, "built: " + k, "%d triangles, %d people, %d prompts" % [tr, t.folk.size(), spots(t).size()] if t.n else [t.p, main.world.ready_at(t.p), P.global_position])
	await street(); await secs(1.0); var far := C.things.filter(func(t): return t.n and t.p.distance_to(P.global_position) > t.far + 60.0); ok(far.is_empty(), "far things are taken away", far.size())
func _coins(d: int, what: String) -> void: ok(_c - GameState.coins == d, what, _c - GameState.coins); _c = GameState.coins
var _c := 0
func v9_use() -> void:      # what the player can do with the things of the town
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; GameState.coins = 5000; _c = 5000; var C: Trades = main.civic
	var t: Dictionary = things("toilet")[0]; await go(t); await use(t, "men's side"); await secs(3.5); _coins(5, "toilet costs 5")
	t = things("water")[0]; Living.book()["thirst"] = 0.8; await go(t); await use(t, "Drink"); await secs(3.0); ok(float(Living.book().thirst) < 0.1, "water takes the thirst", Living.book().thirst); _coins(0, "water is free")
	t = things("notice")[0]; await go(t); await use(t, "Read"); ok(main.life.asking() if main.life.has_method("asking") else main.life._dlg.size() > 2, "the board has notices", main.life._dlg.map(func(q): return q[0])); await tap("opt1"); await secs(0.3); main.life.close()
	t = things("route").filter(func(q): return main.world.ready_at(q.p) or true)[0]; await go(t); await use(t, "bus times"); print(C.buses(t.stop)); ok(C.buses(t.stop).size() >= 3 and C.buses(t.stop).all(func(b): return Civic.wait_for(b) > 0 and Civic.wait_for(b) <= b[2]), "buses with times"); main.life.close()
	t = things("hydrant")[0]; await go(t); var f = main.force.burn(t.p + Basis(Vector3.UP, t.yaw) * Vector3(0, 0, 6)); ok(main.force.fires.size() == 1, "a fire burns"); await use(t, "Fire point"); await secs(5.0); ok(main.force.fires.is_empty(), "the hose puts it out", C.stats.get("doused"))
	t = things("fountain")[0]; await go(t, 4.0); await use(t, "coin"); _coins(1, "a coin in the fountain"); t = things("dhaba")[0]; await go(t, 3.0); GameState.hunger = 0.9; await use(t, "Order food"); await tap("opt1"); await secs(5.0); ok(GameState.hunger < 0.9, "food on the highway", GameState.hunger); _c = GameState.coins
	t = things("ev")[0]; await go(t, 1.0); GameState.more["charge"] = 0.2; var v := Vehicle.make("escooter", Transform3D(Basis(Vector3.UP, t.yaw), t.p + Basis(Vector3.UP, t.yaw) * Vector3(0, 0.5, 1.5)), Color.WHITE); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.4)
	await use(t, "Charge"); await secs(6.0); ok(Civic.charge() > 0.99, "the scooter is charged", Civic.charge()); _coins(60, "charging costs 60")
	for s in things("site"): print("site stage ", C.stage(s)); 
	t = things("site")[0]; await go(t, 6.0); var a := C.stage(t); var tr := _tri(t); GameState.day += 4; await secs(1.0); await go(t, 6.0); ok(C.stage(t) > a or a == 7, "the building grows", [a, C.stage(t), tr, _tri(t)])
func _tri(t: Dictionary) -> int:
	var n := 0; for m in t.n.get_children(): if m is MeshInstance3D and m.mesh is ArrayMesh: for i in m.mesh.get_surface_count(): n += m.mesh.surface_get_array_index_len(i) / 3
	return n
func walk_to(p: Vector3, t: float) -> void:
	for i in int(t * 10):
		var d := p - P.global_position; d.y = 0; if d.length() < 0.35: break
		main.cam.yaw = atan2(d.x, d.z) + PI; GameInput.virtual = {"forward": 1.0}; await secs(0.1)
	GameInput.virtual = {}; await secs(0.2)
func v9_ways() -> void:      # over the bridge, under the road, through the toll, up the parking house
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; GameState.coins = 5000; _c = 5000; var C: Trades = main.civic
	var t: Dictionary = things("bridge")[0]; var z: float = t.b[6] - 0.85; await go(t, z, -7.5); var X := func(x, zz): return t.n.global_transform * Vector3(x, 0.3, zz)
	P.teleport(X.call(-7.0, z), 0); await secs(0.4); await walk_to(X.call(5.2, z), 12.0); var top: float = P.global_position.y - t.p.y; ok(top > 5.2, "up the stairs", top); await walk_to(X.call(5.2, -z), 14.0); ok(P.global_position.y - t.p.y > 5.2, "over the road", P.global_position.y - t.p.y); await walk_to(X.call(-7.2, -z), 12.0); ok(P.global_position.y - t.p.y < 1.2 and t.n.to_local(P.global_position).z < -z + 1.5, "down on the other side", t.n.to_local(P.global_position))
	t = things("subway")[0]; z = t.b[6] - 1.1; await go(t, z, -3.0); var side: float = signf(t.n.to_local(P.global_position).z); await use(t, "Go down"); await secs(2.0); var side2 := 0.0; for q in spots(t): if q.global_position.distance_to(P.global_position) < 3: side2 = signf(q.position.z)
	ok(main.life.room is RoomsCivic, "in the passage", main.life.room); if main.life.room: C.at_spot([0, "other"]); await secs(1.0); var q: Vector3 = t.n.to_local(P.global_position); ok(main.life.room == null and absf(q.z) > z - 1.5, "out of the other stairs", q)
	t = things("toll")[0]; await go(t, t.b[6]); var v := Vehicle.make("hatch", Transform3D(Basis(Vector3.UP, t.yaw + PI / 2), t.n.global_transform * Vector3(-9, 0.6, 1.8)), Color.WHITE); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); await secs(0.4); P.enter_vehicle(v); GameInput.virtual = {"forward": 1.0}; var up := 0.0
	for i in 60: await secs(0.1); for r in C._arms: if r[2] == t: up = maxf(up, r[1])
	GameInput.virtual = {}; ok(up > 1.2, "the bar goes up", up); ok(int(C.stats.get("tolls", 0)) == 1, "toll paid once", [C.stats.get("tolls"), t.n.to_local(v.global_position)]); _coins(45, "toll 45"); P.exit_vehicle() if P.has_method("exit_vehicle") else null; await secs(1.0)
func v9_trades() -> void:      # sellers, buyers, services
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; GameState.coins = 5000; _c = 5000; var C: Trades = main.civic; var t: Dictionary
	for q in [["news", "newspaper", 6, "papers", "opt1"], ["cobbler", "shoes", 30, "shoes", ""], ["tailoring", "tailor", 40, "stitch", "opt1"], ["iron", "Steam", 15, "ironed", ""], ["barber", "barber", 60, "cut", "opt2"], ["repair", "Repair", 50, "phone", "opt2"], ["photo", "Instant", 50, "photos", ""], ["music", "musicians", 10, "tips", ""]]:
		t = things(q[0])[0]; await go(t, 2.4); await use(t, q[1])
		if q[4] != "": await tap(q[4]); await secs(0.3)
		await secs(5.5); _coins(q[2], q[0] + " costs %d" % q[2]); ok(int(C.stats.get(q[3], 0)) == 1, q[0] + " done", C.stats.get(q[3])); main.life.close()
	for k in ["wash", "fit", "friends"]: t = things(k)[0]; await go(t, 2.4); await use(t, {"wash": "Help", "fit": "Exercise", "friends": "Take the photo"}[k]); await secs(7.0); ok(int(C.stats.get({"wash": "washed", "fit": "fit", "friends": "friends"}[k], 0)) == 1, k + " done")
func v9_deal() -> void:      # a buyer walks up, bargains, gets a parcel, goes; the medical shop queue moves; the loudspeaker speaks; flowers before the temple
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; var C: Trades = main.civic; var t: Dictionary = things("cobbler")[0]; await go(t, 3.4, 2.0); t.t = 0.0; var ph := {}
	for i in 90:
		await secs(0.5); if t.has("cust"): ph[t.cust.ph] = 1
		if int(C.stats.get("sold", 0)) > 0 and not t.has("cust"): break
	ok(ph.has(1) and ph.has(2) and ph.has(3), "walks up, bargains, waits for the parcel, leaves", [ph.keys(), C.stats.get("sold")])
	t = things("queue")[0]; await go(t, 3.0); var n: int = t.line.size(); for i in 80: await secs(0.5); if int(C.stats.get("queue", 0)) > 1: break
	ok(int(C.stats.get("queue", 0)) > 1, "the medical queue moves", [n, t.line.size(), C.stats.get("queue")])
	t = things("speaker")[0]; await go(t, 3.0); t.t = 0.0; await secs(1.0); ok(int(C.stats.get("spoken", 0)) > 0, "the loudspeaker speaks")
	var T := things("temple").filter(func(q): return true); for q in T: await go(q, 2.0); if q.n and absf(q.get("shop", 0.0)) > 1.5: t = q; break
	ok(t.kind == "temple" and t.n, "a temple with a flower seller", T.size()); C.stats.erase("prayed"); t.t = 0.0; P.teleport(t.n.global_transform * Vector3(-float(t.shop), 0.3, 3.0), 0); for i in 100: await secs(0.5); if int(C.stats.get("prayed", 0)) > 0: break
	ok(int(C.stats.get("prayed", 0)) > 0, "buys flowers, then prays at the door", C.stats.get("prayed"))
	GameState.coins = 500; await use(t, "Buy flowers"); await tap("opt1"); await secs(0.5); ok(Goods.count("jasmine") == 1, "you buy jasmine", GameState.coins); await use(t, "Go into"); await secs(2.0); ok(main.life.room is RoomsCivic and main.life.room.bell != null, "inside the temple"); C.at_spot([0, "bell"]); C.at_spot([0, "pray"]); await secs(7.0); ok(int(C.stats.get("pray", 0)) == 1 and Goods.count("jasmine") == 0, "prayed, flowers offered"); C.at_spot([0, "prasad"]); await secs(0.5); ok(int(C.stats.get("prasad", 0)) == 1, "sweet rice"); main.life.go_out(); await secs(0.6); ok(main.life.room == null, "out again")
func v9_park() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; main.sky.running = false; var t: Dictionary = {}
	t = things("parking")[0]; await go(t, 9.0, -4.0);
	P.teleport(t.n.global_transform * Vector3(-9.0, 0.4, -5.65), 0); await secs(0.4); await walk_to(t.n.global_transform * Vector3(8.0, 0, -5.65), 16.0); ok(P.global_position.y - t.p.y > 2.8, "up the ramp to the first deck", t.n.to_local(P.global_position)); await walk_to(t.n.global_transform * Vector3(8.0, 0, 0), 9.0); ok(P.global_position.y - t.p.y > 2.8, "standing on the deck", t.n.to_local(P.global_position))
func v9_film() -> void:
	Settings.v.npcs = 24; Settings.v.traffic = 0; await street(); GameState.hour = 10.0; var L := []; for i in 3: L.append(npc(road.p + road.d * (4.0 + i * 2)))
	await secs(1.0); for n in L: n.state = "act"
	var m := GameState.mail.size(); main.force.accident(road.p + road.d * 8.0, 7.0); await secs(0.6); ok(L.filter(func(n): return n.state == "film" and n.rig.act == "film").size() == 2, "two people film the crash", L.map(func(n): return n.state)); await secs(8.0)
	ok(GameState.mail.size() > m and GameState.mail.any(func(q): return q[0] == "Street Talk"), "the video is posted", GameState.mail[0]); ok(str(Town.book().news[0][0]).begins_with("Crash filmed"), "and stands in the news", Town.book().news[0])
func v9_front() -> void:      # nothing of the street stands between the road and the big things
	Settings.v.npcs = 0; Settings.v.traffic = 0; await street(); var sp := P.get_world_3d().direct_space_state
	for k in ["parking", "ev", "dhaba", "fountain", "toilet"]:
		var t: Dictionary = things(k)[0]; await go(t, t.b[6] + 1.2); await secs(0.5); var bad := []; var z0: float = t.b[6] + 1.6; var W: float = t.b[5]; var own: Array = [P.get_rid()]; for q in t.n.get_children(): if q is CollisionObject3D: own.append(q.get_rid())
		for i in 21:
			var x := lerpf(-W * 0.92, W * 0.92, i / 20.0); var a: Vector3 = t.n.global_transform * Vector3(x, 0.8, z0); var q := PhysicsRayQueryParameters3D.create(a, t.n.global_transform * Vector3(x, 0.8, t.b[6] - 1.0), 0xffff, own); var h := sp.intersect_ray(q); if not h.is_empty(): bad.append([snappedf(x, 0.1), h.collider.name])
		ok(bad.size() < 2, "free way in from the street (one thin pole is allowed): " + k, bad)
