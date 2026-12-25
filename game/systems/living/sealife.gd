class_name SeaLife extends Node3D
## Fish near you in the sea, in rivers and lakes. Catch them by hand while you swim, with a net from a boat or the shore, or with the rod.
## On the sand you can grill your catch, or spread a cloth: people walk up, look into the eyes of the fish, and buy.
const KINDS := [["Sardines", 60, 0.16, Color(0.62, 0.70, 0.76)], ["Mackerel", 110, 0.26, Color(0.28, 0.46, 0.50)], ["Pomfret", 380, 0.30, Color(0.74, 0.76, 0.80)], ["Red snapper", 450, 0.36, Color(0.78, 0.30, 0.24)], ["Seer fish", 620, 0.62, Color(0.46, 0.54, 0.62)], ["Tilapia", 90, 0.24, Color(0.40, 0.42, 0.36)]]
const N := 21
var main: Node
var fish: Array = []             # [node, kind, heading, speed, depth under the surface, jump 0..1 or -1]
var _t := 0.0
var _miss := 0.0
var _show := false
var stall := {}                  # {at, node, folk, next, sold}
## The catch lies in the bag, one thing for each kind. As a list: [name, price, id], one row for each fish.
const IDS := {"Sardines": "f_sard", "Mackerel": "f_mack", "Pomfret": "f_pomf", "Red snapper": "f_snap", "Seer fish": "f_seer", "Tilapia": "f_tila", "Squid": "f_squid", "Tiger prawns": "f_prawn"}
static func stow() -> void:      # games saved before 0.14 kept the fish outside the bag
	if GameState.more.has("fish"): for q in GameState.more.fish: Goods.give(IDS.get(q[0], "f_sard"))
	GameState.more.erase("fish")
static func catch_() -> Array:
	stow(); var o := []; for n in IDS: for i in Goods.count(IDS[n]): o.append([n, int(Goods.info(IDS[n]).p), IDS[n]])
	return o
static func _mesh(k: int, dark := 0.0) -> ArrayMesh:
	var q: Array = KINDS[k]; var l: float = q[2]; var c: Color = (q[3] as Color).darkened(dark); var b := MeshBuilder.new(); var tall := 0.62 if q[0] in ["Pomfret", "Tilapia", "Red snapper"] else 0.34
	b.xf = Transform3D(Basis(Vector3(0.42, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO)      # the lathe's axis lies along z
	b.xf = Transform3D(Basis(Vector3(0.45, 0, 0), Vector3(0, 0, 1), Vector3(0, tall / 0.34, 0)), Vector3(0, 0, -l / 2)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.02 * l, 0), Vector2(0.10 * l, 0.18 * l), Vector2(0.17 * l, 0.5 * l), Vector2(0.14 * l, 0.78 * l), Vector2(0.0, l)], 12, c); b.xf = Transform3D()
	var d := c.darkened(0.35); for s in [1.0, -1.0]: b.quad("gloss", Vector3(0.002 * s, 0, -l * 0.46), Vector3(0.002 * s, l * 0.17, -l * 0.72), Vector3(0.002 * s, 0, -l * 0.60), Vector3(0.002 * s, -l * 0.17, -l * 0.72), d); b.quad("gloss", Vector3(-0.002 * s, -l * 0.17, -l * 0.72), Vector3(-0.002 * s, 0, -l * 0.60), Vector3(-0.002 * s, l * 0.17, -l * 0.72), Vector3(-0.002 * s, 0, -l * 0.46), d)
	b.box("gloss", Vector3(0, l * tall * 0.27, l * 0.02), Vector3(l * 0.07, l * 0.05, l * 0.62), Color(0.07, 0.12, 0.16), "fblrt")      # the dark back that you see from above
	for s in [1.0, -1.0]: b.box("gloss", Vector3(s * l * 0.062, l * 0.03, l * 0.36), Vector3(0.008, l * 0.05, l * 0.05), Color(0.05, 0.05, 0.05), "lr")
	return b.commit()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var M := []; for k in KINDS.size(): M.append(_mesh(k, 0.72))      # the water makes everything pale
	for i in N: var k := [0, 1, 2, 5, 3, 4, 0][i / 3] as int; var m := MeshInstance3D.new(); m.mesh = M[k]; m.scale = Vector3.ONE * 1.8; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 60; m.hide(); add_child(m); fish.append([m, k, randf() * TAU, 0.5, 0.25, -1.0])
