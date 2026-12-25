extends "res://tests/new.gd"
## Tests of people, clothes and fights. Run: godot --headless --fixed-fps 60 --path game -- --script=night_people --part=shop
func v9_shop() -> void:      # trying clothes on: the body must not move by itself, not even a millimetre
	await street(); GameState.coins = 90000; await secs(0.5); GameInput.virtual = {"forward": 1.0}; await secs(0.4); main.store.open(["clothes", "shoes", "access"], "Test shop"); await secs(0.2); GameInput.virtual = {}
	var p0 := P.global_position; var y0 := P.rig.global_rotation.y; var most := 0.0; var turn := 0.0; var hip := 0.0; var h0 := P.rig.skel.get_bone_global_pose(0).origin; var acts := {}
	var L := ["o1", "o4", "o15", "o21", "o28", "o33", "o37", "o43", "sneak_w", "cap_red", "round"]
	for id in L:
		if not main.store._try == id: main.store._pick(id)
		for i in 40:
			await get_tree().physics_frame; most = maxf(most, P.global_position.distance_to(p0) + P.rig.position.length()); turn = maxf(turn, absf(angle_difference(y0, P.rig.global_rotation.y))); hip = maxf(hip, P.rig.skel.get_bone_global_pose(0).origin.distance_to(h0)); acts[P.rig.act] = 1
	ok(most < 0.001, "the hero keeps the place", most); ok(turn < 0.001, "and does not turn", turn); ok(hip < 0.05, "the body does not hop", hip); ok(acts.keys() == [""], "no gestures", acts.keys())
	main.store._spin = PI; await secs(1.0); ok(absf(angle_difference(P.rig.rotation.y, P.heading + PI)) < 0.05, "turns when asked", P.rig.rotation.y - P.heading); main.store.close(); ok(not P.posing and GameInput.enabled, "free again")
	GameInput.virtual = {"forward": 1.0}; await secs(1.0); GameInput.virtual = {}; ok(P.global_position.distance_to(p0) > 1.0, "walks away", P.global_position.distance_to(p0))
	var bad := []; for i in Goods.OUTFITS.size(): GameState.outfit = i; Goods.dress(P); var m := P.rig.mesh.mesh; if m.get_surface_count() < 5 or not is_finite(m.get_aabb().size.length()) or m.get_aabb().size.y > 2.1: bad.append(i)
	ok(bad.is_empty(), "every outfit can be worn", "%d outfits" % Goods.OUTFITS.size()); for id in Wardrobe.GEAR: Goods.give(id); Goods.use(id, P); if Goods.info(id).slot != "outfit" and GameState.worn.get(Goods.info(id).slot, "") != id: bad.append(id)
	ok(bad.is_empty(), "everything to put on can be put on", bad)
func v9_heads() -> void:      # caps and spectacles: the middle of the thing is the middle of the head, for every hero
	await street(); var bad := []; for o in [0, 1, 2, 3, 4, 5]:
		GameState.outfit = o; for q in ["cap_red", "aviator", "helmet_w", "headset", "topi", "specs"]:
			if not Goods.ITEMS.has(q): continue
			GameState.worn = {Goods.ITEMS[q].slot: q}; Goods.dress(P); var n := 0; for c in P.rig.skel.get_children():
				if not c.has_meta("worn"): continue
				var a: AABB = c.get_child(0).mesh.get_aabb(); n += 1; if absf(a.get_center().x) > 0.006: bad.append([o, q, a.get_center().x])
			if n != 1: bad.append([o, q, n])
	ok(bad.is_empty(), "in the middle on every hero", bad)
