class_name TempleKit
## Builds the parts of a temple: the gate tower of the south, the tiled gate of Kerala, the curved spire of the north, pillars, lamps, garlands, guardians and the figures in the shrine.
## Everything stands in one mesh per part; figures and flowers are drawn many times in one go.
const STONE := Color(0.60, 0.575, 0.54)
const GOLD := Color(0.98, 0.76, 0.34)
var b := MeshBuilder.new()         # outside, in the sun
var h := MeshBuilder.new()         # under the roof, where only lamps shine
var figs: Array = []               # [variant, Transform3D, tint]
var flowers: Array = []            # [Vector3, size, colour]
var solids: Array = []             # [centre, size]
var r := RandomNumberGenerator.new()
var style := "south"
var pal: Array = []
static var _f: Array = []
static var _flower: ArrayMesh
static func style_of(state: String) -> String: return {"Kerala": "kerala", "Tamil Nadu": "south", "Puducherry": "south", "Karnataka": "south", "Andhra Pradesh": "south", "Telangana": "south"}.get(state, "north")
func solid(c: Vector3, s: Vector3) -> void: solids.append([c, s])
func flower(p: Vector3, s := 0.055, c := Color(-1, 0, 0)) -> void: flowers.append([p, s, c if c.r >= 0 else [Color(1.0, 0.50, 0.03), Color(1.0, 0.74, 0.05), Color(1.0, 0.50, 0.03), Color(0.80, 0.10, 0.06)][flowers.size() / 3 % 4]])
## A garland that hangs between two points.
func swag(a: Vector3, c: Vector3, sag: float, n := 22, col := Color(-1, 0, 0), s := 0.055) -> void: for i in n + 1: var t := float(i) / n; flower(a.lerp(c, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t), s, col)
func cord(p: Vector3, l: float, s := 0.055, n := 0) -> void: n = int(l / (s * 1.55)) if n == 0 else n; for i in n: flower(p - Vector3.UP * l * i / n, s * (1.0 if i % 6 else 1.35))
func leaves(m: MeshBuilder, a: Vector3, c: Vector3, n: int) -> void:
	for i in n:
		var p := a.lerp(c, (i + 0.5) / n); var g := Color(0.16, 0.36, 0.09).lerp(Color(0.32, 0.50, 0.14), r.randf()); var l := r.randf_range(0.20, 0.27); var z := r.randf_range(-0.03, 0.03)
		m.quad("wire", p + Vector3(-0.012, -l, z), p + Vector3(0.012, -l, z), p + Vector3(0.05, -l * 0.35, 0), p + Vector3(-0.05, -l * 0.35, 0), g); m.quad("wire", p + Vector3(-0.05, -l * 0.35, 0), p + Vector3(0.05, -l * 0.35, 0), p + Vector3(0.012, 0, 0), p + Vector3(-0.012, 0, 0), g.lightened(0.1))

# --- figures of the tower ------------------------------------------------------------------------------------
## Six small painted figures, one metre tall: standing, dancing, with a lamp, sitting, with a club, folded hands.
static func figures() -> Array:
	if _f.size() > 0: return _f
	var skin := [Color(0.98, 0.80, 0.55), Color(0.35, 0.62, 0.80), Color(0.95, 0.76, 0.30), Color(0.45, 0.72, 0.50), Color(0.97, 0.88, 0.74), Color(0.93, 0.62, 0.50)]; var cloth := [Color(0.86, 0.16, 0.14), Color(0.98, 0.78, 0.18), Color(0.10, 0.45, 0.66), Color(0.90, 0.40, 0.10), Color(0.12, 0.50, 0.30), Color(0.62, 0.18, 0.46)]
	for v in 6:
		var m := MeshBuilder.new(); var s: Color = skin[v]; var c: Color = cloth[v]; var up := 0.0
		if v == 3: m.lathe("flat", Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.27, 0.07), Vector2(0.15, 0.17)], 8, c); up = -0.30
		else: m.lathe("flat", Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.12, 0.08), Vector2(0.14, 0.34), Vector2(0.115, 0.48)], 7, c); m.box("flat", Vector3(0, 0.26, 0.13), Vector3(0.05, 0.42, 0.03), GOLD, "flr")
		m.lathe("flat", Vector3(0, 0.46 + up, 0), [Vector2(0.10, 0), Vector2(0.09, 0.05), Vector2(0.13, 0.19), Vector2(0.05, 0.25)], 7, s); m.lathe("flat", Vector3(0, 0.63 + up, 0.03), [Vector2(0.13, 0), Vector2(0.10, 0.03)], 7, GOLD)
		m.lathe("flat", Vector3(0, 0.70 + up, 0), [Vector2(0.04, 0), Vector2(0.075, 0.04), Vector2(0.075, 0.10), Vector2(0.09, 0.105), Vector2(0.07, 0.17), Vector2(0.03, 0.27), Vector2(0, 0.31)], 7, s.lightened(0.05) if v % 2 else GOLD)
		var A: Array = [[[-0.14, 0.62, 0, -0.24, 0.46, 0.05], [-0.24, 0.46, 0.05, -0.12, 0.40, 0.14], [0.14, 0.62, 0, 0.27, 0.70, 0.04], [0.27, 0.70, 0.04, 0.22, 0.90, 0.06]], [[-0.14, 0.62, 0, -0.32, 0.72, 0.03], [-0.32, 0.72, 0.03, -0.24, 0.95, 0.05], [0.14, 0.62, 0, 0.33, 0.58, 0.05], [0.33, 0.58, 0.05, 0.44, 0.78, 0.05]], [[-0.14, 0.62, 0, -0.22, 0.45, 0.08], [-0.22, 0.45, 0.08, -0.04, 0.44, 0.22], [0.14, 0.62, 0, 0.22, 0.45, 0.08], [0.22, 0.45, 0.08, 0.04, 0.44, 0.22]], [[-0.14, 0.62, 0, -0.25, 0.44, 0.06], [-0.25, 0.44, 0.06, -0.22, 0.60, 0.16], [0.14, 0.62, 0, 0.25, 0.44, 0.06], [0.25, 0.44, 0.06, 0.20, 0.38, 0.20]], [[-0.14, 0.62, 0, -0.26, 0.48, 0.05], [-0.26, 0.48, 0.05, -0.27, 0.10, 0.10], [0.14, 0.62, 0, 0.26, 0.50, 0.05], [0.26, 0.50, 0.05, 0.12, 0.52, 0.16]], [[-0.14, 0.62, 0, -0.20, 0.46, 0.08], [-0.20, 0.46, 0.08, -0.01, 0.58, 0.18], [0.14, 0.62, 0, 0.20, 0.46, 0.08], [0.20, 0.46, 0.08, 0.01, 0.58, 0.18]]][v]
		for q in A: _limb(m, Vector3(q[0], q[1] + up, q[2]), Vector3(q[3], q[4] + up, q[5]), 0.032, 0.026, 5, s)
		_f.append(m.commit())
	return _f
static func _limb(m: MeshBuilder, a: Vector3, c: Vector3, r0: float, r1: float, seg: int, col: Color, mat := "flat") -> void:
	var d := c - a; var l := d.length(); if l < 0.001: return
	var y := d / l; var x := (Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).cross(y).normalized(); var k := m.xf; m.xf = k * Transform3D(Basis(x, y, x.cross(y)), a); m.lathe(mat, Vector3.ZERO, [Vector2(r0 * 0.4, -r0 * 0.5), Vector2(r0, 0), Vector2(r1, l), Vector2(r1 * 0.4, l + r1 * 0.5)], seg, col); m.xf = k
