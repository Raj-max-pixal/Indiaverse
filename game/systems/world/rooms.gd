class_name Rooms extends Interior
## The rooms people live and shop in: a house with hall, kitchen, bathroom, bedroom and study, shops that sell one kind of thing, a mall and a cinema.
const WOOD := Color(0.50, 0.32, 0.19)
const DARK := Color(0.30, 0.18, 0.11)
const CREAM := Color(0.94, 0.91, 0.84)
const STEEL := Color(0.80, 0.81, 0.83)
var shower := Vector3.ZERO
var sofa := Vector3.ZERO
var _spray: CPUParticles3D

func _lamp(p: Vector3, e: float, r: float, w := 0.6) -> void: _b.box("paint", p + Vector3(0, -0.02, 0), Vector3(w + 0.08, 0.05, w + 0.08), Color(0.9, 0.9, 0.9), "fblr"); _b.box("room_light", p + Vector3(0, -0.035, 0), Vector3(w, 0.03, w), Color(1, 0.97, 0.90), "d"); _light(p - Vector3(0, 0.5, 0), e, r)
## A partition from a to b with door openings, painted differently on its two sides. doors: distances along it.
func _wall(a: Vector3, b: Vector3, doors: Array, H: float, left: Color, right: Color, dw := 1.0) -> void:
	var d := (b - a).normalized(); var L := a.distance_to(b); var n := Vector3.UP.cross(d) * 0.07; var s := 0.0; var cuts := doors.duplicate(); cuts.append(L + dw / 2)
	for c in cuts:
		var e: float = minf(L, c - dw / 2)
		if e - s > 0.05: var p := a + d * s; var w := d * (e - s); _panel("wallpaint", p + n, w, Vector3.UP * H, right, 0.5, 0.74); _panel("wallpaint", p + w - n, -w, Vector3.UP * H, left, 0.5, 0.74); for k in [[1, 0.012, right], [-1, -0.012, left]]: var o: Vector3 = p + n * k[0] + Vector3.UP.cross(d) * k[1]; _b.box("gloss", o + w / 2 + Vector3.UP * 0.05, Vector3(absf(w.x) + 0.012, 0.10, absf(w.z) + 0.012), DARK, "fblrt"); _solid(p + w / 2 + Vector3.UP * H / 2, Vector3(maxf(absf(w.x), 0.14), H, maxf(absf(w.z), 0.14)))
		if c < L:
			var m: Vector3 = a + d * c; var hh := H - 2.12; _panel("wallpaint", a + d * (c - dw / 2) + n + Vector3.UP * 2.12, d * dw, Vector3.UP * hh, right, 0.3, 0.8); _panel("wallpaint", a + d * (c + dw / 2) - n + Vector3.UP * 2.12, -d * dw, Vector3.UP * hh, left, 0.3, 0.8); var ax := absf(d.x) > 0.5
			for q in [-1, 1]: _b.box("wood", m + d * q * (dw / 2 - 0.03) + Vector3.UP * 1.06, Vector3(0.07 if ax else 0.20, 2.12, 0.20 if ax else 0.07), DARK, "fblr")
			_b.box("wood", m + Vector3.UP * 2.09, Vector3(dw if ax else 0.20, 0.08, 0.20 if ax else dw), DARK, "fblrtd")
		s = c + dw / 2
func _curtain(c: Vector3, w: float, h: float, yaw: float, col: Color) -> void:
	if HouseKit.KIT.has(kind): return      # curtains of homes move: systems/living/house.gd
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("rail", Vector3(0, h / 2 + 0.06, 0.12), Vector3(w + 0.5, 0.03, 0.03), Color(0.70, 0.55, 0.30), "fblrtd")
	for s in [-1, 1]:
		for i in 6: var x: float = s * (w / 2 - 0.02 + i * 0.055); _b.box("linen", Vector3(x, 0, 0.11 + 0.03 * (i % 2)), Vector3(0.056, h + 0.1, 0.03), col * (0.80 if i % 2 else 1.0), "flr", true)
	_b.xf = _at
func _picture(c: Vector3, w: float, h: float, yaw: float, cols: Array) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("wood", Vector3(0, 0, 0.015), Vector3(w, h, 0.03), DARK, "fblrtd"); _b.box("paint", Vector3(0, 0, 0.032), Vector3(w - 0.07, h - 0.07, 0.002), CREAM, "f"); var y := -h / 2 + 0.08
	for i in cols.size(): var hh := (h - 0.16) / cols.size(); _b.box("paint", Vector3(0, y + hh / 2, 0.034 + i * 0.0005), Vector3(w - 0.16, hh, 0.001), cols[i], "f"); y += hh
	_b.xf = _at
func _plant(c: Vector3, h := 1.0) -> void:
	_b.lathe("gloss", c, [Vector2(0.12, 0), Vector2(0.17, 0.28), Vector2(0.18, 0.30), Vector2(0.15, 0.30), Vector2(0.0, 0.27)], 16, Color(0.72, 0.38, 0.24)); _shade(c, Vector2(0.3, 0.3), 0.3)
	for i in 16: var a := i * 2.4; var r := 0.10 + 0.24 * _r.randf(); var o := c + Vector3(0, 0.28, 0); var t := c + Vector3(cos(a) * r, h * _r.randf_range(0.55, 1.0), sin(a) * r); var sd := Vector3(-sin(a), 0, cos(a)) * 0.05; var mid := o.lerp(t, 0.6) + Vector3(0, 0.06, 0); var g := Color(0.16, 0.36 + 0.12 * _r.randf(), 0.13); _b.quad("wire", o - sd * 0.3, o + sd * 0.3, mid + sd, mid - sd, g); _b.quad("wire", mid - sd, mid + sd, t + sd * 0.1, t - sd * 0.1, g.lightened(0.1))
func _pot(c: Vector3, r := 0.13, h := 0.13, col := STEEL, m := "rail") -> void: _b.lathe(m, c, [Vector2(0.0, 0.0), Vector2(r * 0.85, 0.005), Vector2(r, h * 0.5), Vector2(r * 0.93, h), Vector2(r * 1.05, h * 1.05), Vector2(r * 0.88, h), Vector2(r * 0.8, h * 0.2), Vector2(0, h * 0.18)], 18, col)
func _sofa(c: Vector3, yaw: float, w: float, col: Color) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("hide", Vector3(0, 0.19, 0), Vector3(w, 0.24, 0.84), col * 0.85, "fblrtd", true); _b.box("hide", Vector3(0, 0.56, -0.36), Vector3(w, 0.62, 0.20), col * 0.92, "fblrt", true); var n := int(w / 0.66)
	for i in n: var x := -w / 2 + 0.18 + (w - 0.36) * (i + 0.5) / n; var cw := (w - 0.36) / n - 0.02; _b.box("hide", Vector3(x, 0.38, 0.05), Vector3(cw, 0.15, 0.70), col, "fblrt", true); _b.box("hide", Vector3(x, 0.63, -0.21), Vector3(cw, 0.40, 0.15), col * 1.06, "fblrt", true)
	for s in [-1, 1]: _b.box("hide", Vector3(s * (w / 2 - 0.09), 0.36, 0.0), Vector3(0.20, 0.58, 0.84), col * 0.95, "fblrt", true); for z in [-0.33, 0.33]: _b.box("wood", Vector3(s * (w / 2 - 0.12), 0.035, z), Vector3(0.06, 0.07, 0.06), DARK, "fblr")
	for q in [[-1, Color(0.80, 0.55, 0.16)], [1, Color(0.16, 0.36, 0.38)]]: _b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c) * Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, 0.2 * q[0]), Vector3(q[0] * (w / 2 - 0.40), 0.62, -0.05)); _b.box("linen", Vector3.ZERO, Vector3(0.40, 0.38, 0.13), q[1], "fblrtd", true)
	_b.xf = _at; var sd := absf(sin(yaw)) > 0.5; _solid(c + Vector3(0, 0.3, 0), Vector3(0.84, 0.6, w) if sd else Vector3(w, 0.6, 0.84)); _shade(c, Vector2(0.84, w) if sd else Vector2(w, 0.84))

