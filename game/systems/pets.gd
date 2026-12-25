class_name Pets extends Node3D
## Dogs, cats, goats, cows and parakeets of the street, and the ones that decided to stay with you.
## Feed a stray and it trusts you; one that trusts you can come home. Everything is saved.
const NAMES := {"dog": ["Mani", "Raja", "Kutty", "Tommy", "Julie", "Karuppan"], "cat": ["Meenu", "Poonai", "Chinni", "Bittu", "Laddu"], "goat": ["Aadu", "Lakshmi", "Muthu", "Chella"], "parrot": ["Mittu", "Kili", "Chinnu", "Pachai"], "cow": ["Gowri", "Nandini"]}
const FOOD := {"dog": ["Biscuits", 10], "cat": ["Milk", 10], "goat": ["Greens", 10], "cow": ["Banana and greens", 15], "parrot": ["Grain", 5]}
var main: Node
var player: Player
var strays: Array[Beast] = []
var mine: Beast = null
var _t := 1.0
var _rng := RandomNumberGenerator.new()

func clear() -> void:
	for b in strays: b.queue_free()
	strays.clear(); if mine: mine.queue_free(); mine = null
func arrive() -> void: _rng.seed = hash(World.P.id) + GameState.day; take(GameState.pet)
func take(i: int) -> void:
	if mine: mine.queue_free(); mine = null
	GameState.pet = i if i < GameState.pets.size() else -1; if GameState.pet < 0: return
	var d: Dictionary = GameState.pets[GameState.pet]; mine = Beast.make(self, d.kind, d.coat); mine.own = d; add_child(mine); mine.beside()
func whistle() -> void:
	if not mine: GameState.toast.emit("No pet yet", "Feed a street dog, a cat or a goat until it trusts you."); return
	Sfx.play("chirp", -6, 0.55); mine.stay = false; mine.act = ""; mine.wait = 0; mine.happy = 3.0; if mine.global_position.distance_to(player.global_position) > 30: mine.beside()
func _process(dt: float) -> void:
	if main.state != 2 or not World.P: return
	_t -= dt; if _t > 0: return
	_t = 1.2; var p := player.global_position
	for i in range(strays.size() - 1, -1, -1): if strays[i].global_position.distance_to(p) > 95: strays[i].queue_free(); strays.remove_at(i)
	if mine: mine.own.fed = maxf(0, mine.own.fed - 0.0006)
	if main.life.room or main.race.active() or main.fly.on or player.air: return
	var want := clampi(int(Settings.v.npcs / 4), 2, 9); if Settings.v.npcs > 0 and strays.size() < want: _add(p)
func _add(p: Vector3) -> void:
	var a := _rng.randf() * TAU; var r := _rng.randf_range(16, 60); var q := p + Vector3(cos(a), 0, sin(a)) * r; var P := World.P; var e := P.nearest(q, 10, 1); if e[0] < 0 or e[2] > 30 or P.ebridge(e[0]): return
	var u := _rng.randf(); var hill: bool = P.head.kind in ["village", "hill", "ruins", "town"]; var k := "dog" if u < 0.42 else ("cow" if u < 0.62 else ("cat" if u < 0.80 else ("goat" if u < (0.95 if hill else 0.86) else "parrot")))
	if _rng.randf() < 0.34: var v := _rng.randf(); k = "crow" if v < 0.36 else ("hen" if v < 0.62 else ("monkey" if v < 0.78 else ("pig" if v < 0.88 else ("buffalo" if v < 0.96 or not hill else "peacock"))))
	if hill and World.night > 0.6 and _rng.randf() < 0.05 and strays.all(func(b): return b.kind != "leopard"): k = "leopard"
	if k == "cow" and strays.filter(func(b): return b.kind == "cow").size() >= 3: return
	var at := Npc.lane(P, e[0], e[1], 1, 1.0 if _rng.randf() < 0.5 else -1.0); if at.distance_to(p) < 12: return
	add_stray(k, at)
func add_stray(k: String, at: Vector3) -> Beast: var b := Beast.make(self, k, _rng.randi() % 5); add_child(b); b.put(at); b.home = at; b.rotation.y = _rng.randf() * TAU; strays.append(b); return b

