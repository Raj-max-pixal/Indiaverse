class_name ChunkBuilder
## Builds one 80 m city block as plain data (runs on a worker thread).
## Block layout: road half-widths on every edge, footpath ring, then plots.
const S := 80.0
const PAL := [Color(0.95, 0.87, 0.70), Color(0.90, 0.68, 0.52), Color(0.72, 0.85, 0.80), Color(0.93, 0.92, 0.86), Color(0.96, 0.77, 0.42), Color(0.66, 0.78, 0.88), Color(0.88, 0.62, 0.62), Color(0.78, 0.84, 0.62), Color(0.80, 0.72, 0.84), Color(0.97, 0.94, 0.80)]
const FIXED := {"0,0": [5, 0, 13, 7, 10, 3], "1,0": [6, 4, 1, 2, 11, 12]}
const SEA_X := 4
var base := MeshBuilder.new()
var detail := MeshBuilder.new()
var solids: Array = []       # [Transform3D, size]
var inst := {}               # prop -> [Transform3D...]
var tint := {}               # prop -> [Color...]
var lights: Array = []
var r := RandomNumberGenerator.new()
var I: int
var J: int

static func kind_of(i: int, j: int) -> String:
	if i > SEA_X: return "sea"
	if i == SEA_X: return "beach"
	if i == 0 and j == -2: return "temple"
	if i == 2 and j == 1: return "park"
	return "park" if absi(hash(Vector2i(i, j) * 7919)) % 11 == 0 and absi(i) + absi(j) > 2 else "block"
func add(n: String, p: Vector3, yaw := 0.0, s := 1.0, c := Color.WHITE, solid := Vector3.ZERO) -> void:
	if not inst.has(n): inst[n] = []; tint[n] = []
	inst[n].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)); tint[n].append(c)
	if solid != Vector3.ZERO: solids.append([Transform3D(Basis(Vector3.UP, yaw), p + Vector3.UP * solid.y / 2), solid])
func solid(c: Vector3, s: Vector3) -> void: solids.append([Transform3D(base.xf.basis, base.xf * c), s])

func build(i: int, j: int) -> ChunkBuilder:
	I = i; J = j; r.seed = hash("%d/%d/indiaverse" % [i, j]); var k := kind_of(i, j); if k == "sea": return self
	if k == "beach": _beach(); return self
	_street()
	match k:
		"temple": _temple()
		"park": _park()
		_: _block()
	return self

func _flat(m: String, x0: float, z0: float, x1: float, z1: float, y: float, c := Color.WHITE, b: MeshBuilder = base) -> void:
	b.quad(m, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), c)

func _street() -> void:
	_flat("asphalt", 0, 0, S, S, 0, Color(0.82, 0.82, 0.84)); var pv := Color(0.92, 0.88, 0.84); var y := 0.14
	for q in [[5, 5, 75, 8.05], [5, 71.95, 75, 75], [5, 8, 8.05, 72], [71.95, 8, 75, 72]]: _flat("paving", q[0], q[1], q[2], q[3], y, pv)
	solids.append([Transform3D(Basis(), Vector3(40, y / 2 - 0.2, 40)), Vector3(70, y + 0.4, 70)])
	for e in 4:   # painted kerbs
		base.xf = Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(40, 0, 40)); detail.xf = base.xf; base.quad("concrete", Vector3(-35, 0, 35), Vector3(35, 0, 35), Vector3(35, y, 35), Vector3(-35, y, 35), Color(0.7, 0.68, 0.62))
		for k in 35: detail.quad("flat", Vector3(-35 + k * 2, 0.0, 35.012), Vector3(-33 + k * 2, 0.0, 35.012), Vector3(-33 + k * 2, y + 0.012, 35.0), Vector3(-35 + k * 2, y + 0.012, 35.0), Color(0.93, 0.76, 0.12) if k % 2 else Color(0.10, 0.10, 0.10))
		for q in [-24.0, 4.0]: add("lamp", base.xf * Vector3(q, y, 34.4), e * PI / 2, 1, Color.WHITE, Vector3(0.2, 3, 0.2)); lights.append(base.xf * Vector3(q, 6.1, 36))
	base.xf = Transform3D(); detail.xf = base.xf; _marks(true, true)
	for x in [18.0, 58.0]: add("pole", Vector3(x, 0.14, 5.9), 0, 1, Color.WHITE, Vector3(0.3, 4, 0.3))
	for q in [[-22.0, 18.0], [18.0, 58.0]]: _wires(Vector3(q[0], 0.14, 5.9), Vector3(q[1], 0.14, 5.9))
	for e in 4:
		var bs := Basis(Vector3.UP, e * PI / 2); var c := Vector3(40, y, 40)
		for k in 4: if r.randf() < 0.62: var n: String = ["neem", "rain", "neem", "palm"][r.randi() % 4]; add(n, c + bs * Vector3(-30 + k * 17 + r.randf_range(-3, 3), 0, 33.9), r.randf() * TAU, r.randf_range(0.8, 1.1), Color.WHITE.darkened(r.randf() * 0.18), Vector3(0.45, 3, 0.45))
		if r.randf() < 0.7: for k in r.randi_range(1, 4): add("scooter", c + bs * Vector3(r.randf_range(-6, -4) + k * 0.95 + 14, 0.0, 33.6), e * PI / 2 + r.randf_range(-0.1, 0.1) + 0.3, 1, [Color(0.75, 0.08, 0.08), Color(0.12, 0.2, 0.42), Color(0.85, 0.85, 0.82), Color(0.12, 0.12, 0.13), Color(0.1, 0.45, 0.42)][r.randi() % 5], Vector3(0.5, 1, 1.6))

