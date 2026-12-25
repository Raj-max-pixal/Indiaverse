class_name Colony extends Node3D
## A housing colony in the morning: a gate with a watchman, two blocks of flats, washing on the balconies, a small shrine under
## the tree. Milk, flowers, vegetables, a wet car, and newspapers that somebody has to throw. Everybody keeps own hours.
const PAPERS := 6
const PAY := 25                  # for each paper that lands on its balcony
const H := 3.0                   # height of a floor
const HALF := 7.0                # half the length of a block
const FRONT := 5.6               # how far the fronts stand from the middle of the lane
static var hands := false        # the next blow of the hand is a throw
var F: Fair
var s: Fair.Site
var cast: Array = []             # [person, from hour, to hour]
var took := 0                    # thousandths of a second to build it
var job := {}                    # {left, hit, done}
var _goal: Array = []            # balconies that wait for a paper: [place in the site, side]
var _mark: Array[MeshInstance3D] = []
var _pair: Array = []            # the mother and the child on the way to school
var _parked := false
var _hose: MeshInstance3D
var _washer: Interior.Person
var _milk: Interior.Person
var _leg := 0
var _wait := 4.0
var _fly: Array = []             # [paper, from, to, time, hits]
var _birds: Array = []           # [bird, home, height]
var _dog: Array = []
static func book() -> Dictionary: return GameState.more.get_or_add("colony", {"day": -1, "milk": -1, "wash": -1, "pray": -1, "papers": 0})
static func make(F_: Fair, s_: Fair.Site) -> void: var t := Time.get_ticks_msec(); var c := Colony.new(); c.F = F_; c.s = s_; c.name = "colony"; s_.add_child(c); c._build(); c.took = Time.get_ticks_msec() - t
func g(x: float, z: float) -> float: return F._y(s, x, z)

# --- walls and streets ---------------------------------------------------------------------------------------------
func _build() -> void:
	var b := MeshBuilder.new(); var rock := StaticBody3D.new(); rock.collision_layer = 16; rock.collision_mask = 0; s.add_child(rock)
	_block(b, rock, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-FRONT, _top(-FRONT), -3.0)), Color(0.60, 0.72, 0.60), 3)
	_block(b, rock, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(FRONT, _top(FRONT), -3.0)), Color(0.84, 0.64, 0.62), 8)
	_lane(b); _gate(b, rock); _shrine(b, rock); _washing(b); _cart(b, rock); _bench(b)
	F._mesh(s, b); var t := MeshInstance3D.new(); t.mesh = Props.mesh("neem"); t.position = Vector3(8.9, g(8.9, 7.6) - 0.1, 7.6); t.scale = Vector3.ONE * 0.95; s.add_child(t); _solid(rock, Vector3(8.9, g(8.9, 7.6) + 1.5, 7.6), Vector3(0.5, 3, 0.5))
	Around._play_ground(F, s, g(-5.2, 6.4) - 0.02)
	_people(); _spots(); _creatures()
func _top(x: float) -> float:
	var y := -INF; for z in [-10.0, -6.5, -3.0, 0.5, 4.0]: y = maxf(y, maxf(g(x, z), g(x * 1.9, z)))
	return y + 0.45
