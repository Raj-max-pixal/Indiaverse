class_name Landmarks
## Original models of famous places, built from code at their surveyed positions and sizes.
const M := "carving"
static func build(p: Place) -> Node3D:
	var root := Node3D.new(); root.name = "Landmarks"
	for l in p.head.landmarks:
		var b := ChunkBuilder.new(); b.P = p; b.O = Vector3(l.p[0], l.p[1], l.p[2]); b.r.seed = hash(l.type + str(l.p)); var f := Callable(Landmarks, "_" + l.type); if not f.is_valid(): continue
		f.call(b, l); var n := Node3D.new(); n.position = b.O; n.rotation.y = l.yaw; root.add_child(n)
		for q in [b.base, b.detail]:
			if q.surfs.is_empty(): continue
			var m := MeshInstance3D.new(); m.mesh = q.commit(); n.add_child(m); if q == b.detail: m.visibility_range_end = 420.0
		var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; for s in b.solids: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s[1]; c.shape = x; c.transform = s[0]; body.add_child(c)
		n.add_child(body)
		if l.name != "": n.set_meta("title", l.name)
	return root
static func at(b: ChunkBuilder, p: Vector3, yaw := 0.0) -> void: b.base.xf = Transform3D(Basis(Vector3.UP, yaw), p); b.detail.xf = b.base.xf
static func blob(b: ChunkBuilder, m: String, c: Vector3, rad: Vector3, col: Color, rot := Vector3.ZERO, seg := 14, rings := 9) -> void:
	var k: Transform3D = b.base.xf; b.base.xf = k * Transform3D(Basis.from_euler(rot) * Basis.from_scale(rad), c); var pr := []; for i in rings + 1: var a := PI * i / rings - PI / 2; pr.append(Vector2(cos(a), sin(a)))
	b.base.lathe(m, Vector3.ZERO, pr, seg, col); b.base.xf = k
static func dome(b: ChunkBuilder, m: String, c: Vector3, rad: float, h: float, col: Color, seg := 18, onion := 0.0) -> void:
	var pr := [Vector2(rad * 0.92, 0)]; for i in range(1, 9): var a := PI / 2 * i / 8; pr.append(Vector2(rad * cos(a) * (1.0 + onion * sin(a * 2.0)), h * sin(a)))
	b.base.lathe(m, c, pr, seg, col)
static func cyl(b: ChunkBuilder, m: String, c: Vector3, r0: float, r1: float, h: float, col: Color, seg := 14) -> void: b.base.lathe(m, c, [Vector2(r0, 0), Vector2(r1, h)], seg, col)
## A flat wall pierced look: dark pointed arch panels with a raised frame.
static func arch(b: ChunkBuilder, x: float, y: float, z: float, w: float, h: float, frame: Color, dark := Color(0.06, 0.05, 0.05), pointed := true) -> void:
	var n := 7; var s := h - w * (0.62 if pointed else 0.5); b.detail.quad("flat", Vector3(x - w / 2, y, z), Vector3(x + w / 2, y, z), Vector3(x + w / 2, y + s, z), Vector3(x - w / 2, y + s, z), dark)
	for i in n:
		var u0 := float(i) / n * 2 - 1; var u1 := float(i + 1) / n * 2 - 1; var f := func(u: float) -> float: return (h - s) * ((1.0 - pow(absf(u), 1.7)) if pointed else sqrt(maxf(0, 1 - u * u)))
		var a := Vector3(x + u0 * w / 2, y + s, z); var c := Vector3(x + u1 * w / 2, y + s, z); b.detail.quad("flat", a, c, c + Vector3.UP * f.call(u1), a + Vector3.UP * f.call(u0), dark)
		var up := 0.12 * w; b.detail.quad("plaster", a + Vector3(0, f.call(u0), 0.05), c + Vector3(0, f.call(u1), 0.05), c + Vector3(0, f.call(u1) + up, 0.05), a + Vector3(0, f.call(u0) + up, 0.05), frame)
	for q in [-1, 1]: b.detail.box("plaster", Vector3(x + q * w * 0.54, y + s / 2, z), Vector3(w * 0.09, s, 0.14), frame, "flr")
static func ring(b: ChunkBuilder, n: int, f: Callable) -> void: 
	var k: Transform3D = b.base.xf
	for i in n: b.base.xf = k * Transform3D(Basis(Vector3.UP, TAU * i / n), Vector3.ZERO); b.detail.xf = b.base.xf; f.call(i)
	b.base.xf = k; b.detail.xf = k

static func gopuram(b: ChunkBuilder, w: float, d: float, tiers: int, h: float, gate := true, stone_ := false) -> void:
	var y := 0.0; var stone := Color(0.80, 0.70, 0.56)
	if gate:
		for s in [-1, 1]: b.base.box("carving", Vector3(s * (w / 2 - 2.55), 2.9, 0), Vector3(5.1, 5.8, d), stone.darkened(0.12), "fblr", true); b.base.box("concrete", Vector3(s * (w / 2 - 2.55), 0.45, 0), Vector3(5.4, 0.9, d + 0.3), stone, "fblrt", true); b.base.box("concrete", Vector3(s * (w / 2 - 2.55), 3.0, 0), Vector3(5.25, 0.3, d + 0.15), stone.lightened(0.2), "fblrtd")
		b.base.box("carving", Vector3(0, 6.3, 0), Vector3(w + 0.4, 1.0, d + 0.4), stone, "fblrtd"); y = 6.8; b.base.quad("flat", Vector3(-2.4, 0, -d / 2 + 0.3), Vector3(-0.3, 0, -d / 2 - 2.0), Vector3(-0.3, 5.6, -d / 2 - 2.0), Vector3(-2.4, 5.6, -d / 2 + 0.3), Color(0.36, 0.20, 0.10))
	var th := (h - y) / (tiers + 1.2); var cols := [Color(0.93, 0.60, 0.42), Color(0.55, 0.78, 0.78), Color(0.96, 0.80, 0.45), Color(0.72, 0.66, 0.86), Color(0.90, 0.55, 0.60), Color(0.60, 0.80, 0.58)]; var fig := [Color(0.10, 0.45, 0.72), Color(0.92, 0.28, 0.20), Color(0.98, 0.76, 0.15), Color(0.10, 0.58, 0.38), Color(0.88, 0.36, 0.58), Color(0.96, 0.92, 0.84)]
	if stone_: for i in 6: cols[i] = Color(0.88, 0.80, 0.62).darkened(i * 0.03); fig[i] = Color(0.84, 0.75, 0.56).darkened(i * 0.05)
	for t in tiers:
		var k0 := 1 - t * 0.62 / tiers; var k1 := 1 - (t + 0.8) * 0.62 / tiers; var w0 := w * k0; var d0 := d * k0; var tc: Color = cols[t % 6]; b.base.taper("carving", y, y + th * 0.80, w0 * 0.94, d0 * 0.94, w * k1 * 0.94, d * k1 * 0.94, tc, tc.darkened(0.25)); b.base.box("plaster", Vector3(0, y + th * 0.88, 0), Vector3(w * k1 + 0.35, th * 0.16, d * k1 + 0.35), tc.lightened(0.3), "fblrtd")
		for side in 4:   # painted figures under little arched niches
			var kx := b.detail.xf; var len := w0 if side % 2 == 0 else d0; var out := (d0 if side % 2 == 0 else w0) / 2 * 0.96; b.detail.xf = kx * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(0, y, 0)); var n := int(len / 0.95)
			for f in n:
				var x := (f + 0.5) * len / n - len / 2; var c: Color = fig[(f + t * 2 + side) % 6]; var mid := f == n / 2 and side % 2 == 0; var s := th / 2.4 * (1.25 if mid else 1.0)
				if mid: b.detail.box("flat", Vector3(x, 0.9 * s, out), Vector3(1.0 * s, 1.9 * s, 0.3), Color(0.12, 0.07, 0.06), "flrt"); continue
				b.detail.box("flat", Vector3(x, 0.35 * s, out + 0.05), Vector3(0.34, 0.7, 0.26) * s, c.darkened(0.15), "flrt"); b.detail.box("flat", Vector3(x, 0.92 * s, out + 0.05), Vector3(0.44, 0.46, 0.28) * s, c, "flrt"); b.detail.lathe("flat", Vector3(x, 1.15 * s, out + 0.06), [Vector2(0.06, 0) * s, Vector2(0.14, 0.12) * s, Vector2(0.13, 0.25) * s, Vector2(0.16, 0.30) * s, Vector2(0.0, 0.58) * s], 7, c.lightened(0.25)); if f % 2: b.detail.lathe("flat", Vector3(x + len / n / 2, 0, out), [Vector2(0.10, 0) * s, Vector2(0.09, 1.5 * s), Vector2(0.17 * s, 1.6 * s)], 6, Color(0.97, 0.9, 0.72))
			b.detail.xf = kx
		y += th
	# barrel vault crown with gold finials
	var cw := w * 0.40; var cd := d * 0.42; var n := 10; var top := th * 1.1
	for k in n:
		var a0 := PI * k / n; var a1 := PI * (k + 1) / n; var p0 := Vector2(cos(a0) * cd / 2, sin(a0) * top + 0.0); var p1 := Vector2(cos(a1) * cd / 2, sin(a1) * top); b.base.quad("carving", Vector3(-cw / 2, y + p0.y, p0.x), Vector3(cw / 2, y + p0.y, p0.x), Vector3(cw / 2, y + p1.y, p1.x), Vector3(-cw / 2, y + p1.y, p1.x), Color(0.95, 0.72, 0.38))
		for s in [-1, 1]:
			var a := Vector3(s * cw / 2, y, 0); var b_ := Vector3(s * cw / 2, y + p0.y, p0.x); var c := Vector3(s * cw / 2, y + p1.y, p1.x); var red := Color(0.85, 0.30, 0.20)
			if s > 0: b.base.quad("flat", a, b_, c, a, red)
			else: b.base.quad("flat", a, c, b_, a, red)
	for k in tiers: b.base.lathe("gold", Vector3((k - (tiers - 1) / 2.0) * cw / tiers, y + top, 0), [Vector2(0.05, -0.1), Vector2(0.18, 0.08), Vector2(0.22, 0.25), Vector2(0.08, 0.42), Vector2(0.12, 0.5), Vector2(0.0, 0.95)], 8, Color.WHITE)

static func _gopuram(b: ChunkBuilder, l: Dictionary) -> void:
	var w: float = l.w; var d: float = l.d; var h: float = l.h; var gate := h > 15.0; gopuram(b, w, d, int(l.tiers), h, gate, l.has("stone"))
	if gate: for s in [-1, 1]: b.solid(Vector3(s * (w / 2 - 2.55), 3, 0), Vector3(5.1, 6, d)); if w > 11: b.base.box(M, Vector3(s * (w / 4 - 1.3 + 0.0), 2.9, 0), Vector3(w / 2 - 2.6, 5.8, d), Color(0.70, 0.61, 0.49), "fblr", true); b.solid(Vector3(s * (w / 4 - 0.0), 3, 0), Vector3(w / 2 - 5.0, 6, d))
	if gate: b.solid(Vector3(0, 9, 0), Vector3(w, 5, d))
	else: b.solid(Vector3(0, h / 2, 0), Vector3(w, h, d))
