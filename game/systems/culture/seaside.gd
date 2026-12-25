class_name Seaside extends Node
## The long beach of a town by the sea: carts with sundal and hot bajji, balloon shooting, rings, a merry-go-round, a giant wheel, horses at the water, kites in the wind, families and couples on the sand.
## It looks for its place by itself, a little per frame, and builds when somebody comes near.
const WOODS := [Color(0.92, 0.90, 0.84), Color(0.50, 0.30, 0.20), Color(0.16, 0.14, 0.15), Color(0.72, 0.48, 0.28)]
const KITE := [Color(0.92, 0.12, 0.16), Color(0.98, 0.76, 0.06), Color(0.10, 0.48, 0.85), Color(0.12, 0.62, 0.30), Color(0.86, 0.26, 0.62)]
## [sign, colour, what they sell, seller, what they shout]
const CARTS := [["Hot Bajji", Color(0.86, 0.30, 0.10), ["bajji", "bonda", "pakoda", "samosa"], "man_lungi", "Milagai bajji, hot hot!"], ["Thenga Manga Sundal", Color(0.10, 0.45, 0.36), ["sundal", "bhel", "panipuri"], "man_work", "Sundal! Thenga manga pattani sundal!"], ["Roasted Corn", Color(0.88, 0.64, 0.08), ["corn", "jhal"], "woman_elder", "Corn, straight from the fire!"], ["Fresh Juice", Color(0.20, 0.52, 0.22), ["sugarcane", "lime", "buttermilk"], "man_tee", "Cold sugarcane, cold lime!"], ["Fish Fry", Color(0.10, 0.34, 0.60), ["fishfry", "prawn"], "woman_sari", "This morning it was still swimming!"], ["Kulfi and Ice", Color(0.78, 0.26, 0.46), ["kulfi", "rasgulla", "jamun"], "man_shirt", "Kulfi! Quickly, before the sun has it!"]]
var main: Node
var s: Fair.Site = null
var up := Vector3.FORWARD         # out to sea
var al := Vector3.RIGHT           # along the water
var yaw := 0.0                    # facing the sea
var built := false
var riding := ""                  # "round" or "wheel"
var _look: Array = []             # shore points still to be judged
var _best := [0.0, Vector3.ZERO, Vector3.ZERO, 0.0]
var _wait := 0.0
var _seeds: Array = []
var _used: Array = []
var _t := 0.0
var _round: Node3D
var _wheel: Node3D
var _cabs: MultiMesh
var _kites: MultiMesh
var _strings: MultiMesh
var _hands: Array = []
var _boards: Array = []           # [MultiMesh, places] of the balloons
var _kids: Array = []
var _stand: Fair.Site
var _seat := 0
func arrive() -> void: s = null; built = false; riding = ""; _look = []; _seeds = []; _used = []; _kids = []; _boards = []; _hands = []; _best = [0.0, Vector3.ZERO, Vector3.ZERO, 0.0]; _wait = 1.0; _round = null; _wheel = null; _kites = null; _stand = null
## Places on the shore worth a look: near what the map calls a beach, then the coast near the start.
func _collect() -> void:
	var P := World.P; if Sea.kind != 1 or P.head.kind in ["ruins", "island"]: return
	var c := []; for q in P.head.get("pois", []): if q[3] == "beach": c.append(Vector3(q[0], 0, q[1]))
	c.append(main.spawn_point()); for p in c.slice(0, 5):
		var e := SeaLife.beach(p); if e == Vector3.INF: continue
		var o := Sea.out(e)
		for k in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			var q: Vector3 = e + o.cross(Vector3.UP) * k * 45.0
			for j in 12:
				var h := P.height(q.x, q.z) + 0.15; if absf(h) < 0.12: break
				q += Sea.out(q) * signf(h) * clampf(absf(h) * 7.0, 0.6, 9.0)
			if maxf(absf(q.x), absf(q.z)) < P.R - 60.0 and absf(P.height(q.x, q.z) + 0.15) < 0.8: _look.append(q)
static func dry(p: Vector3, r := 0.0) -> bool:
	var P := World.P; var y := P.height(p.x, p.z); if y < 0.45 or y > 9.0 or P.on_road(p, 1.0 + r) or Arrive.inside(P, p) or P.head.get("civic", []).any(func(z): return Vector2(z[0] - p.x, z[2] - p.z).length() < r + Vector2(z[5], z[6]).length() / 2.0 + 1.0): return false
	for k in (4 if r > 0.0 else 0): var q := p + Vector3(cos(k * PI / 2), 0, sin(k * PI / 2)) * r; if absf(P.height(q.x, q.z) - y) > r * 0.34 or Arrive.inside(P, q): return false
	return true
func _judge(e: Vector3) -> void:
	var o := Sea.out(e); if o == Vector3.ZERO: return
	var a := o.cross(Vector3.UP); var n := 0; for i in 9: for j in 7: if dry(e + a * (i - 4) * 6.5 - o * (6.0 + j * 4.5)): n += 1
	var c := e - o * 18.0; if main.fair.sites.any(func(z): return z.position.distance_to(c) < z.r + 30.0): return
	if n < 34: return
	var worth := n - e.distance_to(main.spawn_point()) * 0.012; if _best[0] <= 0.0 or worth > _best[3]: _best = [float(n), e, o, worth]
func found() -> bool: return s != null
## Everything at once, for tests and for a quick answer.
func find_now() -> bool:
	if s == null and _wait > -1.0: _wait = -2.0; _collect(); for e in _look: _judge(e)
	_look = []; if s == null and _best[0] >= 34.0: _open()
	return s != null
