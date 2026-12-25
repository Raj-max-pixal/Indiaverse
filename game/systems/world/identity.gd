class_name Identity extends Node3D
## What makes one city different from the next: a tech park, towers by the sea, a cotton mill, a night bazaar, net houses and boat yards, fish drying in the sun, and a gated estate.
## All of them are invented buildings on free land, not copies of real ones.
const OF := {"chennai": ["techpark", "estate"], "bengaluru": ["techpark", "estate"], "hyderabad": ["techpark", "estate"], "mumbai": ["towers", "estate"], "delhi": ["towers", "bazaar"], "coimbatore": ["mill", "estate"], "madurai": ["bazaar", "mill"], "kochi": ["boatyard", "bazaar"], "alappuzha": ["boatyard"], "kanyakumari": ["drying", "bazaar"], "colachel": ["drying"], "muttom": ["drying"], "rameswaram": ["drying"], "nagercoil": ["estate", "bazaar"], "visakhapatnam": ["towers", "drying"], "mysuru": ["bazaar", "estate"], "kozhikode": ["bazaar", "boatyard"], "mangaluru": ["drying", "estate"]}
const R := {"techpark": 17.0, "estate": 19.0, "towers": 15.0, "mill": 15.0, "bazaar": 11.0, "boatyard": 12.0, "drying": 10.0}
const NAME := {"techpark": ["Ezhil Tech Park", "Pudhu Byte Campus", "Orbit One"], "estate": ["Marutham Gardens", "Silver Palm Villas", "Lake Breeze Homes"], "towers": ["Neelam Heights", "Tidewater Towers", "Marine One"], "mill": ["Kongu Cotton Mills", "Sakthi Spinners", "Old Loom Works"], "bazaar": ["Night Bazaar", "Lamp Street Market", "Town Bazaar"], "boatyard": ["Backwater Boat Yard", "Vallam Builders", "Net House"], "drying": ["Fish Drying Yard", "Salt and Sun", "Catch of the Coast"]}
var main: Node
var made: Array = []                  # [kind, node, name]
var _b := MeshBuilder.new()
var _n: Node3D
var _body: StaticBody3D
var _folk: Array = []
func clear() -> void:
	for q in made: q[1].queue_free()
	made.clear(); _folk.clear()
func open(P: Place) -> void:
	clear(); if P.head.kind in ["ruins", "island"]: return
	for k in OF.get(P.id, ["estate"] if P.head.kind == "city" else ["bazaar"]):
		var at: Vector3 = main.fair.free_land(R[k], 80, 1100); var sc := 1.0
		if at == Vector3.INF: at = main.fair.free_land(R[k] * 0.72, 80, 1400); sc = 0.72
		if at == Vector3.INF: continue
		main.fair.taken.append([at, R[k] * sc]); _n = Node3D.new(); _n.position = at; _n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(_n); var e := P.nearest(at, 8, 2); if e[0] >= 0: var to: Vector3 = P.along(e[0], e[1])[0] - at; _n.rotation.y = atan2(to.x, to.z)
		_n.scale = Vector3.ONE * sc if sc < 1.0 and k in ["bazaar", "drying", "boatyard"] else Vector3.ONE; if sc < 1.0 and _n.scale.x == 1.0: main.fair.taken.pop_back(); _n.queue_free(); continue
		_body = StaticBody3D.new(); _body.collision_layer = 16; _body.collision_mask = 0; _n.add_child(_body); _b = MeshBuilder.new(); var nm: String = NAME[k][absi(hash(P.id)) % 3]; call("_" + k, nm)
		var m := MeshInstance3D.new(); m.mesh = _b.commit(); m.visibility_range_end = 520; _n.add_child(m); made.append([k, _n, nm])
func _x(m: String, c: Vector3, s: Vector3, col: Color, solid := false, f := "fblrt") -> void:
	_b.box(m, c, s, col, f); if not solid: return
	var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.position = c; _body.add_child(q)