func _solid(rock: StaticBody3D, c: Vector3, k: Vector3, yaw := 0.0) -> void: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = k; q.shape = x; q.position = c; q.rotation.y = yaw; rock.add_child(q)
## One block of flats, built looking along +z and then turned to the lane.
func _block(b: MeshBuilder, rock: StaticBody3D, xf: Transform3D, col: Color, seed_: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_ + hash(World.P.id); b.xf = xf; var D := 5.4; var n := 5 if seed_ == 3 else 4; var top := n * H; var trim := Color(0.90, 0.87, 0.78); var iron := Color(0.16, 0.17, 0.18); var dirt := col.darkened(0.30)
	b.box("concrete", Vector3(0, -1.0, -D / 2), Vector3(HALF * 2 + 0.3, 2.0, D + 0.3), Color(0.52, 0.50, 0.47), "fblrt")
	for f in n:
		var y := f * H; var c := col.lightened(0.05 * (f % 2)); var low := c.darkened(0.10 + 0.05 * r.randf())
		for i in 5: var x0 := -HALF + i * HALF * 0.4; b.quad("plaster", Vector3(x0, y, 0), Vector3(x0 + HALF * 0.4, y, 0), Vector3(x0 + HALF * 0.4, y + H, 0), Vector3(x0, y + H, 0), c, low)
		b.quad("plaster", Vector3(-HALF, y, -D), Vector3(-HALF, y, 0), Vector3(-HALF, y + H, 0), Vector3(-HALF, y + H, -D), c, low); b.quad("plaster", Vector3(HALF, y, 0), Vector3(HALF, y, -D), Vector3(HALF, y + H, -D), Vector3(HALF, y + H, 0), c, low); b.quad("plaster", Vector3(HALF, y, -D), Vector3(-HALF, y, -D), Vector3(-HALF, y + H, -D), Vector3(HALF, y + H, -D), c, low)
		b.box("plaster", Vector3(0, y + H - 0.06, 0.05), Vector3(HALF * 2 + 0.16, 0.13, 0.14), trim, "fblrtd")
		for x in [-5.0, -2.35, 2.35, 5.0]:
			var out: bool = absf(x) > 4 and f > 0; _window(b, r, Vector3(x, y, 0), out, iron)
			if out: _balcony(b, r, Vector3(x, y, 0), col, iron)
		if f > 0: _window(b, r, Vector3(0, y - 0.9, 0), false, iron)      # the light of the stairs, half a floor lower
		for sx in [-1.0, 1.0]: for z in [-1.6, -3.7]: b.xf = xf * Transform3D(Basis(Vector3.UP, sx * PI / 2), Vector3(sx * HALF, 0, z)); _window(b, r, Vector3(0, y, 0), false, iron)
		b.xf = xf
	for i in 34: var x := r.randf_range(-6.6, 6.6); var w := r.randf_range(0.10, 0.40); var y1 := (r.randi() % n + 1) * H - 0.13; var l := r.randf_range(0.5, 2.0); b.quad("plaster", Vector3(x, y1 - l, 0.012), Vector3(x + w * 0.4, y1 - l, 0.012), Vector3(x + w, y1, 0.012), Vector3(x, y1, 0.012), dirt, col.darkened(0.12))      # where rain ran down
	b.box("concrete", Vector3(0, top + 0.03, -D / 2), Vector3(HALF * 2, 0.06, D), Color(0.55, 0.53, 0.50), "t"); for q in [[0, 0.05, HALF * 2, 0.14], [0, -D + 0.05, HALF * 2, 0.14], [-HALF + 0.07, -D / 2, 0.14, D], [HALF - 0.07, -D / 2, 0.14, D]]: b.box("plaster", Vector3(q[0], top + 0.45, q[1] - 0.07), Vector3(q[2], 0.9, q[3]), trim.darkened(0.12), "fblrt")
	for x in [-4.4, 3.2]: _tank(b, Vector3(x, top, -3.4), Color(0.07, 0.07, 0.08) if x < 0 else Color(0.86, 0.80, 0.30))
	b.box("plaster", Vector3(0, top + 1.2, -3.6), Vector3(2.6, 2.4, 2.4), col.lightened(0.1), "fblrt")
	for x in [-5.9, -1.9, 5.4]: _dish(b, Vector3(x, top + 0.9, -0.05), r.randf_range(-0.4, 0.4))
	# pipes down the wall, meters beside the door
	for x in [-3.62, 3.62]: b.box("paint", Vector3(x, top / 2, 0.10), Vector3(0.10, top, 0.10), Color(0.62, 0.62, 0.60) if x < 0 else Color(0.45, 0.24, 0.16), "flr"); for f in n: b.box("paint", Vector3(x, f * H + 1.2, 0.10), Vector3(0.15, 0.08, 0.15), Color(0.4, 0.4, 0.4), "flrtd")
	_entrance(b, xf, iron, col); var c0 := xf * Vector3(0, top / 2 - 1.0, -D / 2); _solid(rock, c0, Vector3(HALF * 2, top + 2.0, D), xf.basis.get_euler().y)
	b.xf = Transform3D()
func _entrance(b: MeshBuilder, xf: Transform3D, iron: Color, col: Color) -> void:
	b.box("wood", Vector3(0, 1.10, 0.03), Vector3(1.30, 2.20, 0.10), Color(0.22, 0.12, 0.07), "fblrt")
	for sx in [-0.31, 0.31]:
		for k in 3: b.box("wood", Vector3(sx, 0.42 + k * 0.68, 0.10), Vector3(0.44, 0.54, 0.035), Color(0.34, 0.19, 0.10), "flrtd"); b.box("wood", Vector3(sx, 0.42 + k * 0.68, 0.125), Vector3(0.24, 0.32, 0.03), Color(0.26, 0.14, 0.08), "flrtd")
	b.box("metal", Vector3(0.02, 1.12, 0.14), Vector3(0.34, 0.035, 0.035), Color(0.80, 0.80, 0.80), "fblrtd"); for sx in [-0.72, 0.72]: b.box("plaster", Vector3(sx, 1.15, 0.05), Vector3(0.14, 2.3, 0.12), Color(0.90, 0.87, 0.78), "flr")
	b.box("concrete", Vector3(0, 2.50, 0.55), Vector3(2.3, 0.12, 1.1), Color(0.80, 0.78, 0.70), "flrtd"); b.box("bulb", Vector3(0, 2.36, 0.10), Vector3(0.9, 0.05, 0.05), Color(1.0, 0.98, 0.90), "fblrd")
	for i in 6: b.box("paint", Vector3(1.10 + (i % 3) * 0.26, 1.30 + int(i / 3.0) * 0.34, 0.07), Vector3(0.21, 0.28, 0.12), Color(0.58, 0.60, 0.58), "flrtd"); b.box("glass", Vector3(1.10 + (i % 3) * 0.26, 1.34 + int(i / 3.0) * 0.34, 0.135), Vector3(0.12, 0.10, 0.01), Color(0.10, 0.12, 0.13), "f")
	b.box("flat", Vector3(0, 0.012, 0.62), Vector3(0.9, 0.024, 0.5), Color(0.40, 0.12, 0.10), "flrt")
	# steps down to the ground, however far that is here
	var o := xf * Vector3(0, 0, 1.6); var drop := maxf(0.45, -(g(o.x, o.z) - o.y)); var n := clampi(ceili(drop / 0.17), 2, 9); b.box("concrete", Vector3(0, -drop / 2 - 0.2, 0.5), Vector3(2.2, drop + 0.4, 1.0), Color(0.66, 0.63, 0.58), "flrt")
	for i in n: var up := drop * (n - 1 - i) / n; b.box("concrete", Vector3(0, -drop + up / 2 - 0.1, 1.0 + (i + 0.5) * 0.28), Vector3(1.9, up + 0.2, 0.28), Color(0.70, 0.67, 0.62).darkened(0.05 * (i % 2)), "flrt")
	for sx in [-0.98, 0.98]:
		b.box("rail", Vector3(sx, 0.86, 0.55), Vector3(0.04, 0.04, 0.85), Color(0.82, 0.84, 0.86), "fblrtd"); for z in [0.15, 0.95]: b.box("rail", Vector3(sx, 0.43, z), Vector3(0.04, 0.86, 0.04), Color(0.82, 0.84, 0.86), "fblr")
		b.lathe("gloss", Vector3(sx, 0.86, 0.95), [Vector2(0.02, 0), Vector2(0.075, 0.07), Vector2(0.02, 0.15), Vector2(0, 0.15)], 10, Color(0.88, 0.90, 0.92))
func _window(b: MeshBuilder, r: RandomNumberGenerator, p: Vector3, door: bool, iron: Color) -> void:
	var w := 0.95 if door else 1.15; var y0 := 0.05 if door else 0.95; var y1 := 2.25; var c := Vector3(p.x, p.y + (y0 + y1) / 2, 0); var h := y1 - y0; var lit := r.randf() < 0.16
	b.box("plaster", c + Vector3(0, 0, 0.02), Vector3(w + 0.16, h + 0.14, 0.05), Color(0.92, 0.90, 0.84), "flrt"); b.box("glass", c + Vector3(0, 0, 0.05), Vector3(w, h, 0.012), Color(0.95, 0.80, 0.52) if lit else Color(0.16, 0.20, 0.23), "f")
	if r.randf() < 0.55: b.box("cloth", c + Vector3(-w * 0.25 if r.randf() < 0.5 else w * 0.25, 0.02, 0.058), Vector3(w * 0.42, h * 0.94, 0.008), [Color(0.72, 0.30, 0.24), Color(0.86, 0.72, 0.42), Color(0.32, 0.46, 0.56), Color(0.80, 0.78, 0.70)][r.randi() % 4], "f")
	if door: return
	for i in 7: b.box("rail", c + Vector3(-w / 2 + (i + 0.5) * w / 7, 0, 0.11), Vector3(0.018, h, 0.018), iron, "flr")
	for k in 3: b.box("rail", c + Vector3(0, (k - 1) * h * 0.42, 0.11), Vector3(w, 0.022, 0.022), iron, "ftd")
	b.box("concrete", Vector3(p.x, p.y + y1 + 0.16, 0.24), Vector3(w + 0.4, 0.06, 0.48), Color(0.78, 0.74, 0.66), "flrtd")
	if r.randf() < 0.28:      # a cooler that drips
		b.box("paint", Vector3(p.x + 0.1, p.y + 0.50, 0.24), Vector3(0.78, 0.52, 0.32), Color(0.88, 0.88, 0.85), "flrtd"); for q in 5: b.box("flat", Vector3(p.x - 0.02, p.y + 0.33 + q * 0.085, 0.405), Vector3(0.44, 0.03, 0.01), Color(0.25, 0.26, 0.27), "f")
func _balcony(b: MeshBuilder, r: RandomNumberGenerator, p: Vector3, col: Color, iron: Color) -> void:
	var w := 2.5; b.box("concrete", p + Vector3(0, 0.02, 0.5), Vector3(w, 0.14, 1.0), col.lightened(0.14), "flrtd"); b.box("rail", p + Vector3(0, 1.0, 0.96), Vector3(w, 0.05, 0.05), iron, "fbtd"); for sx in [-w / 2, w / 2]: b.box("rail", p + Vector3(sx, 1.0, 0.5), Vector3(0.05, 0.05, 0.95), iron, "lrtd")
	for i in 14: b.box("rail", p + Vector3(-w / 2 + i * w / 13, 0.54, 0.96), Vector3(0.022, 0.92, 0.022), iron, "fblr")
	for sx in [-w / 2, w / 2]: for z in [0.2, 0.45, 0.7]: b.box("rail", p + Vector3(sx, 0.54, z), Vector3(0.022, 0.92, 0.022), iron, "fblr")
	var u := r.randf()
	if u < 0.62: _hang(b, r, p + Vector3(-w / 2 + 0.15, 1.95, 0.86), p + Vector3(w / 2 - 0.15, 1.95, 0.86), 5)
	if u > 0.4: for i in 3: var q := p + Vector3(-1.0 + i * 0.36, 0.09, 0.78); b.lathe("flat", q, [Vector2(0.08, 0), Vector2(0.12, 0.18), Vector2(0.10, 0.18)], 8, Color(0.62, 0.30, 0.18)); b.lathe("flat", q + Vector3.UP * 0.17, [Vector2(0.03, 0), Vector2(0.17, 0.14), Vector2(0.11, 0.34), Vector2(0, 0.42)], 7, Color(0.20, 0.42, 0.16).lightened(r.randf() * 0.15))
## Washing between two points; the cord sags, and nothing hangs perfectly straight.
func _hang(b: MeshBuilder, r: RandomNumberGenerator, a: Vector3, c: Vector3, n: int) -> void:
	_wire(b, a, c, 0.08, 0.008, Color(0.75, 0.75, 0.72)); var d := (c - a).normalized(); var side := Vector3.UP.cross(d) * 0.02
	for i in n:
		var u := (i + 0.5 + r.randf_range(-0.18, 0.18)) / n; var o := a.lerp(c, u) + Vector3.DOWN * 0.08 * 4 * u * (1 - u); var w := r.randf_range(0.30, 0.62) * minf(1.0, a.distance_to(c) / n / 0.55); var h := r.randf_range(0.45, 1.05)
		var k: Color = [Color(0.90, 0.88, 0.84), Color(0.70, 0.14, 0.20), Color(0.16, 0.34, 0.60), Color(0.90, 0.66, 0.16), Color(0.24, 0.50, 0.36), Color(0.56, 0.26, 0.52), Color(0.94, 0.52, 0.42)][r.randi() % 7]; var l := o - d * w / 2; var e := o + d * w / 2; var f := side * r.randf_range(1.0, 4.0); var dn := Vector3.DOWN * h
		b.quad("cloth", l + dn + f, e + dn + f * 0.4, e, l, k, k.darkened(0.12)); b.quad("cloth", e + dn + f * 0.4, l + dn + f, l, e, k.darkened(0.22), k.darkened(0.3))
func _wire(b: MeshBuilder, a: Vector3, c: Vector3, sag: float, w: float, col: Color) -> void:
	var n := 8; var q := a; var keep := b.xf
	for i in n:
		var u := float(i + 1) / n; var p := a.lerp(c, u) + Vector3.DOWN * sag * 4 * u * (1 - u); var d := p - q; if d.length() < 0.001: continue
		b.xf = keep * Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT), (p + q) / 2); b.box("flat", Vector3.ZERO, Vector3(w, w, d.length()), col, "lrtd"); q = p
	b.xf = keep
