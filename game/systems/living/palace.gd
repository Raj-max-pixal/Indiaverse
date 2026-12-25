class_name Palace extends Node3D
## The People's Hall of a capital: an own design, no copy of a real building. Wide steps, two rows of pillars and arches, a great dome with four small ones,
## lawn, hedges, flower beds, an iron fence with a gate, guards and visitors. At night it is lit.
const CAPITAL := {"chennai": "Makkal Maaligai", "bengaluru": "Janata Bhavana", "thiruvananthapuram": "Janakeeya Mandiram", "hyderabad": "Praja Mahal", "vijayawada": "Praja Mahal", "mumbai": "Lok Mahal", "delhi": "Jan Bhavan", "jaipur": "Jan Mahal", "puducherry": "Makkal Maaligai", "mysuru": "Janata Bhavana"}
const STONE := {"Karnataka": Color(0.78, 0.74, 0.68), "Rajasthan": Color(0.90, 0.62, 0.48), "Delhi": Color(0.82, 0.62, 0.48), "Tamil Nadu": Color(0.86, 0.52, 0.42), "Telangana": Color(0.92, 0.90, 0.84), "Maharashtra": Color(0.72, 0.66, 0.56)}
var main: Node
var s: Fair.Site
var _lamps: Array = []
var _t := 0.0

static func place(F: Fair) -> void:
	var P := World.P; if not CAPITAL.has(P.id): return
	for r in [36.0, 30.0, 25.0, 20.0]:
		for sl in [0.07, 0.13]:
			var at := F.free_land(r, 90, 1500, sl); if at == Vector3.INF: continue
			var st := Fair.Site.new(); st.kind = "palace"; st.r = r; st.fair = F; st.position = at; st.name_ = CAPITAL[P.id]; st.process_mode = Node.PROCESS_MODE_PAUSABLE; F.add_child(st); F.sites.append(st); F._level(st); var n := Palace.new(); n.main = F.main; n.s = st; st.add_child(n); n.build(F); return

