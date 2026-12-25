class_name OwnYard extends Node3D
## A yard with a wide gate that buys any vehicle, and does not ask where it comes from. Drive in, hear the price, say yes or ask for more.
var main: Node
var s: Fair.Site
var half := Vector2(10, 7.5)
var offer := {}                    # {v, sum, tries, name}
const GATE := 3.6
var _still := 0.0
var _done := false
var _said := false
var _boss: Interior.Person
static func book() -> Dictionary: return GameState.more.get_or_add("vyard", {"day": -1, "sold": 0, "n": 0, "want": []})
## Three kinds that somebody asked for today: they pay half as much again.
static func wanted() -> Array:
	var b := book(); if int(b.day) != GameState.day: b.day = GameState.day; b.n = 0; var r := RandomNumberGenerator.new(); r.seed = GameState.day * 77 + 5; var L := ["auto", "hatch", "bike", "scooter", "sedan", "suv", "taxi", "cruiser", "luxury", "sport", "pickup", "van"]; b.want = []; while b.want.size() < 3: var k: String = L[r.randi() % L.size()]; if not k in b.want: b.want.append(k)
	return b.want
static func value(v: Vehicle) -> int:
	var own: int = int(v.get_meta("own", -1)); var st: Dictionary = v.get_meta("st") if v.has_meta("st") else {}
	if own >= 0 and own < GameState.garage.size(): return int(Motors.worth(GameState.garage[own]) * 0.85 / 100.0) * 100
	var top := 0; for k in Motors.CAT: if Motors.CAT[k][2] == v.kind and (top == 0 or Motors.CAT[k][4] < top): top = Motors.CAT[k][4]
	if top == 0: top = int(Tasks.PRICE.get(v.kind, 60000 if v.size.x > 1.9 else 40000))
	return maxi(300, int(top * 0.22 * (0.35 + 0.35 * float(st.get("engine", 100)) / 100.0 + 0.30 * float(st.get("body", 100)) / 100.0) * (1.5 if v.kind in wanted() else 1.0) / 100.0) * 100)
