class_name Bazaar extends Node3D
## A narrow market lane under shade cloths: vegetables, spices, cloth shops with full shelves behind glass, steel, brooms and ropes, tyres, crates,
## bulbs on wires, wet patches, a goat and hens. Every seller really sells.
const SIDE := 2.1            # half the lane
var LONG := 30.0             # shorter where a town is built closely
const WHAT := [["vegetable", "Kala's vegetables", "market"], ["cloth", "Sri Pattu textiles", "clothes"], ["spice", "Spices and dry goods", "grocery"], ["steel", "Steel and pots", "gift"], ["fruit", "Fruit from the hills", "market"], ["cloth", "Fashion corner", "clothes"], ["flower", "Flower garlands", "flower"], ["tyre", "Tyres and tubes", ""], ["sweet", "Hot sweets", "bakery"], ["bag", "Bags and belts", "access"], ["vegetable", "Farm fresh", "market"], ["toy", "Toys and balloons", "gift"]]
const SHADE := [Color(0.80, 0.30, 0.16), Color(0.14, 0.40, 0.62), Color(0.90, 0.72, 0.26), Color(0.86, 0.84, 0.76), Color(0.22, 0.46, 0.30), Color(0.62, 0.22, 0.42)]
var _glow: Array = []
var _t := 0.0
var main: Node
static func place(F: Fair) -> void:
	if World.P.head.kind in ["ruins", "island"]: return
	var at := F.free_land(17.5, 50, 1100, 0.09); if at == Vector3.INF: at = F.free_land(17.5, 50, 1500, 0.16)
	var rr := 17.5; if at == Vector3.INF: rr = 12.0; at = F.free_land(rr, 40, 1500, 0.12)
	if at == Vector3.INF: return
	var st := Fair.Site.new(); st.kind = "bazaar"; st.r = rr; st.fair = F; st.position = at; st.process_mode = Node.PROCESS_MODE_PAUSABLE; F.add_child(st); F.sites.append(st); F._level(st); var B := Bazaar.new(); B.LONG = 30.0 if rr > 15 else 20.0; B.main = F.main; st.add_child(B); B.build(F, st)