func wet(p: Vector3) -> float: return Sea.height(p) - World.ground(p)
## Metres from p to water that is deep enough to stand in, up to far; INF when there is none. (Sea.shore knows distances only out at sea.)
static func edge(p: Vector3, far := 40.0) -> float:
	if Sea.kind <= 0: return INF
	var r := 0.0
	while r <= far:
		for i in 1 if r == 0.0 else 12: if Sea.depth(p + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * r) > 0.3: return r
		r += 4.0
	return INF
func _put(f: Array) -> bool:
	var p: Vector3 = main.player.global_position; var at := fish.find(f); var mate: Array = fish[at - at % 3]
	if at % 3 > 0 and mate[0].visible:      # three of a kind keep together
		var q: Vector3 = mate[0].global_position + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9)); if wet(q) > 0.45: f[0].global_position = Vector3(q.x, Sea.height(q) - 0.3, q.z); f[2] = mate[2]; f[4] = randf_range(0.05, 0.16); f[5] = -1.0; f[0].show(); return true
	for i in 6:
		var a := randf() * TAU; var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(2.5, 11); if wet(q) < 0.55: continue
		f[0].global_position = Vector3(q.x, Sea.height(q) - 0.3, q.z); f[2] = randf() * TAU; f[4] = randf_range(0.05, 0.18); f[5] = -1.0; f[0].show(); return true
	f[0].hide(); return false
func _process(dt: float) -> void:
	_miss = maxf(0, _miss - dt); if stall.size() > 0: _sell_step(dt)
	_t -= dt; var P: Player = main.player
	if _t <= 0:
		_t = 0.7; _show = main.state == main.PLAY and World.P != null and main.life.room == null and not main.fly.on and _water_near(P.global_position)
		for f in fish:
			if not _show: f[0].hide()
			elif not f[0].visible or f[0].global_position.distance_to(P.global_position) > 17: _put(f)
	if not _show: return
	var p := P.global_position; var i := 0
	for f in fish:
		i += 1; var n: Node3D = f[0]; if not n.visible: continue
		var q := n.global_position; var away := (q - p) * Vector3(1, 0, 1); var d := away.length(); var want := 0.5 + 0.3 * sin(i * 1.7)
		if d < 1.5 and P.pace() > 1.4: f[2] = lerp_angle(f[2], atan2(away.x, away.z), 1 - exp(-3 * dt)); want = 1.5
		else: f[2] += sin(Time.get_ticks_msec() * 0.0006 + i * 2.1) * dt * 0.8
		if (i - 1) % 3 > 0 and fish[i - 1 - (i - 1) % 3][0].visible: var lead: Vector3 = fish[i - 1 - (i - 1) % 3][0].global_position - q; f[2] = lerp_angle(f[2], atan2(lead.x, lead.z) if lead.length() > 1.6 else float(fish[i - 1 - (i - 1) % 3][2]), 1 - exp(-1.2 * dt)); want = 0.9 if lead.length() > 1.6 else want
		f[3] = move_toward(f[3], want, dt * 3); var dir := Vector3(sin(f[2]), 0, cos(f[2])); var to := q + dir * float(f[3]) * dt; if wet(to + dir * 0.6) < 0.4: f[2] += PI * 0.7 * dt * 6; to = q
		var y := Sea.height(to) - minf(f[4], maxf(0.05, wet(to) - 0.12)); var tilt := 0.0
		if f[5] < 0 and d > 3 and d < 26 and randf() < dt * 0.035 and wet(to) > 0.8: f[5] = 0.0; f[3] = 2.6
		if f[5] >= 0: f[5] += dt * 1.3; var k: float = f[5]; y = Sea.height(to) - 0.2 + sin(k * PI) * 0.85; tilt = -cos(k * PI) * 0.9; if k >= 1: f[5] = -1.0; if d < 18: Sfx.at("splash", to, -16, 1.5)
		n.global_position = Vector3(to.x, y, to.z); n.rotation = Vector3(tilt, f[2] + sin(Time.get_ticks_msec() * 0.012 * float(f[3]) + i) * 0.16, 0)