func _tank(b: MeshBuilder, p: Vector3, c: Color) -> void: b.box("concrete", p + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.4), Color(0.6, 0.58, 0.54), "fblrt"); b.lathe("paint", p + Vector3(0, 0.5, 0), [Vector2(0.62, 0), Vector2(0.65, 0.1), Vector2(0.62, 0.4), Vector2(0.65, 0.5), Vector2(0.62, 0.9), Vector2(0.60, 1.1), Vector2(0.24, 1.35), Vector2(0.24, 1.42), Vector2(0, 1.42)], 14, c)
func _dish(b: MeshBuilder, p: Vector3, yaw: float) -> void:
	var keep := b.xf; b.box("metal", p + Vector3(0, 0.2, 0), Vector3(0.05, 0.4, 0.05), Color(0.6, 0.6, 0.6), "fblr"); b.xf = keep * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.9), p + Vector3(0, 0.45, 0)); b.lathe("paint", Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.20, 0.03), Vector2(0.38, 0.12), Vector2(0.37, 0.13), Vector2(0.19, 0.045), Vector2(0, 0.015)], 16, Color(0.84, 0.84, 0.82)); b.box("metal", Vector3(0, 0.26, 0.1), Vector3(0.03, 0.03, 0.5), Color(0.5, 0.5, 0.5), "fblrtd"); b.xf = keep
func _lane(b: MeshBuilder) -> void:
	var W := 2.5; var z := -10.5; var r := RandomNumberGenerator.new(); r.seed = 5
	while z < 13.9:
		var z1 := minf(z + 0.7, 14.0)
		for i in 5: var x0 := -W + i * W * 0.4; var x1 := x0 + W * 0.4; b.quad("asphalt", Vector3(x0, g(x0, z1) + 0.07, z1), Vector3(x1, g(x1, z1) + 0.07, z1), Vector3(x1, g(x1, z) + 0.07, z), Vector3(x0, g(x0, z) + 0.07, z), Color(0.44, 0.43, 0.42))
		for sx in [-1.0, 1.0]: b.box("concrete", Vector3(sx * (W + 0.09), (g(sx * W, z) + g(sx * W, z1)) / 2 + 0.07, (z + z1) / 2), Vector3(0.18, 0.30, z1 - z), Color(0.12, 0.12, 0.12) if int(roundf((z + 10.5) / 0.7)) % 2 else Color(0.90, 0.89, 0.85), "fblrt")
		z = z1
	for i in 150:      # leaves and petals that nobody has swept yet
		var x := r.randf_range(-4.6, 7.5); var q := r.randf_range(-9.0, 12.0) if absf(x) < 4.2 else r.randf_range(5.0, 11.0); var a := r.randf() * TAU; var k := 0.022 + 0.026 * r.randf(); var y := g(x, q) + (0.085 if absf(x) < W else 0.03); var u := Vector3(cos(a), 0, sin(a)) * k; var v := Vector3(-sin(a), 0, cos(a)) * k * 0.6
		b.quad("flat", Vector3(x, y, q) - u + v, Vector3(x, y + 0.012, q) + u + v, Vector3(x, y, q) + u - v, Vector3(x, y + 0.01, q) - u - v, [Color(0.55, 0.38, 0.14), Color(0.42, 0.26, 0.12), Color(0.66, 0.54, 0.18), Color(0.70, 0.40, 0.42)][r.randi() % 4])
	for sx in [-1.0, 1.0]:      # beds with a low wall before the fronts
		for q in [[-8.2, 2.6], [0.6, 1.6]]:
			var cx: float = sx * 3.95; var cz: float = q[0] + (0.0 if sx > 0 else 0.0); var y := g(cx, cz); b.box("brick", Vector3(cx, y + 0.17, cz), Vector3(0.9, 0.42, q[1]), Color(0.62, 0.34, 0.25), "fblr"); b.box("ground", Vector3(cx, y + 0.33, cz), Vector3(0.74, 0.04, q[1] - 0.16), Color(0.30, 0.22, 0.15), "t")
			for i in 5: var p := Vector3(cx + r.randf_range(-0.2, 0.2), y + 0.33, cz + (i - 2) * q[1] * 0.18); b.lathe("flat", p, [Vector2(0.03, 0), Vector2(0.22, 0.16), Vector2(0.17, 0.42), Vector2(0, 0.55)], 7, Color(0.18, 0.40, 0.15).lightened(0.12 * r.randf())); for k in 3: b.box("flat", p + Vector3(cos(k * 2.1) * 0.15, 0.42, sin(k * 2.1) * 0.15), Vector3(0.07, 0.07, 0.07), [Color(0.92, 0.24, 0.30), Color(0.96, 0.74, 0.14), Color(0.94, 0.90, 0.92)][i % 3], "fblrt")