# --- the house -------------------------------------------------------------------------
##   bedroom | bathroom | study        (back)
##   hall with the television | kitchen     (front door in the hall)
func _home(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var wx := 2.3; var hall := Dwell.colour(f, "wall", Color(0.95, 0.91, 0.82)); var bedc := Color(0.80, 0.86, 0.88); var kit := Color(0.96, 0.92, 0.76); var bath := Dwell.colour(f, "tiles", Color(0.88, 0.93, 0.95)); var stud := Color(0.86, 0.90, 0.82)
	_wall(Vector3(-x, 0, 0), Vector3(x, 0, 0), [x - 0.9, x + 1.6, x + 4.6], H, bedc, hall); _wall(Vector3(wx, 0, 0), Vector3(wx, 0, z), [2.4], H, kit, hall, 1.15); _wall(Vector3(0.45, 0, -z), Vector3(0.45, 0, 0), [], H, bath, bedc); _wall(Vector3(3.1, 0, -z), Vector3(3.1, 0, 0), [], H, stud, bath)
	for q in [["Hall", Vector3(-2.0, 0, 2.6), 1.5, 8.0], ["", Vector3(-3.1, 0, -2.6), 1.2, 6.5], ["", Vector3(1.8, 0, -2.6), 1.1, 4.5], ["", Vector3(4.5, 0, 2.6), 1.25, 6.0], ["", Vector3(4.9, 0, -2.6), 1.1, 5.5]]: _lamp(q[1] + Vector3(0, H, 0), q[2], q[3])
	_fan(Vector3(-3.6, H, 2.9)); _fan(Vector3(-3.9, H, -2.2)); _fan(Vector3(4.9, H, -1.4))
	# hall: the sofa looks at the television on the west wall
	var ty := 2.75; _box("wood", Vector3(-x + 0.26, 0.24, ty), Vector3(0.46, 0.40, 2.1), WOOD, true); for i in 3: _b.box("wood", Vector3(-x + 0.50, 0.24, ty - 0.68 + i * 0.68), Vector3(0.02, 0.34, 0.64), WOOD * 1.2, "rtdfb")
	var big := GameState.bag.has("tv"); var ts := Vector2(1.46, 0.82) if big else Vector2(0.98, 0.55); var tv := TvSet.make(ts, 480); tv.position = Vector3(-x + 0.115, 1.22 if big else 1.02, ty); tv.rotation.y = PI / 2; add_child(tv); tvs.append(tv); _b.box("paint", Vector3(-x + 0.07, tv.position.y, ty), Vector3(0.06, ts.y + 0.04, ts.x + 0.04), Color(0.02, 0.02, 0.025), "fbtdr"); _b.box("gloss", Vector3(-x + 0.24, 0.47, ty - 0.75), Vector3(0.22, 0.05, 0.30), Color(0.05, 0.05, 0.06), "fblrt")
	if GameState.bag.has("speaker"): for s in [-1, 1]: _b.box("gloss", Vector3(-x + 0.26, 0.60, ty + s * 0.95), Vector3(0.20, 0.32, 0.17), Color(0.05, 0.05, 0.06), "fblrt"); _b.box("paint", Vector3(-x + 0.363, 0.60, ty + s * 0.95), Vector3(0.004, 0.26, 0.13), Color(0.14, 0.14, 0.15), "r")
	var sx := -x + 3.55; _sofa(Vector3(sx, 0, ty), -PI / 2, 2.15, Dwell.colour(f, "sofa", Color(0.46, 0.30, 0.20))); sofa = Vector3(sx - 0.16, 0, ty); _spot(Vector3(sx - 0.95, 0, ty), "tv", "Sit down and watch TV"); _sofa(Vector3(-x + 1.75, 0, z - 0.52), PI, 1.05, Dwell.colour(f, "sofa", Color(0.46, 0.30, 0.20)))
	_b.box("linen", Vector3(-x + 1.95, 0.008, ty - 0.1), Vector3(2.0, 0.014, 2.5), Color(0.42, 0.10, 0.12), "tfblr"); _b.box("linen", Vector3(-x + 1.95, 0.016, ty - 0.1), Vector3(1.76, 0.004, 2.26), Color(0.80, 0.66, 0.42), "t"); _b.box("linen", Vector3(-x + 1.95, 0.019, ty - 0.1), Vector3(1.60, 0.004, 2.10), Color(0.46, 0.13, 0.13), "t"); _table(Vector3(-x + 1.85, 0, ty), Vector3(0.55, 0.40, 1.0), WOOD, "wood"); _b.box("cloth", Vector3(-x + 1.80, 0.425, ty + 0.2), Vector3(0.21, 0.02, 0.28), Color(0.88, 0.86, 0.80), "fblrt"); _pot(Vector3(-x + 1.9, 0.405, ty - 0.25), 0.05, 0.09)
	_window(Vector3(-4.9, 1.65, z), 1.5, 1.2, PI); _curtain(Vector3(-4.9, 1.65, z), 1.5, 1.45, PI, Color(0.76, 0.52, 0.24)); _picture(Vector3(-1.95, 1.65, 0.07 + 0.0), 0.9, 0.62, 0, [Color(0.10, 0.36, 0.46), Color(0.22, 0.52, 0.58), Color(0.94, 0.62, 0.32), Color(0.98, 0.80, 0.50)]); _picture(Vector3(-4.7, 1.65, 0.07), 0.5, 0.62, 0, [Color(0.55, 0.12, 0.10), Color(0.84, 0.60, 0.18), Color(0.60, 0.16, 0.12)])
	_box("wood", Vector3(1.55, 0.35, z - 0.25), Vector3(0.95, 0.70, 0.34), WOOD, true); for i in 3: _pair(Vector3(1.28 + i * 0.27, 0.70, z - 0.25), 0.0, [Color(0.36, 0.20, 0.10), Color(0.1, 0.1, 0.1), Color(0.5, 0.1, 0.1)][i]); _plant(Vector3(-x + 0.4, 0, 0.55), 1.15); _plant(Vector3(1.85, 0, 0.45), 0.9); _b.box("signpaint", Vector3(0.85, 1.75, 0.075), Vector3(0.36, 0.52, 0.01), Color(0.75, 0.30, 0.10), "f"); _text("2026", Vector3(0.85, 1.90, 0.09), 0, 0.26, 0.10, Color.WHITE)
	# kitchen
	var top := Color(0.08, 0.08, 0.09); _box("wood", Vector3(x - 0.32, 0.42, 2.55), Vector3(0.6, 0.84, 5.1), Color(0.66, 0.50, 0.34), true); _b.box("gloss", Vector3(x - 0.33, 0.87, 2.55), Vector3(0.66, 0.05, 5.1), top, "fblrtd"); for i in 6: _b.box("wood", Vector3(x - 0.63, 0.46, 0.55 + i * 0.8), Vector3(0.025, 0.70, 0.74), Color(0.74, 0.58, 0.40), "fbltd"); _b.box("rail", Vector3(x - 0.655, 0.72, 0.55 + i * 0.8), Vector3(0.02, 0.02, 0.20), STEEL, "fbltd")
	_panel("gloss", Vector3(x - 0.012, 0.9, 0.05), Vector3(0, 0, z - 0.1), Vector3.UP * 0.62, Color(0.82, 0.88, 0.86), 0.3, 0.8); for i in 5: _b.box("paint", Vector3(x - 0.016, 1.2, 0.9 + i * 0.85), Vector3(0.006, 0.6, 0.012), Color(0.6, 0.66, 0.64), "l")
	_box("rail", Vector3(x - 0.34, 0.95, 1.7), Vector3(0.42, 0.10, 0.70), Color(0.55, 0.55, 0.57)); for dz in [-0.17, 0.17]: _b.lathe("paint", Vector3(x - 0.34, 1.0, 1.7 + dz), [Vector2(0.09, 0), Vector2(0.09, 0.03), Vector2(0.05, 0.04)], 14, Color(0.06, 0.06, 0.06))
	_pot(Vector3(x - 0.34, 1.04, 1.87), 0.15, 0.15); _pot(Vector3(x - 0.34, 1.04, 1.53), 0.12, 0.16, Color(0.80, 0.56, 0.30)); _b.box("rail", Vector3(x - 0.34, 0.90, 3.6), Vector3(0.44, 0.012, 0.62), STEEL, "t"); _b.box("paint", Vector3(x - 0.34, 0.907, 3.6), Vector3(0.36, 0.002, 0.52), Color(0.30, 0.31, 0.33), "t"); _b.lathe("rail", Vector3(x - 0.10, 0.90, 3.6), [Vector2(0.018, 0), Vector2(0.014, 0.28)], 10, STEEL); _b.box("rail", Vector3(x - 0.19, 1.17, 3.6), Vector3(0.20, 0.022, 0.022), STEEL, "fblrtd")
	_b.box("wood", Vector3(x - 0.18, 1.62, 1.75), Vector3(0.34, 0.035, 2.6), WOOD, "fblrtd"); for i in 9: _b.lathe("rail" if i % 3 else "gloss", Vector3(x - 0.18, 1.64, 0.65 + i * 0.27), [Vector2(0, 0), Vector2(0.075, 0.0), Vector2(0.08, 0.14 + 0.02 * (i % 3)), Vector2(0.04, 0.16 + 0.02 * (i % 3)), Vector2(0, 0.17 + 0.02 * (i % 3))], 16, [Color(0.75, 0.25, 0.12), STEEL, Color(0.85, 0.62, 0.30)][i % 3]); _window(Vector3(x, 1.75, 3.9), 1.1, 0.95, -PI / 2)
	_box("gloss", Vector3(wx + 0.45, 0.90, 0.45), Vector3(0.68, 1.8, 0.66), Color(0.55, 0.10, 0.13), true); _b.box("paint", Vector3(wx + 0.45, 1.25, 0.785), Vector3(0.69, 0.012, 0.01), Color(0.1, 0.05, 0.05), "f"); for y in [0.95, 1.42]: _b.box("rail", Vector3(wx + 0.20, y, 0.80), Vector3(0.025, 0.28, 0.03), STEEL, "flrtd")
	_spot(Vector3(wx + 0.6, 0, 1.45), "fridge", "Open the fridge"); _spot(Vector3(x - 1.05, 0, 1.7), "stove", "Use the stove"); _machines(x, z, wx); _table(Vector3(4.0, 0, 3.75), Vector3(1.0, 0.75, 1.0), WOOD, "wood"); _chair(Vector3(3.2, 0, 3.75), PI / 2, Color(0.60, 0.12, 0.10)); _chair(Vector3(4.0, 0, 4.55), PI, Color(0.60, 0.12, 0.10)); _pot(Vector3(4.0, 0.76, 3.75), 0.16, 0.06); for i in 4: _b.lathe("gloss", Vector3(3.94 + 0.07 * (i % 2), 0.80, 3.71 + 0.08 * int(i / 2)), [Vector2(0, 0), Vector2(0.036, 0.02), Vector2(0.04, 0.045), Vector2(0.02, 0.075), Vector2(0, 0.08)], 10, [Color(0.85, 0.15, 0.08), Color(0.92, 0.62, 0.10), Color(0.45, 0.62, 0.15), Color(0.80, 0.20, 0.10)][i])
	if self is RoomsNew: var me := self as RoomsNew; me._ground(S, 0); me._trophies(Vector3(0.3, 1.35, 0.08), 0.0); _spot(Vector3(-2.1, 0, z - 0.9), "house", "Change the house")
	# bedroom
	var bx := -4.35; _box("wood", Vector3(bx, 0.17, -z + 1.12), Vector3(1.75, 0.34, 2.1), DARK, true); _b.box("wood", Vector3(bx, 0.62, -z + 0.06), Vector3(1.9, 1.24, 0.09), DARK, "fblrt"); _b.box("hide", Vector3(bx, 0.85, -z + 0.12), Vector3(1.66, 0.50, 0.06), Color(0.52, 0.36, 0.24), "fblrt", true); _b.box("linen", Vector3(bx, 0.45, -z + 1.14), Vector3(1.68, 0.22, 1.98), CREAM, "fblrt", true); _b.box("linen", Vector3(bx, 0.555, -z + 1.42), Vector3(1.76, 0.08, 1.45), Color(0.16, 0.34, 0.42), "fblrt", true); _b.box("linen", Vector3(bx, 0.60, -z + 0.80), Vector3(1.76, 0.025, 0.26), Color(0.86, 0.80, 0.66), "fblrt"); _solid(Vector3(bx, 0.3, -z + 1.14), Vector3(1.75, 0.6, 2.1))
	for s in [-1, 1]: _b.box("linen", Vector3(bx + s * 0.42, 0.62, -z + 0.40), Vector3(0.62, 0.14, 0.38), Color(0.97, 0.96, 0.94), "fblrt", true); _box("wood", Vector3(bx + s * 1.22, 0.25, -z + 0.28), Vector3(0.44, 0.50, 0.42), WOOD, true); _b.lathe("gloss", Vector3(bx + s * 1.22, 0.50, -z + 0.28), [Vector2(0.07, 0), Vector2(0.03, 0.03), Vector2(0.02, 0.22)], 14, Color(0.75, 0.58, 0.30)); _b.lathe("room_light", Vector3(bx + s * 1.22, 0.70, -z + 0.28), [Vector2(0.13, 0), Vector2(0.09, 0.18)], 18, Color(1, 0.80, 0.52))
	bed = Vector3(bx + 0.42, 0.63, -z + 1.14); _spot(Vector3(bx + 1.35, 0, -z + 1.35), "sleep", "Sleep till morning"); _b.box("linen", Vector3(bx, 0.008, -1.45), Vector3(2.3, 0.014, 1.3), Color(0.52, 0.56, 0.52), "tfblr")
	_box("wood", Vector3(-0.02 - 0.0, 1.05, -z + 1.4), Vector3(0.6, 2.1, 1.9), WOOD, true); for i in 3: _b.box("wood", Vector3(-0.335, 1.05, -z + 0.78 + i * 0.63), Vector3(0.03, 1.98, 0.60), WOOD * 1.2, "fbltd"); _b.box("rail", Vector3(-0.36, 1.05, -z + 0.56 + i * 0.63), Vector3(0.02, 0.18, 0.02), Color(0.8, 0.65, 0.35), "fbl"); _spot(Vector3(-0.95, 0, -z + 1.4), "wardrobe", "Change clothes"); _b.box("mirror", Vector3(-0.352, 1.25, -z + 1.41), Vector3(0.004, 1.3, 0.44), Color(0.75, 0.80, 0.82), "l")
	_window(Vector3(-x, 1.65, -2.4), 1.5, 1.2, PI / 2); _curtain(Vector3(-x, 1.65, -2.4), 1.5, 1.45, PI / 2, Color(0.20, 0.38, 0.44)); _b.box("gloss", Vector3(bx, 2.45, -z + 0.12), Vector3(0.95, 0.28, 0.22), Color(0.94, 0.95, 0.95), "fblrtd"); _b.box("paint", Vector3(bx, 2.35, -z + 0.232), Vector3(0.85, 0.05, 0.004), Color(0.2, 0.2, 0.22), "f")
	# bathroom: tiled to the ceiling of the door, shower behind frosted glass
	for q in [[Vector3(0.53, 0, -z + 0.012), Vector3(2.5, 0, 0)], [Vector3(3.018, 0, -z), Vector3(0, 0, z - 0.08)], [Vector3(0.532, 0, -0.08), Vector3(0, 0, -z + 0.08)]]:
		_panel("gloss", q[0], q[1], Vector3.UP * 2.12, bath, 0.4, 0.8); var L: float = q[1].length(); var d: Vector3 = q[1].normalized(); var nn := d.cross(Vector3.UP) * -0.003; for i in int(L / 0.30): _b.box("paint", q[0] + nn + d * (0.30 * (i + 1)) + Vector3.UP * 1.06, Vector3(0.006, 2.12, 0.006), Color(0.62, 0.70, 0.73), "fblr")
		for i in 7: _b.box("paint", q[0] + nn + q[1] / 2 + Vector3.UP * 0.30 * (i + 1), Vector3(maxf(0.006, absf(q[1].x)), 0.006, maxf(0.006, absf(q[1].z))), Color(0.62, 0.70, 0.73), "fblrtd"); _b.box("gloss", q[0] + nn * 1.5 + q[1] / 2 + Vector3.UP * 1.28, Vector3(maxf(0.008, absf(q[1].x)), 0.10, maxf(0.008, absf(q[1].z))), Color(0.12, 0.40, 0.50), "fblrtd")
	_b.box("tile", Vector3(1.775, 0.008, -2.64), Vector3(2.5, 0.012, 5.12), Color(0.62, 0.72, 0.76), "t"); shower = Vector3(1.05, 0.02, -z + 0.75); _b.box("gloss", Vector3(1.15, 0.03, -z + 1.42), Vector3(1.2, 0.06, 0.06), Color.WHITE, "fblrt"); _b.box("frost", Vector3(1.15, 1.06, -z + 1.42), Vector3(1.2, 2.0, 0.012), Color(0.86, 0.94, 0.96, 0.62), "f"); _b.box("rail", Vector3(1.15, 2.08, -z + 1.42), Vector3(1.24, 0.03, 0.03), STEEL, "fblrtd"); _b.box("rail", Vector3(1.75, 1.05, -z + 1.42), Vector3(0.03, 2.08, 0.03), STEEL, "fblrtd"); _solid(Vector3(1.15, 1.0, -z + 1.42), Vector3(1.2, 2, 0.05))
	_b.lathe("rail", Vector3(1.05, 1.2, -z + 0.04), [Vector2(0.012, 0), Vector2(0.012, 0.95)], 8, STEEL); _b.box("rail", Vector3(1.05, 2.15, -z + 0.30), Vector3(0.022, 0.022, 0.54), STEEL, "fblrtd"); _b.lathe("rail", Vector3(1.05, 2.10, -z + 0.60), [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.02), Vector2(0.02, 0.05)], 18, STEEL); _box("gloss", Vector3(1.75, 2.25, -z + 0.20), Vector3(0.34, 0.50, 0.32), Color(0.95, 0.95, 0.96)); _spot(Vector3(2.15, 0, -z + 1.3), "bath", "Take a bath")
	var t := Vector3(2.62, 0, -z + 2.45); _b.lathe("gloss", t, [Vector2(0.13, 0), Vector2(0.12, 0.15), Vector2(0.20, 0.36), Vector2(0.215, 0.40), Vector2(0.15, 0.40), Vector2(0.10, 0.28), Vector2(0, 0.24)], 20, Color(0.97, 0.97, 0.97)); _b.lathe("gloss", t, [Vector2(0.215, 0.40), Vector2(0.22, 0.425), Vector2(0.15, 0.425), Vector2(0.145, 0.405)], 20, Color(0.93, 0.93, 0.93)); _b.box("gloss", t + Vector3(0.28, 0.62, 0), Vector3(0.18, 0.44, 0.42), Color(0.97, 0.97, 0.97), "fblrtd"); _solid(t + Vector3(0, 0.35, 0), Vector3(0.6, 0.7, 0.45)); _shade(t, Vector2(0.4, 0.4))
	var w := Vector3(0.80, 0, -1.45); _b.lathe("gloss", w, [Vector2(0.09, 0), Vector2(0.06, 0.60), Vector2(0.10, 0.70)], 16, Color(0.96, 0.96, 0.96)); _b.lathe("gloss", w + Vector3(0, 0.68, 0), [Vector2(0.10, 0), Vector2(0.24, 0.12), Vector2(0.25, 0.16), Vector2(0.20, 0.16), Vector2(0.10, 0.06), Vector2(0, 0.05)], 22, Color(0.97, 0.97, 0.97)); _b.lathe("rail", w + Vector3(-0.17, 0.83, 0), [Vector2(0.015, 0), Vector2(0.013, 0.15)], 8, STEEL); _b.box("rail", w + Vector3(-0.10, 0.98, 0), Vector3(0.14, 0.02, 0.02), STEEL, "fblrtd"); _b.box("mirror", Vector3(0.545, 1.58, -1.45), Vector3(0.01, 0.72, 0.52), Color(0.80, 0.86, 0.88), "r"); _b.box("rail", Vector3(0.542, 1.58, -1.45), Vector3(0.008, 0.76, 0.56), STEEL, "r"); _solid(w + Vector3(0, 0.4, 0), Vector3(0.45, 0.8, 0.45)); _spot(w + Vector3(0.60, 0, 0), "wash", "Wash your face")
	_b.lathe("gloss", Vector3(1.55, 0.03, -z + 0.35), [Vector2(0.11, 0), Vector2(0.15, 0.26), Vector2(0.155, 0.27), Vector2(0.13, 0.26), Vector2(0.10, 0.05), Vector2(0, 0.05)], 18, Color(0.12, 0.38, 0.72)); _b.box("linen", Vector3(2.99, 1.35, -1.6), Vector3(0.05, 0.62, 0.42), Color(0.86, 0.46, 0.30), "fbld", true); _b.box("rail", Vector3(2.97, 1.67, -1.6), Vector3(0.03, 0.02, 0.60), STEEL, "fbltd")
	_spray = CPUParticles3D.new(); _spray.emitting = false; _spray.amount = 220; _spray.lifetime = 0.45; _spray.position = _at * Vector3(1.05, 2.08, -z + 0.60); _spray.direction = Vector3.DOWN; _spray.spread = 9; _spray.initial_velocity_min = 3.4; _spray.initial_velocity_max = 4.2; _spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _spray.emission_sphere_radius = 0.07; var dm := BoxMesh.new(); dm.size = Vector3(0.006, 0.07, 0.006); var mm := StandardMaterial3D.new(); mm.albedo_color = Color(0.85, 0.94, 1.0, 0.6); mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mm.roughness = 0.1; dm.material = mm; _spray.mesh = dm; add_child(_spray)
	# study with the lamp corner
	_table(Vector3(5.0, 0, -z + 0.42), Vector3(1.5, 0.75, 0.65), WOOD, "wood"); _desk_pc(Vector3(5.0, 0.76, -z + 0.35)); _chair(Vector3(5.0, 0, -z + 1.0), PI, Color(0.12, 0.12, 0.14)); _spot(Vector3(4.2, 0, -z + 1.15), "study", "Sit at the desk"); _books(Vector3(x - 0.2, 0, -2.2), -PI / 2, 1.6, 2.0); _window(Vector3(x, 1.65, -4.2), 0.9, 1.1, -PI / 2)
	var py := Vector3(3.42, 0, -1.6); _box("wood", py + Vector3(0, 0.45, 0), Vector3(0.45, 0.90, 0.80), DARK, true); _b.box("wood", py + Vector3(-0.20, 1.35, 0), Vector3(0.03, 0.90, 0.80), WOOD, "r"); for s in [-1, 1]: _b.box("wood", py + Vector3(0, 1.35, s * 0.385), Vector3(0.42, 0.90, 0.035), WOOD, "fbrl")
	_b.box("wood", py + Vector3(0, 1.82, 0), Vector3(0.50, 0.06, 0.88), DARK, "fblrtd"); _b.lathe("gold", py + Vector3(0.0, 0.90, 0), [Vector2(0.08, 0), Vector2(0.03, 0.03), Vector2(0.02, 0.24), Vector2(0.07, 0.27), Vector2(0.0, 0.26)], 14, Color.WHITE); _b.lathe("room_light", py + Vector3(0.05, 1.17, 0), [Vector2(0.012, 0), Vector2(0.018, 0.02), Vector2(0.0, 0.06)], 8, Color(1, 0.75, 0.35)); for i in 12: _b.lathe("cloth", py + Vector3(0.12, 0.905, -0.28 + i * 0.05), [Vector2(0.022, 0), Vector2(0.026, 0.012), Vector2(0, 0.025)], 7, [Color(0.95, 0.55, 0.05), Color(0.97, 0.94, 0.86)][i % 2])