func _water_near(p: Vector3) -> bool:
	if Sea.kind <= 0: return false
	return edge(p, 20.0) < INF
## The nearest flat place at the water's edge around p, or INF.
static func beach(p: Vector3) -> Vector3:
	var P := World.P; if Sea.kind <= 0: return Vector3.INF
	for ring in range(1, 160):
		var r := ring * 12.0
		for i in 48:
			var a := i * TAU / 48; var q := p + Vector3(cos(a), 0, sin(a)) * r; if maxf(absf(q.x), absf(q.z)) > P.R - 60: continue
			var h := P.height(q.x, q.z); if h < -0.25 and h > -0.75 and Sea.field(q).y > 0.25 and absf(h - P.height(q.x + 3, q.z + 3)) < 1.0: return Vector3(q.x, h, q.z)
	return Vector3.INF
func closest() -> Array:
	var b := []; var bd := 1.7; for f in fish: if f[0].visible: var d: float = f[0].global_position.distance_to(main.player.global_position + Vector3.UP * 0.7); if d < bd: bd = d; b = f
	return b
## What E does at the water: {} or a label with something to call.
func offer() -> Dictionary:
	var P: Player = main.player; if not _show: return {}
	var w := Sea.height(P.global_position) - P.global_position.y
	if w > 0.35:
		if _miss > 0: return {}
		var f := closest(); return {"label": "Catch the %s" % KINDS[f[1]][0].to_lower().trim_suffix("s"), "call": grab.bind(f)} if f.size() > 0 else ({"label": "Throw the net", "call": net} if Goods.count("net") > 0 else {})
	if stall.size() > 0: return {"label": "Pack up the fish", "call": pack}
	if P.pace() > 0.4: return {}
	if catch_().size() > 0 and _near_beach(P.global_position): return {"label": "Your catch: %d fish" % catch_().size(), "call": menu}
	if Goods.count("net") > 0 and wet(P.global_position + _ahead(5)) > 0.4: return {"label": "Throw the net", "call": net}
	return {}
var _bt := 0
var _bv := false
func _near_beach(p: Vector3) -> bool:      # asked every frame, looked up twice a second
	if Time.get_ticks_msec() > _bt: _bt = Time.get_ticks_msec() + 500; _bv = edge(p, 40.0) < INF
	return _bv
func _ahead(d: float) -> Vector3: var h: float = main.player.heading; return Vector3(sin(h), 0, cos(h)) * d
## The first thing of your catch, for the kitchen.
static func first() -> String:
	stow(); for id in GameState.bag: if Goods.info(id).get("slot", "") == "catch": return id
	return ""
func add(k: int) -> void: Goods.give(IDS[KINDS[k][0]]); GameState.count("fish")
func grab(f: Array) -> void:
	_miss = 1.4; main.player.rig.act = "splash"; Sfx.play("splash", -8, 1.3); get_tree().create_timer(0.6).timeout.connect(func(): if main.player.rig.act == "splash": main.player.rig.act = "")
	if randf() < 0.55 - 0.12 * float(KINDS[f[1]][2] > 0.35): add(f[1]); f[0].hide(); GameState.toast.emit("Got it! " + KINDS[f[1]][0], "In your bag. ₹%d at the market, or grill it on the sand." % KINDS[f[1]][1])
	else: f[3] = 4.0; f[2] = randf() * TAU; GameState.toast.emit("It slips away", "Come from behind, slowly.")
func net() -> void:
	var P: Player = main.player; if wet(P.global_position + _ahead(5)) < 0.4 and wet(P.global_position) < 0.4: GameState.toast.emit("No water there", "Face the sea."); return
	main.life._do("cast", 3.5, _netted, Vector3.INF, INF, "Throwing the net")
func _netted() -> void:
		var n := randi_range(0, 4); for i in n: add(randi() % KINDS.size())
		GameState.energy = maxf(0, GameState.energy - 0.02); GameState.toast.emit("The net comes in", "Only seaweed this time." if n == 0 else "%d fish! You carry %d now." % [n, catch_().size()])
