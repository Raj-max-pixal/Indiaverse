class_name Haul extends Node3D
## The night lorry: a load that must be there before sunrise, a road that makes you sleepy, and a dhaba with string beds half way.
const PAY := 2200
const LOADS := [["Tomatoes, four tonnes", 0.65], ["Bricks", 0.95], ["Idols for the festival, painted, still wet", 0.45], ["Cement", 1.0], ["Eggs. Yes, eggs", 0.35], ["Bananas for the morning market", 0.7]]      # what it is, how much a knock may cost before it counts
var main: Node
var boss: Fair.Site = null
var run := {}                      # {k: 0 to the dhaba, 1 to the end, t, lorry, hit, sleepy, load}
var dhaba: Node3D = null
var _fade := ColorRect.new()
var _spot := Fair.Spot.new()
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := CanvasLayer.new(); c.layer = 0; add_child(c); _fade.color = Color(0, 0, 0, 0); _fade.set_anchors_preset(Control.PRESET_FULL_RECT); _fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(_fade); add_child(_spot); _spot.f = _use
static func late() -> bool: return GameState.hour >= 19.0 or GameState.hour < 3.0
func open(P: Place) -> void:
	stop(); if is_instance_valid(boss): boss.queue_free()
	boss = null; if P.head.kind == "island": return
	var F: Fair = main.fair; var f: Array = P.head.facilities.filter(func(q): return q.t == "fuel"); var at: Vector3 = F.free_land(5.0, 60, 900)
	if f.size() > 0: for r in [16.0, 24.0, 34.0]: if at == Vector3.INF or at.distance_to(Vector3(f[0].p[0], at.y, f[0].p[2])) > r: var q := _near_fuel(f[0], r); if q != Vector3.INF: at = q; break
	if at == Vector3.INF: return
	F.taken.append([at, 5.0]); boss = Fair.Site.new(); boss.kind = "haul"; boss.r = 5.0; boss.fair = F; add_child(boss); boss.global_position = at
	var b := MeshBuilder.new(); for i in 7: var c := Vector3(-1.6 + (i % 4) * 0.8 + (0.4 if i > 3 else 0.0), 0, -1.4); c.y = F._y(boss, c.x, c.z) + (0.26 if i < 4 else 0.70); b.box("cloth", c, Vector3(0.74, 0.46, 0.55), Color(0.62, 0.52, 0.34) if i % 2 else Color(0.70, 0.60, 0.42), "fblrt")
	F._mesh(boss, b); F._sign(boss, "Lorry loads · nights", 2.6, -0.8, -0.3, 2.4); var g := F._man(boss, 0, 0.2, 0, "man_veshti", "hold"); F._voice(boss, g, "Who drives tonight? Who does not sleep?|The market opens at five. Not at six. At five!|Ropes tight, my friend, ropes tight."); F._spot(boss, 0, 1.3, "Ask for a night load", ask)
func _near_fuel(f: Dictionary, r: float) -> Vector3:
	for i in 14:
		var a := i * TAU / 14; var p := Vector3(f.p[0] + cos(a) * r, 0, f.p[2] + sin(a) * r); p.y = World.P.height(p.x, p.z); if not World.P.on_road(p, 3.0) and not Arrive.inside(World.P, p) and World.P.corners_near(World.P.chunk_of(p), Vector2(p.x, p.z), 5.0) == 0 and not main.fair._lake(p, 4.0): return p
	return Vector3.INF
func ask() -> void:
	var L: Life = main.life
	if run.size() > 0: L.ask("Load agent", "You are still here? The lorry is there, the road is there!", [["I am going", L.close], ["I cannot do it", func(): L.close(); _end(false, "He finds another driver. He does not greet you for a week.")]]); return
	if not late(): L.ask("Load agent", "Loads go at night, after seven. By day the big lorries stand and the drivers sleep.", [["I will come tonight", L.close]]); return
	if int(GameState.more.get("haul", -1)) == GameState.day: L.ask("Load agent", "One load a night. I want you alive tomorrow.", [["Good night", L.close]]); return
	var q: Array = LOADS[absi(hash([World.P.id, GameState.day])) % LOADS.size()]; L.ask("Load agent", "%s. There is a dhaba half way: eat, tea, close the eyes for a moment. Be careful with the load. ₹%s." % [q[0], Store.money(PAY)], [["Give me the key", start.bind(q)], ["Not tonight", L.close]])