## Microwave, washing machine, cupboard, broom: everything the kitchen needs for work.
func _machines(x: float, z: float, wx: float) -> void:
	var m := Vector3(x - 0.34, 1.05, 4.55); _b.box("gloss", m, Vector3(0.40, 0.30, 0.52), Color(0.90, 0.90, 0.91), "fblrtd"); _b.box("paint", m + Vector3(-0.203, 0, -0.06), Vector3(0.006, 0.22, 0.34), Color(0.03, 0.03, 0.04), "fbltd"); _b.box("screen", m + Vector3(-0.204, 0.07, 0.19), Vector3(0.006, 0.05, 0.09), Color(0.30, 0.85, 0.55), "l"); _spot(Vector3(x - 1.05, 0, 4.55), "micro", "Use the microwave")
	var w := Vector3(wx + 0.42, 0.43, z - 0.42); _box("gloss", w, Vector3(0.62, 0.86, 0.60), Color(0.93, 0.94, 0.95), true); _b.xf = _at * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2), w + Vector3(0, 0, -0.30)); _b.lathe("rail", Vector3.ZERO, [Vector2(0.20, 0), Vector2(0.20, 0.02), Vector2(0.16, 0.03)], 22, STEEL); _b.lathe("paint", Vector3(0, 0.012, 0), [Vector2(0.16, 0), Vector2(0.08, 0.02), Vector2(0, 0.024)], 22, Color(0.05, 0.07, 0.10)); _b.xf = _at; _b.box("paint", w + Vector3(0, 0.36, -0.303), Vector3(0.58, 0.09, 0.006), Color(0.20, 0.24, 0.30), "b"); _spot(Vector3(wx + 0.62, 0, z - 1.15), "laundry", "Use the washing machine")
	_box("paint", Vector3(-x + 0.32, 0.95, -0.55), Vector3(0.5, 1.9, 0.62), Color(0.26, 0.32, 0.36), true); _b.box("rail", Vector3(-x + 0.58, 1.0, -0.40), Vector3(0.02, 0.16, 0.03), STEEL, "fbrtd"); _spot(Vector3(-x + 1.1, 0, -0.6), "locker", "Open the steel cupboard")
	_spot(Vector3(x - 1.05, 0, 3.05), "cupboard", "Open the cupboard"); _b.lathe("flat", Vector3(1.05, 0.02, z - 0.12), [Vector2(0.10, 0), Vector2(0.05, 0.42), Vector2(0.016, 0.5), Vector2(0.016, 1.15)], 8, Color(0.66, 0.50, 0.25)); _spot(Vector3(0.75, 0, z - 0.75), "mop", "Clean the house"); _spot(Vector3(2.05, 0, -z + 2.45), "toilet", "Use the toilet", Vector3(2.45, 0, -z + 2.45))
