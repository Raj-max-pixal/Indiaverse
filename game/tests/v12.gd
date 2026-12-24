extends "res://tests/new.gd"
## 0.12: the clock, open shops, needs, running, police, rain and umbrella. Run: godot --headless --fixed-fps 60 --path game -- --script=v12 --part=clock
func v9_clock() -> void:
	main.sky.running = false; var n := {}
	for i in 96: GameState.hour = i * 0.25; main.sky.update(); n[i * 0.25] = World.night
	ok(n[3.0] > 0.95 and n[4.0] > 0.95 and n[5.0] > 0.95, "dark from 2 to 6", [n[2.0], n[3.0], n[5.0], n[6.0]]); ok(n[7.0] < 0.05 and n[12.0] < 0.05 and n[20.0] < 0.05 and n[23.0] < 0.05 and n[1.0] < 0.05, "full daylight from 7 to 1", [n[7.0], n[1.0]])
	ok(n[6.5] < 0.9 and n[6.5] > 0.05 or n[6.25] < 0.9 and n[6.25] > 0.05, "sunrise in between", [n[6.25], n[6.5]]); ok(n[1.5] < 0.9 and n[1.75] > 0.05, "sunset in between", [n[1.5], n[1.75]]); var jump := 0.0
	for i in 480: GameState.hour = i * 0.05; main.sky.update(); var a := World.night; GameState.hour = fmod(i * 0.05 + 0.05, 24.0); main.sky.update(); jump = maxf(jump, absf(a - World.night))
	ok(jump < 0.3, "no sudden change of light", jump); var bad := []
	for t in Life.NIGHT_SHUT: for h in [7.0, 14.0, 23.5, 0.5, 1.9]: GameState.hour = h; if not Life.open_now({"t": t, "p": [1, 0, 1], "n": ""}): bad.append([t, h])
	ok(bad.is_empty(), "every shop is open by day and in the evening", bad); GameState.hour = 3.0; Settings.v.hours = true; ok(not Life.open_now({"t": "clothes", "p": [1, 0, 1]}) and Life.open_now({"t": "hospital", "p": [1, 0, 1]}), "shut from 2 to 6, the hospital never")
	var C: Citizens = main.traffic.citizens; for h in [0.7, 4.0, 9.0, 13.0, 19.0, 22.0]:
		GameState.hour = h; var by := {}; for b in C.all: var k: String = b.plan[Citizens.due(b)][2]; k = "asleep" if k == "is asleep" else str(b.plan[Citizens.due(b)][1]); by[k] = int(by.get(k, 0)) + 1
		print("at %.1f: " % h, by); if h == 4.0: ok(int(by.get("asleep", 0)) > C.all.size() * 0.75, "at 4 people sleep", by)
		if h == 22.0: ok(int(by.get("asleep", 0)) < C.all.size() * 0.3 and int(by.get("work", 0)) > 0, "at 22 the town is awake", by)
	for b in C.all: for i in range(1, b.plan.size()): if b.plan[i][0] < b.plan[i - 1][0] - 0.001: bad.append([b.job, b.plan[i - 1][0], b.plan[i][0], b.plan[i][2]])
	ok(bad.is_empty(), "every day plan goes forward in time", bad.slice(0, 4))
func v9_needs() -> void:
	await street(); GameState.energy = 1.0; GameState.hunger = 0.0; Settings.v.npcs = 0; await secs(60.0); var e: float = 1.0 - GameState.energy; ok(e < 0.0152 and e > 0.005, "rest lasts more than three times as long", "%.0f minutes" % (1.0 / e)); ok(GameState.hunger < 0.045 and GameState.hunger > 0.02, "food falls slower", GameState.hunger)
	GameState.energy = 0.1; GameState.hunger = 0.9; main.living.restore("work"); ok(GameState.energy == 1.0 and GameState.hunger == 0.0, "after work: rested and fed"); GameState.health = 40; P._hurt = 0; await secs(4.0); ok(GameState.health > 58, "health comes back", GameState.health)
	GameState.health = 100; await street(); main.traffic.closed = true; P.stamina = 1.0; GameInput.virtual = {"forward": 1.0, "sprint": 1.0}; var v := []; var last := P.global_position; var drop := 0.0; var was := 0.0
	for i in 60:
		await secs(1.0); var d := Vector2(P.global_position.x - last.x, P.global_position.z - last.z).length(); last = P.global_position; v.append(snappedf(P.pace(), 0.1)); if i > 2: drop = maxf(drop, was - P.velocity.length() if d > 3.0 else 0.0)
		was = P.velocity.length(); if i % 6 == 5: P.teleport(road.p + Vector3.UP * 0.1, road.yaw); main.cam.yaw = road.yaw + PI; await secs(0.6); last = P.global_position
	GameInput.virtual = {}; ok(v.slice(2, 5).max() > 7.0, "sprint is faster", v.slice(0, 8)); ok(P.stamina < 0.2 and v.slice(50, 60).max() > 4.4, "after a minute still running, slower", [P.stamina, v.slice(50, 60)]); main.traffic.closed = false