func build(F: Fair, st: Fair.Site) -> void:
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + 5; var e := P.nearest(st.position, 10, 2); var to: Vector3 = (P.along(e[0], e[1])[0] - st.position) if e[0] >= 0 else Vector3.BACK; rotation.y = atan2(to.x, to.z); var B := Basis(Vector3.UP, rotation.y)
	var hh := func(x: float, z: float) -> float: var q := B * Vector3(x, 0, z); return F._y(st, q.x, q.z)
	var b := MeshBuilder.new(); var n := MeshBuilder.new(); var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; add_child(body)
	for i in int(LONG / 2): for j in 4: var x0 := -SIDE - 1.0 + j * (SIDE * 2 + 2) / 4; var x1 := x0 + (SIDE * 2 + 2) / 4; var z0 := -LONG / 2 + i * 2.0; var z1 := z0 + 2.0; b.quad("paving", Vector3(x0, hh.call(x0, z1) + 0.05, z1), Vector3(x1, hh.call(x1, z1) + 0.05, z1), Vector3(x1, hh.call(x1, z0) + 0.05, z0), Vector3(x0, hh.call(x0, z0) + 0.05, z0), Color(0.56, 0.50, 0.44).darkened(0.10 * r.randf()))
	for i in 4:      # wet patches between the stones
		var x := r.randf_range(-1.4, 1.4); var z := r.randf_range(-LONG * 0.43, LONG * 0.43); var y: float = hh.call(x, z) + 0.056; var w := r.randf_range(0.22, 0.5); var rim := []; for k in 11: rim.append(Vector3(x + cos(TAU * k / 11) * w * r.randf_range(0.65, 1.25), y, z + sin(TAU * k / 11) * w * r.randf_range(0.4, 0.8)))
		for k in 11: b.quad("gloss", Vector3(x, y, z), rim[(k + 1) % 11], rim[k], Vector3(x, y, z), Color(0.30, 0.29, 0.28))
	var NS := int(LONG / 5.0); var W := LONG / NS; var yaw_of := {-1: PI / 2, 1: -PI / 2}; var L: Life = main.life
	for i in NS * 2:
		var s := -1 if i < NS else 1; var z := -LONG / 2 + W * (i % NS + 0.5); var q: Array = WHAT[(i * 5 + absi(hash(P.id)) % 12) % 12]; var y: float = maxf(hh.call(s * (SIDE + 0.2), z), hh.call(s * (SIDE + 2.4), z)); var X := Transform3D(Basis(Vector3.UP, yaw_of[s]), Vector3(s * SIDE, y, z)); b.xf = X; n.xf = X; var col: Color = SHADE[r.randi() % 6]
		b.box("concrete", Vector3(0, 0.0, -1.2), Vector3(W - 0.1, 0.14, 2.5), Color(0.62, 0.60, 0.57), "ft"); _stall(b, n, q[0], W - 0.25, r, col, i); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(W - 0.3, 1.0, 1.0) if q[0] != "cloth" else Vector3(W - 0.3, 2.8, 0.2); c.shape = bx; c.transform = X * Transform3D(Basis(), Vector3(0, bx.size.y / 2, -0.55 if q[0] != "cloth" else -0.35)); body.add_child(c); var wall := CollisionShape3D.new(); var wb := BoxShape3D.new(); wb.size = Vector3(W, 3.0, 0.2); wall.shape = wb; wall.transform = X * Transform3D(Basis(), Vector3(0, 1.5, -2.9)); body.add_child(wall)
		b.xf = Transform3D(); n.xf = Transform3D(); var lab := Label3D.new(); lab.text = q[1]; lab.font = Style.font(false, 800); lab.font_size = 52; lab.pixel_size = minf(0.0052, (W - 0.8) / maxf(1, lab.font.get_string_size(q[1], 0, -1, 52).x)); lab.modulate = Color(1, 0.96, 0.84); lab.outline_size = 0; lab.transform = X * Transform3D(Basis(), Vector3(0, 2.92, 0.06)); lab.visibility_range_end = 60; add_child(lab)
		var g := B * (X * Vector3(r.randf_range(-0.7, 0.7), 0, -1.55)); var m := F._man(st, g.x, g.z, rotation.y + yaw_of[s], "", ["talk", "", "wave", "point"][i % 4]); m.position.y = y + 0.02; if i == 1: F._voice(st, m, "Come, come! Fresh today, cheap today!|Tomatoes, onions, drumsticks!|Touch the cloth, madam, only touch it!|Last price? For you, the last of the last.")
		if q[2] != "": var sp := Fair.Spot.new(); sp.label = "Buy: " + q[1]; sp.f = (func(t, nm): main.store.open([t], nm)).bind(q[2], q[1]); sp.hours = [7, 21]; sp.position = X * Vector3(0, 0, 0.35); add_child(sp)
	# shade cloths over the lane, hung crooked and sagging, with light falling through the gaps
	for i in int(LONG / 2.5):
		var z := -LONG / 2 + 1.3 + i * 2.5 + r.randf_range(-0.2, 0.2); var d := r.randf_range(1.5, 2.15); var c: Color = SHADE[r.randi() % 6]; var y: float = hh.call(0, z) + 3.7 + r.randf_range(-0.15, 0.3); var tilt := r.randf_range(-0.35, 0.35); var N := 6
		for k in N:
			var u := float(k) / N; var v := float(k + 1) / N; var A := func(t: float, side: float) -> Vector3: return Vector3(lerpf(-SIDE - 0.5, SIDE + 0.5, t), y + tilt * (t - 0.5) - 0.42 * sin(PI * t), z + side * d / 2 + 0.10 * sin(t * 5.0 + i))
			b.quad("cloth", A.call(u, 1.0), A.call(v, 1.0), A.call(v, -1.0), A.call(u, -1.0), c); b.quad("cloth", A.call(u, -1.0), A.call(v, -1.0), A.call(v, 1.0), A.call(u, 1.0), c.lightened(0.25))
	for i in NS:      # wires with bulbs, and loose cables
		var z := -LONG * 0.45 + i * LONG * 0.18; var y: float = hh.call(0, z) + 3.35; for k in 6: var u := k / 6.0; var v := (k + 1) / 6.0; var p0 := Vector3(lerpf(-2.6, 2.6, u), y - 0.3 * sin(PI * u), z); var p1 := Vector3(lerpf(-2.6, 2.6, v), y - 0.3 * sin(PI * v), z); n.quad("wire", p0, p1, p1 + Vector3(0, 0.02, 0), p0 + Vector3(0, 0.02, 0), Color(0.06, 0.06, 0.07)); if k % 2: n.lathe("bulb", p0 - Vector3(0, 0.16, 0), [Vector2(0, 0), Vector2(0.05, 0.05), Vector2(0.045, 0.10), Vector2(0.02, 0.15)], 7, Color(1.0, 0.86, 0.60))
		if i % 2: var o := OmniLight3D.new(); o.position = Vector3(0, y - 0.35, z); o.omni_range = 7.5; o.light_color = Color(1.0, 0.82, 0.56); o.light_energy = 0; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 45; o.distance_fade_length = 15; add_child(o); _glow.append(o)
	# things that stand in the way: hand cart, crates, sacks, water cans, stools
	for i in 9:
		var s := -1 if i % 2 else 1; var z := (-12.5 + i * 3.1) * LONG / 30.0; var x := s * (SIDE - 0.42); var y: float = hh.call(x, z) + 0.05
		match i % 5:
			0: for k in 3: n.box("wood", Vector3(x, y + 0.15 + k * 0.30, z + 0.04 * (k % 2)), Vector3(0.55, 0.28, 0.42), Color(0.58, 0.42, 0.25).darkened(0.08 * k), "fblrt")
			1: Shops.sack(n, Vector3(x, y, z), 0.27, 0.62, "rice", i); Shops.sack(n, Vector3(x - s * 0.1, y, z + 0.55), 0.24, 0.5, "dchilli", i + 1)
			2: for k in 2: n.lathe("gloss", Vector3(x, y, z + k * 0.42), [Vector2(0.17, 0), Vector2(0.18, 0.02), Vector2(0.18, 0.36), Vector2(0.07, 0.46), Vector2(0.07, 0.50), Vector2(0, 0.50)], 12, [Color(0.16, 0.44, 0.80), Color(0.84, 0.86, 0.90)][k])
			3: n.box("gloss", Vector3(x, y + 0.42, z), Vector3(0.40, 0.04, 0.40), Color(0.72, 0.12, 0.12), "fblrtd"); n.box("gloss", Vector3(x + s * 0.19, y + 0.68, z), Vector3(0.04, 0.46, 0.40), Color(0.72, 0.12, 0.12), "fblrt"); for k in [[-0.17, -0.17], [0.17, -0.17], [-0.17, 0.17], [0.17, 0.17]]: n.box("gloss", Vector3(x + k[0], y + 0.21, z + k[1]), Vector3(0.035, 0.42, 0.035), Color(0.66, 0.10, 0.10), "fblr")
			4: for k in 3: n.lathe("cloth", Vector3(x, y + 0.01, z + (k - 1) * 0.34), [Vector2(0.13, 0), Vector2(0.17, 0.10), Vector2(0.16, 0.17), Vector2(0.14, 0.17)], 10, Color(0.62, 0.46, 0.26)); Shops.ball(n, Vector3(x, y + 0.17, z + (k - 1) * 0.34), 0.10, [Color(0.80, 0.16, 0.10, 0.05), Color(0.92, 0.60, 0.12, 0.05), Color(0.30, 0.52, 0.16, 0.05)][k])
	# the gate towards the street
	for z in [LONG / 2 + 0.6]:
		var y: float = hh.call(0, z); for s in [-1, 1]: b.box("wood", Vector3(s * 2.9, y + 2.0, z), Vector3(0.16, 4.4, 0.16), Color(0.42, 0.28, 0.16), "fblr"); b.box("signpaint", Vector3(0, y + 4.0, z), Vector3(6.2, 0.80, 0.08), Color(0.70, 0.14, 0.10), "fblrtd"); var l := Label3D.new(); l.text = {"Tamil Nadu": "SANTHAI", "Puducherry": "SANTHAI", "Kerala": "CHANTHA", "Karnataka": "SANTE", "Andhra Pradesh": "SANTHA", "Telangana": "SANTHA"}.get(P.head.state, "BAZAAR") + " · MARKET LANE"; l.font = Style.font(false, 800); l.font_size = 64; l.pixel_size = 0.0075; l.modulate = Color(1, 0.90, 0.55); l.outline_size = 0; l.position = Vector3(0, y + 4.0, z + 0.05); add_child(l)
	for q in [b, n]: var mi := MeshInstance3D.new(); mi.mesh = q.commit(); mi.visibility_range_end = 170 if q == b else 60; add_child(mi)
	for i in 8: var z := (-13.0 + i * 3.7) * LONG / 30.0; var x := (0.7 if i % 2 else -0.7); var g := B * Vector3(x, 0, z); var m := F._man(st, g.x, g.z, rotation.y + (PI / 2 if i % 2 else -PI / 2), "", ["look", "talk", "", "point", "talk", "", "look", "film"][i])
	var go := B * Vector3(1.2, 0, LONG / 2 - 0.5); F._beast(st, "goat", go.x, go.z, 1.2, 1.0, 1); for i in 3: var h := B * Vector3(-1.0 + i * 0.5, 0, -LONG / 2 + 1.0); F._beast(st, "hen", h.x, h.z, 1.4, 1.2, i)