static func _ball(m: MeshBuilder, c: Vector3, s: Vector3, col: Color, seg := 12, mat := "flat") -> void:
	var k := m.xf; m.xf = k * Transform3D(Basis.from_scale(s), c); var p := []; for i in 7: var a := -PI / 2 + PI * i / 6.0; p.append(Vector2(cos(a), sin(a)))
	m.lathe(mat, Vector3.ZERO, p, seg, col); m.xf = k
static func flower_mesh() -> ArrayMesh:
	if _flower == null: var m := MeshBuilder.new(); m.lathe("flat", Vector3.ZERO, [Vector2(0.2, -0.62), Vector2(1.0, -0.12), Vector2(0.82, 0.42), Vector2(0.0, 0.55)], 6, Color.WHITE); _flower = m.commit()
	return _flower
func many(list: Array, mesh: Mesh, tinted: bool) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = tinted; mm.mesh = mesh; mm.instance_count = list.size(); for i in list.size(): mm.set_instance_transform(i, list[i][0]); if tinted: mm.set_instance_color(i, list[i][1])
	return mm
func fig(p: Vector3, s: float, yaw := 0.0, v := -1) -> void: figs.append([v if v >= 0 else r.randi() % 6, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p), Color.WHITE.lerp([Color(1, 0.85, 0.7), Color(0.8, 1, 0.9), Color(0.85, 0.9, 1), Color(1, 1, 0.8)][r.randi() % 4], 0.6)])

# --- gate ----------------------------------------------------------------------------------------------------
func gate(z: float) -> float:
	match style:
		"kerala": return _gate_kerala(z)
		"north": return _gate_north(z)
	return _gate_south(z)
## The passage, its doors and what hangs over it are alike everywhere.
func _doors(z: float, d: float, w: float, top: float) -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * (w - 0.06); b.box("wood", Vector3(x, top / 2, z - d / 2 + 0.75), Vector3(0.10, top, w * 0.96), Color(0.34, 0.18, 0.09), "fblrt"); for i in 5: for j in 3: b.lathe("gold", Vector3(x - s * 0.05, 0.4 + i * top / 5.4, z - d / 2 + 0.40 + j * 0.36), [Vector2(0.05, -0.05), Vector2(0.045, 0.05), Vector2(0, 0.06)], 6, GOLD)
	leaves(b, Vector3(-w, top - 0.02, z + d / 2 + 0.06), Vector3(w, top - 0.02, z + d / 2 + 0.06), int(w * 14)); swag(Vector3(-w, top + 0.05, z + d / 2 + 0.10), Vector3(0, top + 0.05, z + d / 2 + 0.10), 0.42, 16); swag(Vector3(0, top + 0.05, z + d / 2 + 0.10), Vector3(w, top + 0.05, z + d / 2 + 0.10), 0.42, 16)
	for s in [-1.0, 1.0]: cord(Vector3(s * (w + 0.12), top + 0.05, z + d / 2 + 0.12), top - 0.2, 0.06)
func _gate_south(z: float) -> float:
	var W := 8.4; var D := 4.2; var w := 1.3; var top := 3.7; var B := 6.3; var side := (W / 2 - w); var red: Color = pal[0]; var trim: Color = pal[1]; var c := STONE
	for s in [-1.0, 1.0]:
		var x: float = s * (w + side / 2); b.box("templestone", Vector3(x, B / 2, z), Vector3(side, B, D), c, "fblr", true); solid(Vector3(x, B / 2, z), Vector3(side, B, D))
		for q in [[0.14, 0.28, 0.34], [0.42, 0.26, 0.20], [0.66, 0.16, 0.28], [3.02, 0.22, 0.34], [3.22, 0.12, 0.18]]: b.box("templestone", Vector3(x, q[0], z), Vector3(side + q[2] * (0.0 if q[0] < 0.0 else 1.0) - 0.0, q[1], D + q[2]), c.lightened(0.10), "fblrtd")
		for f in [-1.0, 1.0]:      # ribs in the stone, with a small head each, front and back, in two bands
			for i in 7:
				var px: float = x - side / 2 + (i + 0.5) * side / 7.0; for q in [[0.76, 2.90], [3.32, 6.0]]: var y0: float = q[0]; var y1: float = q[1]; b.box("templestone", Vector3(px, (y0 + y1) / 2, z + f * (D / 2 + 0.05)), Vector3(0.17, y1 - y0, 0.10), c.lightened(0.05 if i % 2 else -0.0), "fblr", true); b.box("templestone", Vector3(px, y1 - 0.20, z + f * (D / 2 + 0.07)), Vector3(0.27, 0.12, 0.15), c.lightened(0.12), "fblrtd")
			b.box("templecarve", Vector3(x, 1.75, z + f * (D / 2 + 0.03)), Vector3(0.62, 1.55, 0.14), c.darkened(0.12), "fblrt")
		for i in 6: b.box("templestone", Vector3(s * (W / 2 + 0.05), 1.85, z - D / 2 + (i + 0.5) * D / 6), Vector3(0.10, 2.15, 0.17), c.lightened(0.05), "fblr", true); b.box("templestone", Vector3(s * (W / 2 + 0.05), 4.65, z - D / 2 + (i + 0.5) * D / 6), Vector3(0.10, 2.65, 0.17), c.lightened(0.05), "fblr", true)
		b.box("templestone", Vector3(s * (w - 0.10), top / 2, z + D / 2 + 0.02), Vector3(0.24, top, 0.30), c.lightened(0.14), "fblr", true)
	b.box("templestone", Vector3(0, (top + B) / 2, z), Vector3(w * 2, B - top, D), c, "fbd"); b.box("templecarve", Vector3(0, top + 0.18, z + D / 2 + 0.04), Vector3(w * 2 + 0.4, 0.34, 0.22), c.lightened(0.08), "fblrtd"); solid(Vector3(0, (top + B) / 2, z), Vector3(w * 2, B - top, D))
	b.box("templestone", Vector3(0, B + 0.10, z), Vector3(W + 0.55, 0.26, D + 0.55), c.lightened(0.14), "fblrtd"); b.box("templestone", Vector3(0, B + 0.30, z), Vector3(W + 0.2, 0.16, D + 0.2), c, "fblrt"); _doors(z, D, w, top)
	# the painted storeys
	var y := B + 0.38; var n := 6; var W0 := W - 0.35; var D0 := D - 0.3
	for t in n:
		var k0 := 1.0 - t * 0.088; var k1 := k0 - 0.05; var w0 := W0 * k0; var d0 := D0 * k0; var th := 1.95 - t * 0.10; var c1: Color = red if t % 2 == 0 else red.lerp(pal[2], 0.55); var X := b.xf; b.xf = X * Transform3D(Basis(), Vector3(0, 0, z))
		b.taper("plaster", y, y + th - 0.34, w0 * 0.93, d0 * 0.90, W0 * k1 * 0.93, d0 * 0.86, c1, c1.darkened(0.3)); b.box("plaster", Vector3(0, y + 0.06, 0), Vector3(w0, 0.14, d0), trim, "fblrt"); b.box("plaster", Vector3(0, y + th - 0.28, 0), Vector3(W0 * k1 + 0.05, 0.13, D0 * k1 + 0.12), trim.darkened(0.08), "fblrtd"); b.box("plaster", Vector3(0, y + th - 0.13, 0), Vector3(W0 * k1 + 0.28, 0.17, D0 * k1 + 0.32), c1.lightened(0.18), "fblrtd")
		for f in [-1.0, 1.0]:
			var zf: float = f * d0 * 0.45; var m := int(w0 / 0.62); m += 1 - m % 2
			for i in m:
				var px := (i + 0.5) * w0 / m - w0 / 2; if i == m / 2:      # the window in the middle, with two guards
					b.box("plaster", Vector3(0, y + 0.78, zf + f * 0.10), Vector3(0.98, 1.28, 0.24), trim, "fblrt"); b.box("flat", Vector3(0, y + 0.70, zf + f * 0.225), Vector3(0.60, 0.98, 0.02), Color(0.07, 0.04, 0.04), "fb"); _arch(Vector3(0, y + 1.38, zf + f * 0.14), 0.50, f); continue
				if absi(i - m / 2) == 1: fig(Vector3(px, y + 0.13, z + zf + f * 0.26), 1.18, 0.0 if f > 0 else PI, 4); continue
				b.box("plaster", Vector3(px + w0 / m / 2, y + (th - 0.34) / 2, zf + f * 0.05), Vector3(0.10, th - 0.34, 0.12), trim, "fblr"); fig(Vector3(px, y + 0.13, z + zf + f * 0.20), r.randf_range(0.86, 1.02) * (1.0 - t * 0.03), 0.0 if f > 0 else PI)
				if i % 2 == 0: _arch(Vector3(px, y + th - 0.02, zf + f * 0.20), 0.20, f)
			for i in 8: b.lathe("lamp", Vector3((i + 0.5) * w0 / 8 - w0 / 2, y + th - 0.02, zf + f * 0.34), [Vector2(0, 0), Vector2(0.035, 0.03), Vector2(0, 0.07)], 5, [Color(1, 0.35, 0.2), Color(0.3, 1, 0.4), Color(1, 0.85, 0.3), Color(0.4, 0.6, 1)][(i + t) % 4])
		for s in [-1.0, 1.0]:
			var m := maxi(2, int(d0 / 0.75)); for i in m: fig(Vector3(s * (w0 * 0.465 + 0.16), y + 0.13, z + (i + 0.5) * d0 * 0.8 / m - d0 * 0.4), 0.95, s * PI / 2)
			for f in [-1.0, 1.0]: b.lathe("plaster", Vector3(s * w0 * 0.46, y + th - 0.05, f * d0 * 0.44), [Vector2(0.17, 0), Vector2(0.21, 0.12), Vector2(0.18, 0.28), Vector2(0.05, 0.40), Vector2(0, 0.52)], 8, pal[2])
		b.xf = X; y += th
	_vault(y, z, W0 * 0.50, 1.15, 7); return y + 2.8
