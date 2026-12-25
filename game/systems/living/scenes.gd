class_name Scenes extends Node3D
## Things that happen in a street now and then: two neighbours quarrel, a man asks a woman and her mother takes off her slipper, boys and girls dance,
## and at the school or college there is a function with a stage where you can go up and dance. Always grown-up young people, never children.
const YOUNG_M := ["man_tee", "man_shirt", "man_tee", "man_kurta"]
const YOUNG_W := ["woman_tee", "woman_kurta", "woman_salwar", "woman_tee"]
const QUARREL := [
	[["You parked in front of my gate again!", "It is a scooter, not a ship. Walk around it!", "My grandmother is ninety. She cannot fly!", "Then tell her to ring my bell, I will carry her!", "...You would carry her?", "Of course. She makes the best pickle."], "The gate"],
	[["Your tap was running all night! My tank is empty!", "My tap? Listen to your own pipe, it sings!", "It sings because it is dry!", "Then let us call the plumber. Half and half.", "Half and half. And you make the tea.", "Fine. But you bring the sugar."], "The water"],
	[["That was my mango! It grew on my tree!", "It fell on my side of the wall!", "The tree does not know about walls!", "Then the tree must decide.", "...Shall we cut it in two?", "Now you talk like a neighbour."], "The mango"]]
const PLEASE := ["Every morning I miss my bus only to see you pass. Will you marry me?", "I learned to make dosa for you. Round ones! Marry me?", "My heart is like this auto. It stops only at your door!"]
const MOTHER := ["DEI! Who are you? What are you doing with my daughter?", "Stand there! I only want to talk! With my SLIPPER!", "I saw everything from the balcony!", "In front of the whole street! No job, no shame!"]
const RUNNER := ["Aunty! Aunty, listen!", "I have good intentions, aunty!", "Not the left one, it has a heel!", "Sorry aunty! Aiyo!"]
var main: Node
var acts: Array[Act] = []
var stage: Act = null
var stats := {"quarrel": 0, "slipper": 0, "dance": 0, "stage": 0, "walk": 0}
var walks: Array = []                 # couples on their way: [who leads, who walks beside]
var _t := 25.0
var _w := 8.0
func arrive() -> void: clear(); _t = 25.0
func clear() -> void:
	for a in acts: if is_instance_valid(a): a.queue_free()
	for w in walks: _part(w)
	acts.clear(); walks.clear(); stage = null
func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	for i in range(acts.size() - 1, -1, -1): if acts[i].over or acts[i].global_position.distance_to(main.player.global_position) > 130.0 and acts[i] != stage: acts[i].queue_free(); acts.remove_at(i)
	if main.life.room or main.player.air: return
	_t -= dt; if _t <= 0: _t = randf_range(70, 150); _something()
	_w -= dt; if _w <= 0: _w = 3.0; _function(); if walks.size() < 2 and randf() < 0.4: _couple()
func _physics_process(dt: float) -> void:
	for i in range(walks.size() - 1, -1, -1): if not _beside(walks[i], dt): _part(walks[i]); walks.remove_at(i)
func _something() -> void:
	var h := GameState.hour; if h < 7.0 or h > 22.0 or main.traffic.law.trouble > 5.0 or main.fight.active() or acts.any(func(a): return a != stage): return
	if main.player.vehicle and absf(main.player.vehicle.speed) > 5.0 or int(Settings.v.npcs) < 1: return
	var k := randf(); begin("quarrel" if k < 0.38 else ("slipper" if k < 0.62 else "dance"))
## Starts one of them near the player. Returns null when there is no room.
func begin(k: String, at := Vector3.INF) -> Act:
	var P: Vector3 = main.player.global_position; var c := Vector3.INF
	if at != Vector3.INF: c = Pairs.room_at(at)
	else:
		for i in 14:
			var a := randf() * TAU; var q := P + Vector3(cos(a), 0, sin(a)) * randf_range(14, 30); if not World.P.on_road(q, 7.0): continue
			c = Pairs.room_at(q); if c != Vector3.INF: break
	if c == Vector3.INF: return null
	var s := Act.new(); s.S = self; s.kind = k; s.position = c; add_child(s); acts.append(s); s.cast(); stats[k] += 1; return s