func menu() -> void:
	var L := catch_(); var v := 0; for q in L: v += int(q[1])
	main.life.ask("Your catch", "%d fish, about ₹%d at the market. The sand is warm, the wind is good." % [L.size(), v], [["Make a fire and grill one", grill], ["Spread a cloth and sell here", sell], ["Let one swim again", func(): Goods.take(L[-1][2]); Deeds.add(1); GameState.toast.emit("Swim!", "It looks back once. Maybe.")], ["Close", main.life.close]])
## Over a small fire: fish and meat, on the sand, in the forest, on any free ground.
func grill(id := "") -> void:
	var L := catch_(); if id == "" and L.is_empty(): return
	if id == "": id = L[0][2]
	var P: Player = main.player; if main.life.room or P.vehicle or Sea.wade(P.global_position) > 0.2 or World.P.on_road(P.global_position, 0.5): GameState.toast.emit(Goods.info(id).n, "Grill it over a fire outside, away from the road, cook it at home, or sell it at a fish or meat shop."); return
	Goods.take(id); var meat: bool = Goods.info(id).has("meat"); var q := [String(Goods.info(id).n).get_slice(",", 0)]; var n := Node3D.new(); add_child(n); var at: Vector3 = main.player.global_position + _ahead(0.9); at.y = World.ground(at); n.global_position = at; var b := MeshBuilder.new()
	for i in 6: b.xf = Transform3D(Basis(Vector3.UP, i * TAU / 6) * Basis(Vector3.RIGHT, 1.15), Vector3(0, 0.05, 0)); b.lathe("wood", Vector3.ZERO, [Vector2(0.03, 0), Vector2(0.025, 0.42)], 6, Color(0.30, 0.19, 0.11))
	b.xf = Transform3D(); b.lathe("bulb", Vector3(0, 0.02, 0), [Vector2(0.16, 0), Vector2(0.11, 0.16), Vector2(0.03, 0.34), Vector2(0, 0.42)], 9, Color(1.0, 0.52, 0.12)); var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); var f := MeshInstance3D.new(); f.mesh = _mesh(1) if not meat else _joint(); f.position = Vector3(0, 0.46, 0); f.rotation = Vector3(0, 0.6, PI / 2); n.add_child(f); var l := OmniLight3D.new(); l.light_color = Color(1, 0.6, 0.25); l.omni_range = 5; l.position.y = 0.5; n.add_child(l)
	main.life._do("kneel", 6.0, func(): n.queue_free(); main.play.bite("plate", "Grilled " + String(q[0]).to_lower(), "Salt, chilli, smoke. The best plate in town has no plate."); main.life.eat(0.55, 30); Seen.add("food", "Grilled " + String(q[0]).to_lower()), Vector3.INF, INF, "Grilling over the fire")
static func _joint() -> ArrayMesh: var b := MeshBuilder.new(); b.lathe("gloss", Vector3(0, -0.13, 0), [Vector2(0, 0), Vector2(0.05, 0.02), Vector2(0.08, 0.10), Vector2(0.065, 0.19), Vector2(0.02, 0.26), Vector2(0, 0.27)], 9, Color(0.42, 0.20, 0.10)); b.lathe("paint", Vector3(0, 0.12, 0), [Vector2(0.014, 0), Vector2(0.014, 0.14), Vector2(0.024, 0.16), Vector2(0, 0.18)], 6, Color(0.92, 0.88, 0.78)); return b.commit()
# --- selling on the sand ------------------------------------------------------------------
const SAY := ["Is it from today? Show me the eyes.", "How much? My mother will cook it in tamarind.", "This one! No, the one below. No, this one.", "Fresh! I saw you come out of the water.", "Two kilos of love and one fish, please.", "Give me a good price, I live just there."]
func sell() -> void:
	if catch_().is_empty(): return
	var n := Node3D.new(); add_child(n); var at: Vector3 = main.player.global_position + _ahead(1.1); at.y = World.ground(at) + 0.02; n.global_position = at; n.rotation.y = main.player.heading; var b := MeshBuilder.new(); b.box("cloth", Vector3.ZERO, Vector3(1.5, 0.02, 0.9), Color(0.16, 0.34, 0.56), "fblrt"); var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); stall = {"at": main.player.global_position, "node": n, "folk": [], "next": 1.5, "sum": 0, "n": 0, "show": []}; _lay(); GameState.toast.emit("Meen! Meen!", "Stay here. People come and look.")