func spray(on: bool) -> void: if _spray: _spray.emitting = on
func _books(c: Vector3, yaw: float, w: float, h: float) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("wood", Vector3(0, h / 2, -0.14), Vector3(w, h, 0.02), WOOD * 0.8, "f"); for s in [-1, 1]: _b.box("wood", Vector3(s * w / 2, h / 2, 0), Vector3(0.035, h, 0.30), WOOD, "fblrt")
	var n := int(h / 0.36); for y in n + 1:
		_b.box("wood", Vector3(0, 0.05 + y * (h - 0.06) / n, 0), Vector3(w, 0.03, 0.30), WOOD, "ftd"); var a := -w / 2 + 0.04; while a < w / 2 - 0.08 and y < n: var g := _r.randf_range(0.022, 0.05); var t := _r.randf_range(0.20, 0.28); if _r.randf() < 0.93: _b.box("cloth", Vector3(a + g / 2, 0.065 + y * (h - 0.06) / n + t / 2, 0.02), Vector3(g * 0.94, t, 0.19), Color.from_hsv(_r.randf(), _r.randf_range(0.25, 0.75), _r.randf_range(0.25, 0.75)), "flrt", true); a += g
	_b.xf = _at; var sd := absf(sin(yaw)) > 0.5; _solid(c + Vector3(0, h / 2, 0), Vector3(0.34, h, w) if sd else Vector3(w, h, 0.34)); _shade(c, Vector2(0.3, w) if sd else Vector2(w, 0.3))

# --- goods on show ----------------------------------------------------------------------
func _pair(c: Vector3, yaw: float, col: Color) -> void:       # a pair of shoes
	for s in [-1, 1]:
		_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c + Basis(Vector3.UP, yaw) * Vector3(s * 0.055, 0, 0)); _b.box("gloss", Vector3(0, 0.012, 0), Vector3(0.088, 0.024, 0.27), Color(0.90, 0.89, 0.86) if col.v > 0.4 else Color(0.08, 0.07, 0.06), "fblrt"); _b.xf = _b.xf * Transform3D(Basis().scaled(Vector3(0.42, 1, 1.28)), Vector3(0, 0.022, 0)); _b.lathe("hide", Vector3.ZERO, [Vector2(0.100, 0), Vector2(0.098, 0.030), Vector2(0.070, 0.052), Vector2(0, 0.060)], 12, col); _b.lathe("hide", Vector3(0, 0, -0.055), [Vector2(0.052, 0.03), Vector2(0.055, 0.085), Vector2(0.040, 0.088), Vector2(0.036, 0.05)], 12, col * 0.85)
	_b.xf = _at
func _shelves(o: Vector3, w: float, rows: int, fill: Callable, back := Color(0.86, 0.83, 0.77), h := 2.2) -> void:      # against the wall behind o, facing +z
	_b.box("wood", o + Vector3(0, h / 2, -0.19), Vector3(w, h, 0.02), back, "f"); var st := (h - 0.12) / rows; for s in [-1, 1]: _b.box("wood", o + Vector3(s * w / 2, h / 2, 0), Vector3(0.04, h, 0.40), WOOD, "fblrt")
	for y in rows + 1: _b.box("wood", o + Vector3(0, 0.08 + y * st, 0), Vector3(w, 0.03, 0.40), WOOD, "ftd"); if y < rows: fill.call(o + Vector3(0, 0.095 + y * st, 0.0), w - 0.10, st)
	_b.box("room_light", o + Vector3(0, h + 0.03, 0.12), Vector3(w * 0.96, 0.02, 0.05), Color(1, 0.96, 0.86), "fd"); _solid(o + Vector3(0, h / 2, 0), Vector3(w, h, 0.42)); _shade(o, Vector2(w, 0.42))
func _case(c: Vector3, w: float, fill: Callable) -> void:      # a low glass case, lit from inside
	_box("wood", c + Vector3(0, 0.30, 0), Vector3(w, 0.60, 0.55), WOOD, false); _b.box("linen", c + Vector3(0, 0.63, 0), Vector3(w - 0.04, 0.02, 0.50), Color(0.16, 0.05, 0.09), "t"); fill.call(c + Vector3(0, 0.645, 0), w - 0.10); _b.box("pane", c + Vector3(0, 0.82, 0.275), Vector3(w, 0.40, 0.006), Color(0.8, 0.95, 1.0, 0.10), "f"); _b.box("pane", c + Vector3(0, 1.025, 0), Vector3(w, 0.008, 0.55), Color(0.7, 0.85, 0.9, 0.14), "t")
	for s in [-1, 1]: for zz in [-1, 1]: _b.box("rail", c + Vector3(s * (w / 2 - 0.01), 0.82, zz * 0.265), Vector3(0.022, 0.42, 0.022), Color(0.78, 0.66, 0.42), "fblr")
	for zz in [-1, 1]: _b.box("rail", c + Vector3(0, 1.03, zz * 0.265), Vector3(w, 0.022, 0.022), Color(0.78, 0.66, 0.42), "fblrtd")
	_solid(c + Vector3(0, 0.52, 0), Vector3(w, 1.04, 0.55))
func _hang(c: Vector3, w: float, yaw := 0.0) -> void:         # a rail of shirts on hangers
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); for s in [-1, 1]: _b.lathe("rail", Vector3(s * w / 2, 0, 0), [Vector2(0.18, 0), Vector2(0.16, 0.02), Vector2(0.018, 0.04), Vector2(0.018, 1.55)], 12, STEEL)
	_b.box("rail", Vector3(0, 1.55, 0), Vector3(w, 0.03, 0.03), STEEL, "fblrtd"); var n := int(w / 0.075); for i in n:
		var x := -w / 2 + 0.06 + (w - 0.12) * i / (n - 1); var col := Color.from_hsv(fmod(int(i / 3) * 0.29 + _r.randf() * 0.04, 1), 0.25 + 0.55 * _r.randf(), 0.30 + 0.6 * _r.randf()); var L := 0.72 + 0.03 * (i % 3)
		for q in [[0.0, 0.44, 0.50], [1.0, 0.0, 0.0]]: if q[0] == 0.0: _b.box("linen", Vector3(x, 1.44 - L / 2, 0), Vector3(0.035, L, 0.44), col, "fblr", true); _b.quad("linen", Vector3(x - 0.018, 1.44, 0.22), Vector3(x + 0.018, 1.44, 0.22), Vector3(x + 0.010, 1.52, 0.03), Vector3(x - 0.010, 1.52, 0.03), col); _b.quad("linen", Vector3(x + 0.018, 1.44, -0.22), Vector3(x - 0.018, 1.44, -0.22), Vector3(x - 0.010, 1.52, -0.03), Vector3(x + 0.010, 1.52, -0.03), col)
	_b.xf = _at; var sd := absf(sin(yaw)) > 0.5; _solid(c + Vector3(0, 0.78, 0), Vector3(0.45, 1.56, w) if sd else Vector3(w, 1.56, 0.45)); _shade(c, Vector2(0.45, w) if sd else Vector2(w, 0.45))
