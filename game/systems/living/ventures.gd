class_name Ventures extends Node3D
## Three things that take days: a food cart that grows into a stall and then into a small restaurant, an old motorbike in a shed that you repair part by part,
## and the animals that wait on a crate when the low streets are under water.
const STEP := [["Food cart", 0, 0], ["Stall with tables", 40, 9000], ["Small restaurant", 160, 48000]]      # name, plates served before it, price
const MEALS := {"f_idli": 45, "f_mdosa": 70, "f_pongal": 60, "f_meals_s": 90, "meals": 130, "biryani": 160, "f_dal": 80, "f_paneer": 150, "parotta": 80, "sandwich": 55}
const EATERS := ["One plate, please. No, two. My brother is behind me.", "Extra chutney? You are a good person.", "My office is far, but I came back.", "Less spicy? No, no. More.", "Who taught you? Tell her thank you.", "Keep the change. Buy a bigger spoon.", "This tastes like a Sunday at home."]
const PARTS := [["Take off the dust cloth and wash it", "wipe", 0, "Under the dust it is dark green. Somebody loved this."], ["Two new tyres and tubes", "kneel", 1400, "It stands straight again."], ["Clean the carburettor", "type", 0, "A dead wasp was inside. It had a good life."], ["New spark plug and cable", "kneel", 350, "A blue spark! You jump. The grandson laughs."],
	["Brake shoes and cable", "kneel", 600, "Now it can also stop."], ["Chain, oil and grease", "wipe", 450, "Your hands will be black until Sunday."], ["Seat cover and headlamp", "wipe", 900, "It looks at you."], ["Kick it until it starts", "ready", 0, "Dug. Dug. Dug-dug-dug-dug!"]]
var main: Node
var folk: Array = []                   # who eats at your place: {p, st, t, pay}
var stranded: Array = []               # [animal, crate, spot, where]
var held: Animal = null
var man: Node3D = null                 # the rescuer with the van
var saved := 0
var _serve := {}                       # {left, pay, next}
var _wait := 3.0
var _flood_day := -1

static func cart() -> Dictionary: return GameState.more.get_or_add("cart", {"city": "", "level": 0, "plates": 0, "fame": 0.5, "earned": 0, "day": -1, "name": "", "news": -1})
static func shed() -> Dictionary: return GameState.more.get_or_add("shed", {"city": "", "done": 0, "day": -1, "own": false})
func arrive() -> void:
	folk.clear(); _serve = {}; for q in stranded: if is_instance_valid(q[0]): q[0].queue_free()
	stranded.clear(); if held: main.player.carrying = false
	held = null; if is_instance_valid(man): man.queue_free()
	man = null

