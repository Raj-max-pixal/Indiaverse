class_name RoomsNew extends RoomsMore
## Rooms of version 0.11: a small flat, a villa of two storeys, a flat on the roof, hotel lobby and hotel room, and a mall of two floors with an escalator.
## The furniture comes from a few parts that every home uses, so that every bed, stove and basin works the same way.
const UP := 5.5                       # height of the upper floor in the mall
var lifts: Array[Node3D] = []         # moving lift doors: each has two panels as children
var _steps: Array = []                # escalators: [multimesh, from, to]
var _run := 0.0
var _floors: Array = [[], []]         # what is only looked at from its own floor

func _look(part: String, c: Color) -> Color: return Dwell.colour(f, part, c)
func _bed_big(c: Vector3, col: Color, w := 1.75, sleep := true) -> void:      # head at the wall behind, feet towards +z
	_box("wood", c + Vector3(0, 0.17, 1.06), Vector3(w, 0.34, 2.05), DARK, true)
	_b.box("wood", c + Vector3(0, 0.60, 0.05), Vector3(w + 0.12, 1.20, 0.08), DARK, "fblrt")
	_b.box("linen", c + Vector3(0, 0.44, 1.08), Vector3(w - 0.06, 0.22, 1.98), Color(0.96, 0.95, 0.92), "fblrt", true)
	_b.box("linen", c + Vector3(0, 0.50, 1.42), Vector3(w + 0.02, 0.16, 1.34), col, "fblrt", true)
	for s in [-1, 1]: _b.box("linen", c + Vector3(s * w * 0.24, 0.61, 0.36), Vector3(w * 0.36, 0.13, 0.36), Color(0.97, 0.96, 0.94), "fblrt", true)
	_box("wood", c + Vector3(-w / 2 - 0.30, 0.25, 0.26), Vector3(0.42, 0.50, 0.40), WOOD, true)
	_b.lathe("room_light", c + Vector3(-w / 2 - 0.30, 0.62, 0.26), [Vector2(0.12, 0), Vector2(0.08, 0.18)], 14, Color(1, 0.88, 0.66))
	if sleep: bed = _at * (c + Vector3(0.42, 0.63, 1.14)); _spot(c + Vector3(w / 2 + 0.45, 0, 1.35), "sleep", "Sleep till morning")
func _wardrobe_(c: Vector3, w: float) -> void:       # back to the wall behind
	_box("wood", c + Vector3(0, 1.05, 0.30), Vector3(w, 2.1, 0.58), WOOD, true)
	var n := maxi(2, int(w / 0.6))
	for i in n:
		var x := -w / 2 + (i + 0.5) * w / n
		_b.box("wood", c + Vector3(x, 1.05, 0.60), Vector3(w / n - 0.03, 1.98, 0.03), WOOD * 1.2, "flrtd"); _b.box("rail", c + Vector3(x + w / n * 0.35, 1.05, 0.625), Vector3(0.02, 0.18, 0.02), Color(0.8, 0.65, 0.35), "flr")
	_spot(c + Vector3(0, 0, 1.15), "wardrobe", "Change clothes")
## The kitchen line stands at the wall to the east.
func _kitchen(e: float, z0: float, L: float, machine := true) -> void:
	var x := e - 0.32; var zc := z0 + L / 2; var tile := _look("tiles", Color(0.82, 0.88, 0.86))
	_box("wood", Vector3(x, 0.42, zc), Vector3(0.6, 0.84, L), Color(0.66, 0.50, 0.34), true); _b.box("gloss", Vector3(x - 0.01, 0.87, zc), Vector3(0.66, 0.05, L), Color(0.08, 0.08, 0.09), "fblrtd")
	var n := int(L / 0.62)
	for i in n: _b.box("wood", Vector3(e - 0.63, 0.46, z0 + (i + 0.5) * L / n), Vector3(0.025, 0.70, L / n - 0.05), Color(0.72, 0.56, 0.38), "lfbt")
	_panel("gloss", Vector3(e - 0.012, 0.9, z0), Vector3(0, 0, L), Vector3.UP * 0.62, tile, 0.3, 0.8)
	_box("rail", Vector3(x, 0.95, z0 + 1.0), Vector3(0.42, 0.10, 0.70), Color(0.55, 0.55, 0.57)); _pot(Vector3(x, 1.02, z0 + 1.17), 0.15, 0.15); _pot(Vector3(x, 1.02, z0 + 0.83), 0.12, 0.16, Color(0.80, 0.56, 0.30))
	_b.box("rail", Vector3(x, 0.90, z0 + 2.0), Vector3(0.44, 0.012, 0.56), STEEL, "t"); _b.box("paint", Vector3(x, 0.907, z0 + 2.0), Vector3(0.36, 0.002, 0.46), Color(0.30, 0.31, 0.33), "t"); _b.lathe("rail", Vector3(e - 0.10, 0.90, z0 + 2.0), [Vector2(0.015, 0), Vector2(0.015, 0.28)], 8, STEEL)
	_b.box("wood", Vector3(e - 0.18, 1.90, zc), Vector3(0.34, 0.55, L - 0.2), WOOD, "fblrtd"); for i in n: _b.box("wood", Vector3(e - 0.36, 1.90, z0 + (i + 0.5) * L / n), Vector3(0.02, 0.50, (L - 0.3) / n - 0.04), WOOD * 1.25, "lfbt")
	_box("gloss", Vector3(e - 0.36, 0.88, z0 - 0.40), Vector3(0.68, 1.76, 0.66), Color(0.70, 0.72, 0.75), true); _b.box("rail", Vector3(e - 0.71, 1.1, z0 - 0.15), Vector3(0.03, 0.5, 0.025), Color(0.3, 0.3, 0.32), "lfbtd")
	_spot(Vector3(e - 1.05, 0, z0 - 0.35), "fridge", "Open the fridge"); _spot(Vector3(e - 1.05, 0, z0 + 1.0), "stove", "Use the stove"); _spot(Vector3(e - 1.05, 0, z0 + 2.0), "cupboard", "Open the cupboard")
	if L > 2.7:
		_b.box("gloss", Vector3(x, 1.04, z0 + 2.75), Vector3(0.38, 0.28, 0.48), Color(0.90, 0.90, 0.91), "fblrtd"); _b.box("paint", Vector3(x - 0.195, 1.04, z0 + 2.70), Vector3(0.006, 0.20, 0.30), Color(0.03, 0.03, 0.04), "l"); _spot(Vector3(e - 1.05, 0, z0 + 2.85), "micro", "Use the microwave")
	if machine and L > 3.4: _washer(Vector3(x, 0, z0 + L + 0.36))
func _washer(c: Vector3) -> void:
	_box("gloss", c + Vector3(0, 0.43, 0), Vector3(0.60, 0.86, 0.60), Color(0.93, 0.94, 0.95), true); _b.xf = _at * Transform3D(Basis(Vector3.BACK, PI / 2), c + Vector3(-0.30, 0.42, 0)); _b.lathe("rail", Vector3.ZERO, [Vector2(0.20, 0), Vector2(0.20, 0.02), Vector2(0.16, 0.03)], 22, STEEL); _b.lathe("paint", Vector3(0, 0.028, 0), [Vector2(0.16, 0), Vector2(0, 0.004)], 22, Color(0.05, 0.06, 0.08)); _b.xf = _at
	_spot(c + Vector3(-0.75, 0, 0), "laundry", "Use the washing machine")
## A bathroom from its back left corner: basin at the left wall, shower behind, toilet at the right.
func _bathroom(o: Vector3, w: float, d: float) -> void:
	var t := _look("tiles", Color(0.70, 0.80, 0.84)); _b.box("tile", o + Vector3(w / 2, 0.008, d / 2), Vector3(w, 0.012, d), t * 0.92, "t")
	_panel("gloss", o + Vector3(0, 0, 0.012), Vector3(w, 0, 0), Vector3.UP * 2.1, t, 0.4, 0.8)
	for i in int(w / 0.30): _b.box("paint", o + Vector3(0.30 * (i + 1), 1.05, 0.016), Vector3(0.006, 2.1, 0.004), t * 0.72, "f")
	for i in 7: _b.box("paint", o + Vector3(w / 2, 0.30 * (i + 1), 0.016), Vector3(w, 0.006, 0.004), t * 0.72, "f")
	var sh := o + Vector3(0.62, 0.02, 0.72); shower = _at * sh; _b.lathe("rail", o + Vector3(0.62, 1.2, 0.05), [Vector2(0.012, 0), Vector2(0.012, 0.95)], 8, STEEL); _b.box("rail", o + Vector3(0.62, 2.12, 0.30), Vector3(0.022, 0.022, 0.5), STEEL, "fblrtd"); _b.lathe("rail", o + Vector3(0.62, 2.06, 0.56), [Vector2(0, 0), Vector2(0.10, 0), Vector2(0.10, 0.02), Vector2(0.02, 0.05)], 16, STEEL)
	_b.box("frost", o + Vector3(1.24, 1.0, 0.66), Vector3(0.012, 1.95, 1.2), Color(0.86, 0.92, 0.94), "lr"); _solid(o + Vector3(1.24, 1.0, 0.66), Vector3(0.05, 2.0, 1.2))
	_spray = CPUParticles3D.new(); _spray.emitting = false; _spray.amount = 200; _spray.lifetime = 0.45; _spray.position = _at * (o + Vector3(0.62, 2.05, 0.56)); _spray.direction = Vector3.DOWN; _spray.spread = 9; _spray.initial_velocity_min = 3.4; _spray.initial_velocity_max = 4.2; _spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _spray.emission_sphere_radius = 0.08
	var q := QuadMesh.new(); q.size = Vector2(0.006, 0.07); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.85, 0.93, 1.0, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; _spray.mesh = q; add_child(_spray)
	_spot(o + Vector3(0.62, 0, 1.65), "bath", "Take a bath")
	var t_ := o + Vector3(w - 0.55, 0, 0.55); _b.lathe("gloss", t_, [Vector2(0.13, 0), Vector2(0.12, 0.15), Vector2(0.20, 0.36), Vector2(0.215, 0.40), Vector2(0.15, 0.40), Vector2(0.10, 0.28), Vector2(0, 0.24)], 20, Color(0.97, 0.97, 0.97)); _b.box("gloss", t_ + Vector3(0, 0.58, -0.34), Vector3(0.42, 0.40, 0.17), Color(0.97, 0.97, 0.97), "fblrt", true); _solid(t_ + Vector3(0, 0.3, -0.1), Vector3(0.42, 0.6, 0.6))
	_spot(t_ + Vector3(0, 0, 0.65), "toilet", "Use the toilet", _at * (t_ + Vector3(0, 0, 0.05)), )
	spots[-1].append(0.0)
	var b := o + Vector3(0.32, 0, d - 0.75); _b.lathe("gloss", b, [Vector2(0.09, 0), Vector2(0.06, 0.60), Vector2(0.10, 0.70)], 16, Color(0.96, 0.96, 0.96)); _b.lathe("gloss", b + Vector3(0, 0.68, 0), [Vector2(0.10, 0), Vector2(0.24, 0.12), Vector2(0.25, 0.16), Vector2(0.20, 0.16), Vector2(0.10, 0.06), Vector2(0, 0.05)], 22, Color(0.97, 0.97, 0.97)); _solid(b + Vector3(0, 0.45, 0), Vector3(0.4, 0.9, 0.4))
	_b.box("mirror", o + Vector3(0.085, 1.55, d - 0.75), Vector3(0.02, 0.75, 0.55), Color(0.82, 0.87, 0.89), "r"); _spot(b + Vector3(0.60, 0, 0), "wash", "Wash your face")