func _open() -> void:
	up = _best[2]; al = up.cross(Vector3.UP); yaw = atan2(up.x, up.z); var c: Vector3 = _best[1] - up * 18.0; c.y = World.P.height(c.x, c.z)
	s = Fair.Site.new(); s.kind = "beach"; s.r = 30.0; s.name_ = "Beach"; s.fair = main.fair; s.position = c; s.process_mode = Node.PROCESS_MODE_PAUSABLE; main.fair.add_child(s); main.fair.sites.append(s); main.fair._level(s)
## u along the water, v up the sand from the edge: a place in the site.
func loc(u: float, v: float, h := 0.0) -> Vector3: var q := al * u + up * (18.0 - v); q.y = main.fair._y(s, q.x, q.z) + h; return q
func spot(u: float, v: float, h := 0.0) -> Vector3: return s.position + loc(u, v, h)
## A free, level place as near to (u, v) as there is.
func _room(u: float, v: float, r: float) -> Vector2:
	for i in 90:
		var a := i * 2.4; var q := Vector2(u, v) + Vector2(cos(a), sin(a) * 0.6) * i * 0.33; if q.y - r < 4.0 or _used.any(func(z): return z[0].distance_to(q) < z[1] + r + 0.6): continue
		if dry(spot(q.x, q.y), r): _used.append([q, r]); return q
	return Vector2.INF
func _man(u: float, v: float, turn: float, look: String, act := "", sit := 0.0, tint := {}, kid := false) -> Interior.Person:
	var p := loc(u, v); var q: Interior.Person = main.fair._man(s, p.x, p.z, yaw + turn, look, act, sit, tint); if sit > 0.0: q.drop = 0.80; q.rig.cross = 1.0
	if kid: Kin.small(q.rig, 0.64); q.drop = 0.52
	return q
func _spot(u: float, v: float, l: String, f: Callable) -> void: var p := loc(u, v); main.fair._spot(s, p.x, p.z, l, f, [6, 22])
func _label(p: Vector3, turn: float, t: String, w: float, c: Color, far := 45.0) -> void: var l := Label3D.new(); l.text = t; l.font = Style.font(true, 800); l.font_size = 60; l.pixel_size = minf(0.006, w / maxf(1.0, l.font.get_string_size(t, 0, -1, 60).x)); l.modulate = c; l.outline_size = 0; l.double_sided = false; l.position = p; l.rotation.y = yaw + turn; l.visibility_range_end = far; s.add_child(l)
func _many(mesh: Mesh, L: Array, far: float, tint := false) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = tint; m.mesh = mesh; m.instance_count = L.size(); for i in L.size():
		m.set_instance_transform(i, L[i][0] if tint else L[i])
		if tint: m.set_instance_color(i, L[i][1])
	var q := MultiMeshInstance3D.new(); q.multimesh = m; q.visibility_range_end = far; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.add_child(q); return m

# --- building ---------------------------------------------------------------------------------------------------
func build() -> void:
	built = true; var b := MeshBuilder.new(); var n := 0
	for i in CARTS.size():
		var q := _room(-21.0 + i * 5.6, 17.0, 1.7); if q == Vector2.INF: continue
		n += 1; _cart(b, q, CARTS[i])
	b.xf = Transform3D(); _games(b); _rides(b); _crowd(b); b.xf = Transform3D(); main.fair._mesh(s, b); _sky(); var h := _room(-25.0, 9.0, 2.6); if h != Vector2.INF: _horses(h)
	s.call_ = "|".join(CARTS.map(func(c): return c[4])); if s.folk.size() > 0: s.bub = Bubble.on(s.folk[0], 2.0)
