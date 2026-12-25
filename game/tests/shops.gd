extends "res://tests/smoke.gd"
## Shops seen from the street and falling water. Run: godot --headless --fixed-fps 60 --path game -- --script=shops --part=goods,fronts,enter,water [--place=nagercoil]
func v9_goods() -> void:      # every trade has its own shelves, counter, board and things on the step
	var seen := {}; var least := 9999; var most := 0; var bare := []
	for t in Shops.TRADE:
		var a := MeshBuilder.new(); var b := MeshBuilder.new(); Shops.build(a, b, 4.6, 1.5, 3.2, t, Color.WHITE, 12)
		var s := a.surf("goods"); var u := Rect2(s.u[0], Vector2.ZERO); for i in 4: u = u.expand(s.u[i])
		var q := Shops.wall(Shops.TRADE.find(t)); ok(q.grow(0.001).encloses(u) and u.get_area() > q.get_area() * 0.8, "shelves of " + t); seen[u.position] = t
		var n: int = (s.i.size() + b.surf("goods").i.size()) / 3; least = mini(least, n); most = maxi(most, n); if a.surf("goods").i.size() / 3 < 20: bare.append(t)
		ok(a.surfs.has("signs") or a.surfs.has("signs2"), "a board for " + t)
	ok(seen.size() == 32, "32 different shelves", seen.size()); ok(least > 40 and most < 1900, "goods in every shop, not too many triangles", [least, most]); ok(bare.is_empty(), "something to see from far too", bare)
	for t in Shops.OF: ok(Shops.OF[t] in Shops.TRADE, "a shop type has its trade: " + t)
	for t in Shops.STREET: if not t in Shops.TRADE: ok(false, "unknown trade", t)
func v9_fronts() -> void:
	var F: Array = main.life.facilities().filter(func(f): return Shops.OF.has(f.t)); var with: Array = F.filter(func(f): return f.has("front")); ok(with.size() > F.size() * 0.6, "shops that you can enter have a real front", "%d of %d" % [with.size(), F.size()])
	var here := P.global_position; with.sort_custom(func(a, b): return Life.at(a).distance_squared_to(here) < Life.at(b).distance_squared_to(here))
	for f in with.slice(0, 6):
		await at(Life.at(f) + Vector3.UP * 0.3, f.yaw); var hit: String = "" if not f.front.has("deep") else Shops.trade_of(f)
		for c in main.world.chunks.values(): for q in _shops(c): if Vector2(q[0].x - f.front.mid.x, q[0].z - f.front.mid.z).length() < 0.6: hit = q[1]
		ok(hit == Shops.trade_of(f), "%s looks like one" % f.t, hit); ok(P.global_position.distance_to(Life.at(f)) < 1.6, "you can stand at its door", P.global_position.distance_to(Life.at(f)))
	var all := []; for c in main.world.chunks.values(): all.append_array(_shops(c))
	var same := 0; var kinds := {}; for i in all.size(): kinds[all[i][1]] = 1; for j in i: if all[i][1] == all[j][1] and all[i][0].distance_to(all[j][0]) < 7.0: same += 1
	ok(all.size() > 20, "shops in the street", all.size()); ok(kinds.size() >= 12, "many trades", kinds.size()); ok(same <= all.size() / 25, "neighbours differ", "%d alike of %d" % [same, all.size()])
func _shops(c) -> Array: var n = c if c is Node else (c.get("node") if c is Dictionary else null); return n.get_meta("shops", []) if n is Node else []
func v9_enter() -> void:
	GameState.hour = 11.0; var n := 0
	for f in main.life.facilities(): if f.has("front") and Life.open_now(f) and n < 3: n += 1; await at(Life.at(f) + Vector3.UP * 0.3, f.yaw); main.life.go_in(f); await secs(0.8); ok(main.life.room != null, "inside " + f.t); main.life.go_out(); await secs(0.8); ok(main.life.room == null and P.global_position.distance_to(Life.at(f)) < 6, "out again in front of it", P.global_position.distance_to(Life.at(f))); ok(P.is_on_floor(), "on the ground")
	ok(n > 0, "shops to enter", n)
func _home() -> Dictionary: var L: Array = main.life.facilities("home"); return L[0] if L.size() > 0 else {"t": "home", "n": "", "p": [road.p.x, road.p.y, road.p.z], "yaw": 0.0}
func v9_water() -> void:
	await at(road.p, road.yaw); main.weather.set_rain(true, true); await secs(0.6); var m: MultiMeshInstance3D = main.weather._mm; ok(m.visible and m.multimesh.instance_count == WaterFx.STREAKS + WaterFx.SHEETS, "it rains", m.multimesh.instance_count); var l: Node = m.get_node("landing"); ok(l.is_visible_in_tree() and l._for == World.P, "drops land on the ground")
	var home: Dictionary = _home(); await at(Life.at(home), home.yaw); main.life.go_in(home); await secs(0.6); ok(not m.visible, "no rain in a room"); var R = main.life.room; ok(R._tap != Vector3.INF, "the basin has a tap"); R.run_tap(0.5); await secs(0.2); ok(R.has_node("tap"), "the tap runs"); await secs(0.8); ok(not R.has_node("tap"), "the tap stops")
	R.spray(true); await secs(0.2); ok(R._spray.emitting and R._spray.get_node("wet").visible, "the shower runs"); R.spray(false); ok(not R._spray.emitting and not R._spray.get_node("wet").visible, "the shower stops"); main.life.go_out(); await secs(0.6)
	var pud := 0; for i in 400: pud += int(WaterFx.puddle(road.p + road.d * i * 0.4))
	ok(pud > 8 and pud < 300, "puddles here and there", pud); main.weather.set_rain(false, true)