## Sofa, rug and television. The set hangs at the wall to the west.
func _lounge(w: float, c: float, big: bool, dist := 3.3) -> void:
	var own := GameState.bag.has("tv") or big; var ts := Vector2(1.9, 1.07) if big else (Vector2(1.46, 0.82) if own else Vector2(0.98, 0.55)); var tv := TvSet.make(ts, 480); tv.transform = _at * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w + 0.115, 1.25, c)); add_child(tv); tvs.append(tv)
	_b.box("paint", Vector3(w + 0.06, 1.25, c), Vector3(0.06, ts.y + 0.05, ts.x + 0.05), Color(0.02, 0.02, 0.02), "rtdfb"); _box("wood", Vector3(w + 0.24, 0.24, c), Vector3(0.42, 0.40, maxf(1.6, ts.x)), WOOD, true)
	var col := _look("sofa", Color(0.30, 0.36, 0.42)); _sofa(Vector3(w + dist, 0, c), -PI / 2, 2.15, col); sofa = _at * Vector3(w + dist - 0.16, 0, c); _spot(Vector3(w + dist - 0.95, 0, c), "tv", "Sit down and watch TV")
	_b.box("linen", Vector3(w + dist * 0.55, 0.012, c), Vector3(1.9, 0.014, 2.4), col * 0.7, "tfblr"); _b.box("linen", Vector3(w + dist * 0.55, 0.021, c), Vector3(1.7, 0.003, 2.2), Color(0.86, 0.80, 0.68), "t")
func _desk(c: Vector3) -> void: _table(c + Vector3(0, 0, 0.42), Vector3(1.4, 0.75, 0.62), WOOD, "wood"); _desk_pc(c + Vector3(0, 0.76, 0.35)); _chair(c + Vector3(0, 0, 1.0), PI, Color(0.12, 0.12, 0.14)); _spot(c + Vector3(0.8, 0, 1.2), "study", "Sit at the desk")
func _cup(c: Vector3) -> void: _b.lathe("gold", c, [Vector2(0.05, 0), Vector2(0.05, 0.02), Vector2(0.012, 0.04), Vector2(0.015, 0.09), Vector2(0.055, 0.13), Vector2(0.06, 0.20), Vector2(0.05, 0.20), Vector2(0, 0.12)], 14, Color.WHITE)
## Cups, medals and certificates that were really won stand on this shelf.
func _trophies(c: Vector3, yaw: float) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); for y in [0.0, 0.42]: _b.box("wood", Vector3(0, y, 0.14), Vector3(1.5, 0.03, 0.28), WOOD, "fblrtd")
	var T: Array = Dwell.trophies(); var keep := _at; _at = _b.xf
	for i in mini(10, T.size()): _cup(Vector3(-0.6 + (i % 5) * 0.30, 0.015 + 0.42 * int(i / 5), 0.14))
	_at = keep; _b.xf = _at; var d := Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.85); _spot(Vector3(c.x, 0, c.z) + d, "trophies", "Look at your trophies")
func _shell(H: float, col: Color) -> void:       # the paint of the walls: a thin skin over the plain ones
	var S: Vector3 = SIZE[kind]; var x := S.x / 2 - 0.004; var z := S.z / 2 - 0.004
	for q in [[Vector3(-x, 0.11, -z), Vector3(S.x, 0, 0)], [Vector3(x, 0.11, -z), Vector3(0, 0, S.z)], [Vector3(-x, 0.11, z), Vector3(0, 0, -S.z)]]: _panel("wallpaint", q[0], q[1], Vector3.UP * (H - 0.11), col, 0.7, 0.76)
func _ground(S: Vector3, y: float) -> void:
	var c := _look("floor", Color.BLACK); if c != Color.BLACK: _panel("tile", Vector3(-S.x / 2, y + 0.004, S.z / 2), Vector3(S.x, 0, 0), Vector3(0, 0, -S.z), c, 0.7, 0.82)