func _basis(turn := 0.0) -> Basis: return Basis(Vector3.UP, yaw + turn)
func _bulbs(b: MeshBuilder, a: Vector3, c: Vector3, k: int) -> void: for i in k + 1: var t := float(i) / k; b.box("bulb", a.lerp(c, t) - Vector3.UP * sin(t * PI) * 0.18, Vector3(0.055, 0.07, 0.055), [Color(1, 0.35, 0.2), Color(1, 0.85, 0.3), Color(0.3, 0.9, 0.5), Color(0.4, 0.6, 1.0)][i % 4], "fblrtd")
## A cart faces the sea: wheels, painted boards, glass box, awning.
func _cart(b: MeshBuilder, q: Vector2, C: Array) -> void:
	b.xf = Transform3D(_basis(), loc(q.x, q.y)); var c: Color = C[1]; b.box("paint", Vector3(0, 0.66, 0), Vector3(2.1, 0.56, 0.95), c, "fblrd"); b.box("metal", Vector3(0, 0.96, 0), Vector3(2.2, 0.05, 1.05), Color(0.78, 0.78, 0.80), "fblrtd"); b.box("paint", Vector3(0, 0.66, 0.485), Vector3(1.9, 0.38, 0.02), Color(0.97, 0.93, 0.80), "f")
	for x in [-0.72, 0.72]: for z in [-0.42, 0.42]: b.xf = Transform3D(_basis() * Basis(Vector3.RIGHT, PI / 2), loc(q.x, q.y) + _basis() * Vector3(x, 0.30, z)); b.lathe("flat", Vector3.ZERO, [Vector2(0, -0.03), Vector2(0.30, -0.03), Vector2(0.30, 0.03), Vector2(0, 0.03)], 14, Color(0.09, 0.08, 0.08)); b.lathe("paint", Vector3.ZERO, [Vector2(0, -0.04), Vector2(0.20, -0.04), Vector2(0.20, 0.04), Vector2(0, 0.04)], 10, Color(0.92, 0.76, 0.18))
	b.xf = Transform3D(_basis(), loc(q.x, q.y)); for x in [-1.0, 1.0]: for z in [-0.45, 0.45]: b.box("wood", Vector3(x, 1.5, z), Vector3(0.05, 1.15, 0.05), Color(0.90, 0.86, 0.76), "fblr")
	for i in 8: var x := -1.2 + i * 0.3; var k: Color = Color(0.97, 0.95, 0.90) if i % 2 else c; b.quad("wire", Vector3(x, 1.98, 0.95), Vector3(x + 0.3, 1.98, 0.95), Vector3(x + 0.3, 2.42, -0.1), Vector3(x, 2.42, -0.1), k); b.quad("wire", Vector3(x, 2.42, -0.1), Vector3(x + 0.3, 2.42, -0.1), Vector3(x + 0.3, 2.05, -0.8), Vector3(x, 2.05, -0.8), k); b.quad("wire", Vector3(x, 1.82, 0.95), Vector3(x + 0.3, 1.82, 0.95), Vector3(x + 0.3, 1.98, 0.95), Vector3(x, 1.98, 0.95), k)
	for x in [-1.02, -0.08]: for z in [-0.18, 0.38]: b.box("metal", Vector3(x, 1.18, z), Vector3(0.025, 0.42, 0.025), Color(0.8, 0.8, 0.82), "fblr")
	b.box("metal", Vector3(-0.55, 1.39, 0.1), Vector3(0.98, 0.03, 0.60), Color(0.84, 0.84, 0.86), "fblrtd"); b.box("metal", Vector3(-0.55, 1.19, 0.1), Vector3(0.94, 0.02, 0.56), Color(0.84, 0.84, 0.86), "fblrtd")
	var g := RandomNumberGenerator.new(); g.seed = hash(C[0])
	match C[0]:
		"Roasted Corn":
			for i in 14: b.xf = Transform3D(_basis() * Basis(Vector3.UP, g.randf()) * Basis(Vector3.RIGHT, PI / 2), loc(q.x, q.y) + _basis() * Vector3(-0.85 + (i % 7) * 0.13, 1.03 + 0.06 * (i / 7), 0.0)); b.lathe("flat", Vector3.ZERO, [Vector2(0, -0.12), Vector2(0.030, -0.10), Vector2(0.032, 0.05), Vector2(0, 0.13)], 7, Color(0.97, 0.80, 0.22).darkened(g.randf() * 0.35))
			b.xf = Transform3D(_basis(), loc(q.x, q.y)); b.lathe("metal", Vector3(0.5, 0.98, 0.1), [Vector2(0.14, 0), Vector2(0.30, 0.16), Vector2(0.30, 0.18), Vector2(0, 0.10)], 14, Color(0.22, 0.20, 0.20)); for i in 12: b.box("bulb", Vector3(0.5 + g.randf_range(-0.17, 0.17), 1.12, 0.1 + g.randf_range(-0.17, 0.17)), Vector3(0.05, 0.04, 0.05), Color(1.0, 0.28, 0.05), "fblrt")
		"Fresh Juice": for i in 9: b.lathe("glass", Vector3(-0.90 + i * 0.1, 0.98, 0.1 * (i % 2)), [Vector2(0.03, 0), Vector2(0.04, 0.16), Vector2(0, 0.15)], 8, [Color(0.75, 0.85, 0.35), Color(0.98, 0.60, 0.10), Color(0.90, 0.20, 0.22)][i % 3])
		_:
			for i in 44: TempleKit._ball(b, Vector3(-0.95 + g.randf() * 0.8, (1.01 if i % 2 else 1.23) + g.randf() * 0.06, -0.12 + g.randf() * 0.44), Vector3(0.065, 0.04, 0.05), {"Hot Bajji": Color(0.86, 0.50, 0.12), "Thenga Manga Sundal": Color(0.88, 0.76, 0.48), "Fish Fry": Color(0.70, 0.24, 0.08)}.get(C[0], Color(0.96, 0.88, 0.74)).darkened(g.randf() * 0.2), 6)
	if C[0] in ["Hot Bajji", "Fish Fry"]: b.lathe("metal", Vector3(0.5, 0.98, 0.05), [Vector2(0.10, 0), Vector2(0.27, 0.12), Vector2(0.30, 0.13), Vector2(0.24, 0.10), Vector2(0, 0.09)], 16, Color(0.20, 0.18, 0.17))
	b.box("bulb", Vector3(0, 1.93, 0.2), Vector3(0.09, 0.12, 0.09), Color(1.0, 0.88, 0.6), "fblrtd"); _bulbs(b, Vector3(-1.2, 1.80, 0.97), Vector3(1.2, 1.80, 0.97), 8); b.box("signpaint", Vector3(0, 2.62, 0.1), Vector3(2.0, 0.40, 0.05), Color(0.98, 0.95, 0.86), "fblrtd"); _label(loc(q.x, q.y) + _basis() * Vector3(0, 2.62, 0.13), 0.0, C[0], 1.8, c.darkened(0.2)); _label(loc(q.x, q.y) + _basis() * Vector3(0, 0.66, 0.50), 0.0, C[0], 1.6, c.darkened(0.25), 20.0)
	_man(q.x, q.y + 1.0, 0.0, C[3], "sweep" if C[0] != "Fresh Juice" else ""); _spot(q.x, q.y - 1.15, C[0], menu.bind(C))
func menu(C: Array) -> void: main.life._list(C[0], C[4], C[2].map(func(id): var x := dish(id); return ["%s · ₹%d" % [x[1], x[2]], _where.bind(C, x)]))
static func dish(id: String) -> Array:
	for x in GoodsMore.FOOD: if x[0] == id: return x
	return []