## A small horseshoe arch of plaster, the sign of every southern tower.
func _arch(p: Vector3, s: float, f: float) -> void:
	for i in 6:
		var a0 := PI * i / 6.0; var a1 := PI * (i + 1) / 6.0; var o0 := p + Vector3(cos(a0) * s, sin(a0) * s * 1.2, f * 0.05); var o1 := p + Vector3(cos(a1) * s, sin(a1) * s * 1.2, f * 0.05); var i0 := p + Vector3(cos(a0) * s * 0.55, sin(a0) * s * 0.7, f * 0.05); var i1 := p + Vector3(cos(a1) * s * 0.55, sin(a1) * s * 0.7, f * 0.05)
		if f > 0: b.quad("flat", i0, o0, o1, i1, GOLD.darkened(0.1))
		else: b.quad("flat", o0, i0, i1, o1, GOLD.darkened(0.1))
func _vault(y: float, z: float, w: float, rad: float, pots: int) -> void:
	var c: Color = pal[1]; b.box("plaster", Vector3(0, y + 0.18, z), Vector3(w * 0.96, 0.36, rad * 1.7), pal[0], "fblr")
	for i in 14:
		var a0 := PI * i / 14; var a1 := PI * (i + 1) / 14; var f := func(a: float) -> Vector3: return Vector3(0, y + 0.30 + sin(a) * rad * 1.35, z + cos(a) * rad * (1.0 + 0.18 * sin(a * 2.0) * signf(cos(a))))
		var p0: Vector3 = f.call(a0); var p1: Vector3 = f.call(a1); b.quad("plaster", p0 - Vector3(w / 2, 0, 0), p0 + Vector3(w / 2, 0, 0), p1 + Vector3(w / 2, 0, 0), p1 - Vector3(w / 2, 0, 0), c if i % 2 else pal[2])
		for s in [-1.0, 1.0]:
			var m := Vector3(s * w / 2, y + 0.3, z); var e0 := p0 + Vector3(s * w / 2, 0, 0); var e1 := p1 + Vector3(s * w / 2, 0, 0)
			if s > 0: b.quad("plaster", m, e0, e1, m, pal[0])
			else: b.quad("plaster", m, e1, e0, m, pal[0])
	for s in [-1.0, 1.0]: _ball(b, Vector3(s * (w / 2 + 0.04), y + 0.95, z), Vector3(0.10, 0.42, 0.42), GOLD, 10); fig(Vector3(s * (w / 2 + 0.10), y + 0.55, z), 0.9, s * PI / 2, 5)
	for i in pots: _pot(b, Vector3((i - (pots - 1) / 2.0) * w * 0.92 / pots, y + 0.24 + rad * 1.35, z), 1.0)
func _pot(m: MeshBuilder, p: Vector3, s: float) -> void: m.lathe("gold", p, [Vector2(0.06, 0) * s, Vector2(0.16, 0.10) * s, Vector2(0.20, 0.24) * s, Vector2(0.07, 0.40) * s, Vector2(0.11, 0.48) * s, Vector2(0.03, 0.62) * s, Vector2(0, 1.0) * s], 9, Color.WHITE)
## A hipped roof of tiles.
func _hip(y: float, z: float, w0: float, d0: float, w1: float, d1: float, hh: float, c := Color(0.70, 0.36, 0.24)) -> void:
	var X := b.xf; b.xf = X * Transform3D(Basis(), Vector3(0, 0, z)); b.taper("rooftile", y, y + hh, w0, d0, w1, d1, c); b.box("wood", Vector3(0, y - 0.05, 0), Vector3(w0, 0.10, d0), Color(0.30, 0.16, 0.08), "fblrd"); b.xf = X
