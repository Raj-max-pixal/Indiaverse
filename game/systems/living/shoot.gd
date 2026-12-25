class_name Shoot extends Node3D
## A film is being made in the town: first you walk past in the background, then you ride the stunt, and one day the hero does not come.
const LEVEL := ["extra", "stunt rider", "hero"]
const PAY := [400, 1800, 6500]
const TITLES := ["Kaatru Veesum Theru", "The Last Tea Glass", "Thirumbi Paar, Nanba", "Monsoon Bus No. 7", "Two Mangoes", "Engine Raja"]
const SCENES := [["She leaves on the train tomorrow, and you have never told her.", "sad", "Go safely. I will water your plants."], ["The landlord says the house will be sold.", "brave", "Then sell me first."], ["Your friend hid your shoes before the wedding.", "funny", "I will marry barefoot. You will pay for the photos."], ["Your mother calls you into the kitchen, for the first time in ten years.", "sad", "Amma, you made it with too much salt. I missed that."], ["Ten men stand in the lane. You have a coconut.", "brave", "One coconut. Who wants to share?"], ["The producer falls into the well during your speech.", "funny", "As he always said: deep thoughts!"]]
const MOODS := [["Quiet, with wet eyes", "sad"], ["Straight, without fear", "brave"], ["Dry, as if nothing happened", "funny"]]
var main: Node
var site: Fair.Site
var take := {}                    # what is being filmed: {k, t, from, to, ...}
var _mark: MeshInstance3D
static func book() -> Dictionary: return GameState.more.get_or_add("films", {"done": 0, "day": -1, "fame": 0.0, "list": []})
static func level() -> int: var n := int(book().done); return 0 if n < 2 else (1 if n < 5 else 2)
static func title() -> String: return TITLES[absi(hash([World.P.id, int(GameState.day / 4)])) % TITLES.size()]
static func make_set(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); var black := Color(0.07, 0.07, 0.08)
	# rails with a camera on a small wagon
	for x in [-0.35, 0.35]: b.box("metal", Vector3(x, y + 0.05, 1.6), Vector3(0.05, 0.05, 4.4), Color(0.6, 0.6, 0.62), "fblrt")
	for i in 8: b.box("wood", Vector3(0, y + 0.02, -0.4 + i * 0.58), Vector3(1.0, 0.04, 0.10), Color(0.40, 0.28, 0.17), "fblrt")
	b.box("paint", Vector3(0, y + 0.16, 1.6), Vector3(0.9, 0.08, 1.1), black, "fblrtd"); for a in 3: var d := Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.30; b.box("metal", Vector3(d.x * 0.6, y + 0.72, 1.6 + d.z * 0.6), Vector3(0.045, 1.05, 0.045), Color(0.2, 0.2, 0.22), "fblr")
	b.box("paint", Vector3(0, y + 1.38, 1.55), Vector3(0.24, 0.30, 0.55), black, "fblrtd"); b.xf = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, y + 1.38, 1.27)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.07, 0), Vector2(0.10, 0.18), Vector2(0.075, 0.19), Vector2(0, 0.14)], 14, Color(0.10, 0.12, 0.20)); b.xf = Transform3D()
	for sx in [-1.0, 1.0]:      # lamps and white cloth frames
		b.box("metal", Vector3(sx * 3.2, y + 1.2, 0.4), Vector3(0.05, 2.4, 0.05), Color(0.25, 0.25, 0.27), "fblr"); b.box("paint", Vector3(sx * 3.2, y + 2.45, 0.3), Vector3(0.55, 0.42, 0.22), black, "blrtd"); b.box("bulb", Vector3(sx * 3.2, y + 2.45, 0.18), Vector3(0.48, 0.35, 0.02), Color(1.0, 0.95, 0.82), "b")
		b.box("cloth", Vector3(sx * 3.9, y + 1.35, -1.6), Vector3(0.03, 1.9, 1.7), Color(0.97, 0.97, 0.95), "lr")
	# the painted wall of a house that is only a front
	b.box("plaster", Vector3(0, y + 1.7, -5.6), Vector3(7.0, 3.4, 0.10), Color(0.62, 0.78, 0.74), "fblrt"); b.box("wood", Vector3(-1.4, y + 1.05, -5.52), Vector3(1.0, 2.1, 0.06), Color(0.42, 0.24, 0.12), "fblrt"); for x in [0.8, 2.4]: b.box("wood", Vector3(x, y + 1.7, -5.52), Vector3(0.95, 1.1, 0.05), Color(0.90, 0.88, 0.80), "fblrt"); b.box("glass", Vector3(x, y + 1.7, -5.48), Vector3(0.80, 0.95, 0.02), Color(0.35, 0.45, 0.52), "f")
	for x in [-2.6, 0.0, 2.6]: b.box("wood", Vector3(x, y + 1.3, -6.2), Vector3(0.08, 2.8, 0.08), Color(0.55, 0.42, 0.28), "fblr")
	b.box("cloth", Vector3(3.9, y + 0.46, 3.0), Vector3(0.55, 0.05, 0.50), Color(0.10, 0.10, 0.12), "fblrtd"); b.box("cloth", Vector3(3.9, y + 0.85, 3.26), Vector3(0.55, 0.36, 0.03), Color(0.10, 0.10, 0.12), "fb"); for q in [[3.66, 2.8], [4.14, 2.8], [3.66, 3.22], [4.14, 3.22]]: b.box("wood", Vector3(q[0], y + 0.23, q[1]), Vector3(0.04, 0.46, 0.04), Color(0.5, 0.36, 0.2), "fblr")
	F._mesh(s, b); F._sign(s, "Film: " + title(), -5.0, 4.6, 0.5, 3.4)
	F._man(s, 0.0, 2.5, PI, "man_tee", "film"); var d := F._man(s, 2.4, 3.0, -2.4, "man_formal", "akimbo"); F._man(s, -2.6, 2.4, 2.6, "woman_kurta", "talk"); F._man(s, -4.2, 1.2, 1.2, "man_shirt", "hold"); var h := F._man(s, 1.2, -3.6, 0, "man_kurta", "greet"); F._man(s, -0.4, -3.8, 0.4, "woman_sari", "talk"); h.player = null
	F._voice(s, d, "Silence! Who is laughing?|Once more! With less face!|The light is going! The light is always going!|Where is my tea? No tea, no cinema!|Rolling... no, wait. A goat."); F._spot(s, 2.0, 3.9, "Ask for a part in the film", F.main.shoot.ask, [7, 21])
	var S: Shoot = F.main.shoot; S.site = s; S.take = {}