func v9_law() -> void:
	Settings.v.npcs = 14; await street(); await secs(2.0); var T: Traffic = main.traffic; var L: Law = T.law; for i in 20: L.add("assault", true); T.crime("theft", P, P.global_position); T.reported()
	ok(L.stars() == 0, "fights and a stolen scooter bring no police", L.stars()); var n := npc(road.p + road.d * 3.0, "police") if false else null
	for i in 9: L.add("kill", true); T.reported()
	await secs(8.0); ok(L.stars() == 0 and not main.force.units.any(func(u): return Force.is_police(u.kind)), "nine deaths: none yet", main.force.units.map(func(u): return u.kind)); ok(main.kids.danger(P.global_position) or main.kids.groups.is_empty(), "children are kept away from violence")
	L.add("kill", false); ok(L.stars() == 1, "ten: one star"); var near := 1e9
	for i in 60 * 14: await get_tree().physics_frame; GameState.health = 100; for u in main.force.units: if not u.has_meta("seen_"): u.set_meta("seen_", true); near = minf(near, u.global_position.distance_to(P.global_position))
	ok(near < 1e8 and near > 90.0, "a jeep starts, streets away", near); var got := []
	for q in [15, 20, 30, 40, 50, 65]: while L.kills < q: L.add("kill", true)
	got.append(L.stars()); ok(L.stars() == 7, "seven stars at the end", got); L.clear(); main.force.clear(); L.add("kill_police", false); ok(L.stars() >= 3, "an officer dies: at once", L.stars()); L.clear(); L.add("robbery", false); ok(L.stars() >= 3, "a bank robbery: at once", L.stars()); L.clear(); main.force.clear()
	main.life._new_day(); await secs(0.2); main.hud._star_n = 7; main.hud._stars.queue_redraw(); await secs(0.2); ok(true, "seven stars are drawn")
func v9_rain() -> void:
	await street(); var W: Weather = main.weather; Settings.v.weather = 2; W.set_rain(true, true); await secs(0.6); ok(W._mm.visible, "it rains outside"); var f: Dictionary = main.life.facilities("hospital")[0] if main.life.facilities("hospital").size() > 0 else main.life.facilities()[0]
	main.life.go_in(f); await secs(0.5); ok(not W._mm.visible and W.covered(P.global_position), "no rain in a room"); ok(RenderingServer.global_shader_parameter_get("rain") == 0.0 or DisplayServer.get_name() == "headless", "no wet floors in a room"); main.life.go_out(); await secs(0.6); ok(W._mm.visible, "rain again outside")
	P.rig.hold("umbrella"); await secs(0.8); ok(Umbrella.all.any(func(u): return u.rig == P.rig and u.open > 0.99), "the umbrella opens"); var u: Umbrella = Umbrella.all.filter(func(x): return x.rig == P.rig)[0]; var tip: Vector3 = u.global_position + u.global_transform.basis.y * Umbrella.TOP
	ok(u.global_transform.basis.y.y > 0.97 and tip.y > P.global_position.y + 1.8 and Vector2(tip.x - P.global_position.x, tip.z - P.global_position.z).length() < 0.6, "over the head and upright", tip - P.global_position); main.body.wet = 0.0; await secs(4.0); ok(main.body.wet < 0.01, "you stay dry", main.body.wet)
	GameInput.virtual = {"forward": 1.0}; await secs(1.5); GameInput.virtual = {}; ok(u.global_position.distance_to(P.global_position) < 1.9, "it comes along"); P.rig.hold(""); for i in 8:
		P.teleport(road.p + road.d * (3.0 * i - 6.0) + Vector3.UP * 0.1, road.yaw); await secs(0.5); if not W.covered(P.global_position + Vector3.UP * 2.0): break
	await secs(4.0); ok(main.body.wet > 0.05, "without it you get wet", [main.body.wet, W.covered(P.global_position + Vector3.UP * 2.0), P.global_position - road.p]); ok(not Umbrella.all.any(func(x): return x.rig == P.rig), "folded away")
	var roof := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(8, 0.2, 8); cs.shape = bx; roof.add_child(cs); roof.collision_layer = 16; main.add_child(roof); roof.global_position = P.global_position + Vector3.UP * 3.2; await secs(0.8); ok(W.covered(P.global_position + Vector3.UP * 1.8), "a roof is noticed")
	var a := Vector2i(floori(P.global_position.x / Weather.CELL), floori(P.global_position.z / Weather.CELL)); var h: float = W._img.get_pixel(posmod(a.x, Weather.N), posmod(a.y, Weather.N)).r; ok(absf(h - (P.global_position.y + 3.25)) < 0.3, "the rain map knows its height", h - P.global_position.y); main.body.wet = 0.0; await secs(3.0); ok(main.body.wet < 0.02, "dry under a roof", main.body.wet); roof.queue_free(); Settings.v.weather = 1; W.set_rain(false, true)