static func _temple_wall(b: ChunkBuilder, l: Dictionary) -> void:
	var w: float = l.w; var d: float = l.d; var H := 6.5
	for e in 4:
		var L := w if e % 2 == 0 else d; var o := (d if e % 2 == 0 else w) / 2; at(b, Vector3.ZERO, e * PI / 2 + 0.0)
		for s in [-1, 1]:
			var a: float = 14.0; var ln: float = L / 2 - a; var n := int(ln / 1.6); for k in n: b.base.box("plaster", Vector3(s * (a + (k + 0.5) * ln / n), H / 2 - 1, o), Vector3(ln / n, H + 2, 0.8), Color(0.62, 0.12, 0.08) if k % 2 else Color(0.90, 0.87, 0.80), "fbt", true)
			b.solid(Vector3(s * (a + ln / 2), H / 2 - 1, o), Vector3(ln, H + 2, 0.8))
static func _lighthouse_tri(b: ChunkBuilder, l: Dictionary) -> void:      # Marina lighthouse: a three-sided red and white tower
	var h: float = l.h; b.base.box("plaster", Vector3(0, 2, 0), Vector3(15, 5, 15), Color(0.88, 0.86, 0.80), "fblrt", true); b.solid(Vector3(0, 2, 0), Vector3(15, 5, 15)); var rad := 5.4
	for k in 9:
		var y0 := 4.5 + (h - 9) * k / 9; var y1 := 4.5 + (h - 9) * (k + 1) / 9; var c := Color(0.74, 0.12, 0.09) if k % 2 == 0 else Color(0.93, 0.92, 0.88)
		for s in 3: var a0 := TAU * s / 3 + 0.3; var a1 := TAU * (s + 1) / 3 + 0.3; b.base.quad("plaster", Vector3(cos(a1) * rad, y0, sin(a1) * rad), Vector3(cos(a0) * rad, y0, sin(a0) * rad), Vector3(cos(a0) * rad, y1, sin(a0) * rad), Vector3(cos(a1) * rad, y1, sin(a1) * rad), c)
		for s in 3: var a := TAU * (s + 0.5) / 3 + 0.3; at(b, Vector3(cos(a) * rad * 0.5, 0, sin(a) * rad * 0.5), PI / 2 - a); b.detail.quad("glass", Vector3(-0.5, y0 + 1, 0.03), Vector3(0.5, y0 + 1, 0.03), Vector3(0.5, y0 + 3, 0.03), Vector3(-0.5, y0 + 3, 0.03), Color(0.1, 0.13, 0.15, 0.6)); at(b, Vector3.ZERO)
	cyl(b, "concrete", Vector3(0, h - 4.5, 0), 6.4, 6.4, 0.5, Color(0.8, 0.8, 0.78), 20); b.base.lathe("concrete", Vector3(0, h - 4.0, 0), [Vector2(6.4, 0), Vector2(0, 0.05)], 20, Color(0.7, 0.7, 0.68)); cyl(b, "metal", Vector3(0, h - 4, 0), 6.3, 6.3, 1.1, Color(0.75, 0.75, 0.75), 20); cyl(b, "bulb", Vector3(0, h - 4, 0), 1.7, 1.7, 3.2, Color(0.9, 0.95, 1)); dome(b, "flat", Vector3(0, h - 0.8, 0), 2.1, 1.6, Color(0.70, 0.12, 0.09))
static func spire(b: ChunkBuilder, c: Vector3, w: float, h: float, col: Color) -> void:
	var k: Transform3D = b.base.xf; b.base.xf = k.translated_local(c); b.base.taper("plaster", 0, h, w, w, 0.12, 0.12, col); for x in [-1, 1]: for z in [-1, 1]: b.base.xf = k.translated_local(c + Vector3(x * w / 2, 0, z * w / 2)); b.base.taper("plaster", 0, h * 0.24, w * 0.18, w * 0.18, 0.03, 0.03, col)
	b.base.xf = k; b.base.box("gold", c + Vector3(0, h + 0.9, 0), Vector3(0.12, 1.9, 0.12)); b.base.box("gold", c + Vector3(0, h + 1.2, 0), Vector3(0.9, 0.12, 0.12))
static func nave(b: ChunkBuilder, w: float, L: float, h: float, col: Color, roof: Color) -> void:     # church body along +z, front at z = 0
	b.base.box("plaster", Vector3(0, h / 2 - 0.5, -L / 2), Vector3(w, h + 1, L), col, "fblr", true); b.solid(Vector3(0, h / 2, -L / 2), Vector3(w, h, L)); var t := h + w * 0.55
	for s in [-1, 1]:
		var a := Vector3(-s * (w / 2 + 0.4), h - 0.2, 0.0); var c := Vector3(-s * (w / 2 + 0.4), h - 0.2, -L)
		if s > 0: b.base.quad("rooftile", c, a, Vector3(0, t, 0), Vector3(0, t, -L), roof)
		else: b.base.quad("rooftile", a, c, Vector3(0, t, -L), Vector3(0, t, 0), roof)
	b.base.quad("plaster", Vector3(-w / 2, h, 0), Vector3(w / 2, h, 0), Vector3(0, t - 0.2, 0), Vector3(-w / 2, h, 0), col); b.base.quad("plaster", Vector3(w / 2, h, -L), Vector3(-w / 2, h, -L), Vector3(0, t - 0.2, -L), Vector3(w / 2, h, -L), col)
	var k: Transform3D = b.base.xf; for s in 2: b.detail.xf = k * Transform3D(Basis(Vector3.UP, PI / 2 if s else -PI / 2), Vector3(0, 0, -L / 2)); for i in int(L / 4.5): arch(b, -L / 2 + 2.4 + i * 4.5, 1.4, w / 2 + 0.04, 1.5, h * 0.62, col.lightened(0.2), Color(0.10, 0.14, 0.22))
	b.detail.xf = k
static func _cathedral(b: ChunkBuilder, l: Dictionary) -> void:     # San Thome: white neo-gothic, one tall spire
	var c := Color(0.94, 0.94, 0.92); nave(b, 17, 46, 12, c, Color(0.80, 0.55, 0.48)); b.base.box("plaster", Vector3(-6.4, 12, 1), Vector3(7, 25, 7), c, "fblrt", true); b.solid(Vector3(-6.4, 8, 1), Vector3(7, 17, 7)); spire(b, Vector3(-6.4, 24.5, 1), 7, float(l.h) - 26, c); b.base.box("plaster", Vector3(6.4, 8, 0.5), Vector3(5, 17, 5), c, "fblrt", true); b.solid(Vector3(6.4, 8, 0.5), Vector3(5, 17, 5)); spire(b, Vector3(6.4, 16.5, 0.5), 5, 8, c)
	for y in [2.0, 9.0, 16.0]: arch(b, -6.4, y, 4.55, 2.2, 5.2, c.lightened(0.3), Color(0.12, 0.15, 0.22)); 
	arch(b, 0, 0, 0.06, 3.4, 6.5, c, Color(0.22, 0.12, 0.07)); arch(b, 6.4, 3, 3.05, 1.8, 5.5, c, Color(0.12, 0.15, 0.22))
static func _church(b: ChunkBuilder, _l: Dictionary) -> void:       # Mount Carmel, Munnar
	var c := Color(0.93, 0.90, 0.82); nave(b, 11, 24, 7, c, Color(0.75, 0.42, 0.34)); for s in [-1, 1]: b.base.box("plaster", Vector3(s * 5.2, 5.5, 0.6), Vector3(3.4, 12, 3.4), c, "fblrt", true); b.solid(Vector3(s * 5.2, 5, 0.6), Vector3(3.4, 11, 3.4)); spire(b, Vector3(s * 5.2, 11.5, 0.6), 3.4, 6, Color(0.70, 0.34, 0.28)); arch(b, s * 5.2, 5, 2.35, 1.2, 3.4, c, Color(0.12, 0.14, 0.18))
	arch(b, 0, 0, 0.06, 2.6, 4.8, c, Color(0.24, 0.13, 0.07)); b.detail.lathe("glass", Vector3(0, 7.6, 0.0), [Vector2(1.1, 0), Vector2(1.1, 0.1)], 16, Color(0.2, 0.3, 0.5, 0.7))
static func _vivekananda(b: ChunkBuilder, _l: Dictionary) -> void:  # the memorial on its sea rock
	var st := Color(0.80, 0.60, 0.50); for i in 26: var a := i * 2.4; var q := 24.0 + 9.0 * sin(i * 1.7); blob(b, "rock", Vector3(cos(a) * q * 1.25, -1.2 + sin(i) * 0.7, sin(a) * q * 0.85), Vector3(9 + sin(i * 3.1) * 3, 3.2 + sin(i * 2.2), 8), Color(1.5, 1.4, 1.3), Vector3(0.1 * sin(i), i, 0.1 * cos(i)), 9, 6)
	b.base.box("sandstone", Vector3(0, 0.4, 0), Vector3(62, 5.2, 40), Color(1.1, 0.95, 0.85), "fblrt"); b.solid(Vector3(0, 0.4, 0), Vector3(62, 5.2, 40)); at(b, Vector3(-4, 3, 0)); b.base.box(M, Vector3(0, 4.2, 0), Vector3(26, 8.4, 15), st, "fblr", true); b.solid(Vector3(0, 4, 0), Vector3(26, 8, 15)); b.base.box("concrete", Vector3(0, 8.7, 0), Vector3(28, 0.7, 17), Color(0.75, 0.42, 0.34), "fblrtd")
	for s in 2: b.detail.xf = b.base.xf * Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO); for i in 7: arch(b, -11 + i * 3.7, 0.4, 7.55, 1.7, 5.8, st.lightened(0.25))
	at(b, Vector3(-13, 11.7, 0)); b.base.box(M, Vector3(0, 1.4, 0), Vector3(8.5, 3, 8.5), st, "fblr"); at(b, Vector3(-13, 14.6, 0)); for k in 5: b.base.taper(M, k * 1.7, k * 1.7 + 1.5, 8 - k * 1.25, 8 - k * 1.25, 7.2 - k * 1.25, 7.2 - k * 1.25, st.lightened(0.06 * (k % 2)))
	dome(b, M, Vector3(0, 8.3, 0), 2.2, 2.4, Color(0.82, 0.45, 0.34), 16, 0.18); cyl(b, "gold", Vector3(0, 10.5, 0), 0.25, 0.02, 1.8, Color.WHITE, 8); at(b, Vector3(18, 3, 6)); b.base.box(M, Vector3(0, 2.4, 0), Vector3(10, 4.8, 9), st, "fblr", true); b.solid(Vector3(0, 2.4, 0), Vector3(10, 4.8, 9)); b.base.taper("concrete", 4.8, 7.6, 11.5, 10.5, 5, 4, Color(0.75, 0.42, 0.34)); at(b, Vector3.ZERO)