# --- the food cart --------------------------------------------------------------------------------------------------
static func yours() -> bool: return cart().city != "" and World.P != null and cart().city == World.P.id
static func level() -> int: return int(cart().level) if yours() else 0
static func make_cart(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); var n := level(); var own := yours(); var green := Color(0.10, 0.38, 0.26); var red := Color(0.70, 0.12, 0.08); var wood := Color(0.46, 0.28, 0.14)
	if n >= 2:      # a hall with a tiled roof, open to the front
		var W := 7.6; var D := 6.4; b.box("tile", Vector3(0, y + 0.06, 0.2), Vector3(W, 0.16, D), Color(0.72, 0.42, 0.30), "fblrt"); b.box("plaster", Vector3(0, y + 1.6, 0.2 - D / 2 + 0.1), Vector3(W, 3.0, 0.2), Color(0.95, 0.86, 0.64), "fblrt"); for sx in [-1.0, 1.0]: b.box("plaster", Vector3(sx * (W / 2 - 0.1), y + 1.6, -1.0), Vector3(0.2, 3.0, D - 2.6), Color(0.95, 0.86, 0.64), "fblrt"); b.box("wood", Vector3(sx * (W / 2 - 0.2), y + 1.6, 0.2 + D / 2 - 0.2), Vector3(0.18, 3.0, 0.18), wood, "fblr")
		for k in [-1.0, 1.0]: var z0: float = 0.2 + k * (D / 2 + 0.5); var e := [Vector3(-W / 2 - 0.4, y + 2.95, z0), Vector3(W / 2 + 0.4, y + 2.95, z0), Vector3(W / 2 + 0.4, y + 4.3, 0.2), Vector3(-W / 2 - 0.4, y + 4.3, 0.2)]; _both(b, "rooftile", e, Color(0.72, 0.30, 0.16))
		for sx in [-1.0, 1.0]: var x: float = sx * (W / 2 + 0.2); _both(b, "plaster", [Vector3(x, y + 2.95, 0.2 - D / 2), Vector3(x, y + 2.95, 0.2 + D / 2), Vector3(x, y + 4.2, 0.2), Vector3(x, y + 4.2, 0.2)], Color(0.92, 0.80, 0.55))
		for i in 7: b.box("room_light", Vector3(-3.0 + i, y + 2.78, 0.2 + D / 2 + 0.2), Vector3(0.12, 0.14, 0.12), Color(1.0, 0.82, 0.45), "fblrd")
	var cz := -1.4 if n >= 1 else 0.0      # the cart itself is always there: later it is the kitchen
	b.box("metal", Vector3(0, y + 0.92, cz), Vector3(2.3, 0.06, 1.0), Color(0.78, 0.80, 0.82), "fblrtd"); b.box("paint", Vector3(0, y + 0.62, cz), Vector3(2.2, 0.56, 0.92), green if not own else red, "fblrd")
	for sx in [-0.72, 0.72]: for sz in [-0.5, 0.5]: b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx, y + 0.30, cz + sz)); b.lathe("wood", Vector3.ZERO, [Vector2(0.23, -0.02), Vector2(0.30, -0.02), Vector2(0.30, 0.03), Vector2(0.23, 0.03)], 16, Color(0.14, 0.13, 0.12)); b.lathe("metal", Vector3.ZERO, [Vector2(0, 0.03), Vector2(0.05, 0.03), Vector2(0.05, -0.03), Vector2(0, -0.03)], 8, Color(0.6, 0.6, 0.6)); for k in 4: b.box("metal", Vector3.ZERO, Vector3(0.48, 0.015, 0.02) if k == 0 else Vector3(0.02, 0.015, 0.48), Color(0.6, 0.6, 0.6), "tb")
	b.xf = Transform3D(); for sx in [-1.08, 1.08]: for sz in [-0.44, 0.44]: b.box("metal", Vector3(sx, y + 1.55, cz + sz), Vector3(0.04, 1.26, 0.04), Color(0.7, 0.72, 0.74), "fblr")
	for k in 8: b.box("cloth", Vector3(-1.05 + k * 0.30, y + 2.20, cz + 0.05), Vector3(0.30, 0.05, 1.35), [Color(0.95, 0.93, 0.88), red if own else green][k % 2], "fblrtd"); b.box("cloth", Vector3(-1.05 + k * 0.30, y + 2.08, cz + 0.72), Vector3(0.30, 0.22, 0.02), [red if own else green, Color(0.95, 0.93, 0.88)][k % 2], "fb")
	b.lathe("metal", Vector3(-0.62, y + 0.95, cz), [Vector2(0, 0), Vector2(0.34, 0.0), Vector2(0.35, 0.03), Vector2(0, 0.035)], 18, Color(0.07, 0.07, 0.07)); b.lathe("metal", Vector3(0.18, y + 0.95, cz + 0.1), [Vector2(0.18, 0), Vector2(0.22, 0.24), Vector2(0.24, 0.26), Vector2(0.20, 0.26), Vector2(0, 0.22)], 16, Color(0.75, 0.77, 0.80)); b.lathe("metal", Vector3(0.70, y + 0.95, cz - 0.1), [Vector2(0.16, 0), Vector2(0.18, 0.30), Vector2(0.19, 0.32), Vector2(0.10, 0.36), Vector2(0, 0.40)], 16, Color(0.80, 0.62, 0.30))
	for i in 5: b.lathe("gloss", Vector3(0.45 + (i % 3) * 0.16, y + 0.95, cz + 0.34), [Vector2(0.04, 0), Vector2(0.075, 0.015 + 0.01 * i), Vector2(0, 0.012 + 0.01 * i)], 12, Color(0.92, 0.93, 0.94))
	if n >= 1: for q in _tables(n): _table(b, F, s, q, n)
	F._mesh(s, b); var nm: String = str(cart().name) if own and str(cart().name) != "" else ("Your kitchen" if own else "Paatti's cart, for sale"); F._sign(s, nm, -s.r * 0.72, s.r * 0.62, 0.35, 2.8)
	var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.3, 2.0, 1.0); cs.shape = bx; cs.position = Vector3(0, y + 1.0, cz); bd.add_child(cs); if n >= 2: var c2 := CollisionShape3D.new(); var b2 := BoxShape3D.new(); b2.size = Vector3(7.6, 3.0, 0.2); c2.shape = b2; c2.position = Vector3(0, y + 1.6, -2.9); bd.add_child(c2)
	s.add_child(bd); var V: Ventures = F.main.ventures
	if own:
		F._spot(s, 0.2, cz - 0.95, "Cook and sell", V.menu, [6, 23]); if n >= 2: F._man(s, -0.9, cz - 0.8, 0, "man_shirt", "sweep", 0, {"top": Color(0.95, 0.94, 0.92)}); var g := F._man(s, 2.6, 0.6, -0.6, "woman_kurta", "greet"); F._voice(s, g, "Come in! Today is fresh, like every day!|Table for four? They are just paying.|The cook sings when it goes well. Listen.")
	else: var p := F._man(s, 0.3, cz - 0.9, 0, "woman_elder", "sweep"); F._voice(s, p, "Forty years on this corner. My knees say stop.|Who takes my cart? It knows the way alone.|Hot idli! The last week, then I sleep long."); F._spot(s, 0.2, cz + 1.25, "Talk to the old cook", V.offer, [6, 22])