func _gate_kerala(z: float) -> float:
	var W := 8.0; var D := 3.8; var w := 1.3; var top := 3.0; var white := Color(0.93, 0.91, 0.85); var wood := Color(0.40, 0.21, 0.10)
	for s in [-1.0, 1.0]:
		var x: float = s * (w + (W / 2 - w) / 2); var side := W / 2 - w; b.box("templestone", Vector3(x, 0.35, z), Vector3(side + 0.2, 0.7, D + 0.2), STONE, "fblrt", true); b.box("plaster", Vector3(x, 1.95, z), Vector3(side, 2.5, D), white, "fblr", true); solid(Vector3(x, 1.7, z), Vector3(side, 3.4, D)); b.box("wood", Vector3(x, 1.95, z + D / 2 + 0.03), Vector3(1.1, 1.2, 0.08), wood, "fblrtd"); for i in 5: b.box("wood", Vector3(x - 0.4 + i * 0.2, 1.95, z + D / 2 + 0.09), Vector3(0.05, 1.1, 0.05), wood.lightened(0.12), "flr")
		for i in 4: b.lathe("wood", Vector3(s * (w + 0.2 + i * 0.95), 0.1, z + D / 2 + 0.95), [Vector2(0.15, 0), Vector2(0.11, 0.25), Vector2(0.10, 2.5), Vector2(0.19, 2.75), Vector2(0.19, 2.9)], 10, wood)
	b.box("wood", Vector3(0, top + 0.2, z), Vector3(w * 2 + 0.2, 0.4, D), wood, "fbd"); _doors(z, D, w, top); _hip(3.2, z, W + 3.2, D + 3.2, W * 0.66, D * 0.5, 1.9)
	b.box("wood", Vector3(0, 5.55, z), Vector3(W * 0.60, 1.1, D * 0.62), wood.lightened(0.08), "fblr"); for f in [-1.0, 1.0]: for i in 13: b.box("wood", Vector3((i - 6) * 0.38, 5.55, z + f * D * 0.315), Vector3(0.07, 1.05, 0.07), wood.lightened(0.2), "fblr")
	_hip(6.0, z, W * 0.60 + 2.0, D * 0.62 + 2.0, W * 0.42, 0.10, 2.0); for f in [-1.0, 1.0]: _arch(Vector3(0, 6.6, z + f * 1.55), 0.55, f)
	for i in 3: _pot(b, Vector3((i - 1) * W * 0.17, 7.95, z), 0.95)
	for i in 18: b.lathe("lamp", Vector3((i - 8.5) * 0.58, 3.12, z + D / 2 + 1.58), [Vector2(0, 0), Vector2(0.04, 0.03), Vector2(0, 0.08)], 5, Color(1, 0.72, 0.3))
	return 9.0
func _gate_north(z: float) -> float:
	var W := 7.6; var D := 2.4; var w := 1.4; var top := 3.5; var c: Color = pal[0]
	for s in [-1.0, 1.0]:
		var x: float = s * (w + (W / 2 - w) / 2); var side := W / 2 - w; b.box("templestone", Vector3(x, 2.4, z), Vector3(side, 4.8, D), c, "fblrt", true); solid(Vector3(x, 2.4, z), Vector3(side, 4.8, D)); b.box("templecarve", Vector3(x, 1.9, z + D / 2 + 0.05), Vector3(1.2, 2.2, 0.12), c.lightened(0.08), "fblrt"); b.box("templestone", Vector3(x, 0.3, z), Vector3(side + 0.3, 0.6, D + 0.3), c.darkened(0.15), "fblrt"); for f in [-1.0, 1.0]: b.lathe("templestone", Vector3(s * (w + 0.05), 0.0, z + f * (D / 2 + 0.12)), [Vector2(0.22, 0), Vector2(0.15, 0.3), Vector2(0.13, 2.6), Vector2(0.24, 2.9)], 12, c.lightened(0.14)); fig(Vector3(x, 0.9, z + f * (D / 2 + 0.16)), 1.4, 0.0 if f > 0 else PI)
		_dome(Vector3(x, 5.0, z), 1.0)
	b.box("templestone", Vector3(0, 4.35, z), Vector3(w * 2, 0.9, D), c, "fbtd"); solid(Vector3(0, 4.3, z), Vector3(w * 2, 1.2, D)); for f in [-1.0, 1.0]:      # a pointed arch in the passage
		for i in 5:
			for s in [-1.0, 1.0]:
				var a0 := i / 5.0; var a1 := (i + 1) / 5.0; var y0 := top - 0.9 + 0.95 * sqrt(1.0 - pow(1.0 - a0, 2.0)); var y1 := top - 0.9 + 0.95 * sqrt(1.0 - pow(1.0 - a1, 2.0)); var q := [Vector3(s * w * (1 - a0), y0, z + f * D * 0.5), Vector3(s * w * (1 - a1), y1, z + f * D * 0.5), Vector3(s * w * (1 - a1), 4.0, z + f * D * 0.5), Vector3(s * w * (1 - a0), 4.0, z + f * D * 0.5)]
				if s * f < 0: b.quad("templestone", q[0], q[1], q[2], q[3], c.lightened(0.05))
				else: b.quad("templestone", q[1], q[0], q[3], q[2], c.lightened(0.05))
	b.box("templestone", Vector3(0, 4.92, z), Vector3(W + 0.5, 0.24, D + 0.6), c.lightened(0.12), "fblrtd"); _doors(z, D, w, top); _dome(Vector3(0, 5.05, z), 1.45); return 8.0
func _dome(p: Vector3, s: float) -> void:
	for x in [-1, 1]: for zz in [-1, 1]: b.lathe("templestone", p + Vector3(x * 0.55, 0, zz * 0.55) * s, [Vector2(0.09, 0) * s, Vector2(0.06, 0.1) * s, Vector2(0.06, 1.0) * s, Vector2(0.11, 1.1) * s], 8, pal[1])
	b.box("templestone", p + Vector3(0, 1.16, 0) * s, Vector3(1.65, 0.12, 1.65) * s, pal[0], "fblrtd"); b.lathe("templestone", p + Vector3(0, 1.22, 0) * s, [Vector2(0.66, 0) * s, Vector2(0.70, 0.22) * s, Vector2(0.56, 0.52) * s, Vector2(0.24, 0.76) * s, Vector2(0.05, 0.86) * s], 16, pal[1]); _pot(b, p + Vector3(0, 2.02, 0) * s, 0.7 * s)

# --- hall ----------------------------------------------------------------------------------------------------
func pillar(m: MeshBuilder, p: Vector3, hh: float, c: Color, carved := "templecarve") -> void:
	var mat := "templestone" if style == "north" else "templestone"; m.box(carved, p + Vector3(0, 0.36, 0), Vector3(0.84, 0.72, 0.84), c, "fblrt", true); m.box(mat, p + Vector3(0, 0.06, 0), Vector3(1.0, 0.12, 1.0), c.lightened(0.05), "fblrt"); m.box(mat, p + Vector3(0, 0.76, 0), Vector3(0.94, 0.10, 0.94), c.lightened(0.10), "fblrtd")
	m.lathe(mat, p + Vector3(0, 0.80, 0), [Vector2(0.36, 0), Vector2(0.31, 0.08), Vector2(0.30, 0.55), Vector2(0.37, 0.62), Vector2(0.37, 0.70)], 8, c.lightened(0.04)); m.box(carved, p + Vector3(0, 1.74, 0), Vector3(0.62, 0.50, 0.62), c.lightened(0.04), "fblrtd"); m.lathe(mat, p + Vector3(0, 1.98, 0), [Vector2(0.32, 0), Vector2(0.27, 0.06), Vector2(0.26, 0.48), Vector2(0.33, 0.54), Vector2(0.27, 0.62), Vector2(0.27, 0.70)], 14, c.lightened(0.06)); m.box(carved, p + Vector3(0, 2.88, 0), Vector3(0.58, 0.44, 0.58), c.lightened(0.05), "fblrtd")
	m.lathe(mat, p + Vector3(0, 3.08, 0), [Vector2(0.24, 0), Vector2(0.25, 0.10), Vector2(0.40, 0.26), Vector2(0.44, 0.32), Vector2(0.44, 0.38)], 14, c.lightened(0.08)); m.box(mat, p + Vector3(0, hh - 0.36, 0), Vector3(1.7, 0.26, 0.46), c, "fblrtd"); m.box(mat, p + Vector3(0, hh - 0.36, 0), Vector3(0.46, 0.24, 1.7), c, "fblrtd"); m.box(mat, p + Vector3(0, hh - 0.12, 0), Vector3(0.9, 0.24, 0.9), c.lightened(0.05), "fblr")
	solid(p + Vector3(0, hh / 2, 0), Vector3(0.82, hh, 0.82))
