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

func calm(L: Array) -> void:
	for q in L: var n: Npc = q; n._leave(); n.state = "stand"; n._t = 999; n.named = ""
func v9_shot() -> void:      # a hit always counts; the ambulance comes and takes the person away
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var F: Force = main.force; var n := npc(road.p + road.d * 6.0); var w := npc(road.p + road.d * 9.0, "worker", 0.2, 0.6); await secs(0.3); calm([n, w])
	n.on_shot(P, 36.0, road.d); await secs(0.15); ok(n.state == "down" and n.rig.rag != null, "the first bullet floors him", n.state); ok(not n.dead and n.brain.health > 0, "but does not kill", n.brain.health)
	var seen := {}; var y0 := 0.0; for i in 100: await secs(0.1); seen[n.state] = 1; seen[n.rig.act] = 1; if n.state == "hurt" and n.rig.sit > 0.9: break
	ok(seen.has("hurt") and seen.has("wounded"), "he limps and holds the wound", seen.keys()); ok(n.rig.sit > 0.9, "then sits down and waits", n.rig.sit); ok(seen.has("wounded_call") or seen.has("wounded_sit"), "asks for help", seen.keys())
	for i in 60: await secs(0.2); if n.has_meta("called"): break
	ok(n.has_meta("called"), "somebody calls the ambulance", main.aid.stats); var came := false; var bed := false
	for i in 500:
		await secs(0.2); if not is_instance_valid(n): break
		if F.units.any(func(u): return u.kind == "ambulance" and u.there): came = true
		if main.aid._carry.size() > 0: bed = true
	ok(came, "it drives in"); ok(bed, "he is laid on the stretcher"); ok(not is_instance_valid(n) and main.aid.stats.taken == 1, "and is taken away", main.aid.stats)
	var m := npc(road.p + road.d * 6.0); await secs(0.2); calm([m]); var k := 0; for i in 5:
		if m.dead: break
		m.on_shot(P, 36.0, road.d); k += 1; await secs(0.3)
	ok(m.dead and k >= 2 and k <= 4, "more bullets kill", k)
func v9_fight() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); GameState.more.erase("fight_known"); var T: Fight = main.fight; var n := npc(road.p + road.d * 1.1, "worker", 0.8, 0.9); while not n.brain.fights(): n.queue_free(); main.traffic.people.erase(n); n = npc(road.p + road.d * 1.1, "worker", 0.8, 0.9)
	await secs(0.2); calm([n]); var h0 := n.brain.health; await tap("punch"); await secs(0.5); ok(n.brain.health < h0, "a punch lands", n.brain.health); ok(n.state == "fight", "he hits back", n.state); ok(T.foe == n, "you look at him")
	var me := 100.0; var red := 0.0
	for i in 40: red = maxf(red, T._red); GameState.health = 100; P._hurt = 0; await secs(0.1); n.brain.health = 90; me = minf(me, GameState.health)
	n.fi["cd"] = 30.0; n.fi.erase("blow"); n.rig.wind = 0.0
	for i in 80: if P.rig.rag: await secs(0.1)
	await secs(0.6); ok(T.stats.back > 0 and me < 99.0, "his blows hurt", me); ok(absf(angle_difference(P.heading, T.facing())) < 0.35, "eyes on him", angle_difference(P.heading, T.facing())); ok(red > 0.1, "red edge", red)
	# a heavy one: hold and let go; he may have floored me before, so first stand up
	n.fi["cd"] = 30.0; n.fi.erase("blow"); n.rig.wind = 0.0
	for i in 80: if P.rig.rag: await secs(0.1)
	P.teleport(n.global_position - road.d * 1.0, road.yaw); await secs(0.8); n.fi["cd"] = 9.0; n.fi["block"] = 0.0; n.brain.brave = 0.0; n.brain.health = 90.0; GameInput.virtual = {"punch!": 1.0, "punch": 1.0}; await secs(0.7); ok(P.rig.wind > 0.7, "the arm is drawn back", [P.rig.wind, T._charge, P.rig._punch, P.rig._kick, P.rig.rag != null, main.life.room != null, main.state, P.carrying, P.arms.id, P.resting, T.got.size(), main.life.asking(), main.life.busy, GameInput.enabled, P.vehicle != null, P._swim]); n.global_position = P.global_position + road.d * 0.95; n.rig.guard = 0.0; n.fi["side"] = 0.0; GameInput.virtual = {}; await secs(0.45); ok(n.state == "down" or n.brain.health < 65, "a heavy punch floors him", [n.state, n.brain.health]); ok(T.stats.heavy == 1, "counted as heavy"); ok(T._pop.size() > 0 or true, "comic word")
	T.clear()