func _marks(vx: bool, vz: bool) -> void:
	var w := Color(0.86, 0.85, 0.80); var y := 0.022
	for k in 10:
		if vx: _flat("flat", -0.07, 12 + k * 5.8, 0.07, 15 + k * 5.8, y, w)
		if vz: _flat("flat", 12 + k * 5.8, -0.07, 15 + k * 5.8, 0.07, y, w)
	for k in 10:
		var a := -4.6 + k * 0.97
		for q in [6.2, 71.3]:
			if vx: _flat("flat", a, q, a + 0.5, q + 2.5, y, w, detail)
			if vz: _flat("flat", q, a, q + 2.5, a + 0.5, y, w, detail)

func _wires(a: Vector3, b: Vector3) -> void:
	for h in [[7.98, -0.75], [7.98, 0.75], [7.38, 0.0], [7.38, 0.75], [6.6, 0.0]]:
		var p: Vector3 = a + Vector3(h[1] * 0.0, h[0], h[1] * 0.0); p.z += h[1]; var e := b + Vector3(0, h[0], h[1])
		for k in 8:
			var t0 := k / 8.0; var t1 := (k + 1) / 8.0; var sag := 0.8 + absf(h[1]) * 0.3; var q0 := p.lerp(e, t0) - Vector3.UP * sag * 4 * t0 * (1 - t0); var q1 := p.lerp(e, t1) - Vector3.UP * sag * 4 * t1 * (1 - t1); detail.quad("wire", q0, q1, q1 + Vector3.UP * 0.035, q0 + Vector3.UP * 0.035, Color(0.05, 0.05, 0.05))

func _block() -> void:
	_flat("ground", 8, 8, 72, 72, 0.13, Color(0.86, 0.80, 0.70)); var key := "%d,%d" % [I, J]
	# north row faces the z=J*80 road, south row faces the next one; east/west plots fill the middle
	for row in 2:
		var com := (J == 0 and row == 0) or (J == -1 and row == 1); var x := 8.0; var n := 0; var fixed: Array = FIXED.get(key, []) if row == 0 else []
		while x < 71.0:
			var w := 64.0 / 6 if fixed.size() > 0 or com else minf(r.randf_range(9, 14), 72 - x); if 72 - x - w < 8.0 and fixed.is_empty() and not com: w = 72 - x
			var shop := com or r.randf() < 0.22; var sign: int = fixed[n] if n < fixed.size() else r.randi() % 16
			_plot(Vector3(x + w / 2, 0.14, 8) if row == 0 else Vector3(72 - (x + w / 2 - 8), 0.14, 72), PI if row == 0 else 0.0, w, 20, shop, sign); x += w; n += 1
	for side in 2:
		for q in 2: _plot(Vector3(8 if side == 0 else 72, 0.14, 34.5 + q * 11), -PI / 2 if side == 0 else PI / 2, 11, 18, r.randf() < (0.8 if I == 3 and side == 1 else 0.25), r.randi() % 16)
	for k in 5: add(["neem", "palm", "bougain"][r.randi() % 3], Vector3(r.randf_range(29, 51), 0.13, r.randf_range(31, 49)), r.randf() * TAU, r.randf_range(0.8, 1.15))
	if r.randf() < 0.35 and key != "0,0": _hoarding(Vector3(40, 0, 30))

func _hoarding(p: Vector3) -> void:
	base.xf = Transform3D(Basis(Vector3.UP, PI), p + Vector3(0, 13, 0)); for x in [-3.0, 3.0]: base.box("metal", Vector3(x, -6, -0.2), Vector3(0.2, 14, 0.2), Color(0.35, 0.35, 0.37))
	base.quad("signs", Vector3(-5, 0, 0), Vector3(5, 0, 0), Vector3(5, 2.5, 0), Vector3(-5, 2.5, 0), Color.WHITE, Color(0, 0, 0, 0), Rect2(0, 0.875, 0.5, 0.125)); base.quad("flat", Vector3(5, 0, -0.05), Vector3(-5, 0, -0.05), Vector3(-5, 2.5, -0.05), Vector3(5, 2.5, -0.05), Color(0.4, 0.4, 0.42)); base.xf = Transform3D()