## A brass lamp as tall as a child, with five wicks.
static func lamp(m: MeshBuilder, p: Vector3, s := 1.0) -> void:
	m.lathe("gold", p, [Vector2(0.24, 0) * s, Vector2(0.25, 0.05) * s, Vector2(0.12, 0.10) * s, Vector2(0.045, 0.18) * s, Vector2(0.04, 0.42) * s, Vector2(0.08, 0.47) * s, Vector2(0.04, 0.52) * s, Vector2(0.036, 0.86) * s, Vector2(0.09, 0.92) * s, Vector2(0.04, 0.98) * s, Vector2(0.05, 1.10) * s, Vector2(0.19, 1.16) * s, Vector2(0.205, 1.20) * s, Vector2(0.05, 1.19) * s, Vector2(0.03, 1.30) * s, Vector2(0.05, 1.36) * s, Vector2(0, 1.48) * s], 14, GOLD)
	for i in 5: flame(m, p + Vector3(cos(i * TAU / 5) * 0.17, 1.20, sin(i * TAU / 5) * 0.17) * s, s)
static func flame(m: MeshBuilder, p: Vector3, s := 1.0) -> void: m.lathe("room_light", p, [Vector2(0.008, 0) * s, Vector2(0.020, 0.03) * s, Vector2(0.012, 0.065) * s, Vector2(0, 0.11) * s], 6, Color(1.0, 0.72, 0.26))
## The painted guardian beside the gate: green cloth, tall crown, one hand on the club.
func guardian(p: Vector3, s: float) -> void:
	var X := b.xf; b.box("templestone", p + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 0.86), STONE.lightened(0.15), "fblrt", true); b.box("templestone", p + Vector3(0, 0.42, 0), Vector3(0.9, 0.08, 0.78), STONE.lightened(0.25), "fblrt"); solid(p + Vector3(0, 1.2, 0), Vector3(0.95, 2.4, 0.8)); b.xf = X * Transform3D(Basis.from_scale(Vector3(s, 1, 1)), p + Vector3(0, 0.46, 0))
	var sk := Color(0.34, 0.62, 0.36); var cl := Color(0.96, 0.92, 0.80); var red := Color(0.78, 0.12, 0.10); var G := Color(0.95, 0.72, 0.20)
	for q in [[-0.17, 0.05, 0.0], [0.17, 0.10, 0.06]]: var a := Vector3(q[0] * 1.15, 0.05, q[1]); var k := Vector3(q[0], 0.48, 0.09); _limb(b, a, k, 0.075, 0.095, 10, sk); _limb(b, k, Vector3(q[0] * 0.8, 0.92, 0), 0.115, 0.15, 10, cl); _ball(b, a + Vector3(0, -0.01, 0.08), Vector3(0.075, 0.05, 0.15), sk, 8); b.lathe("flat", a + Vector3(0, 0.05, 0), [Vector2(0.10, 0), Vector2(0.105, 0.05), Vector2(0.085, 0.07)], 10, G); b.lathe("flat", k + Vector3(0, 0.02, -0.02), [Vector2(0.125, 0), Vector2(0.15, 0.04), Vector2(0.12, 0.08)], 10, red)
	b.lathe("flat", Vector3(0, 0.80, 0), [Vector2(0.24, 0), Vector2(0.285, 0.10), Vector2(0.24, 0.24)], 14, cl); b.lathe("flat", Vector3(0, 0.98, 0), [Vector2(0.25, 0), Vector2(0.265, 0.05), Vector2(0.24, 0.10)], 14, G); b.box("flat", Vector3(0, 0.66, 0.20), Vector3(0.13, 0.62, 0.05), red, "flrd"); for i in 4: b.box("flat", Vector3(0, 0.42 + i * 0.13, 0.228), Vector3(0.14, 0.03, 0.02), G, "ftd")
	b.lathe("flat", Vector3(0, 1.05, 0), [Vector2(0.22, 0), Vector2(0.20, 0.10), Vector2(0.27, 0.32), Vector2(0.24, 0.44), Vector2(0.09, 0.52), Vector2(0.085, 0.60)], 14, sk); for i in 3: b.lathe("flat", Vector3(0, 1.38 - i * 0.055, 0.035 + i * 0.012), [Vector2(0.255 - i * 0.045, 0), Vector2(0.27 - i * 0.045, 0.02), Vector2(0.25 - i * 0.045, 0.04)], 14, [G, red, G][i])
	_limb(b, Vector3(-0.22, 1.46, 0.10), Vector3(0.17, 1.10, 0.20), 0.018, 0.018, 6, cl)
	for q in [[Vector3(-0.29, 1.44, 0), Vector3(-0.47, 1.16, 0.10), Vector3(-0.42, 0.98, 0.32)], [Vector3(0.29, 1.44, 0), Vector3(0.50, 1.22, 0.02), Vector3(0.40, 1.42, 0.24)]]: _ball(b, q[0], Vector3(0.10, 0.10, 0.10), sk, 10); _limb(b, q[0], q[1], 0.085, 0.07, 9, sk); _limb(b, q[1], q[2], 0.07, 0.05, 9, sk); _ball(b, q[2], Vector3(0.065, 0.075, 0.065), sk, 8); b.lathe("flat", q[0].lerp(q[1], 0.45) - Vector3(0, 0.03, 0), [Vector2(0.09, 0), Vector2(0.105, 0.03), Vector2(0.09, 0.06)], 9, G)
	_ball(b, Vector3(0, 1.74, 0.02), Vector3(0.135, 0.17, 0.145), sk, 14); for sx in [-1.0, 1.0]: _ball(b, Vector3(sx * 0.052, 1.775, 0.142), Vector3(0.030, 0.020, 0.018), Color(0.98, 0.97, 0.94), 8); _ball(b, Vector3(sx * 0.052, 1.775, 0.156), Vector3(0.012, 0.013, 0.010), Color(0.05, 0.03, 0.03), 6); _limb(b, Vector3(sx * 0.02, 1.695, 0.163), Vector3(sx * 0.115, 1.720, 0.135), 0.016, 0.006, 6, Color(0.06, 0.04, 0.03)); _limb(b, Vector3(sx * 0.02, 1.812, 0.152), Vector3(sx * 0.10, 1.822, 0.130), 0.010, 0.006, 5, Color(0.06, 0.04, 0.03)); b.lathe("flat", Vector3(sx * 0.145, 1.63, 0.0), [Vector2(0.0, 0), Vector2(0.045, 0.03), Vector2(0.03, 0.10), Vector2(0, 0.12)], 8, G)
	_ball(b, Vector3(0, 1.745, 0.165), Vector3(0.022, 0.030, 0.028), sk.lightened(0.06), 8); b.box("flat", Vector3(0, 1.672, 0.152), Vector3(0.06, 0.014, 0.01), red, "f"); b.box("flat", Vector3(0, 1.845, 0.150), Vector3(0.018, 0.05, 0.012), red, "f")
	b.lathe("flat", Vector3(0, 1.84, 0.0), [Vector2(0.15, 0), Vector2(0.175, 0.03), Vector2(0.155, 0.08), Vector2(0.165, 0.12), Vector2(0.125, 0.22), Vector2(0.135, 0.25), Vector2(0.085, 0.36), Vector2(0.09, 0.39), Vector2(0.035, 0.48), Vector2(0, 0.55)], 16, G, red, 2)
	_limb(b, Vector3(-0.44, 0.0, 0.36), Vector3(-0.42, 1.02, 0.32), 0.035, 0.03, 9, G); _ball(b, Vector3(-0.44, 0.12, 0.36), Vector3(0.12, 0.16, 0.12), red, 12); b.xf = X; swag(p + Vector3(-0.24, 2.0, 0.24), p + Vector3(0.24, 2.0, 0.24), 0.42, 14, Color(1.0, 0.55, 0.05), 0.045)

