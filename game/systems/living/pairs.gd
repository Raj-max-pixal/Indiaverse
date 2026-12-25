class_name Pairs extends Node3D
## Two grown-ups who are fond of each other, at the beach, in the park, before the theatre, the mall, the cafe or the station:
## they talk, hold hands, laugh, quarrel and make up. Once a day somebody asks the big question in public, and people stop and clap.
## Only one or two couples exist at a time, near you, and they are plain figures without plans of their own.
const LINES := {
	"beach": [["The sea comes every time. Like your brother.", "He brings snacks. The sea does not."], ["One more wave, then we go.", "You said that eleven waves ago."]],
	"street": [["Your bus or mine?", "The slower one."], ["You still have flour on your nose.", "It is fashion."], ["Shall we eat bhajji?", "You eat, I steal from yours."]],
	"park": [["That squirrel looks at us.", "It looks at your peanuts."], ["Shall we walk one round?", "One slow round. My sandals are new."]],
	"cafe": [["Two spoons?", "One spoon. I trust you until the last bite."], ["You take sugar?", "Today I take yours."]],
	"theatre": [["Corner seats or the middle?", "Where nobody eats loud snacks."], ["Do not tell me the end!", "He dances. That is the end."]],
	"mall": [["We came for one bulb.", "And we leave with three bags and no bulb."], ["This shirt or that one?", "The one you wear. Come, coffee."]],
	"station": [["Call me when you sit in the train.", "I will call when it moves. Then it is really true."], ["Two weeks only.", "Two weeks is fourteen dinners."]]}
const FIGHT := [["You forgot again!", "I did not forget. I was late in remembering."], ["You looked at the phone all the time.", "It was my mother!"], ["You said five o'clock.", "It is five o'clock. Somewhere."]]
const PEACE := [["Sorry. My head was hot.", "Mine too. Buy me an ice cream and it is over."], ["I am sorry. Really.", "Hm. Say it once more, slowly. Good."]]
const ASK := ["I practised this for a week. Will you marry me?", "I have no speech. Only this ring. Will you?", "You, me, one tiffin box for life. What do you say?"]
const YES := ["Yes! Get up, the ground is dirty. Yes!", "Yes. I wanted to ask you on Sunday!"]
const NO := ["No. Not yet. Let us talk first, just us two."]
const MEN := ["man_shirt", "man_tee", "man_formal"]
const WOMEN := ["woman_kurta", "woman_tee", "woman_sari"]
var main: Node
var stages: Array[Stage] = []
var spots: Array = []                 # [where, kind]
var _tick := 0.0
var _r := RandomNumberGenerator.new()
func arrive() -> void:
	for s in stages: s.queue_free()
	stages.clear(); spots.clear(); _r.randomize(); var P := World.P
	for q in P.head.get("pois", []): if q[3] in ["beach", "park"]: spots.append([Vector3(q[0], 0, q[1]), q[3]])
	for f in P.head.get("facilities", []): var k: String = {"coffee": "cafe", "cinema": "theatre", "mall": "mall", "rail": "station", "bus": "station", "metro": "station"}.get(f.t, ""); if k != "": spots.append([Life.front(f, 2.0), k])
static func book() -> Dictionary: return GameState.more.get_or_add("pairs", {"asked": -1, "seen": 0})
## A dry, level place beside p where two can stand without being on a road or in a wall.
static func room_at(p: Vector3, kind := "") -> Vector3:
	var P := World.P; for i in 28:
		var a := i * 2.4; var q := World.clamp_pos(p + Vector3(cos(a), 0, sin(a)) * (0.6 + i * (0.35 if not kind in ["beach", "park"] else 0.9))); q.y = P.height(q.x, q.z)
		if P.on_road(q, 0.4) or P.sea and q.y < 0.7 or Nav.at(P, q) >= 0 or P.land_at(q.x, q.z) & 15 == 8: continue
		var ok := true; for k in 6: var w := q + Vector3(cos(k * TAU / 6), 0, sin(k * TAU / 6)) * 1.6; if Nav.at(P, w) >= 0 or absf(P.height(w.x, w.z) - q.y) > 0.5: ok = false; break
		if ok: return q
	return Vector3.INF