## p: middle of the plot frontage; local +z points to the street.
func _plot(p: Vector3, yaw: float, w: float, d: float, shop: bool, sign: int) -> void:
	base.xf = Transform3D(Basis(Vector3.UP, yaw), p); detail.xf = base.xf
	var fl := r.randi_range(1, 3) if not shop else r.randi_range(1, 4); var fh := 3.15; var col: Color = PAL[r.randi() % PAL.size()]; var trim: Color = PAL[r.randi() % PAL.size()].lightened(0.35); var W := w - (0.12 if shop else 2.2); var front := -0.02 if shop else -4.2; var D := d + front; var H := (fl + 1) * fh; var zc := front - D / 2; var style := r.randi() % 3
	solid(Vector3(0, H / 2, zc - (1.1 if shop else 0.0)), Vector3(W, H, D - (2.2 if shop else 0.0)))
	var tile := not shop and fl == 1 and r.randf() < 0.6
	if shop: _shop(W, front, fh, sign, col)
	else:
		base.box("plaster", Vector3(0, fh / 2, zc), Vector3(W, fh, D), col, "fblr", true); _house_front(w, W, front, fh, col, trim)
	base.box("plaster", Vector3(0, fh + fl * fh / 2, zc), Vector3(W, fl * fh, D), col, "fblr"); detail.box("concrete", Vector3(0, fh, front + 0.06), Vector3(W + 0.08, 0.22, 0.16), trim, "ftdlr")
	if tile: _tile_roof(W, D, H, zc, front)
	else:
		base.box("concrete", Vector3(0, H - 0.4, zc), Vector3(W, 0.1, D), Color(0.80, 0.76, 0.70), "t")
		for q in [[Vector3(0, H + 0.4, front - 0.08), Vector3(W, 0.9, 0.16)], [Vector3(0, H + 0.4, front - D + 0.08), Vector3(W, 0.9, 0.16)], [Vector3(-W / 2 + 0.08, H + 0.4, zc), Vector3(0.16, 0.9, D - 0.32)], [Vector3(W / 2 - 0.08, H + 0.4, zc), Vector3(0.16, 0.9, D - 0.32)]]: base.box("plaster", q[0], q[1], col.lightened(0.15) if style else trim)
		base.box("plaster", Vector3(-W / 2 + 2, H + 1.0, front - D + 2.6), Vector3(3, 2.6, 3.6), col.darkened(0.08)); add("tank", base.xf * Vector3(W / 2 - 1.6, H - 0.35, front - D + 2), r.randf() * 6, r.randf_range(0.9, 1.15)); if r.randf() < 0.5: add("tank", base.xf * Vector3(-W / 2 + 2, H + 2.3, front - D + 2.4), 0, 0.85)
		if r.randf() < 0.5:   # washing line
			for k in 5: var c := Color.from_hsv(r.randf(), 0.65, 0.85); detail.quad("wire", Vector3(-1.2 + k * 0.75, H + 0.65, front - 3), Vector3(-0.6 + k * 0.75, H + 0.65, front - 3), Vector3(-0.6 + k * 0.75, H + 1.6, front - 3), Vector3(-1.2 + k * 0.75, H + 1.6, front - 3), c)
	var bays := maxi(2, int(W / 3.1)); var bw := W / bays; var balc := r.randi() % 3
	for f in range(1, fl + 1):
		var y := f * fh
		for b in bays:
			var x := -W / 2 + bw * (b + 0.5)
			if balc != 2 and (b % 2 == balc or shop and b == 0): _balcony(x, y, front, bw, trim, col)
			else: _window(Vector3(x, y + 1.55, front), 1.35, 1.35, trim, not (shop and f == 1))
		for s in [-1, 1]:
			for b in 2: var sq := _side(s, W, y, front - 3.4 - b * 5.5); base.quad("glass", sq[0], sq[1], sq[2], sq[3], Color(0.13, 0.16, 0.18, r.randf()))
	if W > 6: detail.box("flat", Vector3(W / 2 - 0.25, H / 2 + 1.4, front + 0.06), Vector3(0.11, H - 2.8, 0.11), Color(0.55, 0.53, 0.50), "flr")
	base.xf = Transform3D(); detail.xf = base.xf

func _side(s: int, W: float, y: float, z: float) -> Array:
	var x := s * (W / 2 + 0.02); var a := Vector3(x, y + 0.95, z + s * 0.6); var b := Vector3(x, y + 0.95, z - s * 0.6); return [a, b, b + Vector3.UP * 1.25, a + Vector3.UP * 1.25]

func _window(c: Vector3, w: float, h: float, trim: Color, ac := true) -> void:
	var g := Color(0.12, 0.15, 0.17, r.randf()); base.quad("glass", c + Vector3(-w / 2, -h / 2, 0.02), c + Vector3(w / 2, -h / 2, 0.02), c + Vector3(w / 2, h / 2, 0.02), c + Vector3(-w / 2, h / 2, 0.02), g)
	detail.box("concrete", c + Vector3(0, h / 2 + 0.18, 0.28), Vector3(w + 0.5, 0.09, 0.58), trim, "ftdlr"); detail.box("concrete", c + Vector3(0, -h / 2 - 0.05, 0.08), Vector3(w + 0.2, 0.09, 0.16), trim, "ftdlr")
	for x in [-w / 2, 0.0, w / 2]: detail.box("flat", c + Vector3(x, 0, 0.05), Vector3(0.07, h, 0.07), Color(0.35, 0.22, 0.14) if trim.g > 0.8 else Color(0.9, 0.9, 0.88), "flr")
	for k in 4: detail.box("metal", c + Vector3(0, -h / 2 + (k + 0.7) * h / 4.4, 0.075), Vector3(w, 0.022, 0.022), Color(0.2, 0.2, 0.22), "ft")
	if r.randf() < 0.22 and ac: detail.box("flat", c + Vector3(0.1, -h / 2 - 0.42, 0.24), Vector3(0.85, 0.55, 0.36), Color(0.90, 0.90, 0.87), "ftdlr"); detail.box("flat", c + Vector3(0.0, -h / 2 - 0.42, 0.43), Vector3(0.42, 0.42, 0.02), Color(0.3, 0.3, 0.32), "f")

func _balcony(x: float, y: float, z: float, w: float, trim: Color, col: Color) -> void:
	base.box("concrete", Vector3(x, y + 0.02, z + 0.6), Vector3(w - 0.15, 0.16, 1.2), trim, "ftdlr"); base.quad("glass", Vector3(x - 0.85, y + 0.12, z + 0.02), Vector3(x + 0.85, y + 0.12, z + 0.02), Vector3(x + 0.85, y + 2.25, z + 0.02), Vector3(x - 0.85, y + 2.25, z + 0.02), Color(0.13, 0.15, 0.17, r.randf()))
	for q in [-0.85, 0.0, 0.85]: detail.box("flat", Vector3(x + q, y + 1.18, z + 0.05), Vector3(0.08, 2.15, 0.08), Color(0.42, 0.26, 0.15), "flr")
	if r.randf() < 0.45:
		base.box("plaster", Vector3(x, y + 0.55, z + 1.14), Vector3(w - 0.15, 0.95, 0.11), col.darkened(0.12), "ftblr")
		for s in [-1, 1]: base.box("plaster", Vector3(x + s * (w / 2 - 0.13), y + 0.55, z + 0.55), Vector3(0.1, 0.95, 1.1), col.darkened(0.12), "tlr")
	else:
		var m := Color(0.16, 0.16, 0.18); detail.box("metal", Vector3(x, y + 1.0, z + 1.14), Vector3(w - 0.15, 0.05, 0.05), m, "ftbd"); for k in int(w / 0.24): detail.box("metal", Vector3(x - w / 2 + 0.18 + k * 0.24, y + 0.55, z + 1.14), Vector3(0.022, 0.9, 0.022), m, "flr")
	if r.randf() < 0.3: for k in 3: detail.box("flat", Vector3(x - 0.9 + k * 0.4, y + 1.17, z + 1.12), Vector3(0.24, 0.24, 0.2), Color(0.62, 0.28, 0.16)); add("bougain", detail.xf * Vector3(x - 0.9 + k * 0.4, y + 1.0, z + 1.1), k, 0.26)
	detail.box("concrete", Vector3(x, y + 2.75, z + 0.5), Vector3(w - 0.1, 0.10, 1.0), trim, "ftdlr")