func build(title: String) -> void:
	var w := half.x; var d := half.y; var m := MeshBuilder.new(); var tin := Color(0.36, 0.42, 0.46); var rust := Color(0.42, 0.22, 0.12); var g := RandomNumberGenerator.new(); g.seed = 9
	m.box("ground", Vector3(0, 0.0, 0), Vector3(w * 2, 0.04, d * 2), Color(0.34, 0.27, 0.20), "t"); m.box("concrete", Vector3(0, 0.01, 1.0), Vector3(6.4, 0.05, d * 2 - 2.2), Color(0.42, 0.40, 0.37), "t"); m.box("signpaint", Vector3(0, 0.04, 1.0), Vector3(3.6, 0.006, 0.14), Color(0.9, 0.7, 0.1), "t")
	for q in [[0, -d, w * 2, 0], [-w, 0, 0, d * 2], [w, 0, 0, d * 2], [-(w + GATE) / 2, d, w - GATE, 0], [(w + GATE) / 2, d, w - GATE, 0]]:
		var along: float = maxf(q[2], q[3]); var n := int(along / 0.8); for i in n: var t := (i + 0.5) / n - 0.5; var c := tin.lerp(rust, 0.7 if g.randf() < 0.25 else g.randf() * 0.25); m.box("tin", Vector3(q[0] + (along * t if q[2] > 0 else 0.0), 1.15, q[1] + (along * t if q[3] > 0 else 0.0)), Vector3(along / n - 0.02 if q[2] > 0 else 0.05, 2.3 + 0.12 * (i % 2), along / n - 0.02 if q[3] > 0 else 0.05), c, "fblrt")
	for x in [-GATE, GATE]: m.box("metal", Vector3(x, 2.2, d), Vector3(0.24, 4.4, 0.24), Color(0.80, 0.55, 0.05), "fblrt"); m.xf = Transform3D(Basis(Vector3.UP, 1.25 if x > 0 else -1.25), Vector3(x, 0, d)); m.box("tin", Vector3(1.6 if x < 0 else -1.6, 1.1, 0), Vector3(3.1, 2.0, 0.05), Color(0.30, 0.10, 0.07), "fblrtd"); m.xf = Transform3D()
	m.box("signpaint", Vector3(0, 4.0, d), Vector3(GATE * 2 + 0.2, 0.95, 0.16), Color(0.10, 0.12, 0.10), "fblrtd"); OwnPlaces.text(self, title.to_upper(), Vector3(0, 4.12, d + 0.09), 6.4, 0.5, Color("ffd23c")); OwnPlaces.text(self, "WE BUY ANY VEHICLE  ·  CASH  ·  NO QUESTIONS", Vector3(0, 3.72, d + 0.09), 6.2, 0.2, Color("ffffff"))
	# hut, tyre hills, engine blocks, a hoist
	var hx := -w + 2.3; var hz := -d + 1.9; m.box("tin", Vector3(hx, 1.25, hz), Vector3(3.6, 2.5, 2.6), Color(0.16, 0.36, 0.40), "fblrt"); m.box("wood", Vector3(hx + 0.9, 1.0, hz + 1.31), Vector3(0.9, 1.95, 0.05), Color(0.30, 0.18, 0.10), "fblrt"); m.box("glass", Vector3(hx - 0.8, 1.5, hz + 1.31), Vector3(1.1, 0.8, 0.04), Color(0.5, 0.7, 0.7, 0.5), "f"); m.box("tin", Vector3(hx, 2.6, hz + 0.3), Vector3(4.0, 0.08, 3.6), Color(0.5, 0.52, 0.52), "fblrtd")
	for q in [[-w + 1.0, 1.2, 6], [-w + 1.8, 1.6, 4], [-w + 1.0, 2.2, 5], [-w + 1.7, 2.7, 3]]: for j in q[2]: m.lathe("flat", Vector3(q[0] + 0.05 * sin(j * 3.0), 0.02 + j * 0.21, q[1]), [Vector2(0.20, 0.0), Vector2(0.34, 0.02), Vector2(0.36, 0.10), Vector2(0.34, 0.19), Vector2(0.20, 0.20)], 14, Color(0.04, 0.04, 0.042))
	for i in 6: m.box("metal", Vector3(-w + 5.0 + (i % 3) * 0.8, 0.28, -d + 0.9 + (i / 3) * 0.7), Vector3(0.55, 0.5, 0.45), rust.darkened(0.2 * (i % 3)), "fblrt")
	m.box("metal", Vector3(2.0, 2.3, -d + 1.0), Vector3(0.22, 4.6, 0.22), Color(0.80, 0.55, 0.05), "fblrt"); m.box("metal", Vector3(3.6, 4.5, -d + 1.6), Vector3(3.6, 0.2, 0.2), Color(0.80, 0.55, 0.05), "fblrtd"); m.box("metal", Vector3(5.0, 3.8, -d + 1.6), Vector3(0.03, 1.3, 0.03), Color(0.2, 0.2, 0.2), "fblr"); OwnPlaces.put(self, m, 180)
	var B := [[Vector3(0, 1.2, -d), Vector3(w * 2, 2.4, 0.2)], [Vector3(-w, 1.2, 0), Vector3(0.2, 2.4, d * 2)], [Vector3(w, 1.2, 0), Vector3(0.2, 2.4, d * 2)], [Vector3(-(w + GATE) / 2, 1.2, d), Vector3(w - GATE, 2.4, 0.2)], [Vector3((w + GATE) / 2, 1.2, d), Vector3(w - GATE, 2.4, 0.2)], [Vector3(hx, 1.25, hz), Vector3(3.6, 2.5, 2.6)], [Vector3(-w + 1.3, 0.6, 1.9), Vector3(1.6, 1.2, 2.4)]]
	var i := 0; for q in [["hatch", w - 1.3, -d + 2.4, 0.05, 0.0, 0.0], ["car", w - 1.35, -d + 2.5, 0.12, 1.22, 0.05], ["auto", w - 1.3, d - 2.2, 2.8, 0.0, 0.0], ["sedan", w - 3.6, -d + 2.7, -0.1, 0.0, 0.0]]:
		if w < 8.0 and q[0] == "sedan": continue
		var c := Vehicle.model(q[0], [Color(0.42, 0.30, 0.22), Color(0.30, 0.34, 0.30), Color.WHITE, Color(0.36, 0.10, 0.08)][i], false); c.position = Vector3(q[1], q[4], q[2]); c.rotation = Vector3(0, q[3], q[5]); add_child(c); Garage.scar(c, [Color(0.42, 0.30, 0.22), Color(0.30, 0.34, 0.30), Color.WHITE, Color(0.36, 0.10, 0.08)][i], 0.95, true); if q[4] == 0.0: B.append([Vector3(q[1], 1.0, q[2]), Vector3(1.7, 2.0, 3.4)])
		i += 1
	OwnPlaces.solid(self, B); var o: OwnPlaces = main.own; _boss = o.man(s, -3.6, 1.0, PI / 2, "man_shirt", "akimbo", 0.0, {"shirt": Color(0.75, 0.55, 0.05)}); o.man(s, -w + 3.0, -0.6, 0.6, "man_tee", "haul"); main.fair._voice(s, _boss, "Cash in the hand, wind in the tank!|Papers? What papers?|Everything has a price. Yours is lower.|Bring me a sedan and I will sing for you.")
	o.spot(self, Vector3(-3.0, 0.2, 1.4), "Ask what he buys today", func(): GameState.toast.emit("\"Today somebody wants...\"", ", ".join(wanted().map(func(k): return Vehicle.SPECS[k].name)) + ". \"Half as much again for these. Drive it in through the gate.\""))