## A basin with moving water: q = [middle, width, depth], f draws the jets into the mesh, m is where the mist hangs.
func _water(q: Array, f: Callable, m: Vector3) -> void:
	var b := MeshBuilder.new(); var h := Vector3(q[1] / 2, 0, q[2] / 2); b.quad("pool", q[0] + Vector3(-h.x, 0, h.z), q[0] + h, q[0] + Vector3(h.x, 0, -h.z), q[0] - h, Color(0.10, 1, 0)); f.call(b); var n := WaterFx.node(b, 170); _n.add_child(n); var p := WaterFx.mist(0.7); p.position = m; _n.add_child(p)
	var s := AudioStreamPlayer3D.new(); s.stream = Sfx.stream("rain"); s.unit_size = 2.5; s.max_distance = 28; s.volume_db = -14; s.autoplay = true; s.position = m; _n.add_child(s)
func _word(t: String, p: Vector3, yaw: float, size := 0.01, c := Color(0.95, 0.95, 0.92)) -> void: var l := Label3D.new(); l.text = t; l.font = Style.font(false, 700); l.font_size = 72; l.pixel_size = size; l.outline_size = 0; l.modulate = c; l.double_sided = false; l.position = p; l.rotation.y = yaw; l.visibility_range_end = 220; _n.add_child(l)
func _use(p: Vector3, t: String, f: Callable, h := []) -> void: var s := Fair.Spot.new(); s.label = t; s.f = f; s.hours = h; s.position = p; _n.add_child(s)
func _who(p: Vector3, yaw: float, look: String, act := "", tint := {}) -> Interior.Person:
	var w := Interior.Person.new(); var t := {"skin": Npc.SKINS[absi(hash(p)) % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][absi(hash(p.x + 3)) % Npc.LOOKS[look][k].size()]
	t.merge(tint, true); w.rig = CharacterRig.make(look, t); w.add_child(w.rig); w.player = main.player; w.act = act; w.yaw = yaw; w.rotation.y = yaw; w.position = p; _n.add_child(w); _folk.append(w); return w
func _floors(c: Vector3, s: Vector3, n: int, glass: Color, slab: Color) -> void:        # a block of n storeys: bands of glass between floors
	var h := s.y / n; for i in n:
		_x("flat", c + Vector3(0, i * h + 0.35, 0), Vector3(s.x + 0.25, 0.7, s.z + 0.25), slab, false, "fblrtd"); _x("glass", c + Vector3(0, i * h + 0.7 + (h - 0.7) / 2, 0), Vector3(s.x, h - 0.7, s.z), glass, false, "fblr")
		for k in int(s.x / 2.4) + 1: for z in [-1, 1]: _b.box("flat", c + Vector3(-s.x / 2 + k * s.x / int(s.x / 2.4), i * h + h / 2 + 0.3, z * (s.z / 2 + 0.03)), Vector3(0.09, h - 0.6, 0.06), slab * 0.7, "fblr")
	_x("flat", c + Vector3(0, s.y + 0.4, 0), Vector3(s.x + 0.3, 0.8, s.z + 0.3), slab); var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.position = c + Vector3(0, s.y / 2, 0); _body.add_child(q)
func _techpark(nm: String) -> void:
	_x("flat", Vector3(0, 0.03, 0), Vector3(30, 0.12, 26), Color(0.52, 0.52, 0.50), false, "t"); _floors(Vector3(-6.5, 0, -5), Vector3(13, 24, 10), 6, Color(0.16, 0.34, 0.42), Color(0.86, 0.87, 0.88)); _floors(Vector3(7.5, 0, -5), Vector3(11, 16, 10), 4, Color(0.18, 0.30, 0.44), Color(0.80, 0.82, 0.84))
	_x("glass", Vector3(1.0, 9.0, -5), Vector3(3.0, 2.6, 4), Color(0.2, 0.4, 0.5), false, "fbtd"); _x("flat", Vector3(-6.5, 3.3, 1.8), Vector3(7, 0.25, 4), Color(0.85, 0.35, 0.10), false, "fblrtd"); for sx in [-9.6, -3.4]: _x("rail", Vector3(sx, 1.6, 3.4), Vector3(0.16, 3.2, 0.16), Color(0.7, 0.7, 0.72))
	_x("sandstone", Vector3(3.2, 1.5, 9), Vector3(4.6, 3.0, 0.5), Color(0.46, 0.44, 0.42), true, "fblrt"); _water([Vector3(3.2, 0.12, 10.2), 4.6, 1.9], func(b): WaterFx.cascade(b, Vector3(3.2, 0.16, 9.27), 4.2, 2.86), Vector3(3.2, 0.4, 9.9)); for s in [-1, 1]: _x("flat", Vector3(3.2 + s * 2.4, 0.2, 10.2), Vector3(0.3, 0.32, 2.2), Color(0.60, 0.58, 0.54), true)
	_x("flat", Vector3(3.2, 0.2, 11.2), Vector3(5.1, 0.32, 0.3), Color(0.60, 0.58, 0.54), true)
	_word(nm, Vector3(-6.5, 23.2, 0.35), 0, 0.022); _word("Block A", Vector3(-6.5, 3.35, 3.85), 0, 0.006); _word("Block B", Vector3(7.5, 3.1, 0.35), 0, 0.008)
	for i in 4: _x("flat", Vector3(-9 + i * 6, 0.25, 9), Vector3(3.6, 0.5, 1.2), Color(0.42, 0.42, 0.40), true); _x("leaf_solid", Vector3(-9 + i * 6, 0.7, 9), Vector3(3.3, 0.6, 0.9), Color(0.30, 0.46, 0.18))
	_who(Vector3(-3, 0.1, 5.5), 0.4, "man_formal", "phone"); _who(Vector3(-1.9, 0.1, 5.9), -1.2, "woman_kurta", "talk"); _who(Vector3(3, 0.1, 6), 2.0, "woman_tee", "drink"); _who(Vector3(-6.5, 0.1, 2.6), 0, "man_shirt", "akimbo", {"top": Color(0.20, 0.26, 0.40)})
	_use(Vector3(-6.5, 0.3, 3.6), "Reception: jobs in this tech park", func(): main.learn.desktop(4), [8, 21])
func _towers(nm: String) -> void:
	_x("flat", Vector3(0, 0.03, 0), Vector3(26, 0.12, 24), Color(0.55, 0.53, 0.50), false, "t")
	for q in [[-6.5, 14], [6.5, 18]]:
		var n: int = q[1]; _floors(Vector3(q[0], 0, -4), Vector3(9, n * 3.2, 9), n, Color(0.20, 0.32, 0.40), Color(0.90, 0.88, 0.83)); for i in range(1, n): for s in [-1, 1]: _x("flat", Vector3(q[0] + s * 2.4, i * 3.2 + 0.2, 1.2), Vector3(2.6, 0.14, 1.4), Color(0.86, 0.84, 0.80), false, "fblrtd"); _x("pane", Vector3(q[0] + s * 2.4, i * 3.2 + 0.75, 1.88), Vector3(2.6, 0.95, 0.03), Color(0.5, 0.7, 0.75), false, "fb"); if (i * 7 + s) % 5 == 0: _x("cloth", Vector3(q[0] + s * 2.4, i * 3.2 + 0.9, 1.7), Vector3(1.2, 0.7, 0.02), Color.from_hsv(fmod(i * 0.17, 1.0), 0.5, 0.8), false, "fb")
	_word(nm, Vector3(0, 3.6, 2.9), 0, 0.012, Color(0.95, 0.80, 0.40)); _x("flat", Vector3(0, 3.6, 2.7), Vector3(7, 1.1, 0.25), Color(0.10, 0.14, 0.20), false, "fblrtd"); for s in [-3.3, 3.3]: _x("flat", Vector3(s, 1.6, 2.7), Vector3(0.3, 3.2, 0.3), Color(0.8, 0.78, 0.72), true)
	_water([Vector3(0, 0.14, 8), 9.0, 4.0], func(b): WaterFx.fountain(b, Vector3(0, 0.18, 8), 1.7, 2.6), Vector3(0, 0.6, 8)); var cr := WaterFx.crown(0.16); cr.position = Vector3(0, 2.55, 8); _n.add_child(cr); for s in [-1, 1]: _x("flat", Vector3(s * 4.7, 0.22, 8), Vector3(0.4, 0.34, 4.8), Color(0.85, 0.83, 0.78), true); _x("flat", Vector3(0, 0.22, 8 + s * 2.2), Vector3(9.8, 0.34, 0.4), Color(0.85, 0.83, 0.78), true)
	_x("flat", Vector3(0, 0.1, 8), Vector3(9.8, 0.1, 4.8), Color(0.85, 0.83, 0.78), false, "t"); _who(Vector3(2.4, 0.1, 4), 0.2, "man_shirt", "akimbo", {"top": Color(0.20, 0.26, 0.40)}); _who(Vector3(-5.5, 0.1, 8), 1.6, "woman_kurta", "yoga")
	_use(Vector3(0, 0.3, 4.2), "Flats to buy or rent", func(): main.dwell.estate())
func _estate(nm: String) -> void:
	_x("flat", Vector3(0, 0.03, 1), Vector3(4.6, 0.12, 34), Color(0.30, 0.30, 0.31), false, "t"); var wc := Color(0.88, 0.83, 0.70)
	for q in [[Vector3(-17, 1.1, 0), Vector3(0.25, 2.2, 34)], [Vector3(17, 1.1, 0), Vector3(0.25, 2.2, 34)], [Vector3(0, 1.1, -17), Vector3(34, 2.2, 0.25)], [Vector3(-10, 1.1, 17), Vector3(14, 2.2, 0.25)], [Vector3(10, 1.1, 17), Vector3(14, 2.2, 0.25)]]: _x("flat", q[0], q[1], wc, true)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0; var c := Vector3(s * 9.5, 0, -8.5 if i < 2 else 6.0); var col: Color = [Color(0.93, 0.90, 0.84), Color(0.82, 0.60, 0.44), Color(0.72, 0.80, 0.80), Color(0.90, 0.80, 0.58)][i]
		_x("flat", c + Vector3(0, 1.6, 0), Vector3(8, 3.2, 8), col, true); _x("flat", c + Vector3(s * 1.0, 4.7, -0.8), Vector3(6, 3.0, 6.4), col * 0.96, true); _x("flat", c + Vector3(0, 3.25, 0), Vector3(8.6, 0.16, 8.6), Color(0.95, 0.94, 0.90), false, "fblrtd"); _x("flat", c + Vector3(s * 1.0, 6.3, -0.8), Vector3(6.8, 0.18, 7.2), Color(0.60, 0.28, 0.20), false, "fblrtd")
		_x("wood", c + Vector3(-s * 4.03, 1.1, 1.5), Vector3(0.06, 2.2, 1.1), Color(0.40, 0.22, 0.12)); for z in [-2.2, 3.2]: _x("glass", c + Vector3(-s * 4.02, 1.7, z), Vector3(0.06, 1.2, 1.4), Color(0.2, 0.3, 0.35))
		_x("glass", c + Vector3(-s * 2.02, 4.8, 0), Vector3(0.06, 1.7, 3.0), Color(0.2, 0.3, 0.35)); _x("pane", c + Vector3(-s * 4.1, 3.8, 0), Vector3(0.04, 0.95, 7.6), Color(0.6, 0.7, 0.7), false, "lr")
		_b.lathe("flat", c + Vector3(s * 2.8, 6.4, -2.6), [Vector2(0.7, 0), Vector2(0.7, 1.1), Vector2(0.2, 1.35), Vector2(0, 1.35)], 14, Color(0.08, 0.08, 0.09)); _x("flat", c + Vector3(-s * 5.4, 0.05, 0), Vector3(1.6, 0.1, 7.6), Color(0.24, 0.38, 0.14), false, "t"); for z in [-3.0, -1.0, 3.4]: _x("leaf_solid", c + Vector3(-s * 5.4, 0.45, z), Vector3(0.9, 0.8, 1.4), Color(0.28, 0.45, 0.18))
	_x("flat", Vector3(-3.6, 1.3, 15.6), Vector3(2.0, 2.6, 2.0), wc, true); _x("glass", Vector3(-2.58, 1.6, 15.6), Vector3(0.05, 1.0, 1.4), Color(0.2, 0.3, 0.35)); for s in [-2.75, 2.75]: _x("flat", Vector3(s, 2.0, 17), Vector3(0.5, 4.0, 0.5), Color(0.55, 0.30, 0.20), true)
	_x("flat", Vector3(0, 4.2, 17), Vector3(6.4, 0.9, 0.4), Color(0.10, 0.26, 0.20), false, "fblrtd"); _word(nm, Vector3(0, 4.2, 17.22), 0, 0.009, Color(1, 0.88, 0.55)); _who(Vector3(-1.9, 0.1, 15.9), 0, "man_shirt", "akimbo", {"top": Color(0.45, 0.38, 0.24)}); _who(Vector3(3.0, 0.1, 2), 1.0, "woman_sari", "look")
	_use(Vector3(-1.4, 0.3, 14.6), "Office: houses to buy or rent", func(): main.dwell.estate())
func _mill(nm: String) -> void:
	var br := Color(0.56, 0.24, 0.16); _x("flat", Vector3(0, 3.0, -4), Vector3(24, 6, 12), br, true); for i in 6: var x := -10.0 + i * 4.0; _b.quad("flat", Vector3(x - 2, 6, 2), Vector3(x + 2, 6, 2), Vector3(x + 2, 8.2, 2), Vector3(x + 2, 8.2, 2), br); _b.quad("flat", Vector3(x - 2, 6, 2), Vector3(x + 2, 8.2, 2), Vector3(x + 2, 8.2, -10), Vector3(x - 2, 6, -10), Color(0.52, 0.54, 0.55)); _b.quad("glass", Vector3(x + 2, 6, 2), Vector3(x + 2, 6, -10), Vector3(x + 2, 8.2, -10), Vector3(x + 2, 8.2, 2), Color(0.25, 0.35, 0.40)); _x("glass", Vector3(x, 3.2, 2.02), Vector3(2.0, 2.6, 0.06), Color(0.22, 0.28, 0.30)); _x("flat", Vector3(x, 4.75, 2.05), Vector3(2.4, 0.3, 0.12), Color(0.86, 0.82, 0.72))
	_b.lathe("flat", Vector3(13.2, 0, -6), [Vector2(1.6, 0), Vector2(1.45, 1.5), Vector2(0.95, 24), Vector2(1.15, 24.3), Vector2(1.15, 25), Vector2(0.8, 25), Vector2(0.8, 24)], 20, br * 1.08); var q := CollisionShape3D.new(); var y := CylinderShape3D.new(); y.radius = 1.6; y.height = 6; q.shape = y; q.position = Vector3(13.2, 3, -6); _body.add_child(q)
	_x("wood", Vector3(0, 1.5, 2.06), Vector3(3.4, 3.0, 0.1), Color(0.14, 0.26, 0.20)); _x("flat", Vector3(0, 5.5, 2.12), Vector3(12, 0.85, 0.1), Color(0.90, 0.86, 0.74)); _word(nm + "   since 1931", Vector3(0, 5.5, 2.19), 0, 0.0095, Color(0.30, 0.10, 0.06))
	for i in 5: _b.lathe("cloth", Vector3(-9 + i * 1.6, 0, 6 + (i % 2)), [Vector2(0, 0), Vector2(0.62, 0.05), Vector2(0.66, 0.6), Vector2(0.5, 1.05), Vector2(0, 1.1)], 14, Color(0.93, 0.92, 0.88))
	for i in 6: _x("cloth", Vector3(3.5 + i * 1.1, 1.3, 7), Vector3(0.95, 1.7, 0.03), Color.from_hsv(i / 6.0, 0.6, 0.75), false, "fblr")
	_x("rail", Vector3(6.3, 2.2, 7), Vector3(7, 0.04, 0.04), Color(0.4, 0.4, 0.4)); for x in [2.8, 9.8]: _x("wood", Vector3(x, 1.1, 7), Vector3(0.1, 2.2, 0.1), Color(0.42, 0.29, 0.17))
	_who(Vector3(-5, 0, 7.5), 2.6, "woman_sari", "carry_load"); _who(Vector3(4, 0, 8), PI, "woman_kurta", "point"); _who(Vector3(-1.2, 0, 3.2), 0, "man_shirt", "akimbo"); _use(Vector3(6, 0.3, 8.6), "Buy clothes from the mill", func(): main.store.open(["clothes"], "From the mill"), [8, 20])
func _ware(k: int, p: Vector3, a: int, z: int) -> void:
	match k:
		0: _b.lathe("flat", p, [Vector2(0.17, 0), Vector2(0, 0.24)], 8, Color.from_hsv(fmod(a * 0.09 + z * 0.02, 1.0), 0.85, 0.80))
		1: _x("cloth", p + Vector3(0, 0.08, 0), Vector3(0.40, 0.14, 0.34), Color.from_hsv(fmod(a * 0.3 + z * 0.13, 1.0), 0.6, 0.8))
		2: _b.lathe("gold", p, [Vector2(0.05, 0), Vector2(0.13, 0.05), Vector2(0.06, 0.16), Vector2(0.11, 0.22), Vector2(0, 0.22)], 10, Color(0.95, 0.72, 0.32))
		3: _b.lathe("flat", p, [Vector2(0, 0), Vector2(0.12, 0.06), Vector2(0.12, 0.14), Vector2(0, 0.2)], 8, [Color(0.85, 0.30, 0.08), Color(0.35, 0.55, 0.12), Color(0.90, 0.70, 0.10)][a])
func _bazaar(nm: String) -> void:
	for i in 8:
		var s := -1.0 if i % 2 == 0 else 1.0; var c := Vector3(s * 5.2, 0, -7.0 + int(i / 2) * 4.2); var col := Color.from_hsv(fmod(i * 0.137, 1.0), 0.65, 0.75); _x("wood", c + Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 3.0), Color(0.42, 0.29, 0.17), true)
		for sx in [-0.9, 0.9]: for z in [-1.6, 1.6]: _x("wood", c + Vector3(sx, 1.3, z), Vector3(0.07, 2.6, 0.07), Color(0.42, 0.29, 0.17))
		for k in 6: _b.quad("cloth", c + Vector3(s * 1.1, 2.7, -1.8 + k * 0.6), c + Vector3(s * 1.1, 2.7, -1.2 + k * 0.6), c + Vector3(-s * 1.5, 2.25, -1.2 + k * 0.6), c + Vector3(-s * 1.5, 2.25, -1.8 + k * 0.6), col if k % 2 else Color(0.93, 0.90, 0.84)); _b.quad("cloth", c + Vector3(s * 1.1, 2.69, -1.2 + k * 0.6), c + Vector3(s * 1.1, 2.69, -1.8 + k * 0.6), c + Vector3(-s * 1.5, 2.24, -1.8 + k * 0.6), c + Vector3(-s * 1.5, 2.24, -1.2 + k * 0.6), col * 0.6)
		for a in 3: for z in 7: _ware(i % 4, c + Vector3(-0.5 + a * 0.5, 0.92, -1.25 + z * 0.42), a, z)
		_b.lathe("bulb", c + Vector3(-s * 1.2, 2.05, 0), [Vector2(0, 0), Vector2(0.09, 0.09), Vector2(0.03, 0.2), Vector2(0, 0.2)], 10, Color(1, 0.80, 0.42)); _who(c + Vector3(s * 1.35, 0, 0), -s * PI / 2, ["man_shirt", "woman_sari", "man_veshti", "woman_elder"][i % 4], ["", "fold", "talk", "clap"][i % 4])
		_use(c + Vector3(-s * 1.7, 0.3, 0), ["Spices", "Cloth", "Brass and gifts", "Fruit"][i % 4], func(): main.store.open([["spices", "grocery"], ["clothes"], ["gift", "electric"], ["vegetables"]][i % 4], nm), [9, 23])
	for z in [-9.4, 8.6]: _x("wood", Vector3(-2.8, 1.9, z), Vector3(0.14, 3.8, 0.14), Color(0.42, 0.29, 0.17)); _x("wood", Vector3(2.8, 1.9, z), Vector3(0.14, 3.8, 0.14), Color(0.42, 0.29, 0.17)); _x("signpaint", Vector3(0, 3.6, z), Vector3(5.8, 0.7, 0.1), Color(0.62, 0.10, 0.10), false, "fblrtd")
	_word(nm, Vector3(0, 3.6, 8.67), 0, 0.0075, Color(1, 0.88, 0.45)); _who(Vector3(-0.6, 0, 1.5), PI, "woman_kurta", "point"); _who(Vector3(0.9, 0, -3), 1.4, "man_tee", "look")