func _stall(b: MeshBuilder, n: MeshBuilder, k: String, W: float, r: RandomNumberGenerator, col: Color, i: int) -> void:      # local: x along the lane, z towards it
	var wall := [Color(0.80, 0.70, 0.52), Color(0.60, 0.72, 0.68), Color(0.82, 0.58, 0.48), Color(0.88, 0.84, 0.74)][i % 4] as Color; b.box("plaster", Vector3(0, 1.6, -2.95), Vector3(W + 0.25, 3.2, 0.18), wall, "fblrt"); for s in [-1, 1]: b.box("plaster", Vector3(s * (W / 2 + 0.06), 1.6, -1.5), Vector3(0.14, 3.2, 3.0), wall.darkened(0.08), "fblrt")
	b.box("metal", Vector3(0, 3.28, -1.35), Vector3(W + 0.3, 0.06, 3.3), Color(0.46, 0.42, 0.40), "fblrtd"); b.box("signpaint", Vector3(0, 2.92, 0.0), Vector3(W - 0.3, 0.52, 0.07), [Color(0.12, 0.32, 0.24), Color(0.52, 0.10, 0.12), Color(0.12, 0.24, 0.46), Color(0.60, 0.34, 0.06)][i % 4], "fblrtd")
	b.quad("cloth", Vector3(-W / 2, 2.35, 0.85), Vector3(W / 2, 2.35, 0.85), Vector3(W / 2, 2.72, -0.05), Vector3(-W / 2, 2.72, -0.05), col); b.quad("cloth", Vector3(W / 2, 2.34, 0.85), Vector3(-W / 2, 2.34, 0.85), Vector3(-W / 2, 2.71, -0.05), Vector3(W / 2, 2.71, -0.05), col.darkened(0.2)); for q in 9: var x := -W / 2 + (q + 0.5) * W / 9; b.quad("cloth", Vector3(x - W / 18, 2.35, 0.851), Vector3(x + W / 18, 2.35, 0.851), Vector3(x + W / 18, 2.35, 0.85), Vector3(x - W / 18, 2.35, 0.85), col); n.quad("cloth", Vector3(x - W / 18, 2.18 - 0.03 * (q % 2), 0.85), Vector3(x + W / 18, 2.18 - 0.03 * (q % 2), 0.85), Vector3(x + W / 18, 2.35, 0.85), Vector3(x - W / 18, 2.35, 0.85), col.lightened(0.15) if q % 2 else Color(0.94, 0.92, 0.86))
	match k:
		"cloth":      # glass front, shelves full of folded cloth, two figures
			b.box("pane", Vector3(-W * 0.18, 1.35, -0.35), Vector3(W * 0.60, 2.3, 0.03), Color(0.75, 0.88, 0.90, 0.14), "f"); b.box("wood", Vector3(0, 0.16, -0.35), Vector3(W - 0.1, 0.34, 0.12), Color(0.34, 0.20, 0.12), "fblrt")
			for y in 5: n.box("wood", Vector3(0, 0.45 + y * 0.46, -2.62), Vector3(W - 0.2, 0.03, 0.46), Color(0.50, 0.33, 0.20), "ftd"); for x in int(W / 0.34): for q in 4: var c := Color.from_hsv(fposmod(x * 0.137 + y * 0.31 + q * 0.09 + i * 0.2, 1.0), 0.55 + 0.25 * r.randf(), 0.45 + 0.45 * r.randf()); n.box("cloth", Vector3(-W / 2 + 0.3 + x * 0.34, 0.52 + y * 0.46 + q * 0.085, -2.58), Vector3(0.29, 0.075, 0.40), c, "ft")
			for s in [-1, 0]: Shops.doll(n, Vector3(s * 0.95 + 0.2, 0.32, -0.85), r, s == 0); 
			for q in 7: Shops.cloth(n, Vector3(W / 2 - 0.35, 2.35, -0.15 - q * 0.32), 0.42, 1.5, r)
		"tyre":
			for x in 4: for y in 2: Shops._ring(n, Vector3(-W / 2 + 0.7 + x * 1.05, 0.55 + y * 0.95, -0.9), 0.36)
			for q in 6: n.lathe("flat", Vector3(W / 2 - 0.6, q * 0.19, -0.6), [Vector2(0.17, 0), Vector2(0.33, 0.02), Vector2(0.35, 0.09), Vector2(0.33, 0.17), Vector2(0.17, 0.18)], 14, Color(0.09, 0.09, 0.10)); n.box("wood", Vector3(0, 1.5, -2.6), Vector3(W - 0.4, 0.04, 0.4), Color(0.4, 0.3, 0.2), "ftd")
		"steel":
			for y in 3: n.box("wood", Vector3(0, 0.6 + y * 0.62, -2.5), Vector3(W - 0.2, 0.03, 0.5), Color(0.48, 0.32, 0.2), "ftd"); for x in int(W / 0.42): Shops.pot(n, Vector3(-W / 2 + 0.35 + x * 0.42, 0.62 + y * 0.62, -2.5), 0.13 + 0.04 * ((x + y) % 2), Shops.STEEL if (x + y) % 3 else Shops.BRASS, (x + y) % 3)
			Shops.table(n, Vector3(0, 0, -0.55), W - 0.3, 0.9, 0.72, Shops.WOOD); for x in int(W / 0.40): Shops.pot(n, Vector3(-W / 2 + 0.45 + x * 0.40, 0.72, -0.5), 0.15, Shops.STEEL, x % 3)
			for x in 7: n.box("wood", Vector3(W / 2 - 0.2 - x * 0.05, 0.8, -0.2), Vector3(0.025, 1.6, 0.025), Color(0.7, 0.5, 0.25), "fblr")
		"bag", "toy":
			Shops.table(n, Vector3(0, 0, -0.55), W - 0.3, 0.9, 0.72, Shops.WOOD); 
			for y in 3:
				for x in int(W / 0.46):
					var p := Vector3(-W / 2 + 0.4 + x * 0.46, 0.95 + y * 0.62, -2.72); var c := Color.from_hsv(fposmod(x * 0.21 + y * 0.37, 1.0), 0.7, 0.35 + 0.4 * r.randf())
					if k == "bag": n.box("cloth", p, Vector3(0.34, 0.36, 0.16), c, "fblrt"); n.box("cloth", p + Vector3(0, 0.24, 0), Vector3(0.18, 0.12, 0.02), c.darkened(0.3), "f")
					else: Shops.ball(n, p, 0.15, Color(c.r, c.g, c.b, 0.1))
			for x in 7:
				if k == "toy": Shops.ball(n, Vector3(-W / 2 + 0.45 + x * 0.55, 0.86, -0.4), 0.12, Color.from_hsv(x / 7.0, 0.7, 0.8, 0.1))
				else: n.box("cloth", Vector3(-W / 2 + 0.5 + x * 0.55, 0.86, -0.5), Vector3(0.38, 0.26, 0.2), Color.from_hsv(x / 7.0, 0.5, 0.35), "fblrt")
		_:
			var goods: Array = {"vegetable": ["tomato", "onion", "greens", "carrot", "potato", "brinjal"], "fruit": ["orange", "apple", "mango", "coconut", "lemon", "apple"], "spice": ["dchilli", "dal", "rice", "dal", "dchilli", "coconut"], "flower": ["marigold", "rose", "jasmine", "marigold", "rose", "jasmine"], "sweet": ["laddu", "bun", "laddu", "bun", "bun", "laddu"]}.get(k, []); var H := int(W / 0.72)
			for row in 3: for x in H: var g: String = goods[(x + row * 2) % goods.size()]; Shops.crate(n, Vector3(-W / 2 + 0.45 + x * 0.72, 0.18 + row * 0.24, -0.35 - row * 0.52), 0.66, 0.50, 0.24, g)
			b.box("wood", Vector3(0, 0.10, -0.85), Vector3(W - 0.15, 0.2, 1.6), Color(0.40, 0.28, 0.17), "flrt"); if k == "fruit": for x in 4: Shops.bananas(n, Vector3(-W / 2 + 0.7 + x * 0.95, 2.2, -0.25), x % 2 == 0)
			if k == "flower": Shops.garlands(n, -W / 2 + 0.2, W / 2 - 0.2, 2.3, -0.1, r)
			else: Shops.strips(n, -W / 2 + 0.3, W / 2 - 0.3, 2.3, -0.2, r)
			for x in int(W / 0.5): Shops.sack(n, Vector3(-W / 2 + 0.4 + x * 0.5, 0, -2.55), 0.22, 0.6, "rice", x)
			Shops._scale(n, Vector3(W / 2 - 0.5, 0.95, -1.2))
func _process(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = 1.0; var on := smoothstep(0.3, 0.75, World.night) * float(not main.fair.cut); for l in _glow: l.light_energy = 1.7 * on; l.visible = on > 0.02
