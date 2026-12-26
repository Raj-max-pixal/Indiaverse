class_name Hire extends RefCounted
## Cycles for hire: a green stand with a roof. ₹200 stay with the stand; give the cycle back at any time and you get them again, less ₹20 for each hour.
const DEPOSIT := 200
const HOUR := 20
const TINTS := [Color(0.05, 0.42, 0.30), Color(0.90, 0.62, 0.08), Color(0.10, 0.30, 0.62), Color(0.72, 0.14, 0.10), Color(0.05, 0.42, 0.30), Color(0.90, 0.62, 0.08)]
## Placed after all others, and the dice stay as they were: everything else keeps its place.
static func place(F: Fair) -> void:
	if World.P.head.kind in ["ruins", "island"]: return
	var dice := F._r.state; F._r.seed = hash(World.P.id) + 909; var at := Vector3.INF; for q in [[25.0, 260.0, 0.10], [25.0, 700.0, 0.14], [40.0, 1600.0, 0.22]]: if at == Vector3.INF: at = F.free_land(4.2, q[0], q[1], q[2])
	if at != Vector3.INF: var s := Fair.Site.new(); s.kind = "cycles"; s.r = 4.2; s.fair = F; s.position = at; s.process_mode = Node.PROCESS_MODE_PAUSABLE; F.add_child(s); F.sites.append(s); F._level(s); make(F, s)
	F._r.state = dice
static func make(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var g := Color(0.06, 0.40, 0.28); var y := maxf(F._y(s, -3, 0), F._y(s, 3, 0))
	b.box("concrete", Vector3(0, y - 0.22, 0), Vector3(7.0, 0.56, 3.4), Color(0.60, 0.58, 0.54), "fblrt"); y += 0.06
	for x in [-3.2, 0.0, 3.2]: b.box("metal", Vector3(x, y + 1.2, -1.45), Vector3(0.09, 2.4, 0.09), g, "fblr", true)
	b.quad("tin", Vector3(-3.6, y + 2.35, 1.3), Vector3(3.6, y + 2.35, 1.3), Vector3(3.6, y + 2.6, -1.7), Vector3(-3.6, y + 2.6, -1.7), g.lightened(0.12)); b.quad("tin", Vector3(-3.6, y + 2.58, -1.7), Vector3(3.6, y + 2.58, -1.7), Vector3(3.6, y + 2.33, 1.3), Vector3(-3.6, y + 2.33, 1.3), g.darkened(0.3))
	b.box("metal", Vector3(0, y + 0.42, -0.95), Vector3(6.4, 0.07, 0.07), Color(0.75, 0.76, 0.78), "fblrtd")
	for i in 6: b.box("metal", Vector3(-2.7 + i * 1.08, y + 0.21, -0.95), Vector3(0.05, 0.42, 0.05), Color(0.75, 0.76, 0.78), "fblr")
	F._mesh(s, b); F._sign(s, "Cycle hire · ₹20 an hour", 0, -1.55, 0.0, 2.2); s.set_meta("cycles", [])
	for i in 6: var m := Vehicle.model("cycle", TINTS[i], false); s.add_child(m); m.position = Vector3(-2.7 + i * 1.08, y, 0.0); m.rotation.y = PI; s.get_meta("cycles").append(m)
	s.folk.append(F._man(s, 3.0, 1.9, 0.5, "man_shirt", "", 0.0)); F._spot(s, 0.0, 1.7, "Hire a cycle · ₹20 an hour, ₹200 come back", take.bind(F, s)); F._spot(s, -2.6, 2.3, "Give the cycle back", back.bind(F, s))
static func out(F: Fair) -> Vehicle:
	for v in F.main.vehicles: if is_instance_valid(v) and v.has_meta("hire"): return v
	return null
static func take(F: Fair, s: Fair.Site) -> void:
	var L: Life = F.main.life; var old := out(F); if old: GameState.toast.emit("One at a time", "Your hired cycle stands %d metres from here." % int(old.global_position.distance_to(s.global_position))); return
	if not L.pay(DEPOSIT, "Cycle hire, deposit"): return
	var C: Array = s.get_meta("cycles"); var i := randi() % C.size(); F.main.player.rig.act = ""
	L._do("load", 1.8, func():
		(C[i] as Node3D).hide(); var p := s.global_transform * Vector3(-2.7 + i * 1.08, 0, 2.6); p.y = World.ground(p) + 0.1
		var v := Vehicle.make("cycle", Transform3D(Basis(Vector3.UP, s.global_rotation.y), p), TINTS[i]); v.process_mode = Node.PROCESS_MODE_PAUSABLE; F.main.add_child(v); F.main.vehicles.append(v); v.set_meta("hire", GameState.day * 24.0 + GameState.hour); v.set_meta("dock", i)
		Sfx.play("click", -8, 0.7); GameState.count("cyclehire"); GameState.toast.emit("Yours for now", "Get on with F. Hold back at speed on a bike or cycle and the front wheel comes up."), Vector3.INF, INF, "Pulling it out")
static func due(v: Vehicle) -> int: return clampi(ceili(GameState.day * 24.0 + GameState.hour - float(v.get_meta("hire"))), 1, 10) * HOUR
static func back(F: Fair, s: Fair.Site) -> void:
	var v := out(F); if v == null: GameState.toast.emit("Nothing to give back", "You have no hired cycle."); return
	if v.driver: GameState.toast.emit("Get off first", "F gets you off the cycle."); return
	if v.global_position.distance_to(s.global_position) > 14.0: GameState.toast.emit("Where is it?", "Bring the cycle to the stand."); return
	var c := due(v); F.main.vehicles.erase(v); (s.get_meta("cycles")[int(v.get_meta("dock", 0))] as Node3D).show(); v.queue_free(); GameState.coins += DEPOSIT - c; F.main.life.note("Cycle hire, money back", DEPOSIT - c); Sfx.play("coin", -6); GameState.toast.emit("Thank you", "₹%d for the ride, ₹%d back in your hand." % [c, DEPOSIT - c])