# --- one bedroom, hall, kitchen, bathroom ------------------------------------------------------------------
func _flat(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var w := _look("wall", Color(0.93, 0.91, 0.85)); _shell(H, w); _ground(S, 0)
	_wall(Vector3(-x, 0, 0), Vector3(x, 0, 0), [x - 0.6, x + 2.2], H, w, w); _wall(Vector3(0.6, 0, -z), Vector3(0.6, 0, 0), [], H, w, w)
	for q in [[Vector3(-1.2, H, 2.0), 1.4, 7.0], [Vector3(-2.2, H, -2.0), 1.1, 5.5], [Vector3(2.4, H, -2.0), 1.0, 4.5], [Vector3(3.0, H, 2.0), 1.1, 5.0]]: _lamp(q[0], q[1], q[2])
	_fan(Vector3(-1.2, H, 1.7)); _bed_big(Vector3(-2.6, 0, -z), Color(0.62, 0.30, 0.22), 1.5); _wardrobe_(Vector3(-0.2, 0, -z), 1.2); _bathroom(Vector3(0.68, 0, -z), x - 0.68, 3.4)
	_lounge(-x, 2.1, false, 2.9); _kitchen(x, 0.75, 2.6, false); _desk(Vector3(-3.3, 0, 0.05)); _washer(Vector3(x - 0.34, 0, z - 0.34)); _box("paint", Vector3(-x + 0.30, 0.95, -0.55), Vector3(0.5, 1.9, 0.6), Color(0.26, 0.32, 0.36), true); _spot(Vector3(-x + 1.05, 0, -0.65), "locker", "Open the steel cupboard")
	_window(Vector3(-x, 1.6, -2.2), 1.3, 1.1, PI / 2); _window(Vector3(-2.6, 1.6, z), 1.5, 1.1, PI); _spot(Vector3(0.95, 0, z - 0.85), "house", "Change the house"); _trophies(Vector3(0.72, 1.25, 0.08), 0.0); _spot(Vector3(1.5, 0, 1.6), "mop", "Clean the house"); _plant(Vector3(-0.9, 0, z - 0.35), 0.9)

# --- two storeys: hall with a stair, kitchen; above three rooms and a bathroom ---------------------------------
func _slab(y: float, x0: float, x1: float, z0: float, z1: float, col: Color) -> void:
	_panel("tile", Vector3(x0, y, z1), Vector3(x1 - x0, 0, 0), Vector3(0, 0, z0 - z1), col, 0.6, 0.85); _panel("plaster", Vector3(x0, y - 0.18, z0), Vector3(x1 - x0, 0, 0), Vector3(0, 0, z1 - z0), Color(0.93, 0.93, 0.91), 0.6, 0.8); _solid(Vector3((x0 + x1) / 2, y - 0.09, (z0 + z1) / 2), Vector3(x1 - x0, 0.18, z1 - z0))
func _glassrail(a: Vector3, b: Vector3) -> void:
	var d := b - a; var s := Vector3(absf(d.x) + 0.03, 0.95, absf(d.z) + 0.03); _b.box("frost", (a + b) / 2 + Vector3.UP * 0.5, s, Color(0.80, 0.90, 0.92), "fblr"); _b.box("rail", (a + b) / 2 + Vector3.UP * 1.0, Vector3(s.x + 0.03, 0.05, s.z + 0.03), STEEL, "fblrtd"); _solid((a + b) / 2 + Vector3.UP * 0.6, Vector3(maxf(0.08, s.x), 1.2, maxf(0.08, s.z)))
func _ramp(a: Vector3, b: Vector3, w: float) -> void:          # a sloping solid with its upper face from a to b (x or z direction)
	var d := b - a; var L := d.length(); var side := Vector3(d.z, 0, -d.x).normalized(); var up := side.cross(-d.normalized()); if up.y < 0: up = -up
	var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(w, 0.2, L + 0.1); q.shape = x; var fz := d.normalized(); q.transform = _at * Transform3D(Basis(up.cross(fz), up, fz), (a + b) / 2 - up * 0.1); _body.add_child(q)
func _stair(a: Vector3, b: Vector3, w: float, n: int) -> void:
	_ramp(a, b, w); var d := b - a; var h := Vector3(d.x, 0, d.z) / n; for i in n: var c := a + h * (i + 0.5) + Vector3.UP * d.y * (i + 1) / n; _b.box("wood", c - Vector3.UP * 0.03, Vector3(absf(h.x) + (0.03 if h.x != 0 else w), 0.06, absf(h.z) + (0.03 if h.z != 0 else w)), WOOD, "fblrtd"); _b.box("paint", c - Vector3.UP * (0.06 + d.y / n / 2), Vector3(absf(h.x) if h.x != 0 else w, d.y / n, absf(h.z) if h.z != 0 else w) * Vector3(0.96, 1, 0.96), Color(0.93, 0.92, 0.88), "fblrd")
func _villa(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var h := 3.0; var w := _look("wall", Color(0.95, 0.94, 0.90)); _shell(S.y, w); _ground(S, 0)
	# ground floor: hall on the left up to the roof, stair at the back wall, kitchen and dining on the right
	_wall(Vector3(1.6, 0, -z), Vector3(1.6, 0, z), [2.6, 8.4], h - 0.18, w, w, 1.3); _slab(h, 1.6, x, -z, z, Color(0.80, 0.72, 0.62)); _slab(h, -x, 1.6, -z + 1.3, -1.2, Color(0.80, 0.72, 0.62))
	_stair(Vector3(-x + 1.9, 0, -z + 0.62), Vector3(-x + 6.9, h, -z + 0.62), 1.1, 15); _slab(h, -x + 6.9, 1.6, -z, -z + 1.3, Color(0.80, 0.72, 0.62))
	_glassrail(Vector3(-x, h, -1.2), Vector3(1.6, h, -1.2)); _glassrail(Vector3(-x, h, -z + 1.3), Vector3(-x + 6.8, h, -z + 1.3))
	for q in [[Vector3(-3.2, S.y, 2.2), 1.8, 11.0], [Vector3(-3.0, h - 0.18, -3.0), 1.0, 6.0], [Vector3(4.8, h - 0.18, 3.0), 1.3, 7.0], [Vector3(4.8, h - 0.18, -3.0), 1.2, 7.0]]: _lamp(q[0], q[1], q[2])
	_lounge(-x, 2.4, true, 3.6); _sofa(Vector3(-x + 2.2, 0, z - 0.52), PI, 1.8, _look("sofa", Color(0.30, 0.36, 0.42))); _kitchen(x, -4.2, 3.6)
	_table(Vector3(4.4, 0, 3.2), Vector3(2.2, 0.76, 1.1), WOOD, "wood"); for i in 3: _chair(Vector3(3.7 + i * 0.7, 0, 2.35), 0.0, DARK); _chair(Vector3(3.7 + i * 0.7, 0, 4.05), PI, DARK)
	_window(Vector3(-x, 1.6, 5.0), 1.2, 1.5, PI / 2); _window(Vector3(-4.6, 1.8, z), 2.6, 1.7, PI); _window(Vector3(5.0, 1.6, z), 2.2, 1.3, PI); _plant(Vector3(1.1, 0, z - 0.6), 1.6); _plant(Vector3(-x + 0.5, 0, -0.6), 1.3); _trophies(Vector3(1.5, 1.25, 0.5), -PI / 2); _spot(Vector3(1.9 - 0.9, 0, z - 1.3), "house", "Change the house"); _spot(Vector3(-0.6, 0, 1.0), "mop", "Clean the house"); _commit()
	# above
	_at = Transform3D(Basis(), Vector3(0, h, 0)); _b.xf = _at; var H := S.y - h; _wall(Vector3(1.6, 0, -z), Vector3(1.6, 0, z), [3.0], H, w, w); _wall(Vector3(1.6, 0, 0.4), Vector3(x, 0, 0.4), [5.2], H, w, w)
	_wall(Vector3(5.2, 0, -z), Vector3(5.2, 0, -3.0), [], H, w, w); _wall(Vector3(5.2, 0, -3.0), Vector3(x, 0, -3.0), [1.6], H, w, w); _bathroom(Vector3(5.28, 0, -z), x - 5.28, 3.4)
	_bed_big(Vector3(3.5, 0, -z), Color(0.16, 0.36, 0.42), 1.9); _wardrobe_(Vector3(4.7, 0, 0.48), 1.8); _desk(Vector3(2.5, 0, 0.48)); _box("paint", Vector3(x - 0.3, 0.95, 2.6), Vector3(0.5, 1.9, 0.6), Color(0.26, 0.32, 0.36), true); _spot(Vector3(x - 1.05, 0, 2.6), "locker", "Open the steel cupboard")
	for q in [[Vector3(4.2, H, -2.4), 1.2, 6.5], [Vector3(6.6, H, -4.8), 1.0, 4.5], [Vector3(4.8, H, 3.2), 1.2, 7.0], [Vector3(-3.4, H, -2.6), 1.0, 7.0]]: _lamp(q[0], q[1], q[2])
	_sofa(Vector3(4.4, 0, z - 0.52), PI, 2.1, _look("sofa", Color(0.30, 0.36, 0.42))); _books(Vector3(-x + 0.2, 0, -2.6), PI / 2, 1.6, 2.0); _window(Vector3(x, 1.6, -1.4), 1.6, 1.2, -PI / 2); _window(Vector3(4.6, 1.6, z), 2.2, 1.2, PI); _commit(); _at = Transform3D(); _b.xf = _at

# --- the flat on the roof: one long room of glass --------------------------------------------------------------
func _pent(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var w := _look("wall", Color(0.90, 0.89, 0.86)); _shell(H, w); _ground(S, 0)
	_wall(Vector3(-x, 0, -1.0), Vector3(x, 0, -1.0), [x - 3.0, x + 5.2], H, w, w, 1.2); _wall(Vector3(3.52, 0, -z), Vector3(3.52, 0, -1.0), [3.9], H, w, w)
	for i in 4: _b.box("daylight", Vector3(-x + 2.0 + i * 1.9, 1.45, z - 0.015), Vector3(1.75, 2.5, 0.01), Color(0.80, 0.90, 1.0), "b"); _b.box("rail", Vector3(-x + 2.95 + i * 1.9, 1.45, z - 0.04), Vector3(0.07, 2.6, 0.07), DARK, "blr")
	for q in [[Vector3(-5.0, H, 2.2), 1.5, 8.5], [Vector3(2.4, H, 2.4), 1.4, 8.0], [Vector3(-3.2, H, -3.4), 1.1, 6.5], [Vector3(5.2, H, -3.2), 1.0, 5.0], [Vector3(6.6, H, 1.4), 1.1, 5.0]]: _lamp(q[0], q[1], q[2])
	_lounge(-x, 2.0, true, 3.7); _sofa(Vector3(-x + 2.2, 0, -0.45), 0, 1.9, _look("sofa", Color(0.62, 0.58, 0.52))); _kitchen(x, -0.1, 3.6); _box("gloss", Vector3(4.9, 0.5, 1.9), Vector3(0.9, 1.0, 2.6), Color(0.12, 0.12, 0.13), true); for i in 3: _b.lathe("rail", Vector3(4.0, 0, 1.1 + i * 0.8), [Vector2(0.20, 0), Vector2(0.03, 0.03), Vector2(0.03, 0.66), Vector2(0.19, 0.68), Vector2(0.19, 0.74), Vector2(0, 0.75)], 16, STEEL)
	_bed_big(Vector3(-2.6, 0, -z), Color(0.36, 0.20, 0.30), 2.0); _wardrobe_(Vector3(0.7, 0, -z), 1.8); _desk(Vector3(-6.0, 0, -z)); _bathroom(Vector3(3.6, 0, -z), x - 3.6, 3.6); _box("paint", Vector3(-x + 0.3, 0.95, -1.6), Vector3(0.5, 1.9, 0.6), Color(0.26, 0.32, 0.36), true); _spot(Vector3(-x + 1.05, 0, -1.7), "locker", "Open the steel cupboard")
	_trophies(Vector3(1.0, 1.25, -0.92), 0.0); _plant(Vector3(3.0, 0, z - 0.5), 1.8); _plant(Vector3(-x + 0.5, 0, z - 0.5), 1.5); _spot(Vector3(1.3, 0, z - 1.0), "house", "Change the house"); _spot(Vector3(1.0, 0, 1.2), "mop", "Clean the house")

# --- hotel ---------------------------------------------------------------------------------------------------
func _lift(c: Vector3, yaw: float, what: String, label: String) -> void:
	var keep := _at; _at = keep * Transform3D(Basis(Vector3.UP, yaw), c); _b.xf = _at; _b.box("rail", Vector3(0, 1.2, 0.02), Vector3(1.5, 2.4, 0.04), Color(0.55, 0.56, 0.58), "fblrt"); _b.box("paint", Vector3(0, 1.08, 0.045), Vector3(1.1, 2.12, 0.01), Color(0.05, 0.05, 0.06), "f"); _b.box("room_light", Vector3(0, 2.26, 0.05), Vector3(0.34, 0.12, 0.02), Color(1.0, 0.45, 0.12), "f"); _b.box("rail", Vector3(0.86, 1.15, 0.05), Vector3(0.10, 0.22, 0.03), STEEL, "fblrtd")
	var L := Node3D.new(); L.transform = _at; add_child(L); for s in [-1, 1]:
		var b := MeshBuilder.new(); b.box("rail", Vector3.ZERO, Vector3(0.55, 2.10, 0.03), Color(0.72, 0.73, 0.76), "fblr"); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.position = Vector3(s * 0.277, 1.08, 0.065); m.set_meta("s", s); L.add_child(m)
	lifts.append(L); _spot(Vector3(0, 0, 0.85), what, label); _at = keep; _b.xf = _at
func lift_doors(open: bool) -> void:
	for L in lifts: for m in L.get_children(): create_tween().tween_property(m, "position:x", m.get_meta("s") * (0.80 if open else 0.277), 0.6)
func _lobby(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; for q in [Vector3(-3.4, H, -1.5), Vector3(3.4, H, -1.5), Vector3(-3.4, H, 2.6), Vector3(3.4, H, 2.6)]: _lamp(q, 1.3, 8.0, 0.8)
	_b.box("wood", Vector3(-3.0, H / 2, -z + 0.03), Vector3(5.6, H - 0.1, 0.05), WOOD * 0.9, "f"); _text(Life.title(f), Vector3(-3.0, 2.7, -z + 0.07), 0, 4.8, 0.45, Color(1, 0.86, 0.58)); _counter(Vector3(-3.0, 0, -z + 1.7), 3.8, WOOD, "Ask at the reception"); spots[-1][1] = "hotel"; _desk_pc(Vector3(-3.8, 1.05, -z + 1.65), PI); _who(Vector3(-2.7, 0, -z + 0.85), 0, "woman_kurta", "", 0, {"top": Color(0.40, 0.08, 0.14)}); _who(Vector3(-3.9, 0, -z + 0.85), 0, "man_formal")
	for i in 5: _b.box("paint", Vector3(-1.2 + i * 0.32, 1.9, -z + 0.07), Vector3(0.22, 0.22, 0.02), CREAM, "f"); _b.box("paint", Vector3(-1.2 + i * 0.32, 1.9, -z + 0.082), Vector3(0.012, 0.08, 0.004), DARK, "f")
	_lift(Vector3(1.6, 0, -z), 0, "lift", "Take the lift"); _box("wood", Vector3(4.9, 1.0, -z + 1.5), Vector3(3.4, 0.06, 0.6), DARK); _counter(Vector3(4.9, 0, -z + 1.5), 3.4, Color(0.42, 0.16, 0.08), "See the menu"); _who(Vector3(4.9, 0, -z + 0.75), 0, "man_shirt"); _text("RESTAURANT", Vector3(4.9, 2.5, -z + 0.05), 0, 2.4, 0.26, Color(0.45, 0.10, 0.10))
	for i in 2: _table(Vector3(3.9 + i * 2.0, 0, 1.0), Vector3(0.9, 0.75, 0.9), WOOD, "wood"); _chair(Vector3(3.9 + i * 2.0, 0, 1.75), PI, DARK); _chair(Vector3(3.9 + i * 2.0, 0, 0.25), 0, DARK)
	_who(Vector3(3.9, 0, 1.75), PI, "man_formal", "", 1.0); _sofa(Vector3(-x + 0.5, 0, 2.3), PI / 2, 2.1, Color(0.42, 0.12, 0.14)); _sofa(Vector3(-x + 2.6, 0, z - 0.55), PI, 2.1, Color(0.42, 0.12, 0.14)); _who(Vector3(-x + 0.62, 0, 2.3), PI / 2, "woman_sari", "", 1.0); _table(Vector3(-x + 2.4, 0, 2.3), Vector3(1.0, 0.42, 0.7), DARK, "wood"); _b.box("linen", Vector3(-x + 2.4, 0.01, 2.3), Vector3(3.0, 0.014, 2.6), Color(0.50, 0.12, 0.14), "tfblr")
	_plant(Vector3(-0.6, 0, -z + 0.5), 1.8); _plant(Vector3(x - 0.5, 0, z - 0.5), 1.6); _work(Vector3(0.4, 0, -0.4)); _who(Vector3(1.5, 0, z - 0.9), PI, "man_shirt", "", 0, {"top": Color(0.20, 0.24, 0.40), "bottom": Color(0.10, 0.10, 0.14)}); _window(Vector3(-4.2, 1.7, z), 2.6, 1.6, PI); _window(Vector3(4.6, 1.7, z), 2.6, 1.6, PI)
## A corridor with doors, and behind yours the room: bed, bath, desk, small fridge, television, window.
func _hotelroom(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var c: int = int(f.get("cat", 1)); var no := int(f.get("no", 204)); var w: Color = [Color(0.88, 0.86, 0.78), Color(0.90, 0.86, 0.78), Color(0.80, 0.84, 0.86), Color(0.88, 0.80, 0.70)][c]; _shell(H, w)
	_wall(Vector3(-x, 0, z - 1.8), Vector3(x, 0, z - 1.8), [x], H, w, Color(0.86, 0.80, 0.70)); _b.box("linen", Vector3(0, 0.012, z - 0.9), Vector3(S.x, 0.014, 1.2), Color(0.42, 0.10, 0.12), "t"); _text(str(no), Vector3(0.95, 1.6, z - 1.72), 0, 0.3, 0.14, Color(0.25, 0.15, 0.08))
	for s in [-1, 1]: var dx: float = s * (x - 1.1); _b.box("wood", Vector3(dx, 1.05, z - 1.70), Vector3(0.95, 2.1, 0.05), DARK, "flr"); _text(str(no + s), Vector3(dx, 1.6, z - 1.66), 0, 0.3, 0.14, Color(0.9, 0.8, 0.5))
	_lamp(Vector3(0, H, z - 0.9), 0.9, 6.0, 0.4); _lamp(Vector3(-1.6, H, -1.2), 1.1, 6.5); _lamp(Vector3(2.9, H, -2.2), 0.9, 4.0, 0.4); _wall(Vector3(1.35, 0, -z), Vector3(1.35, 0, 1.2), [S.z / 2 + 0.0], H, w, w); _wall(Vector3(1.35, 0, 1.2), Vector3(x, 0, 1.2), [], H, w, w)
	_bathroom(Vector3(1.43, 0, -z), x - 1.43, 3.4); _bed_big(Vector3(-1.5, 0, -z), [Color(0.55, 0.30, 0.20), Color(0.22, 0.36, 0.46), Color(0.46, 0.16, 0.22), Color(0.70, 0.56, 0.30)][c], [1.3, 1.7, 1.9, 2.1][c]); _window(Vector3(-x, 1.6, -0.8), 1.8, 1.4, PI / 2); _curtain(Vector3(-x, 1.6, -0.8), 1.8, 1.7, PI / 2, Color(0.60, 0.48, 0.32))
	_lounge(-x, 1.15, c >= 2, 2.6) if c > 0 else _chair(Vector3(-x + 0.6, 0, 1.2), PI / 2, Color(0.4, 0.2, 0.1))
	_box("gloss", Vector3(1.0, 0.42, 1.65), Vector3(0.5, 0.84, 0.5), Color(0.20, 0.20, 0.22), true); _spot(Vector3(0.40, 0, 1.65), "minibar", "Open the minibar"); if c >= 3: _plant(Vector3(-x + 0.4, 0, -z + 0.5), 1.6); _picture(Vector3(-1.5, 1.8, -z + 0.03), 1.1, 0.6, 0, [Color(0.10, 0.36, 0.46), Color(0.94, 0.62, 0.32), Color(0.98, 0.80, 0.50)])
	spots[0] = [Vector3(0, 0, z - 0.7), "exit", "Take the lift down"]

# --- shops ------------------------------------------------------------------------------------------------------
func _menu_(t: String, c: Vector3, w: float) -> void:
	var s := ""; for id in Goods.ids(t).slice(0, 5): s += "%s  %d\n" % [str(Goods.info(id).n).get_slice(",", 0), Goods.info(id).p]
	_b.box("paint", c, Vector3(w, 0.95, 0.04), Color(0.08, 0.07, 0.07), "fblrtd"); _text(s.strip_edges(), c + Vector3(0, 0, 0.03), 0, w - 0.3, 0.82, Color(1, 0.90, 0.66))
func _laptop(c: Vector3, yaw: float, col: Color, on := true) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("rail", Vector3(0, 0.010, 0), Vector3(0.34, 0.018, 0.24), col, "fblrtd"); _b.box("paint", Vector3(0, 0.0195, -0.02), Vector3(0.29, 0.001, 0.12), Color(0.06, 0.06, 0.07), "t"); _b.xf = _b.xf * Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0, 0.02, -0.12)); _b.box("rail", Vector3(0, 0.11, 0), Vector3(0.34, 0.23, 0.010), col, "fblrtd"); _b.box("screen" if on else "paint", Vector3(0, 0.115, 0.006), Vector3(0.315, 0.20, 0.001), Color(0.22, 0.46, 0.72) if on else Color(0.03, 0.03, 0.03), "f"); _b.xf = _at
func _unit(t: String, w: float, d: float, name_ := "") -> void:
	if not t in ["coffee", "pizza", "burger", "cakes", "laptops", "fishshop", "vegetables", "meat", "tea", "momo", "tailor"]: super._unit(t, w, d, name_); return
	var b := -d / 2 + 0.24; var who := "man_tee"; var cz := -d / 2 + 1.75; var say := "See the menu"
	match t:
		"laptops":
			who = "man_formal"; say = "Look at the laptops"; for k in 2: var c := Vector3(-w / 2 + 1.6 + k * (w - 3.2), 0, 0.9); _table(c, Vector3(2.0, 0.82, 0.8), Color(0.88, 0.84, 0.76), "wood"); for i in 3: _laptop(c + Vector3(-0.62 + i * 0.62, 0.83, 0), 0, [STEEL, Color(0.12, 0.12, 0.14), Color(0.36, 0.40, 0.48)][i])
			_b.box("room_light", Vector3(0, 2.2, -d / 2 + 0.03), Vector3(w - 1.4, 0.7, 0.02), Color(0.10, 0.22, 0.42), "f"); _text("STUDY  WORK  PLAY", Vector3(0, 2.2, -d / 2 + 0.05), 0, w - 2.2, 0.32, Color(1, 1, 1))
		"fishshop":
			who = "woman_sari"; say = "Buy fish"; for k in 2: _box("rail", Vector3(-w / 4 + k * w / 2, 0.42, 0.7), Vector3(w / 2 - 0.9, 0.84, 1.0), Color(0.70, 0.74, 0.76), true); _b.box("gloss", Vector3(-w / 4 + k * w / 2, 0.87, 0.7), Vector3(w / 2 - 1.0, 0.06, 0.9), Color(0.90, 0.95, 0.98), "fblrt")
			for i in 26: var p := Vector3(-w / 2 + 0.85 + (i % 13) * (w - 1.7) / 12.0, 0.92, 0.48 + 0.44 * int(i / 13)); _fish(p, [Color(0.62, 0.68, 0.72), Color(0.80, 0.42, 0.34), Color(0.46, 0.52, 0.58)][i % 3], 1.0 + 0.5 * float(i % 4 == 0))
			_menu_(t, Vector3(0, 2.1, -d / 2 + 0.05), w - 2.0)
		"vegetables":
			who = "woman_sari"; say = "Choose vegetables"; for i in 8:
				var c := Vector3(-w / 2 + 1.0 + (i % 4) * (w - 2.0) / 3.0, 0.40, 0.2 + int(i / 4) * 0.9); _b.box("wood", c + Vector3(0, -0.06, 0), Vector3(0.95, 0.30, 0.72), WOOD * 1.1, "fblrt", true); var col: Color = [Color(0.80, 0.12, 0.08), Color(0.62, 0.40, 0.50), Color(0.36, 0.55, 0.14), Color(0.46, 0.14, 0.34), Color(0.66, 0.46, 0.28), Color(0.93, 0.50, 0.10), Color(0.24, 0.46, 0.14), Color(0.90, 0.80, 0.30)][i]
				for k in 26: _ball("gloss", c + Vector3(-0.38 + (k % 7) * 0.125, 0.12 + 0.05 * (k % 3), -0.24 + int(k / 7) * 0.15), 0.062, col * _r.randf_range(0.85, 1.1), 7)
			_solid(Vector3(0, 0.35, 0.65), Vector3(w - 0.9, 0.7, 1.7))
		"meat":
			_case(Vector3(0, 0, 0.6), w - 2.4, _cuts); say = "Buy meat"; _panel("gloss", Vector3(-w / 2 + 0.3, 0.2, -d / 2 + 0.03), Vector3(w - 0.6, 0, 0), Vector3.UP * 2.0, Color(0.92, 0.94, 0.94), 0.3, 0.9); _menu_(t, Vector3(0, 2.3, -d / 2 + 0.05), 2.6)
		"tailor":
			who = "man_veshti"; say = "Talk to the tailor"; for k in 2: _table(Vector3(-w / 2 + 1.3 + k * 2.0, 0, 0.5), Vector3(1.2, 0.74, 0.55), WOOD, "wood"); _b.box("gloss", Vector3(-w / 2 + 1.2 + k * 2.0, 0.90, 0.5), Vector3(0.34, 0.07, 0.12), Color(0.05, 0.05, 0.06), "fblrtd"); _b.box("gloss", Vector3(-w / 2 + 1.05 + k * 2.0, 0.82, 0.5), Vector3(0.08, 0.16, 0.10), Color(0.05, 0.05, 0.06), "fblrtd"); _b.lathe("rail", Vector3(-w / 2 + 1.40 + k * 2.0, 0.80, 0.5), [Vector2(0.05, 0), Vector2(0.05, 0.02)], 12, STEEL)
			_who(Vector3(-w / 2 + 1.3, 0, -0.1), 0, "woman_sari", "", 1.0); _shelves(Vector3(-0.4, 0, b), w - 1.2, 5, _folded); _hang(Vector3(w / 2 - 1.4, 0, 0.9), 1.8)
		_:
			_menu_(t, Vector3(-w / 4, 2.35, -d / 2 + 0.05), w / 2 - 0.3); var hot := t in ["pizza", "tea", "momo", "burger"]
			if t == "pizza": _b.box("concrete", Vector3(w / 2 - 1.3, 0.9, -d / 2 + 0.6), Vector3(1.7, 1.8, 1.1), Color(0.62, 0.32, 0.22), "fblrt"); _b.box("room_light", Vector3(w / 2 - 1.3, 1.15, -d / 2 + 1.16), Vector3(0.9, 0.34, 0.02), Color(1.0, 0.42, 0.08), "f"); _solid(Vector3(w / 2 - 1.3, 0.9, -d / 2 + 0.6), Vector3(1.7, 1.8, 1.1))
			elif hot: _box("rail", Vector3(w / 2 - 1.3, 0.45, -d / 2 + 0.45), Vector3(1.8, 0.9, 0.6), Color(0.62, 0.63, 0.65), true); for i in 2: _pot(Vector3(w / 2 - 1.7 + i * 0.8, 0.90, -d / 2 + 0.45), 0.22, 0.30)
			else: _box("rail", Vector3(w / 2 - 1.3, 1.22, -d / 2 + 0.45), Vector3(0.9, 0.55, 0.5), Color(0.65, 0.12, 0.10)); _box("wood", Vector3(w / 2 - 1.3, 0.47, -d / 2 + 0.45), Vector3(1.8, 0.94, 0.6), DARK, true); for i in 6: _b.lathe("gloss", Vector3(w / 2 - 2.0 + (i % 3) * 0.13, 0.95, -d / 2 + 0.35 + int(i / 3) * 0.14), [Vector2(0.03, 0), Vector2(0.045, 0.09), Vector2(0.038, 0.09), Vector2(0, 0.02)], 12, Color(0.96, 0.95, 0.92))
			if t in ["cakes", "coffee"]: _case(Vector3(-w / 2 + 1.7, 0, cz), 2.2, _put.bind(0.3, "cake", 0.36))
			for i in 2: var c := Vector3(-w / 4 + i * w / 2, 0, 1.3); _b.lathe("wood", c, [Vector2(0.26, 0), Vector2(0.05, 0.05), Vector2(0.04, 0.70), Vector2(0.42, 0.72), Vector2(0.42, 0.75), Vector2(0, 0.755)], 20, WOOD); _solid(c + Vector3(0, 0.4, 0), Vector3(0.7, 0.8, 0.7)); for s in [-1, 1]: _chair(c + Vector3(s * 0.72, 0, 0), -s * PI / 2, [DARK, Color(0.72, 0.16, 0.10)][i])
			_who(Vector3(-w / 4 - 0.72, 0, 1.3), PI / 2, ["woman_tee", "man_shirt", "woman_kurta"][_r.randi() % 3], "scroll", 1.0)
	var cx := 0.7 if t in ["cakes", "coffee"] else 0.0; var cw := 1.9 if t in ["cakes", "coffee"] else w - 3.2; _box("wood", Vector3(cx + (0.5 if cw < 2 else 0.0), 0.5, cz), Vector3(cw, 1.0, 0.55), WOOD, true); _b.box("gloss", Vector3(cx + (0.5 if cw < 2 else 0.0), 1.02, cz + 0.03), Vector3(cw + 0.08, 0.05, 0.66), Color(0.10, 0.10, 0.11), "fblrtd")
	staff.reverse(); _who(Vector3(cx, 0, cz - 0.62), 0, who); staff.reverse(); _spot(Vector3(cx + (0.5 if cw < 2 else 0.0), 0, cz + 0.8), "tailor" if t == "tailor" else "shop", say if name_ == "" else "%s: %s" % [name_, say.to_lower()], [t])
func _cuts(o: Vector3, w: float) -> void: for i in int(w / 0.3): _ball("gloss", o + Vector3(-w / 2 + 0.15 + i * 0.3, 0.05, 0.1), 0.07, Color(0.72, 0.22, 0.20) if i % 3 else Color(0.90, 0.72, 0.62), 8)
func _fish(p: Vector3, c: Color, k: float) -> void: _b.xf = _at * Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI / 2), p + Vector3(0, 0, -0.14 * k)); _b.lathe("gloss", Vector3.ZERO, [Vector2(0, 0), Vector2(0.034 * k, 0.07 * k), Vector2(0.036 * k, 0.13 * k), Vector2(0.010 * k, 0.26 * k), Vector2(0.034 * k, 0.31 * k), Vector2(0, 0.31 * k)], 8, c); _b.xf = _at

# --- the mall: a second floor, an escalator, a lift, a self-service market with trolleys ---------------------------
const UPPER := [["laptops", "Vaanam Computers", -13.6, 0], ["books", "Aram Books", -6.8, 0], ["coffee", "Filter and Foam", 0.0, 0], ["pizza", "Oven Street", 6.8, 0], ["burger", "Bun and Co", 13.6, 0], ["cakes", "Butter Lane", 0.0, 1], ["salon", "Mirror Mirror", 6.8, 1], ["sports", "Maidan Sports", 13.6, 1]]
func _mall(S: Vector3) -> void:
	super._mall(Vector3(S.x, 5.32, S.z)); _commit(); var low := get_child_count(); var folk := staff.size(); var x := S.x / 2; var z := S.z / 2; var W := 6.6; var D := 6.0; var fc := Color(0.84, 0.80, 0.74); var hx0 := -5.6; var hx1 := 1.6; var hz := 1.45
	_slab(UP, -x, hx0, -z, z, fc); _slab(UP, hx1, x, -z, z, fc); _slab(UP, hx0, hx1, -z, -hz, fc); _slab(UP, hx0, hx1, hz, z, fc)
	for q in [[Vector3(hx0, UP, -hz), Vector3(hx1, UP, -hz)], [Vector3(hx0, UP, hz), Vector3(hx1, UP, hz)], [Vector3(hx0, UP, -hz), Vector3(hx0, UP, hz)]]: _glassrail(q[0], q[1])
	for k in 2: _escalator(Vector3(-8.0, 0, -0.68 + k * 1.36), Vector3(1.6, UP, -0.68 + k * 1.36), k == 0)
	_lift(Vector3(x - 0.02, 0, 0), -PI / 2, "mall_lift", "Lift to the upper floor"); _lift(Vector3(x - 0.02, UP, 0), -PI / 2, "mall_lift", "Lift to the ground floor"); _commit()
	for q in UPPER:
		var far: bool = q[3] == 1; _at = Transform3D(Basis(Vector3.UP, PI if far else 0.0), Vector3(q[2], UP, (z - D / 2) if far else (-z + D / 2))); _b.xf = _at; _front(q[1], q[0], W, D, 3.2, S.y - UP); _unit(q[0], W, D, q[1]); _commit()
	_at = Transform3D(Basis(Vector3.UP, PI), Vector3(-10.2, UP, z - D / 2)); _b.xf = _at; _front("Nalam Hyper", "grocery", W * 2 + 0.2, D, 3.2, S.y - UP); _hyper(W * 2 + 0.2, D); _commit(); _at = Transform3D(); _b.xf = _at
	for i in 5: var lx := -13.6 + i * 6.8; _b.box("room_light", Vector3(lx, S.y - 0.02, 0), Vector3(4.4, 0.03, 1.5), Color(0.92, 0.96, 1.0), "d"); _light(Vector3(lx, S.y - 1.2, 0), 1.4, 9.0)
	_who(Vector3(4.5, UP, 0.4), 0.4, "woman_tee", "talk"); _who(Vector3(5.2, UP, 0.9), -2.4, "man_shirt", "laugh"); _who(Vector3(-9.0, UP, -0.6), 1.2, "woman_sari", "look"); _who(Vector3(2.6, 0, z - 4.4), PI, "man_shirt", "", 0, {"top": Color(0.20, 0.24, 0.40), "bottom": Color(0.10, 0.10, 0.14)}); _commit()
	for i in get_child_count(): var n := get_child(i); if n is OmniLight3D or n is Person: _floors[1 if n.position.y > UP else 0].append(n)
func _front(name_: String, t: String, W: float, D: float, H: float, top: float) -> void:
	for s in [-1, 1]: _panel("wallpaint", Vector3(s * W / 2, 0, D / 2 if s > 0 else -D / 2), Vector3(0, 0, -D if s > 0 else D), Vector3.UP * H, CREAM, 0.6, 0.72); _b.box("gloss", Vector3(s * (W / 2 + 0.05), top / 2, D / 2 + 0.02), Vector3(0.26, top, 0.16), Color(0.82, 0.80, 0.76), "fblr"); _solid(Vector3(s * (W / 2 + 0.05), H / 2, 0), Vector3(0.1, H, D))
	_panel("wallpaint", Vector3(-W / 2, H, -D / 2), Vector3(W, 0, 0), Vector3(0, 0, D), Color(0.94, 0.94, 0.92), 0.6, 0.8); _panel("wallpaint", Vector3(-W / 2, 0, -D / 2 + 0.01), Vector3(W, 0, 0), Vector3.UP * H, CREAM, 0.6, 0.76); _b.box("paint", Vector3(0, H + 0.40, D / 2 + 0.05), Vector3(W + 0.1, 0.92, 0.10), Hubs.SIGN.get(t, Color(0.35, 0.1, 0.2)), "fblrtd"); _text(name_, Vector3(0, H + 0.40, D / 2 + 0.11), 0, minf(W - 0.8, 5.0), 0.46, Color(1, 0.96, 0.88))
	_lamp(Vector3(-W / 4, H, -0.6), 1.1, 5.5 * W / 6.6, 0.5); _lamp(Vector3(W / 4, H, 0.6), 1.1, 5.5 * W / 6.6, 0.5)
func _escalator(a: Vector3, b: Vector3, up: bool) -> void:
	_ramp(a, b, 1.0); var d := b - a; for s in [-1, 1]:
		var o := Vector3(0, 0, s * 0.56); for i in 12: var p := a.lerp(b, (i + 0.5) / 12.0) + o; _b.box("frost", p + Vector3.UP * 0.45, Vector3(d.x / 12 + 0.01, 0.95, 0.03), Color(0.75, 0.86, 0.90), "fb"); _b.box("paint", p + Vector3.UP * 0.94, Vector3(d.x / 12 + 0.03, 0.07, 0.08), Color(0.05, 0.05, 0.06), "fblrtd"); _solid(p + Vector3.UP * 0.6, Vector3(d.x / 12, 1.3, 0.06))
		for i in 12: var p := a.lerp(b, (i + 0.5) / 12.0) + o; _b.box("rail", p - Vector3.UP * 0.22, Vector3(d.x / 12 + 0.01, 0.50, 0.05), Color(0.60, 0.61, 0.64), "fbtd")
	var m := BoxMesh.new(); m.size = Vector3(0.42, 0.22, 0.98); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.20, 0.21, 0.22); mt.metallic = 0.6; mt.roughness = 0.5; m.material = mt; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = 24; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi); _steps.append([mm, a if up else b, b if up else a])