func _node(from: Vector3, d: float, away := Vector3.INF) -> Vector3:
	var best := Vector3.INF; var bd := INF; for n in World.P.npos:
		var q: Vector3 = World.P.npos[n]; var e := absf(q.distance_to(from) - d) - (minf(q.distance_to(away), 500.0) * 0.5 if away != Vector3.INF else 0.0); if e < bd: bd = e; best = q
	return best
func start(q: Array) -> void:
	main.life.close(); var P: Player = main.player; if P.vehicle: P.leave_vehicle()
	var r := World.P.nearest(boss.global_position, 6, 3); if r[0] < 0: GameState.toast.emit("No road", "The lorry cannot get here."); return
	var at := World.P.along(r[0], r[1]); var v := Vehicle.make("lorry", Transform3D(Basis(Vector3.UP, atan2(at[1].x, at[1].z)), at[0] + Vector3.UP * 0.3), Color(0.80, 0.38, 0.05)); v.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(v); main.vehicles.append(v); P.enter_vehicle(v)
	var mid := _node(at[0], 650.0); run = {"k": 0, "t": 0.0, "lorry": v, "hit": 0.0, "sleepy": 0.25, "load": q, "from": at[0], "to": mid, "rest": false, "v": 0.0, "yawn": 8.0}; _build(mid); main.nav.go(run.to, "Dhaba"); GameState.toast.emit("Night load", "%s. First to the dhaba. Drive softly, and when the eyes get heavy: tea." % q[0])
## Away from petrol pumps, shop fronts, festival grounds and big buildings.
func _free(q: Vector3) -> bool:
	var H := World.P.head; if H.facilities.any(func(f): return Vector2(f.p[0] - q.x, f.p[2] - q.z).length() < (24.0 if f.t in ["fuel", "ev", "charge"] else 9.0)): return false
	if H.get("civic", []).any(func(b): return Vector2(b[0] - q.x, b[2] - q.z).length() < Vector2(b[5], b[6]).length() + 6.0) or H.get("landmarks", []).any(func(l): return Vector2(l.p[0] - q.x, l.p[2] - q.z).length() < 40.0): return false
	if main.civic.things.any(func(t): return Vector2(t.p.x - q.x, t.p.z - q.z).length() < 11.0): return false
	return not main.fair.sites.any(func(s): return s.position.distance_to(q) < s.r + 6.0) and not main.fair.taken.any(func(s): return s[0].distance_to(q) < s[1] + 6.0)