static func _thiruvalluvar(b: ChunkBuilder, _l: Dictionary) -> void:  # stone poet, 29 m on an 11.6 m pedestal
	var s := Color(0.84, 0.80, 0.72); for i in 12: var a := i * 2.4; blob(b, "rock", Vector3(cos(a) * 13, -1.0, sin(a) * 11), Vector3(7, 2.8, 6), Color(1.5, 1.4, 1.3), Vector3(0, i, 0.1), 9, 6)
	b.base.box("sandstone", Vector3(0, 0.3, 0), Vector3(24, 4.2, 22), Color(1.0, 0.92, 0.80), "fblrt"); b.solid(Vector3(0, 0.3, 0), Vector3(24, 4.2, 22)); b.base.box(M, Vector3(0, 6.6, 0), Vector3(15, 8.6, 14), s.darkened(0.1), "fblrt", true); b.solid(Vector3(0, 6.6, 0), Vector3(15, 8.6, 14)); b.base.box("concrete", Vector3(0, 10.9, 0), Vector3(16.4, 0.9, 15.4), s, "fblrtd"); for e in 4: b.detail.xf = Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3.ZERO); for i in 3: arch(b, -4.6 + i * 4.6, 3, 7.1 if e % 2 == 0 else 7.6, 2.0, 6, s.lightened(0.2))
	at(b, Vector3(0, 11.3, 0)); var g := "granite"; var sc := Color(1.25, 1.35, 1.5)
	b.base.lathe(g, Vector3(0, 0, 0), [Vector2(3.0, 0), Vector2(3.1, 0.8), Vector2(2.6, 1.4), Vector2(2.75, 6), Vector2(2.7, 10.5), Vector2(2.35, 13), Vector2(2.55, 14.6)], 18, sc, sc.darkened(0.1), 1); blob(b, g, Vector3(0.25, 17.6, 0), Vector3(2.75, 4.3, 1.9), sc, Vector3(0, 0, -0.05)); blob(b, g, Vector3(0, 21.0, 0), Vector3(3.5, 1.4, 1.6), sc); cyl(b, g, Vector3(0, 21.6, 0.1), 0.95, 0.85, 1.8, sc); blob(b, g, Vector3(0, 24.7, 0.25), Vector3(1.45, 1.95, 1.6), sc)
	blob(b, g, Vector3(0, 23.2, 1.35), Vector3(0.95, 1.9, 0.62), sc.darkened(0.08), Vector3(0.12, 0, 0)); blob(b, g, Vector3(0, 27.0, -0.35), Vector3(0.85, 1.0, 0.85), sc.darkened(0.05)); blob(b, g, Vector3(0, 24.9, 1.85), Vector3(0.24, 0.45, 0.3), sc); for x in [-0.55, 0.55]: blob(b, "flat", Vector3(x, 25.15, 1.62), Vector3(0.24, 0.10, 0.1), Color(0.25, 0.22, 0.2))
	blob(b, g, Vector3(-3.4, 18.9, 0.5), Vector3(0.85, 2.7, 0.9), sc, Vector3(-0.35, 0, -0.10)); blob(b, g, Vector3(-3.3, 18.6, 2.4), Vector3(0.65, 2.3, 0.65), sc, Vector3(0.9, 0, 0.1)); blob(b, g, Vector3(-3.2, 20.6, 3.9), Vector3(0.62, 0.8, 0.3), sc); for i in 3: blob(b, g, Vector3(-3.55 + i * 0.34, 21.7, 3.95), Vector3(0.14, 0.75, 0.14), sc, Vector3.ZERO, 7, 5)
	blob(b, g, Vector3(3.4, 18.7, 0.3), Vector3(0.85, 2.7, 0.9), sc, Vector3(-0.2, 0, 0.12)); blob(b, g, Vector3(2.9, 16.3, 1.6), Vector3(0.62, 2.0, 0.62), sc, Vector3(1.2, -0.3, 0)); b.base.box(g, Vector3(1.9, 16.6, 3.0), Vector3(2.4, 0.9, 1.0), sc.lightened(0.1)); at(b, Vector3.ZERO)
static func _gandhi(b: ChunkBuilder, _l: Dictionary) -> void:      # memorial mandapam with a central ribbed spire
	var c := Color(0.92, 0.80, 0.66); b.base.box("concrete", Vector3(0, 0.3, 0), Vector3(27, 1.6, 27), Color(0.8, 0.76, 0.7), "fblrt"); b.solid(Vector3(0, 0.3, 0), Vector3(27, 1.6, 27)); b.base.box("plaster", Vector3(0, 4.3, 0), Vector3(20, 6.8, 20), c, "fblrt", true); b.solid(Vector3(0, 4.3, 0), Vector3(20, 6.8, 20))
	for e in 4: b.detail.xf = Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3.ZERO); for i in 4: arch(b, -7.2 + i * 4.8, 1.2, 10.05, 2.6, 5.2, Color(0.95, 0.92, 0.86))
	b.base.lathe("plaster", Vector3(0, 7.7, 0), [Vector2(5.4, 0), Vector2(5.8, 2.5), Vector2(5.2, 6), Vector2(3.8, 10), Vector2(2.1, 13.5), Vector2(1.0, 15), Vector2(1.7, 15.4), Vector2(1.2, 16.2), Vector2(0, 17.2)], 16, c, Color(0.86, 0.60, 0.46), 1); for x in [-1, 1]: for z in [-1, 1]: b.base.lathe("plaster", Vector3(x * 8, 7.7, z * 8), [Vector2(1.7, 0), Vector2(1.8, 1.4), Vector2(1.2, 3.5), Vector2(0.3, 5), Vector2(0, 5.8)], 12, c)
static func _jatayu(b: ChunkBuilder, _l: Dictionary) -> void:      # the fallen bird of the Ramayana, about 60 m long, lying on its back
	var c := Color(0.86, 0.74, 0.58); var g := "sandstone"; var d := c.darkened(0.12); b.base.box("sandstone", Vector3(0, -8.8, 0), Vector3(66, 18, 34), Color(0.95, 0.88, 0.78), "fblrt"); b.solid(Vector3(0, -8.8, 0), Vector3(66, 18, 34))
	blob(b, g, Vector3(2, 5.0, 0), Vector3(17, 6.6, 8.2), c, Vector3(0, 0, 0.05), 22, 14); b.solid(Vector3(2, 4, 0), Vector3(28, 8, 13)); blob(b, g, Vector3(-13, 6.0, 0), Vector3(8, 4.6, 5.6), c, Vector3(0, 0, -0.35), 18); blob(b, g, Vector3(-20, 8.6, 0.6), Vector3(5.2, 3.8, 3.9), c, Vector3(0, 0, -0.5), 18)
	b.base.xf = Transform3D(Basis(Vector3.BACK, PI * 0.62), Vector3(-23, 11.2, 0.6)); b.base.lathe(g, Vector3.ZERO, [Vector2(2.3, 0), Vector2(2.0, 2.2), Vector2(1.2, 4.6), Vector2(0.45, 6.4), Vector2(0, 7.2)], 12, Color(0.92, 0.66, 0.34)); b.base.xf = Transform3D(); for s in [-1, 1]: blob(b, "flat", Vector3(-21.6, 10.6, 0.6 + s * 3.2), Vector3(0.75, 0.42, 0.5), Color(0.16, 0.12, 0.10)); blob(b, g, Vector3(-21.5, 11.4, 0.6 + s * 3.0), Vector3(1.7, 0.4, 0.9), d, Vector3(0, 0, -0.3))
	for i in 15:       # one great wing spread over the rock; the other was cut off
		var t := i / 14.0; var a := lerpf(-0.55, 1.15, t); var L := lerpf(17, 23, sin(t * PI)); b.base.xf = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.10), Vector3(-6 + t * 10, 4.2 - t * 1.4, 5)); b.base.quad(g, Vector3(-1.4, 0, 0) + Vector3(0, 0, L), Vector3(1.4, 0, L), Vector3(1.5, 1.1, 0), Vector3(-1.5, 1.1, 0), c.darkened(0.16 * (i % 2))); b.base.box(g, Vector3(0, 0.1, L / 2), Vector3(0.35, 0.8, L), d, "tlr")
	for i in 11: b.base.xf = Transform3D(Basis(Vector3.UP, PI / 2 + lerpf(-0.42, 0.42, i / 10.0)) * Basis(Vector3.RIGHT, 0.14), Vector3(16, 4.6, 0)); b.base.quad(g, Vector3(-1.2, 0, 17), Vector3(1.2, 0, 17), Vector3(1.1, 0.8, 0), Vector3(-1.1, 0.8, 0), c.darkened(0.14 * (i % 2)))
	b.base.xf = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 6.5, -6)); b.base.lathe(g, Vector3.ZERO, [Vector2(3.4, 0), Vector2(2.8, 1.6), Vector2(0, 2.2)], 12, Color(0.80, 0.48, 0.36)); b.base.xf = Transform3D()
	for s in [-1, 1]:
		b.base.xf = Transform3D(); blob(b, g, Vector3(10, 11.5, s * 4), Vector3(2.4, 4.2, 2.4), c, Vector3(0, 0, -0.3)); cyl(b, g, Vector3(11.0, 14.6, s * 4), 0.95, 0.75, 5.4, Color(0.92, 0.70, 0.40)); for k in 4: var a := k * TAU / 4; b.base.xf = Transform3D(Basis(Vector3(cos(a), 0, sin(a)), 0.9), Vector3(11.0, 19.6, s * 4)); b.base.lathe(g, Vector3.ZERO, [Vector2(0.45, 0), Vector2(0.42, 2.2), Vector2(0, 3.8)], 8, Color(0.90, 0.68, 0.38))
	b.base.xf = Transform3D()
	for i in 90: var u: float = b.r.randf() * TAU; var v: float = b.r.randf_range(0.15, 1.2); var p := Vector3(2 + 16.8 * cos(u) * cos(v), 5 + 6.7 * sin(v), 8.3 * sin(u) * cos(v)); b.detail.xf = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(cos(u) * cos(v) * 0.5, sin(v), sin(u) * cos(v)).normalized())), p); b.detail.box(g, Vector3.ZERO, Vector3(1.9, 0.22, 1.2), d.lightened(b.r.randf() * 0.12), "tfblr")
static func _tea_factory(b: ChunkBuilder, _l: Dictionary) -> void:
	var c := Color(0.86, 0.84, 0.78); for k in 2: at(b, Vector3(0, 0, k * 15 - 7)); b.base.box("tin", Vector3(0, 5, 0), Vector3(46, 11, 13), c, "fblr", true); b.solid(Vector3(0, 5, 0), Vector3(46, 11, 13)); b.base.quad("tin", Vector3(-23.6, 10.2, 7), Vector3(23.6, 10.2, 7), Vector3(23.6, 13.6, 0), Vector3(-23.6, 13.6, 0), Color(0.70, 0.32, 0.26)); b.base.quad("tin", Vector3(23.6, 10.2, -7), Vector3(-23.6, 10.2, -7), Vector3(-23.6, 13.6, 0), Vector3(23.6, 13.6, 0), Color(0.70, 0.32, 0.26))
	at(b, Vector3(0, 0, 8)); for f in 3: for i in 14: b.detail.quad("glass", Vector3(-21.6 + i * 3.2, 1.2 + f * 3.0, 6.55), Vector3(-19.4 + i * 3.2, 1.2 + f * 3.0, 6.55), Vector3(-19.4 + i * 3.2, 3.1 + f * 3.0, 6.55), Vector3(-21.6 + i * 3.2, 3.1 + f * 3.0, 6.55), Color(0.14, 0.18, 0.2, fposmod(i * 0.37 + f * 0.2, 1.0)))
	at(b, Vector3.ZERO); cyl(b, "concrete", Vector3(20, 0, -16), 1.0, 0.7, 19, Color(0.75, 0.45, 0.38), 12)