func inside(p: Vector3) -> bool: var q := to_local(p); return absf(q.x) < half.x - 0.5 and q.z < half.y - 1.0 and q.z > -half.y + 0.5 and absf(q.y) < 4.0
func _process(dt: float) -> void:
	var v: Vehicle = main.player.vehicle; if v == null: return
	if not inside(v.global_position): _still = 0.0; if to_local(v.global_position).length() > half.y + 3.0: _done = false; _said = false
	if not inside(v.global_position) or _done or main.board.on: return
	if not _said: _said = true; GameState.toast.emit("\"Come, come, inside!\"", "Stop the vehicle. He walks round it and says a price.")
	_still = _still + dt if absf(v.speed) < 0.6 else 0.0; if _still > 0.7: _still = 0.0; begin(v)
func begin(v: Vehicle) -> void:
	_done = true; if v is Boat or v is Horse or v is Aeroplane or v.kind in ["cycle"]: GameState.toast.emit("\"What is this?\"", "He buys things with an engine and number plates."); return
	if main.traffic.law.stars() >= 2: GameState.toast.emit("\"Not with the police behind you!\"", "Lose them first, then come back."); return
	if int(book().n) >= 6 and wanted().size() > 0: GameState.toast.emit("\"Six today. The yard is full.\"", "Come back tomorrow."); return
	offer = {"v": v, "sum": value(v), "tries": 0, "best": 0}; _page()
func _page() -> void:
	var v: Vehicle = offer.v; if not is_instance_valid(v): return
	var own := int(v.get_meta("own", -1)) >= 0; var st := Garage.state(v); var nm: String = v.get_meta("called", v.spec.name.capitalize())
	var rows := [{"head": true, "n": "%s, %s" % [nm, "yours, with papers" if own else ("taken from somebody" if v.stolen else "no papers")]}, {"n": "He looks at it", "d": "Engine %d%%.  Body %d%%.  %s" % [int(st.engine), int(st.body), "He needs this kind today!" if v.kind in wanted() else "He kicks a tyre and says nothing."], "c": Style.TEAL}]
	rows.append({"n": "Sell it", "p": "₹" + Store.money(offer.sum), "d": "Cash now. You go home on foot.", "c": Style.MARI, "f": sell}); if offer.tries < 3: rows.append({"n": "Ask for more", "d": ["He may laugh. He may pay.", "He is getting tired of you.", "One more word and he may walk away."][offer.tries], "f": more})
	rows.append({"n": "Keep it", "d": "Drive out again", "f": func(): offer = {}; main.board.close()}); main.board.open("The yard", "\"%s\"" % ["Good price. Only for you.", "You are killing me. Fine.", "My children will eat plain rice tonight."][mini(offer.tries, 2)], rows)
func more() -> void:
	offer.tries += 1; var r := randf(); if r < 0.62 - 0.14 * offer.tries: offer.sum = int(offer.sum * 1.12 / 100.0) * 100; _page()
	elif r < 0.86: GameState.toast.emit("\"That is my last word.\"", "₹%s, not a rupee more." % Store.money(offer.sum)); offer.tries = 3; _page()
	else: offer.sum = int(offer.sum * 0.88 / 100.0) * 100; GameState.toast.emit("\"Now it is less.\"", "He found some rust."); offer.tries = 3; _page()
func sell() -> void:
	var v: Vehicle = offer.get("v"); if not is_instance_valid(v): main.board.close(); return
	var sum: int = offer.sum; var own := int(v.get_meta("own", -1)); offer = {}; main.board.close(); if main.player.vehicle == v: main.player.leave_vehicle()
	if own >= 0 and own < GameState.garage.size(): main.motors._gone(own)
	GameState.coins += sum; var b := book(); b.sold = int(b.sold) + 1; b.n = int(b.n) + 1; GameState.count("yard"); Sfx.play("coin", -4); GameState.toast.emit("Sold for ₹%s" % Store.money(sum), "\"I never saw you. You never saw me.\"" if own < 0 else "\"Real papers! I will frame them.\"")
	if is_instance_valid(v): main.vehicles.erase(v); v.collision_layer = 0; v.collision_mask = 0; var t := v.create_tween(); var to := to_global(Vector3(0.5, 0.05, -half.y + 2.6)); t.tween_property(v, "global_position", to, 2.6).set_trans(Tween.TRANS_SINE); t.tween_interval(6.0); t.tween_callback(v.queue_free)      # his men push it to the hoist