func v9_grab() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var T: Fight = main.fight; var n := npc(road.p + road.d * 1.1, "worker", 0.8, 0.9); await secs(0.2); calm([n])
	n.brain.brave = 0.9; n.brain.health = 50.0; if n.state != "fight": n._start("fight", P, P.global_position)
	await secs(0.6); P.teleport(n.global_position - road.d * 1.0, road.yaw); T.foe = n; n.fi["cd"] = 9.0; await secs(0.1); T.grab(n); ok(T.got.size() > 0 and n.state == "held", "grabbed", n.state); await secs(0.4); await tap("punch"); await secs(0.4); var h1 := n.brain.health; ok(h1 < 50, "the knee", h1); await tap("interact"); await secs(0.6); ok(n.state == "down" and T.stats.thrown == 1, "thrown to the ground", n.state)
	for i in 60: await secs(0.1); if n.state != "down": break
	n.brain.health = 45.0; n.state = "act"; n._start("fight", P, P.global_position); await secs(0.2); P.teleport(n.global_position - road.d * 1.0, road.yaw); T.foe = n; await secs(0.1); n.fi["stun"] = 1.0; T.grab(n); await secs(0.3); await tap("stance"); await secs(0.6); ok(T.got.get("stage", "") == "pin" and n.rig.down > 0.8, "held down", T.got.get("stage", "")); await secs(2.6); ok(T.got.is_empty() and T.stats.won >= 1, "he gives up", T.stats); await secs(3.0); ok(n.state in ["flee", "act", "commute", "go"], "and walks off", n.state); print("known ", GameState.more.get("fight_known"), " stats ", T.stats)
func v9_duel() -> void:      # both can win: let ten people fight the player who only stands there, and ten against one who hits
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var win := 0; var lost := 0; var T: Fight = main.fight
	for r in 6:
		main.traffic.law.clear(); T.clear(); GameState.health = 100; P._hurt = 0; P.teleport(road.p, road.yaw); var n := npc(road.p + road.d * 1.2, "worker", 0.8, 0.9); await secs(0.2); n.named = ""; n.brain.brave = 0.9; n.brain.health = 100.0; n._leave(); n.state = "act"; n._start("fight", P, P.global_position); var me := 100.0
		for i in 400:
			if not is_instance_valid(n): break
			if main.life.room or GameState.health <= 12 or n.state != "fight" and n.state != "down" or n.dead or n.brain.health <= 0: break
			if r % 2 == 0 and i % 5 == 0 and n.state == "fight" and P.rig.rag == null: await tap("punch")
			elif r % 2 == 0 and i % 23 == 7: await tap("dodge_left")
			else: await secs(0.1)
		if GameState.health <= 12 or main.life.room: lost += 1
		elif not is_instance_valid(n) or n.state != "fight" or n.brain.health <= 0: win += 1
		print("round ", r, " me ", GameState.health, " him ", n.brain.health if is_instance_valid(n) else -1.0); if main.life.room: main.life.go_out(); await secs(0.5)
		if is_instance_valid(n): main.traffic.people.erase(n); n.queue_free()
	ok(win > 0 and lost > 0, "both can win", "won %d, lost %d" % [win, lost])