func _boatyard(nm: String) -> void:
	for i in 2: var c := Vector3(-4.5 + i * 8.5, 0, -2); for k in 9: var t := k / 8.0; var w := sin(PI * clampf(t * 0.86 + 0.07, 0, 1)) * 1.35; var y := 0.7 + pow(absf(t - 0.5) * 2, 2.4) * 0.9; for s in [-1, 1]: if k < 8: var t2 := (k + 1) / 8.0; var w2 := sin(PI * clampf(t2 * 0.86 + 0.07, 0, 1)) * 1.35; var y2 := 0.7 + pow(absf(t2 - 0.5) * 2, 2.4) * 0.9; var z := -4.0 + t * 8; var z2 := -4.0 + t2 * 8; for side in [0, 1]: _b.quad("wood", c + Vector3(0, y, z if side == 0 else z2), c + Vector3(0, y2 if side == 0 else y, z2 if side == 0 else z), c + Vector3(s * (w2 if side == 0 else w), (y2 if side == 0 else y) + 0.85, z2 if side == 0 else z), c + Vector3(s * (w if side == 0 else w2), (y if side == 0 else y2) + 0.85, z if side == 0 else z2), Color(0.46, 0.28, 0.14) * (1.0 if i == 0 else 0.7))
	for i in 2: for z in [-4.5, 0.5]: _x("wood", Vector3(-4.5 + i * 8.5, 0.35, z), Vector3(2.6, 0.7, 0.25), Color(0.40, 0.28, 0.17)); 
	for i in 2: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(2.4, 1.8, 7.5); q.shape = x; q.position = Vector3(-4.5 + i * 8.5, 0.9, -2); _body.add_child(q)
	for sx in [-8.6, 0.0, 8.2]: for z in [-7, 3]: _x("wood", Vector3(sx, 2.3, z), Vector3(0.2, 4.6, 0.2), Color(0.42, 0.29, 0.17), true)
	for s in [-1, 1]: _b.quad("flat", Vector3(-9.4, 4.4, -2 + s * 5.8), Vector3(9.0, 4.4, -2 + s * 5.8), Vector3(9.0, 6.2, -2), Vector3(-9.4, 6.2, -2), Color(0.45, 0.34, 0.20)); _b.quad("flat", Vector3(9.0, 4.39, -2 + s * 5.8), Vector3(-9.4, 4.39, -2 + s * 5.8), Vector3(-9.4, 6.19, -2), Vector3(9.0, 6.19, -2), Color(0.30, 0.22, 0.13))
	for i in 4: _x("cloth", Vector3(-6 + i * 3.4, 1.2, 7), Vector3(2.9, 1.5, 0.03), Color(0.24, 0.40, 0.36), false, "fb")
	for i in 5: _x("wood", Vector3(-7.7 + i * 3.4, 1.0, 7), Vector3(0.1, 2.0, 0.1), Color(0.42, 0.29, 0.17))
	_x("signpaint", Vector3(0, 4.1, 3.9), Vector3(6, 0.7, 0.08), Color(0.05, 0.30, 0.42), false, "fblrtd"); _word(nm, Vector3(0, 4.1, 3.96), 0, 0.0075); _who(Vector3(-2.6, 0, -1.5), -PI / 2, "man_veshti", "sweep"); _who(Vector3(6.4, 0, 1), -2.2, "man_tee", "lift"); _who(Vector3(1.4, 0, 6.2), 0, "man_veshti", "talk"); _use(Vector3(0, 0.3, 4.8), "Learn to mend nets · ₹120 for an hour", func(): _shift("mending nets", 120), [7, 18])