# --- the function at the school or college: some evenings, some mornings ---------------------------------
static func today() -> bool: return posmod(hash([GameState.day, World.P.id if World.P else "", "function"]), 5) < 2
func _function() -> void:
	var h := GameState.hour; var open := today() and h > 16.5 and h < 21.5
	if stage:
		if not is_instance_valid(stage): stage = null
		elif not open and not stage.kept and stage.global_position.distance_to(main.player.global_position) > 40.0: acts.erase(stage); stage.queue_free(); stage = null
		return
	if not open: return
	for t in ["college", "school"]: for f in main.life.facilities(t): if Life.front(f).distance_to(main.player.global_position) < 110.0 and hold(f): return
func hold(f: Dictionary) -> Act:      # builds the stage near the gate
	var yaw: float = f.yaw; var o := Life.front(f, 10.0); var best := Vector3.INF
	for i in 60:
		var a := i * 2.4; var q := o + Vector3(cos(a), 0, sin(a)) * i * 0.75; if _clear(q, yaw): best = q; break
	if best == Vector3.INF: return null
	best.y = World.P.height(best.x, best.z); var s := Act.new(); s.S = self; s.kind = "stage"; s.position = best; s.rotation.y = yaw; s.name_ = Life.title(f); add_child(s); acts.append(s); stage = s; s.cast(); stats.stage += 1; return s
func _clear(c: Vector3, yaw: float) -> bool:
	var h0 := World.P.height(c.x, c.z); for x in [-4.5, -1.5, 1.5, 4.5]:
		for z in [-3.5, -0.5, 2.5, 5.5, 8.5]:
			var q := c + Vector3(x, 0, z).rotated(Vector3.UP, yaw); if World.P.on_road(q, 0.5) or Nav.at(World.P, q) >= 0 or absf(World.P.height(q.x, q.z) - h0) > 0.55 or World.P.sea and World.P.height(q.x, q.z) < 0.6: return false
	return true

# --- two who walk together through the street -------------------------------------------------------------
func _couple() -> void:
	var P: Vector3 = main.player.global_position; var L: Array = main.traffic.people.filter(func(n): return n.named == "" and not n.dead and n.state in ["act", "go", "commute"] and n.haul_() == "" and Fight.adult(n) and not "elder" in n.brain.look and n.global_position.distance_to(P) > 28.0 and not n.brain.job in ["police", "traffic police", "street vendor", "security guard"] and not n.has_meta("pair"))
	for a in L:
		if a.brain.look.begins_with("woman") or not a.rig.speed > 0.6: continue
		for b in L:
			if not b.brain.look.begins_with("woman") or b.global_position.distance_to(P) < 28.0 or ("foreign" in a.brain.folk) != ("foreign" in b.brain.folk): continue
			if ("muslim" in a.brain.folk) != ("muslim" in b.brain.folk): continue
			b._leave(); b.state = "puppet"; b.rig.act = ""; b.rig.hold(""); b.global_position = a.global_position; a.set_meta("pair", true); b.set_meta("pair", true); walks.append([a, b, 0.0, 60.0]); stats.walk += 1; return