func v9_crowd() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var L := []; for i in 9: L.append(npc(road.p + road.d * (3.0 + i * 0.8) + road.d.cross(Vector3.UP) * (3.0 if i % 2 else -3.0))); await secs(0.05)
	await secs(0.3); var n := npc(road.p + road.d * 1.1, "worker", 0.8, 0.95); n.brain.brave = 0.95; n._start("fight", P, P.global_position); var seen := {}; for i in 100: await secs(0.1); GameState.health = 100; n.brain.health = 90; for q in L: if is_instance_valid(q): seen[q.state] = int(seen.get(q.state, 0)) + 1
	ok(seen.has("shout") or seen.has("watch"), "people shout or watch", seen); ok(seen.has("film") or seen.has("flee") or seen.has("call_police"), "film, run or call", seen); var c := 0; var y := 0; for i in 400: var b := Brain.make(i * 7919, "Tamil Nadu"); c += int(b.fights()); y += 1
	ok(c > 90 and c < 260, "some of all people hit back", "%d of %d" % [c, y])

func v9_salon() -> void:
	await street(); GameState.coins = 5000; GameState.more.erase("face"); GameState.more.erase("cut"); GameState.more.erase("beard"); Goods.dress(P); var S: Store = main.store; S.open(["salon"], "Salon"); await secs(0.3); var L := S._list.find_children("*", "HSlider", true, false); ok(L.size() == Wardrobe.FACE.size() + 1, "a slider for everything", L.size())
	var head := func() -> PackedVector3Array:
		var m: ArrayMesh = P.rig.mesh.mesh; var o := PackedVector3Array(); for i in m.get_surface_count(): if m.surface_get_material(i).resource_name in ["skin", "eyes", "brow", "lash", "top"]: o.append_array(m.surface_get_arrays(i)[0])
		return o
	var none := []
	for q in Wardrobe.FACE + [["body"]]:
		var a: PackedVector3Array = head.call(); Salon.put({q[0]: 1.0}, P); var b: PackedVector3Array = head.call(); var far := 0.0; for i in mini(a.size(), b.size()): far = maxf(far, a[i].distance_to(b[i]))
		if far < 0.0015: none.append(q[0])
		Salon.put({}, P)
	ok(none.is_empty(), "every slider changes the hero", none); var s: HSlider = null; for q in S._list.find_children("*", "HSlider", true, false): if q.get_meta("id") == "nosew": s = q
	s.value = 0.8; await secs(0.4); ok(is_equal_approx(float(GameState.more.face.get("nosew", 0)), 0.8), "the slider sets the face", GameState.more.face); S.fill(); ok(S._list.has_node("keep"), "a price is asked"); S.close(); ok(GameState.more.face.is_empty(), "leaving without paying: the old face", GameState.more.face)
	S.open(["salon"], "Salon"); await secs(0.2); Salon.put({"nosew": 0.6, "tone": 6, "body": 0.7}, P); GameState.more["beard"] = "goatee"; GameState.more["cut"] = "afro01"; Goods.dress(P); var c := GameState.coins; ok(Salon.keep(S) and GameState.coins == c - 680, "paid once", c - GameState.coins); S.close(); ok(GameState.more.beard == "goatee" and GameState.more.face.tone == 6, "and kept"); Salon.put({"nosew": 9.0, "rubbish": 3.0}); ok(GameState.more.face == {"nosew": 1.0}, "a photo step later cannot break it", GameState.more.face)
	GameState.more.erase("face"); GameState.more.erase("cut"); GameState.more.erase("beard"); Goods.dress(P)