func _dummy(c: Vector3, yaw: float, look: String, tint: Dictionary) -> void:
	var p := _who(c + Vector3(0, 0.12, 0), yaw, look, "", 0, tint); p.rig.act = "akimbo" if _r.randf() < 0.4 else ""; for i in 30: p.rig.animate(0.05)
	p.set_process(false); staff.erase(p); _b.lathe("gloss", c, [Vector2(0.36, 0), Vector2(0.36, 0.10), Vector2(0.34, 0.12), Vector2(0, 0.12)], 24, Color(0.92, 0.91, 0.88)); _solid(c + Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.5)); _shade(c, Vector2(0.6, 0.6))
func _ball(m: String, c: Vector3, r: float, col: Color, seg := 12) -> void:
	var P := []; for i in 7: var a := PI * i / 6.0; P.append(Vector2(sin(a) * r, -cos(a) * r))
	_b.lathe(m, c + Vector3(0, r, 0), P, seg, col)
func _flowers(c: Vector3, r: float, col: Color, n := 16) -> void: for i in n: var a := i * 2.399; var q := r * sqrt((i + 0.5) / n); var s := _r.randf_range(0.024, 0.036); _b.lathe("cloth", c + Vector3(cos(a) * q, 0.05 * (1 - q / r) + _r.randf() * 0.02, sin(a) * q), [Vector2(s * 0.4, 0), Vector2(s, s * 0.7), Vector2(s * 0.75, s * 1.2), Vector2(0, s)], 7, col * _r.randf_range(0.8, 1.15))
const BRIGHT := [Color(0.82, 0.16, 0.14), Color(0.12, 0.40, 0.66), Color(0.90, 0.62, 0.12), Color(0.16, 0.52, 0.30), Color(0.52, 0.20, 0.50), Color(0.92, 0.90, 0.84), Color(0.10, 0.10, 0.12), Color(0.85, 0.42, 0.50)]
## Fills one board with things of one kind, step apart.
func _put(o: Vector3, w: float, _h: float, kind_: String, step: float) -> void:
	var n := int(w / step)
	for i in n: _thing(kind_, o + Vector3(-w / 2 + (i + 0.5) * w / n, 0, 0.02), i)
func _thing(k: String, p: Vector3, i: int) -> void:
	var c: Color = BRIGHT[_r.randi() % 8]; var die := _r.randf()
	match k:
		"shoes": _pair(p, 0.35, [Color(0.36, 0.20, 0.10), Color(0.07, 0.07, 0.07), Color(0.90, 0.90, 0.88), Color(0.70, 0.12, 0.10), Color(0.14, 0.30, 0.62), Color(0.60, 0.42, 0.24)][_r.randi() % 6])
		"access":
			if die < 0.5: _b.box("hide", p + Vector3(0, 0.14, 0), Vector3(0.28, 0.26, 0.14), c, "flrt", true); _b.box("hide", p + Vector3(0, 0.17, 0.075), Vector3(0.20, 0.12, 0.02), c * 0.8, "flrtd"); _b.box("rail", p + Vector3(0, 0.31, 0), Vector3(0.12, 0.05, 0.02), Color(0.75, 0.6, 0.3), "flrt")
			else: _b.lathe("linen", p, [Vector2(0.105, 0.0), Vector2(0.10, 0.06), Vector2(0.06, 0.11), Vector2(0, 0.125)], 14, c); _b.box("linen", p + Vector3(0, 0.005, 0.13), Vector3(0.15, 0.010, 0.09), c * 0.85, "flrtd")
		"watch": _b.lathe("linen", p, [Vector2(0.05, 0), Vector2(0.045, 0.07), Vector2(0, 0.085)], 10, CREAM); _b.lathe("gloss", p + Vector3(0, 0.035, 0), [Vector2(0.050, 0), Vector2(0.050, 0.02)], 12, [Color(0.1, 0.1, 0.1), Color(0.5, 0.3, 0.15)][i % 2]); _b.box("rail", p + Vector3(0, 0.05, 0.052), Vector3(0.04, 0.04, 0.012), [Color(0.85, 0.65, 0.25), STEEL][i % 2], "fblrt")
		"bust":
			_b.lathe("linen", p, [Vector2(0.07, 0), Vector2(0.075, 0.08), Vector2(0.03, 0.15), Vector2(0.032, 0.20), Vector2(0, 0.21)], 12, Color(0.30, 0.04, 0.09))
			for q in 3: _b.lathe("gold", p + Vector3(0, 0.075 + q * 0.028, 0), [Vector2(0.079 - q * 0.016, 0), Vector2(0.083 - q * 0.016, 0.006), Vector2(0.079 - q * 0.016, 0.012)], 16, Color.WHITE)
		"neck":
			_b.lathe("linen", p, [Vector2(0.10, 0), Vector2(0.11, 0.12), Vector2(0.04, 0.24), Vector2(0.045, 0.34), Vector2(0, 0.36)], 14, Color(0.10, 0.05, 0.07))
			for q in 4: _b.lathe("gold", p + Vector3(0, 0.10 + q * 0.035, 0.004), [Vector2(0.114 - q * 0.017, 0), Vector2(0.119 - q * 0.017, 0.008), Vector2(0.114 - q * 0.017, 0.016)], 18, Color.WHITE)
		"carton": _b.box("gloss", p + Vector3(0, 0.10, 0.02), Vector3(0.11, 0.19, 0.06), Color(0.95, 0.95, 0.94), "flrt", true); _b.box("gloss", p + Vector3(0, 0.105, 0.052), Vector3(0.06, 0.12, 0.002), c, "f")
		"toy":
			if die < 0.35: _teddy(p, 1.0, [Color(0.55, 0.36, 0.20), Color(0.86, 0.80, 0.70), Color(0.86, 0.52, 0.60)][_r.randi() % 3])
			elif die < 0.7: _b.box("gloss", p + Vector3(0, 0.14, 0), Vector3(0.28, 0.28, 0.24), c, "flrt", true); _b.box("gloss", p + Vector3(0, 0.14, 0.121), Vector3(0.04, 0.28, 0.002), Color(0.95, 0.80, 0.30), "f"); _ball("cloth", p + Vector3(0, 0.27, 0), 0.04, Color(0.95, 0.80, 0.30))
			else: _ball("gloss", p, 0.13, c, 16)
		"sport":
			if die < 0.6: _ball("gloss", p, [0.11, 0.12, 0.036][_r.randi() % 3], [Color(0.92, 0.92, 0.90), Color(0.85, 0.42, 0.12), Color(0.72, 0.06, 0.06)][_r.randi() % 3], 16)
			else: _pair(p, 0.3, c)
		"cake":
			var col: Color = [Color(0.22, 0.10, 0.06), Color(0.95, 0.90, 0.84), Color(0.90, 0.50, 0.55), Color(0.95, 0.70, 0.25)][i % 4]; _b.lathe("gloss", p, [Vector2(0.13, 0), Vector2(0.13, 0.10), Vector2(0.12, 0.115), Vector2(0, 0.115)], 20, col)
			for q in 6: _ball("gloss", p + Vector3(cos(q * TAU / 6) * 0.09, 0.112, sin(q * TAU / 6) * 0.09), 0.014, Color(0.75, 0.05, 0.08), 7)
		"bread":
			if i % 3 < 2: _b.xf = _at * Transform3D(Basis().scaled(Vector3(1.0, 0.9, 0.6)), p); _b.lathe("cloth", Vector3.ZERO, [Vector2(0.11, 0), Vector2(0.125, 0.05), Vector2(0.09, 0.11), Vector2(0, 0.13)], 14, Color(0.78, 0.50, 0.24)); _b.xf = _at
			else: _b.lathe("gloss", p, [Vector2(0.10, 0), Vector2(0.10, 0.20), Vector2(0.08, 0.24), Vector2(0.0, 0.25)], 14, [Color(0.95, 0.62, 0.12), Color(0.82, 0.30, 0.16)][i % 2])
func _packs(o: Vector3, w: float, h: float) -> void:
	var a := -w / 2
	while a < w / 2 - 0.10:
		var g := _r.randf_range(0.08, 0.17); var t := minf(h - 0.06, _r.randf_range(0.14, 0.32)); var c := Color.from_hsv(_r.randf(), _r.randf_range(0.45, 0.85), _r.randf_range(0.45, 0.9))
		for j in _r.randi() % 4 + 1:
			if a + g > w / 2: break
			if g < 0.10: _b.lathe("gloss", o + Vector3(a + g / 2, 0, 0.08), [Vector2(g * 0.45, 0), Vector2(g * 0.45, t * 0.75), Vector2(g * 0.2, t * 0.9), Vector2(g * 0.2, t)], 10, c)
			else: _b.box("gloss", o + Vector3(a + g / 2, t / 2, 0.05), Vector3(g * 0.94, t, 0.22), c, "flrt", true); _b.box("paint", o + Vector3(a + g / 2, t * 0.55, 0.162), Vector3(g * 0.70, t * 0.30, 0.002), CREAM, "f")
			a += g
		a += 0.02
func _folded(o: Vector3, w: float, h: float) -> void:
	var n := int(w / 0.36); for i in n: var c: Color = Color.from_hsv(_r.randf(), _r.randf_range(0.2, 0.7), _r.randf_range(0.3, 0.92)); var k := _r.randi_range(3, int(h / 0.055) - 1); for j in k: _b.box("linen", o + Vector3(-w / 2 + (i + 0.5) * w / n, 0.022 + j * 0.046, 0.04), Vector3(0.29, 0.042, 0.27), c if j % 3 else c.lightened(0.25), "flrt", true)