# --- what you can do ---------------------------------------------------------------
func menu(b: Beast) -> void:
	var n: String = b.title(); var f: Array = FOOD[b.kind]; var o := [["Stroke it", _stroke.bind(b)], (["Give pet food · %d meals left" % Goods.count("petfood"), _feed_bag.bind(b)] if Goods.count("petfood") > 0 and b.kind in ["dog", "cat", "goat"] else ["%s · ₹%d" % f, _feed.bind(b)])]
	if b.own.size() > 0: o.append(["Stay here" if not b.stay else "Come along", func(): b.stay = not b.stay; b.act = "sit" if b.stay else ""])
	if b.own.size() > 0 and b.kind == "dog": o.append(["Fetch!", b.fetch])
	if b.own.is_empty() and b.kind != "cow" and b.trust >= 0.6: o.append(["Take %s home" % ("it" if b.kind != "parrot" else "it as a friend"), adopt.bind(b)])
	o.append(["Bye", func(): pass]); var feel: String = ("It is hungry." if b.own.size() > 0 and b.own.fed < 0.25 else ("It trusts you." if b.trust >= 0.6 else ("It looks at you, curious." if b.trust > 0.2 else "It is not sure about you yet.")))
	main.life.ask(n, feel, o); b.act = "sit" if b.kind in ["dog", "cat"] and b.trust > 0.2 else ""; b.wait = 6.0; b.voice()
func _stroke(b: Beast) -> void: player.rig.act = "kneel"; b.trust = minf(1, b.trust + 0.12); b.happy = 4.0; b.wait = 3.0; b.voice(); if b.own.size() > 0: b.own.love = minf(1, b.own.love + 0.04); GameState.health = minf(100, GameState.health + 6)
func _feed_bag(b: Beast) -> void: Goods.take("petfood"); _fed(b)
func _feed(b: Beast) -> void: if main.life.pay(FOOD[b.kind][1], FOOD[b.kind][0]): _fed(b)
func _fed(b: Beast) -> void:
	b.trust = minf(1, b.trust + 0.35); b.act = "eat"; b.wait = 3.5; b.happy = 6.0; b.fond = 45.0; if b.own.size() > 0: b.own.fed = 1.0; b.own.love = minf(1, b.own.love + 0.08)
	GameState.toast.emit(b.title(), "Finished in seconds." if b.trust < 0.6 else ("It trusts you now." if b.own.is_empty() else "%s is happy." % b.own.name))
func adopt(b: Beast) -> void:
	if GameState.pets.size() >= 8: GameState.toast.emit("Full house", "Eight pets are enough."); return
	var used := GameState.pets.map(func(q): return q.name); var n := ""; for q in NAMES[b.kind]: if not q in used: n = q; break
	if n == "": n = NAMES[b.kind][0] + " II"
	var d := {"kind": b.kind, "coat": b.coat, "name": n, "love": b.trust, "fed": 1.0}; GameState.pets.append(d); strays.erase(b); if mine: mine.queue_free()
	mine = b; b.own = d; b.stay = false; b.happy = 8.0; GameState.pet = GameState.pets.size() - 1; Sfx.play("complete", -6); GameState.toast.emit("%s is yours" % n, "Press N to talk to it, L to whistle. Change the name under Pets in the menu." if b.kind != "parrot" else "A wild bird: it flies free and comes because it likes you.")