static func _houseboat(b: ChunkBuilder, _l: Dictionary) -> void:    # kettuvallam
	var w := Color(0.24, 0.15, 0.09); at(b, Vector3(0, 0.62 - b.O.y, 0)); var st := [[-12.0, 0.3, 2.2], [-9.5, 1.8, 1.2], [-5, 2.5, 0.85], [5, 2.5, 0.85], [9.5, 1.8, 1.2], [12, 0.3, 2.2]]
	for i in 5:
		var A = st[i]; var B = st[i + 1]
		for s in [-1, 1]:
			var p := [Vector3(s * A[1] * 0.6, -0.4, A[0]), Vector3(s * B[1] * 0.6, -0.4, B[0]), Vector3(s * B[1], B[2], B[0]), Vector3(s * A[1], A[2], A[0])]; if s > 0: p = [p[1], p[0], p[3], p[2]]
			b.base.quad("flat", p[0], p[1], p[2], p[3], w)
		b.base.quad("flat", Vector3(-A[1], A[2] - 0.1, A[0]), Vector3(-B[1], B[2] - 0.1, B[0]), Vector3(B[1], B[2] - 0.1, B[0]), Vector3(A[1], A[2] - 0.1, A[0]), Color(0.45, 0.32, 0.2))
	var th := Color(0.70, 0.56, 0.36); for k in 12: var a0 := PI * k / 12; var a1 := PI * (k + 1) / 12; var P0 := Vector2(cos(a0) * 2.7, 1.9 + sin(a0) * 2.2); var P1 := Vector2(cos(a1) * 2.7, 1.9 + sin(a1) * 2.2); b.base.quad("rooftile", Vector3(P0.x, P0.y, -7), Vector3(P0.x, P0.y, 7.5), Vector3(P1.x, P1.y, 7.5), Vector3(P1.x, P1.y, -7), th); b.base.quad("flat", Vector3(P0.x, P0.y - 0.05, 7.5), Vector3(P0.x, P0.y - 0.05, -7), Vector3(P1.x, P1.y - 0.05, -7), Vector3(P1.x, P1.y - 0.05, 7.5), th.darkened(0.55))
	for s in [-1, 1]: b.base.box("flat", Vector3(s * 2.45, 1.4, -1), Vector3(0.1, 1.3, 11), th.darkened(0.25)); for i in 4: b.detail.box("glass", Vector3(s * 2.5, 1.65, -5 + i * 2.6), Vector3(0.05, 0.8, 1.1), Color(0.1, 0.14, 0.15, 0.8))
	b.solid(Vector3(0, 1.5, 0), Vector3(5, 3.5, 22)); at(b, Vector3.ZERO)
static func _bus_stand(b: ChunkBuilder, _l: Dictionary) -> void:
	var c := Color(0.80, 0.78, 0.72)       # long passenger shelter: raised platform, round columns, flat roof with a red band
	b.base.box("plaster", Vector3(0, 0.1, 30), Vector3(46, 0.5, 9), Color(0.62, 0.60, 0.56), "fblrt"); b.solid(Vector3(0, 0.1, 30), Vector3(46, 0.5, 9)); b.base.box("plaster", Vector3(0, 5.1, 30), Vector3(49, 0.45, 12), c, "fblrtd")
	for z in [23.9, 36.1]: b.base.box("flat", Vector3(0, 5.35, z), Vector3(49.2, 1.1, 0.22), Color(0.62, 0.08, 0.07), "fblrtd")
	for i in 7:
		var x := -21.0 + i * 7.0
		for z in [27.0, 33.5]: cyl(b, "plaster", Vector3(x, 0.3, z), 0.24, 0.24, 4.7, c, 10); b.solid(Vector3(x, 2.6, z), Vector3(0.5, 4.7, 0.5))
		if i < 6: b.detail.box("flat", Vector3(x + 3.5, 0.78, 31.4), Vector3(4.2, 0.08, 0.5), Color(0.30, 0.34, 0.40), "fblrtd"); b.detail.box("flat", Vector3(x + 3.5, 0.55, 31.4), Vector3(3.6, 0.42, 0.08), Color(0.2, 0.2, 0.22)); b.detail.box("flat", Vector3(x + 3.5, 1.12, 31.68), Vector3(4.2, 0.45, 0.05), Color(0.30, 0.34, 0.40))
static func _chariot(b: ChunkBuilder, _l: Dictionary) -> void:      # stone chariot and pillared halls of the Vittala temple
	var s := Color(0.84, 0.72, 0.55); var g := "granite"; b.base.box(g, Vector3(0, 0.1, 0), Vector3(5.4, 0.8, 7.5), s, "fblrt"); for x in [-1, 1]: for z in [-1, 1]: var k: Transform3D = b.base.xf; b.base.xf = Transform3D(Basis(Vector3.BACK, -x * PI / 2), Vector3(x * 1.9, 1.5, z * 1.8)); b.base.lathe(g, Vector3.ZERO, [Vector2(1.05, 0), Vector2(1.05, 0.42), Vector2(0.8, 0.45), Vector2(0.35, 0.42), Vector2(0.3, 0.62), Vector2(0, 0.64)], 18, s.darkened(0.1)); b.base.xf = k
	b.base.box(M, Vector3(0, 2.1, 0), Vector3(3.6, 1.6, 5.2), s, "fblrt"); b.base.box(M, Vector3(0, 4.3, 0), Vector3(2.8, 3.0, 3.6), s, "fblr"); b.base.box(g, Vector3(0, 6.0, 0), Vector3(4.2, 0.4, 5.0), s, "fblrtd"); b.base.taper(M, 6.2, 7.6, 2.6, 3.2, 1.4, 1.8, s); for z in [-1, 1]: b.detail.xf = Transform3D(Basis(Vector3.UP, 0 if z > 0 else PI), Vector3.ZERO); arch(b, 0, 2.9, 1.83, 1.1, 2.3, s.lightened(0.1))
	for x in [-0.8, 0.8]: blob(b, g, Vector3(x, 1.5, 3.9), Vector3(0.5, 0.7, 1.0), s); blob(b, g, Vector3(x, 2.1, 4.8), Vector3(0.36, 0.55, 0.4), s); cyl(b, g, Vector3(x, 0.4, 4.2), 0.2, 0.2, 0.9, s, 6)
	b.solid(Vector3(0, 3, 0), Vector3(5, 6, 8)); for h in [[0, -30, 26, 24], [-27, -4, 14, 16], [27, -4, 14, 16]]:
		at(b, Vector3(h[0], 0, h[1])); b.base.box(g, Vector3(0, 0.3, 0), Vector3(h[2], 1.9, h[3]), s.darkened(0.1), "fblrt"); b.solid(Vector3(0, 0.3, 0), Vector3(h[2], 1.9, h[3])); var nx := int(h[2] / 3.2); var nz := int(h[3] / 3.2)
		for i in nx: for j in nz: var c := Vector3((i + 0.5) * h[2] / nx - h[2] / 2.0, 1.25, (j + 0.5) * h[3] / nz - h[3] / 2.0); b.base.box(M, c + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8), s, "fblr"); b.base.lathe(g, c + Vector3(0, 1, 0), [Vector2(0.27, 0), Vector2(0.24, 1.0), Vector2(0.33, 1.15), Vector2(0.24, 1.3), Vector2(0.26, 2.2), Vector2(0.55, 2.7)], 8, s); b.solid(c + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
		b.base.box(g, Vector3(0, 5.2, 0), Vector3(h[2] + 1.0, 0.7, h[3] + 1.0), s, "fblrtd"); b.base.box(M, Vector3(0, 5.9, 0), Vector3(h[2], 0.8, h[3]), s.lightened(0.05), "fblrt")
	at(b, Vector3.ZERO)
static func _palace(b: ChunkBuilder, _l: Dictionary) -> void:       # Mysore Palace: arcades, pink domes, five-storey tower
	var c := Color(0.92, 0.86, 0.74); var pk := Color(0.66, 0.24, 0.24); var g := Color(0.82, 0.76, 0.62); b.base.box("concrete", Vector3(0, 0, 0), Vector3(82, 2.4, 52), Color(0.78, 0.74, 0.66), "fblrt"); b.solid(Vector3(0, 0, 0), Vector3(82, 2.4, 52)); at(b, Vector3(0, 1.2, 0))
	b.base.box("plaster", Vector3(0, 5, -3), Vector3(74, 10, 38), c, "fblr", true); b.solid(Vector3(0, 7, -3), Vector3(74, 14, 38)); b.base.box("plaster", Vector3(0, 12, -5), Vector3(66, 5, 32), c.lightened(0.05), "fblrt"); b.base.box("concrete", Vector3(0, 10, -3), Vector3(76, 0.6, 40), g, "fblrtd"); b.base.box("concrete", Vector3(0, 14.6, -5), Vector3(68, 0.5, 34), g, "fblrtd")
	b.base.box("plaster", Vector3(0, 5, 18.5), Vector3(24, 10, 5), c, "fblrt", true); arch(b, 0, 0, 21.05, 7.5, 9.0, c.lightened(0.3), Color(0.10, 0.07, 0.05)); for s in [-1, 1]: for i in 3: arch(b, s * (14.5 + i * 7.6), 0, 16.06, 5.4, 8.4, c.lightened(0.3), Color(0.12, 0.08, 0.06))
	for s in [-1, 1]: arch(b, s * 8.6, 0, 21.05, 3.4, 7.5, c.lightened(0.3), Color(0.12, 0.08, 0.06))
	for i in 16: arch(b, -30 + i * 4, 10.7, 11.06, 2.2, 3.4, Color(0.95, 0.92, 0.84), Color(0.12, 0.14, 0.16)); 
	for s in [-1, 1]:
		b.detail.xf = b.base.xf * Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3.ZERO); for i in 6: arch(b, -14 + i * 5.6 + (3 if s > 0 else -3), 0.6, 37.05, 3.4, 7.5, c.lightened(0.3), Color(0.12, 0.08, 0.06))
		b.detail.xf = b.base.xf
	for x in [-1, 1]: for z in [-1, 1]: var p := Vector3(x * 34, 0, -3 + z * 16.5); b.base.lathe("plaster", p, [Vector2(5, 0), Vector2(5, 17), Vector2(5.6, 17.3), Vector2(5.6, 18), Vector2(4.6, 18.1)], 8, c); dome(b, "plaster", p + Vector3(0, 18, 0), 5.0, 5.6, pk, 20, 0.14); cyl(b, "gold", p + Vector3(0, 23.4, 0), 0.4, 0.03, 2.6, Color.WHITE, 8); b.solid(p + Vector3(0, 8, 0), Vector3(9, 16, 9))
	for x in [-20, -10, 10, 20]: b.base.lathe("plaster", Vector3(x, 14.8, 9), [Vector2(2, 0), Vector2(2, 3), Vector2(2.4, 3.2)], 8, c); dome(b, "plaster", Vector3(x, 18, 9), 2.2, 2.8, pk, 14, 0.14); cyl(b, "gold", Vector3(x, 20.7, 9), 0.2, 0.02, 1.4, Color.WHITE, 6)
	for k in 5: var w := 13.0 - k * 1.7; b.base.box("plaster", Vector3(0, 16.4 + k * 4.2, -4), Vector3(w, 4.2, w), c, "fblr"); b.base.box("concrete", Vector3(0, 18.5 + k * 4.2, -4), Vector3(w + 1.0, 0.4, w + 1.0), g, "fblrtd"); for e in 4: b.detail.xf = b.base.xf * Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(0, 0, -4)); for i in 3: arch(b, (i - 1) * w * 0.3, 14.9 + k * 4.2, w / 2 + 0.05, w * 0.2, 2.8, c.lightened(0.3), Color(0.12, 0.13, 0.15))
	b.detail.xf = b.base.xf; dome(b, "gold", Vector3(0, 35.6, -4), 3.1, 5.2, Color.WHITE, 20, 0.12); cyl(b, "gold", Vector3(0, 40.6, -4), 0.3, 0.02, 3, Color.WHITE, 8); at(b, Vector3.ZERO)
