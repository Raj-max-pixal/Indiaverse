class_name Forest extends Node3D
## A day with the forest guard, from the camp of a hill town: count the elephants from a safe distance, take the snares away, stop the poacher.
const PAY := 900
var main: Node
var on := false
var herds: Array = []             # [node with animals, counted, how many]
var snares: Array = []            # Fair.Spot with the wire loop
var thief: Interior.Person = null
var log_: Array[String] = []
var _run := 0.0
var _legs := 0
var _call := false
var _warn := 0.0
var _spot_t := Fair.Spot.new()
func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_spot_t); _spot_t.f = _caught
## Only where there are hills: the guard stands at the camp.
static func hut(F: Fair, s: Fair.Site) -> void:
	if not hills(): return
	var g := F._man(s, -3.4, 3.6, 0.5, "man_formal", "akimbo", 0, {"top": Color(0.45, 0.42, 0.26), "bottom": Color(0.36, 0.34, 0.22)}); g.who = "Forest guard"
	F._spot(s, -3.0, 4.6, "Talk to the forest guard", F.main.forest.ask)
static func hills() -> bool:
	var P := World.P; var lo := INF; var hi := -INF; for x in range(-4, 5): for z in range(-4, 5): var y := P.height(x * P.R * 0.22, z * P.R * 0.22); lo = minf(lo, y); hi = maxf(hi, y)
	return hi - lo > 45.0
func ask() -> void:
	var L: Life = main.life; if on: L.ask("Forest guard", "Still something to do: %s." % left(), [["I am going", L.close], ["Stop for today", func(): L.close(); stop()]]); return
	if int(GameState.more.get("forest", -1)) == GameState.day: L.ask("Forest guard", "You did a day's work. Let the forest sleep now.", [["Good night", L.close]]); return
	L.ask("Forest guard", "I am one man for forty square kilometres. Today is the elephant count. And somebody lays wire snares. Will you come?", [["Yes · ₹%s for the day" % Store.money(PAY), start], ["What must I know?", func(): L.ask("Forest guard", "Elephants: thirty steps away, wind in your face. If the big one spreads the ears, go back slowly. Snares: open the loop, bring the wire. The man who lays them: do not hurt him. Catch him or call me.", [["I will do it", start], ["Another day", L.close]])], ["Another day", L.close]])
func left() -> String:
	var a := herds.filter(func(h): return not h[1]).size(); var b := snares.size(); var o := []; if a > 0: o.append("%d herds to count" % a)
	if b > 0: o.append("%d snares" % b)
	if thief: o.append("the poacher")
	return ", ".join(o) if o.size() > 0 else "nothing"
func _place(r: float, near_: float, far_: float, from: Vector3) -> Vector3:
	for i in 260:
		var a := randf() * TAU; var d := lerpf(near_, far_, randf()); var p := from + Vector3(cos(a), 0, sin(a)) * d; var P := World.P; if maxf(absf(p.x), absf(p.z)) > P.R - 40 or P.on_road(p, r + 5.0) or Arrive.inside(P, p) or main.fair._lake(p, r + 1.0): continue
		p.y = P.height(p.x, p.z); if P.corners_near(P.chunk_of(p), Vector2(p.x, p.z), r + 5.0) > 0 or absf(P.height(p.x + 3, p.z) - P.height(p.x - 3, p.z)) + absf(P.height(p.x, p.z + 3) - P.height(p.x, p.z - 3)) > 4.0: continue
		if herds.any(func(h): return h[0].global_position.distance_to(p) < 70) or snares.any(func(s): return s.global_position.distance_to(p) < 45): continue
		return p
	return Vector3.INF
func start() -> void:
	stop(); main.life.close(); var me: Vector3 = main.player.global_position; log_.clear(); on = true
	for i in 3:
		var p := _place(6.0, 90, 330, me); if p == Vector3.INF: continue
		var n := Node3D.new(); add_child(n); n.global_position = p; var c := 1 + randi() % 3; for k in c:
			var A := Animal.make("elephant", k % 2); n.add_child(A); var q := Vector3(k * 3.4 - 2, 0, (k % 2) * 2.6); q.y = World.P.height(p.x + q.x, p.z + q.z) - p.y; A.position = q; A.rotation.y = randf() * TAU; if k == 2: A.scale = Vector3.ONE * 0.5
		herds.append([n, false, c])
	for i in 3:
		var p := _place(1.5, 60, 260, me); if p == Vector3.INF: continue
		var s := Fair.Spot.new(); s.label = "Take the snare away"; add_child(s); s.global_position = p; s.f = _snare.bind(s); var m := MeshInstance3D.new(); var b := MeshBuilder.new(); for k in 14: var a0 := k * TAU / 14; b.box("metal", Vector3(cos(a0) * 0.22, 0.34 + sin(a0) * 0.22, 0), Vector3(0.05, 0.05, 0.012), Color(0.55, 0.50, 0.44), "fblrtd")
		b.box("wood", Vector3(0.32, 0.32, 0), Vector3(0.06, 0.64, 0.06), Color(0.40, 0.28, 0.17), "fblrt"); m.mesh = b.commit(); s.add_child(m); snares.append(s)
	GameState.toast.emit("Forest day", "The map leads you: first the nearest herd. Stay about thirty steps away."); _next_way()