class Beast extends Node3D:
	var mgr: Pets
	var kind := "dog"
	var coat := 0
	var rig: Animal
	var half := 0.4                  # half its length, for traffic
	var own := {}
	var trust := 0.0
	var act := ""
	var stay := false
	var wait := 0.0
	var happy := 0.0
	var fond := 0.0                  # seconds a fed stray stays by your side
	var home := Vector3.ZERO
	var goal := Vector3.INF
	var v := 0.0
	var _y := 0.0
	var _look := 0.0
	var _stuck := 0.0
	var _bubble: Bubble
	var _say := 6.0
	var _ball := Vector3.INF
	var _n := 0
	var _side := 1.0
	static func make(m: Pets, k: String, c: int) -> Beast:
		var b := Beast.new(); b.mgr = m; b.kind = k; b.coat = c; b.rig = Animal.make(k, c); b.add_child(b.rig); b.half = {"cow": 1.05, "goat": 0.45, "buffalo": 1.1, "horse": 1.2, "elephant": 1.7, "deer": 0.6, "tiger": 0.9, "leopard": 0.7}.get(k, 0.35); if k == "cow": b.trust = 0.3
		return b
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_to_group("interactable"); if kind != "parrot": add_to_group("animals")
		if kind == "cow": var s := AnimatableBody3D.new(); s.sync_to_physics = false; s.collision_layer = 4; s.collision_mask = 0; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(0.55, 1.2, 1.9); c.shape = x; c.position = Vector3(0, 0.75, 0); s.add_child(c); add_child(s)
	func title() -> String: return own.name if own.size() > 0 else {"dog": "Street dog", "cat": "Street cat", "goat": "Goat", "cow": "Cow", "parrot": "Wild parakeet"}.get(kind, String(rig.k.name).capitalize())
	func prompt() -> String: return "" if not visible or own.size() > 0 or mgr.player.vehicle or act == "fly" and own.is_empty() else title()
	func interact(_p: Player) -> void: mgr.menu(self)
	func voice() -> void: Sfx.at(rig.k.sound, global_position, -4, randf_range(0.92, 1.1)); rig.mouth = 1.0
	func put(p: Vector3) -> void: var y := World.surface(p, 1.5, 6.0); _y = y if y != INF else World.ground(p); global_position = Vector3(p.x, _y, p.z)
	var ride: Vehicle = null         # it rides along: in front of you on two wheels, on the seat beside you in a car
	func _aboard(w: Vehicle) -> void: ride = w; goal = Vector3.INF; Seats.put(w, rig, true, true); happy = 3.0
	func _down() -> void: ride = null; Seats.off(rig, self); act = ""; rig.act = ""; beside()
	func _exit_tree() -> void: if is_instance_valid(rig) and rig.get_parent() != self: rig.queue_free()
	func beside() -> void: var p := mgr.player; var b := Vector3(sin(p.heading), 0, cos(p.heading)); put(p.global_position - b * 1.3 + b.cross(Vector3.UP) * 0.8); goal = Vector3.INF; _stuck = 0
	func fetch() -> void:
		var p := mgr.player; var d := Vector3(sin(p.heading), 0, cos(p.heading)); _ball = p.global_position + d * 11; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP, _ball + Vector3.UP, 16)); if r: _ball = r.position - d * 0.8
		_ball.y = World.ground(_ball); stay = false; act = ""; wait = 0; happy = 5; voice()
	func _physics_process(dt: float) -> void:
		var p := mgr.player; var pp := p.global_position; var gap := (pp - global_position) * Vector3(1, 0, 1); var d := gap.length(); _n += 1; wait -= dt; happy = maxf(0, happy - dt); fond = maxf(0, fond - dt); rig.mouth = move_toward(rig.mouth, 0, dt * 3)
		if wait > 0.4 and act != "eat" and own.size() > 0 and not mgr.main.life.asking(): wait = 0.4
		if own.size() > 0:
			if p.vehicle and not stay and not ride and Seats.open(p.vehicle) and (visible and d < 25.0): _aboard(p.vehicle)
			if ride:
				if not is_instance_valid(rig): rig = Animal.make(kind, coat); add_child(rig); ride = null; beside(); return
				if not is_instance_valid(ride) or p.vehicle != ride: _down(); return
				global_position = ride.global_position; visible = true; rig.act = "sit"; rig.speed = 0.0; rig.wag = 1.0; rig.turn = sin(_n * 0.011) * 0.7; rig.mouth = maxf(rig.mouth, 0.25 if kind == "dog" and absf(ride.speed) > 4 else 0.0); rig.animate(dt); return
			var away: bool = p.vehicle != null or p.air != null or mgr.main.fly.on or Sea.wade(pp) > 0.9 or mgr.main.life.room and mgr.main.life.room.f.t != "home" or mgr.main.race.active()
			if away: visible = false; return
			if not visible or absf(pp.y - global_position.y) > 60: visible = true; beside(); d = 1.5
		elif d > 60 and _n % 4 != 0: return
		if kind == "parrot": _bird(dt, p, d); return
		if angry > 0 and _attack(dt, p, d): return
		if own.is_empty() and kind in MEAN and Engine.get_physics_frames() % 60 == 0: _temper(p, d)
		var top: float = {"cow": 1.0, "goat": 3.2, "buffalo": 1.0, "hen": 2.2, "crow": 1.0, "peacock": 2.0, "pig": 3.0, "monkey": 4.2, "leopard": 7.4}.get(kind, 7.6)
		if kind in ["crow", "hen", "monkey", "pig"] and own.is_empty() and d < 3.0 and p.pace() > 3.5 and wait <= 0: goal = global_position - gap.normalized() * 9.0; act = "fly" if kind == "crow" else ""; happy = 2.0; wait = 0.1; _scared = 2.2; voice()
		if _scared > 0: _scared -= dt; _go(top, dt); global_position.y += (sin(minf(1.0, (2.2 - _scared) / 2.2) * PI) * 3.0) if kind == "crow" else 0.0; rig.speed = v; rig.animate(dt); if _scared <= 0: act = ""
		if _scared > 0: return
		var want := 0.0; _say -= dt
		if own.size() > 0:
			var thief: Npc = mgr.main.traffic.thief if kind == "dog" else null
			if is_instance_valid(thief) and thief.state != "down" and thief.global_position.distance_to(global_position) < 40 and not stay:
				goal = thief.global_position; want = 7.6; if _say < 0: _say = 0.9; voice()
				if goal.distance_to(global_position) < 1.3: thief.on_punched(p); GameState.toast.emit(own.name, "Caught the thief!"); happy = 9
			elif _ball != Vector3.INF:
				goal = _ball; want = 6.5; if goal.distance_to(global_position) < 0.9: _ball = Vector3.INF; act = "eat"; wait = 0.6; own.love = minf(1, own.love + 0.03)
			elif stay: act = "sit" if kind in ["dog", "cat"] else ""
			elif wait <= 0:
				var hd := Vector3(sin(p.heading), 0, cos(p.heading)); goal = pp - hd * 1.0 + hd.cross(Vector3.UP) * _side * 1.1; var gd := (goal - global_position).length()
				if gd > 1.2 or v > 0.4 and gd > 0.45: act = ""; want = clampf((gd - 0.35) * 2.2, 0.7, 8.4)
				elif p.pace() < 0.3: _idle(dt)
				if d > 32 or _stuck > 3.0 and d > 6: beside()
		else:
			var c: Vehicle = p.vehicle; var danger := Vector3.INF
			if c and absf(c.speed) > 3 and d < 9: danger = c.global_position
			if danger != Vector3.INF: var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); var o := (global_position - danger) * Vector3(1, 0, 1); var s := o.dot(f.cross(Vector3.UP)); if absf(s) < 1.9 + half: goal = global_position + f.cross(Vector3.UP) * (1 if s >= 0 else -1) * 2.5; want = maxf(4.0, top); act = ""; wait = 0
			if want == 0 and wait <= 0:
				if fond > 0 and d < 14: goal = pp; want = clampf((d - 1.3) * 1.6, 0, 5.0) if d > 1.5 else 0.0; act = "" if want > 0 else ("sit" if kind in ["dog", "cat"] else "")
				elif goal == Vector3.INF or (goal - global_position).length() < 0.6 or _stuck > 1.5:
					goal = Vector3.INF; _stuck = 0; var r := randf(); if r < 0.45: goal = home + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)); act = ""
					else: act = ({"cow": ["lie", "graze", "", "lie"], "goat": ["graze", "graze", "", "lie"], "dog": ["lie", "sit", "", "lie"], "cat": ["sit", "lie", "sit", ""], "buffalo": ["graze", "lie", "", "graze"], "pig": ["graze", "graze", "lie", ""], "monkey": ["sit", "sit", "eat", ""], "hen": ["graze", "graze", "", "graze"], "crow": ["graze", "", "graze", ""], "peacock": ["graze", "", "graze", ""], "leopard": ["", "sit", "", "lie"]}.get(kind, ["graze", "", "graze", "lie"]) as Array)[randi() % 4]; wait = randf_range(5, 16)
				else: want = {"cow": 0.75, "goat": 0.9, "cat": 0.8}.get(kind, 1.2)
			if _say < 0: _say = randf_range(18, 60); if d < 30 and randf() < 0.5: voice()
		rig.wag = move_toward(rig.wag, (1.0 if happy > 0 or own.size() > 0 and d < 4 else (0.4 if trust > 0.3 else 0.0)) * float(kind == "dog"), dt * 2)
		_go(want, dt); var t := angle_difference(rotation.y, atan2(gap.x, gap.z)) if d < 6 and v < 1.0 else 0.0; _look = lerpf(_look, clampf(t, -1.1, 1.1) if absf(t) < 1.9 else 0.0, 1 - exp(-4 * dt)); rig.turn = _look; rig.nod = lerpf(rig.nod, clampf((global_position.y + rig.k.look - pp.y - 1.5) / maxf(d, 1.0), -0.6, 0.3) if d < 5 and v < 1.0 and act != "eat" and act != "graze" else 0.0, 0.08)
		rig.act = act if v < 0.3 else ""; rig.speed = v; if d < 70: rig.animate(dt)
	var _rest := 0.0
	const MEAN := {"dog": 0.03, "monkey": 0.12, "buffalo": 0.05, "leopard": 0.8, "elephant": 0.05, "cow": 0.012}
	const BITE := {"dog": 9.0, "monkey": 5.0, "buffalo": 24.0, "leopard": 22.0, "elephant": 45.0, "cow": 18.0}
	var angry := 0.0; var _scared := 0.0; var _bite := 0.0; var hp := 60.0
	## Sometimes an animal has had enough: running at it, holding food near a monkey, or a leopard at night.
	func _temper(p: Player, d: float) -> void:
		if d > (26.0 if kind == "leopard" else 7.0) or trust > 0.4 or fond > 0 or p.vehicle or p.air or mgr.main.life.room or not Settings.v.get("attacks", true): return
		var c: float = MEAN[kind] * (4.0 if p.pace() > 4.5 else 1.0) * (3.0 if kind == "monkey" and GameState.bag.keys().any(func(q): return Goods.info(q).get("slot", "") == "food") else 1.0); if randf() < c: angry = 7.0; voice()
	## Beaten or shot: small ones run, big ones turn on you.
	func hurt(p: Player, dmg: float) -> void:
		hp -= dmg; voice(); trust = 0.0; if own.size() > 0: own.love = maxf(0, own.love - 0.3)
		if hp <= 0: act = "lie"; angry = 0; wait = 40.0; stay = true; return
		if kind in ["buffalo", "leopard", "elephant", "cow"] or kind == "dog" and randf() < 0.4: angry = 9.0
		else: goal = global_position + (global_position - p.global_position).normalized() * 20; _scared = 3.0
	func _attack(dt: float, p: Player, d: float) -> bool:
		angry -= dt; _bite -= dt; act = ""; if p.vehicle or p.air or d > 34 or mgr.main.life.room: angry = 0; return false
		goal = p.global_position; _go({"leopard": 7.2, "dog": 5.6, "monkey": 4.4, "buffalo": 5.4, "elephant": 5.0, "cow": 3.4}.get(kind, 4.0), dt); rig.speed = v; rig.wag = 0; rig.animate(dt)
		if d < half + 0.75 and _bite <= 0:
			_bite = 1.3; voice(); if kind == "monkey": for q in GameState.bag.keys(): if Goods.info(q).get("slot", "") == "food": Goods.take(q); GameState.toast.emit("Thief!", "The monkey took your %s." % String(Goods.info(q).n).to_lower()); angry = 0; goal = global_position * 2 - p.global_position; _scared = 3.0; return true
			p.damage_quick(BITE.get(kind, 3.0), global_position); GameState.toast.emit({"dog": "Bitten!", "leopard": "A leopard!", "buffalo": "Thrown by the horns", "elephant": "The elephant charges", "cow": "She did not like that"}.get(kind, "Ouch"), "Get into a vehicle, a house, or stand still with your arms up." if angry > 2 else "It lets go.")
			if kind in ["buffalo", "elephant"]: p.tumble((p.global_position - global_position).normalized() * 5.0 + Vector3.UP * 3.0)
			angry -= 2.5
		return angry > 0
	func _idle(dt: float) -> void: _rest += dt; act = "" if _rest < 1.5 else ("sit" if _rest < 14 or kind == "goat" else "lie"); if kind == "goat" and _rest > 4: act = "graze"
	func _go(want: float, dt: float) -> void:
		v = move_toward(v, want, dt * (9.0 if want < v else 6.0)); if want > 0.3: _rest = 0.0
		if v < 0.05 or goal == Vector3.INF and v < 0.3: _ground(dt); return
		var to := (goal - global_position) * Vector3(1, 0, 1); var dir := atan2(to.x, to.z) if to.length() > 0.2 else rotation.y
		if _n % 5 == 0:
			_steer = 0.0; var sp := get_world_3d().direct_space_state; var from := global_position + Vector3.UP * minf(rig.k.look * 0.6, 0.6)
			for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]: var f := Vector3(sin(dir + a), 0, cos(dir + a)); if sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + f * (0.6 + v * 0.25 + half * 0.5), 24)).is_empty() and Sea.wade(global_position + f) < 0.35: _steer = a; break
			else: _steer = PI
		rotation.y = lerp_angle(rotation.y, dir + _steer, 1 - exp(-(9.0 if v > 2 else 5.0) * dt)); var was := global_position; global_position += Vector3(sin(rotation.y), 0, cos(rotation.y)) * v * dt; global_position = World.clamp_pos(global_position)
		_stuck = _stuck + dt if _steer != 0.0 or was.distance_to(global_position) < v * dt * 0.4 else maxf(0, _stuck - dt); _ground(dt)
	var _steer := 0.0
	func _ground(dt: float) -> void:
		if _n % 2 == 0 or v > 2: var g := World.surface(global_position, 0.9, 5.0); _y = g if g != INF else _y
		global_position.y = move_toward(global_position.y, _y, dt * (2.0 + v)) if absf(_y - global_position.y) < 3 else _y
	## On your shoulder when you are calm, in the air behind you when you run. Wild ones circle and land.
	func _bird(dt: float, p: Player, d: float) -> void:
		var to: Vector3; var perch := false; _say -= dt
		if own.size() > 0:
			var b := Basis(Vector3.UP, p.heading); perch = p.pace() < 4.2 and not stay; to = p.global_position + b * (Vector3(0.17, 1.43, -0.02) if perch else Vector3(0.7, 2.3 + 0.2 * sin(_n * 0.05), -0.6)); if d > 40: global_position = to + Vector3.UP * 3
			if _say < 0 and d < 5: _say = randf_range(22, 50); voice(); _speak(p)
		else:
			if trust > 0.5 and d < 25: to = p.global_position + Vector3(0.9, 0.05, 0.9); perch = true
			else:
				if goal == Vector3.INF or wait <= 0 and goal.distance_to(global_position) < 0.5 and randf() < dt * 0.12: goal = home + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12)); goal.y = World.ground(goal) + 0.02
				if d < 2.2 and p.pace() > 2.5: goal = home + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)); goal.y = World.ground(goal) + 0.02
				to = goal; perch = true
			to.y = maxf(to.y, World.ground(to) + 0.02)
		var off := to - global_position; var L := off.length()
		if perch and L < 0.12 + p.pace() * 0.05: global_position = to if own.size() > 0 else global_position.lerp(to, 0.2); act = ""; v = 0; rotation.y = lerp_angle(rotation.y, p.heading if own.size() > 0 else rotation.y, 0.3)
		else: act = "fly"; v = move_toward(v, clampf(L * 2.6, 1.2, 11.0), dt * 14); var arc := Vector3.UP * minf(L * 0.35, 1.6) * float(Vector2(off.x, off.z).length() > 1.2); global_position += (off + arc).normalized() * minf(v * dt, L); if Vector2(off.x, off.z).length() > 0.1: rotation.y = lerp_angle(rotation.y, atan2(off.x, off.z), 1 - exp(-7 * dt))
		rig.act = act if act == "fly" else ("eat" if wait > 0 and act == "eat" else ""); rig.speed = v; rig.animate(dt)
	func _speak(p: Player) -> void:
		var w := World.place_name(p.global_position); var o := ["Chai! Chai!", "Rrraja!", "Hungry! Hungry!", w + "!", w + "! " + w + "!"]; if not _bubble: _bubble = Bubble.on(self, 0.32)
		_bubble.put(o[randi() % o.size()], 3.0)