static func _both(b: MeshBuilder, m: String, e: Array, c: Color) -> void: b.quad(m, e[0], e[1], e[2], e[3], c); b.quad(m, e[1], e[0], e[3], e[2], c)
static func _tables(n: int) -> Array: return [Vector2(-2.2, 1.0), Vector2(0.0, 1.2), Vector2(2.2, 1.0)] if n == 1 else [Vector2(-2.4, 0.4), Vector2(0.0, 0.6), Vector2(2.4, 0.4), Vector2(-2.4, 2.3), Vector2(0.0, 2.5), Vector2(2.4, 2.3)]
static func _table(b: MeshBuilder, F: Fair, s: Fair.Site, q: Vector2, n: int) -> void:
	var y: float = F._y(s, 0, 0) + 0.14 if n >= 2 else F._y(s, q.x, q.y); b.lathe("metal", Vector3(q.x, y, q.y), [Vector2(0.20, 0), Vector2(0.04, 0.04), Vector2(0.035, 0.70), Vector2(0.42, 0.72), Vector2(0.42, 0.75), Vector2(0, 0.75)], 18, Color(0.80, 0.82, 0.84))
	for sx in [-0.62, 0.62]: b.lathe("paint", Vector3(q.x + sx, y, q.y), [Vector2(0.17, 0), Vector2(0.13, 0.42), Vector2(0.17, 0.45), Vector2(0, 0.46)], 12, Color(0.75, 0.14, 0.10))
func offer() -> void:
	var L: Life = main.life; var c := cart(); if c.city != "": L.ask("Old cook", "You have a kitchen already, in %s. One fire is enough for two hands." % str(Place.index().get(c.city, {"name": c.city}).name), [["True", L.close]]); return
	L.ask("Old cook", "Eighteen hundred for the cart, the pans and my recipe for chutney. But promise me: never yesterday's batter.", [["I promise · ₹1800", func(): if L.pay(1800, "Food cart"): c.city = World.P.id; c.level = 0; c.day = -1; c.name = "%s's kitchen" % GameState.more.get("name", "Nanba"); L.close(); GameState.count("cart"); rebuild(); GameState.toast.emit("The cart is yours", "Bring something to cook. Batter and a coconut make idli.")], ["What does it earn?", func(): L.ask("Old cook", "Enough for a daughter's college. Not enough for a car. First forty plates, then tables. Then we talk again.", [["Let me think", L.close], ["Buy it", offer]])], ["Not now", L.close]])