func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_tick -= dt; if _tick > 0.0: return
	_tick = 1.0; var me: Vector3 = main.player.global_position
	for i in range(stages.size() - 1, -1, -1): if stages[i].over or stages[i].global_position.distance_to(me) > 95.0: stages[i].queue_free(); stages.remove_at(i)
	if main.life.room or main.player.air or main.traffic.law.trouble > 20.0 or stages.size() >= (1 if int(Settings.v.npcs) < 12 else 2) or GameState.hour < 6.0 or GameState.hour > 22.5: return
	if _r.randf() < 0.05 and stages.is_empty():      # couples stand in ordinary streets too
		var g := _r.randf() * TAU; var w := me + Vector3(cos(g), 0, sin(g)) * _r.randf_range(20, 42); if World.P.on_road(w, 6.0) and bring(w, "street"): return
	for q in spots:
		var d := Vector2(q[0].x - me.x, q[0].z - me.z).length(); if d < 12.0 or d > 65.0 or stages.any(func(s): return s.at.distance_to(q[0]) < 25.0) or _r.randf() < 0.6: continue
		if bring(q[0], q[1]): return
func bring(p: Vector3, kind: String) -> Stage:
	var c := room_at(p, kind); if c == Vector3.INF: return null
	var s := Stage.new(); s.pairs = self; s.at = p; s.kind = kind; s.position = c; add_child(s); stages.append(s); s.cast(_r); return s