static func minaret(b: ChunkBuilder, p: Vector3, r0: float, h: float, col: Color, tiers := 4) -> void:
	for k in tiers: var y := h * 0.82 * k / tiers; var hh := h * 0.82 / tiers; b.base.lathe("plaster", p + Vector3(0, y, 0), [Vector2(r0 * (1 - k * 0.07), 0), Vector2(r0 * (0.95 - k * 0.07), hh)], 14, col); b.base.lathe("plaster", p + Vector3(0, y + hh - 0.7, 0), [Vector2(r0, 0), Vector2(r0 * 1.35, 0.5), Vector2(r0 * 1.35, 1.1), Vector2(r0, 1.1)], 14, col.lightened(0.1))
	b.base.lathe("plaster", p + Vector3(0, h * 0.82, 0), [Vector2(r0 * 0.75, 0), Vector2(r0 * 0.75, h * 0.05)], 14, col); dome(b, "plaster", p + Vector3(0, h * 0.87, 0), r0 * 0.85, h * 0.085, col.lightened(0.05), 14, 0.2); cyl(b, "gold", p + Vector3(0, h * 0.95, 0), 0.14, 0.02, h * 0.05, Color.WHITE, 6)
static func _charminar(b: ChunkBuilder, l: Dictionary) -> void:
	var c := Color(0.86, 0.79, 0.62); var h: float = l.h; var s := 10.0; b.base.box("concrete", Vector3(0, 0.1, 0), Vector3(27, 0.7, 27), Color(0.72, 0.68, 0.6), "fblrt"); b.solid(Vector3(0, 0.0, 0), Vector3(27, 0.9, 27))
	for x in [-1, 1]: for z in [-1, 1]: b.base.box("plaster", Vector3(x * 7.8, 7, z * 7.8), Vector3(4.6, 14, 4.6), c, "fblr", true); b.solid(Vector3(x * 8.4, 7, z * 8.4), Vector3(6, 14, 6)); minaret(b, Vector3(x * 9.4, 0, z * 9.4), 2.3, h, c)
	for e in 4:       # four great arches, open through the middle
		var k := Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3.ZERO); b.base.xf = k; b.detail.xf = k; var n := 12; var W := 11.0; var y0 := 7.0; var y1 := 14.0; for i in n: var u0 := float(i) / n * 2 - 1; var u1 := float(i + 1) / n * 2 - 1; var a := Vector3(u0 * W / 2, y0 + 5.6 * (1.0 - pow(absf(u0), 1.8)), 10.1); var q := Vector3(u1 * W / 2, y0 + 5.6 * (1.0 - pow(absf(u1), 1.8)), 10.1); b.base.quad("plaster", a, q, Vector3(q.x, y1, 10.1), Vector3(a.x, y1, 10.1), c); b.base.quad("plaster", q - Vector3(0, 0, 4.4), a - Vector3(0, 0, 4.4), Vector3(a.x, y1, 5.7), Vector3(q.x, y1, 5.7), c); b.base.quad("plaster", a - Vector3(0, 0, 4.4), q - Vector3(0, 0, 4.4), q, a, c.darkened(0.25))
		for sd in [-1, 1]: b.base.box("plaster", Vector3(sd * 6.3, 10.2, 8.0), Vector3(1.7, 7.6, 4.3), c, "fblr")
		b.base.box("plaster", Vector3(0, 14.3, 10.2), Vector3(16.5, 0.6, 0.9), c.lightened(0.15), "ftd"); for i in 7: arch(b, -6.3 + i * 2.1, 15.2, 10.16, 1.35, 3.4, c.lightened(0.2), Color(0.10, 0.08, 0.06)); 
		for i in 11: arch(b, -6.8 + i * 1.36, 20.0, 10.16, 0.85, 1.8, c.lightened(0.2), Color(0.16, 0.13, 0.10))
		b.base.box("plaster", Vector3(0, 22.6, 10.0), Vector3(16.5, 0.9, 0.5), c.lightened(0.1), "ftb")
		b.detail.lathe("flat", Vector3(0, 12.4 + 0.6, 10.2), [Vector2(0.9, 0), Vector2(0, 0.01)], 12, Color(0.9, 0.9, 0.85))
	at(b, Vector3.ZERO); b.base.box("plaster", Vector3(0, 18, 0), Vector3(20.2, 8.4, 20.2), c, "fblrtd"); b.solid(Vector3(0, 18, 0), Vector3(20, 8, 20))
static func _mosque(b: ChunkBuilder, _l: Dictionary) -> void:       # Mecca Masjid: granite prayer hall, two capped minarets, wide court
	var c := Color(0.80, 0.74, 0.66); b.base.box("granite", Vector3(0, 0, 14), Vector3(74, 1.4, 62), Color(1.1, 1.05, 1.0), "fblrt"); b.solid(Vector3(0, 0, 14), Vector3(74, 1.4, 62)); at(b, Vector3(0, 0.7, -2)); b.base.box("plaster", Vector3(0, 9, 0), Vector3(66, 18, 26), c, "fblrt", true); b.solid(Vector3(0, 9, 0), Vector3(66, 18, 26))
	for i in 5: arch(b, -24 + i * 12, 0, 13.06, 7.6, 13.5, c.lightened(0.2), Color(0.07, 0.06, 0.05)); 
	b.base.box("concrete", Vector3(0, 18.3, 0), Vector3(67.5, 0.8, 27.5), c.lightened(0.1), "fblrtd"); for i in 22: arch(b, -31.5 + i * 3, 18.8, 13.5, 1.9, 1.9, c.lightened(0.15), Color(0.30, 0.26, 0.22))
	for s in [-1, 1]: b.base.lathe("plaster", Vector3(s * 35, 0, 11), [Vector2(4, 0), Vector2(4, 19), Vector2(5, 20), Vector2(5, 21), Vector2(3.6, 21.2), Vector2(3.6, 26)], 16, c); dome(b, "plaster", Vector3(s * 35, 26, 11), 4.2, 5.4, c.lightened(0.1), 18, 0.2); cyl(b, "gold", Vector3(s * 35, 31.2, 11), 0.25, 0.02, 2.2, Color.WHITE, 8); b.solid(Vector3(s * 35, 10, 11), Vector3(7, 20, 7))
	at(b, Vector3.ZERO)
static func _submarine(b: ChunkBuilder, _l: Dictionary) -> void:    # INS Kursura, a museum on the beach
	var k := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 5.2, -45)); b.base.xf = k; var pr := [Vector2(0.1, 0), Vector2(1.4, 4), Vector2(2.9, 12), Vector2(3.5, 22), Vector2(3.6, 55), Vector2(3.3, 72), Vector2(2.7, 82), Vector2(1.7, 88), Vector2(0.0, 91)]; b.base.lathe("metal", Vector3.ZERO, pr, 18, Color(0.07, 0.075, 0.08)); b.base.xf = Transform3D(); b.solid(Vector3(0, 5, 0), Vector3(6, 7, 70))
	b.base.box("metal", Vector3(0, 8.5, 0), Vector3(3.0, 0.8, 74), Color(0.09, 0.09, 0.10), "fblrt"); b.base.taper("metal", 0, 0, 1, 1, 1, 1, Color.BLACK); at(b, Vector3(0, 8.6, 6)); b.base.taper("metal", 0, 6.2, 2.6, 13, 2.0, 9.5, Color(0.08, 0.085, 0.09)); at(b, Vector3.ZERO); for i in 3: cyl(b, "metal", Vector3(0, 14.6, 4 + i * 1.6), 0.2, 0.16, 3 + i, Color(0.3, 0.3, 0.32), 8)
	for i in 9: b.base.box("concrete", Vector3(0, 1.0, -36 + i * 9), Vector3(5.2, 3.2, 1.4), Color(0.8, 0.8, 0.78), "fblrt")
	b.base.box("flat", Vector3(1.32, 11.4, 7), Vector3(0.05, 1.3, 3.2), Color(0.92, 0.92, 0.9), "r"); b.base.box("flat", Vector3(-1.32, 11.4, 7), Vector3(0.05, 1.3, 3.2), Color(0.92, 0.92, 0.9), "l")
static func _lighthouse(b: ChunkBuilder, l: Dictionary) -> void:   # a round tower with a gallery and lantern
	var h: float = l.h; var st: bool = l.has("stone"); var r: float = 1.9 + h * 0.035; var n := 6; var m := "sandstone" if st else "plaster"
	for k in n: var r0 := lerpf(r, r * 0.72, float(k) / n); var r1 := lerpf(r, r * 0.72, float(k + 1) / n); cyl(b, m, Vector3(0, (h - 4.0) * k / n, 0), r0, r1, (h - 4.0) / n, Color(0.72, 0.66, 0.58) if st else (Color(0.76, 0.12, 0.09) if k % 2 else Color(0.94, 0.93, 0.89)), 24)
	cyl(b, "concrete", Vector3(0, h - 4.2, 0), r + 0.5, r + 0.5, 0.35, Color(0.82, 0.81, 0.78), 24); b.base.lathe("concrete", Vector3(0, h - 3.85, 0), [Vector2(r + 0.5, 0), Vector2(0, 0.02)], 24, Color(0.7, 0.7, 0.68)); cyl(b, "metal", Vector3(0, h - 3.85, 0), r + 0.42, r + 0.42, 0.95, Color(0.75, 0.75, 0.75), 24)
	cyl(b, "bulb", Vector3(0, h - 3.8, 0), 1.0, 1.0, 2.3, Color(0.9, 0.95, 1)); dome(b, "flat", Vector3(0, h - 1.5, 0), 1.25, 1.2, Color(0.62, 0.12, 0.09)); b.solid(Vector3(0, h / 2, 0), Vector3(r * 1.75, h, r * 1.75))
	arch(b, 0, 0, r + 0.03, 1.1, 2.4, Color(0.85, 0.83, 0.78)); for k in 3: arch(b, 0, 5.0 + k * (h - 11) / 3.0, r * 0.93, 0.7, 1.5, Color(0.85, 0.83, 0.78), Color(0.1, 0.13, 0.16))