func _shop(W: float, z: float, fh: float, sign: int, col: Color) -> void:
	var back := z - 2.4; var ic := Color.from_hsv(r.randf(), 0.16, 0.92)
	base.quad("interior", Vector3(-W / 2, 0, back), Vector3(W / 2, 0, back), Vector3(W / 2, fh, back), Vector3(-W / 2, fh, back), ic, ic.darkened(0.3)); _flat_l("paving", -W / 2, back, W / 2, z, 0.06, Color(0.8, 0.72, 0.66)); base.quad("interior", Vector3(-W / 2, fh - 0.3, back), Vector3(W / 2, fh - 0.3, back), Vector3(W / 2, fh - 0.3, z), Vector3(-W / 2, fh - 0.3, z), ic.darkened(0.25))
	base.quad("concrete", Vector3(-W / 2, -0.02, z + 0.03), Vector3(W / 2, -0.02, z + 0.03), Vector3(W / 2, 0.06, z), Vector3(-W / 2, 0.06, z), Color(0.7, 0.66, 0.6)); base.box("plaster", Vector3(0, fh / 2, z - 10.5), Vector3(W, fh, 16.2), col, "lrb")
	for s in [-1, 1]: base.box("plaster", Vector3(s * (W / 2 - 0.18), fh / 2, z - 1.2), Vector3(0.36, fh, 2.4), col, "flr", true)
	solid(Vector3(-W / 2 + 0.18, fh / 2, z - 1.2), Vector3(0.36, fh, 2.4)); solid(Vector3(W / 2 - 0.18, fh / 2, z - 1.2), Vector3(0.36, fh, 2.4))
	# shelves with goods, counter, roller shutter, sign, awning
	for y in 4: base.box("flat", Vector3(0, 0.5 + y * 0.55, back + 0.18), Vector3(W - 0.8, 0.04, 0.34), Color(0.45, 0.32, 0.2), "ft"); for k in int((W - 1) / 0.30): detail.box("flat", Vector3(-W / 2 + 0.7 + k * 0.30, 0.68 + y * 0.55, back + 0.2), Vector3(r.randf_range(0.16, 0.26), r.randf_range(0.16, 0.38), 0.22), Color.from_hsv(fposmod(r.randf_range(-0.10, 0.18) + (0.0 if r.randf() < 0.75 else 0.45), 1), r.randf_range(0.15, 0.7), r.randf_range(0.45, 0.95)), "ftlr")
	var cw := W * 0.55; base.box("plaster", Vector3(-W / 2 + 0.4 + cw / 2, 0.52, z - 0.7), Vector3(cw, 1.0, 0.6), Color(0.62, 0.38, 0.22) if sign % 2 else Color(0.35, 0.55, 0.60), "fblrt"); solid(Vector3(-W / 2 + 0.4 + cw / 2, 0.52, z - 0.7), Vector3(cw, 1.0, 0.6))
	for k in 4: detail.lathe("flat", Vector3(-W / 2 + 0.7 + k * 0.42, 1.03, z - 0.7), [Vector2(0.11, 0), Vector2(0.13, 0.1), Vector2(0.13, 0.26), Vector2(0.08, 0.30), Vector2(0.09, 0.34), Vector2(0, 0.35)], 9, [Color(0.9, 0.55, 0.2), Color(0.85, 0.2, 0.15), Color(0.95, 0.85, 0.5), Color(0.35, 0.55, 0.25)][k])
	base.box("shutter", Vector3(0, fh - 0.45, z - 0.08), Vector3(W - 0.72, 0.5, 0.1), Color(0.55, 0.62, 0.66), "fbd")
	var sw := minf(W - 0.3, 7.6); var sh := sw * 0.1875; base.box("flat", Vector3(0, fh + sh / 2 - 0.35, z + 0.10), Vector3(sw + 0.1, sh + 0.1, 0.2), Color(0.2, 0.2, 0.22), "tdlr")
	base.quad("signs", Vector3(-sw / 2, fh - 0.35, z + 0.21), Vector3(sw / 2, fh - 0.35, z + 0.21), Vector3(sw / 2, fh - 0.35 + sh, z + 0.21), Vector3(-sw / 2, fh - 0.35 + sh, z + 0.21), Color.WHITE, Color(0, 0, 0, 0), Rect2((sign % 2) * 0.5, (sign / 2) * 0.09375, 0.5, 0.09375))
	var a := Color.from_hsv(r.randf(), 0.7, 0.75); var n := 8; var aw := (W - 0.3) / n
	for k in n: base.quad("flat", Vector3(-W / 2 + 0.15 + k * aw, fh - 0.95, z + 1.35), Vector3(-W / 2 + 0.15 + (k + 1) * aw, fh - 0.95, z + 1.35), Vector3(-W / 2 + 0.15 + (k + 1) * aw, fh - 0.42, z), Vector3(-W / 2 + 0.15 + k * aw, fh - 0.42, z), a if k % 2 else Color(0.95, 0.93, 0.86)); base.quad("flat", Vector3(-W / 2 + 0.15 + (k + 1) * aw, fh - 0.96, z + 1.35), Vector3(-W / 2 + 0.15 + k * aw, fh - 0.96, z + 1.35), Vector3(-W / 2 + 0.15 + k * aw, fh - 0.43, z), Vector3(-W / 2 + 0.15 + (k + 1) * aw, fh - 0.43, z), (a if k % 2 else Color(0.95, 0.93, 0.86)).darkened(0.3))
	if r.randf() < 0.6: for k in 3: var bx := Vector3(W / 2 - 1.0 - k * 0.62, 0.22, z + 0.3); detail.box("flat", bx, Vector3(0.52, 0.32, 0.42), Color(0.55, 0.38, 0.2)); detail.box("flat", bx + Vector3(0, 0.2, 0), Vector3(0.44, 0.12, 0.34), [Color(0.95, 0.5, 0.1), Color(0.3, 0.6, 0.2), Color(0.8, 0.15, 0.12)][k])