func _gate(b: MeshBuilder, rock: StaticBody3D) -> void:
	var z := 13.0; var iron := Color(0.07, 0.07, 0.08)
	for sx in [-1.0, 1.0]:
		var x: float = sx * 3.0; var y := g(x, z); b.box("plaster", Vector3(x, y + 1.25, z), Vector3(0.62, 2.7, 0.62), Color(0.78, 0.66, 0.52), "fblr"); b.box("concrete", Vector3(x, y + 2.66, z), Vector3(0.80, 0.14, 0.80), Color(0.88, 0.84, 0.76), "fblrtd"); b.lathe("bulb", Vector3(x, y + 2.73, z), [Vector2(0.07, 0), Vector2(0.17, 0.12), Vector2(0.17, 0.24), Vector2(0, 0.36)], 12, Color(1.0, 0.94, 0.78)); _solid(rock, Vector3(x, y + 1.3, z), Vector3(0.62, 2.6, 0.62))
		b.box("flat", Vector3(x, y + 1.55, z + 0.315), Vector3(0.42, 0.55, 0.01), Color(0.94, 0.92, 0.84), "f"); for i in 5: b.box("flat", Vector3(x, y + 1.74 - i * 0.09, z + 0.323), Vector3(0.30 - 0.06 * (i % 2), 0.025, 0.004), Color(0.70, 0.12, 0.10) if i == 0 else Color(0.25, 0.25, 0.28), "f")
		# a wing of the gate stands open
		for i in 9: var q := Vector3(sx * 2.62, y + 0.95, z - 0.45 - i * 0.24); b.box("rail", q, Vector3(0.03, 1.75, 0.03), iron, "fblr"); b.lathe("rail", q + Vector3(0, 0.87, 0), [Vector2(0.03, 0), Vector2(0, 0.14)], 4, Color(0.78, 0.62, 0.20))
		for h in [0.22, 1.0, 1.62]: b.box("rail", Vector3(sx * 2.62, y + h, z - 1.4), Vector3(0.045, 0.06, 2.1), iron, "fblrtd")
	var yb := maxf(g(-3, z), g(3, z)) + 3.05; b.xf = Transform3D(Basis(), Vector3(0, yb, z)); b.box("rail", Vector3(0, -0.24, 0), Vector3(6.0, 0.05, 0.05), iron, "fblrtd"); b.box("signpaint", Vector3(0, 0.12, 0), Vector3(4.6, 0.62, 0.07), Color(0.46, 0.08, 0.09), "fblrtd"); b.xf = Transform3D()
	var l := Label3D.new(); l.text = "%s Nagar Residents' Colony" % ["Lakshmi", "Malligai", "Gandhi", "Bharathi", "Shanthi"][absi(hash(World.P.id)) % 5]; l.font = Style.font(false, 700); l.font_size = 64; l.pixel_size = 0.0042; l.position = Vector3(0, yb + 0.12, z + 0.045); l.outline_size = 0; l.double_sided = false; l.modulate = Color(1.0, 0.92, 0.66); l.visibility_range_end = 70; s.add_child(l)
	# the watchman's cabin
	var c := Vector3(4.7, g(4.7, 11.2), 11.2); b.box("paint", c + Vector3(0, 0.55, 0), Vector3(1.5, 1.3, 1.5), Color(0.30, 0.48, 0.62), "fblr"); for q in [[-0.7, -0.7], [0.7, -0.7], [-0.7, 0.7], [0.7, 0.7]]: b.box("paint", c + Vector3(q[0], 1.6, q[1]), Vector3(0.1, 1.0, 0.1), Color(0.90, 0.90, 0.86), "fblr")
	b.box("glass", c + Vector3(0, 1.6, 0.71), Vector3(1.3, 0.85, 0.02), Color(0.20, 0.26, 0.30), "f"); b.box("glass", c + Vector3(0, 1.6, -0.71), Vector3(1.3, 0.85, 0.02), Color(0.20, 0.26, 0.30), "b"); b.box("metal", c + Vector3(0, 2.18, 0), Vector3(1.9, 0.1, 1.9), Color(0.72, 0.70, 0.64), "fblrtd"); b.lathe("bulb", c + Vector3(-0.75, 2.23, 0.75), [Vector2(0.05, 0), Vector2(0.13, 0.10), Vector2(0, 0.26)], 10, Color(1.0, 0.95, 0.8)); _dish(b, c + Vector3(0.3, 2.22, -0.2), 0.5); _solid(rock, c + Vector3(0, 1.1, 0), Vector3(1.5, 2.4, 1.5))