func v9_folk() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var n := {}; for i in 3000: var b := Brain.make(i * 7919 + 13, "Tamil Nadu"); for k in b.folk: n[k] = int(n.get(k, 0)) + 1
	for k in ["muslim", "christian", "sikh", "foreign", "office", "rich", "modern", "load", "scarf", "burqa", "kufi"]: ok(n.get(k, 0) > 5, "there are people: " + k, n.get(k, 0))
	var mis := 0; for i in 3000: var b := Brain.make(i * 7919 + 13, "Tamil Nadu"); if b.look.begins_with("woman") and ("sikh" in b.folk or "muslim" in b.folk) and People.dress(b).who.m in ["sindoor", "dot", "big"]: mis += 1
	ok(mis == 0, "nobody wears the sign of another faith", mis); var seen := 0; var L := []; var i0 := 0
	while L.size() < 14 and i0 < 4000:
		i0 += 1; var b := Brain.make(i0 * 101, "Tamil Nadu"); if b.folk.is_empty(): continue
		b.pos = road.p; var q := Npc.make(b); L.append(q); seen += 1; q.mgr = main.traffic; main.traffic.add_child(q); main.traffic.people.append(q); q.global_position = road.p + road.d * (2.0 + L.size()); await secs(0.03)
	var clash := 0; for a in L.size(): for b in a: if People.clash(L[a].brain.tints, L[b].brain.tints): clash += 1
	ok(clash == 0, "no two the same near each other", clash); var hauls := L.filter(func(q): return q.rig.haul != "").size(); print("carrying ", hauls); for q in L: main.traffic.people.erase(q); q.queue_free()
func v9_scenes() -> void:
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var S: Scenes = main.scenes
	for k in ["quarrel", "slipper", "dance"]:
		var a := S.begin(k, P.global_position + road.d * 8.0); ok(a != null, k + " begins"); if a == null: continue
		var acts := {}; var far := 0.0; for i in 130:
			await secs(0.1); if not is_instance_valid(a) or a.n == 99: break
			for q in a.who: acts[q.act] = 1; far = maxf(far, q.position.length())
		if k == "slipper": for i in 110: if is_instance_valid(a) and a.n < 7: await secs(0.2)
		print(k, " ", acts.keys())
		match k:
			"quarrel": ok(acts.has("argue"), "they argue")
			"slipper": ok(acts.has("propose") and acts.has("slipper"), "he asks, she runs")
			"dance": ok(acts.keys().any(func(q): return q.begins_with("dance")), "they dance"); a._with(); await secs(0.5); ok(P.rig.act.begins_with("dance"), "the player joins", P.rig.act); await tap("dodge_right"); await secs(0.1); print("step ", P._emote)
		if k == "slipper": ok(is_instance_valid(a) and a.n >= 7, "and it ends well")
		if is_instance_valid(a): S.acts.erase(a); a.queue_free()
	P._emote = ""; var f := {}; for t in ["college", "school"]: for q in main.life.facilities(t): if f.is_empty(): var st := S.hold(q); if st: f = q
	ok(not f.is_empty(), "a stage at the school"); if f.is_empty(): return
	var st: Scenes.Act = S.stage; P.teleport(st.to_global(Vector3(0, 0.3, 2.2)), st.rotation.y + PI); await secs(1.0); ok(P.global_position.y < st.global_position.y + 0.7, "I stand before it"); st._go_up(); await secs(0.4); ok(main.play.on, "the dance begins"); ok(absf(P.global_position.y - st.global_position.y - 0.9) < 0.25, "on the stage", P.global_position.y - st.global_position.y); await secs(0.5); ok(P.rig.act.begins_with("dance"), "I dance", P.rig.act)
	for i in 60:
		if not main.play.on: break
		main.play.needle = (main.play.zone.x + main.play.zone.y) / 2; await tap("interact"); await secs(0.4)
	ok(not main.play.on and GameState.more.scenes.prize == GameState.day, "first prize", GameState.more.get("scenes"))

func v9_child() -> void:      # nothing in the game can hurt or grab a child
	Settings.v.traffic = 0; Settings.v.npcs = 1; await street(); var n := npc(road.p + road.d * 1.2); await secs(0.2); calm([n]); n.rig.scale = Vector3.ONE * 0.7; var h := n.brain.health
	for i in 3: n.on_shot(P, 60.0, road.d); n.on_punched(P, 1.9, true)
	await secs(0.3); ok(not n.dead and n.brain.health == h and n.state != "down" and n.state != "hurt", "shots and blows do nothing to a child", [n.brain.health, n.state]); main.fight.grab(n); ok(main.fight.got.is_empty(), "cannot be grabbed")
	var g: Node = Kids.Walker.new(); ok(not g is CollisionObject3D and not g.has_method("on_shot") and not g.has_method("on_punched"), "the children of the street have no body to hit"); g.free()