func rebuild() -> void:
	var s: Fair.Site = main.fair.site("cart"); if s == null: return
	for n in s.get_children(): n.queue_free()
	s.folk.clear(); s.bub = null; folk.clear(); make_cart(main.fair, s)
func dishes() -> Array: return Recipes.ALL.filter(func(r): return MEALS.has(r[2]) and main.living.can_cook(r).is_empty())
func price(r: Array) -> int: return int(int(MEALS[r[2]]) * (0.8 + 0.4 * float(cart().fame)))
func menu() -> void:
	var L: Life = main.life; var c := cart(); if _serve.size() > 0: GameState.toast.emit("They are still eating", "%d plates to go." % int(_serve.left)); return
	var D := dishes(); var o := []; for r in D.slice(0, 3): o.append(["%s · ₹%d a plate" % [r[0], price(r)], cook.bind(r)])
	var n := int(c.level); if n < 2 and int(c.plates) >= int(STEP[n + 1][1]): o.append(["Build: %s · ₹%d" % [STEP[n + 1][0].to_lower(), STEP[n + 1][2]], grow])
	o.append(["Close", L.close]); L.ask(STEP[n][0], ("%d plates so far, ₹%s earned." % [int(c.plates), Store.money(int(c.earned))]) + (" Nothing to cook in your bag: buy batter and a coconut, or rice, dal, tomato and spice." if D.is_empty() else "") + ("" if n >= 2 or int(c.plates) >= int(STEP[n + 1][1]) else " Tables make sense after %d." % int(STEP[n + 1][1])), o)
func grow() -> void:
	var c := cart(); var n := int(c.level) + 1; if n > 2 or not main.life.pay(int(STEP[n][2]), STEP[n][0]): return
	c.level = n; main.life.close(); rebuild(); Sfx.play("complete", -5); GameState.count("cart"); GameState.toast.emit(STEP[n][0], ["", "Three tables. Now people sit, and people who sit order twice.", "A roof, six tables, a cook and a waitress. The old lady cries a little when she sees it."][n]); Phone.msg("Paatti", "I heard. Tables! Never yesterday's batter, remember." if n == 1 else "A real restaurant. My cart in the middle of it. Come and eat with me on Sunday.")
func cook(r: Array) -> void:
	main.life.close(); if not main.living.can_cook(r).is_empty(): return
	main.play.begin("stir", [], func(share: float): _ready_(r, share))
func _ready_(r: Array, share: float) -> void:
	for id in r[1]: main.living.use_up(id, int(r[1][id]))
	var c := cart(); c.fame = clampf(float(c.fame) + (share - 0.55) * 0.12, 0.1, 1.0); var n := int(r[3]) + 2 + int(c.level) * 2 + int(share * 3); _serve = {"left": n, "pay": int(price(r) * (0.6 + 0.4 * share)), "next": 0.5, "dish": r[0], "sum": 0}; GameState.toast.emit(r[0], "%d plates. Here they come." % n)