static func _thorana(b: ChunkBuilder, _l: Dictionary) -> void:     # Kakatiya gateway: two pairs of stone pillars, brackets and a carved double lintel
	var c := Color(0.52, 0.47, 0.42); var H := 7.2
	for s in [-1, 1]:
		b.base.box("granite", Vector3(s * 2.6, 0.35, 0), Vector3(1.7, 0.7, 1.7), c, "fblrt", true); b.base.box("granite", Vector3(s * 2.6, H / 2, 0), Vector3(0.95, H, 0.95), c, "fblr", true); b.solid(Vector3(s * 2.6, H / 2, 0), Vector3(1.0, H, 1.0))
		b.base.box("granite", Vector3(s * 4.5, H * 0.42, 0), Vector3(0.7, H * 0.84, 0.7), c, "fblr", true); b.solid(Vector3(s * 4.5, H * 0.42, 0), Vector3(0.75, H * 0.84, 0.75))
		for k in 3: b.base.box("granite", Vector3(s * (2.6 - 0.35 * k), H - 0.9 + 0.32 * k, 0), Vector3(1.2 + 0.5 * k, 0.3, 1.05), c.lightened(0.06 * k), "fblrtd", true)
		b.base.box("granite", Vector3(s * 4.1, H * 0.87, 0), Vector3(2.7, 0.42, 0.85), c, "fblrtd", true); blob(b, "granite", Vector3(s * 5.6, H * 0.87 + 0.55, 0), Vector3(0.55, 0.6, 0.4), c); blob(b, "granite", Vector3(s * 3.3, H + 2.05, 0), Vector3(0.5, 0.62, 0.35), c)
	b.base.box(M, Vector3(0, H + 0.35, 0), Vector3(7.4, 0.75, 1.0), c, "fblrtd", true); b.base.box("granite", Vector3(0, H + 1.0, 0), Vector3(8.0, 0.28, 1.25), c.lightened(0.08), "fblrtd", true); b.base.box(M, Vector3(0, H + 1.45, 0), Vector3(6.0, 0.7, 0.8), c, "fblrtd", true)
	for i in 7: b.detail.box("granite", Vector3(-2.7 + i * 0.9, H + 2.1, 0), Vector3(0.16, 0.7, 0.16), c)
static func _vidhana(b: ChunkBuilder, _l: Dictionary) -> void:     # Vidhana Soudha: a long granite front, tall porch of twelve columns, central and corner domes
	var c := Color(0.80, 0.77, 0.71); var W := 210.0; var D := 60.0; var H := 21.0
	b.base.box("granite", Vector3(0, H / 2 - 0.5, 0), Vector3(W, H + 1, D), c, "fblrt", true); b.solid(Vector3(0, H / 2, 0), Vector3(W, H, D)); b.base.box("granite", Vector3(0, H + 0.4, 0), Vector3(W + 2.4, 0.8, D + 2.4), c.lightened(0.08), "fblrtd", true)
	for s in 2:
		at(b, Vector3.ZERO, PI * s)
		for f in 4:
			b.base.box("granite", Vector3(0, 5.2 * f + 5.0, D / 2 + 0.3), Vector3(W, 0.4, 0.7), c.lightened(0.08), "ftd", true)
			for i in 40: if absf(i - 19.5) > 6 or s == 1: arch(b, (i - 19.5) * 5.2, 5.2 * f + 0.8, D / 2 + 0.05, 2.6, 3.7, c.lightened(0.1), Color(0.10, 0.12, 0.14), false)
	at(b, Vector3.ZERO); for i in 12: cyl(b, "granite", Vector3((i - 5.5) * 5.0, 3.4, D / 2 + 13), 1.0, 0.85, 13.6, c.lightened(0.1), 12); b.solid(Vector3((i - 5.5) * 5.0, 9, D / 2 + 13), Vector3(1.8, 14, 1.8))
	b.base.box("granite", Vector3(0, 18.6, D / 2 + 7.5), Vector3(62, 3.2, 15), c, "fblrtd", true); b.base.box("granite", Vector3(0, 22.5, D / 2 + 2), Vector3(44, 5, 20), c, "fblrt", true)
	for k in 14: b.base.box("granite", Vector3(0, 0.12 + k * 0.24, D / 2 + 22.0 - k * 0.5 - 4), Vector3(64, 0.25, 10.0), c.darkened(0.1), "flrt", true); b.solid(Vector3(0, 0.12 + k * 0.24, D / 2 + 22.0 - k * 0.5 - 4), Vector3(64, 0.25, 10.0))
	b.solid(Vector3(0, 1.6, D / 2 + 6.5), Vector3(64, 3.4, 14)); b.base.box("granite", Vector3(0, 1.6, D / 2 + 6.5), Vector3(64, 3.4, 14), c, "lrt", true)
	b.base.box("granite", Vector3(0, 25, 0), Vector3(28, 9, 28), c, "fblrt", true); cyl(b, "granite", Vector3(0, 29.5, 0), 10.5, 10.5, 4.5, c.lightened(0.05), 32); ring(b, 16, func(_i): cyl(b, "granite", Vector3(0, 29.5, 11.3), 0.45, 0.45, 4.5, c.lightened(0.1), 8)); dome(b, "granite", Vector3(0, 34, 0), 11.4, 10.0, c.lightened(0.1), 32)
	cyl(b, "gold", Vector3(0, 43.8, 0), 0.9, 0.1, 4.0, Color.WHITE, 10)
	for x in [-1, 1]: for z in [-1, 1]: b.base.box("granite", Vector3(x * (W / 2 - 9), H + 2, z * (D / 2 - 9)), Vector3(15, 5, 15), c, "fblrt", true); dome(b, "granite", Vector3(x * (W / 2 - 9), H + 4.5, z * (D / 2 - 9)), 6.0, 6.0, c.lightened(0.1), 20); cyl(b, "gold", Vector3(x * (W / 2 - 9), H + 10.4, z * (D / 2 - 9)), 0.4, 0.05, 1.8, Color.WHITE, 8)

# --- northern and western monuments --------------------------------------------------
## Height of a pointed (four-centred) or round arch line at u = -1..1, 0 at the springing, 1 at the crown.
static func _bow(u: float, pointed: bool) -> float: u = absf(u); return (sqrt(maxf(0, 1 - u * u)) * 0.72 + (1 - u) * 0.28) if pointed else sqrt(maxf(0, 1 - u * u))
## A block W x H x D around c (middle of its foot) with a real archway cut through along z.
static func gate(b: ChunkBuilder, m: String, c: Vector3, W: float, H: float, D: float, w: float, h: float, col: Color, pointed := false, through := true, inner := Color(0, 0, 0, 0)) -> void:
	var n := 14; var rise := w / 2 * (1.15 if pointed else 1.0); var s := h - rise; var pw := (W - w) / 2; var ic := inner if inner.a > 0 else col.darkened(0.12)
	for q in [-1, 1]: b.base.box(m, c + Vector3(q * (w / 2 + pw / 2), H / 2, 0), Vector3(pw, H, D), col, "fblr", true); b.solid(c + Vector3(q * (w / 2 + pw / 2), H / 2, 0), Vector3(pw, H, D))
	b.base.box(m, c + Vector3(0, H, 0), Vector3(W, 0.02, D), col, "t"); b.solid(c + Vector3(0, (h + H) / 2, 0), Vector3(w, maxf(H - h, 0.1), D)); var zb := -D / 2 if through else D / 2 - minf(D * 0.45, w * 0.35)
	for i in n:
		var u0 := float(i) / n * 2 - 1; var u1 := float(i + 1) / n * 2 - 1; var a := c + Vector3(u0 * w / 2, s + rise * _bow(u0, pointed), 0); var e := c + Vector3(u1 * w / 2, s + rise * _bow(u1, pointed), 0); var f := Vector3(0, 0, D / 2); var g := Vector3(0, 0, zb); var ta := Vector3(a.x, c.y + H, 0); var te := Vector3(e.x, c.y + H, 0)
		b.base.quad(m, a + f, e + f, te + f, ta + f, col); b.base.quad(m, e + f, a + f, a + g, e + g, ic); if through: b.base.quad(m, e - f, a - f, ta - f, te - f, col)
		else: b.base.quad(m, Vector3(a.x, c.y, 0) + g, Vector3(e.x, c.y, 0) + g, e + g, a + g, ic, ic.darkened(0.25))
	if not through: b.solid(c + Vector3(0, h / 2, (zb - D / 2) / 2), Vector3(w, h, zb + D / 2)); b.base.quad(m, c + Vector3(w / 2, 0, -D / 2), c + Vector3(-w / 2, 0, -D / 2), c + Vector3(-w / 2, H, -D / 2), c + Vector3(w / 2, H, -D / 2), col)
static func chhatri(b: ChunkBuilder, c: Vector3, rad: float, h: float, col: Color, n := 8) -> void:
	for i in n: var a := TAU * (i + 0.5) / n; cyl(b, "marble", c + Vector3(cos(a) * rad * 0.86, 0, sin(a) * rad * 0.86), rad * 0.09, rad * 0.08, h, col, 6)
	b.base.lathe("marble", c, [Vector2(rad * 1.05, 0), Vector2(rad * 1.05, h * 0.10)], n, col); b.base.lathe("marble", c + Vector3.UP * h, [Vector2(rad * 0.9, 0), Vector2(rad * 1.35, 0.02), Vector2(rad * 1.30, h * 0.10), Vector2(rad * 0.98, h * 0.14), Vector2(rad * 1.0, h * 0.32)], 16, col)
	onion(b, c + Vector3.UP * h * 1.3, rad, rad * 1.55, col, 16)
static func onion(b: ChunkBuilder, c: Vector3, rad: float, h: float, col: Color, seg := 40) -> void:
	var pr := []; for q in [[0.93, 0.0], [1.02, 0.10], [1.06, 0.22], [1.04, 0.36], [0.95, 0.50], [0.80, 0.64], [0.58, 0.77], [0.34, 0.88], [0.16, 0.95], [0.07, 1.0]]: pr.append(Vector2(q[0] * rad, q[1] * h))
	b.base.lathe("marble", c, pr, seg, col); var k := h * 0.012; b.base.lathe("gold", c + Vector3.UP * h * 0.985, [Vector2(6 * k, 0), Vector2(4 * k, 2 * k), Vector2(2 * k, 4 * k), Vector2(6 * k, 8 * k), Vector2(2 * k, 12 * k), Vector2(4 * k, 15 * k), Vector2(1.5 * k, 18 * k), Vector2(0, 26 * k)], 10, Color.WHITE)