## One couple and, when it matters, the people who stop to look.
class Stage extends Node3D:
	var pairs: Pairs; var at := Vector3.ZERO; var kind := "park"; var a: Interior.Person; var b: Interior.Person; var crowd: Array[Interior.Person] = []
	var step := ""; var t := 0.0; var over := false; var done: Array[String] = []; var said_yes := false; var _bub: Array[Bubble] = []; var _spot: Fair.Spot; var _n := 0; var _away := 1.0
	func _man(look: String, r: RandomNumberGenerator) -> Interior.Person:
		var q := Interior.Person.new(); var tint := {"skin": Npc.SKINS[r.randi() % 4]}; for k in Npc.LOOKS[look]: tint[k] = Npc.LOOKS[look][k][r.randi() % Npc.LOOKS[look][k].size()]
		q.rig = CharacterRig.make(look, tint); q.add_child(q.rig); add_child(q); return q
	func cast(r: RandomNumberGenerator) -> void:
		rotation.y = 0.0; a = _man(MEN[r.randi() % 3], r); b = _man(WOMEN[r.randi() % 3] if r.randf() < 0.88 else MEN[r.randi() % 3], r); for q in [a, b]: _bub.append(Bubble.on(q, 1.95))
		_put(a, Vector3(-0.45, 0, 0)); _put(b, Vector3(0.45, 0, 0)); next("talk")
	func _put(q: Interior.Person, p: Vector3) -> void: q.position = p; _ground(q)
	func _ground(q: Interior.Person) -> void: q.position.y = World.ground(q.global_position) - global_position.y
	func say(i: int, w: String) -> void:
		_bub[i].put(w, 3.4); var d: float = global_position.distance_to(pairs.main.player.global_position); if d < 14.0: Voice.say(w, 210 + i, i == 1, clampf(1.0 - d / 14.0, 0.0, 0.7))
	func _face(x: float, y: float) -> void: a.yaw = x; b.yaw = y
	func _hands(on: bool) -> void:
		a.rig.arm_override = {"ru": Vector3(-0.30, -1, 0.05), "rf": Vector3(-0.30, -1, 0.14)} if on else {}; b.rig.arm_override = {"lu": Vector3(0.30, -1, 0.05), "lf": Vector3(0.30, -1, 0.14)} if on else {}; for q in [a, b]: q.rig.override_w = 1.0 if on else 0.0
	func next(k: String) -> void:
		step = k; t = 0.0; _n = 0; done.append(k); a.act = ""; b.act = ""; _hands(false)
		match k:
			"talk", "laugh", "quarrel": _put(a, Vector3(-0.45, 0, 0)); _put(b, Vector3(0.45, 0, 0)); _face(PI / 2, -PI / 2)
			"hands":      # side by side, one looks over at the other's side of the world
				a.position = Vector3(0.33, 0, 0); b.position = Vector3(-0.33, 0, 0); _face(0, 0); _hands(true); for q in [a, b]: _ground(q)
			"ask": a.position = Vector3(-0.6, 0, 0); b.position = Vector3(0.6, 0, 0); _face(PI / 2, -PI / 2); for q in [a, b]: _ground(q)
	func propose(yes: bool) -> void:
		said_yes = yes; Pairs.book().asked = GameState.day; var r := pairs._r; next("ask"); for i in 6:
			var g := PI * (0.12 + 0.152 * i) + (PI if i % 2 else 0.0); var w := Vector3(cos(g), 0, sin(g)) * 2.7; if World.P.on_road(global_position + w, 0.1) or Nav.at(World.P, global_position + w) >= 0: continue
			var q := _man((MEN + WOMEN + ["woman_elder", "man_veshti"])[r.randi() % 8], r); _put(q, w * 1.9); q.go = w; q.go.y = q.position.y; q.pace = 1.3; q.yaw = atan2(-w.x, -w.z); crowd.append(q)
		_spot = Fair.Spot.new(); _spot.label = "Clap for them"; _spot.position = Vector3(0, 0, 1.6); _spot.f = _clap; add_child(_spot); _spot.hide()
	func _clap() -> void:
		var P: Player = pairs.main.player; P._emote = "clap"; Sfx.play("cheer", -14); pairs.get_tree().create_timer(2.5, false).timeout.connect(func(): if is_instance_valid(P) and P._emote == "clap": P._emote = ""); _spot.hide(); GameState.count("clap"); GameState.energy = minf(1.0, GameState.energy + 0.02); say(1, "Thank you! Thank you, all of you!")
	func _process(dt: float) -> void:
		var d: float = global_position.distance_to(pairs.main.player.global_position); var near: bool = d < 60.0 and pairs.main.life.room == null; for q in [a, b] + crowd: q.visible = near; q.set_process(near)
		if not near: return
		if pairs.main.traffic.law.trouble > 40.0 and step != "gone": _gone(); return
		t += dt; var L: Array = Pairs.LINES[kind]; var pick: Array = L[done.size() % L.size()]
		match step:
			"talk":
				if _n == 0 and t > 1.0: _n = 1; say(0, pick[0]); a.act = "talk"
				elif _n == 1 and t > 4.8: _n = 2; say(1, pick[1]); a.act = ""; b.act = "talk"
				elif t > 9.0: _after_talk()
			"laugh": a.act = "laugh"; b.act = "laugh" if t > 0.5 else ""; if t > 4.0: next("hands")
			"hands":
				if _n == 0 and t > 2.0:      # a few slow steps, hand in hand
					_n = 1; if _free(Vector3(0, 0, 4.0)): for q in [a, b]: q.pace = 0.75; q.go = Vector3(q.position.x, 0, 4.0)
				for q in [a, b]: if q.go != Vector3.INF: _ground(q); q.go.y = q.position.y
				if t > 13.0: _center(); next("quarrel" if not "quarrel" in done and pairs._r.randf() < 0.45 else "talk")
			"quarrel":
				var F: Array = Pairs.FIGHT[(kind.length() + done.size()) % 3]; if _n == 0 and t > 0.6: _n = 1; a.act = "argue"; say(0, F[0])
				elif _n == 1 and t > 4.0: _n = 2; a.act = "fold"; b.act = "argue"; say(1, F[1])
				elif _n == 2 and t > 7.6: _n = 3; b.act = "fold"; b.yaw = PI / 2; a.yaw = -PI / 2
				elif t > 13.0: next("peace")
			"peace":
				var F: Array = Pairs.PEACE[done.size() % 2]; if _n == 0: _n = 1; a.yaw = PI / 2; a.act = "greet"; say(0, F[0])
				elif _n == 1 and t > 3.6: _n = 2; b.yaw = -PI / 2; a.act = ""; b.act = "talk"; say(1, F[1])
				elif t > 7.6: next("laugh")
			"ask":
				for q in crowd: if q.go != Vector3.INF: _ground(q); q.go.y = q.position.y
				if _n == 0 and t > 3.2: _n = 1; a.act = "kneel"; say(0, Pairs.ASK[done.size() % 3]); for q in crowd: q.act = "look"
				elif _n == 1 and t > 8.0: _n = 2; b.act = "talk"; say(1, (Pairs.YES[done.size() % 2]) if said_yes else Pairs.NO[0])
				elif _n == 2 and t > 11.5:
					_n = 3; a.act = "" if not said_yes else "laugh"; b.act = "laugh" if said_yes else ""; Pairs.book().seen = int(Pairs.book().seen) + 1
					if said_yes: for q in crowd: q.act = "clap"
					if said_yes: Sfx.at("cheer", global_position, -6); _spot.show()
					else: say(0, "All right. Thank you for being honest.")
				elif _n == 3 and t > 14.5 and said_yes: _n = 4; a.position = Vector3(0.33, 0, 0); b.position = Vector3(-0.33, 0, 0); _face(0, 0); a.act = ""; b.act = ""; _hands(true); for q in [a, b]: _ground(q)
				elif t > 24.0:
					for q in crowd: q.act = ""; q.go = (q.position * Vector3(1, 0, 1)).normalized() * 9.0
					_spot.hide(); next("leave" if said_yes else "calm")
			"calm":
				if _n == 0: _n = 1; a.act = "talk"
				elif t > 6.0: next("talk")
			"leave":
				for q in crowd: if q.go == Vector3.INF: q.hide()
				if t > 9.0: for q in crowd: q.queue_free()
				if t > 9.0: crowd.clear(); _center(); next("hands")
			"gone":
				for q in [a, b] + crowd: if q.go != Vector3.INF: _ground(q); q.go.y = q.position.y
				if t > 7.0: over = true
	func _center() -> void:      # the couple stays where it walked to; the stage comes along
		var c := (a.global_position + b.global_position) / 2.0; c.y = World.P.height(c.x, c.z); global_position = c; a.position = Vector3(0.33, 0, 0); b.position = Vector3(-0.33, 0, 0); for q in [a, b]: q.go = Vector3.INF; _ground(q)
	func _free(w: Vector3) -> bool:
		for i in 5: var q := global_position + w * (i + 1) / 5.0; if World.P.on_road(q, 0.3) or Nav.at(World.P, q) >= 0 or World.P.sea and World.P.height(q.x, q.z) < 0.6 or absf(World.P.height(q.x, q.z) - global_position.y) > 0.9: return false
		return true
	func _after_talk() -> void:
		var near: bool = global_position.distance_to(pairs.main.player.global_position) < 32.0
		if near and int(Pairs.book().asked) != GameState.day and pairs._r.randf() < 0.4: propose(pairs._r.randf() < 0.75)
		else: next("laugh" if pairs._r.randf() < 0.6 else "hands")
	func _gone() -> void:      # something bad happened near: they hold on to each other and go
		next("gone"); var w: Vector3 = (global_position - pairs.main.player.global_position) * Vector3(1, 0, 1); w = w.normalized() * 14.0 if w.length() > 0.1 else Vector3(0, 0, 14); for q in [a, b] + crowd: q.act = ""; q.pace = 3.6; q.go = q.position + w
		if _spot: _spot.hide()