func _beside(w: Array, dt: float) -> bool:
	if not is_instance_valid(w[0]) or not is_instance_valid(w[1]): return false
	var a: Npc = w[0]; var b: Npc = w[1]; w[3] -= dt; if a.dead or b.dead or b.state != "puppet" or not a.state in ["act", "go", "commute"] or w[3] <= 0 or a.rig.rag: return false
	var f := Vector3(sin(a._heading), 0, cos(a._heading)); var side := f.cross(Vector3.UP); var to := a.global_position + side * 0.62; if Nav.at(World.P, to) >= 0: to = a.global_position - f * 0.8
	var was := b.global_position; var q := was.lerp(to, 1.0 - exp(-5.0 * dt)); q.y = move_toward(was.y, World.ground(q) + 0.03, dt * 3.0); b.global_position = q; b._heading = lerp_angle(b._heading, a._heading, 1.0 - exp(-6.0 * dt)); b.rotation.y = b._heading; var v := Vector2(q.x - was.x, q.z - was.z).length() / maxf(dt, 0.001); b.rig.speed = lerpf(b.rig.speed, minf(v, 2.0), 0.15)
	w[2] -= dt; if w[2] <= 0: w[2] = randf_range(6, 12); if a.global_position.distance_to(main.player.global_position) < 14.0: (a if randf() < 0.5 else b).bark(["Hold my hand, the road is bad.", "Your mother called me first!", "Ice cream or tea?", "Slowly, my sandals.", "Look, that one is our bench."][randi() % 5])
	if b.global_position.distance_squared_to(main.player.global_position) < 4900: b.rig.animate(dt)
	return true
func _part(w: Array) -> void:
	for i in 2: if is_instance_valid(w[i]): w[i].remove_meta("pair"); if i == 1 and w[i].state == "puppet": w[i].state = "act"; w[i]._resume()