func _shrine(b: MeshBuilder, rock: StaticBody3D) -> void:
	var o := Vector3(6.3, g(6.3, 7.6), 7.6); var red := Color(0.50, 0.17, 0.12); var gold := Color(0.93, 0.70, 0.20); b.box("concrete", o + Vector3(0, 0.12, 0), Vector3(2.5, 0.5, 2.5), Color(0.60, 0.26, 0.20), "fblrt")
	for q in [[-0.72, 0, 0.16, 1.5], [0.72, 0, 0.16, 1.5]]: b.box("plaster", o + Vector3(q[0], 1.22, q[1]), Vector3(q[2], 1.7, q[3]), red, "fblr")
	b.box("plaster", o + Vector3(0, 1.22, -0.70), Vector3(1.4, 1.7, 0.12), Color(0.42, 0.06, 0.05), "fb"); b.box("plaster", o + Vector3(0, 2.16, 0), Vector3(1.9, 0.2, 1.8), red.lightened(0.12), "fblrtd"); b.box("paint", o + Vector3(0, 2.32, 0), Vector3(1.6, 0.14, 1.5), gold, "fblrt")
	b.lathe("gloss", o + Vector3(0, 2.38, 0), [Vector2(0.66, 0), Vector2(0.74, 0.18), Vector2(0.62, 0.46), Vector2(0.30, 0.74), Vector2(0.10, 0.86), Vector2(0.14, 0.94), Vector2(0.04, 1.06), Vector2(0, 1.24)], 20, gold)
	b.box("bulb", o + Vector3(0, 1.9, -0.60), Vector3(1.1, 0.05, 0.05), Color(1.0, 0.16, 0.08), "fblrd")      # the red light inside
	b.lathe("gloss", o + Vector3(0, 0.40, -0.35), [Vector2(0.30, 0), Vector2(0.34, 0.16), Vector2(0.24, 0.40), Vector2(0.17, 0.56), Vector2(0.19, 0.74), Vector2(0.10, 0.92), Vector2(0, 0.96)], 14, Color(0.12, 0.11, 0.12)); for i in 14: var a := -PI * 0.1 + i * PI * 1.2 / 13; b.lathe("cloth", o + Vector3(cos(a) * 0.30, 0.86 - 0.16 * sin(a), -0.12), [Vector2(0, 0), Vector2(0.045, 0.03), Vector2(0, 0.075)], 5, [Color(0.96, 0.56, 0.06), Color(0.97, 0.93, 0.86)][i % 2])
	for sx in [-0.45, 0.45]: b.lathe("metal", o + Vector3(sx, 0.38, 0.45), [Vector2(0.09, 0), Vector2(0.03, 0.05), Vector2(0.03, 0.26), Vector2(0.09, 0.31)], 8, gold); b.lathe("bulb", o + Vector3(sx, 0.70, 0.45), [Vector2(0.018, 0), Vector2(0, 0.07)], 5, Color(1.0, 0.72, 0.25))
	for i in 11: var u := i / 10.0; b.lathe("cloth", o + Vector3(lerpf(-0.8, 0.8, u), 2.03 - 0.10 * sin(u * PI), 0.82), [Vector2(0, 0), Vector2(0.05, 0.035), Vector2(0, 0.08)], 5, [Color(0.96, 0.54, 0.05), Color(0.16, 0.44, 0.14)][i % 2])
	for k in [[0.24, 0], [0.38, 0.05]]: b.box("flat", o + Vector3(1.0 - k[0], 0.40, 1.02 + k[1]), Vector3(0.09, 0.05, 0.24), Color(0.28, 0.16, 0.09), "fblrt")
	_solid(rock, o + Vector3(0, 1.2, -0.1), Vector3(1.7, 2.4, 1.6)); _solid(rock, o + Vector3(0, 0.1, 0), Vector3(2.5, 0.52, 2.5))
func _washing(b: MeshBuilder) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 21; var yl := _top(-FRONT); var yr := _top(FRONT)
	_hang(b, r, Vector3(-FRONT + 0.1, yl + 5.2, -9.4), Vector3(FRONT - 0.1, yr + 5.4, -9.0), 11); _hang(b, r, Vector3(-FRONT + 0.1, yl + 8.3, -3.0), Vector3(FRONT - 0.1, yr + 8.0, -3.4), 9)
	for i in 6: _wire(b, Vector3(-FRONT, yl + 6.0 + i * 0.32, 3.2 - i * 0.7), Vector3(FRONT, yr + 6.3 + (i * 7 % 5) * 0.3, 2.6 - (i * 3 % 5) * 0.8), 0.35 + 0.12 * (i % 3), 0.022, Color(0.05, 0.05, 0.06))
func _cart(b: MeshBuilder, rock: StaticBody3D) -> void:
	var o := Vector3(-3.6, g(-3.6, 9.6), 9.6); for sx in [-0.75, 0.75]: for sz in [-0.45, 0.45]: b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), o + Vector3(sx, 0.30, sz)); b.lathe("flat", Vector3(0, -0.02, 0), [Vector2(0.30, 0), Vector2(0.30, 0.04), Vector2(0.24, 0.04)], 16, Color(0.08, 0.08, 0.08)); b.lathe("flat", Vector3(0, 0.0, 0), [Vector2(0.05, 0), Vector2(0.05, 0.05), Vector2(0, 0.05)], 8, Color(0.6, 0.2, 0.1))
	b.xf = Transform3D(); b.box("wood", o + Vector3(0, 0.72, 0), Vector3(2.1, 0.08, 1.15), Color(0.46, 0.30, 0.17), "fblrtd"); for sz in [-0.56, 0.56]: b.box("wood", o + Vector3(0, 0.82, sz), Vector3(2.1, 0.16, 0.05), Color(0.20, 0.46, 0.34), "fblrt")
	for sx in [-0.85, 0.85]: for sz in [-0.45, 0.45]: b.box("wood", o + Vector3(sx, 0.38, sz), Vector3(0.07, 0.65, 0.07), Color(0.40, 0.26, 0.15), "fblr")
	for i in 5: b.lathe("gloss", o + Vector3(-0.78 + (i % 3) * 0.32, 0.76 + (0.22 if i > 2 else 0.0), -0.2 + (i % 2) * 0.36), [Vector2(0, 0), Vector2(0.13, 0.04), Vector2(0.17, 0.15), Vector2(0.13, 0.26), Vector2(0, 0.30)], 12, Color(0.10, 0.30, 0.12).lightened(0.10 * (i % 2)))
	for i in 5: b.lathe("flat", o + Vector3(0.18 + (i % 3) * 0.24, 0.76, -0.28 + int(i / 3.0) * 0.26), [Vector2(0, 0), Vector2(0.11, 0.03), Vector2(0.13, 0.11), Vector2(0.09, 0.19), Vector2(0, 0.21)], 9, Color(0.62, 0.78, 0.44))
	for i in 26: b.lathe("gloss", o + Vector3(0.12 + (i % 9) * 0.095, 0.76 + 0.06 * int(i / 18.0), 0.22 + (int(i / 9.0) % 2) * 0.11 + 0.03 * (i % 2)), [Vector2(0, 0), Vector2(0.045, 0.02), Vector2(0.05, 0.05), Vector2(0, 0.095)], 7, Color(0.86, 0.12, 0.10) if i % 9 < 4 else Color(0.96, 0.76, 0.16))
	_solid(rock, o + Vector3(0, 0.6, 0), Vector3(2.1, 1.2, 1.15))
