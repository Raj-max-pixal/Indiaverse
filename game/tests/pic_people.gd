extends "res://tests/pic12.gd"
## Pictures of the people: shot and helped, fights, the street, scenes, the shop and the salon. --script=pic_people --part=fight --out=folder
var road := []
func go() -> void: get_viewport().disable_3d = true; await super.go()
func snap(n: String) -> void:
	get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/pp_%s.png" % [arg("out", "user://"), n]); get_viewport().disable_3d = true; print("view ", n)
func to_(p: Vector3, yaw := 0.0) -> void: main.player.teleport(Vector3(p.x, World.ground(p + Vector3.UP * 0.2) + 0.1, p.z), yaw)
func start(hour := 10.0) -> void:
	get_viewport().disable_3d = true; GameState.hour = hour; Settings.v.npcs = 1; Settings.v.traffic = 0; road = World.P.along(World.P.nearest(main.player.global_position, 5, 2)[0], 12.0); to_(road[0], atan2(road[1].x, road[1].z)); await w(2.0)
func one(p: Vector3, id := 0, job := "worker") -> Npc:
	var b := Brain.make(id if id else randi() % 99999, World.P.head.state, job); b.pos = p; b.brave = 0.9; b.temper = 0.8; var n := Npc.make(b); n.mgr = main.traffic; main.traffic.add_child(n); main.traffic.people.append(n); n.global_position = Vector3(p.x, World.ground(p + Vector3.UP * 0.3) + 0.03, p.z); n.state = "stand"; n._t = 999.0; return n
func look(from: Vector3, to: Vector3, fov := 45.0) -> void: var c := Camera3D.new(); add_child(c); c.fov = fov; c.global_position = from; c.look_at(to); c.current = true
func fight() -> void:
	await start(); var P: Player = main.player; var f: Vector3 = road[1]; var n := one(P.global_position + f * 1.1, 12); await w(0.4); P.cam.yaw = P.heading + PI + 0.9; P.cam.pitch = -0.12; for i in 3: one(P.global_position + f * (3.0 + i) + f.cross(Vector3.UP) * (3.0 if i % 2 else -2.6))
	n._start("fight", P, P.global_position); P._stance = 2.0; await w(1.2); await snap("fight0"); n.fi["cd"] = 5.0; n.global_position = P.global_position + f * 1.05; P._heavy = true; P._punch_hit = false; P.rig.punch("R", "heavy"); await w(0.18); await snap("fight1"); await w(0.35); await snap("fight2"); await w(2.5); GameState.health = 40; main.fight.foe = n; n.brain.health = 60; if n.state != "fight": n._start("fight", P, P.global_position)
	P.damage_quick(20, n.global_position); await w(0.15); await snap("fight3"); n.global_position = P.global_position + f * 0.9; n.state = "fight"; n.fi["stun"] = 2.0; main.fight.grab(n); await w(0.5); await snap("fight4"); if main.fight.got.size() > 0: main.fight.throw_(); await w(0.55); await snap("fight5")
func hurt() -> void:
	await start(); var P: Player = main.player; var f: Vector3 = road[1]; main.hud.visible = false; var n := one(P.global_position + f * 5.0, 12); for i in 3: one(P.global_position + f * (8.0 + i) + f.cross(Vector3.UP) * (2.6 if i % 2 else -2.6))
	await w(0.4); n.on_shot(P, 36.0, f); await w(5.0); look(n.global_position + Vector3(1.8, 1.4, 2.0), n.global_position + Vector3.UP * 0.8); await w(0.2); await snap("hurt0")
	for i in 60: await w(0.2); if n.rig.sit > 0.9 and n.state == "hurt": break
	look(n.global_position + Vector3(1.8, 1.4, 2.0), n.global_position + Vector3.UP * 0.5); await w(1.0); await snap("hurt1")
	for i in 400: await w(0.2); if main.aid._carry.size() > 0: break
	if main.aid._carry.size() > 0: await w(2.6); var b: Vector3 = main.aid._carry.bed.global_position; look(b + Vector3(2.6, 1.9, 2.6), b + Vector3.UP * 0.3); await w(0.1); await snap("hurt2")
func folk() -> void:
	await start(); var P: Player = main.player; main.hud.visible = false; var f: Vector3 = road[1]; var s := f.cross(Vector3.UP); var want := ["foreign", "burqa", "kufi", "office", "sikh", "modern", "rich", "load", "scarf", "christian", "load", "foreign", "load", "load"]; var i := 1; var k := 0; to_(road[0] - f * 3.0)
	while k < want.size() and i < 9000:
		i += 1; var b := Brain.make(i * 131, World.P.head.state); if not want[k] in b.folk or want[k] == "load" and (Folk.load_for(b) == "" or Folk.load_for(b) == "bags"): continue
		var n := one(road[0] + f * (1.0 + (k / 5) * 2.2) + s * ((k % 5) - 2) * 1.15, i * 131, ""); n.rotation.y = atan2(-f.x, -f.z); n._heading = n.rotation.y; k += 1
	await w(0.6); look(road[0] - f * 4.2 + Vector3.UP * 1.9, road[0] + f * 2.0 + Vector3.UP * 1.05, 46.0); await w(0.3); await snap("folk0")
func scenes() -> void:
	await start(17.2); var S: Scenes = main.scenes; main.hud.visible = false; var at: Vector3 = main.player.global_position + road[1] * 9.0
	for q in [["quarrel", 5.0], ["slipper", 6.5], ["slipper", 12.0], ["dance", 9.0]]:
		var a := S.begin(q[0], at); if a == null: print("view none ", q[0]); continue
		to_(a.global_position + Vector3(4.0, 0, 9.0)); await w(q[1]); look(a.global_position + Vector3(2.2, 1.9, 5.0), a.global_position + Vector3.UP * 0.9, 50.0); await w(0.2); await snap("scene_%s%d" % [q[0], int(q[1])]); S.acts.erase(a); a.queue_free()
	var st: Scenes.Act = null
	for t in ["college", "school"]: for q in main.life.facilities(t): if st == null: st = S.hold(q)
	if st == null: print("view no stage"); return
	GameState.hour = 18.6; to_(st.to_global(Vector3(0, 0.2, 2.4)), st.rotation.y); await w(2.5); st._go_up(); await w(2.0); look(st.to_global(Vector3(2.5, 2.6, 9.5)), st.to_global(Vector3(0, 1.7, -1.0)), 52.0); await w(0.4); await snap("stage")
func counter() -> void:
	await start(); GameState.coins = 9000; main.store.open(["clothes"], "Clothes shop"); main.store._kind = "Gen Z"; main.store.fill(); await w(0.6); await snap("shop"); main.store.close(); main.store.open(["salon"], "Salon"); Salon.put({"nosew": 0.6, "jaw": 0.8, "tone": 5}, main.player); GameState.more["beard"] = "short"; Goods.dress(main.player); main.store.fill(); await w(0.8); await snap("salon")
func ride() -> void:
	await start(); main.hud.visible = false; var P: Player = main.player
	for k in ["bike", "scooter", "cycle"]:
		if not Vehicle.SPECS.has(k): continue
		var v := Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(road[1].x, road[1].z)), road[0] + Vector3.UP * 0.2), Color(0.5, 0.05, 0.06)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); await w(1.0); var o := v.global_position + Vector3.UP * 0.8; var ya: float = v.rotation.y + 1.2; look(o + Vector3(sin(ya) * 4.0, 0.5, cos(ya) * 4.0), o, 38.0); await w(0.3); await snap("ride_" + k); P.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); await w(0.3)