# --- the innermost room --------------------------------------------------------------------------------------
## The figure in the shrine, black stone and gold, dressed in silk and flowers. god: "ganesha", "devi" or "shiva". z of the middle, y of the floor.
func deity(god: String, y: float, z: float) -> void:
	var K := Color(0.10, 0.095, 0.10); var S := "gloss"; var o := Vector3(0, y, z); h.box("templestone", o + Vector3(0, 0.30, 0), Vector3(1.9, 0.60, 1.3), Color(0.26, 0.25, 0.25), "fblrt"); h.box("gold", o + Vector3(0, 0.62, 0), Vector3(1.7, 0.08, 1.15), GOLD, "fblrt"); h.box("gold", o + Vector3(0, 0.36, 0.66), Vector3(1.6, 0.12, 0.03), GOLD, "ftd")
	var p := o + Vector3(0, 0.66, 0); var X := h.xf
	# the arch of flames behind
	for i in 25: var a := PI * i / 24.0; var c := p + Vector3(cos(a) * 0.86, 0.72 + sin(a) * 0.86 * 1.12, -0.42); _ball(h, c, Vector3(0.075, 0.075, 0.05), GOLD, 7, "gold"); _limb(h, c, c + Vector3(cos(a), sin(a), 0) * 0.17, 0.04, 0.006, 5, GOLD, "gold")
	for s in [-1.0, 1.0]: h.lathe("gold", p + Vector3(s * 0.86, 0, -0.42), [Vector2(0.10, 0), Vector2(0.07, 0.08), Vector2(0.06, 0.62), Vector2(0.11, 0.70)], 10, GOLD)
	h.xf = X * Transform3D(Basis(), p)
	match god:
		"shiva":      # a smooth stone, a silver cobra above it, three lines of ash
			h.lathe(S, Vector3.ZERO, [Vector2(0.62, 0), Vector2(0.54, 0.10), Vector2(0.60, 0.22), Vector2(0.66, 0.26), Vector2(0.62, 0.34), Vector2(0.30, 0.34)], 26, K); h.box(S, Vector3(0.0, 0.29, 0.64), Vector3(0.20, 0.09, 0.34), K, "fblrtd"); h.lathe(S, Vector3(0, 0.32, 0), [Vector2(0.28, 0), Vector2(0.28, 0.44), Vector2(0.25, 0.58), Vector2(0.16, 0.70), Vector2(0, 0.76)], 22, K)
			for i in 3: h.lathe("cloth", Vector3(0, 0.70 + i * 0.055, 0), [Vector2(0.283, 0), Vector2(0.283, 0.024)], 22, Color(0.93, 0.92, 0.90))
			_ball(h, Vector3(0, 0.77, 0.275), Vector3(0.035, 0.05, 0.02), Color(0.80, 0.08, 0.05), 8)
			var silver := Color(0.86, 0.87, 0.90); for i in 3: h.lathe("metal", Vector3(0, 0.34 + i * 0.075, 0), [Vector2(0.29, 0), Vector2(0.335, 0.035), Vector2(0.29, 0.07)], 20, silver)
			_limb(h, Vector3(0, 0.5, -0.30), Vector3(0, 1.10, -0.24), 0.07, 0.10, 8, silver, "metal"); for i in 5: var a := (i - 2) * 0.42; _limb(h, Vector3(0, 1.05, -0.24), Vector3(sin(a) * 0.40, 1.05 + cos(a) * 0.36, -0.06), 0.09, 0.10, 8, silver, "metal"); _ball(h, Vector3(sin(a) * 0.40, 1.05 + cos(a) * 0.36, -0.03), Vector3(0.09, 0.10, 0.06), silver, 8, "metal")
			_ring(p + Vector3(0, 0.55, 0), 0.34, 0.42, 34); h.lathe("gold", Vector3(0, 1.75, 0), [Vector2(0, 0), Vector2(0.10, 0.06), Vector2(0.13, 0.18), Vector2(0.05, 0.26), Vector2(0.01, 0.8)], 10, GOLD)
		"devi":      # silk in folds, a golden face mark, four hands
			var silk: Color = [Color(0.62, 0.05, 0.14), Color(0.06, 0.36, 0.22), Color(0.70, 0.30, 0.04)][r.randi() % 3]; h.lathe("cloth", Vector3.ZERO, [Vector2(0.50, 0), Vector2(0.44, 0.12), Vector2(0.30, 0.62), Vector2(0.20, 0.84)], 26, silk); for i in 9: var a := -0.9 + i * 0.225; h.quad("gold", Vector3(sin(a) * 0.50, 0.02, cos(a) * 0.50), Vector3(sin(a + 0.05) * 0.50, 0.02, cos(a + 0.05) * 0.50), Vector3(sin(a + 0.05) * 0.215, 0.82, cos(a + 0.05) * 0.215), Vector3(sin(a) * 0.215, 0.82, cos(a) * 0.215), GOLD)
			h.lathe("gold", Vector3(0, 0.02, 0), [Vector2(0.505, 0), Vector2(0.49, 0.07)], 26, GOLD); h.lathe(S, Vector3(0, 0.80, 0), [Vector2(0.18, 0), Vector2(0.16, 0.08), Vector2(0.205, 0.26), Vector2(0.17, 0.36), Vector2(0.065, 0.42), Vector2(0.06, 0.50)], 16, K); h.lathe("gold", Vector3(0, 0.80, 0), [Vector2(0.185, 0), Vector2(0.20, 0.035), Vector2(0.18, 0.07)], 16, GOLD)
			for s in [-1.0, 1.0]: _limb(h, Vector3(s * 0.20, 1.12, 0), Vector3(s * 0.34, 0.94, 0.10), 0.055, 0.045, 8, K, S); _limb(h, Vector3(s * 0.34, 0.94, 0.10), Vector3(s * 0.27, 1.06 if s > 0 else 0.86, 0.28), 0.045, 0.035, 8, K, S); _limb(h, Vector3(s * 0.19, 1.14, -0.03), Vector3(s * 0.40, 1.10, -0.02), 0.05, 0.042, 8, K, S); _limb(h, Vector3(s * 0.40, 1.10, -0.02), Vector3(s * 0.43, 1.32, 0.04), 0.042, 0.034, 8, K, S); h.lathe("gold", Vector3(s * 0.43, 1.33, 0.04), [Vector2(0.03, 0), Vector2(0.06, 0.05), Vector2(0.04, 0.10), Vector2(0, 0.18)], 8, GOLD)
			_head(Vector3(0, 1.42, 0.03), K, S); h.lathe("gold", Vector3(0, 1.50, 0), [Vector2(0.125, 0), Vector2(0.15, 0.03), Vector2(0.13, 0.09), Vector2(0.14, 0.12), Vector2(0.10, 0.23), Vector2(0.11, 0.26), Vector2(0.05, 0.36), Vector2(0, 0.46)], 16, GOLD); _ring(p + Vector3(0, 0.80, 0.02), 0.26, 0.50, 30)
		_:      # the elephant-headed one: big belly, one broken tusk, a bowl of sweets
			var silk := Color(0.84, 0.42, 0.04); for s in [-1.0, 1.0]: _limb(h, Vector3(s * 0.18, 0.16, 0.05), Vector3(s * 0.50, 0.14, 0.22), 0.17, 0.12, 12, silk, "cloth"); _limb(h, Vector3(s * 0.50, 0.14, 0.22), Vector3(s * 0.08, 0.10, 0.44), 0.11, 0.08, 10, silk, "cloth"); _ball(h, Vector3(s * 0.05, 0.10, 0.50), Vector3(0.09, 0.06, 0.13), K, 9, S)
			_ball(h, Vector3(0, 0.46, 0.04), Vector3(0.36, 0.36, 0.33), K, 20, S); _ball(h, Vector3(0, 0.80, -0.02), Vector3(0.29, 0.20, 0.21), K, 16, S); h.lathe("gold", Vector3(0, 0.24, 0.04), [Vector2(0.33, 0), Vector2(0.36, 0.03), Vector2(0.345, 0.07)], 20, GOLD); h.lathe("gold", Vector3(0, 0.88, 0.02), [Vector2(0.25, 0), Vector2(0.22, 0.04), Vector2(0.17, 0.06)], 16, GOLD)
			_ball(h, Vector3(0, 1.10, 0.08), Vector3(0.215, 0.22, 0.20), K, 18, S); for s in [-1.0, 1.0]:
				_ball(h, Vector3(s * 0.10, 1.22, 0.08), Vector3(0.12, 0.10, 0.12), K, 10, S); _ball(h, Vector3(s * 0.32, 1.10, 0.0), Vector3(0.17, 0.20, 0.028), K.lightened(0.05), 14, S); _ball(h, Vector3(s * 0.32, 1.09, 0.018), Vector3(0.12, 0.15, 0.020), Color(0.42, 0.16, 0.12), 12, S); _ball(h, Vector3(s * 0.095, 1.12, 0.255), Vector3(0.024, 0.018, 0.012), Color(0.98, 0.95, 0.88), 8); _ball(h, Vector3(s * 0.095, 1.12, 0.265), Vector3(0.010, 0.011, 0.008), Color(0.02, 0.02, 0.02), 6)
				_limb(h, Vector3(s * 0.11, 0.99, 0.22), Vector3(s * 0.15, 0.93, 0.36 if s > 0 else 0.29), 0.028, 0.012, 8, Color(0.96, 0.93, 0.84)); _limb(h, Vector3(s * 0.27, 0.84, 0), Vector3(s * 0.46, 0.70, 0.10), 0.075, 0.06, 9, K, S); _limb(h, Vector3(s * 0.46, 0.70, 0.10), Vector3(s * 0.38, 0.62 if s > 0 else 0.84, 0.32), 0.06, 0.045, 9, K, S); _limb(h, Vector3(s * 0.25, 0.88, -0.03), Vector3(s * 0.50, 0.94, 0.0), 0.07, 0.055, 9, K, S); _limb(h, Vector3(s * 0.50, 0.94, 0.0), Vector3(s * 0.50, 1.18, 0.06), 0.055, 0.04, 9, K, S); h.lathe("gold", Vector3(s * 0.36, 0.77, 0.05), [Vector2(0.085, 0), Vector2(0.095, 0.03), Vector2(0.085, 0.06)], 9, GOLD)
			var t := [Vector3(0, 1.05, 0.24), Vector3(0.01, 0.92, 0.34), Vector3(0.0, 0.78, 0.38), Vector3(-0.05, 0.66, 0.38), Vector3(-0.15, 0.60, 0.38), Vector3(-0.24, 0.64, 0.38)]; for i in 5: _limb(h, t[i], t[i + 1], 0.10 - i * 0.014, 0.086 - i * 0.014, 10, K, S)
			h.lathe("gold", Vector3(0.38, 0.64, 0.34), [Vector2(0.03, 0), Vector2(0.09, 0.03), Vector2(0.11, 0.07), Vector2(0, 0.06)], 10, GOLD); for i in 5: _ball(h, Vector3(0.38 + cos(i * 1.26) * 0.05, 0.73, 0.34 + sin(i * 1.26) * 0.05), Vector3(0.035, 0.035, 0.035), Color(0.97, 0.92, 0.80), 7)
			for i in 3: h.box("cloth", Vector3(0, 1.21 + i * 0.03, 0.262 - i * 0.012), Vector3(0.15, 0.012, 0.012), Color(0.94, 0.93, 0.90), "ftd")
			_ball(h, Vector3(0, 1.16, 0.285), Vector3(0.02, 0.028, 0.01), Color(0.85, 0.08, 0.05), 6); h.lathe("gold", Vector3(0, 1.26, 0.05), [Vector2(0.20, 0), Vector2(0.225, 0.04), Vector2(0.19, 0.12), Vector2(0.20, 0.15), Vector2(0.13, 0.27), Vector2(0.14, 0.30), Vector2(0.05, 0.42), Vector2(0, 0.50)], 18, GOLD)
			_ring(p + Vector3(0, 0.55, 0.06), 0.33, 0.42, 32)
	h.xf = X
	for s in [-1.0, 1.0]: lamp(h, o + Vector3(s * 1.28, 0, 0.62), 1.0); h.box("rail", o + Vector3(s * 0.62, 2.55, 0.75), Vector3(0.012, 0.9, 0.012), GOLD, "fblr"); h.lathe("gold", o + Vector3(s * 0.62, 1.98, 0.75), [Vector2(0.02, -0.04), Vector2(0.11, 0.0), Vector2(0.12, 0.05), Vector2(0.02, 0.06), Vector2(0, 0.14)], 10, GOLD); flame(h, o + Vector3(s * 0.62 + 0.09, 2.03, 0.75))
	for i in 5: h.lathe("cloth", o + Vector3(-0.6 + i * 0.3, 0.66, 0.52), [Vector2(0.10, 0), Vector2(0.10, 0.02), Vector2(0.04, 0.05), Vector2(0, 0.055)], 8, [Color(0.96, 0.75, 0.12), Color(0.96, 0.94, 0.88), Color(0.35, 0.55, 0.12), Color(0.80, 0.10, 0.08), Color(0.96, 0.60, 0.08)][i])