func _where(C: Array, x: Array) -> void: main.life.ask(x[1], "Eat here or parcel?", [["Eat here, on the sand · ₹%d" % x[2], eat.bind(x)], ["Parcel, into my bag · ₹%d" % x[2], main.play.parcel.bind(x)], ["Something else", menu.bind(C)]])
## You sit down in the sand with it and look at the water.
func eat(x: Array) -> void:
	if not main.life.pay(x[2], x[1]): return
	main.life.close(); var q := _room(clampf(at().x, -20.0, 20.0) + 1.0, 9.0, 0.5); if q != Vector2.INF: _used.pop_back(); main.player.teleport(spot(q.x, q.y, 0.03), yaw)
	var act := "drink" if x[4] == "drink" else "eat"; main.player.rig.hold("glass" if act == "drink" else "plate"); main.life._do(act, 7.0, func(): main.player.rig.hold(""); main.play._served_(x), Vector3.INF, yaw, x[1]); main.life.busy["sit"] = 1.0; main.life.busy["cross"] = true; main.cam.yaw = yaw + PI + 0.5
func at() -> Vector2: var d: Vector3 = main.player.global_position - s.position; return Vector2(d.dot(al), 18.0 - d.dot(up))
func _games(b: MeshBuilder) -> void:
	var q := _room(-17.0, 26.0, 2.0); if q != Vector2.INF:
		var X := Transform3D(_basis(), loc(q.x, q.y)); b.xf = X; for x in [-1.5, 1.5]: b.box("wood", Vector3(x, 1.2, -0.9), Vector3(0.09, 2.4, 0.09), Color(0.42, 0.28, 0.16), "fblr")
		b.box("paint", Vector3(0, 1.45, -0.95), Vector3(3.1, 1.7, 0.05), Color(0.12, 0.26, 0.50), "fblrtd"); b.box("wood", Vector3(0, 0.80, 1.5), Vector3(2.6, 0.07, 0.4), Color(0.55, 0.36, 0.20), "fblrtd"); for x in [-1.1, 1.1]: b.box("wood", Vector3(x, 0.4, 1.5), Vector3(0.07, 0.8, 0.3), Color(0.42, 0.28, 0.16), "fblr")
		for i in 2: b.box("metal", Vector3(-0.4 + i * 0.8, 0.88, 1.5), Vector3(0.80, 0.045, 0.05), Color(0.16, 0.16, 0.18), "fblrtd"); b.box("wood", Vector3(-0.72 + i * 0.8, 0.86, 1.5), Vector3(0.28, 0.10, 0.05), Color(0.45, 0.24, 0.12), "fblrtd")
		_bulbs(b, Vector3(-1.5, 2.45, -0.9), Vector3(1.5, 2.45, -0.9), 9); var L := []; for y in 5: for x in 9: L.append([X * Transform3D(Basis.from_scale(Vector3(0.12, 0.15, 0.12)), Vector3(-1.28 + x * 0.32, 0.86 + y * 0.31, -0.80)), KITE[(x * 2 + y) % 5]])
		_boards.append([_many(ball(), L, 60.0, true), L]); _label(X * Vector3(0, 2.62, -0.88), 0.0, "Shoot the balloons  ₹30", 2.8, Color(0.75, 0.10, 0.08)); _man(q.x + 1.9, q.y - 0.6, -0.9, "man_tee", "point"); _spot(q.x, q.y - 2.2, "Shoot at the balloons · ₹30", game.bind("balloon", spot(q.x, q.y - 2.3, 0.02), yaw + PI))
	q = _room(-10.5, 26.0, 1.9); if q != Vector2.INF:
		var X := Transform3D(_basis(), loc(q.x, q.y)); b.xf = X; b.box("cloth", Vector3(0, 0.30, -0.5), Vector3(2.8, 0.55, 1.4), Color(0.62, 0.10, 0.28), "fblrt"); var P := [Color(0.86, 0.20, 0.16), Color(0.98, 0.80, 0.20), Color(0.18, 0.55, 0.75), Color(0.94, 0.92, 0.88)]
		for i in 15:
			var p := Vector3(-1.12 + (i % 5) * 0.56, 0.58, -1.0 + (i / 5) * 0.48)
			if i % 3 == 0: b.lathe("gloss", p, [Vector2(0.09, 0), Vector2(0.10, 0.14), Vector2(0.04, 0.22), Vector2(0.04, 0.30), Vector2(0, 0.30)], 10, P[i % 4])
			elif i % 3 == 1: TempleKit._ball(b, p + Vector3(0, 0.12, 0), Vector3(0.11, 0.12, 0.10), Color(0.62, 0.40, 0.24), 9, "cloth"); TempleKit._ball(b, p + Vector3(0, 0.29, 0), Vector3(0.08, 0.08, 0.08), Color(0.66, 0.44, 0.27), 9, "cloth")
			else: b.box("paint", p + Vector3(0, 0.09, 0), Vector3(0.16, 0.18, 0.10), P[i % 4], "fblrt")
		for x in [-1.4, 1.4]: b.box("wood", Vector3(x, 1.1, -1.25), Vector3(0.07, 2.2, 0.07), Color(0.42, 0.28, 0.16), "fblr")
		_bulbs(b, Vector3(-1.4, 2.2, -1.25), Vector3(1.4, 2.2, -1.25), 8); b.box("signpaint", Vector3(0, 1.95, -1.25), Vector3(2.7, 0.42, 0.04), Color(0.98, 0.94, 0.82), "fb"); _label(X * Vector3(0, 1.95, -1.22), 0.0, "Throw the ring  ₹20", 2.4, Color(0.45, 0.05, 0.25)); _man(q.x - 1.8, q.y - 0.3, 0.8, "woman_kurta", "clap"); _spot(q.x, q.y - 1.9, "Throw rings · ₹20", game.bind("rings", spot(q.x, q.y - 2.0, 0.02), yaw + PI))
	q = _room(14.0, 8.5, 2.6); if q != Vector2.INF:
		b.xf = Transform3D(_basis(PI / 2), loc(q.x - 2.0, q.y)); for x in [-0.12, 0.0, 0.12]: b.box("wood", Vector3(x, 0.36, 0), Vector3(0.03, 0.72, 0.03), Color(0.85, 0.70, 0.45), "fblrt")
		_man(q.x + 3.0, q.y, -PI / 2, "man_tee", "ready", 0.0, {}, true); _man(q.x + 0.6, q.y - 2.0, 0.6, "man_shirt", "clap", 0.0, {}, true); _man(q.x + 0.4, q.y + 2.0, PI - 0.6, "man_tee", "clap", 0.0, {}, true); _spot(q.x - 1.2, q.y, "Beach cricket with the boys", game.bind("cricket", spot(q.x - 1.3, q.y, 0.02), atan2(al.x, al.z)))