func _flat_l(m: String, x0: float, z0: float, x1: float, z1: float, y: float, c: Color) -> void: base.quad(m, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), c)

func _house_front(w: float, W: float, z: float, fh: float, col: Color, trim: Color) -> void:
	var wc := col.lerp(Color.WHITE, 0.35); var g := 1.3; var gx := -w / 2 + 2.6
	for q in [[-w / 2, gx - g], [gx + g, w / 2]]:
		var c := Vector3((q[0] + q[1]) / 2, 0.75, -0.1); base.box("plaster", c, Vector3(q[1] - q[0], 1.5, 0.2), wc, "fbtlr", true); base.box("concrete", c + Vector3(0, 0.79, 0), Vector3(q[1] - q[0] + 0.1, 0.09, 0.3), trim); solid(c, Vector3(q[1] - q[0], 1.5, 0.2))
	for s in [-1, 1]: base.box("plaster", Vector3(gx + s * (g + 0.18), 1.0, -0.1), Vector3(0.36, 2.0, 0.36), trim, "fblrt", true); detail.lathe("flat", Vector3(gx + s * (g + 0.18), 2.0, -0.1), [Vector2(0.05, 0), Vector2(0.16, 0.12), Vector2(0.16, 0.24), Vector2(0.0, 0.36)], 9, Color(0.95, 0.93, 0.88))
	for k in 9: detail.box("metal", Vector3(gx - g + 0.14 + k * 0.29, 0.85, -0.55 - 0.0), Vector3(0.03, 1.4, 0.03), Color(0.12, 0.25, 0.22), "fblr")
	detail.box("metal", Vector3(gx, 1.5, -0.55), Vector3(g * 2, 0.05, 0.05), Color(0.12, 0.25, 0.22), "fbtd"); detail.box("metal", Vector3(gx, 0.4, -0.55), Vector3(g * 2, 0.05, 0.05), Color(0.12, 0.25, 0.22), "fbtd")
	_flat_l("paving", -w / 2, z, w / 2, 0, 0.012, Color(0.85, 0.74, 0.66)); base.box("concrete", Vector3(gx, 0.15, z + 0.7), Vector3(2.6, 0.3, 1.4), trim)
	base.quad("flat", Vector3(gx - 0.55, 0.3, z + 0.03), Vector3(gx + 0.55, 0.3, z + 0.03), Vector3(gx + 0.55, 2.4, z + 0.03), Vector3(gx - 0.55, 2.4, z + 0.03), Color(0.40, 0.22, 0.11)); for q in [-0.6, 0.6]: detail.box("flat", Vector3(gx + q, 1.35, z + 0.06), Vector3(0.12, 2.2, 0.12), Color(0.30, 0.16, 0.08), "flr")
	detail.box("flat", Vector3(gx, 2.45, z + 0.06), Vector3(1.35, 0.14, 0.13), Color(0.30, 0.16, 0.08), "ftd"); for k in 7: detail.box("flat", Vector3(gx - 0.5 + k * 0.166, 2.30, z + 0.10), Vector3(0.09, 0.18, 0.02), Color(0.25, 0.5, 0.15) if k % 2 else Color(0.98, 0.6, 0.08), "f")
	base.box("concrete", Vector3(gx, fh - 0.3, z + 0.9), Vector3(3.0, 0.14, 1.8), trim, "ftdlr"); for q in [-1.3, 1.3]: base.box("plaster", Vector3(gx + q, fh / 2 - 0.1, z + 1.6), Vector3(0.24, fh - 0.4, 0.24), trim, "fblr")
	_window(Vector3(W / 4, 1.6, z), 1.6, 1.4, trim)
	base.quad("kolam", Vector3(gx - 1.0, 0.012, 1.7), Vector3(gx + 1.0, 0.012, 1.7), Vector3(gx + 1.0, 0.012, -0.0), Vector3(gx - 1.0, 0.012, -0.0), Color.WHITE)
	add("bougain", base.xf * Vector3(w / 2 - 1.2, 0, -1.3), r.randf() * 6, r.randf_range(0.9, 1.3)); if r.randf() < 0.5: add("palm", base.xf * Vector3(w / 2 - 1.4, 0, z + 1.9), r.randf() * 6, r.randf_range(0.7, 0.95))

func _tile_roof(W: float, D: float, H: float, zc: float, front: float) -> void:
	var o := 0.7; var z1 := front + o; var z0 := front - D - o; var x := W / 2 + 0.5; var t := H + 2.3; var c := Color(0.95, 0.90, 0.88)
	base.quad("rooftile", Vector3(-x, H - 0.1, z1), Vector3(x, H - 0.1, z1), Vector3(x, t, zc), Vector3(-x, t, zc), c); base.quad("rooftile", Vector3(x, H - 0.1, z0), Vector3(-x, H - 0.1, z0), Vector3(-x, t, zc), Vector3(x, t, zc), c)
	for s in [-1, 1]:
		var a := Vector3(s * W / 2, H, front); var b := Vector3(s * W / 2, H, front - D); var m := Vector3(s * W / 2, t - 0.2, zc); var c2 := Color(0.95, 0.9, 0.8)
		if s > 0: base.quad("plaster", a, b, m, a, c2)
		else: base.quad("plaster", b, a, m, b, c2)
	base.quad("flat", Vector3(x, H - 0.11, z1), Vector3(-x, H - 0.11, z1), Vector3(-x, t - 0.02, zc), Vector3(x, t - 0.02, zc), Color(0.35, 0.22, 0.14))