## The Taj Mahal: 95 m terrace, 40 m minarets, the tomb with its deep pointed gates, 73 m to the finial. +z looks down the garden.
## A tall honeycomb front of small bay windows that narrows towards the top, in the manner of the palace of winds.
static func _hawa(b: ChunkBuilder, _l: Dictionary) -> void:
	var pink := Color(0.86, 0.44, 0.33); var pale := Color(0.96, 0.82, 0.70); var y := 0.0; var wide := [34.0, 34.0, 28.0, 19.0, 11.0]; var high := [4.6, 3.9, 3.6, 3.3, 3.0]
	b.base.box("plaster", Vector3(0, 6.0, -5.0), Vector3(33, 12.0, 6.0), pink.darkened(0.12), "blr"); b.solid(Vector3(0, 8, -3.4), Vector3(34, 16, 9))
	for f in 5:
		var w: float = wide[f]; var h: float = high[f]; b.base.box("plaster", Vector3(0, y + h / 2, -0.8), Vector3(w, h, 1.6 - f * 0.12), pink, "fblrt", true); b.base.box("plaster", Vector3(0, y + h - 0.10, -0.75), Vector3(w + 0.5, 0.22, 2.1), pale, "fblrtd")
		var n := int(w / 2.55); for i in n:
			var x := (i + 0.5) * w / n - w / 2
			if f == 0:
				arch(b, x, 0.2, 0.06, 1.35, 2.9, pale, Color(0.16, 0.08, 0.06)); continue
			var bw := w / n * 0.78; b.base.lathe("plaster", Vector3(x, y + 0.30, 0.0), [Vector2(0.05, 0), Vector2(bw * 0.5, 0.45), Vector2(bw * 0.5, h - 1.15), Vector2(bw * 0.62, h - 1.10), Vector2(bw * 0.60, h - 1.0)], 6, pink.lightened(0.06))      # six-sided bay
			dome(b, "plaster", Vector3(x, y + h - 0.72, 0.0), bw * 0.46, 0.62, pale, 8)
			for a in 3: var g := (a - 1) * PI / 3; var o := Vector3(x + sin(g) * bw * 0.445, y + h * 0.46, cos(g) * bw * 0.445); b.detail.xf = Transform3D(Basis(Vector3.UP, g), o); b.detail.box("flat", Vector3.ZERO, Vector3(bw * 0.24, h * 0.30, 0.03), Color(0.20, 0.09, 0.07), "f"); b.detail.box("plaster", Vector3(0, h * 0.18, 0.01), Vector3(bw * 0.34, 0.07, 0.05), pale, "ftd"); b.detail.box("plaster", Vector3(0, -h * 0.17, 0.01), Vector3(bw * 0.34, 0.07, 0.05), pale, "ftd")
			b.detail.xf = Transform3D()
		y += h
	for i in 5: var x := (i - 2) * 2.1; dome(b, "plaster", Vector3(x, y, -0.6), 0.75, 1.1, pale, 10, 0.12); b.base.lathe("gold", Vector3(x, y + 1.05, -0.6), [Vector2(0.09, 0), Vector2(0.12, 0.12), Vector2(0.0, 0.75)], 6, Color(1, 0.78, 0.30))
	for sd in [-1, 1]: for q in [[15.5, 8.5], [11.6, 12.1], [7.4, 15.4]]: dome(b, "plaster", Vector3(sd * q[0], q[1], -0.6), 0.8, 1.2, pale, 10, 0.12)
	b.base.box("concrete", Vector3(0, 0.12, 1.4), Vector3(36, 0.24, 2.6), Color(0.72, 0.58, 0.48), "fblrt")
## A north Indian temple: a curved spire with smaller ones leaning on it, a pillared hall, flags.
static func _shikhara(b: ChunkBuilder, l: Dictionary) -> void:
	var h: float = l.get("h", 20.0); var gold: bool = l.has("gold"); var stone := Color(0.80, 0.62, 0.42) if gold else Color(0.78, 0.36, 0.22); var r := h * 0.20; b.base.box("concrete", Vector3(0, 0.45, 1.0), Vector3(r * 3.6, 0.9, r * 5.0), Color(0.62, 0.54, 0.46), "fblrt"); b.solid(Vector3(0, h * 0.3, -r * 0.4), Vector3(r * 2.2, h * 0.6, r * 2.2))
	var spire := func(c: Vector3, rad: float, tall: float, m: String, col: Color) -> void:
		var pr := [Vector2(rad, 0), Vector2(rad, tall * 0.18)]
		for i in range(1, 10): var t := i / 9.0; pr.append(Vector2(rad * (1.0 - pow(t, 1.9) * 0.82), tall * (0.18 + 0.68 * t)))
		pr.append_array([Vector2(rad * 0.34, tall * 0.875), Vector2(rad * 0.34, tall * 0.91), Vector2(rad * 0.08, tall * 0.92), Vector2(0, tall)]); b.base.lathe(m, c, pr, 12, col)
		for k in 8: var a := k * TAU / 8; for i in 7: var t := i / 7.0; var rr := rad * (1.0 - pow(t, 1.9) * 0.82) + 0.03; b.detail.xf = Transform3D(Basis(Vector3.UP, a), c + Vector3(0, tall * (0.20 + 0.68 * t), 0)); b.detail.box("carving", Vector3(0, 0, rr), Vector3(rad * 0.26 * (1.0 - t * 0.7), tall * 0.07, 0.16), col.lightened(0.14), "ftlr")
		b.detail.xf = Transform3D()
	spire.call(Vector3(0, 0.9, -r * 0.4), r, h, "gold" if gold else "carving", Color(1.0, 0.76, 0.28) if gold else stone)
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: spire.call(Vector3(q[0] * r * 0.82, 0.9, -r * 0.4 + q[1] * r * 0.82), r * 0.42, h * 0.52, "carving", stone)
	for x in 4: for z in 3: b.base.lathe("carving", Vector3((x - 1.5) * r * 0.8, 0.9, r * 1.1 + z * r * 0.9), [Vector2(0.30, 0), Vector2(0.20, 0.35), Vector2(0.18, 2.6), Vector2(0.34, 3.0)], 8, stone.lightened(0.08))
	b.base.box("carving", Vector3(0, 4.15, r * 2.0), Vector3(r * 3.1, 0.5, r * 2.6), stone, "fblrtd"); dome(b, "carving", Vector3(0, 4.4, r * 2.0), r * 1.15, r * 1.1, stone.lightened(0.05), 14)
	for q in [[0.0, h + 0.9, -r * 0.4, 1.5], [0.0, 4.4 + r * 1.1, r * 2.0, 0.9]]: b.base.box("rail", Vector3(q[0], q[1] + q[3] * 0.8, q[2]), Vector3(0.05, q[3] * 1.8, 0.05), Color(0.8, 0.7, 0.3), "fblr"); b.detail.quad("wire", Vector3(q[0], q[1] + q[3], q[2]), Vector3(q[0] + q[3], q[1] + q[3] * 1.35, q[2]), Vector3(q[0], q[1] + q[3] * 1.7, q[2]), Vector3(q[0], q[1] + q[3] * 1.7, q[2]), Color(0.95, 0.42, 0.05))
	for i in 10: b.base.lathe("gold", Vector3((i - 4.5) * 0.6, 3.75, r * 3.32), [Vector2(0.0, -0.22), Vector2(0.09, -0.18), Vector2(0.05, 0.0), Vector2(0.0, 0.05)], 7, Color(0.9, 0.66, 0.25))
static func _taj(b: ChunkBuilder, _l: Dictionary) -> void:
	var W := Color(0.97, 0.955, 0.93); var K := Color(0.16, 0.15, 0.15); var P := 6.6
	b.base.box("sandstone", Vector3(0, 0.0, 0), Vector3(118, 2.4, 118), Color(0.72, 0.42, 0.32), "fblrt", true); b.solid(Vector3(0, 0.0, 0), Vector3(118, 2.4, 118)); b.base.box("marble", Vector3(0, P / 2 + 0.6, 0), Vector3(95, P - 1.2, 95), W, "fblrt", true); b.solid(Vector3(0, P / 2, 0), Vector3(95, P, 95))
	for e in 4:
		at(b, Vector3.ZERO, e * PI / 2)
		for i in 19: var x := -45.0 + i * 5.0; if absf(x) > 6 or e != 0: arch(b, x, 1.5, 47.53, 3.0, 4.0, W, Color(0.80, 0.78, 0.75))
		b.detail.box("marble", Vector3(0, P + 0.45, 47.3), Vector3(94.6, 0.9, 0.25), W, "fbt")
	at(b, Vector3.ZERO)
	for i in 11: b.base.box("marble", Vector3(0, 1.2 + i * 0.27, 47.5 + (20 - i) * 0.32), Vector3(9.0, 0.54, 0.6), W, "ft")
	for x in [-1, 1]:
		for z in [-1, 1]:          # minarets
			var c := Vector3(x * 43.5, P, z * 43.5); b.base.lathe("marble", c, [Vector2(4.6, 0), Vector2(4.6, 0.9), Vector2(3.0, 1.0), Vector2(2.75, 11.0), Vector2(3.7, 11.8), Vector2(3.7, 12.7), Vector2(2.6, 12.72), Vector2(2.4, 22.0), Vector2(3.4, 22.8), Vector2(3.4, 23.7), Vector2(2.3, 23.72), Vector2(2.1, 32.0), Vector2(3.1, 32.8), Vector2(3.1, 33.6), Vector2(1.9, 33.62)], 24, W); b.solid(c + Vector3(0, 17, 0), Vector3(5.4, 34, 5.4)); chhatri(b, c + Vector3.UP * 33.6, 1.9, 2.6, W)
			for t in [11.0, 22.0, 32.0]: b.detail.lathe("flat", c + Vector3.UP * (t - 0.25), [Vector2(2.85 - t * 0.022, 0), Vector2(2.85 - t * 0.022, 0.22)], 24, K)
	# the tomb: a 56 m block with cut corners
	var H := 24.0; var R0 := 28.0; var cut := 8.5; var F := P
	for e in 4:
		at(b, Vector3(0, F, 0), e * PI / 2); var pd := 5.0
		gate(b, "marble", Vector3(0, 0, R0 - pd / 2 + 1.0), 20.0, 32.0, pd, 12.6, 24.5, W, true, false, W.darkened(0.10)); var zf := R0 + 1.02
		for q in [-1, 1]:          # inlaid border and panels round the great arch
			b.detail.box("flat", Vector3(q * 9.0, 14.5, zf), Vector3(0.12, 28.0, 0.03), K, "f"); b.detail.box("flat", Vector3(q * 7.2, 14.5, zf), Vector3(0.10, 28.0, 0.03), K, "f"); cyl(b, "marble", Vector3(q * 10.1, 0, R0 + 0.9), 0.55, 0.5, 34.5, W, 10); b.base.lathe("marble", Vector3(q * 10.1, 34.5, R0 + 0.9), [Vector2(0.5, 0), Vector2(0.9, 0.5), Vector2(0.6, 1.4), Vector2(0.1, 2.3), Vector2(0, 3.2)], 10, W)
			for k in 24: b.detail.box("flat", Vector3(q * 8.1, 1.6 + k * 1.16, zf), Vector3(0.62, 0.14, 0.03), K.lightened(0.15), "f")
			var wx: float = q * (10.0 + (R0 - cut - 10.0) / 2); var ww := R0 - cut - 10.0
			for lv in 2: _niche(b, Vector3(wx, 0.4 + lv * 11.6, R0 - 1.0), ww - 1.2, 10.4, W, K)
			b.base.box("marble", Vector3(wx, H / 2, R0 - 3.2), Vector3(ww, H, 4.0), W, "fblr", true); b.base.box("marble", Vector3(wx, 11.6, R0 - 0.6), Vector3(ww, 1.2, 1.2), W, "fblrtd"); b.base.box("marble", Vector3(wx, H - 0.6, R0 - 0.6), Vector3(ww, 1.2, 1.2), W, "fblrtd")
			b.base.box("marble", Vector3(wx + q * (ww / 2 - 0.3), H / 2, R0 - 0.6), Vector3(0.6, H, 1.2), W, "fblr"); b.base.box("marble", Vector3(wx - q * (ww / 2 - 0.3), H / 2, R0 - 0.6), Vector3(0.6, H, 1.2), W, "fblr")
		b.detail.box("flat", Vector3(0, 28.6, zf), Vector3(18.1, 0.12, 0.03), K, "f"); b.detail.box("flat", Vector3(0, 30.6, zf), Vector3(18.1, 0.12, 0.03), K, "f"); b.detail.box("flat", Vector3(0, 7.0, R0 - 1.2), Vector3(4.2, 7.4, 0.05), Color(0.34, 0.31, 0.28), "f"); b.detail.box("flat", Vector3(0, 2.6, R0 - 1.1), Vector3(2.4, 4.6, 0.05), Color(0.12, 0.10, 0.09), "f")
		at(b, Vector3(0, F, 0), e * PI / 2 + PI / 4); var dz := (2 * R0 - cut) / sqrt(2.0); var cw := cut * sqrt(2.0)
		b.base.box("marble", Vector3(0, H / 2, dz - 3.0), Vector3(cw, H, 3.6), W, "fblr", true); for lv in 2: _niche(b, Vector3(0, 0.4 + lv * 11.6, dz - 1.1), cw - 2.4, 10.4, W, K); b.base.box("marble", Vector3(0, 11.6 + lv * 11.8, dz - 0.6), Vector3(cw, 1.2, 1.3), W, "fblrtd")
		for q in [-1, 1]: b.base.box("marble", Vector3(q * (cw / 2 - 0.5), H / 2, dz - 0.6), Vector3(1.0, H, 1.3), W, "fblr"); cyl(b, "marble", Vector3(q * cw / 2, 0, dz + 0.0), 0.5, 0.45, H + 3.0, W, 8); b.base.lathe("marble", Vector3(q * cw / 2, H + 3.0, dz), [Vector2(0.45, 0), Vector2(0.8, 0.4), Vector2(0.4, 1.2), Vector2(0, 2.4)], 8, W)
	at(b, Vector3(0, F, 0)); b.base.lathe("marble", Vector3(0, H, 0), [Vector2(35.0, 0), Vector2(0, 0.01)], 8, W); b.solid(Vector3(0, F + 14, 0), Vector3(54, 28, 46)); b.solid(Vector3(0, F + 14, 0), Vector3(40, 28, 57))
	for e in 4: at(b, Vector3(0, F, 0), e * PI / 2); b.base.box("marble", Vector3(0, H + 1.0, R0 - 4.8), Vector3(38, 2.0, 0.8), W, "fbt")
	at(b, Vector3(0, F, 0)); b.base.lathe("marble", Vector3(0, H, 0), [Vector2(10.2, 0), Vector2(10.2, 8.6), Vector2(10.9, 8.9), Vector2(10.9, 9.7), Vector2(10.2, 9.9)], 48, W); b.detail.lathe("flat", Vector3(0, H + 8.0, 0), [Vector2(10.24, 0), Vector2(10.24, 0.3)], 48, K); onion(b, Vector3(0, H + 9.8, 0), 10.6, 26.5, W, 56)
	for x in [-1, 1]: for z in [-1, 1]: chhatri(b, Vector3(x * 15.5, H, z * 15.5), 4.3, 6.2, W)