static var _ball_: ArrayMesh
static func ball() -> ArrayMesh:
	if _ball_ == null: var b := MeshBuilder.new(); TempleKit._ball(b, Vector3.ZERO, Vector3.ONE, Color.WHITE, 12, "gloss"); _ball_ = b.commit(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.25; _ball_.surface_set_material(0, m)
	return _ball_
func game(k: String, p: Vector3, y: float) -> void:
	main.life.close(); main.player.teleport(p, y); main.cam.yaw = y + PI; main.play.begin(k, [], _won.bind(k)); if k == "balloon" and _boards.size() > 0: for i in _boards[0][1].size(): _boards[0][0].set_instance_transform(i, _boards[0][1][i][0])
func _won(share: float, k: String) -> void:
	if k == "cricket": GameState.toast.emit("Beach cricket", "They want you in the team. Practice is every evening." if share >= 0.5 else "\"Next over, anna, next over!\""); return
	if share >= 0.8: Goods.give("teddy"); GameState.toast.emit("First prize!", "A teddy bear as big as your arm. It is in your bag.")
	elif share >= 0.4: Goods.give("candy"); GameState.toast.emit("A small prize", "Kadalai mittai. It is in your bag.")
	else: GameState.toast.emit("Nothing this time", "\"Once more, sir? The next one hits for sure.\"")
# --- rides ------------------------------------------------------------------------------------------------------
static func _pony(b: MeshBuilder, c: Color, sad: Color) -> void:
	var M := "gloss"; TempleKit._ball(b, Vector3(0, 0.78, 0), Vector3(0.20, 0.22, 0.46), c, 12, M); TempleKit._limb(b, Vector3(0, 0.88, 0.32), Vector3(0, 1.24, 0.54), 0.14, 0.09, 10, c, M); TempleKit._limb(b, Vector3(0, 1.28, 0.50), Vector3(0, 1.12, 0.80), 0.10, 0.06, 9, c, M)
	for x in [-0.10, 0.10]: TempleKit._limb(b, Vector3(x, 0.70, 0.32), Vector3(x, 0.50, 0.56), 0.07, 0.05, 7, c, M); TempleKit._limb(b, Vector3(x, 0.50, 0.56), Vector3(x, 0.26, 0.44), 0.05, 0.04, 7, c, M); TempleKit._limb(b, Vector3(x, 0.70, -0.32), Vector3(x, 0.46, -0.46), 0.08, 0.05, 7, c, M); TempleKit._limb(b, Vector3(x, 0.46, -0.46), Vector3(x, 0.24, -0.66), 0.05, 0.04, 7, c, M); TempleKit._limb(b, Vector3(x * 0.5, 1.33, 0.50), Vector3(x * 0.6, 1.44, 0.50), 0.03, 0.008, 5, c, M)
	for i in 5: TempleKit._ball(b, Vector3(0, 1.36 - i * 0.09, 0.42 - i * 0.055), Vector3(0.035, 0.07, 0.07), Color(0.95, 0.80, 0.30), 6, "gold")
	TempleKit._limb(b, Vector3(0, 0.88, -0.42), Vector3(0, 0.50, -0.68), 0.06, 0.02, 7, Color(0.95, 0.80, 0.30), "gold"); TempleKit._ball(b, Vector3(0, 0.97, -0.02), Vector3(0.17, 0.05, 0.22), sad, 10, M); b.box("gold", Vector3(0, 1.35, -0.16 + 0.22), Vector3(0.035, 2.4, 0.035), Color.WHITE, "fblr")
func _rides(b: MeshBuilder) -> void:
	var q := _room(4.0, 28.0, 3.6); if q != Vector2.INF:
		b.xf = Transform3D(_basis(), loc(q.x, q.y)); b.lathe("paint", Vector3(0, -0.5, 0), [Vector2(3.4, 0), Vector2(3.4, 0.72), Vector2(0, 0.72)], 28, Color(0.70, 0.16, 0.14)); _round = Node3D.new(); s.add_child(_round); _round.transform = Transform3D(_basis(), loc(q.x, q.y, 0.24)); var r := MeshBuilder.new(); r.lathe("paint", Vector3.ZERO, [Vector2(3.3, 0), Vector2(3.3, 0.06), Vector2(0, 0.06)], 28, Color(0.94, 0.86, 0.66)); r.lathe("paint", Vector3.ZERO, [Vector2(0.55, 0), Vector2(0.55, 2.7)], 12, Color(0.20, 0.42, 0.62), Color(0.95, 0.80, 0.30), 1)
		for i in 16: var a := TAU * i / 16; var e := TAU * (i + 1) / 16; var c: Color = Color(0.97, 0.94, 0.88) if i % 2 else Color(0.80, 0.12, 0.16); var A := Vector3(cos(a) * 3.5, 2.7, sin(a) * 3.5); var E := Vector3(cos(e) * 3.5, 2.7, sin(e) * 3.5); var T := Vector3(0, 3.9, 0); r.quad("wire", E, A, T, T, c); r.quad("wire", A, E, E - Vector3.UP * 0.35, A - Vector3.UP * 0.35, c.darkened(0.1)); r.box("bulb", A - Vector3.UP * 0.40, Vector3(0.09, 0.09, 0.09), Color(1.0, 0.85, 0.4), "fblrtd")
		for i in 8: var a := TAU * i / 8; r.xf = Transform3D(Basis(Vector3.UP, -a + PI), Vector3(cos(a) * 2.5, 0.06 + 0.12 * (i % 2), sin(a) * 2.5)); _pony(r, WOODS[i % 4], KITE[i % 5])
		var m := MeshInstance3D.new(); r.xf = Transform3D(); m.mesh = r.commit(); m.visibility_range_end = 130; _round.add_child(m); for i in [2, 5]: var k := _man(q.x, q.y, 0.0, "man_tee", "", 0.0, {}, true); k.reparent(_round, false); k.position = Vector3(cos(i * TAU / 8) * 2.5, 0.55, sin(i * TAU / 8) * 2.5); k.yaw = -i * TAU / 8 + PI; k.rotation.y = k.yaw; k.sit = 1.0; k.drop = 0.20; k.player = null
		_man(q.x - 3.3, q.y - 2.2, 0.2, "man_veshti", "wave"); _spot(q.x, q.y - 3.9, "Ride the merry-go-round · ₹20", ride.bind("round", 20))
	q = _room(17.0, 27.0, 4.6); if q != Vector2.INF:
		var W := Color(0.90, 0.92, 0.94); b.xf = Transform3D(_basis(), loc(q.x, q.y)); for z in [-0.9, 0.9]: for x in [-2.2, 2.2]: TempleKit._limb(b, Vector3(x, -0.3, z * 1.3), Vector3(0, 5.6, z), 0.09, 0.07, 8, Color(0.20, 0.42, 0.62), "metal")
		b.xf = Transform3D(_basis() * Basis(Vector3.RIGHT, PI / 2), loc(q.x, q.y, 5.6)); b.lathe("metal", Vector3(0, -1.1, 0), [Vector2(0, 0), Vector2(0.13, 0), Vector2(0.13, 2.2), Vector2(0, 2.2)], 10, W); _wheel = Node3D.new(); s.add_child(_wheel); _wheel.transform = Transform3D(_basis(), loc(q.x, q.y, 5.6)); var r := MeshBuilder.new()
		for z in [-0.62, 0.62]:
			for i in 24: var a := TAU * i / 24; var e := TAU * (i + 1) / 24; TempleKit._limb(r, Vector3(cos(a) * 4.2, sin(a) * 4.2, z), Vector3(cos(e) * 4.2, sin(e) * 4.2, z), 0.05, 0.05, 6, [Color(0.85, 0.18, 0.16), Color(0.96, 0.78, 0.14)][i % 2], "metal"); r.box("bulb", Vector3(cos(a) * 4.32, sin(a) * 4.32, z), Vector3(0.10, 0.10, 0.10), [Color(1, 0.4, 0.3), Color(1, 0.9, 0.4), Color(0.4, 0.8, 1.0)][i % 3], "fblrtd")
			for i in 8: var a := TAU * i / 8; TempleKit._limb(r, Vector3(0, 0, z), Vector3(cos(a) * 4.2, sin(a) * 4.2, z), 0.045, 0.035, 6, W, "metal")
		for i in 8: var a := TAU * i / 8; TempleKit._limb(r, Vector3(cos(a) * 4.2, sin(a) * 4.2, -0.62), Vector3(cos(a) * 4.2, sin(a) * 4.2, 0.62), 0.035, 0.035, 6, W, "metal")
		var m := MeshInstance3D.new(); m.mesh = r.commit(); m.visibility_range_end = 160; _wheel.add_child(m); var c := MeshBuilder.new(); c.lathe("paint", Vector3(0, -1.52, 0), [Vector2(0, 0), Vector2(0.40, 0), Vector2(0.52, 0.20), Vector2(0.52, 0.56), Vector2(0.48, 0.56), Vector2(0.44, 0.16), Vector2(0, 0.12)], 14, Color(0.90, 0.40, 0.12), Color(0.98, 0.84, 0.30), 1); for i in 4: var a := PI / 4 + i * PI / 2; c.box("metal", Vector3(cos(a) * 0.47, -0.55, sin(a) * 0.47), Vector3(0.035, 0.85, 0.035), W, "fblr")
		c.lathe("paint", Vector3(0, -0.14, 0), [Vector2(0.66, 0), Vector2(0.30, 0.13), Vector2(0, 0.16)], 12, Color(0.16, 0.46, 0.70)); var L := []; for i in 8: L.append(Transform3D())
		_cabs = _many(c.commit(), L, 160.0); _turn(0.0); _man(q.x - 2.6, q.y - 2.2, 0.2, "man_shirt", "point"); _spot(q.x, q.y - 3.0, "Ride the giant wheel · ₹40", ride.bind("wheel", 40))
func _cab(i: int) -> Vector3: var a := _wheel.rotation.z + TAU * i / 8; return _wheel.position + _basis() * Vector3(cos(a) * 4.2, sin(a) * 4.2, 0)
func _turn(_dt: float) -> void: for i in 8: _cabs.set_instance_transform(i, Transform3D(_basis(), _cab(i)))
func ride(k: String, cost: int) -> void:
	if riding != "" or main.player.carrying or not main.life.pay(cost, "Ride"): return
	main.life.close(); riding = k; var back: Vector3 = main.player.global_position; if k == "wheel": var low := 99.0; for i in 8: if _cab(i).y < low: low = _cab(i).y; _seat = i
	main.life._do("", 48.0 if k == "wheel" else 32.0, _down.bind(k), Vector3.INF, yaw, "[F]  Get off"); main.life.busy["sit"] = 1.0; main.life.busy["back"] = back; main.life.busy["back_yaw"] = yaw; Sfx.play("coin", -10); _carry()
func _carry() -> void:
	var L: Dictionary = main.life.busy; if L.is_empty() or L.get("line", "") != "[F]  Get off": riding = ""; return
	if riding == "wheel": L.at = s.position + _cab(_seat) + Vector3(0, -1.42, 0); L.yaw = yaw
	else: var a := _round.rotation.y - yaw; L.at = _round.global_transform * Vector3(2.5, 0.62, 0); L.yaw = _round.global_rotation.y + PI
	main.player.global_position = L.at; main.player.heading = L.yaw; if GameInput.just("vehicle") or GameInput.just("jump"): riding = ""; main.life._stop_busy()
func _down(k: String) -> void: riding = ""; GameState.energy = minf(1.0, GameState.energy + 0.05); GameState.count("ride"); GameState.toast.emit("Down again", "From the top you saw the whole town, and the ships behind it." if k == "wheel" else "The horse was wooden. The smile is real.")
# --- people, kites, horses -----------------------------------------------------------------------------------------
func _crowd(b: MeshBuilder) -> void:
	var g := RandomNumberGenerator.new(); g.seed = hash(World.P.id) + 3; var S := TempleSite.stills(); var L := {}; for i in 16:      # two and two on a sheet, looking at the water
		var u := g.randf_range(-29.0, 29.0); var q := _room(u, g.randf_range(6.5, 12.5), 0.9); if q == Vector2.INF: continue
		b.xf = Transform3D(_basis(g.randf_range(-0.3, 0.3)), loc(q.x, q.y, 0.03)); b.box("cloth", Vector3.ZERO, Vector3(1.7, 0.03, 1.2), KITE[i % 5].lerp(Color(0.8, 0.78, 0.7), 0.45), "fblrt")
		for k in [7, 6 if i % 3 else 8]: var X := Transform3D(b.xf.basis * Basis(Vector3.UP, 0.25 if k == 7 else -0.25), b.xf * Vector3(0.36 if k == 7 else -0.36, -0.78, 0)); L.get_or_add(k, []).append(X)
	for i in 14: var q := _room(g.randf_range(-30.0, 30.0), g.randf_range(5.0, 22.0), 0.5); if q != Vector2.INF: L.get_or_add([0, 2, 4][i % 3], []).append(Transform3D(_basis(g.randf_range(-0.9, 0.9)), loc(q.x, q.y)))
	for k in L: _many(S[k][0], L[k], 75.0)
	var T := []; for i in 7: var q := _room(-27.0 + i * 9.0 + g.randf_range(-2, 2), 34.5, 0.6); if q != Vector2.INF: T.append(Transform3D(_basis(g.randf() * TAU).scaled(Vector3.ONE * g.randf_range(0.8, 1.1)), loc(q.x, q.y, -0.1)))
	if T.size() > 0: _many(Props.mesh("palm"), T, 200.0)
	# one family with whom you can talk
	var q := _room(-3.0, 9.5, 1.8); if q != Vector2.INF:
		b.xf = Transform3D(_basis(), loc(q.x, q.y, 0.03)); b.box("cloth", Vector3.ZERO, Vector3(3.0, 0.03, 1.9), Color(0.74, 0.22, 0.20), "fblrt"); b.lathe("metal", Vector3(0.2, 0.02, 0.3), [Vector2(0.13, 0), Vector2(0.13, 0.20), Vector2(0.05, 0.24), Vector2(0, 0.25)], 14, Color(0.82, 0.82, 0.84)); _man(q.x - 0.9, q.y, 0.2, "man_shirt", "talk", 1.0); _man(q.x - 0.1, q.y + 0.3, 0.0, "woman_sari", "eat", 1.0); _man(q.x + 0.9, q.y + 0.2, -0.3, "woman_elder", "laugh", 1.0); _man(q.x + 0.3, q.y - 0.7, PI, "man_tee", "eat", 1.0, {}, true); _spot(q.x, q.y + 1.5, "Talk to the family", family)
	for i in 3: var k := _man(6.0 + i * 1.6, 3.4, 0.0, ["man_tee", "man_shirt", "man_tee"][i], "", 0.0, {"top": KITE[i]}, true); k.player = null; _kids.append([k, 6.0 + i * 1.6, false])
func family() -> void: main.life.ask("The family", "Come, sit with us! Is it your first time at this beach?", [["We come every Sunday", _shared.bind("Then take one murukku. Every Sunday face gets one.")], ["Your children run fast", _shared.bind("In the water fast, to school very slow. Take, take, eat something.")], ["Enjoy the evening", main.life.close]])
func _shared(t: String) -> void: main.life.ask("The family", t, [["Thank you, Amma", func(): main.life.close(); if int(GameState.more.get("beach_gift", -1)) != GameState.day: GameState.more["beach_gift"] = GameState.day; Goods.give("murukku"); GameState.toast.emit("Murukku", "Home-made. It is in your bag.")]])
func _sky() -> void:
	var b := MeshBuilder.new(); b.quad("wire", Vector3(0, -0.5, 0), Vector3(0.38, 0.06, 0), Vector3(0, 0.42, 0), Vector3(-0.38, 0.06, 0), Color.WHITE); for i in 5: b.quad("wire", Vector3(-0.03, -0.5 - i * 0.2, 0), Vector3(0.03, -0.5 - i * 0.2, 0), Vector3(0.05, -0.68 - i * 0.2, 0.03 * (i % 2)), Vector3(-0.01, -0.68 - i * 0.2, 0.03 * (i % 2)), Color(0.9, 0.9, 0.9))
	var L := []; var T := []; for i in 6:
		var q := _room(-12.0 + i * 5.0, 7.0, 0.5); if q == Vector2.INF: q = Vector2(-12.0 + i * 5.0, 7.0)
		if i < 2: _man(q.x, q.y, PI, "man_tee", "lookup", 0.0, {}, i == 1).player = null
		_hands.append(loc(q.x, q.y, 1.5 if i != 1 else 1.0)); L.append([Transform3D(), KITE[i % 5]]); T.append(Transform3D())
	var k := b.commit(); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.surface_set_material(0, m); _kites = _many(k, L, 220.0, true); _kites.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 50, 120)); var x := BoxMesh.new(); x.size = Vector3(0.012, 0.012, 1.0); var w := StandardMaterial3D.new(); w.albedo_color = Color(0.95, 0.95, 0.95); w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; x.material = w; _strings = _many(x, T, 60.0); _strings.custom_aabb = _kites.custom_aabb
	_spot((_hands[0] - Vector3.ZERO).dot(al) + 1.2, 18.0 - (_hands[0] as Vector3).dot(up), "Fly a kite · ₹20", func(): if main.life.pay(20, "Kite"): main.play.begin("kites", [], func(z): GameState.toast.emit("The kite", "It stands so high that you only feel the string." if z >= 0.5 else "It dives into the sand. The boy laughs and brings it back.")))