func build(F: Fair) -> void:
	var k := s.r / 36.0; var P := World.P; var e := P.nearest(s.position, 10, 2); var to: Vector3 = (P.along(e[0], e[1])[0] - s.position) if e[0] >= 0 else Vector3.BACK; rotation.y = atan2(to.x, to.z); var c: Color = STONE.get(P.head.state, Color(0.90, 0.86, 0.76)); var W := c.lerp(Color(0.97, 0.95, 0.90), 0.72)
	var hh := func(x: float, z: float) -> float: var q := Basis(Vector3.UP, rotation.y) * Vector3(x, 0, z); return F._y(s, q.x, q.z)
	var top := -99.0; for x in [-22, -11, 0, 11, 22]: for z in [-20, -10, -2]: top = maxf(top, hh.call(x * k, z * k))
	var y0 := top + 1.5; var b := MeshBuilder.new(); var R := Regional.new(); R.b = b; R.d = b; b.xf = Transform3D(Basis().scaled(Vector3(k, k, k)), Vector3(0, y0, 0)); var g0: float = hh.call(0, 6 * k) - y0
	# plinth and steps
	b.box("sandstone", Vector3(0, -2.4, -11), Vector3(47, 4.8, 20), c.darkened(0.08), "fblrt"); b.box("plaster", Vector3(0, 0.03, -11), Vector3(47.5, 0.18, 20.5), W, "fblrt"); var n := maxi(5, int(-g0 / k / 0.17)); for i in n: b.box("sandstone", Vector3(0, -0.17 * (i + 1) - 2.0, -1.0 + 0.34 * (i + 1) - 1.0), Vector3(15.0, 4.0, 2.0), W.darkened(0.03 * (i % 2)), "flrt")
	for sx in [-1, 1]: b.box("sandstone", Vector3(sx * 8.1, -1.6, 0.4), Vector3(1.2, 4.4, 4.0), c, "fblrt"); _lion(b, Vector3(sx * 8.1, 0.6, 1.3), W)
	# two wings, a middle part and end pavilions
	b.box("sandstone", Vector3(0, 4.6, -12.5), Vector3(42, 9.2, 13), c, "fblrt")
	for sx in [-1, 1]:
		b.box("sandstone", Vector3(sx * 20.5, 5.2, -11.0), Vector3(6.4, 10.4, 16.4), c, "fblrt"); b.box("plaster", Vector3(sx * 20.5, 10.5, -11.0), Vector3(7.2, 0.35, 17.2), W, "fblrtd"); _dome(b, Vector3(sx * 20.5, 10.7, -6.4), 2.0, W, c); _dome(b, Vector3(sx * 20.5, 10.7, -15.6), 2.0, W, c)
		for f in 2: _ring(R, b, sx * 20.5, 0.6 + f * 4.9, 2.6, 2.3, 1.0, 0.35, -2.60, W); _hole(b, Vector3(sx * 20.5, 0.6 + f * 4.9, -2.76), 2.6, 2.3, 1.0)
		for i in 5:
			var x: float = sx * (5.4 + i * 2.55 + 1.2)
			for f in 2: _hole(b, Vector3(x, 0.5 + f * 4.5, -5.97), 1.5, 2.1, 0.72); _ring(R, b, x, 0.5 + f * 4.5, 1.5, 2.1, 0.72, 0.18, -5.85, W)
			b.box("plaster", Vector3(x + sx * 1.27, 4.6, -5.4), Vector3(0.42, 9.0, 0.7), W, "flr")
		b.box("plaster", Vector3(sx * 11.4, 4.72, -5.35), Vector3(12.4, 0.34, 1.1), W, "ftd"); b.box("plaster", Vector3(sx * 11.4, 9.25, -5.2), Vector3(12.6, 0.42, 1.5), W, "ftdb"); for i in 20: b.box("plaster", Vector3(sx * (5.6 + i * 0.6), 9.85, -5.0), Vector3(0.16, 0.8, 0.16), W, "fblr")
		b.box("plaster", Vector3(sx * 11.4, 10.3, -5.0), Vector3(12.4, 0.14, 0.34), W, "ftdb")
	# the portico
	b.box("sandstone", Vector3(0, 5.6, -8.0), Vector3(12.4, 11.2, 9), c, "fblrt")
	for i in 6: var x := -5.4 + i * 2.16; b.lathe("plaster", Vector3(x, 0.1, -1.7), [Vector2(0.72, 0), Vector2(0.72, 0.35), Vector2(0.56, 0.55), Vector2(0.50, 4.0), Vector2(0.44, 7.9), Vector2(0.60, 8.1), Vector2(0.50, 8.25), Vector2(0.76, 8.7), Vector2(0.80, 8.9)], 16, W)
	b.box("plaster", Vector3(0, 9.4, -2.3), Vector3(13.0, 0.9, 3.0), W, "fblrd"); b.box("plaster", Vector3(0, 9.95, -2.2), Vector3(13.6, 0.24, 3.4), W, "fblrtd"); for i in 26: b.box("plaster", Vector3(-6.25 + i * 0.5, 9.72, -0.72), Vector3(0.22, 0.22, 0.24), W.darkened(0.05), "flrd")
	for d in 3: _ring(R, b, -3.6 + d * 3.6, 0.1, 2.0, 3.2, 1.0, 0.30, -3.38, W); _hole(b, Vector3(-3.6 + d * 3.6, 0.1, -3.46), 2.0, 3.2, 1.0, Color(0.24, 0.14, 0.08))
	for d in 3: _ring(R, b, -3.6 + d * 3.6, 5.4, 1.7, 1.9, 0.8, 0.24, -3.38, W); _hole(b, Vector3(-3.6 + d * 3.6, 5.4, -3.46), 1.7, 1.9, 0.8)
	# roof: drum, dome, four small domes, flag
	b.box("sandstone", Vector3(0, 12.0, -8.4), Vector3(11.4, 1.7, 8.6), c, "fblrt"); b.lathe("sandstone", Vector3(0, 12.8, -8.4), [Vector2(4.3, 0), Vector2(4.3, 0.4), Vector2(3.9, 0.5), Vector2(3.9, 3.0), Vector2(4.4, 3.2), Vector2(4.4, 3.5), Vector2(3.9, 3.6)], 28, c)
	for i in 14: var a := i * TAU / 14; b.lathe("plaster", Vector3(cos(a) * 4.02, 13.3, -8.4 + sin(a) * 4.02), [Vector2(0.18, 0), Vector2(0.16, 2.5), Vector2(0.24, 2.7)], 8, W)
	b.lathe("plaster", Vector3(0, 16.4, -8.4), [Vector2(3.9, 0), Vector2(4.15, 0.7), Vector2(4.05, 1.7), Vector2(3.5, 2.9), Vector2(2.4, 4.0), Vector2(1.2, 4.7), Vector2(0.55, 5.0), Vector2(0.6, 5.3), Vector2(0.24, 5.6), Vector2(0.34, 5.95), Vector2(0.10, 6.3), Vector2(0, 7.1)], 30, W)
	for q in [[-5.0, -5.0], [5.0, -5.0], [-5.0, -11.8], [5.0, -11.8]]: _dome(b, Vector3(q[0], 11.2, q[1]), 1.15, W, c)
	b.lathe("metal", Vector3(0, 10.1, -1.6), [Vector2(0.07, 0), Vector2(0.05, 6.4), Vector2(0.10, 6.45), Vector2(0, 6.6)], 8, Color(0.85, 0.85, 0.86)); for i in 3: b.quad("cloth", Vector3(0.05, 14.9 + i * 0.46, -1.6), Vector3(2.0, 14.8 + i * 0.46, -1.45), Vector3(2.0, 15.26 + i * 0.46, -1.45), Vector3(0.05, 15.36 + i * 0.46, -1.6), [Color(0.07, 0.42, 0.16), Color(0.96, 0.96, 0.95), Color(0.95, 0.48, 0.12)][i]); b.quad("cloth", Vector3(2.0, 14.8 + i * 0.46, -1.46), Vector3(0.05, 14.9 + i * 0.46, -1.61), Vector3(0.05, 15.36 + i * 0.46, -1.61), Vector3(2.0, 15.26 + i * 0.46, -1.46), [Color(0.07, 0.42, 0.16), Color(0.96, 0.96, 0.95), Color(0.95, 0.48, 0.12)][i])
	b.xf = Transform3D(); _garden(F, b, k, hh, W); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 700; add_child(m)
	var l := Label3D.new(); l.text = String(s.name_).to_upper(); l.font = Style.font(true, 800); l.font_size = 96; l.pixel_size = 0.0085 * k; l.modulate = Color(0.45, 0.30, 0.10); l.outline_size = 0; l.position = Vector3(0, y0 + 9.42 * k, -0.76 * k); add_child(l)
	var body := StaticBody3D.new(); body.collision_layer = 17; body.collision_mask = 0; for q in [[Vector3(0, -2.4, -11), Vector3(47, 5.0, 20)], [Vector3(0, 5, -12.5), Vector3(42, 10, 13)], [Vector3(-20.5, 5, -11), Vector3(6.4, 10, 16.4)], [Vector3(20.5, 5, -11), Vector3(6.4, 10, 16.4)], [Vector3(0, 5, -8), Vector3(12.4, 10, 9)], [Vector3(-8.1, -1.6, 0.4), Vector3(1.2, 6, 4)], [Vector3(8.1, -1.6, 0.4), Vector3(1.2, 6, 4)]]: _solid(body, q[0] * k + Vector3(0, y0, 0), q[1] * k)
	var ramp := CollisionShape3D.new(); var bx := BoxShape3D.new(); var run := 0.34 * n; var fall := 0.17 * n; bx.size = Vector3(15, 0.5, sqrt(run * run + fall * fall) + 0.4) * k; ramp.shape = bx; ramp.transform = Transform3D(Basis(Vector3.RIGHT, atan2(fall, run)), Vector3(0, y0 + (-fall / 2 - 0.17) * k, (-1.0 + run / 2) * k)); body.add_child(ramp)
	for i in 6: _solid(body, Vector3((-5.4 + i * 2.16) * k, y0 + 4 * k, -1.7 * k), Vector3(1.0, 8, 1.0) * k)
	for sx in [-1, 1]: _solid(body, Vector3(sx * 19 * k, hh.call(sx * 19 * k, 27 * k) + 0.8, 27 * k), Vector3(29 * k, 3.0, 0.3))
	add_child(body)
	for i in 10: var x: float = [-3.2, 3.2, -6, -1, 2, 7, 11, -12, 4, -9][i]; var z: float = [26, 26, 19, 14, 20, 12, 22, 17, 9, 10][i]; var q := Basis(Vector3.UP, rotation.y) * Vector3(x * k, 0, z * k); var f := F._man(s, q.x, q.z, rotation.y + ([0.0, 0.0, 2.6, 3.3, 2.9, -2.4, 3.6, 2.2, 3.1, 2.8][i] as float), "man_formal" if i < 2 else "", ["akimbo", "", "selfie", "film", "point", "talk", "look", "", "wave", "talk"][i], 0.0, FlagDay.KHAKI if i < 2 else {}); if i < 2: f.rig.wear_cap()
	for i in 3: var o := OmniLight3D.new(); o.light_color = Color(1.0, 0.78, 0.48); o.omni_range = 21 * k; o.light_energy = 0.0; o.position = Vector3((i - 1) * 15 * k, y0 + 3.0 * k, 5.5 * k); o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 130; o.distance_fade_length = 40; add_child(o); _lamps.append(o)
	var p := Fair.Spot.new(); p.label = "Visit the " + s.name_; p.f = _visit; p.position = Vector3(0, hh.call(0, 15 * k), 15 * k); add_child(p)