## A deep two-storey niche with a pointed head: side walls, back wall and the dark window in it.
static func _niche(b: ChunkBuilder, c: Vector3, w: float, h: float, col: Color, line: Color) -> void:
	var n := 8; var rise := w * 0.55; var s := h - rise; var z := Vector3(0, 0, 1.02)
	for i in n:
		var u0 := float(i) / n * 2 - 1; var u1 := float(i + 1) / n * 2 - 1; var a := c + z + Vector3(u0 * w / 2, s + rise * _bow(u0, true), 0); var e := c + z + Vector3(u1 * w / 2, s + rise * _bow(u1, true), 0); b.base.quad("marble", a, e, Vector3(e.x, c.y + h + 0.9, e.z), Vector3(a.x, c.y + h + 0.9, a.z), col)
		b.detail.quad("flat", a + Vector3(0, 0.25, 0.02), e + Vector3(0, 0.25, 0.02), e + Vector3(0, 0.40, 0.02), a + Vector3(0, 0.40, 0.02), line)
	b.base.box("marble", c + Vector3(0, h / 2, -0.15), Vector3(w, h, 0.02), col.darkened(0.16), "f"); b.detail.box("flat", c + Vector3(0, h * 0.30, -0.1), Vector3(w * 0.40, h * 0.55, 0.04), Color(0.30, 0.27, 0.25), "f"); b.detail.box("marble", c + Vector3(0, 0.6, 0.85), Vector3(w, 1.2, 0.12), col, "fbt")
## India Gate, 42 m, on its low red base. The road passes along z.
static func _india_gate(b: ChunkBuilder, _l: Dictionary) -> void:
	var C := Color(0.90, 0.76, 0.56); var D := C.darkened(0.12); b.base.box("sandstone", Vector3(0, 0.1, 0), Vector3(31, 0.9, 20), Color(0.62, 0.34, 0.26), "fblrt", true); b.solid(Vector3(0, 0.1, 0), Vector3(31, 0.9, 20))
	gate(b, "sandstone", Vector3(0, 0.5, 0), 23.0, 30.0, 11.5, 9.1, 22.8, C, false, true, D)
	for z in [-1, 1]:
		for x in [-1, 1]: b.base.box("sandstone", Vector3(x * 9.4, 1.8, z * 5.9), Vector3(4.6, 2.8, 1.0), C, "fblrt", true); b.detail.box("flat", Vector3(x * 8.1, 15.0, z * 5.78), Vector3(3.6, 12.0, 0.04), D, "fb"); b.detail.box("sandstone", Vector3(x * 8.1, 22.0, z * 5.8), Vector3(4.4, 0.6, 0.3), C, "fblrtd"); b.detail.lathe("sandstone", Vector3(x * 8.1, 25.0, z * 5.7), [Vector2(1.2, -0.1), Vector2(1.2, 0.1)], 18, D)
		for q in 9: b.detail.box("flat", Vector3(-2.6 + q * 0.65, 33.2, z * 5.12), Vector3(0.34, 1.3, 0.05), Color(0.35, 0.24, 0.16), "fb")
	for x in [-1, 1]: at(b, Vector3(x * 11.5, 0, 0), x * PI / 2); arch(b, 0, 0.6, 0.06, 4.2, 13.0, C, Color(0.16, 0.12, 0.10), false); b.detail.box("sandstone", Vector3(0, 15.0, 0.1), Vector3(9.0, 0.5, 0.3), C, "flrtd")
	at(b, Vector3.ZERO)
	for q in [[29.2, 24.4, 12.9, 0.8], [30.4, 24.0, 12.5, 0.5], [31.6, 21.2, 10.2, 4.6], [35.9, 22.4, 11.2, 0.7], [37.2, 18.0, 8.6, 1.9], [38.9, 14.0, 7.0, 1.5], [40.2, 9.6, 5.6, 1.1]]: b.base.box("sandstone", Vector3(0, q[0] + q[3] / 2, 0), Vector3(q[1], q[3], q[2]), C if q[3] > 0.8 else C.lightened(0.05), "fblrtd", q[3] > 1.4)
	b.base.lathe("sandstone", Vector3(0, 41.2, 0), [Vector2(2.6, 0), Vector2(3.0, 0.7), Vector2(2.8, 0.8), Vector2(0, 0.5)], 24, C)
	for a in 16: var u := TAU * a / 16; b.detail.lathe("metal", Vector3(cos(u) * 19, 0, sin(u) * 14), [Vector2(0.09, 0), Vector2(0.09, 0.9), Vector2(0.14, 0.95), Vector2(0, 1.05)], 6, Color(0.1, 0.1, 0.1))
## The Gateway of India: basalt, 26 m, three arches and four turrets. -z looks at the city, +z at the harbour.
static func _gateway(b: ChunkBuilder, _l: Dictionary) -> void:
	var C := Color(0.86, 0.70, 0.46); var D := C.darkened(0.15); b.base.box("sandstone", Vector3(0, 0.0, 0), Vector3(48, 1.2, 24), Color(0.55, 0.50, 0.44), "fblrt", true); b.solid(Vector3(0, 0.0, 0), Vector3(48, 1.2, 24))
	gate(b, "sandstone", Vector3(0, 0.6, 0), 17.6, 19.0, 15.0, 9.4, 14.6, C, true, true, D)
	for x in [-1, 1]:
		gate(b, "sandstone", Vector3(x * 14.6, 0.6, 0), 11.6, 13.2, 13.4, 5.4, 9.6, C, true, true, D)
		for z in [-1, 1]:
			var c := Vector3(x * 9.0, 0.6, z * 7.3); b.base.lathe("sandstone", c, [Vector2(1.9, 0), Vector2(1.9, 1.4), Vector2(1.55, 1.6), Vector2(1.5, 9.0), Vector2(1.8, 9.3), Vector2(1.5, 9.7), Vector2(1.45, 18.6), Vector2(2.0, 19.2), Vector2(2.0, 19.9), Vector2(1.4, 20.0), Vector2(1.35, 22.4), Vector2(1.9, 22.7), Vector2(1.5, 23.1)], 16, C); b.solid(c + Vector3(0, 10, 0), Vector3(3.2, 20, 3.2)); dome(b, "sandstone", c + Vector3(0, 23.0, 0), 1.5, 2.1, C, 14, 0.1); b.base.lathe("sandstone", c + Vector3(0, 25.0, 0), [Vector2(0.25, 0), Vector2(0, 1.2)], 8, C)
			for k in 7: arch(b, x * (10.4 + k * 1.35), 14.0, z * 6.75, 0.9, 1.3, C, Color(0.20, 0.15, 0.10)) if z > 0 else null
		b.base.box("sandstone", Vector3(x * 14.6, 14.2, 0), Vector3(12.4, 0.8, 14.6), C, "fblrtd"); b.base.box("sandstone", Vector3(x * 14.6, 15.0, 0), Vector3(11.6, 1.2, 13.4), D, "fblrt")
		b.detail.box("sandstone", Vector3(x * 20.3, 7, 0), Vector3(0.4, 12.0, 6.0), D, "lr")
	for z in [-1, 1]:
		b.base.box("sandstone", Vector3(0, 17.4, z * 7.7), Vector3(16.4, 0.7, 1.0), C, "fblrtd"); b.base.box("sandstone", Vector3(0, 19.8, z * 7.6), Vector3(18.4, 0.8, 1.2), C, "fblrtd"); b.detail.box("flat", Vector3(0, 18.5, z * 7.53), Vector3(9.4, 1.0, 0.05), Color(0.72, 0.56, 0.35), "fb")
		for k in 13: b.detail.box("sandstone", Vector3(-7.8 + k * 1.3, 20.9, z * 7.4), Vector3(0.7, 1.3, 0.4), C, "fblrt")
	dome(b, "sandstone", Vector3(0, 19.6, 0), 6.6, 4.4, D, 28)