func _fly() -> void:
	for i in _hands.size():
		var h: Vector3 = _hands[i]; if i == 0 and main.play.on and main.play.id == "kites": h = main.player.global_position - s.position + Vector3.UP * 1.6
		var w := _t * 0.55 + i * 1.9; var p := h - up * (10.0 + 3.0 * sin(w)) + al * (4.0 * cos(w * 0.8) + 3.0) + Vector3.UP * (15.0 + i * 1.7 + 2.6 * sin(w * 1.6)); _kites.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw + 0.4 * sin(w)) * Basis(Vector3.BACK, 0.5 * sin(w * 1.3)), p).scaled_local(Vector3.ONE * 1.5)); var d := p - h; _strings.set_instance_transform(i, Transform3D(Basis.looking_at(d.normalized(), Vector3.RIGHT).scaled_local(Vector3(1, 1, d.length())), (p + h) / 2))
func _horses(q: Vector2) -> void:
	for i in 2: var p := loc(q.x - 1.2 + i * 2.4, q.y); main.fair._beast(s, "horse", p.x, p.z, 0.4, 0.4, i + 1)
	_man(q.x, q.y + 2.2, 0.0, "man_lungi", "akimbo"); _stand = Fair.Site.new(); _stand.r = 0.1; _stand.fair = main.fair; _stand.position = spot(q.x + 1.0, q.y - 3.2); main.fair.add_child(_stand); _stand.set_process(false); s.tree_exited.connect(_stand.queue_free); _spot(q.x, q.y - 1.8, "Ride a horse along the water · ₹150", func(): var h: Horse = main.outdoors.hire(_stand); if h: h.stable = _stand.position)