func _temple() -> void:
	_flat("paving", 8, 8, 72, 72, 0.15, Color(0.95, 0.90, 0.82)); var H := 3.4
	# striped compound wall; the gateway tower stands on the south side facing the street
	for e in 4:
		base.xf = Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(40, 0.14, 40)); detail.xf = base.xf
		for seg in ([[-31.0, 31.0]] if e != 0 else [[-31.0, -8.0], [8.0, 31.0]]):
			var n := int((seg[1] - seg[0]) / 1.0); for k in n: base.box("plaster", Vector3(seg[0] + k + 0.5, H / 2, 30.6), Vector3(1.0, H, 0.5), Color(0.70, 0.13, 0.08) if k % 2 else Color(0.96, 0.93, 0.86), "fbt", true)
			solid(Vector3((seg[0] + seg[1]) / 2, H / 2, 30.6), Vector3(seg[1] - seg[0], H, 0.5))
	base.xf = Transform3D(Basis(), Vector3(40, 0.14, 70)); detail.xf = base.xf; _gopuram(15.0, 9.0, 7, 27.0)
	for s in [-1, 1]: solid(Vector3(s * 5.0, 3.5, 0), Vector3(5.2, 7, 9)); solid(Vector3(0, 6.6, 0), Vector3(15, 3.0, 9))
	# pillared hall and sanctum
	base.xf = Transform3D(Basis(), Vector3(40, 0.14, 32)); detail.xf = base.xf; base.box("concrete", Vector3(0, 0.3, 0), Vector3(22, 0.6, 24), Color(0.85, 0.80, 0.72)); solid(Vector3(0, 0.1, 0), Vector3(22, 0.2, 24)); solid(Vector3(0, 0.3, -0.5), Vector3(21, 0.6, 22)); base.box("concrete", Vector3(0, 0.1, 12.4), Vector3(10, 0.2, 1.2)); solid(Vector3(0, 0.1, 12.6), Vector3(10, 0.2, 1.4))
	for x in 5: for z in 5: var c := Vector3(-9.2 + x * 4.6, 0.6, -9.5 + z * 5.0); base.box("carving", c + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), Color(0.90, 0.84, 0.74)); base.lathe("concrete", c + Vector3(0, 1.0, 0), [Vector2(0.30, 0), Vector2(0.26, 1.2), Vector2(0.34, 1.35), Vector2(0.26, 1.5), Vector2(0.26, 2.5), Vector2(0.46, 2.9)], 10, Color(0.92, 0.86, 0.76)); solid(c + Vector3(0, 1.8, 0), Vector3(0.8, 3.6, 0.8))
	base.box("carving", Vector3(0, 4.8, 0), Vector3(22, 0.8, 24), Color(0.92, 0.84, 0.70), "fblrd"); base.box("concrete", Vector3(0, 5.3, 0), Vector3(23, 0.25, 25), Color(0.85, 0.55, 0.32)); solid(Vector3(0, 5, 0), Vector3(22, 1, 24)); base.box("carving", Vector3(0, 2.5, -7), Vector3(8, 4.0, 7), Color(0.82, 0.74, 0.62)); solid(Vector3(0, 2.5, -7), Vector3(8, 4, 7))
	base.xf = Transform3D(Basis(), Vector3(40, 5.5, 25)); detail.xf = base.xf; _gopuram(7.0, 6.0, 3, 9.0, false)
	base.xf = Transform3D(Basis(), Vector3(40, 0.14, 52)); base.lathe("gold", Vector3.ZERO, [Vector2(0.9, 0), Vector2(0.8, 0.6), Vector2(0.4, 0.7), Vector2(0.16, 0.9), Vector2(0.13, 11), Vector2(0.3, 11.1), Vector2(0.0, 11.7)], 12, Color.WHITE); solid(Vector3(0, 2, 0), Vector3(1.4, 4, 1.4))
	# temple tank with steps
	base.xf = Transform3D(Basis(), Vector3(20, 0.14, 48)); for k in 5: var q := 8.0 - k * 0.9; for e in 4: var kx := base.xf; base.xf = kx * Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3.ZERO); base.box("concrete", Vector3(0, 0.42 - k * 0.08, q - 0.45), Vector3(q * 2, 0.08 + 0.7 - k * 0.1, 0.9), Color(0.88, 0.80, 0.70) if k % 2 else Color(0.72, 0.30, 0.20), "ftb"); base.xf = kx
	base.quad("glass", Vector3(-3.6, 0.14, 3.6), Vector3(3.6, 0.14, 3.6), Vector3(3.6, 0.14, -3.6), Vector3(-3.6, 0.14, -3.6), Color(0.05, 0.22, 0.20, 0.1)); solid(Vector3(0, 0.45, 0), Vector3(16, 0.9, 16))
	base.xf = Transform3D(); detail.xf = base.xf; for p in [Vector3(60, 0.14, 50), Vector3(62, 0.14, 20), Vector3(18, 0.14, 20)]: add("rain", p, r.randf() * 6, 1.15, Color.WHITE, Vector3(0.6, 3, 0.6)); add("bench", p + Vector3(0, 0, 3), 0, 1, Color.WHITE, Vector3(1.8, 0.5, 0.5))
	for p in [Vector3(33, 5, 74.4), Vector3(47, 5, 74.4)]: lights.append(p)