## A tin roof, string beds, a stove and a green tube light beside the road.
func _build(p: Vector3) -> void:
	if is_instance_valid(dhaba): dhaba.queue_free()
	dhaba = Node3D.new(); add_child(dhaba); var F: Fair = main.fair; var at := Vector3.INF; for d: float in [9.0, 13.0, 18.0, 26.0, 36.0, 48.0]:
		for i in 12:
			var a := i * TAU / 12; var q := p + Vector3(cos(a), 0, sin(a)) * d; if at == Vector3.INF and _free(q) and not World.P.on_road(q, 4.5) and not Arrive.inside(World.P, q) and World.P.corners_near(World.P.chunk_of(q), Vector2(q.x, q.z), 6.0) == 0 and not F._lake(q, 5.0): at = q
	if at == Vector3.INF: at = World.P.roadside(p, 5.0)
	at.y = World.P.height(at.x, at.z); dhaba.global_position = at; var to := p - at; dhaba.rotation.y = atan2(to.x, to.z); var b := MeshBuilder.new(); var tin := Color(0.46, 0.48, 0.50)
	var low := at.y; for x in [-3.0, 3.0]: for z in [-2.4, 1.6]: var g := dhaba.to_global(Vector3(x, 0, z)); low = minf(low, World.P.height(g.x, g.z))
	var sink := at.y - low + 0.2; b.box("plaster", Vector3(0, 0.06 - sink / 2, -0.4), Vector3(7.0, 0.12 + sink, 4.8), Color(0.50, 0.44, 0.36), "fblrt"); for x in [-3.2, 0.0, 3.2]: for z in [-2.5, 1.5]: b.box("wood", Vector3(x, 1.35, z), Vector3(0.10, 2.6, 0.10), Color(0.36, 0.25, 0.15), "fblr")
	b.box("metal", Vector3(0, 2.72, -0.5), Vector3(7.4, 0.05, 5.0), tin, "fblrtd"); b.box("plaster", Vector3(-2.2, 0.55, -2.0), Vector3(1.8, 0.86, 0.7), Color(0.52, 0.34, 0.22), "fblrt"); b.lathe("metal", Vector3(-2.5, 0.98, -2.0), [Vector2(0, 0), Vector2(0.30, 0.02), Vector2(0.36, 0.16), Vector2(0, 0.08)], 14, Color(0.10, 0.10, 0.10)); b.lathe("metal", Vector3(-1.7, 0.98, -2.0), [Vector2(0.17, 0), Vector2(0.17, 0.26), Vector2(0.0, 0.26)], 14, Color(0.70, 0.71, 0.73))
	for x in [0.9, 2.5]:      # string beds
		b.box("cloth", Vector3(x, 0.52, 0.0), Vector3(0.86, 0.04, 1.9), Color(0.84, 0.78, 0.62), "fblrtd"); for q in [[-0.44, 0.0, 0.07, 1.98], [0.44, 0.0, 0.07, 1.98], [0.0, -0.97, 0.94, 0.07], [0.0, 0.97, 0.94, 0.07]]: b.box("wood", Vector3(x + q[0], 0.52, q[1]), Vector3(q[2], 0.07, q[3]), Color(0.44, 0.27, 0.14), "fblrtd")
		for lx in [-0.44, 0.44]: for lz in [-0.95, 0.95]: b.box("wood", Vector3(x + lx, 0.33, lz), Vector3(0.07, 0.44, 0.07), Color(0.40, 0.24, 0.12), "fblr")
	b.box("bulb", Vector3(0, 2.60, 1.4), Vector3(1.3, 0.05, 0.05), Color(0.75, 1.0, 0.85), "fblrd"); b.box("paint", Vector3(0, 2.98, 2.0), Vector3(3.6, 0.55, 0.06), Color(0.60, 0.08, 0.06), "fblrt"); var m := MeshInstance3D.new(); m.mesh = b.commit(); dhaba.add_child(m)
	var tx := Label3D.new(); tx.text = "HIGHWAY DHABA · 24 h"; tx.font_size = 64; tx.pixel_size = 0.0045; tx.outline_size = 0; tx.modulate = Color(1.0, 0.92, 0.6); tx.position = Vector3(0, 2.98, 2.04); dhaba.add_child(tx); var l := OmniLight3D.new(); l.position = Vector3(0, 2.3, 0.8); l.omni_range = 9.0; l.light_energy = 1.6; l.light_color = Color(0.85, 1.0, 0.88); dhaba.add_child(l)
	var cook := Interior.Person.new(); cook.rig = CharacterRig.make("man_tee", {"top": Color(0.85, 0.85, 0.82), "bottom": Color(0.2, 0.2, 0.3), "skin": Npc.SKINS[1]}); cook.add_child(cook.rig); dhaba.add_child(cook); cook.position = Vector3(-2.1, 0.12, -1.2); cook.yaw = PI; cook.act = "stir"; cook.player = main.player