func _solid(body: StaticBody3D, p: Vector3, z: Vector3) -> void: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = z; c.shape = x; c.position = p; body.add_child(c)
func _ring(R: Regional, b: MeshBuilder, x: float, y: float, w: float, leg: float, rise: float, t: float, z: float, c: Color) -> void:
	var N := 8; for i in N: var a := PI * i / N; var e := PI * (i + 1) / N; b.quad("plaster", Vector3(x + cos(e) * w / 2, y + leg + sin(e) * rise, z), Vector3(x + cos(a) * w / 2, y + leg + sin(a) * rise, z), Vector3(x + cos(a) * (w / 2 + t), y + leg + sin(a) * (rise + t), z), Vector3(x + cos(e) * (w / 2 + t), y + leg + sin(e) * (rise + t), z), c)
	for q in [-1, 1]: b.box("plaster", Vector3(x + q * (w / 2 + t / 2), y + leg / 2, z - 0.1), Vector3(t, leg, 0.2), c, "flr")
func _hole(b: MeshBuilder, p: Vector3, w: float, leg: float, rise: float, c := Color(0.09, 0.11, 0.14)) -> void:      # dark window glass or a teak door with an arched head
	var m := "glass" if c.r < 0.2 else "wood"; b.box(m, p + Vector3(0, leg / 2, 0), Vector3(w, leg, 0.03), c, "f"); for i in 8: var a := PI * i / 8.0; var e := PI * (i + 1) / 8.0; b.quad(m, p + Vector3(cos(e) * w / 2, leg, 0.015), p + Vector3(cos(a) * w / 2, leg, 0.015), p + Vector3(cos(a) * w / 2, leg + sin(a) * rise, 0.015), p + Vector3(cos(e) * w / 2, leg + sin(e) * rise, 0.015), c)
	for x in [-0.25, 0.0, 0.25]: b.box("wood", p + Vector3(x * w, leg / 2, 0.03), Vector3(0.05, leg, 0.04), c.lightened(0.18), "f")
	b.box("wood", p + Vector3(0, leg, 0.03), Vector3(w, 0.07, 0.04), c.lightened(0.18), "f")