func _bench(b: MeshBuilder) -> void:
	var o := Vector3(3.9, g(3.9, 4.4), 4.7); for k in 3: b.box("wood", o + Vector3(-0.15 + k * 0.15, 0.44, 0), Vector3(0.13, 0.04, 2.8), Color(0.44, 0.27, 0.15), "fblrtd")
	for z in [-1.2, 0.0, 1.2]: b.box("concrete", o + Vector3(0, 0.21, z), Vector3(0.36, 0.44, 0.14), Color(0.70, 0.68, 0.63), "fblr")
	for i in 4:      # plates of flowers before their feet
		var p := Vector3(3.0, g(3.0, 3.6 + i * 0.75) + 0.02, 3.6 + i * 0.75); b.lathe("metal", p, [Vector2(0, 0.01), Vector2(0.20, 0.01), Vector2(0.25, 0.06), Vector2(0.24, 0.06)], 14, Color(0.74, 0.62, 0.34)); for k in 16: var a := k * 2.4; var d := 0.045 * sqrt(float(k)); b.lathe("cloth", p + Vector3(cos(a) * d, 0.05 + 0.05 * (1.0 - d / 0.2), sin(a) * d), [Vector2(0, 0), Vector2(0.04, 0.025), Vector2(0, 0.06)], 5, [Color(0.97, 0.56, 0.05), Color(0.97, 0.95, 0.90), Color(0.86, 0.14, 0.28), Color(0.97, 0.82, 0.16)][i])
	var q := Vector3(2.95, g(2.95, 2.7), 2.75); b.lathe("wood", q, [Vector2(0.20, 0), Vector2(0.28, 0.20), Vector2(0.26, 0.20)], 12, Color(0.60, 0.44, 0.22)); for i in 9: b.lathe("gloss", q + Vector3(0.13 * cos(i * 2.4), 0.14, 0.13 * sin(i * 2.4)), [Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.05, 0.07), Vector2(0, 0.10)], 7, [Color(0.95, 0.72, 0.16), Color(0.80, 0.14, 0.12)][i % 2])
	var t := Vector3(-3.5, g(-3.5, 2.6), 2.6); b.lathe("paint", t, [Vector2(0.17, 0), Vector2(0.13, 0.30), Vector2(0.16, 0.34), Vector2(0, 0.34)], 10, Color(0.10, 0.36, 0.72))      # the blue stool

# --- people --------------------------------------------------------------------------------------------------------
func _who(x: float, z: float, yaw: float, look: String, act: String, from: float, to: float, sit := 0.0, tint := {}, held := "") -> Interior.Person:
	var q := F._man(s, x, z, yaw, look, act, sit, tint); s.folk.erase(q); cast.append([q, from, to]); if held != "": q.rig.hold.call_deferred(held)
	return q
func _people() -> void:
	var w := _who(3.6, 12.2, 0.4, "man_work", "fold", 0, 24, 0, {"top": Color(0.62, 0.76, 0.90), "bottom": Color(0.14, 0.16, 0.26)}); F._voice(s, w, "Good morning! Newspaper, milk or visitor?|Please, not so fast inside the gate.|The lift is under repair. There is no lift.|Write your name in the book. The pen is on the string.")
	var silk := [Color(0.62, 0.06, 0.22), Color(0.05, 0.36, 0.34), Color(0.80, 0.46, 0.05), Color(0.30, 0.10, 0.44)]
	for i in 4: var q := _who(3.9, 3.7 + i * 0.68, -PI / 2, "woman_elder" if i == 2 else "woman_sari", "talk" if i % 2 else "hold", 5.5, 11, 1.0, {"top": silk[i].darkened(0.2), "bottom": silk[i], "accent": Color(0.92, 0.72, 0.24)}); q.player = null
	_who(2.3, 4.5, PI / 2, "man_veshti", "pray", 6, 9.5)
	_washer = _who(-1.2, -5.0, -PI / 2, "man_work", "hold", 6, 10, 0, {"top": Color(0.10, 0.24, 0.52), "bottom": Color(0.09, 0.20, 0.44)})
	_who(-3.6, 10.7, 0.0, "man_lungi", "point", 6, 12)
	_who(1.2, 9.0, -0.8, "woman_kurta", "sweep", 5.5, 9.5, 0, {}, "broom")
	var old := _who(-3.5, 2.6, PI / 2, "woman_elder", "", 6, 20, 1.0); old.player = null; old.drop = 0.44
	_milk = _who(1.4, 11.0, PI, "man_shirt", "", 5.5, 9, 0, {"top": Color(0.18, 0.36, 0.72)}, "bucket")
	_who(-3.9, -5.4, PI / 2, "man_shirt", "watch", 6.5, 9.5, 0, {"top": Color(0.30, 0.55, 0.34)}); _who(-1.0, 6.0, 2.0, "man_tee", "stretch", 5.5, 8); _who(0.4, 7.2, -2.0, "woman_tee", "stretch", 5.5, 8)
	_who(2.0, 7.4, 1.0, "man_shirt", "talk", 16, 21); _who(2.9, 8.0, -2.4, "man_formal", "laugh", 16, 21); _who(-3.0, 7.2, -0.8, "woman_kurta", "talk", 16, 19.5)
	var mum := _who(0.6, -8.0, 0.0, "woman_sari", "", 7.3, 9, 0, {"top": Color(0.34, 0.12, 0.42), "bottom": Color(0.46, 0.18, 0.56), "accent": Color(0.86, 0.70, 0.30)}); var kid := _who(1.2, -8.0, 0.0, "man_tee", "", 7.3, 9, 0, {"kid": true, "top": Kids.SHIRT, "bottom": Kids.SKIRT[0]}, "bags"); Kin.small(kid.rig, 0.68); for q in [mum, kid]: q.player = null; q.pace = 0.95
	_pair = [mum, kid]
	# a hose from the tap to the hand, and what comes out of it
	var b := MeshBuilder.new(); var a := Vector3(-4.9, _top(-FRONT) + 0.3, -7.6); var P := [a, Vector3(-4.6, g(-4.6, -7.6) + 0.06, -7.4), Vector3(-3.2, g(-3.2, -7.2) + 0.06, -7.3), Vector3(-1.6, g(-1.6, -6.6) + 0.12, -6.6), Vector3(-1.1, g(-1.1, -5.4) + 0.12, -5.6), Vector3(-1.45, g(-1.2, -5) + 1.05, -5.15)]
	for i in P.size() - 1: _wire(b, P[i], P[i + 1], 0.0, 0.035, Color(0.70, 0.86, 0.14))
	WaterFx.jet(b, P[-1], Vector3(-3.4, 1.0, 0.4), 0.42, 0.03, 0.16, false, true); _hose = WaterFx.node(b, 40.0); s.add_child(_hose)
func _creatures() -> void:
	F._beast(s, "dog", -2.0, 3.6, 0.6, 0.6, 1); s.beasts.back()[0].act = "lie"; s.beasts.back()[4] = 40.0
	for i in 7:
		var n := Node3D.new(); var b := MeshBuilder.new(); b.lathe("flat", Vector3(0, 0.05, 0), [Vector2(0, 0), Vector2(0.055, 0.03), Vector2(0.06, 0.08), Vector2(0.03, 0.14), Vector2(0.032, 0.17), Vector2(0, 0.20)], 9, Color(0.46, 0.49, 0.55).darkened(0.1 * (i % 3)), Color(0.18, 0.34, 0.30)); b.box("flat", Vector3(0, 0.10, -0.10), Vector3(0.06, 0.015, 0.13), Color(0.24, 0.26, 0.30), "fblrtd"); b.box("flat", Vector3(0, 0.215, 0.035), Vector3(0.012, 0.012, 0.04), Color(0.3, 0.28, 0.26), "fblrtd"); for sx in [-0.02, 0.02]: b.box("flat", Vector3(sx, 0.03, 0), Vector3(0.008, 0.06, 0.008), Color(0.75, 0.28, 0.24), "fblr")
		var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 45; n.add_child(m); var h := Vector3(-0.6 + 0.5 * cos(i * 2.4) * sqrt(float(i)), 0, 1.0 + 0.5 * sin(i * 2.4) * sqrt(float(i))); h.y = g(h.x, h.z) + 0.07; n.position = h; n.rotation.y = i * 1.7; s.add_child(n); _birds.append([n, h, 0.0])