func _sell(dt: float) -> void:
	var s: Fair.Site = main.fair.site("cart"); if s == null: _serve = {}; return
	_serve.next -= dt; if _serve.next <= 0.0 and _serve.left > 0 and folk.size() < 4:
		_serve.next = 2.2; _serve.left -= 1; var a := randf_range(-0.7, 0.7); var p: Interior.Person = main.fair._man(s, sin(a) * (s.r + 3.0), cos(a) * (s.r + 3.0), PI, ""); folk.append({"p": p, "st": 0, "t": 0.0, "x": -0.8 + 0.5 * (int(_serve.left) % 4)})
	for q in folk.duplicate():
		if not is_instance_valid(q.p): folk.erase(q); continue
		q.t += dt; var p: Interior.Person = q.p; var to := Vector3(q.x, 0, 0.95 if level() == 0 else -0.45) if q.st == 0 else Vector3(sin(q.x) * (s.r + 4.0), 0, s.r + 4.0); var w := (to - p.position) * Vector3(1, 0, 1); p.position.y = main.fair._y(s, p.position.x, p.position.z)
		if q.st == 0 and w.length() < 0.2 or q.st == 0 and q.t > 12.0:
			q.st = 1; q.t = 0.0; p.go = Vector3.INF; p.yaw = PI; p.act = "eat"; GameState.coins += int(_serve.pay); _serve.sum += int(_serve.pay); var c := cart(); c.plates = int(c.plates) + 1; c.earned = int(c.earned) + int(_serve.pay); Sfx.at("coin", p.global_position, -10); if randf() < 0.5: Bubble.on(p, 2.0).put(EATERS[randi() % EATERS.size()], 3.0)
			if randf() < float(c.fame): Around.mood(p, "smile" if randf() < 0.7 else "heart")
		elif q.st == 1 and q.t > 4.0: q.st = 2; q.t = 0.0; p.act = ""
		elif q.st == 2 and (w.length() < 0.4 or q.t > 14.0): s.folk.erase(p); p.queue_free(); folk.erase(q)
		elif q.st != 1: p.go = p.position + w.limit_length(1.0); p.pace = 1.3
	if _serve.left <= 0 and folk.is_empty(): GameState.count("plates", 1); main.life.note(_serve.dish, int(_serve.sum)); GameState.toast.emit("Sold out", "₹%d for %s." % [int(_serve.sum), _serve.dish.to_lower()]); _serve = {}
## The restaurant has its own cook and works while you are away.
func new_day() -> void:
	var c := cart(); if int(c.level) < 2 or c.city == "" or int(c.day) == GameState.day: return
	c.day = GameState.day; var n := int(18 + 30 * float(c.fame)); var got := n * 34 - 520; c.plates = int(c.plates) + n; c.earned = int(c.earned) + maxi(0, got); GameState.coins += maxi(0, got); Phone.msg(str(c.name), "Yesterday %d plates. After wages, rice and gas ₹%d are left for you." % [n, maxi(0, got)] + (" Come and cook yourself again, they ask for you." if float(c.fame) < 0.5 else "")); c.fame = maxf(0.25, float(c.fame) - 0.02)

# --- the motorbike in the shed --------------------------------------------------------------------------------------
static func make_shed(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); var tin := Color(0.52, 0.42, 0.36); for q in [[0, -1.9, 4.4, 0.05], [-2.2, 0, 0.05, 3.8], [2.2, 0, 0.05, 3.8]]: b.box("shutter", Vector3(q[0], y + 1.2, q[1]), Vector3(q[2], 2.5, q[3]), tin, "fblrt")
	_both(b, "shutter", [Vector3(-2.6, y + 2.35, 2.5), Vector3(2.6, y + 2.35, 2.5), Vector3(2.6, y + 2.85, -2.2), Vector3(-2.6, y + 2.85, -2.2)], tin.darkened(0.15)); for sx in [-2.2, 2.2]: b.box("wood", Vector3(sx, y + 1.2, 1.9), Vector3(0.10, 2.4, 0.10), Color(0.36, 0.24, 0.14), "fblr")
	b.box("wood", Vector3(-1.6, y + 0.45, -1.4), Vector3(1.0, 0.9, 0.7), Color(0.42, 0.27, 0.15), "fblrt"); for i in 5: b.lathe("metal", Vector3(-1.95 + i * 0.17, y + 0.9, -1.35), [Vector2(0.05, 0), Vector2(0.05, 0.10 + 0.03 * (i % 3)), Vector2(0, 0.14 + 0.03 * (i % 3))], 8, [Color(0.6, 0.2, 0.1), Color(0.2, 0.3, 0.5), Color(0.5, 0.5, 0.5)][i % 3])
	for i in 3: b.lathe("wood", Vector3(1.75, y + i * 0.16, -1.3), [Vector2(0.18, 0), Vector2(0.30, 0.0), Vector2(0.30, 0.15), Vector2(0.18, 0.15)], 16, Color(0.10, 0.10, 0.10))
	F._mesh(s, b); var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; for q in [[0, -1.9, 4.4, 0.1], [-2.2, 0, 0.1, 3.8], [2.2, 0, 0.1, 3.8]]: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(q[2], 2.5, q[3]); cs.shape = bx; cs.position = Vector3(q[0], y + 1.2, q[1]); bd.add_child(cs)
	s.add_child(bd); var V: Ventures = F.main.ventures; if not bool(shed().own): V.show_bike(s, y)
	var g := F._man(s, 1.5, 2.9, -2.4, "man_tee", "akimbo"); F._voice(s, g, "My grandfather rode it to his wedding. Then to mine.|It ran in the last flood. Then never again.|Careful with the cloth, there is a cat family sometimes."); F._spot(s, 0, 1.5, "Look at the old motorbike", V.bike, [6, 22])