func _head(c: Vector3, K: Color, S: String) -> void:
	_ball(h, c, Vector3(0.115, 0.14, 0.12), K, 16, S); for s in [-1.0, 1.0]: _ball(h, c + Vector3(s * 0.045, 0.02, 0.108), Vector3(0.026, 0.014, 0.010), Color(0.97, 0.95, 0.90), 8); _ball(h, c + Vector3(s * 0.045, 0.02, 0.117), Vector3(0.010, 0.011, 0.006), Color(0.02, 0.02, 0.02), 6); _limb(h, c + Vector3(s * 0.02, 0.05, 0.112), c + Vector3(s * 0.085, 0.055, 0.090), 0.006, 0.004, 5, Color(0.02, 0.02, 0.02)); h.lathe("gold", c + Vector3(s * 0.12, -0.09, 0), [Vector2(0, 0), Vector2(0.03, 0.02), Vector2(0.02, 0.07), Vector2(0, 0.08)], 8, GOLD)
	_ball(h, c + Vector3(0, -0.01, 0.125), Vector3(0.016, 0.026, 0.022), K.lightened(0.06), 8, S); _ball(h, c + Vector3(0.017, -0.022, 0.137), Vector3(0.008, 0.008, 0.008), GOLD, 6, "gold"); _ball(h, c + Vector3(0, -0.058, 0.112), Vector3(0.028, 0.010, 0.010), Color(0.62, 0.10, 0.10), 8); _ball(h, c + Vector3(0, 0.068, 0.108), Vector3(0.014, 0.018, 0.008), Color(0.85, 0.08, 0.05), 8)
