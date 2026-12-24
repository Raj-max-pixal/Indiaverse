class_name Street extends Node3D
## Small life between people and things: shoppers who bargain at the fish market and carry it home, somebody who cuts into your talk,
## umbrellas in the rain, garden gates that swing when you push through, bottles and tins that roll away.
const BARGAIN := [["How much for the seer fish?", "Six hundred.", "Six hundred! For that small one? Four.", "Look at the eyes, it slept in the sea last night. Five fifty.", "Five hundred, and clean it.", "For you. Tomorrow you bring your neighbour."],
	["These sardines are from yesterday.", "Yesterday? They were swimming at five!", "Eighty for a kilo.", "A hundred and twenty.", "Hundred. My last word.", "Take, take. My children will eat rice only."],
	["Give me one kilo of prawns.", "Three sixty.", "At the harbour they ask three hundred.", "Then why did you walk here?", "Because you are honest. Three twenty.", "Ha! Done."]]
const CUT := {"siren": ["Wait... do you hear that siren?", "Let it pass first. Somebody needs help."], "rain": ["It is starting to rain! Quick, say it quickly.", "My clothes are on the line! Go on, go on."], "horn": ["What did you say? That horn!", "One day I will take away his horn."], "friend": ["Dei! Are you coming or not?", "Sorry to disturb. The bus is here!", "Tell your mother I said hello!"]}
var main: Node
var _deal := {}                       # {a, b, script, i, t}
var _t := 1.0
var _cut := 0.0
var _shut: Array = []                 # gates: [node, angle, speed, position]
var _cans: Array[RigidBody3D] = []
var _was_rain := 0.0
var stats := {"deals": 0, "cuts": 0, "umbrellas": 0, "cans": 0}
func clear() -> void:
	for g in _shut: g[0].queue_free()
	for c in _cans: if is_instance_valid(c): c.queue_free()
	_shut.clear(); _cans.clear(); _deal = {}
func arrive() -> void:
	clear(); if World.P == null: return
	for h in main.life.homes(): gate(Life.front(h, 2.4), h.yaw)