func _dome(b: MeshBuilder, p: Vector3, r: float, W: Color, c: Color) -> void:
	b.lathe("sandstone", p, [Vector2(r * 1.05, 0), Vector2(r * 1.05, r * 0.2), Vector2(r * 0.9, r * 0.25), Vector2(r * 0.9, r * 0.75), Vector2(r * 1.12, r * 0.85), Vector2(r * 1.12, r * 0.95), Vector2(r * 0.9, r)], 16, c); b.lathe("plaster", p + Vector3(0, r, 0), [Vector2(r * 0.9, 0), Vector2(r, r * 0.25), Vector2(r * 0.92, r * 0.62), Vector2(r * 0.6, r * 1.02), Vector2(r * 0.18, r * 1.25), Vector2(r * 0.20, r * 1.34), Vector2(0.03, r * 1.5), Vector2(0, r * 1.8)], 18, W)
func _lion(b: MeshBuilder, p: Vector3, c: Color) -> void:      # a sitting stone lion, simple as the old ones
	b.lathe("granite", p, [Vector2(0.5, 0), Vector2(0.52, 0.3), Vector2(0.42, 0.9), Vector2(0.32, 1.35), Vector2(0, 1.4)], 10, c); b.lathe("granite", p + Vector3(0, 1.25, 0.22), [Vector2(0, 0), Vector2(0.38, 0.12), Vector2(0.46, 0.42), Vector2(0.34, 0.72), Vector2(0, 0.86)], 12, c.darkened(0.06)); b.box("granite", p + Vector3(0, 1.62, 0.66), Vector3(0.30, 0.26, 0.26), c, "flrtd"); for x in [-0.26, 0.26]: b.lathe("granite", p + Vector3(x, 0, 0.48), [Vector2(0.15, 0), Vector2(0.11, 0.2), Vector2(0.12, 1.0)], 8, c)