# --- things to do --------------------------------------------------------------------------------------------------
func _spots() -> void:
	F._spot(s, 2.2, 11.4, "Work for the watchman", papers); F._spot(s, 2.6, 5.3, "Flowers from the bench", flowers); F._spot(s, -3.4, 11.0, "Fruit and vegetables", fruit); F._spot(s, 6.3, 9.4, "Take off your shoes and pray", pray); F._spot(s, -0.9, -3.6, "Help to wash the car", wash)
	F._spot(s, 1.4, 10.2, "Buy milk · ₹30", milk)
	for q in [[-FRONT, -8.0, 1], [FRONT, -8.0, 1], [-FRONT, 2.0, 1], [FRONT, 2.0, 1], [-FRONT, -8.0, 2], [FRONT, 2.0, 2]]:
		var sx: float = signf(q[0]); var at := Vector3(q[0] - sx * 0.5, _top(q[0]) + q[2] * H + 0.6, q[1]); _goal.append([at, false]); var m := MeshInstance3D.new(); var b := MeshBuilder.new(); for k in 2: b.lathe("bulb", Vector3(0, -0.22 + k * 0.22, 0), [Vector2(0, 0), Vector2(0.17, 0.22)] if k == 0 else [Vector2(0.17, 0), Vector2(0, 0.22)], 4, Color(1.0, 0.80, 0.10))
		m.mesh = b.commit(); m.position = at + Vector3(-sx * 0.35, 1.0, 0); m.hide(); s.add_child(m); _mark.append(m)
func _open(from: float, to: float, who: String) -> bool:
	var h := GameState.hour; if h >= from and h < to: return true
	GameState.toast.emit(who, "Only in the morning, from %d to %d." % [int(from), int(to)]); return false
func flowers() -> void:
	if not _open(5.5, 11, "The bench is empty"): return
	var L: Life = F.main.life; L.ask("Four sisters-in-law", "Fresh from the garden, tied this morning. She counts in her head, I count on my fingers. We never agree.", [["Jasmine string · ₹30", _sell.bind("jasmine", 30)], ["Marigold garland · ₹80", _sell.bind("marigold", 80)], ["Help them to tie", _tie], ["Not today", L.close]])
func _sell(id: String, p: int) -> void:
	var L: Life = F.main.life; L.close(); if L.pay(p, Goods.info(id).n): Goods.give(id); GameState.toast.emit(Goods.info(id).n, "It is in your bag.")
func _tie() -> void:
	var L: Life = F.main.life; L.close(); if int(book().get("tie", -1)) == GameState.day: GameState.toast.emit("All tied", "The basket is empty. Come tomorrow."); return
	L._do("type", 4.0, func(): book()["tie"] = GameState.day; Goods.give("jasmine"); Deeds.add(1); GameState.toast.emit("One string is yours", "Knot, flower, knot. \"The new one has good fingers,\" says the oldest."))
func fruit() -> void:
	if not _open(6, 12, "The cart has moved on"): return
	var L: Life = F.main.life; L.ask("Fruit seller", "Watermelon, cabbage, apples! Knock on it. Do you hear? That is the sound of sugar.", [["Fruit basket · ₹160", _sell.bind("fruit", 160)], ["Bananas · ₹40", _sell.bind("banana", 40)], ["A slice of melon · ₹20", _melon], ["Not today", L.close]])
func _melon() -> void:
	var L: Life = F.main.life; L.close(); if not L.pay(20, "Slice of melon"): return
	L._do("eat", 2.2, func(): F.main.living.drink(0.35); GameState.energy = minf(1, GameState.energy + 0.08); GameState.toast.emit("Cold and sweet", "The seeds go as far as you can manage."))
func milk() -> void:
	if not _open(5.5, 9, "The milkman has gone"): return
	if int(book().milk) == GameState.day: GameState.toast.emit("Milkman", "\"One litre for one house. The cow is not a factory.\""); return
	if F.main.life.pay(30, "Milk"): book()["milk"] = GameState.day; Sfx.play("splash", -14); Goods.give("bread"); GameState.toast.emit("Fresh milk", "He adds bread and eggs from the second can, as always.")
func pray() -> void:
	var P: Player = F.main.player; var first: bool = int(book().pray) != GameState.day; book()["pray"] = GameState.day
	F.main.life._do("pray", 4.0, func(): Sfx.play("bell", -8); GameState.toast.emit("A quiet minute", "Bare feet on warm stone. The lamp does not move."); if first: GameState.energy = minf(1, GameState.energy + 0.05); GameState.health = minf(100, GameState.health + 4), Vector3.INF, atan2(s.global_position.x + 6.3 - P.global_position.x, s.global_position.z + 7.6 - P.global_position.z))
func wash() -> void:
	if not _open(6, 10, "The car is dry"): return
	if int(book().wash) == GameState.day: GameState.toast.emit("It shines already", "He polishes the number plate once more."); return
	F.main.life._do("sweep", 5.0, func(): book()["wash"] = GameState.day; GameState.coins += 60; F.main.life.note("Car wash", 60); Sfx.play("splash", -8); GameState.toast.emit("Clean · ₹60", "He holds the hose a little too high. Now you are washed as well."))
## The newspapers: stand below a balcony, look at it, and throw. Who looks elsewhere hits something else.
func papers() -> void:
	var L: Life = F.main.life; if not job.is_empty(): L.ask("Watchman", "%d papers are left. Look at the balcony with the yellow mark, not at the woman on it!" % int(job.left), [["I am on it", L.close]]); return
	if not _open(5, 10, "Watchman"): return
	if int(book().day) == GameState.day: L.ask("Watchman", "All papers are up. Tomorrow at six again?", [["Tomorrow", L.close]]); return
	L.ask("Watchman", "The paper boy has an exam today. Six balconies, six papers. ₹%d for each one that lands, and nothing for windows." % PAY, [["Give me the papers", start], ["Another time", L.close]])
func start() -> void:
	F.main.life.close(); job = {"left": PAPERS, "hit": 0}; for q in _goal: q[1] = false
	GameState.toast.emit("Six newspapers", "Go near a yellow mark, look up at it, and press the left mouse button.")