# --- one shop, w wide and d deep, its back wall at -z -----------------------------------------
func _unit(t: String, w: float, d: float, name_ := "") -> void:
	var b := -d / 2 + 0.24; var cx := w / 2 - 1.55; var cz := 0.35; var types: Array = [t]; var who: String = ["man_formal", "woman_kurta", "woman_sari", "man_shirt", "woman_tee", "man_tee"][_r.randi() % 6]; var left := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2 + 0.24, 0, 0)); var keep := _at; var counter := true
	match t:
		"clothes":
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 5, _folded); _at = keep * left; _b.xf = _at; _hang(Vector3(0.2, 0, 0.35), 2.3); _at = keep; _b.xf = _at; _hang(Vector3(-0.7, 0, -0.35), 1.7); who = "woman_sari"; _dummy(Vector3(-w / 2 + 1.0, 0, d / 2 - 1.1), 0.25, "woman_kurta", {"skin": Color(1.1, 1.0, 0.9), "top": Color(0.62, 0.10, 0.30), "bottom": Color(0.92, 0.80, 0.45)}); _dummy(Vector3(-w / 2 + 2.2, 0, d / 2 - 0.9), 0.1, "man_formal", {"skin": Color(1.1, 1.0, 0.9), "top": Color(0.55, 0.68, 0.85), "bottom": Color(0.15, 0.16, 0.22)}); _b.box("mirror", Vector3(w / 2 - 0.04, 1.15, -d / 2 + 1.5), Vector3(0.02, 1.9, 0.8), Color(0.80, 0.85, 0.87), "l"); _b.box("wood", Vector3(w / 2 - 0.03, 1.15, -d / 2 + 1.5), Vector3(0.03, 2.0, 0.9), DARK, "l")
		"shoes":
			var f1 := _put.bind("shoes", 0.34)
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 6, f1); _at = keep * left; _b.xf = _at; _shelves(Vector3(0.3, 0, 0), 2.6, 6, f1); _at = keep; _b.xf = _at; _box("hide", Vector3(-0.7, 0.22, 0.35), Vector3(1.6, 0.44, 0.50), Color(0.30, 0.36, 0.40), true); for i in 3: _pair(Vector3(-1.2 + i * 0.45, 0.0, 0.80), 0.2, BRIGHT[i])
		"access":
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 4, _put.bind("access", 0.40))
			_case(Vector3(-1.0, 0, -0.35), 2.0, _put.bind(0.3, "watch", 0.28))
		"jewel":
			for k in 2: _case(Vector3(-w / 2 + 1.35 + k * 2.05, 0, -0.2), 1.9, _put.bind(0.3, "bust", 0.30))
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 3, _put.bind("neck", 0.45), Color(0.42, 0.08, 0.14)); who = "woman_sari"
		"mobile":
			for k in 2:
				var c := Vector3(-w / 2 + 1.2 + k * 1.9, 0, 0.1 - k * 0.0); _table(c, Vector3(1.4, 0.92, 0.75), Color(0.86, 0.80, 0.70), "wood"); for i in 6: var p := c + Vector3(-0.50 + (i % 3) * 0.50, 0.935, -0.16 + int(i / 3) * 0.34); _b.xf = _at * Transform3D(Basis(Vector3.RIGHT, 0.75), p + Vector3(0, 0.055, 0)); _b.box("gloss", Vector3.ZERO, Vector3(0.076, 0.158, 0.009), BRIGHT[(i + k) % 8], "fblrtd"); _b.box("room_light", Vector3(0, 0, 0.0055), Vector3(0.068, 0.148, 0.001), Color.from_hsv(fmod(i * 0.17 + k * 0.4, 1), 0.55, 0.75), "f"); _b.xf = _at; _b.lathe("rail", p, [Vector2(0.03, 0), Vector2(0.01, 0.02), Vector2(0.008, 0.05)], 8, STEEL)
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 5, _put.bind("carton", 0.24)); _b.box("room_light", Vector3(-w / 2 + 0.03, 1.75, 0.2), Vector3(0.03, 0.95, 1.7), Color(0.10, 0.28, 0.52), "r"); _text("5G", Vector3(-w / 2 + 0.06, 1.75, 0.2), PI / 2, 1.0, 0.6, Color(1, 1, 1)); who = "man_formal"
		"electric":
			var tv := TvSet.make(Vector2(1.7, 0.96), 400); tv.transform = _at * Transform3D(Basis(), Vector3(-w / 2 + 1.7, 1.75, -d / 2 + 0.10)); add_child(tv); tvs.append(tv); tv.show_channel(1); _b.box("paint", Vector3(-w / 2 + 1.7, 1.75, -d / 2 + 0.05), Vector3(1.76, 1.02, 0.06), Color(0.02, 0.02, 0.02), "fblrtd"); _box("wood", Vector3(-w / 2 + 1.7, 0.30, -d / 2 + 0.35), Vector3(2.4, 0.60, 0.50), WOOD, true); for i in 2: _b.box("paint", Vector3(-w / 2 + 1.1 + i * 1.2, 0.86, -d / 2 + 0.35), Vector3(0.85, 0.50, 0.04), Color(0.03, 0.03, 0.03), "fblrt"); _b.box("room_light", Vector3(-w / 2 + 1.1 + i * 1.2, 0.86, -d / 2 + 0.372), Vector3(0.80, 0.45, 0.002), [Color(0.12, 0.38, 0.55), Color(0.55, 0.22, 0.12)][i], "f")
			for i in 3: _box("gloss", Vector3(w / 2 - 0.55 - i * 0.78, 0.88, -d / 2 + 0.42), Vector3(0.70, 1.76, 0.66), [Color(0.72, 0.73, 0.75), Color(0.50, 0.08, 0.10), Color(0.16, 0.18, 0.22)][i], true); _b.box("rail", Vector3(w / 2 - 0.82 - i * 0.78, 1.2, -d / 2 + 0.77), Vector3(0.025, 0.5, 0.03), STEEL, "flrtd")
			for i in 3: var c := Vector3(-w / 2 + 0.45, 0, -0.6 + i * 0.72); _box("gloss", c + Vector3(0, 0.43, 0), Vector3(0.60, 0.86, 0.60), Color(0.94, 0.94, 0.95), true); _b.xf = _at * Transform3D(Basis(Vector3.BACK, -PI / 2), c + Vector3(0.30, 0.42, 0)); _b.lathe("rail", Vector3.ZERO, [Vector2(0.21, 0), Vector2(0.21, 0.02), Vector2(0.17, 0.03)], 22, STEEL); _b.lathe("carglass", Vector3.ZERO, [Vector2(0.17, 0.02), Vector2(0, 0.045)], 22, Color.WHITE); _b.xf = _at
		"flower":
			for r in 3:
				_box("wood", Vector3(-0.8, 0.14 + r * 0.16, b + 0.95 - r * 0.42), Vector3(w - 2.4, 0.28 + r * 0.32, 0.44), WOOD * (0.8 + 0.1 * r), r == 0); var n := int((w - 2.4) / 0.42)
				for i in n:
					var c := Vector3(-0.8 - (w - 2.4) / 2 + (i + 0.5) * (w - 2.4) / n, 0.28 + r * 0.32, b + 0.95 - r * 0.42); _b.lathe("rail" if (i + r) % 2 else "gloss", c, [Vector2(0.09, 0), Vector2(0.13, 0.22), Vector2(0.135, 0.23)], 14, STEEL if (i + r) % 2 else [Color(0.15, 0.42, 0.36), Color(0.75, 0.35, 0.2)][r % 2]); _b.lathe("wire", c + Vector3(0, 0.20, 0), [Vector2(0.11, 0), Vector2(0.17, 0.12), Vector2(0.12, 0.15)], 10, Color(0.12, 0.34, 0.12)); _flowers(c + Vector3(0, 0.33, 0), 0.17, [Color(0.86, 0.08, 0.12), Color(0.98, 0.96, 0.90), Color(0.98, 0.58, 0.05), Color(0.92, 0.40, 0.58), Color(0.98, 0.85, 0.20), Color(0.62, 0.20, 0.62)][(i + r * 2) % 6], 22)
			_solid(Vector3(-0.8, 0.5, b + 0.45), Vector3(w - 2.4, 1.0, 1.4)); _b.box("wood", Vector3(cx, 2.35, 0.9), Vector3(2.6, 0.05, 0.05), WOOD, "fblrtd"); for i in 9: var gx := cx - 1.2 + i * 0.30; for j in 11: _b.lathe("cloth", Vector3(gx, 2.30 - j * 0.068, 0.9), [Vector2(0.014, 0), Vector2(0.036, 0.025), Vector2(0.012, 0.052)], 7, [Color(0.97, 0.95, 0.88), Color(0.98, 0.55, 0.05), Color(0.98, 0.78, 0.10)][i % 3] * (0.86 if j % 2 else 1.05))
			var tb := Vector3(-w / 2 + 0.9, 0, 0.7); _table(tb, Vector3(1.2, 0.72, 0.7), Color(0.75, 0.68, 0.55), "wood"); for i in 3: _b.lathe("rail", tb + Vector3(-0.38 + i * 0.38, 0.74, 0), [Vector2(0.13, 0), Vector2(0.16, 0.05), Vector2(0.0, 0.03)], 16, STEEL); _flowers(tb + Vector3(-0.38 + i * 0.38, 0.77, 0), 0.14, [Color(0.98, 0.96, 0.9), Color(0.98, 0.6, 0.05), Color(0.90, 0.35, 0.50)][i], 26); who = "woman_sari"
		"gift":
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 4, _put.bind("toy", 0.42))
			_teddy(Vector3(-w / 2 + 0.8, 0, 0.5), 3.0, Color(0.62, 0.42, 0.26)); _solid(Vector3(-w / 2 + 0.8, 0.5, 0.5), Vector3(0.8, 1.0, 0.7)); _table(Vector3(-0.5, 0, 0.1), Vector3(1.3, 0.75, 0.8), Color(0.85, 0.35, 0.30)); for i in 5: _toycar(Vector3(-0.95 + (i % 3) * 0.45, 0.765, -0.10 + int(i / 3) * 0.3), BRIGHT[i])
		"books":
			_books(Vector3(-0.2, 0, b), 0, w - 1.0, 2.3); _books(Vector3(-w / 2 + 0.24, 0, 0.1), PI / 2, 2.6, 2.3); _table(Vector3(-0.7, 0, 0.2), Vector3(1.6, 0.72, 0.8), WOOD, "wood"); for i in 8: for j in 2 + i % 4: _b.box("cloth", Vector3(-1.3 + (i % 4) * 0.40, 0.76 + j * 0.032, 0.02 + int(i / 4) * 0.36), Vector3(0.20, 0.03, 0.27), BRIGHT[(i + j) % 8], "fblrt")
		"sports":
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 4, _put.bind("sport", 0.32))
			for i in 9: _b.xf = _at * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(-w / 2 + 0.5 + i * 0.22, 0.02, 0.4)); _b.box("wood", Vector3(0, 0.29, 0), Vector3(0.108, 0.56, 0.045), Color(0.92, 0.76, 0.52), "fblrtd"); _b.lathe("cloth", Vector3(0, 0.56, 0), [Vector2(0.018, 0), Vector2(0.017, 0.30), Vector2(0, 0.30)], 8, BRIGHT[i % 5]); _b.box("paint", Vector3(0, 0.40, 0.024), Vector3(0.09, 0.14, 0.002), BRIGHT[(i + 2) % 5], "f")
			_b.xf = _at; _box("wood", Vector3(-w / 2 + 1.4, 0.35, 0.25), Vector3(2.2, 0.05, 0.10), DARK, true); _hang(Vector3(-0.2, 0, -0.55), 1.8)
		"bakery":
			_case(Vector3(-w / 2 + 1.9, 0, 0.1), 3.0, _put.bind(0.3, "cake", 0.36))
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 4, _put.bind("bread", 0.30)); types = ["bakery"]
		"salon":
			for i in 2: var c := Vector3(-w / 2 + 1.3 + i * 1.9, 0, -0.55); _b.box("mirror", Vector3(c.x, 1.55, -d / 2 + 0.03), Vector3(1.2, 1.2, 0.02), Color(0.82, 0.87, 0.89), "f"); _b.box("room_light", Vector3(c.x, 2.22, -d / 2 + 0.05), Vector3(1.1, 0.06, 0.05), Color(1, 0.96, 0.88), "fblrd"); _box("gloss", Vector3(c.x, 0.80, -d / 2 + 0.22), Vector3(1.4, 0.05, 0.40), Color(0.12, 0.12, 0.13), true)
			for i in 2: var c := Vector3(-w / 2 + 1.3 + i * 1.9, 0, -0.75); _b.lathe("rail", c, [Vector2(0.30, 0), Vector2(0.28, 0.04), Vector2(0.05, 0.07), Vector2(0.05, 0.40)], 20, STEEL); _b.box("hide", c + Vector3(0, 0.48, 0), Vector3(0.56, 0.15, 0.54), Color(0.55, 0.08, 0.10), "fblrtd", true); _b.box("hide", c + Vector3(0, 0.88, 0.27), Vector3(0.52, 0.68, 0.12), Color(0.55, 0.08, 0.10), "fblrtd", true); for s in [-1, 1]: _b.box("hide", c + Vector3(s * 0.31, 0.68, 0.02), Vector3(0.08, 0.07, 0.46), Color(0.10, 0.10, 0.10), "fblrtd"); _solid(c + Vector3(0, 0.5, 0), Vector3(0.62, 1.0, 0.7)); _shade(c, Vector2(0.6, 0.6)); if i == 1: _who(c + Vector3(0, 0.06, 0.06), PI, "man_shirt", "", 1.0)
			who = "man_tee"
		_:
			_shelves(Vector3(-0.2, 0, b), w - 1.0, 5, _packs); _at = keep * left; _b.xf = _at; _shelves(Vector3(0.3, 0, 0), 2.7, 5, _packs); _at = keep; _b.xf = _at
			if t in ["grocery", "market"]:
				for i in 6: var c := Vector3(-w / 2 + 1.0 + (i % 3) * 0.72, 0.42 - 0.0, 0.1 + int(i / 3) * 0.66); _b.box("wood", c + Vector3(0, -0.06, 0), Vector3(0.66, 0.24, 0.58), WOOD * 1.1, "fblrt", true); var col: Color = [Color(0.80, 0.12, 0.08), Color(0.92, 0.55, 0.08), Color(0.36, 0.55, 0.14), Color(0.46, 0.14, 0.34), Color(0.93, 0.80, 0.24), Color(0.66, 0.46, 0.28)][i]; for k in 22: _ball("gloss", c + Vector3(-0.26 + (k % 6) * 0.105, 0.05 + 0.03 * (k % 2), -0.20 + int(k / 6) * 0.13), 0.048, col * _r.randf_range(0.82, 1.12), 8)
				_solid(Vector3(-w / 2 + 1.7, 0.3, 0.43), Vector3(2.2, 0.6, 1.3)); _b.box("wood", Vector3(-w / 2 + 1.7, 0.12, 0.43), Vector3(2.1, 0.24, 1.2), DARK, "fblr")
			else: _box("gloss", Vector3(w / 2 - 0.55, 0.95, -d / 2 + 0.42), Vector3(0.8, 1.9, 0.7), Color(0.80, 0.10, 0.12), true); _b.box("room_light", Vector3(w / 2 - 0.55, 0.95, -d / 2 + 0.78), Vector3(0.66, 1.4, 0.01), Color(0.65, 0.75, 0.80), "f"); for i in 20: _b.lathe("gloss", Vector3(w / 2 - 0.81 + (i % 5) * 0.13, 0.33 + int(i / 5) * 0.34, -d / 2 + 0.81), [Vector2(0.035, 0), Vector2(0.035, 0.15), Vector2(0.014, 0.20), Vector2(0.014, 0.23)], 8, BRIGHT[i % 5])
			if t == "pharmacy": _b.box("room_light", Vector3(-0.2, 2.62, -d / 2 + 0.05), Vector3(0.14, 0.46, 0.04), Color(0.05, 0.62, 0.25), "f"); _b.box("room_light", Vector3(-0.2, 2.62, -d / 2 + 0.05), Vector3(0.46, 0.14, 0.045), Color(0.05, 0.62, 0.25), "f")
	_box("wood", Vector3(cx, 0.5, cz), Vector3(1.9, 1.0, 0.55), WOOD, true); _b.box("gloss", Vector3(cx, 1.02, cz + 0.03), Vector3(1.98, 0.05, 0.68), Color(0.10, 0.10, 0.11), "fblrtd"); _b.box("paint", Vector3(cx, 0.55, cz + 0.28), Vector3(1.5, 0.5, 0.012), WOOD * 1.25, "f"); _desk_pc(Vector3(cx + 0.55, 1.05, cz - 0.05), PI); staff.reverse(); _who(Vector3(cx - 0.2, 0, cz - 0.85), 0, who); staff.reverse()
	_spot(Vector3(cx - 0.15, 0, cz + 0.85), "shop", "See what they sell" if name_ == "" else "Shop at " + name_, types)