func ask() -> void:
	var L: Life = main.life; var B := book(); var n := level()
	if int(B.day) == GameState.day: L.ask("Director", "Enough for today. My assistant writes, my lamp is tired. Tomorrow!", [["Tomorrow", L.close]]); return
	var line: String = ["I need somebody who can walk. Only walk! Not like a hero. Like a person who buys milk.", "You walked well. Can you also ride? Between those two lights, fast, and then stay on the bike.", "Listen. The hero has a stomach ache, or a better offer. You know the story. Will you?"][n]
	var o := [["Yes! As %s · ₹%s" % [LEVEL[n], Store.money(PAY[n])], start.bind(n)]]; if n > 0: o.append(["Rather walk past · ₹%d" % PAY[0], start.bind(0)])
	o.append(["Another time", L.close]); L.ask("Director", line, o)
func start(k: int) -> void:
	main.life.close(); var P: Player = main.player; if not is_instance_valid(site): return
	if k == 0:
		var a := site.to_global(Vector3(-5.0, 0, -2.0)); a.y = World.ground(a + Vector3.UP); var b := site.to_global(Vector3(5.0, 0, -2.0)); b.y = World.ground(b + Vector3.UP); P.teleport(a + Vector3.UP * 0.1, atan2(b.x - a.x, b.z - a.z)); take = {"k": 0, "t": 0.0, "to": b, "fast": 0.0, "look": 0}
		GameState.toast.emit("Action!", "Walk to the light. Do not run, do not jump, do not stop.")
	elif k == 1:
		if P.vehicle == null or not P.vehicle.kind in ["bike", "sport", "cruiser", "scooter", "moped"]:
			var r := World.P.nearest(site.global_position, 6, 6); if r[0] < 0: GameState.toast.emit("No road here", "The director throws his cap."); return
			var at := World.P.along(r[0], r[1]); var v := Vehicle.make("bike", Transform3D(Basis(Vector3.UP, atan2(at[1].x, at[1].z)), at[0] + Vector3.UP * 0.2), Color(0.75, 0.05, 0.05)); main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v); take["bike"] = v
		var way := World.P.route(P.global_position, _far_point()); if way.size() < 3: take = {}; GameState.toast.emit("The road is too short", "They look for another place."); return
		var bk = take.get("bike"); take = {"k": 1, "t": 0.0, "to": way[-1], "top": 0.0, "bike": bk, "hp": GameState.health}; main.way = way; GameState.toast.emit("Action!", "To the light in 45 seconds, once faster than 60 km/h, and stay on the bike.")
	else: take = {"k": 2, "i": 0, "good": 0, "pick": randi() % SCENES.size(), "t": 0.0}; _scene()
	if k < 2: _light(take.to)