func _process(dt: float) -> void:
	super._process(dt); if _plate: _plate.rotate_y(dt * 0.22)
	if _steps.is_empty(): return
	_run = fmod(_run + dt * 0.055, 1.0 / 24.0); var P: Player = staff[0].player if staff.size() > 0 else null
	for q in _steps:
		for i in 24: var p: Vector3 = q[1].lerp(q[2], i / 24.0 + _run); q[0].set_instance_transform(i, Transform3D(Basis(), p - Vector3.UP * 0.13))
		if P: var l := P.global_position - position; var d: Vector3 = q[2] - q[1]; var t: float = (l.x - q[1].x) / d.x; if t > 0.0 and t < 1.0 and absf(l.z - q[1].z) < 0.5 and absf(l.y - lerpf(q[1].y, q[2].y, t)) < 0.7: P.global_position += d.normalized() * 0.62 * dt * (1.0 if d.y > 0 else 0.9)
	if P:
		var up := P.global_position.y - position.y > UP * 0.5; for k in 2: for n in _floors[k]: n.visible = (k == 1) == up or n is OmniLight3D and absf(n.position.x + 2) < 8 and absf(n.position.z) < 1
## Shelves you walk along with a trolley; everything is paid together at the till.
func _hyper(w: float, d: float) -> void:
	var A := [["vegetables", "Vegetables and fruit", -4.6], ["grocery", "Rice, dal, oil, soap", -1.6], ["market", "Fresh food", 1.4], ["bakery", "Bread and sweets", 4.2]]
	_shelves(Vector3(0, 0, -d / 2 + 0.24), w - 0.6, 5, _packs)
	for i in A.size():
		var c := Vector3(A[i][2], 0, -0.9); _box("rail", c + Vector3(0, 0.75, 0), Vector3(2.0, 1.5, 0.08), Color(0.80, 0.81, 0.82), true)
		for y in 3: _b.box("rail", c + Vector3(0, 0.30 + y * 0.48, 0.22), Vector3(2.0, 0.03, 0.40), STEEL, "fblrtd"); for k in 9: _b.box("gloss", c + Vector3(-0.86 + k * 0.215, 0.44 + y * 0.48, 0.24), Vector3(0.15, _r.randf_range(0.16, 0.30), 0.12), Color.from_hsv(_r.randf(), _r.randf_range(0.4, 0.8), _r.randf_range(0.5, 0.95)), "fblrt")
		_solid(c + Vector3(0, 0.75, 0.2), Vector3(2.0, 1.5, 0.5)); _b.box("signpaint", c + Vector3(0, 2.2, 0), Vector3(1.9, 0.32, 0.03), Color(0.08, 0.36, 0.22), "fblrtd"); _text(A[i][1], c + Vector3(0, 2.2, 0.02), 0, 1.7, 0.18, Color.WHITE); _spot(c + Vector3(0, 0, 1.05), "aisle", "Shelf: " + A[i][1], [A[i][0]])
	for k in 2: var c := Vector3(3.2 + k * 1.9, 0, d / 2 - 1.1); _box("gloss", c + Vector3(0, 0.45, 0), Vector3(0.55, 0.9, 1.5), Color(0.30, 0.34, 0.38), true); _desk_pc(c + Vector3(0, 0.9, -0.4), PI / 2); _who(c + Vector3(0.75, 0, 0), -PI / 2, "woman_kurta", "", 0, {"top": Color(0.08, 0.36, 0.22)})
	_spot(Vector3(2.4, 0, d / 2 - 1.1), "till", "Pay at the till"); for i in 3: _trolley(Vector3(-5.6 + i * 0.35, 0, d / 2 - 0.9)); _spot(Vector3(-4.4, 0, d / 2 - 0.9), "trolley", "Take a trolley"); _who(Vector3(-2.6, 0, 0.6), PI, "woman_sari", "look"); _who(Vector3(0.6, 0, 0.7), PI, "man_shirt", "look")