func _gopuram(w: float, d: float, tiers: int, h: float, gate := true) -> void:
	var y := 0.0; var stone := Color(0.86, 0.78, 0.66)
	if gate:
		for s in [-1, 1]: base.box("carving", Vector3(s * (w / 2 - 2.55), 2.9, 0), Vector3(5.1, 5.8, d), stone.darkened(0.12), "fblr", true); base.box("concrete", Vector3(s * (w / 2 - 2.55), 0.45, 0), Vector3(5.4, 0.9, d + 0.3), stone, "fblrt", true); base.box("concrete", Vector3(s * (w / 2 - 2.55), 3.0, 0), Vector3(5.25, 0.3, d + 0.15), stone.lightened(0.2), "fblrtd")
		base.box("carving", Vector3(0, 6.3, 0), Vector3(w + 0.4, 1.0, d + 0.4), stone, "fblrtd"); y = 6.8; base.quad("flat", Vector3(-2.4, 0, -d / 2 + 0.3), Vector3(-0.3, 0, -d / 2 - 2.0), Vector3(-0.3, 5.6, -d / 2 - 2.0), Vector3(-2.4, 5.6, -d / 2 + 0.3), Color(0.36, 0.20, 0.10))
	var th := (h - y) / (tiers + 1.2); var cols := [Color(0.93, 0.60, 0.42), Color(0.55, 0.78, 0.78), Color(0.96, 0.80, 0.45), Color(0.72, 0.66, 0.86), Color(0.90, 0.55, 0.60), Color(0.60, 0.80, 0.58)]; var fig := [Color(0.10, 0.45, 0.72), Color(0.92, 0.28, 0.20), Color(0.98, 0.76, 0.15), Color(0.10, 0.58, 0.38), Color(0.88, 0.36, 0.58), Color(0.96, 0.92, 0.84)]
	for t in tiers:
		var k0 := 1 - t * 0.62 / tiers; var k1 := 1 - (t + 0.8) * 0.62 / tiers; var w0 := w * k0; var d0 := d * k0; var tc: Color = cols[t % 6]; base.taper("carving", y, y + th * 0.80, w0 * 0.94, d0 * 0.94, w * k1 * 0.94, d * k1 * 0.94, tc, tc.darkened(0.25)); base.box("plaster", Vector3(0, y + th * 0.88, 0), Vector3(w * k1 + 0.35, th * 0.16, d * k1 + 0.35), tc.lightened(0.3), "fblrtd")
		for side in 4:   # painted figures under little arched niches
			var kx := detail.xf; var len := w0 if side % 2 == 0 else d0; var out := (d0 if side % 2 == 0 else w0) / 2 * 0.96; detail.xf = kx * Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(0, y, 0)); var n := int(len / 0.95)
			for f in n:
				var x := (f + 0.5) * len / n - len / 2; var c: Color = fig[(f + t * 2 + side) % 6]; var mid := f == n / 2 and side % 2 == 0; var s := th / 2.4 * (1.25 if mid else 1.0)
				if mid: detail.box("flat", Vector3(x, 0.9 * s, out), Vector3(1.0 * s, 1.9 * s, 0.3), Color(0.12, 0.07, 0.06), "flrt"); continue
				detail.box("flat", Vector3(x, 0.35 * s, out + 0.05), Vector3(0.34, 0.7, 0.26) * s, c.darkened(0.15), "flrt"); detail.box("flat", Vector3(x, 0.92 * s, out + 0.05), Vector3(0.44, 0.46, 0.28) * s, c, "flrt"); detail.lathe("flat", Vector3(x, 1.15 * s, out + 0.06), [Vector2(0.06, 0) * s, Vector2(0.14, 0.12) * s, Vector2(0.13, 0.25) * s, Vector2(0.16, 0.30) * s, Vector2(0.0, 0.58) * s], 7, c.lightened(0.25)); if f % 2: detail.lathe("flat", Vector3(x + len / n / 2, 0, out), [Vector2(0.10, 0) * s, Vector2(0.09, 1.5 * s), Vector2(0.17 * s, 1.6 * s)], 6, Color(0.97, 0.9, 0.72))
			detail.xf = kx
		y += th
	# barrel vault crown with gold finials
	var cw := w * 0.40; var cd := d * 0.42; var n := 10; var top := th * 1.1
	for k in n:
		var a0 := PI * k / n; var a1 := PI * (k + 1) / n; var p0 := Vector2(cos(a0) * cd / 2, sin(a0) * top + 0.0); var p1 := Vector2(cos(a1) * cd / 2, sin(a1) * top); base.quad("carving", Vector3(-cw / 2, y + p0.y, p0.x), Vector3(cw / 2, y + p0.y, p0.x), Vector3(cw / 2, y + p1.y, p1.x), Vector3(-cw / 2, y + p1.y, p1.x), Color(0.95, 0.72, 0.38))
		for s in [-1, 1]:
			var a := Vector3(s * cw / 2, y, 0); var b := Vector3(s * cw / 2, y + p0.y, p0.x); var c := Vector3(s * cw / 2, y + p1.y, p1.x); var red := Color(0.85, 0.30, 0.20)
			if s > 0: base.quad("flat", a, b, c, a, red)
			else: base.quad("flat", a, c, b, a, red)
	for k in tiers: base.lathe("gold", Vector3((k - (tiers - 1) / 2.0) * cw / tiers, y + top, 0), [Vector2(0.05, -0.1), Vector2(0.18, 0.08), Vector2(0.22, 0.25), Vector2(0.08, 0.42), Vector2(0.12, 0.5), Vector2(0.0, 0.95)], 8, Color.WHITE)