func _teddy(c: Vector3, k: float, col: Color) -> void:
	for q in [[0, 0.0, 0, 0.075], [0, 0.125, 0.01, 0.058], [-0.045, 0.205, 0, 0.022], [0.045, 0.205, 0, 0.022], [-0.06, 0.0, 0.07, 0.034], [0.06, 0.0, 0.07, 0.034], [-0.085, 0.07, 0.03, 0.028], [0.085, 0.07, 0.03, 0.028]]: _ball("cloth", c + Vector3(q[0], q[1], q[2]) * k, q[3] * k, col)
	_ball("cloth", c + Vector3(0, 0.145, 0.045) * k, 0.026 * k, col.lightened(0.35)); for s in [-1, 1]: _ball("gloss", c + Vector3(s * 0.022, 0.185, 0.055) * k, 0.007 * k, Color(0.02, 0.02, 0.02), 7)
func _toycar(c: Vector3, col: Color) -> void: _b.box("gloss", c + Vector3(0, 0.045, 0), Vector3(0.12, 0.05, 0.25), col, "fblrtd"); _b.box("carglass", c + Vector3(0, 0.09, -0.01), Vector3(0.10, 0.045, 0.13), Color.WHITE, "fblr"); _b.box("gloss", c + Vector3(0, 0.115, -0.01), Vector3(0.10, 0.008, 0.13), col, "fblrt"); for i in 4: _ball("paint", c + Vector3([-0.055, 0.055][i % 2], 0, [-0.075, 0.075][int(i / 2)]), 0.024, Color(0.04, 0.04, 0.04), 8)

func _store(S: Vector3) -> void:
	for q in [Vector3(-2.2, S.y, -1.6), Vector3(2.2, S.y, -1.6), Vector3(0, S.y, 2.4)]: _lamp(q, 1.25, 7.5, 0.55)
	_b.box("signpaint", Vector3(0, S.y - 0.42, -S.z / 2 + 0.03), Vector3(5.6, 0.52, 0.03), Hubs.SIGN.get(f.t, Color(0.30, 0.10, 0.20)), "f"); _text(Life.title(f), Vector3(0, S.y - 0.42, -S.z / 2 + 0.06), 0, 5.2, 0.34, Color(1, 0.96, 0.88)); _fan(Vector3(0, S.y, 0.3)); _unit(f.t, S.x, S.z); _spot(Vector3(S.x / 2 - 2.9, 0, -0.3), "work", "Work here"); _window(Vector3(-2.5, 1.7, S.z / 2), 1.8, 1.5, PI); _window(Vector3(2.5, 1.7, S.z / 2), 1.8, 1.5, PI)
	_plant(Vector3(-S.x / 2 + 0.45, 0, S.z / 2 - 0.45), 1.1); if _r.randf() < 0.7: _who(Vector3(-1.4, 0, 1.6), PI, ["woman_kurta", "man_tee", "woman_tee", "man_shirt"][_r.randi() % 4], "look")