## One scene with its people.
class Act extends Node3D:
	var S: Scenes; var kind := ""; var who: Array[Interior.Person] = []; var crowd: Array[Interior.Person] = []; var over := false; var kept := false; var t := 0.0; var n := 0; var step := 0; var name_ := ""; var dance := "dance_kuthu"
	var _bub := {}; var _spot: Fair.Spot; var _song: AudioStreamPlayer3D; var _i := 0; var _run := 0.0; var _calm := false; var _r := RandomNumberGenerator.new(); var _taken: Array = []; var _join := false
	func man(look: String, p: Vector3, yaw := 0.0) -> Interior.Person:
		var q := Interior.Person.new(); var tint := People.wear(look, _r.randi() % 999983, -1, {}, _taken); _taken.append(tint); q.rig = CharacterRig.make(look, tint); q.add_child(q.rig); add_child(q); q.yaw = yaw; q.rotation.y = yaw; q.set_process(false); put(q, p); return q
	func put(q: Interior.Person, p: Vector3) -> void: q.position = p; low(q)
	func low(q: Interior.Person) -> void: if not (kind == "stage" and q in who): q.position.y = World.ground(q.global_position + Vector3.UP * 0.3) - global_position.y
	func say(q: Interior.Person, w: String, keep := 3.2) -> void:
		if not _bub.has(q): _bub[q] = Bubble.on(q, 1.95)
		_bub[q].put(w, keep); var d: float = q.global_position.distance_to(S.main.player.global_position); if d < 16.0: Voice.say(w, 230 + who.find(q), q.rig.tints.who.k.begins_with("woman"), clampf(1.0 - d / 16.0, 0.0, 0.7))
	func spot(label: String, p: Vector3, f: Callable) -> void:
		if _spot: _spot.queue_free()
		_spot = Fair.Spot.new(); _spot.label = label; _spot.position = p; _spot.f = f; add_child(_spot)
	func ring(k: int, r: float, looks: Array) -> void:
		for i in k:
			var g := TAU * (i + 0.5) / k + _r.randf_range(-0.2, 0.2); var w := Vector3(cos(g), 0, sin(g)) * r; if World.P.on_road(global_position + w, 0.0) or Nav.at(World.P, global_position + w) >= 0: continue
			var q := man(looks[_r.randi() % looks.size()], w * 1.8, atan2(-w.x, -w.z)); q.go = w; q.pace = 1.2; crowd.append(q)
	func cast() -> void:
		_r.randomize()
		match kind:
			"quarrel": var W := _r.randf() < 0.4; who = [man(["man_lungi", "man_shirt", "man_veshti"][_r.randi() % 3] if not W else "woman_sari", Vector3(-0.55, 0, 0), PI / 2), man(["man_shirt", "man_lungi"][_r.randi() % 2] if not W else "woman_elder", Vector3(0.55, 0, 0), -PI / 2)]; ring(5, 3.0, ["man_shirt", "woman_sari", "man_tee", "woman_kurta", "man_veshti"]); step = _r.randi() % Scenes.QUARREL.size(); spot("Calm them down", Vector3(0, 0, 0.9), _peace)
			"slipper": who = [man("man_shirt", Vector3(-0.65, 0, 0), PI / 2), man("woman_kurta", Vector3(0.65, 0, 0), -PI / 2), man("woman_sari", Vector3(9.0, 0, 1.0), -PI / 2)]; who[2].rig.hold(""); ring(4, 4.2, ["man_shirt", "woman_sari", "man_tee", "woman_tee"])
			"dance":
				for i in 6: who.append(man((Scenes.YOUNG_M if i % 2 else Scenes.YOUNG_W)[_r.randi() % 4], Vector3((i % 3 - 1) * 1.25 + (0.3 if i > 2 else 0.0), 0, 0.7 if i < 3 else -0.7), 0.0))
				ring(5, 3.8, ["man_shirt", "woman_sari", "woman_elder", "man_veshti", "woman_kurta"]); song("song_beat"); spot("Dance with them", Vector3(0, 0, 2.0), _with)
			"stage":
				build(); for i in 5: who.append(man((Scenes.YOUNG_M if i % 2 else Scenes.YOUNG_W)[_r.randi() % 4], Vector3((i - 2) * 1.35, 0.9, -1.9 if i % 2 else -1.1), 0.0))
	func song(n_: String) -> void: _song = AudioStreamPlayer3D.new(); _song.stream = Sfx.stream(n_); _song.unit_size = 7.0; _song.max_distance = 70.0; _song.volume_db = -6; _song.position.y = 1.5; add_child(_song); _song.finished.connect(_song.play); _song.play()
	func _peace() -> void: _calm = true; _spot.queue_free(); _spot = null; S.main.player._emote = "greet"; get_tree().create_timer(1.8, false).timeout.connect(func(): if S.main.player._emote == "greet": S.main.player._emote = ""); say(who[0], "...You are right. The whole street is looking."); who[0].act = ""; who[1].act = ""; n = 90; t = 0.0; GameState.count("peace"); GameState.toast.emit("Peace in the street", "People remember who calms a quarrel.")
	func _with() -> void: _join = true; S.main.player._emote = dance; S.main.player.rig._t = who[0].rig._t; GameState.count("dance"); GameState.energy = minf(1.0, GameState.energy + 0.02)
	func gone(from: Vector3, v := 3.4) -> void:      # everybody leaves
		n = 99; t = 0.0; if _song: _song.stop()
		if _spot: _spot.queue_free(); _spot = null
		for q in who + crowd: q.act = ""; q.pace = v if v > 2 else _r.randf_range(1.0, 1.4); var w: Vector3 = q.position - from; w.y = 0; q.go = q.position + (w.normalized() if w.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, _r.randf_range(-0.6, 0.6)) * 16.0
	func _process(dt: float) -> void:
		var P: Player = S.main.player; var d := global_position.distance_to(P.global_position); var near: bool = d < (62.0 if kind != "stage" else 70.0) and S.main.life.room == null; for q in who + crowd: q.visible = near
		if not near: return
		t += dt; for q in who + crowd: _move(q, dt, d)
		if S.main.traffic.law.trouble > 40.0 and n != 99 and kind != "stage" and not kept: gone(to_local(P.global_position)); return
		if n == 99: over = t > 9.0; return
		match kind:
			"quarrel": _quarrel()
			"slipper": _slipper(dt)
			"dance": _dance(P); if t > 75.0: say(who[0], "Finished! My mother is calling."); gone(Vector3.ZERO, 1.2)
			"stage": _stage(dt, P)
	func _move(q: Interior.Person, dt: float, d: float) -> void:
		var r := q.rig; var v := 0.0; if q.go != Vector3.INF:
			var w := q.go - q.position; w.y = 0; if w.length() < 0.12: q.go = Vector3.INF
			else: q.position += w.limit_length(q.pace * dt); q.rotation.y = lerp_angle(q.rotation.y, atan2(w.x, w.z), 1.0 - exp(-8.0 * dt)); v = q.pace; low(q)
		if v == 0.0: q.rotation.y = lerp_angle(q.rotation.y, q.yaw, 1.0 - exp(-6.0 * dt))
		r.speed = lerpf(r.speed, v, 0.25); r.act = q.act; r.sit = q.sit
		if d < 30.0 or (Engine.get_process_frames() + q.get_index()) % 3 == 0: r.animate(dt if d < 30.0 else dt * 3.0)
	func _quarrel() -> void:
		var L: Array = Scenes.QUARREL[step][0]
		if n < 90:
			var i := int(t / 3.6); if i != n - 1 and i < L.size(): n = i + 1; var a := who[i % 2]; var b := who[1 - i % 2]; a.act = "argue"; b.act = "fold" if i % 3 else "argue"; say(a, L[i]); if i == 2: b.rig.play("shove", 0.45); a.rig.play("stagger", 0.6); Sfx.at("swing", global_position, -6, 0.8)
			if i == 1: for q in crowd: q.act = ["look", "film", "fold"][crowd.find(q) % 3]
			if i >= L.size(): who[0].act = "laugh"; who[1].act = "laugh"; n = 90; t = 0.0
		elif t > 4.0: gone(Vector3.ZERO, 1.2)
	func _slipper(dt: float) -> void:
		var a := who[0]; var b := who[1]; var m := who[2]
		if n == 0 and t > 1.2: n = 1; a.act = "propose"; say(a, Scenes.PLEASE[_r.randi() % 3], 3.6)
		elif n == 1 and t > 5.0: n = 2; b.act = "shy"; say(b, "Here? Now? In front of the vegetable cart?")
		elif n == 2 and t > 7.6: n = 3; say(m, Scenes.MOTHER[0]); m.act = "slipper"; m.pace = 3.0; m.go = Vector3(1.6, 0, 0.6); for q in crowd: q.act = "look"
		elif n == 3 and t > 9.4: n = 4; _run = 0.0; a.act = "giveup"; b.act = "laugh"; b.go = Vector3(0, 0, 0); b.pace = 1.0; say(a, Scenes.RUNNER[0])
		elif n == 4:      # round and round the daughter, never quite catching him
			_run += dt * 1.45; for q in [[a, 0.0], [m, -0.95]]: var g: float = _run + q[1]; var w := Vector3(cos(g + PI), 0, sin(g + PI)) * 2.5; q[0].position = Vector3(w.x, q[0].position.y, w.z).lerp(q[0].position, exp(-6.0 * dt)); low(q[0]); q[0].rotation.y = atan2(-sin(g + PI), cos(g + PI)); q[0].yaw = q[0].rotation.y; q[0].rig.speed = 3.4
			b.yaw = atan2(a.position.x, a.position.z); var i := int((t - 9.4) / 2.6); if i != _i: _i = i; say(m if i % 2 else a, (Scenes.MOTHER if i % 2 else Scenes.RUNNER)[1 + i % 3], 2.4)
			if t > 21.0: n = 5; m.act = "hands"; a.act = "greet"; a.yaw = atan2(m.position.x - a.position.x, m.position.z - a.position.z); m.yaw = a.yaw + PI; m.rig.speed = 0; say(m, "Wait... wait. My knees. Do you have a job?", 3.6)
		elif n == 5 and t > 25.0: n = 6; say(a, "Yes, aunty! In the bank! Since Monday!", 3.4)
		elif n == 6 and t > 29.0: n = 7; m.act = "talk"; say(m, "Hm. Bank. Then come on Sunday, with your parents. And eat something, you are thin.", 4.6); b.act = "clap"; for q in crowd: q.act = "clap"
		elif n == 7 and t > 34.0: a.act = ""; gone(Vector3.ZERO, 1.2)
	func _dance(P: Player) -> void:
		var i := int(t / 8.0); if i != _i or n == 0: _i = i; n = 1; var K := Moves.DANCES.keys(); dance = K[(i * 3 + get_instance_id() % 7) % K.size()]; for q in who: q.act = dance; q.rig._t = who[0].rig._t
		if _join and P._emote.begins_with("dance"): P._emote = dance
		else: _join = false
		for q in crowd: if q.act == "" and q.go == Vector3.INF: q.act = ["clap", "film", "clap", "laugh"][crowd.find(q) % 4]
	# --- the stage
	func build() -> void:
		var b := MeshBuilder.new(); var W := 7.6; var D := 4.6; var red := Color(0.52, 0.05, 0.10); b.box("wood", Vector3(0, 0.84, -1.6), Vector3(W, 0.12, D), Color(0.46, 0.30, 0.17), "fblrt"); b.box("cloth", Vector3(0, 0.18, 0.68), Vector3(W, 1.22, 0.04), red, "f")
		for s in [-1, 1]: b.box("cloth", Vector3(s * W / 2, 0.18, -1.6), Vector3(0.04, 1.22, D), red, "lr"); b.box("metal", Vector3(s * (W / 2 - 0.1), 2.6, -3.8), Vector3(0.09, 3.6, 0.09), Color(0.6, 0.6, 0.62)); b.box("metal", Vector3(s * (W / 2 - 0.1), 2.5, 0.55), Vector3(0.08, 3.4, 0.08), Color(0.6, 0.6, 0.62)); b.box("paint", Vector3(s * (W / 2 + 0.55), 0.75, 0.3), Vector3(0.62, 1.5, 0.55), Color(0.05, 0.05, 0.06)); b.box("paint", Vector3(s * (W / 2 + 0.55), 0.75, 0.58), Vector3(0.50, 1.36, 0.02), Color(0.15, 0.15, 0.17), "f")
		b.box("metal", Vector3(0, 4.2, 0.55), Vector3(W - 0.1, 0.09, 0.09), Color(0.6, 0.6, 0.62)); b.box("metal", Vector3(0, 4.35, -3.8), Vector3(W - 0.1, 0.09, 0.09), Color(0.6, 0.6, 0.62)); for i in 12: var x := lerpf(-W / 2 + 0.15, W / 2 - 0.15, i / 11.0); b.box("cloth", Vector3(x, 2.62, -3.72 + 0.05 * (i % 2)), Vector3(W / 11.5, 3.4, 0.03), [Color(0.86, 0.36, 0.08), Color(0.62, 0.06, 0.20)][i % 2], "fb")
		for i in 9: b.box("bulb", Vector3(lerpf(-W / 2 + 0.4, W / 2 - 0.4, i / 8.0), 4.08, 0.6), Vector3(0.16, 0.16, 0.16), [Color(1.0, 0.75, 0.35), Color(0.45, 0.85, 1.0), Color(1.0, 0.45, 0.65)][i % 3])
		for i in 24: b.lathe("cloth", Vector3(lerpf(-W / 2, W / 2, i / 23.0), 0.80 - 0.10 * absf(sin(i * PI / 4.0)), 0.74), [Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.055, 0.06), Vector2(0, 0.10)], 6, [Color(0.98, 0.62, 0.06), Color(0.95, 0.85, 0.20)][i % 2])      # marigolds
		for i in 4: b.box("wood", Vector3(W / 2 - 0.8, -0.25 + 0.225 * i, 1.9 - 0.32 * i), Vector3(1.1, 0.5, 0.34), Color(0.40, 0.26, 0.15), "fblrt")
		for z in 3: for x in 7: if x != 3: var c := Vector3((x - 3) * 0.85, 0.0, 4.2 + z * 1.05); c.y = World.P.height(to_global(c).x, to_global(c).z) - global_position.y; var col := Color(0.12, 0.30, 0.62) if z else Color(0.72, 0.10, 0.12); b.box("gloss", c + Vector3(0, 0.43, 0), Vector3(0.42, 0.03, 0.42), col); b.box("gloss", c + Vector3(0, 0.68, 0.20), Vector3(0.42, 0.40, 0.03), col); for q in [[-0.18, -0.18], [0.18, -0.18], [-0.18, 0.18], [0.18, 0.18]]: b.box("gloss", c + Vector3(q[0], 0.21, q[1]), Vector3(0.035, 0.42, 0.035), col, "fblr")
		var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 160.0; add_child(m); var L := Label3D.new(); L.text = "ANNUAL DAY\n%s" % name_; L.font_size = 90; L.pixel_size = 0.0042; L.outline_size = 14; L.modulate = Color(1.0, 0.92, 0.70); L.outline_modulate = Color(0.25, 0.02, 0.05); L.position = Vector3(0, 3.35, -3.62); L.visibility_range_end = 90.0; add_child(L)
		var B := StaticBody3D.new(); B.collision_layer = 17; add_child(B); for q in [[Vector3(0, 0.30, -1.6), Vector3(W, 1.2, D)], [Vector3(-W / 2 - 0.55, 0.75, 0.3), Vector3(0.62, 1.5, 0.55)], [Vector3(W / 2 + 0.55, 0.75, 0.3), Vector3(0.62, 1.5, 0.55)]]: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; c.shape = x; c.position = q[0]; B.add_child(c)
		var ramp := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(1.1, 0.1, 1.75); ramp.shape = x; ramp.position = Vector3(W / 2 - 0.8, 0.40, 1.42); ramp.rotation.x = 0.56; B.add_child(ramp)
		for i in 2: var l := SpotLight3D.new(); l.position = Vector3(-2.6 + 5.2 * i, 4.0, 1.6); l.light_color = [Color(1.0, 0.80, 0.55), Color(0.75, 0.80, 1.0)][i]; l.light_energy = 3.0; l.spot_range = 9.0; l.spot_angle = 42.0; l.distance_fade_enabled = true; l.distance_fade_begin = 45.0; add_child(l); l.rotate_x(-0.75)
		for z in 3: for x_ in 7: if x_ != 3 and _r.randf() < 0.55: var q := man(["woman_sari", "man_shirt", "woman_kurta", "man_formal", "woman_elder", "man_tee", "woman_salwar"][_r.randi() % 7], Vector3((x_ - 3) * 0.85, 0, 4.12 + z * 1.05), PI); q.sit = 1.0; crowd.append(q); q.rig.position.y = -0.36
		song("song_beat"); spot("Go on stage and dance", Vector3(0, 0, 1.5), _go_up)
	func _stage(_dt: float, P: Player) -> void:
		var i := int(t / 9.0); if i != _i or n == 0: _i = i; n = 1; var K := Moves.DANCES.keys(); dance = K[(i + int(position.x)) % K.size()] if int(position.x) >= 0 else K[posmod(i - int(position.x), K.size())]; for q in who: q.act = dance; q.rig._t = who[0].rig._t
		for q in crowd: q.act = "clap" if fmod(t + q.position.x * 0.2, 11.0) < 4.0 or kept else ""
		if kept and S.main.play.on: S.main.life.busy["act"] = dance; P.rig._t = who[0].rig._t
	func _go_up() -> void:
		if S.main.play.on or kept: return
		var P: Player = S.main.player; kept = true; _spot.hide(); P.teleport(to_global(Vector3(0, 0.95, -0.2)), rotation.y); say(who[2], "Come, come! Middle of the stage!"); S.main.play.begin("dance", [], _score); if not S.main.play.on: kept = false; _spot.show()
	func _score(q: float) -> void:
		kept = false; _spot.show(); var good := q >= 0.6; Sfx.at("cheer", global_position, 0 if good else -10); for w in crowd: w.act = "clap"
		var B: Dictionary = GameState.more.get_or_add("scenes", {"prize": -1}); GameState.count("stage")
		if good and int(B.get("prize", -1)) != GameState.day: B["prize"] = GameState.day; main_pay(300); GameState.toast.emit("The hall is on its feet", "First prize of the evening: ₹300 and a steel cup.")
		else: GameState.toast.emit("They clap for you" if good else "They clap anyway", "%d%% of the steps were right." % int(q * 100))
	func main_pay(k: int) -> void: GameState.coins += k; Sfx.play("coin", -6)