## True when the throw was taken as a paper.
func throw() -> bool:
	if job.is_empty() or int(job.left) <= 0: return false
	var P: Player = F.main.player; if P.vehicle: return false
	var cam: Camera3D = P.get_viewport().get_camera_3d(); var from := P.global_position + Vector3.UP * 1.5; var f := -cam.global_basis.z; var best := -1; var ba := INF
	for i in _goal.size():
		if _goal[i][1]: continue
		var d: Vector3 = s.to_global(_goal[i][0]) - cam.global_position; var a := f.angle_to(d); if a < ba: ba = a; best = i
	if best < 0: return false
	var to := s.to_global(_goal[best][0]); var far := Vector2(to.x - from.x, to.z - from.z).length(); if far > 16: GameState.toast.emit("Too far", "Not even the paper boy can do that."); return true
	var hit := ba < 0.16; if not hit: to = from + f * 9.0; to.y = maxf(to.y, World.ground(to) + 0.1)
	job.left = int(job.left) - 1; var m := MeshInstance3D.new(); var b := MeshBuilder.new(); b.box("flat", Vector3.ZERO, Vector3(0.30, 0.05, 0.10), Color(0.88, 0.87, 0.82), "fblrtd"); b.box("flat", Vector3.ZERO, Vector3(0.03, 0.054, 0.104), Color(0.7, 0.15, 0.12), "fblrtd"); m.mesh = b.commit(); add_child(m); m.global_position = from; _fly.append([m, from, to, 0.0, best if hit else -1]); Sfx.play("swing", -10); P.rig.act = "cast"; get_tree().create_timer(0.5, false).timeout.connect(func(): if P.rig.act == "cast": P.rig.act = "")
	return true
func _landed(k: int) -> void:
	if job.is_empty(): return
	if k >= 0: _goal[k][1] = true; job.hit = int(job.hit) + 1; Sfx.play("coin", -10); GameState.toast.emit("On the balcony!", "%d papers left." % int(job.left) if job.left > 0 else "That was the last one.")
	else: Sfx.play("hit", -14); GameState.toast.emit("Not a balcony", ["\"My flower pot!\"", "\"Who throws the news at my window?\"", "A dog reads the front page now."][randi() % 3])
	if int(job.left) > 0 or not _fly.is_empty(): return
	var n := int(job.hit); job = {}; book()["day"] = GameState.day; book()["papers"] = int(book().papers) + n; var pay := n * PAY + (50 if n == PAPERS else 0); GameState.coins += pay; F.main.life.note("Newspapers", pay); GameState.count("papers"); if n == PAPERS: Deeds.add(1); Sfx.play("complete", -8)
	GameState.toast.emit("Papers done · ₹%d" % pay, "All six! The paper boy should be afraid." if n == PAPERS else "%d of %d. The rest will be read by goats." % [n, PAPERS])

# --- every frame ---------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	hands = false
	if not s.visible:
		if not job.is_empty(): job = {}; GameState.toast.emit("The papers", "You left. The watchman throws them himself.")
		return
	var P: Player = F.main.player; var p := s.to_local(P.global_position); var d := Vector2(p.x, p.z).length(); var h := GameState.hour; var near := d < 55 and not (Weather.rain > 0.5 and d > 25)
	for q in cast: var on: bool = near and h >= q[1] and h < q[2]; if q[0].visible != on: q[0].visible = on; q[0].set_process(on)
	_hose.visible = _washer.visible; if not _parked and d < 70: _parked = true; _park()
	for i in _mark.size(): _mark[i].visible = not job.is_empty() and not _goal[i][1]; _mark[i].rotation.y += dt * 2.0
	hands = not job.is_empty() and int(job.left) > 0 and P.vehicle == null and d < 24.0
	if hands and not F.main.life.asking() and GameInput.just("punch"): throw()
	for i in range(_fly.size() - 1, -1, -1):
		var q: Array = _fly[i]; q[3] += dt / 0.7; var u: float = minf(q[3], 1.0); q[0].global_position = q[1].lerp(q[2], u) + Vector3.UP * sin(u * PI) * 1.1; q[0].rotation = Vector3(u * 9.0, u * 5.0, 0); if u >= 1.0: q[0].rotation = Vector3.ZERO; _fly.remove_at(i); _landed(q[4])
	if near: _errands(dt); _pigeons(dt, p)
func _errands(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = randf_range(6.0, 10.0); _leg = (_leg + 1) % 4; if _milk.visible: _milk.pace = 1.1; _milk.go = _place([Vector2(1.4, 11.0), Vector2(1.5, 6.5), Vector2(1.7, -2.0), Vector2(-1.8, 1.0)][_leg])
	if _pair[0].visible and _pair[0].go == Vector3.INF:
		var back: bool = _pair[0].position.z > 12.0; for i in 2: var x := 0.4 + i * 0.62; _pair[i].position = _place(Vector2(x, -8.4)) if back else _pair[i].position; _pair[i].go = _place(Vector2(x, 12.6))
	for q in _pair + [_milk]: if q.go != Vector3.INF: q.position.y = g(q.position.x, q.position.z) + 0.07; q.go.y = q.position.y
func _place(q: Vector2) -> Vector3: return Vector3(q.x, g(q.x, q.y) + 0.07, q.y)
func _pigeons(dt: float, p: Vector3) -> void:
	for i in _birds.size():
		var q: Array = _birds[i]; var n: Node3D = q[0]; var scare := Vector2(p.x - q[1].x, p.z - q[1].z).length() < 3.2; var was: float = q[2]; q[2] = move_toward(q[2], 1.0 if scare else 0.0, dt * (0.9 if scare else 0.25)); var u: float = q[2]; var t := Time.get_ticks_msec() * 0.001 + i * 1.3
		if scare and was == 0.0 and i == 0: Sfx.at("swing", n.global_position, -14, 1.6)
		var out := Vector3(cos(i * 0.9 + 0.5) * 3.0, 6.5, -2.0 + sin(i * 0.9)) * smoothstep(0.0, 1.0, u); n.position = q[1] + out + (Vector3(0, 0, 0) if u > 0 else Vector3(sin(t * 0.21) * 0.35, 0, cos(t * 0.17) * 0.35)); n.rotation.x = (0.35 if fmod(t, 2.6) < 0.35 else 0.0) if u == 0.0 else -0.3; if u == 0.0: n.rotation.y = t * 0.2 + i
## The wet car, two scooters and the cycle of the milkman. The scooters may be taken; it is that kind of colony.
func _park() -> void:
	var M: Node = F.main; for q in [["hatch", -2.35, -5.0, 0.0, Color(0.92, 0.92, 0.90)], ["scooter", 3.1, -1.6, 1.2, Color(0.12, 0.30, 0.55)], ["scooter", 3.1, -3.0, 1.2, Color(0.60, 0.10, 0.12)], ["cycle", 2.2, 9.9, 0.3, Color(0.06, 0.06, 0.07)]]:
		var at := s.to_global(Vector3(q[1], g(q[1], q[2]) + 0.25, q[2])); if M.vehicles.any(func(v): return is_instance_valid(v) and v.global_position.distance_to(at) < 1.2): continue
		var v := Vehicle.make(q[0], Transform3D(Basis(Vector3.UP, q[3]), at), q[4]); M.add_child(v); M.vehicles.append(v)
		if q[0] == "cycle":      # two milk cans over the back wheel
			var b := MeshBuilder.new(); for sx in [-0.26, 0.26]: b.lathe("metal", Vector3(sx, 0.42, -0.55), [Vector2(0.14, 0), Vector2(0.15, 0.30), Vector2(0.08, 0.38), Vector2(0.09, 0.46), Vector2(0, 0.48)], 12, Color(0.80, 0.81, 0.82))
			var m := MeshInstance3D.new(); m.mesh = b.commit(); v.add_child(m)