func _park() -> void:
	_flat("ground", 8, 8, 72, 72, 0.13); _flat("paving", 37, 8, 43, 72, 0.15, Color(0.95, 0.80, 0.72)); _flat("paving", 8, 37, 72, 43, 0.155, Color(0.95, 0.80, 0.72)); _flat("sand", 48, 48, 68, 66, 0.15)
	for e in 4: var kx := Transform3D(Basis(Vector3.UP, e * PI / 2), Vector3(40, 0.14, 40)); base.xf = kx; detail.xf = kx; for q in [[-32.0, -4.0], [4.0, 32.0]]: base.box("plaster", Vector3((q[0] + q[1]) / 2, 0.35, 31.6), Vector3(q[1] - q[0], 0.7, 0.3), Color(0.95, 0.85, 0.55), "fbtlr", true); solid(Vector3((q[0] + q[1]) / 2, 0.35, 31.6), Vector3(q[1] - q[0], 0.7, 0.3)); for k in int((q[1] - q[0]) / 0.35): detail.box("metal", Vector3(q[0] + k * 0.35, 1.05, 31.6), Vector3(0.03, 0.8, 0.03), Color(0.1, 0.3, 0.2), "fblr")
	base.xf = Transform3D(); detail.xf = base.xf
	base.lathe("concrete", Vector3(40, 0.14, 40), [Vector2(3.4, 0), Vector2(3.4, 0.6), Vector2(3.1, 0.62), Vector2(3.1, 0.45), Vector2(0.4, 0.42), Vector2(0.3, 1.6), Vector2(1.2, 1.9), Vector2(0.2, 1.8), Vector2(0.15, 2.5), Vector2(0.0, 2.7)], 20, Color(0.92, 0.88, 0.82)); solids.append([Transform3D(Basis(), Vector3(40, 0.5, 40)), Vector3(5, 1, 5)])
	for k in 12: var p := Vector3(r.randf_range(12, 34), 0.13, r.randf_range(12, 68)); add(["rain", "neem", "palm"][k % 3], p, r.randf() * 6, r.randf_range(0.9, 1.25), Color.WHITE, Vector3(0.5, 3, 0.5))
	for k in 5: add("rain", Vector3(r.randf_range(47, 68), 0.13, r.randf_range(12, 33)), r.randf() * 6, 1.0, Color.WHITE, Vector3(0.5, 3, 0.5))
	for k in 6: add("bench", Vector3(36.2, 0.15, 12 + k * 4.2 + (30 if k > 2 else 0)), PI / 2, 1, Color.WHITE, Vector3(0.5, 0.5, 1.8)); add("bougain", Vector3(44.5, 0.14, 12 + k * 4.2 + (30 if k > 2 else 0)), k, 1.2)

func _beach() -> void:
	_flat("asphalt", 0, 0, 5, S, 0); _marks(true, false); _flat("paving", 5, 0, 14, S, 0.14, Color(0.98, 0.86, 0.76)); base.quad("concrete", Vector3(5, 0, 0), Vector3(5, 0, S), Vector3(5, 0.14, S), Vector3(5, 0.14, 0)); for k in 40: detail.quad("flat", Vector3(4.985, 0, k * 2), Vector3(4.985, 0, k * 2 + 2), Vector3(5, 0.152, k * 2 + 2), Vector3(5, 0.152, k * 2), Color(0.93, 0.76, 0.12) if k % 2 else Color(0.1, 0.1, 0.1))
	solids.append([Transform3D(Basis(), Vector3(9.5, -0.03, 40)), Vector3(9, 0.34, S)]); _flat("sand", 14, 0, 58, S, 0.06, Color(0.86, 0.82, 0.76)); base.quad("sand", Vector3(58, 0.06, S), Vector3(100, -2.4, S), Vector3(100, -2.4, 0), Vector3(58, 0.06, 0), Color(0.80, 0.74, 0.66))
	for k in 10: if k % 5 != 2: base.box("plaster", Vector3(14.2, 0.36, 4 + k * 8), Vector3(0.4, 0.7, 7.4), Color(0.96, 0.90, 0.78), "fblrt", true); solids.append([Transform3D(Basis(), Vector3(14.2, 0.36, 4 + k * 8)), Vector3(0.4, 0.7, 7.4)])
	for k in 3: add("lamp", Vector3(6, 0.14, 12 + k * 28), -PI / 2, 1, Color.WHITE, Vector3(0.2, 3, 0.2)); lights.append(Vector3(4.4, 6.1, 12 + k * 28)); add("bench", Vector3(12.6, 0.14, 22 + k * 20), PI / 2, 1, Color.WHITE, Vector3(0.5, 0.5, 1.8))
	for k in 6: add("palm", Vector3(r.randf_range(7.5, 11), 0.14, 6 + k * 13.3), r.randf() * 6, r.randf_range(0.85, 1.15), Color.WHITE, Vector3(0.4, 4, 0.4))
	for k in 3: add("stall", Vector3(r.randf_range(19, 32), 0.06, 8 + k * 26 + r.randf_range(0, 12)), -PI / 2 + r.randf_range(-0.5, 0.5), 1, Color.WHITE, Vector3(1.8, 2, 1.1)); add("boat", Vector3(r.randf_range(46, 60), 0.02, 10 + k * 25 + r.randf_range(0, 8)), PI / 2 + r.randf_range(-0.3, 0.3), 1.1, [Color.WHITE, Color(1, 0.85, 0.6), Color(0.8, 1, 0.8)][k], Vector3(1.8, 1, 6))
	if J == -1:   # lighthouse
		var pr := []; for k in 13: pr.append(Vector2(3.0 - k * 0.11, k * 2.2))
		for k in 12: base.lathe("plaster", Vector3(32, 0.1, 44), [pr[k], pr[k + 1]], 20, Color(0.80, 0.12, 0.08) if k % 2 else Color(0.96, 0.95, 0.92))
		base.lathe("concrete", Vector3(32, 26.5, 44), [Vector2(1.7, 0), Vector2(2.6, 0.3), Vector2(2.6, 1.3), Vector2(2.5, 1.3), Vector2(2.5, 0.4), Vector2(1.3, 0.4)], 20, Color.WHITE); base.lathe("bulb", Vector3(32, 26.9, 44), [Vector2(1.2, 0), Vector2(1.2, 2.2)], 14, Color(0.9, 0.95, 1)); base.lathe("flat", Vector3(32, 29.1, 44), [Vector2(1.6, 0), Vector2(1.2, 0.7), Vector2(0.15, 1.3), Vector2(0.08, 2.4), Vector2(0, 2.5)], 14, Color(0.75, 0.12, 0.08)); solids.append([Transform3D(Basis(), Vector3(32, 13, 44)), Vector3(4.6, 26, 4.6)]); base.box("flat", Vector3(28.98, 1.2, 44), Vector3(0.1, 2.2, 1.1), Color(0.2, 0.3, 0.35), "lfbt")