func _next_way() -> void:
	var me: Vector3 = main.player.global_position; var best := Vector3.INF; var L: Array = herds.filter(func(h): return not h[1]).map(func(h): return [h[0].global_position, "Elephants"]) + snares.map(func(s): return [s.global_position, "Snare"]); var nm := ""
	for q in L: if best == Vector3.INF or me.distance_to(q[0]) < me.distance_to(best): best = q[0]; nm = q[1]
	if best != Vector3.INF: main.nav.go(best, nm)
func _snare(s: Fair.Spot) -> void: main.life._do("kneel", 3.0, _opened.bind(s), Vector3.INF, INF, "You open the wire")
func _opened(s: Fair.Spot) -> void:
	if not snares.has(s): return
	snares.erase(s); s.queue_free(); log_.append("snare"); Sfx.play("lock", -8); GameState.toast.emit("One loop less", "Tonight a deer walks here and knows nothing of it."); if snares.is_empty() and thief == null: _poacher()
	_after()
func _poacher() -> void:
	var P: Player = main.player; var at := Vector3.INF; for i in 40: var a := randf() * TAU; var q := P.global_position + Vector3(cos(a), 0, sin(a)) * 16.0; if not Arrive.inside(World.P, q) and not main.fair._lake(q, 1.0): at = q; break
	if at == Vector3.INF: log_.append("gone"); return
	thief = Interior.Person.new(); thief.rig = CharacterRig.make("man_tee", {"top": Color(0.20, 0.22, 0.18), "bottom": Color(0.25, 0.22, 0.18), "skin": Npc.SKINS[2]}); thief.add_child(thief.rig); add_child(thief); at.y = World.P.height(at.x, at.z); thief.global_position = at; _run = 45.0; _legs = 0; _call = false; GameState.toast.emit("Somebody runs!", "The man with the wire. Catch him, without hurting him.")
func _caught() -> void:
	if thief == null: return
	thief.go = Vector3.INF; _run = 0.0; main.life.ask("The man with the wire", "Don't hit me! They pay two hundred for a deer. My field gave nothing this year.", [["Come, the guard decides", _hand.bind(false)], ["Give me the wire. There is work at the tree nursery.", _hand.bind(true)]])
func _hand(kind_: bool) -> void:
	main.life.close(); log_.append("poacher"); if thief: thief.queue_free(); thief = null
	Deeds.add(3 if kind_ else 2); GameState.toast.emit("He goes with you" if not kind_ else "He puts the wire down", "The guard writes a page about it." if not kind_ else "On Monday he plants trees. The guard knows, and says nothing."); _after()
func _after() -> void:
	if not on: return
	if herds.all(func(h): return h[1]) and snares.is_empty() and thief == null and ("poacher" in log_ or "gone" in log_): _done()
	else: _next_way()
func _done() -> void:
	var n := 0; for h in herds: n += int(h[2])
	GameState.more["forest"] = GameState.day; GameState.coins += PAY; main.life.note("Forest guard's helper", PAY); GameState.count("forest"); Seen.add("animal", "elephant"); Sfx.play("complete", -6); GameState.toast.emit("The book is full", "%d elephants, all well. ₹%s, and a cup of tea from the flask." % [n, Store.money(PAY)]); stop()
func stop() -> void:
	on = false; for h in herds: h[0].queue_free()
	for s in snares: s.queue_free()
	if thief: thief.queue_free(); thief = null
	herds.clear(); snares.clear(); _spot_t.label = ""
func _process(dt: float) -> void:
	if not on or main.state != main.PLAY: return
	var me: Vector3 = main.player.global_position; _warn -= dt
	for h in herds:
		var d: float = h[0].global_position.distance_to(me); h[0].visible = d < 190
		if d < 34 and not h[1] and main.life.room == null: h[1] = true; log_.append("herd"); Sfx.at("elephant", h[0].global_position, -6); GameState.toast.emit("Counted: %d" % h[2], ["Alone. An old one, with one tusk.", "Two of them, throwing dust.", "Three, and one is small. It hides under its mother."][h[2] - 1]); _after()
		elif d < 9 and _warn <= 0 and not main.player.vehicle: _warn = 3.0; GameState.health -= 18; GameState.toast.emit("Too near!", "The big one spreads the ears. Go back slowly.")
		if not on: return
	_spot_t.label = ""; if thief == null: return
	var t := thief.global_position; t.y = World.P.height(t.x, t.z); thief.global_position = t; var gap := t.distance_to(me)
	if _run > 0:
		_run -= dt; thief.pace = 4.6 if _run > 30 else (3.6 if _run > 15 else 2.4)      # he gets tired
		if thief.go == Vector3.INF: _legs += 1; var w := (t - me); w.y = 0; var a := atan2(w.x, w.z); for i in 9: var q := t + Vector3(sin(a + i * 0.7 * (1 if i % 2 else -1)), 0, cos(a + i * 0.7 * (1 if i % 2 else -1))) * 11.0; if not Arrive.inside(World.P, q) and not main.fair._lake(q, 1.0): thief.go = thief.get_parent().to_local(q); break
		if gap > 70 or _run <= 0 and gap > 6: log_.append("gone"); thief.queue_free(); thief = null; GameState.toast.emit("He got away", "But his wire is in your bag, and the guard knows the shoes."); _after(); return
	if gap < 2.6: thief.go = Vector3.INF; _spot_t.global_position = t; _spot_t.label = "Stop him"