## A garland that lies on the shoulders of the figure and hangs down in front.
func _ring(c: Vector3, w: float, l: float, n: int) -> void:
	for i in n: var a := TAU * i / n; flower(c + Vector3(sin(a) * w, cos(a) * l, 0.20 + 0.14 * maxf(0.0, -cos(a) + 0.3)), 0.055, [Color(1.0, 0.52, 0.04), Color(1.0, 0.95, 0.86), Color(0.86, 0.12, 0.10)][i / 3 % 3])
## The tower above the innermost room.
func spire(y: float, z: float) -> void:
	var X := b.xf; b.xf = X * Transform3D(Basis(), Vector3(0, 0, z))
	if style == "north":
		var f := func(u: float) -> float: return 4.9 * (1.0 - 0.76 * pow(u, 1.9))
		var n := 16; for i in n: var a := float(i) / n; var e := float(i + 1) / n; var y0 := y + a * 8.4; var y1 := y + e * 8.4; b.taper("templecarve" if i % 4 != 3 else "templestone", y0, y1, f.call(a), f.call(a), f.call(e), f.call(e), pal[0].lightened(0.06 * (i % 2)), pal[0].darkened(0.12)); for s in [-1.0, 1.0]: for s2 in [-1.0, 1.0]: b.box("templestone", Vector3(s * f.call(a) * 0.30, (y0 + y1) / 2, s2 * f.call(a) * 0.5), Vector3(0.45, (y1 - y0) * 0.86, 0.22), pal[1], "fblrt"); b.box("templestone", Vector3(s * f.call(a) * 0.5, (y0 + y1) / 2, s2 * f.call(a) * 0.30), Vector3(0.22, (y1 - y0) * 0.86, 0.45), pal[1], "fblrt")
		b.lathe("templestone", Vector3(0, y + 8.4, 0), [Vector2(0.5, 0), Vector2(0.95, 0.14), Vector2(0.95, 0.40), Vector2(0.4, 0.56)], 18, pal[1]); _pot(b, Vector3(0, y + 8.9, 0), 1.8); b.box("rail", Vector3(0.6, y + 9.9, 0), Vector3(0.05, 3.0, 0.05), Color(0.6, 0.6, 0.6), "fblr"); b.quad("wire", Vector3(0.62, y + 10.5, 0), Vector3(2.2, y + 10.85, 0.2), Vector3(2.2, y + 10.9, 0.2), Vector3(0.62, y + 11.35, 0), Color(0.96, 0.42, 0.03))
	elif style == "kerala":
		b.xf = X; _hip(y, z, 7.6, 7.6, 3.6, 3.6, 2.0, Color(0.56, 0.36, 0.24)); b.box("wood", Vector3(0, y + 2.4, z), Vector3(3.2, 0.9, 3.2), Color(0.42, 0.22, 0.10), "fblr"); _hip(y + 2.8, z, 5.0, 5.0, 0.12, 0.12, 2.2, Color(0.72, 0.48, 0.26)); _pot(b, Vector3(0, y + 4.9, z), 1.5)
	else:
		for t in 4:
			var w := 4.9 - t * 0.85; var y0 := y + t * 1.05; var c: Color = pal[t % 2]; b.box("plaster", Vector3(0, y0 + 0.40, 0), Vector3(w * 0.88, 0.80, w * 0.88), c.lerp(pal[2], 0.3 * (t % 2)), "fblr", true); b.box("plaster", Vector3(0, y0 + 0.90, 0), Vector3(w, 0.22, w), pal[1], "fblrtd")
			for f in 4: var B := Basis(Vector3.UP, f * PI / 2); for i in 5 - t: fig(Vector3(0, 0, z) + B * Vector3((i - (4 - t) / 2.0) * 0.72, y0 + 0.04, w * 0.47), 0.80, f * PI / 2)
			for s in [-1.0, 1.0]: for s2 in [-1.0, 1.0]: b.lathe("plaster", Vector3(s * w * 0.42, y0 + 0.98, s2 * w * 0.42), [Vector2(0.20, 0), Vector2(0.24, 0.14), Vector2(0.18, 0.32), Vector2(0, 0.52)], 8, pal[2])
		b.lathe("plaster", Vector3(0, y + 4.2, 0), [Vector2(0.95, 0), Vector2(0.80, 0.25), Vector2(1.08, 0.60), Vector2(1.02, 1.05), Vector2(0.60, 1.55), Vector2(0.15, 1.80)], 8, pal[1], pal[0], 1); b.xf = X; _pot(b, Vector3(0, y + 5.95, z), 1.4); return
	b.xf = X
## The animal that sits before the shrine and looks at it: bull, lion or mouse.
func mount(god: String, p: Vector3) -> void:
	var K := Color(0.16, 0.155, 0.16); var X := b.xf; var s: float = {"shiva": 1.0, "devi": 0.9}.get(god, 0.7); b.xf = X * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * s), p); _ball(b, Vector3(0, 0.36, -0.10), Vector3(0.36, 0.34, 0.62), K, 16, "gloss"); _ball(b, Vector3(0, 0.60, 0.30), Vector3(0.24, 0.30, 0.24), K, 12, "gloss"); _ball(b, Vector3(0, 0.86, 0.50), Vector3(0.15, 0.17, 0.24), K, 12, "gloss")
	for x in [-1.0, 1.0]: _ball(b, Vector3(x * 0.32, 0.12, 0.40), Vector3(0.10, 0.10, 0.30), K, 8, "gloss"); _ball(b, Vector3(x * 0.20, 0.95, 0.42), Vector3(0.11 if god != "" else 0.16, 0.05, 0.05), K, 8, "gloss")
	if god == "shiva": for x in [-1.0, 1.0]: _limb(b, Vector3(x * 0.09, 1.0, 0.42), Vector3(x * 0.16, 1.24, 0.46), 0.035, 0.010, 7, K, "gloss")
	if god == "devi": for i in 14: var a := TAU * i / 14; _ball(b, Vector3(cos(a) * 0.23, 0.84 + sin(a) * 0.25, 0.38), Vector3(0.09, 0.09, 0.10), Color(0.30, 0.22, 0.12), 6)
	b.lathe("gold", Vector3(0, 0.66, 0.36), [Vector2(0.24, 0), Vector2(0.26, 0.03), Vector2(0.23, 0.06)], 12, GOLD); b.xf = X