func _trolley(c: Vector3) -> void:
	for y in [0.45, 0.62, 0.80]: for s in [-1, 1]: _b.box("rail", c + Vector3(0, y, s * 0.25), Vector3(0.75, 0.015, 0.015), STEEL, "fblrtd"); _b.box("rail", c + Vector3(s * 0.37, y, 0), Vector3(0.015, 0.015, 0.5), STEEL, "fblrtd")
	_b.box("rail", c + Vector3(0, 0.42, 0), Vector3(0.74, 0.01, 0.5), STEEL * 0.8, "td"); _b.box("gloss", c + Vector3(-0.45, 0.95, 0), Vector3(0.03, 0.03, 0.5), Color(0.08, 0.36, 0.22), "fblrtd"); for i in 4: _ball("paint", c + Vector3([-0.32, 0.32][i % 2], 0.05, [-0.2, 0.2][int(i / 2)]), 0.05, Color(0.1, 0.1, 0.1), 7)

## The showroom: a car that turns on its plate, a row of two-wheelers, bigger things along the wall, and a desk for the papers.
var _plate: Node3D = null
const SHOWN := [["minmini", -7.4, 3.4, 2], ["mallige", -5.9, 3.4, 7], ["vandu", -7.4, 0.6, 1], ["kombu", -5.9, 0.6, 1], ["minnal", -4.4, 0.6, 3], ["nawab", -7.4, -2.2, 1], ["meen", -5.9, -2.2, 4], ["chittu", 5.9, 3.6, 2], ["oktav", 5.9, 0.6, 3], ["yaanai", 5.9, -2.6, 1]]
func _motors(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; for q in [Vector3(-6, H, -2.5), Vector3(-6, H, 2.5), Vector3(0, H, -2.5), Vector3(0, H, 2.5), Vector3(6, H, -2.5), Vector3(6, H, 2.5)]: _lamp(q, 1.5, 9.0, 0.9)
	_b.box("signpaint", Vector3(0, 3.3, -z + 0.03), Vector3(8.0, 0.9, 0.04), Color(0.10, 0.16, 0.30), "f"); _text(Life.title(f), Vector3(0, 3.3, -z + 0.07), 0, 7.0, 0.55, Color.WHITE)
	for q in SHOWN:
		var k: String = Motors.CAT[q[0]][2]; var big: bool = Vehicle.SPECS[k].size.x > 1.0; var m := Vehicle.model(k, Tasks.PAINT[q[3]][1], false); var side: float = 1.0 if q[1] < 0 else -1.0; m.transform = Transform3D(Basis(Vector3.UP, side * (PI / 2 if big else 0.75)), Vector3(q[1], 0.02, q[2])); add_child(m); var s: Vector3 = Vehicle.SPECS[k].size
		_shade(Vector3(q[1], 0, q[2]), Vector2(s.z, s.x) if big else Vector2(1.1, 1.6), 0.4); _solid(Vector3(q[1], 0.7, q[2]), Vector3(s.z, 1.4, s.x) if big else Vector3(1.0, 1.4, 1.5)); _spot(Vector3(q[1] + side * (s.z / 2 + 0.5 if big else 0.0), 0, q[2] + (0.0 if big else 1.25)), "model", "Look at the " + Motors.CAT[q[0]][0], q[0])
	_plate = Node3D.new(); _plate.position = Vector3(0, 0.16, 0.4); add_child(_plate); _plate.add_child(Vehicle.model("luxury", Color(0.04, 0.05, 0.09), false)); _b.lathe("gloss", Vector3(0, 0, 0.4), [Vector2(2.75, 0), Vector2(2.75, 0.13), Vector2(2.68, 0.16), Vector2(0, 0.16)], 48, Color(0.75, 0.77, 0.80)); _solid(Vector3(0, 0.7, 0.4), Vector3(3.8, 1.4, 3.8)); _spot(Vector3(0, 0, 3.6), "model", "Look at the Bavani 7", "bavani")
	_counter(Vector3(0, 0, -z + 1.6), 3.2, WOOD, "Ask for the catalogue"); spots[-1][1] = "motors"; spots[-1][3] = 2; _desk_pc(Vector3(-0.7, 1.05, -z + 1.6)); _who(Vector3(0.4, 0, -z + 0.9), 0, "man_formal"); _who(Vector3(3.2, 0, -3.6), 0.6, "woman_tee", "talk"); _who(Vector3(3.9, 0, -3.1), -2.4, "man_shirt", "look"); _sofa(Vector3(-3.0, 0, -z + 0.6), 0, 1.9, Color(0.12, 0.14, 0.20)); _plant(Vector3(-x + 0.6, 0, z - 0.6), 1.9); _plant(Vector3(x - 0.6, 0, z - 0.6), 1.9)
	for s in [-1, 1]: _window(Vector3(s * 5.4, 1.9, z), 5.2, 2.4, PI)

## A college: corridor in the middle, classroom with smart board, computer lab, library, canteen and a small hall with a stage.
func _campus(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var w: Color = Color(0.93, 0.91, 0.82); var w2: Color = Color(0.80, 0.86, 0.88); var U := {"top": Color(0.90, 0.92, 0.95), "bottom": Color(0.09, 0.12, 0.24)}
	_wall(Vector3(-x, 0, -1.2), Vector3(x, 0, -1.2), [5.0, 16.0], H, w, w, 1.2); _wall(Vector3(-x, 0, 1.6), Vector3(x, 0, 1.6), [4.0, 20.0], H, w, w2, 1.2); _wall(Vector3(0.0, 0, -z), Vector3(0.0, 0, -1.2), [], H, w, w); _wall(Vector3(-4.0, 0, 1.6), Vector3(-4.0, 0, z), [], H, w2, w); _wall(Vector3(4.4, 0, 1.6), Vector3(4.4, 0, z), [], H, w, w2)
	for q in [Vector3(-6, H, -4.6), Vector3(6, H, -4.6), Vector3(-8, H, 4.8), Vector3(8.2, H, 4.8), Vector3(0, H, 0.2), Vector3(0, H, 5)]: _lamp(q, 1.4, 9.0, 0.8)
	# classroom, back left
	_b.box("gloss", Vector3(-6.4, 1.75, -z + 0.03), Vector3(3.4, 1.7, 0.05), Color(0.08, 0.08, 0.09), "flrtd"); _b.box("room_light", Vector3(-6.4, 1.75, -z + 0.06), Vector3(3.2, 1.5, 0.01), Color(0.10, 0.24, 0.42), "f"); _text(["f(x) = ax + b", "Loops and lists", "Supply and demand"][_r.randi() % 3], Vector3(-6.4, 1.95, -z + 0.08), 0, 2.6, 0.34, Color.WHITE); _text("SMART CLASS", Vector3(-6.4, 1.25, -z + 0.08), 0, 1.4, 0.14, Color(0.6, 0.85, 1.0)); _who(Vector3(-9.0, 0, -z + 1.3), 0.4, "woman_sari", "point")
	for r in 3: for c in 3: var p := Vector3(-9.6 + c * 3.1, 0, -4.9 + r * 1.25); _table(p, Vector3(1.6, 0.72, 0.42), WOOD, "wood"); _chair(p + Vector3(0.3, 0, 0.55), PI, Color(0.15, 0.25, 0.45)); if (r + c) % 2 == 0: _who(p + Vector3(0.3, 0, 0.55), PI, ["man_shirt", "woman_tee"][(r * 3 + c) % 2], "type", 1.0, U)
	_spot(Vector3(-1.1, 0, -4.0), "class_", "Sit in your class")
	# computer lab, back right
	_text("COMPUTER LAB", Vector3(6.0, 2.6, -z + 0.04), 0, 3.2, 0.28, Color(0.12, 0.20, 0.36))
	for r in 2: for c in 4: var p := Vector3(1.9 + c * 2.7, 0, -z + 0.75 + r * 2.6); _table(p, Vector3(1.5, 0.75, 0.7), Color(0.82, 0.82, 0.80)); _desk_pc(p + Vector3(0, 0.76, 0)); _chair(p + Vector3(0, 0, 0.75), PI, Color(0.12, 0.12, 0.14)); if (r + c) % 3 == 0: _who(p + Vector3(0, 0, 0.75), PI, "man_shirt" if c % 2 else "woman_tee", "type", 1.0, U)
	_spot(Vector3(5.95, 0, -2.4), "lab", "Use a computer")
	# library, front left
	_lib(Vector3(-8.0, 0, 0), z); _table(Vector3(-8.0, 0, 4.2), Vector3(2.6, 0.75, 1.0), WOOD, "wood"); for i in 2: _chair(Vector3(-8.6 + i * 1.2, 0, 3.4), 0, DARK); _who(Vector3(-8.6, 0, 3.4), 0, "woman_tee", "read", 1.0, U); _spot(Vector3(-5.6, 0, 5.0), "shelf_b", "Take a book")
	# hall with a stage, in the middle of the front, open to the door
	_counter(Vector3(-1.9, 0, 2.6), 2.2, WOOD, "College office"); spots[-1][1] = "campus"; _who(Vector3(-1.9, 0, 2.05), 0, "man_formal"); _box("wood", Vector3(2.9, 0.18, 4.4), Vector3(2.6, 0.36, 3.2), WOOD, true); _b.box("linen", Vector3(4.20, 1.8, 4.4), Vector3(0.05, 2.6, 3.4), Color(0.45, 0.06, 0.10), "fblr"); _spot(Vector3(1.0, 0, 4.4), "stage", "Look at the stage")
	var ev := Learn.fest(GameState.day); if ev != "": _text({"sports": "SPORTS DAY", "fest": "COLLEGE FEST", "grad": "GRADUATION DAY"}[ev], Vector3(4.15, 2.5, 4.4), -PI / 2, 2.6, 0.4, Color(1, 0.85, 0.3)); _who(Vector3(2.9, 0.36, 4.0), -PI / 2, "woman_tee", "dance" if ev == "fest" else "wave"); _who(Vector3(2.7, 0.36, 5.2), -PI / 2, "man_shirt", "dance" if ev == "fest" else "clap")
	# canteen, front right
	_counter(Vector3(8.2, 0, z - 1.4), 4.4, Color(0.60, 0.30, 0.10), "Order in the canteen"); spots[-1][0] = Vector3(8.2, 0, z - 2.4); spots[-1][1] = "canteen"; _who(Vector3(8.2, 0, z - 0.7), PI, "man_veshti"); _text("CANTEEN", Vector3(8.2, 2.6, z - 0.04), PI, 2.4, 0.32, Color(0.55, 0.16, 0.06))
	for i in 2: var p := Vector3(6.6 + i * 3.2, 0, 3.5); _table(p, Vector3(1.3, 0.75, 0.8), CREAM); _chair(p + Vector3(0, 0, -0.75), 0, Color(0.7, 0.2, 0.1)); _chair(p + Vector3(0, 0, 0.75), PI, Color(0.7, 0.2, 0.1)); if i == 0: _who(p + Vector3(0, 0, -0.75), 0, "man_shirt", "eat", 1.0, U); _who(p + Vector3(0, 0, 0.75), PI, "woman_tee", "talk", 1.0, U)
	_who(Vector3(3.0, 0, 0.6), 0.4, "man_shirt", "talk", 0, U); _who(Vector3(3.7, 0, 0.1), -2.2, "woman_tee", "laugh", 0, U); _who(Vector3(-x + 0.8, 0, 0.2), PI / 2, "man_shirt", "", 0, {"top": Color(0.20, 0.24, 0.40), "bottom": Color(0.10, 0.10, 0.14)}); _b.box("paint", Vector3(1.4, 1.7, -1.10), Vector3(1.8, 0.9, 0.04), Color(0.45, 0.30, 0.16), "f"); _text("SPORTS  FEST  GRADUATION", Vector3(1.4, 1.9, -1.06), 0, 1.6, 0.12, Color.WHITE)
func _lib(c: Vector3, z: float) -> void:
	_at = Transform3D(Basis(Vector3.UP, PI), Vector3(c.x, 0, 0)); _b.xf = _at; _books(Vector3(0, 0, -z + 0.22), 0, 7.0, 2.3); _at = Transform3D(); _b.xf = _at

## In a school the pupils are children: small figures on the benches.
func _class(S: Vector3) -> void:
	super._class(S); if f.t != "school": return
	var z := S.z / 2; for w in staff: if w.sit > 0.0: w.visible = false
	for r in 3: for q in 3: if not (r == 2 and q == 1): for k in 2: var w := _who(Vector3(-3.35 + q * 2.6 + k * 0.7, 0, -0.05 + r * 1.45), PI, ["man_tee", "woman_tee", "man_shirt"][(r + q + k) % 3], ["type", "", "read"][(r * 2 + q + k) % 3], 1.0, {"top": Kids.SHIRT, "bottom": Kids.SKIRT[absi(hash(World.P.id)) % 3]}); w.drop = 0.16; Kin.small(w.rig, 0.72)

# --- bank: hall, counters behind glass, lockers and the vault ---------------------------------------------------
var _vault: Node3D
var _vstop: CollisionShape3D
func _bank(S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var H := S.y; var w := Color(0.90, 0.89, 0.84); var w2 := Color(0.70, 0.74, 0.74); var suit := {"top": Color(0.90, 0.92, 0.94), "bottom": Color(0.14, 0.16, 0.24)}
	_wall(Vector3(-x, 0, -2.4), Vector3(x, 0, -2.4), [4.0, 11.6], H, w2, w, 1.3); _wall(Vector3(2.4, 0, -z), Vector3(2.4, 0, -2.52), [], H, w2, w)
	for p in [Vector3(-3.6, H, 2.6), Vector3(3.6, H, 2.6), Vector3(-2.6, H, -1.4)]: _lamp(p, 1.5, 9.5, 0.9)
	_light(Vector3(-2.6, 3.2, -4.3), 1.1, 6.0); _light(Vector3(4.7, 3.2, -4.3), 0.9, 6.0)
	# counters
	_counter(Vector3(-2.4, 0, 0.2), 8.0, Color(0.42, 0.28, 0.18), "Talk to the clerk", true); for i in 4: _desk_pc(Vector3(-5.4 + i * 2.0, 1.05, 0.05), PI); _who(Vector3(-5.0 + i * 2.0, 0, -0.75), 0, ["man_shirt", "woman_sari", "woman_kurta", "man_formal"][i], "type" if i != 1 else "", 0.0, suit); _text(["Cash", "Cash", "Loans", "Cheques"][i], Vector3(-5.4 + i * 2.0, 2.18, 0.34), 0, 1.0, 0.18, Color(0.95, 0.80, 0.35))
	_box("wood", Vector3(2.05, 0.5, 0.2), Vector3(0.8, 1.0, 0.10), DARK); _b.box("signpaint", Vector3(-2.4, 2.95, -2.31), Vector3(6.2, 0.62, 0.04), Color(0.05, 0.26, 0.20), "f"); _text(Life.shop_name(f), Vector3(-2.4, 2.95, -2.28), 0, 5.6, 0.40, Color(1, 0.88, 0.55)); _work(Vector3(1.6, 0, -1.2))
	# hall: ropes, chairs, token machine, manager, machines
	for i in 4: var px := -4.4 + i * 1.5; _b.lathe("rail", Vector3(px, 0, 1.9), [Vector2(0.16, 0), Vector2(0.15, 0.03), Vector2(0.025, 0.05), Vector2(0.025, 0.92), Vector2(0.05, 0.96), Vector2(0, 1.0)], 14, Color(0.86, 0.68, 0.32)); if i < 3: _b.box("cloth", Vector3(px + 0.75, 0.80, 1.9), Vector3(1.45, 0.045, 0.045), Color(0.52, 0.06, 0.10), "fblrtd")
	for r in 2: for i in 4: _chair(Vector3(-4.6 + i * 0.62, 0, 3.4 + r * 1.1), PI, Color(0.20, 0.30, 0.42))
	_who(Vector3(-4.6, 0, 3.4), PI, "man_veshti", "read", 1.0); _who(Vector3(-3.36, 0, 4.5), PI, "woman_elder", "", 1.0); _who(Vector3(-0.6, 0, 1.35), PI, "man_tee", "scroll"); _who(Vector3(-3.4, 0, 1.35), PI, "woman_sari")
	_box("paint", Vector3(1.6, 0.65, 4.9), Vector3(0.42, 1.3, 0.36), Color(0.85, 0.87, 0.88), true); _b.box("room_light", Vector3(1.6, 1.12, 4.71), Vector3(0.30, 0.20, 0.01), Color(0.25, 0.65, 0.45), "b"); _spot(Vector3(1.6, 0, 4.1), "token", "Take a token")
	_table(Vector3(4.9, 0, 1.0), Vector3(1.8, 0.76, 0.85), DARK, "wood"); _desk_pc(Vector3(4.6, 0.78, 1.0), PI); _chair(Vector3(4.6, 0, 2.0), PI, Color(0.30, 0.12, 0.10)); _chair(Vector3(5.4, 0, 2.0), PI, Color(0.30, 0.12, 0.10)); _who(Vector3(4.9, 0, 0.15), 0, "woman_sari", "type", 1.0, {"top": Color(0.36, 0.10, 0.22)}); _spot(Vector3(4.0, 0, 2.0), "manager", "Ask the manager for a loan"); _text("Manager", Vector3(4.9, 2.4, -2.28), 0, 1.4, 0.22, Color(0.2, 0.2, 0.2))
	for i in 2: _box("paint", Vector3(x - 0.40, 0.85, 3.6 + i * 1.2), Vector3(0.7, 1.7, 0.78), Color(0.12, 0.30, 0.50), true); _b.box("screen", Vector3(x - 0.76, 1.25, 3.6 + i * 1.2), Vector3(0.01, 0.32, 0.42), Color(0.35, 0.65, 0.85), "l"); _text("ATM", Vector3(x - 0.77, 1.56, 3.6 + i * 1.2), -PI / 2, 0.4, 0.14, Color.WHITE); _spot(Vector3(x - 1.35, 0, 3.6 + i * 1.2), "atm", "Use the ATM")
	var g := _who(Vector3(-1.7, 0, z - 0.7), PI, "man_shirt", "akimbo", 0.0, {"top": Color(0.30, 0.34, 0.24), "bottom": Color(0.16, 0.17, 0.14)}); g.who = "guard"; _spot(Vector3(-2.2, 0, z - 1.3), "guard", "Talk to the guard"); _plant(Vector3(-x + 0.5, 0, z - 0.5), 1.3); _plant(Vector3(x - 0.5, 0, -1.8), 1.2)
	_b.box("gloss", Vector3(-x + 0.04, 1.9, 2.6), Vector3(0.05, 0.9, 1.6), Color(0.07, 0.07, 0.08), "r"); _b.box("room_light", Vector3(-x + 0.07, 1.9, 2.6), Vector3(0.01, 0.8, 1.5), Color(0.10, 0.30, 0.22), "r"); _text("Token  41\nCounter 2", Vector3(-x + 0.085, 1.9, 2.6), PI / 2, 1.2, 0.5, Color(0.9, 1.0, 0.8)); _window(Vector3(-x, 1.8, 4.7), 1.5, 1.2, PI / 2)
	# lockers, through the door on the right
	for k in 2: for i in 9: for j in 7: _b.box("rail", Vector3(3.2 + i * 0.40, 0.22 + j * 0.32, -z + 0.20) if k == 0 else Vector3(x - 0.20, 0.22 + j * 0.32, -5.4 + i * 0.32), Vector3(0.38, 0.30, 0.34) if k == 0 else Vector3(0.34, 0.30, 0.30), Color(0.56, 0.58, 0.60) * (0.88 + 0.06 * ((i + j) % 3)), "f" if k == 0 else "l", true); _b.box("paint", Vector3(3.2 + i * 0.40 + 0.12, 0.22 + j * 0.32, -z + 0.38) if k == 0 else Vector3(x - 0.38, 0.22 + j * 0.32, -5.4 + i * 0.32 + 0.08), Vector3(0.03, 0.05, 0.01) if k == 0 else Vector3(0.01, 0.05, 0.03), Color(0.75, 0.58, 0.25), "f" if k == 0 else "l")
	_solid(Vector3(4.8, 1.2, -z + 0.2), Vector3(4.0, 2.4, 0.4)); _solid(Vector3(x - 0.2, 1.2, -4.1), Vector3(0.4, 2.4, 3.2)); _table(Vector3(4.4, 0, -4.0), Vector3(1.1, 0.8, 0.6), DARK, "wood"); _spot(Vector3(4.6, 0, -5.0), "lockers", "Open your locker"); _text("Lockers", Vector3(4.6, 2.5, -2.27), 0, 1.1, 0.2, Color(0.2, 0.2, 0.2))
	# the vault: steel walls, shelves with bundles
	for i in 6: var sx := -5.9 + (i % 3) * 2.6; var side := i / 3; var c := Vector3(sx, 0, -z + 0.35) if side == 0 else Vector3([-x + 0.4, -x + 0.4, 1.95][i - 3], 0, [-4.6, -3.4, -4.2][i - 3]); _shelf_cash(c, side == 1, i); _spot(c + (Vector3(0, 0, 0.75) if side == 0 else Vector3(0.75 if i < 5 else -0.75, 0, 0)), "cash", "Fill the bag", i)
	_vault = Node3D.new(); _vault.position = Vector3(-3.65, 0, -2.4); add_child(_vault); var b := MeshBuilder.new(); b.box("rail", Vector3(0.65, 1.06, 0), Vector3(1.26, 2.10, 0.26), Color(0.50, 0.52, 0.54), "fblrtd"); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.65, 1.15, 0.13)); b.lathe("rail", Vector3.ZERO, [Vector2(0.55, 0), Vector2(0.55, 0.05), Vector2(0.48, 0.09), Vector2(0.16, 0.09), Vector2(0.14, 0.16), Vector2(0, 0.16)], 36, Color(0.62, 0.64, 0.66))
	for i in 5: b.xf = Transform3D(Basis(Vector3.BACK, i * TAU / 5), Vector3(0.65, 1.15, 0.33)); b.box("rail", Vector3(0, 0.15, 0), Vector3(0.035, 0.30, 0.035), Color(0.85, 0.70, 0.35), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); _vault.add_child(m); _vstop = CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.3, 2.2, 0.3); _vstop.shape = bx; _vstop.position = Vector3(-3.0, 1.1, -2.4); _body.add_child(_vstop); _spot(Vector3(-3.0, 0, -1.6), "vaultdoor", "The vault door")
func _shelf_cash(c: Vector3, turned: bool, i: int) -> void:
	var s := Vector3(0.55, 0.04, 1.0) if turned else Vector3(1.7, 0.04, 0.55); _solid(c + Vector3(0, 0.9, 0), Vector3(s.x, 1.8, s.z))
	for k in 4: _b.box("rail", c + Vector3(0, 0.25 + k * 0.5, 0), s, Color(0.45, 0.47, 0.50), "fblrtd"); for q in 6: var u := (q + 0.5) / 6.0 - 0.5; _b.box("paint", c + Vector3(u * s.x * 0.9 if not turned else 0.0, 0.25 + k * 0.5 + 0.10, u * s.z * 0.9 if turned else 0.0), Vector3(0.20, 0.16, 0.13) if not turned else Vector3(0.3, 0.16, 0.12), [Color(0.62, 0.42, 0.52), Color(0.42, 0.55, 0.42), Color(0.72, 0.60, 0.36)][(q + k + i) % 3], "fblrt", true)
func swing_vault() -> void: if _vault: _vstop.set_deferred("disabled", true); var t := create_tween(); t.tween_property(_vault, "rotation:y", 1.9, 1.6).set_trans(Tween.TRANS_SINE)