func _far_point() -> Vector3:
	var p: Vector3 = main.player.global_position; var best := p; var bd := INF; for n in World.P.npos: var q: Vector3 = World.P.npos[n]; var d := absf(q.distance_to(p) - 330.0); if d < bd: bd = d; best = q
	return best
func _light(p: Vector3) -> void:
	if not _mark: _mark = MeshInstance3D.new(); add_child(_mark); var b := MeshBuilder.new(); b.lathe("bulb", Vector3.ZERO, [Vector2(0.9, 0), Vector2(0.9, 0.06), Vector2(0.75, 0.06), Vector2(0.75, 0)], 28, Color(1.0, 0.75, 0.2)); _mark.mesh = b.commit()
	_mark.global_position = Vector3(p.x, World.ground(p + Vector3.UP) + 0.05, p.z); _mark.show()
func _scene() -> void:
	var q: Array = SCENES[(int(take.pick) + int(take.i) * 2 + (1 if take.i > 1 else 0)) % SCENES.size()]; take["q"] = q; var o := []; for m in MOODS: o.append([m[0], _said.bind(m[1])])
	main.life.ask("Scene %d of 3" % (int(take.i) + 1), q[0] + " You say: \"%s\" How?" % q[2], o)
func _said(m: String) -> void:
	main.life.close(); if take.get("k", -1) != 2: return
	var ok: bool = m == take.q[1]; take.good += int(ok); take.i += 1; main.player.rig.act = {"sad": "pray", "brave": "akimbo", "funny": "clap"}[m]; Voice.say(take.q[2], 71, false, 1.0, true); if ok: Around.mood(main.player, {"sad": "sad", "brave": "cool", "funny": "laugh"}.get(m, "smile"))
	GameState.toast.emit("Cut!", "The light man wipes his eyes." if ok else "The director looks at the sky. \"Interesting,\" he says.")
	get_tree().create_timer(2.6, false).timeout.connect(_after)
func _after() -> void:
	if main.player.rig.act in ["pray", "akimbo", "clap"]: main.player.rig.act = ""
	if take.get("k", -1) != 2: return
	if take.i < 3: _scene()
	else: _end(take.good >= 2, "One take! He never needs one take." if take.good == 3 else "We take the second one.")
func _process(dt: float) -> void:
	if take.is_empty() or main.state != main.PLAY: return
	take.t += dt; var P: Player = main.player; var p := P.global_position; var k: int = take.k; if k == 2: if take.t > 120: take = {}
	if take.is_empty() or k == 2: return
	var d := Vector2(p.x - take.to.x, p.z - take.to.z).length()
	if k == 0:
		if P.pace() > 4.6: take.fast += dt
		if d < 1.6: _end(take.fast < 0.8 and take.t < 16, "Like a person who buys milk. Beautiful." if take.fast < 0.8 else "You ran! Milk does not run away!")
		elif take.t > 25: _end(false, "Asleep? Cut!")
	else:
		if P.vehicle: take.top = maxf(take.top, absf(P.vehicle.speed) * 3.6)
		if P.vehicle == null and take.t > 1.0: _end(false, "Off the bike! Is the bike all right?")
		elif d < 9: _end(take.top >= 60, "The camera car could not follow you!" if take.top >= 60 else "Safe. Too safe. My grandmother films faster.")
		elif take.t > 45: _end(false, "The sun is gone. The rider too.")
		else: main.hud.say_prompt("%d s    top %d km/h" % [int(45 - take.t), int(take.top)])
func _end(ok: bool, line: String) -> void:
	var k: int = take.k; take = {}; if _mark: _mark.hide()
	main.hud.say_prompt(""); if k == 1: main.way = PackedVector3Array()
	var B := book(); if not ok: GameState.toast.emit("Cut!", line + " Ask him again."); Sfx.play("fail", -10); return
	B.day = GameState.day; B.done = int(B.done) + 1; B.fame = minf(1.0, float(B.fame) + [0.02, 0.06, 0.2][k]); GameState.coins += PAY[k]; main.life.note("Film, " + LEVEL[k], PAY[k]); GameState.count("film"); Sfx.play("complete", -6); GameState.toast.emit("It is in the box", "%s ₹%s." % [line, Store.money(PAY[k])])
	if k == 2: B.list.append([title(), GameState.day]); Phone.msg("Production", "%s comes to the cinema on Friday. Your name is on the poster. Spelled almost right." % title()); Deeds.add(2)
	elif level() > k and int(B.done) in [2, 5]: Phone.msg("Director", "You are wasted at the back. Come tomorrow, I have something bigger.")