func _lay() -> void:
	for q in stall.show: q.queue_free()
	stall.show = []; var i := 0
	for c in catch_().slice(0, 10):
		var k := 0; for j in KINDS.size(): if KINDS[j][0] == c[0]: k = j
		var f := MeshInstance3D.new(); f.mesh = _mesh(k); f.position = Vector3(-0.6 + (i % 5) * 0.3, 0.05, -0.2 + int(i / 5) * 0.4); f.rotation = Vector3(0, 0.15 * sin(i * 2.0), PI / 2); stall.node.add_child(f); stall.show.append(f); i += 1
func _sell_step(dt: float) -> void:
	var P: Player = main.player
	if not is_instance_valid(stall.node) or P.global_position.distance_to(stall.at) > 5.0 or P.vehicle or main.life.room: pack(); return
	stall.next -= dt
	if stall.next <= 0 and stall.folk.size() < 3 and catch_().size() > stall.folk.filter(func(g): return g.st < 2).size():
		stall.next = randf_range(2.5, 6.0); var a := randf() * TAU; var from: Vector3 = stall.at + Vector3(cos(a), 0, sin(a)) * 11.0; if wet(from) > 0.2: from = stall.at + (stall.at - from).normalized() * 11.0
		if wet(from) > 0.2: return
		var look: String = ["man_shirt", "woman_sari", "man_veshti", "woman_kurta", "man_tee", "woman_elder"].pick_random(); var t := {"skin": Npc.SKINS[randi() % Npc.SKINS.size()]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k].pick_random()
		var r := CharacterRig.make(look, t); add_child(r); r.global_position = Vector3(from.x, World.ground(from), from.z); stall.folk.append({"r": r, "st": 0, "t": 0.0, "from": from, "side": randf_range(-0.6, 0.6)})
	for g in stall.folk.duplicate():
		var r: CharacterRig = g.r; var goal: Vector3 = stall.node.global_position + stall.node.global_basis * Vector3(g.side, 0, 1.0) if g.st < 2 else g.from; var w: Vector3 = (goal - r.global_position) * Vector3(1, 0, 1)
		if w.length() > 0.15 and g.st != 1: var s := w.limit_length(1.5 * dt); r.global_position += s; r.global_position.y = World.ground(r.global_position); r.rotation.y = lerp_angle(r.rotation.y, atan2(w.x, w.z), 1 - exp(-7 * dt)); r.speed = 1.5; r.act = "" if g.st == 0 else "hold"
		elif g.st == 0: g.st = 1; g.t = 2.6; r.speed = 0; r.act = "point"; GameState.toast.emit("Customer", SAY.pick_random())
		elif g.st == 1:
			g.t -= dt; r.speed = 0; var to: Vector3 = P.global_position - r.global_position; r.rotation.y = lerp_angle(r.rotation.y, atan2(to.x, to.z), 1 - exp(-5 * dt)); if g.t > 0: r.animate(dt); continue
			g.st = 2; var L := catch_(); if L.size() > 0: var i := randi() % L.size(); var q: Array = L[i]; Goods.take(q[2]); var c := int(int(q[1]) * randf_range(1.0, 1.25)); GameState.coins += c; stall.sum += c; stall.n += 1; Sfx.play("coin", -4); main.life.note("Fish sold", c); GameState.count("fishsell"); GameState.toast.emit(q[0] + " sold", "₹%d" % c); _lay()
		else: r.queue_free(); stall.folk.erase(g); continue
		r.animate(dt)
	if catch_().is_empty() and stall.folk.is_empty(): pack()
func pack() -> void:
	if stall.is_empty(): return
	if is_instance_valid(stall.node): stall.node.queue_free()
	for g in stall.folk: g.r.queue_free()
	if stall.n > 0: GameState.toast.emit("Sold on the sand", "%d fish, ₹%d." % [stall.n, stall.sum])
	stall = {}