# --- the mall: a lit walk with shops on both sides --------------------------------------------------
const MALL := [["clothes", "Kavya Silks", -13.6, 0], ["shoes", "Nadai Shoes", -6.8, 0], ["access", "Minuku", 0.0, 0], ["mobile", "Pesi Mobiles", 6.8, 0], ["jewel", "Thanga Maligai", 13.6, 0], ["flower", "Malli Flowers", -13.6, 1], ["gift", "Pattam Toys", -6.8, 1], ["electric", "Minnal Digital", 6.8, 1], ["food", "Food Court", 13.6, 1]]
func _mall(S: Vector3) -> void:
	var z := S.z / 2; var W := 6.6; var D := 6.0; _panel("tile", Vector3(-S.x / 2, 0.006, 3.2), Vector3(S.x, 0, 0), Vector3(0, 0, -6.4), Color(0.80, 0.74, 0.66), 1.2, 0.85)
	for i in [0, 1, 3, 4]: var lx: float = -13.6 + i * 6.8; _b.box("room_light", Vector3(lx, S.y - 0.02, 0), Vector3(4.4, 0.03, 1.5), Color(0.92, 0.96, 1.0), "d"); _b.box("paint", Vector3(lx, S.y - 0.06, 0), Vector3(4.6, 0.10, 1.7), Color(0.85, 0.84, 0.82), "fblr"); _light(Vector3(lx, S.y - 1.2, 0), 1.5, 9.0)
	_light(Vector3(0, 3.6, 0), 1.3, 9.0)
	for i: int in [0, 2, 3]: var c := Vector3(-10.2 + i * 6.8, 0, 0); _box("wood", c + Vector3(0, 0.21, 0), Vector3(1.9, 0.42, 0.55), WOOD, true); for s in [-1, 1]: _plant(c + Vector3(s * 1.25, 0, 0), 1.5)
	_who(Vector3(-10.5, 0, 0.62), 0.1, "woman_kurta", "scroll", 1.0); _who(Vector3(3.0, 0, 0.62), 0.0, "man_tee", "scroll", 1.0); _who(Vector3(-3.6, 0, -2.4), PI / 2, "woman_tee", "talk"); _who(Vector3(-2.7, 0, -2.4), -PI / 2, "woman_kurta", "laugh"); _who(Vector3(9.0, 0, 1.7), -0.9, "man_formal", "call"); _commit()
	for q in MALL:
		var far: bool = q[3] == 1; _at = Transform3D(Basis(Vector3.UP, PI if far else 0.0), Vector3(q[2], 0, (z - D / 2) if far else (-z + D / 2))); _b.xf = _at; var H := 3.3
		for s in [-1, 1]: _panel("wallpaint", Vector3(s * W / 2, 0, D / 2 if s > 0 else -D / 2), Vector3(0, 0, -D if s > 0 else D), Vector3.UP * H, CREAM, 0.6, 0.72); _b.box("gloss", Vector3(s * (W / 2 + 0.05), S.y / 2, D / 2 + 0.02), Vector3(0.26, S.y, 0.16), Color(0.82, 0.80, 0.76), "fblr"); _solid(Vector3(s * (W / 2 + 0.05), H / 2, 0), Vector3(0.1, H, D))
		_panel("wallpaint", Vector3(-W / 2, H, -D / 2), Vector3(W, 0, 0), Vector3(0, 0, D), Color(0.94, 0.94, 0.92), 0.6, 0.8); var sg: Color = Hubs.SIGN.get(q[0], Color(0.35, 0.1, 0.2)); _b.box("paint", Vector3(0, H + 0.40, D / 2 + 0.05), Vector3(W + 0.1, 0.92, 0.10), Color(0.10, 0.09, 0.11), "fblrtd"); _b.box("room_light", Vector3(0, H - 0.03, D / 2 + 0.11), Vector3(W, 0.03, 0.02), sg.lightened(0.45), "f"); _text(q[1], Vector3(0, H + 0.44, D / 2 + 0.115), 0, W - 1.2, 0.46, sg.lightened(0.65)); _panel("wallpaint", Vector3(-W / 2, H + 0.86, D / 2 + 0.04), Vector3(W, 0, 0), Vector3.UP * (S.y - H - 0.86), CREAM, 0.4, 0.85)
		_lamp(Vector3(-1.5, H, -0.6), 1.1, 5.5, 0.5); _lamp(Vector3(1.6, H, 0.6), 1.1, 5.5, 0.5)
		if q[0] != "food": _unit(q[0], W, D, q[1])
		else: _court(W, D)
		_commit(); _at = Transform3D(); _b.xf = _at
	_b.box("gloss", Vector3(-1.3, 0.55, z - 3.6), Vector3(0.10, 1.1, 1.2), Color(0.85, 0.85, 0.86), "fblrt", true); _solid(Vector3(-1.3, 0.55, z - 3.6), Vector3(0.1, 1.1, 1.2)); _b.box("signpaint", Vector3(-3.42, 1.7, z - 1.6), Vector3(0.05, 1.9, 1.3), Color(0.10, 0.12, 0.18), "r"); var L := ""; for q in MALL: L += q[1] + "\n"
	_text(L.strip_edges(), Vector3(-3.38, 1.7, z - 1.6), PI / 2, 1.1, 1.6, Color(1, 0.93, 0.80)); _text(Life.title(f), Vector3(0, 4.3, z - 0.03), PI, 5.4, 0.6, Color(0.45, 0.10, 0.18)); for s in [-1, 1]: _solid(Vector3(s * 3.45, 1.6, z - 3.0), Vector3(0.1, 3.3, 6.0)); _who(Vector3(2.4, 0, z - 1.4), -PI / 2 - 0.5, "man_shirt", "", 0, {"top": Color(0.20, 0.24, 0.40), "bottom": Color(0.10, 0.10, 0.14)}); staff.reverse()
func _court(w: float, d: float) -> void:
	_counter(Vector3(0, 0, -d / 2 + 1.6), w - 1.4, Color(0.55, 0.18, 0.10), "Order food"); _b.box("room_light", Vector3(0, 2.4, -d / 2 + 0.04), Vector3(w - 1.0, 1.0, 0.03), Color(0.36, 0.10, 0.06), "f"); _text("MEALS 80    DOSA 50    IDLI 30\nBIRYANI 140    COFFEE 15", Vector3(0, 2.4, -d / 2 + 0.07), 0, w - 1.6, 0.7, Color(1, 0.88, 0.60)); for i in 4: _pot(Vector3(-1.8 + i * 1.2, 0.90, -d / 2 + 0.42), 0.24, 0.32)
	_box("rail", Vector3(0, 0.45, -d / 2 + 0.42), Vector3(w - 1.0, 0.9, 0.6), Color(0.62, 0.63, 0.65), true); _who(Vector3(-1.0, 0, -d / 2 + 0.98), 0, "man_veshti"); _who(Vector3(1.2, 0, -d / 2 + 0.98), 0, "man_tee")
	for i in 2: var c := Vector3(-1.6 + i * 3.1, 0, 0.9); _b.lathe("gloss", c, [Vector2(0.26, 0), Vector2(0.05, 0.05), Vector2(0.04, 0.70), Vector2(0.45, 0.72), Vector2(0.46, 0.75), Vector2(0, 0.755)], 24, Color(0.90, 0.88, 0.84)); _solid(c + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8)); _shade(c, Vector2(0.7, 0.7)); for s in [-1, 1]: _chair(c + Vector3(s * 0.75, 0, 0), -s * PI / 2, [Color(0.85, 0.45, 0.10), Color(0.10, 0.42, 0.45)][i]); if s > 0 or i: _who(c + Vector3(s * 0.70, 0, 0), -s * PI / 2, ["woman_kurta", "man_tee", "woman_tee"][(i + s + 3) % 3], "eat", 1.0)

# --- the cinema ---------------------------------------------------------------------------------
func _cinema(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var W := 11.5; var h := 5.0; _b.box("paint", Vector3(0, 3.35, -z + 0.10), Vector3(W + 0.5, h + 0.5, 0.12), Color(0.01, 0.01, 0.012), "fblrtd"); var tv := TvSet.make(Vector2(W, h), 800); tv.position = Vector3(0, 3.35, -z + 0.20); add_child(tv); tvs.append(tv); tv.show_channel(3); tv._glow.omni_range = 16; tv._glow.light_energy = 1.6; tv._glow.position = Vector3(0, 0, 3.5); tv._snd.unit_size = 14
	for s in [-1, 1]:
		_b.box("linen", Vector3(s * (W / 2 + 0.75), 3.3, -z + 0.35), Vector3(1.1, 6.2, 0.30), Color(0.50, 0.04, 0.07), "fblr", true); for i in 5: _b.box("room_light", Vector3(s * (x - 0.03), 2.6, -z + 3.5 + i * 3.1), Vector3(0.04, 0.45, 0.14), Color(1, 0.62, 0.28), "fblrtd"); _b.box("linen", Vector3(s * (x - 0.05), 2.2, -z + 2.0 + i * 3.1), Vector3(0.08, 3.2, 1.6), Color(0.30, 0.07, 0.10), "fblrtd", true)
		_light(Vector3(s * (x - 1.2), 2.4, 1.5), 0.45, 7.0)
	for r in 5:
		var rz := -z + 6.2 + r * 1.65; for i in 14:
			if i in [6, 7]: continue
			var sx := -5.2 + i * 0.8; var c := Vector3(sx, 0, rz); var col := Color(0.55, 0.06, 0.08); _b.box("linen", c + Vector3(0, 0.40, 0), Vector3(0.56, 0.14, 0.52), col, "fblrtd", true); _b.box("linen", c + Vector3(0, 0.78, 0.28), Vector3(0.58, 0.72, 0.12), col, "fblrtd", true); for s in [-1, 1]: _b.box("wood", c + Vector3(s * 0.36, 0.35, 0.05), Vector3(0.07, 0.70, 0.52), DARK, "fblrt")
			if _r.randf() < 0.28 and not (r == 2 and i in [4, 5, 8, 9]): _who(c + Vector3(0, 0, -0.02), PI, ["man_shirt", "woman_kurta", "man_tee", "woman_sari", "woman_tee"][_r.randi() % 5], "", 1.0)
		for s in [-1, 1]: _solid(Vector3(s * 3.2, 0.4, rz + 0.05), Vector3(4.75, 0.8, 0.62))
	sofa = Vector3(1.2, 0, -z + 6.2 + 2 * 1.65 - 0.02); _spot(Vector3(0.35, 0, sofa.z), "seat", "Watch the film · ₹120")
	_counter(Vector3(x - 2.4, 0, z - 1.7), 3.0, Color(0.40, 0.10, 0.10), "Snacks"); spots[-1][1] = "shop"; spots[-1][3] = ["snacks"]; spots[-1][0] = Vector3(x - 2.4, 0, z - 0.85); _who(Vector3(x - 2.4, 0, z - 2.5), 0, "man_tee"); staff.reverse(); _spot(Vector3(x - 4.6, 0, z - 1.6), "work", "Work here"); for i in 5: _b.lathe("gloss", Vector3(x - 3.5 + i * 0.26, 1.05, z - 1.75), [Vector2(0.06, 0), Vector2(0.08, 0.20), Vector2(0.09, 0.23), Vector2(0, 0.24)], 12, [Color(0.85, 0.12, 0.10), CREAM][i % 2])