func _process(dt: float) -> void:
	if main == null or World.P == null or main.state != main.PLAY: return
	if s == null:
		if _wait <= -1.0: return
		if _wait > 0.0:
			_wait -= dt; if _wait <= 0.0: _collect(); _wait = 0.0
		elif _look.size() > 0: _judge(_look.pop_back())
		else: _wait = -2.0; if _best[0] >= 34.0: _open()
		return
	if not is_instance_valid(s): s = null; _wait = -2.0; return
	var d: float = main.player.global_position.distance_to(s.position); if main.life.room or d > 210.0: return
	if not built:
		if d < 190.0: build()
		return
	_t += dt; if _wheel: _wheel.rotation.z = fmod(_wheel.rotation.z + dt * 0.22, TAU)
	if _wheel and d < 150.0: _turn(dt)
	if _round: _round.rotate_y(-dt * 0.55)
	if riding != "": _carry()
	if d > 110.0: return
	if _kites: _fly()
	for q in _kids:      # into the foam and out again, shouting
		var k: Interior.Person = q[0]; if k.go != Vector3.INF: k.position.y = main.fair._y(s, k.position.x, k.position.z); continue
		q[2] = not q[2]; k.pace = randf_range(1.6, 2.6); k.act = "wave" if randf() < 0.4 else ""; k.go = loc(q[1] + randf_range(-3.0, 3.0), 1.2 if q[2] else randf_range(3.5, 6.0))
	if main.play.on and main.play.id == "balloon" and _boards.size() > 0: for i in main.play.got: _boards[0][0].set_instance_transform((i * 17 + 11) % 45, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