# --- a gate that swings: pushed by whoever walks or drives through, closed again by its spring -----------------------
func gate(p: Vector3, yaw: float) -> void:
	if World.P.on_road(p, -0.2): p -= Vector3(sin(yaw), 0, cos(yaw)) * 0.9
	p.y = World.ground(p + Vector3.UP); var root := Node3D.new(); add_child(root); root.global_transform = Transform3D(Basis(Vector3.UP, yaw), p); var b := MeshBuilder.new()
	for s in [-1, 1]: b.box("flat", Vector3(s * 0.80, 0.55, 0), Vector3(0.22, 1.1, 0.22), Color(0.78, 0.72, 0.60), "fblrt"); b.box("flat", Vector3(s * 0.80, 1.13, 0), Vector3(0.28, 0.07, 0.28), Color(0.55, 0.30, 0.20), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 90; root.add_child(m); var L := []
	for s in [-1, 1]:
		var w := Node3D.new(); w.position = Vector3(s * 0.68, 0, 0); root.add_child(w); var g := MeshBuilder.new(); for i in 5: g.box("rail", Vector3(-s * (0.06 + i * 0.13), 0.55, 0), Vector3(0.022, 0.85 + 0.05 * (i % 2), 0.022), Color(0.10, 0.22, 0.20), "fblrt")
		for y in [0.2, 0.9]: g.box("rail", Vector3(-s * 0.32, y, 0), Vector3(0.62, 0.035, 0.03), Color(0.10, 0.22, 0.20), "fblrtd")
		var q := MeshInstance3D.new(); q.mesh = g.commit(); q.visibility_range_end = 70; w.add_child(q); L.append([w, 0.0, 0.0, -s])
	for w in L: _shut.append([root if w == L[0] else w[0], w[1], w[2], p, w[0], w[3]])
func _swing(dt: float) -> void:
	var me: Vector3 = main.player.global_position; if _shut.is_empty(): return
	for g in _shut:
		if g[3].distance_squared_to(me) > 1600: continue
		var push := 0.0; var who: Array = [main.player.vehicle if main.player.vehicle else main.player]; for n in main.traffic.people: if n.global_position.distance_squared_to(g[3]) < 4.0: who.append(n)
		for w in who:
			var d: Vector3 = w.global_position - g[3]; d.y = 0; if d.length() > (1.1 if not w is Vehicle else 2.6): continue
			var z: float = d.dot(g[4].get_parent().global_basis.z.normalized()); var side: float = -signf(z) if absf(z) > 0.05 else 1.0; if absf(g[1]) > 0.3: side = signf(g[1]) * g[5]
			push = side * g[5] * (9.0 if not w is Vehicle else 30.0) * (1.0 - absf(g[1]) / 1.6)
		g[2] += (push - g[1] * 3.2 - g[2] * 1.5) * dt; g[1] = clampf(g[1] + g[2] * dt, -1.6, 1.6)      # spring and friction of an iron gate
		if absf(g[1]) >= 1.6: g[2] *= -0.3; Sfx.at("lock", g[3], -14, 0.7)
		g[4].rotation.y = g[1]

# --- tins and bottles near food stalls -------------------------------------------------------------------------------
func litter(p: Vector3) -> void:
	for c in _cans.duplicate(): if not is_instance_valid(c) or c.global_position.distance_to(p) > 70 or c.global_position.y < p.y - 30: _cans.erase(c); if is_instance_valid(c): c.queue_free()
	if _cans.size() >= 8: return
	for f in main.life.facilities():
		if not f.t in ["food", "tea", "bakery", "grocery", "burger", "pizza"]: continue
		var a := Life.front(f, 2.2); if a.distance_to(p) > 40 or _cans.any(func(c): return c.global_position.distance_to(a) < 3.0): continue
		can(a + Vector3(randf_range(-1.2, 1.2), 0.25, randf_range(-0.6, 0.6))); return
func can(p: Vector3) -> RigidBody3D:
	var glass := _cans.size() % 2 == 0; var c := RigidBody3D.new(); c.mass = 0.35 if glass else 0.06; c.collision_layer = 0; c.collision_mask = 1 | 16; c.angular_damp = 1.2; c.linear_damp = 0.25; var s := CollisionShape3D.new(); var y := CylinderShape3D.new(); y.radius = 0.035; y.height = 0.22 if glass else 0.12; s.shape = y; c.add_child(s); var b := MeshBuilder.new()
	if glass: b.lathe("gloss", Vector3(0, -0.11, 0), [Vector2(0, 0), Vector2(0.035, 0.002), Vector2(0.036, 0.13), Vector2(0.014, 0.17), Vector2(0.014, 0.21), Vector2(0, 0.215)], 10, Color(0.10, 0.32, 0.14))
	else: b.lathe("rail", Vector3(0, -0.06, 0), [Vector2(0, 0), Vector2(0.033, 0.002), Vector2(0.033, 0.118), Vector2(0, 0.12)], 10, Color(0.80, 0.12, 0.10))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 40; c.add_child(m); add_child(c); c.global_position = p; c.can_sleep = true; _cans.append(c); return c
func _kick() -> void:
	var who: Node3D = main.player.vehicle if main.player.vehicle else main.player; var v: Vector3 = main.player.velocity if main.player.vehicle == null else Vector3(sin(who.rotation.y), 0, cos(who.rotation.y)) * who.speed; if v.length() < 0.8: return
	for c in _cans: if is_instance_valid(c) and c.global_position.distance_to(who.global_position) < (0.55 if main.player.vehicle == null else 1.5) and c.linear_velocity.length() < 1.0:
		c.apply_central_impulse((v.limit_length(7) * randf_range(0.7, 1.1) + Vector3.UP * 1.1) * c.mass); c.apply_torque_impulse(Vector3(randf(), randf(), randf()) * c.mass * 0.02); stats.cans += 1; Sfx.at("hit", c.global_position, -16, 2.4)

# --- bargaining ----------------------------------------------------------------------------------------------------------
func bargain() -> bool:
	var s: Fair.Site = main.fair.site("fishmarket"); if s == null or not _deal.is_empty(): return false
	var sellers: Array = s.folk.filter(func(q): return is_instance_valid(q)); if sellers.is_empty(): return false
	var look: String = ["woman_sari", "man_veshti", "woman_kurta"][randi() % 3]; var t := {"skin": Npc.SKINS[randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][randi() % Npc.LOOKS[look][k].size()]
	var w := Interior.Person.new(); w.rig = CharacterRig.make(look, t); w.add_child(w.rig); w.pace = 1.2; w.player = null; s.add_child(w); var seller: Node3D = sellers[0]; var to: Vector3 = seller.position + Vector3(sin(seller.rotation.y), 0, cos(seller.rotation.y)) * 1.9; var away := (to * Vector3(1, 0, 1)).normalized() if Vector2(to.x, to.z).length() > 0.3 else Vector3.BACK
	w.position = to + away * 6.0; w.position.y = main.fair._y(s, w.position.x, w.position.z); w.go = to; _deal = {"a": w, "b": seller, "s": BARGAIN[randi() % BARGAIN.size()], "i": -1, "t": 7.0, "site": s, "away": away, "ba": Bubble.on(w, 2.0), "bb": Bubble.on(seller, 2.0)}; return true
func _deal_on(dt: float) -> void:
	if not is_instance_valid(_deal.a) or not is_instance_valid(_deal.b): _deal = {}; return
	var w: Interior.Person = _deal.a; w.position.y = main.fair._y(_deal.site, w.position.x, w.position.z); _deal.t -= dt; if _deal.t > 0: return
	_deal.i += 1; var i: int = _deal.i; if i < _deal.s.size():
		var mine := i % 2 == 0; var l: String = _deal.s[i]; (_deal.ba if mine else _deal.bb).put(l, 3.0); w.act = "argue" if mine else "fold"; w.yaw = atan2(_deal.b.position.x - w.position.x, _deal.b.position.z - w.position.z); w.rotation.y = w.yaw; _deal.t = 3.2
		if w.global_position.distance_to(main.player.global_position) < 16 and main.partner == null: Voice.say(l, 71 if mine else 40, mine, 1.0, true)
	elif i == _deal.s.size(): w.act = ""; w.rig.hold("bag"); main.trade.sold("seer"); stats.deals += 1; w.go = w.position + _deal.away * 26.0; _deal.t = 20.0      # pays, and walks home with the fish
	else: w.queue_free(); _deal = {}

# --- cutting in --------------------------------------------------------------------------------------------------------------
func cut(k: String) -> void:
	var n: Npc = main.partner; if n == null: return
	var L: Array = CUT[k]; var t: String = L[randi() % L.size()]; stats.cuts += 1; _cut = 14.0
	if k == "friend":
		var best: Npc = null; for o in main.traffic.people: if o != n and o.state != "down" and o.global_position.distance_to(n.global_position) < 14 and Reply.age(o.brain) > 17: best = o; break
		if best == null: return
		best.bark(t); n.rig.act = "look"; get_tree().create_timer(1.6, false).timeout.connect(func(): if main.partner == n: main._said("Sorry, that was %s. They never wait. You were saying?" % best.brain.name); n.rig.act = "talk")
	else: main._said(t); n.rig.act = "look"
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	visible = main.life.room == null; _swing(dt) if visible else null; if not _deal.is_empty(): _deal_on(dt)
	if visible: _kick()
	_cut -= dt; if main.partner and _cut <= 0:
		if main.force.units.any(func(u): return is_instance_valid(u) and not u.there and u.global_position.distance_to(main.player.global_position) < 60): cut("siren")
		elif Weather.rain > 0.15 and _was_rain <= 0.15: cut("rain")
		elif randf() < dt * 0.02: cut(["friend", "horn"][randi() % 2])
	_was_rain = Weather.rain; _t -= dt; if _t > 0: return
	_t = 1.0; if not visible: return
	var p: Vector3 = main.player.global_position; litter(p); var s: Fair.Site = main.fair.site("fishmarket"); if s and _deal.is_empty() and GameState.hour > 6 and GameState.hour < 13 and s.global_position.distance_to(p) < 45 and randf() < 0.25: bargain()
	for n in main.traffic.people:      # those with an umbrella open it, others hurry
		if n.brain.id % 5 < 3 and n.state in ["go", "commute", "act"] and n.rig._held_n in ["", "umbrella"]:
			if Weather.rain > 0.3 and n.rig._held_n == "": n.rig.hold("umbrella"); stats.umbrellas += 1
			elif Weather.rain < 0.1 and n.rig._held_n == "umbrella": n.rig.hold("")