func show_bike(s: Node3D, y: float) -> void:
	var was := s.get_node_or_null("bike"); if was: was.name = "gone"; was.queue_free()
	var n := int(shed().done); var h := Node3D.new(); h.name = "bike"; h.position = Vector3(0, y, 0.1); s.add_child(h); var m := Vehicle.model("bike"); h.add_child(m); m.position.y = -0.10 if n < 2 else 0.0; m.rotation.z = 0.10 if n < 2 else 0.05; m.rotation.y = PI / 2
	var rust := StandardMaterial3D.new(); rust.albedo_color = [Color(0.40, 0.31, 0.24), Color(0.34, 0.25, 0.18), Color(0.30, 0.24, 0.18), Color(0.26, 0.23, 0.18), Color(0.22, 0.23, 0.18), Color(0.17, 0.23, 0.17), Color(0.10, 0.22, 0.15), Color(0.06, 0.22, 0.14), Color(0.05, 0.22, 0.13)][mini(n, 8)]; rust.roughness = lerpf(1.0, 0.25, n / 8.0); rust.metallic_specular = 0.5
	if n < 7: for mi in m.find_children("*", "MeshInstance3D", true, false): mi.material_override = rust
	if n == 0:
		var b := MeshBuilder.new(); var P := []; for i in 7: P.append([Vector3(-1.15 + i * 0.383, [0.25, 0.85, 1.12, 1.02, 1.0, 0.92, 0.35][i], 0), 0.34 if i % 6 else 0.15])
		for i in 6: for k in [-1.0, 1.0]: var a: Vector3 = P[i][0]; var c: Vector3 = P[i + 1][0]; _both(b, "cloth", [Vector3(a.x, 0.12, k * 0.5), Vector3(c.x, 0.12, k * 0.5), c + Vector3(0, 0, k * 0.05), a + Vector3(0, 0, k * 0.05)], Color(0.55, 0.50, 0.42).darkened(0.08 * (i % 2)))
		var cl := MeshInstance3D.new(); cl.mesh = b.commit(); h.add_child(cl)
func bike() -> void:
	var L: Life = main.life; var S := shed(); if bool(S.own): L.ask("Grandson", "I hear it in the mornings. My grandmother opens the window when you pass.", [["Greet her from me", L.close]]); return
	if S.city != "" and S.city != World.P.id: L.ask("Grandson", "You left another one half done, in %s. Finish that first, then we talk." % str(Place.index().get(S.city, {"name": S.city}).name), [["Fair enough", L.close]]); return
	var n := int(S.done); if S.city == "": L.ask("Grandson", "It was my grandfather's. Eleven years under this cloth. If you make it run, it is yours. He would want that.", [["I will try", func(): S.city = World.P.id; L.close(); bike()], ["What is broken?", func(): L.ask("Grandson", "Easier to say what is not: the horn. The horn is perfect.", [["I will try", func(): S.city = World.P.id; L.close(); bike()], ["Another day", L.close]])], ["Another day", L.close]]); return
	if int(S.day) == GameState.day and n % 2 == 0 and n > 0: L.ask("Grandson", "Enough for today. The grease must sit. Come tomorrow, I make tea.", [["Tomorrow", L.close]]); return
	var q: Array = PARTS[n]; L.ask("Step %d of 8" % (n + 1), q[0] + ".", [["Do it" + (" · ₹%d" % int(q[2]) if int(q[2]) > 0 else ""), work], ["Later", L.close]])