func _drying(nm: String) -> void:
	for i in 5: for k in 2:
		var c := Vector3(-6.4 + i * 3.2, 0, -3.0 + k * 4.6); for sx in [-1.1, 1.1]: for z in [-1.4, 1.4]: _x("wood", c + Vector3(sx, 0.4, z), Vector3(0.07, 0.8, 0.07), Color(0.45, 0.33, 0.20)); _x("cloth", c + Vector3(0, 0.8, 0), Vector3(2.4, 0.03, 3.0), Color(0.42, 0.50, 0.52), true, "fblrtd")
		for a in 6: for z in 9: _b.box("gloss", c + Vector3(-0.95 + a * 0.38, 0.84, -1.3 + z * 0.32), Vector3(0.26, 0.03, 0.09), Color(0.62, 0.62, 0.60) * (0.8 + 0.05 * ((a * 3 + z) % 5)), "fblrt"); _b.box("gloss", c + Vector3(-0.95 + a * 0.38 + 0.16, 0.84, -1.3 + z * 0.32), Vector3(0.06, 0.02, 0.12), Color(0.45, 0.45, 0.44), "t")
	_x("wood", Vector3(0, 1.5, -7.2), Vector3(7, 3, 2.4), Color(0.50, 0.42, 0.32), true); _x("flat", Vector3(0, 3.15, -7.2), Vector3(8, 0.2, 3.4), Color(0.38, 0.28, 0.16), false, "fblrtd"); _x("signpaint", Vector3(0, 2.4, -5.97), Vector3(5, 0.6, 0.05), Color(0.05, 0.30, 0.42)); _word(nm, Vector3(0, 2.4, -5.93), 0, 0.0065)
	for i in 4: _b.lathe("flat", Vector3(6.6 - i * 0.7, 0, 5.6), [Vector2(0.22, 0), Vector2(0.32, 0.4), Vector2(0.34, 0.42), Vector2(0.28, 0.42), Vector2(0, 0.38)], 14, Color(0.56, 0.42, 0.24))
	_who(Vector3(-4.8, 0, -0.8), 0, "woman_sari", "sweep"); _who(Vector3(1.6, 0, 4.0), PI, "woman_elder", "kneel"); _who(Vector3(5.0, 0, 5.2), -2.2, "man_veshti", "carry_load")
	_use(Vector3(0, 0.3, 4.2), "Turn the fish for an hour · ₹90", func(): _shift("turning fish in the sun", 90), [6, 18]); _use(Vector3(5.2, 0.3, 6.3), "Buy dried sardines · ₹80", _dried, [6, 19])
func _shift(what: String, n: int) -> void:
	if GameState.energy < 0.12: GameState.toast.emit("Too tired", "Sit in the shade first."); return
	if int(GameState.more.get("yard", -1)) == GameState.day: GameState.toast.emit("Enough for today", "Come tomorrow, there is always work."); return
	main.life._do("sweep", 4.0, func(): GameState.more["yard"] = GameState.day; GameState.energy -= 0.08; main.life.skip(1.0); main.dwell._paid(n, "One hour of " + what))
func _process(_dt: float) -> void:
	if made.is_empty() or Engine.get_process_frames() % 10 != 0: return
	var p: Vector3 = main.player.global_position; var out: bool = main.life.room == null; for w in _folk: if is_instance_valid(w): var on: bool = out and w.global_position.distance_to(p) < 60 and GameState.hour > 6 and GameState.hour < 22; w.visible = on; w.set_process(on)
func _dried() -> void: if main.life.pay(80, "Dried fish"): Goods.give("sardine"); GameState.toast.emit("Dried sardines", "They keep for weeks. So does the smell.")