func _use() -> void:
	if run.get("k", -1) != 0: return
	var L: Life = main.life; L.ask("Dhaba", "Sit, driver, sit! The bread comes from the fire, the lentils since yesterday, so they are good.", [["Dal and hot bread, and tea · free for drivers", _rest.bind(false)], ["Close the eyes for an hour", _rest.bind(true)], ["Only tea, I drive on", _rest.bind(null)]])
func _rest(sleep_) -> void:
	main.life.close(); if run.is_empty(): return
	if sleep_ == null: run.sleepy = maxf(0.0, run.sleepy - 0.35); main.living.drink(0.3)
	elif sleep_: main.life.skip(1.0); run.sleepy = 0.0; GameState.energy = minf(1, GameState.energy + 0.12)
	else: main.life.eat(0.6, 15); main.living.drink(0.4); run.sleepy = maxf(0.0, run.sleepy - 0.5)
	run.k = 1; run.rest = true; run.to = _node(run.lorry.global_position, 700.0, run.from); main.nav.go(run.to, "Market"); GameState.toast.emit("Full tank, full stomach", "Now to the market. The sky is still black.")
func _process(dt: float) -> void:
	if run.is_empty() or main.state != main.PLAY: return
	var v: Vehicle = run.lorry if is_instance_valid(run.lorry) else null; if v == null: _end(false, "Without a lorry there is no load."); return
	run.t += dt; var P: Player = main.player; var driving := P.vehicle == v; var sp := absf(v.speed)
	if driving: run.sleepy = clampf(run.sleepy + dt * (0.0042 if GameState.energy > 0.4 else 0.008), 0, 1); var lost: float = float(run.v) - sp; if lost > 3.0 and dt < 0.1: run.hit += lost * 0.06; GameState.toast.emit("The load!", "Something fell behind you. Softly!")
	run.v = sp; var s: float = run.sleepy; run.yawn -= dt; var blink := 0.0; if driving and s > 0.6: blink = smoothstep(0.80, 1.0, sin(run.t * 0.9)) * (s - 0.6) * 2.2
	_fade.color.a = move_toward(_fade.color.a, minf(0.9, blink), dt * 2.5); if s > 0.6 and run.yawn <= 0: run.yawn = 14.0; GameState.toast.emit("Your eyes are heavy", "Stop for tea, or sleep a little. The road does not run away.")
	_spot.label = ""
	if run.k == 0 and is_instance_valid(dhaba): var g := dhaba.to_global(Vector3(-0.4, 0, 1.4)); _spot.global_position = g; if P.vehicle == null and P.global_position.distance_to(g) < 6: _spot.label = "Dhaba: eat, tea, sleep"
	if run.k == 1 and driving and v.global_position.distance_to(run.to) < 14 and sp < 1.5: _end(true, "")
func _end(ok: bool, line: String) -> void:
	var hit: float = run.get("hit", 0.0); var tol: float = run.load[1] if run.has("load") else 1.0; run = {}; _fade.color.a = 0; _spot.label = ""; main.nav.stop()
	if not ok: GameState.toast.emit("Load lost", line); return
	var broken := clampf(hit / maxf(0.2, tol) * 0.5, 0.0, 0.8); var n := int(PAY * (1.0 - broken) / 10) * 10; var early := GameState.hour < 5.5 or GameState.hour > 19; if not early: n = int(n * 0.6)
	GameState.more["haul"] = GameState.day; GameState.coins += n; main.life.note("Night load", n); GameState.count("haul"); Sfx.play("complete", -6); GameState.toast.emit("Unloaded · ₹%s" % Store.money(n), ("Before sunrise." if early else "The market is already open. He pays less.") + (" Not one broken." if broken < 0.05 else " He counts the broken ones twice."))
func stop() -> void:
	run = {}; _fade.color.a = 0; _spot.label = ""; if is_instance_valid(dhaba): dhaba.queue_free()
	dhaba = null