func work() -> void:
	var L: Life = main.life; var S := shed(); var n := int(S.done); var q: Array = PARTS[n]; if int(q[2]) > 0 and not L.pay(int(q[2]), q[0]): return
	L.close(); if n in [2, 7]: main.play.begin("spark", [], func(share: float): if share >= 0.5: _step_done(n) else: GameState.toast.emit("Not yet", "It coughs once, and looks away. Try again."))
	else: L._do(q[1], 5.0, _step_done.bind(n))
func _step_done(n: int) -> void:
	var S := shed(); if int(S.done) != n: return
	S.done = n + 1; S.day = GameState.day; Sfx.play("complete", -10); GameState.toast.emit("%d of 8" % (n + 1), PARTS[n][3]); var s: Fair.Site = main.fair.site("shed"); if s: show_bike(s, main.fair._y(s, 0, 0))
	if n + 1 < PARTS.size(): return
	S.own = true; var c := 0; for i in Tasks.PAINT.size(): if Tasks.PAINT[i][1].g > Tasks.PAINT[i][1].r and Tasks.PAINT[i][1].g > Tasks.PAINT[i][1].b: c = i
	var st := Garage.FRESH.duplicate(true); st.plate = Motors.number(); st.service = 5000.0; st.psi = 100.0; st.cool = 100.0; GameState.garage.append({"kind": "bike", "id": "bike", "trim": 0, "c": c, "tune": 1, "day": GameState.day, "reg": st.plate, "st": st, "old": true}); GameState.count("vehicle"); GameState.count("shed"); Deeds.add(3)
	if s and s.get_node_or_null("bike"): s.get_node("bike").queue_free()
	Phone.msg("Grandson", "Grandmother heard it from the kitchen. She did not say anything. She put on her good sari."); GameState.toast.emit("It runs, and it is yours", "Call it with the phone: Garage.")

# --- the flood ------------------------------------------------------------------------------------------------------
func start_rescue() -> bool:
	var P := World.P; var me: Vector3 = main.player.global_position; var L: Array[Vector3] = []; for n in P.npos: var p: Vector3 = P.npos[n]; var d := Vector2(p.x - me.x, p.z - me.z).length(); if d > 25 and d < 240 and not (P.sea and p.y < 1.0): L.append(p)
	if L.size() < 5: return false
	L.sort_custom(func(a, b): return a.y < b.y); var at: Array[Vector3] = []; for p in L: if at.size() < 3 and at.all(func(q): return q.distance_to(p) > 22.0): at.append(p)
	if at.size() < 3: return false
	arrive(); _flood_day = GameState.day; saved = 0; var hi: Vector3 = L[-1]; for p in L: if p.distance_to(at[0]) < 160 and p.y > hi.y - 0.4 and p.distance_to(me) < hi.distance_to(me): hi = p
	for i in 3:
		var p := at[i]; var e := P.nearest(p, 6, 3); var a := P.along(e[0], e[1]) if e[0] >= 0 else [p, Vector3.BACK]; var q := p + Vector3.UP.cross(a[1]) * (P.ewidth(e[0]) / 2 - 0.5 if e[0] >= 0 else 2.0); q.y = World.ground(q); var h := Node3D.new(); add_child(h); h.global_position = q; var b := MeshBuilder.new(); b.box("wood", Vector3(0, 0.32, 0), Vector3(1.0, 0.64, 0.8), Color(0.50, 0.34, 0.18), "fblrt"); for k in 3: b.box("wood", Vector3(0, 0.14 + k * 0.2, 0.405), Vector3(1.02, 0.03, 0.01), Color(0.30, 0.20, 0.10), "f")
		var mi := MeshInstance3D.new(); mi.mesh = b.commit(); h.add_child(mi); var A := Animal.make(["dog", "cat", "goat"][i], i); h.add_child(A); A.position.y = 0.64; A.act = "sit" if i < 2 else ""; var sp := Fair.Spot.new(); sp.label = "Lift the %s down" % A.k.name; h.add_child(sp); sp.position = Vector3(0, 0, 0.9); var row := [A, h, sp, q]; sp.f = lift.bind(row); stranded.append(row)
	man = Node3D.new(); add_child(man); var e2 := P.nearest(hi, 6, 3); var a2 := P.along(e2[0], e2[1]) if e2[0] >= 0 else [hi, Vector3.BACK]; var w: Vector3 = a2[0] + Vector3.UP.cross(a2[1]) * (P.ewidth(e2[0]) / 2 - 1.2 if e2[0] >= 0 else 2.0); w.y = World.ground(w); man.global_position = w; man.rotation.y = atan2(a2[1].x, a2[1].z); var van := Vehicle.model("van"); man.add_child(van); var g := Interior.Person.new(); var t := {"skin": Npc.SKINS[1], "top": Color(0.95, 0.45, 0.05)}; g.rig = CharacterRig.make("man_shirt", t); g.add_child(g.rig); g.position = Vector3(1.7, 0, -1.2); g.yaw = PI / 2; g.rotation.y = PI / 2; g.act = "wave"; g.player = main.player; man.add_child(g); var sg := Fair.Spot.new(); sg.label = "Animal rescue van"; sg.position = Vector3(2.4, 0, -1.2); sg.f = hand; man.add_child(sg)
	main.nav.go(stranded[0][3], "Animals in the water"); Phone.msg("Animal rescue", "Three animals are stuck in the water near you: a dog, a cat and a goat. Our van waits on the high street. Can you carry them?"); GameState.toast.emit("Animals in the flood", "Three wait on crates. The blue line leads you to them, one after the other."); return true