func _garden(F: Fair, b: MeshBuilder, k: float, hh: Callable, W: Color) -> void:
	var G := Color(0.24, 0.44, 0.13); var lay := func(x0: float, z0: float, x1: float, z1: float, up: float, mat: String, c: Color):
		var nx := maxi(1, int((x1 - x0) / 3.0)); var nz := maxi(1, int((z1 - z0) / 3.0))
		for i in nx: for j in nz: var a := lerpf(x0, x1, float(i) / nx) * k; var c0 := lerpf(x0, x1, float(i + 1) / nx) * k; var d := lerpf(z0, z1, float(j) / nz) * k; var e := lerpf(z0, z1, float(j + 1) / nz) * k; b.quad(mat, Vector3(a, hh.call(a, e) + up, e), Vector3(c0, hh.call(c0, e) + up, e), Vector3(c0, hh.call(c0, d) + up, d), Vector3(a, hh.call(a, d) + up, d), c)
	for sx in [-1, 1]:
		lay.call(4.5 if sx > 0 else -32.0, 3.5, 32.0 if sx > 0 else -4.5, 26.0, 0.07, "cloth", G)
		for i in 9: var x: float = sx * (6.0 + i * 3.0); for z in [5.0, 25.0]: b.box("cloth", Vector3(x * k, hh.call(x * k, z * k) + 0.35, z * k), Vector3(2.7 * k, 0.75, 0.6), Color(0.12, 0.28, 0.08), "fblrt")
		for i in 4: var x: float = sx * (8.5 + i * 6.5); var z := 15.0; var p := Vector3(x * k, hh.call(x * k, z * k), z * k); b.lathe("cloth", p, [Vector2(1.5 * k, 0), Vector2(1.5 * k, 0.16), Vector2(0, 0.24)], 18, Color(0.30, 0.17, 0.10)); for q in 34: var a := q * 2.4; var rr := sqrt(q / 34.0) * 1.35 * k; b.lathe("cloth", p + Vector3(cos(a) * rr, 0.18, sin(a) * rr), [Vector2(0.06, 0), Vector2(0.14, 0.14), Vector2(0.10, 0.24), Vector2(0, 0.28)], 5, [Color(0.90, 0.20, 0.16), Color(0.96, 0.72, 0.12), Color(0.86, 0.32, 0.55), Color(0.95, 0.95, 0.92)][i % 4].lerp(Color(0.2, 0.5, 0.15), 0.25 * (q % 2)))
		for i in 5: var x: float = sx * (5.6 + i * 5.6); var p := Vector3(x * k, hh.call(x * k, 9.5 * k), 9.5 * k); b.lathe("bark", p, [Vector2(0.10, 0), Vector2(0.08, 0.7)], 7, Color(0.36, 0.25, 0.16)); b.lathe("cloth", p + Vector3(0, 0.6, 0), [Vector2(0, 0), Vector2(0.62, 0.35), Vector2(0.70, 0.9), Vector2(0.42, 1.7), Vector2(0, 2.5)], 11, Color(0.13, 0.31, 0.10))
		for i in 15:      # the fence towards the street
			var x: float = sx * (4.6 + i * 1.95); var y: float = hh.call(x * k, 27 * k); var p := Vector3(x * k, y, 27 * k); if i % 3 == 0: b.box("sandstone", p + Vector3(0, 1.1, 0), Vector3(0.55, 2.4, 0.55), W, "fblrt"); b.lathe("plaster", p + Vector3(0, 2.3, 0), [Vector2(0.16, 0), Vector2(0.26, 0.2), Vector2(0.2, 0.42), Vector2(0, 0.52)], 10, W)
			if i < 14: var x2: float = sx * (4.6 + (i + 1) * 1.95); var y2: float = hh.call(x2 * k, 27 * k); for q in 7: var t := (q + 0.5) / 7.0; b.box("metal", Vector3(lerpf(x, x2, t) * k, lerpf(y, y2, t) + 1.05, 27 * k), Vector3(0.035, 1.75, 0.035), Color(0.07, 0.10, 0.08), "fblr"); b.lathe("metal", Vector3(lerpf(x, x2, t) * k, lerpf(y, y2, t) + 1.9, 27 * k), [Vector2(0.05, 0), Vector2(0, 0.18)], 5, Color(0.80, 0.62, 0.22))
			if i < 14: var x2: float = sx * (4.6 + (i + 1) * 1.95); var ym: float = hh.call((x + x2) / 2 * k, 27 * k); for q in [0.35, 1.7]: b.box("metal", Vector3((x + x2) / 2 * k, ym + q, 27 * k), Vector3(1.95 * k, 0.05, 0.05), Color(0.07, 0.10, 0.08), "fbtd")
		b.box("sandstone", Vector3(sx * 3.9 * k, hh.call(sx * 3.9 * k, 27 * k) + 1.7, 27 * k), Vector3(0.95, 3.6, 0.95), W, "fblrt"); _dome(b, Vector3(sx * 3.9 * k, hh.call(sx * 3.9 * k, 27 * k) + 3.5, 27 * k), 0.42, W, W)
	lay.call(-4.4, 1.0, 4.4, 30.0, 0.09, "paving", Color(0.80, 0.70, 0.60))
func _process(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = 1.0; var on := smoothstep(0.35, 0.8, World.night) * float(not main.fair.cut); for l in _lamps: l.light_energy = 2.6 * on; l.visible = on > 0.02
func _visit() -> void: main.life.ask("Guide Meenakshi", "Welcome to the %s. The dome is as high as seven floors. Rules are made inside, promises are made on the steps." % s.name_, [["Take a photo of it", func(): main.life._do("selfie", 2.5, func(): Seen.add("place", s.name_); GameState.toast.emit("A good photo", "%s, the whole dome in one picture." % s.name_), Vector3.INF, INF, "A photo")], ["Who built it?", func(): main.life.ask("Guide Meenakshi", "This one was drawn for Mazindi. You will not find it on any real street. The masons worked three years, the clerk who counts the bricks is still counting.", [["Thank you", main.life.close]])], ["Goodbye", main.life.close]])