func lift(row: Array) -> void:
	if held: GameState.toast.emit("Your arms are full", "One after the other."); return
	held = row[0]; held.reparent(main.player.rig, false); held.position = Vector3(0, 0.98, 0.30); held.rotation = Vector3(0, PI / 2, 0); held.scale = Vector3.ONE * (0.8 if held.kind == "goat" else 1.0); held.act = "lie"; row[2].label = ""; main.player.carrying = true; main.player.load_kg = {"dog": 14.0, "cat": 4.0, "goat": 20.0}[held.kind]; Sfx.at(held.k.sound, main.player.global_position, -4); main.nav.go(man.global_position, "The rescue van"); GameState.toast.emit("You have the %s" % held.k.name, "It shakes. Bring it to the van on the high street.")
func hand() -> void:
	if held == null: main.life.ask("Rescuer", "They sit on the crates in the low street. Slowly, from the side, and talk to them." if saved < 3 else "All three. Go home and dry your hair.", [["On my way", main.life.close]]); return
	var a := held; held = null; main.player.carrying = false; a.reparent(man, false); a.position = Vector3(0.9 - 0.9 * saved, 0.0, -3.1); a.rotation.y = PI; a.scale = Vector3.ONE; a.act = "sit"; saved += 1; Deeds.add(2); GameState.count("rescue"); Sfx.play("complete", -8); if points().size() > 0: main.nav.go(points()[0], "Animals in the water")
	Around.mood(a, "heart", 1.1)
	GameState.toast.emit("%d of 3 are safe" % saved, "It shakes itself, all over you." if saved < 3 else "The rescuer writes your name on the van, in chalk."); if saved >= 3: GameState.coins += 300; _wait = 60.0
func points() -> Array: return stranded.filter(func(q): return is_instance_valid(q[0]) and q[0].get_parent() == q[1]).map(func(q): return q[3])

func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	if _serve.size() > 0: _sell(dt)
	for q in stranded: if is_instance_valid(q[0]) and q[1].global_position.distance_to(main.player.global_position) < 60: q[0].speed = 0.0; q[0].animate(dt)
	if held and is_instance_valid(held) and main.player.vehicle: GameState.toast.emit("Not in a vehicle", "It is too frightened. Walk."); main.player.leave_vehicle()
	_wait -= dt; if _wait > 0: return
	_wait = 5.0; if stranded.size() > 0 and held == null and (saved >= 3 or main.fair.flood < 0.05): arrive(); return
	if main.fair.flood > 0.55 and stranded.is_empty() and _flood_day != GameState.day and Settings.v.get("events", true) and main.life.room == null and main.player.vehicle == null and main.life.busy.is_empty(): start_rescue()
