class_name Shops
## What a shop looks like from the street: 32 trades, each with its own shelves, counter, board and things on the step.
## All goods share one picture sheet (tools/build_shops.py), so a whole street of them is one draw call. Pure data: runs on worker threads.
const TRADE := ["tea", "mess", "grocery", "books", "medical", "icecream", "silks", "mobile", "cycle", "flower", "bakery", "tailor", "xerox", "hardware", "rice", "fish", "vegetables", "jewel", "salon", "electronics", "footwear", "sweets", "toys", "juice", "vessels", "chicken", "sports", "computers", "readymade", "bags", "coffee", "fastfood"]
## Which trade stands behind the doors that you can enter.
const OF := {"tea": "tea", "food": "mess", "grocery": "grocery", "books": "books", "pharmacy": "medical", "clothes": "silks", "mobile": "mobile", "flower": "flower", "bakery": "bakery", "cakes": "bakery", "tailor": "tailor", "fishshop": "fish", "vegetables": "vegetables", "market": "vegetables", "jewel": "jewel", "salon": "salon", "electric": "electronics", "shoes": "footwear", "gift": "toys", "meat": "chicken", "sports": "sports", "laptops": "computers", "access": "bags", "coffee": "coffee", "pizza": "fastfood", "burger": "fastfood", "momo": "fastfood"}
static func trade_of(f: Dictionary) -> String: return "tailor" if f.t == "clothes" and "tailor" in str(f.get("n", "")).to_lower() else OF[f.t]
## How often each trade comes: a street has more tea and provisions than jewellers.
const STREET := ["tea", "grocery", "mobile", "vegetables", "medical", "bakery", "readymade", "hardware", "flower", "xerox", "sweets", "salon", "silks", "footwear", "mess", "vessels", "electronics", "tea", "books", "rice", "juice", "tailor", "jewel", "toys", "grocery", "cycle", "chicken", "icecream", "bags", "sports", "computers", "fish", "coffee", "vegetables", "fastfood", "medical", "mobile"]
const COUNTER := {"tea": 7, "mess": 12, "grocery": 6, "books": 9, "medical": 4, "icecream": 10, "silks": 12, "mobile": 1, "cycle": 5, "flower": 12, "bakery": 3, "tailor": 12, "xerox": 9, "hardware": 5, "rice": 13, "fish": 11, "vegetables": 13, "jewel": 0, "salon": 12, "electronics": 1, "footwear": 12, "sweets": 2, "toys": 6, "juice": 13, "vessels": 13, "chicken": 13, "sports": 5, "computers": 1, "readymade": 12, "bags": 8, "coffee": 3, "fastfood": 5}
const SW := ["tomato", "onion", "potato", "greens", "brinjal", "carrot", "chilli", "coconut", "orange", "mango", "apple", "lemon", "rice", "dal", "dchilli", "marigold", "jasmine", "rose", "fish", "cabbage", "bun", "laddu", "jute", "white", "saree0", "saree1", "saree2", "saree3", "strip0", "strip1", "covers", "sackprint"]
const A := 4096.0
const M := "goods"
# the alpha of a corner says how it shines: 0..0.6 light inside the shop, 0.75 polished steel, 1 a lamp
const IN := 0.55
const STEEL := Color(0.80, 0.81, 0.83, 0.75)
const BRASS := Color(0.86, 0.60, 0.24, 0.75)
const WOOD := Color(0.42, 0.27, 0.15, 0.0)
const NONE := Color(0, 0, 0, 0)
static func wall(i: int) -> Rect2: return Rect2(((i % 4) * 768 + 2) / A, ((i / 4) * 448 + 2) / A, 764 / A, 444 / A)
static func front(i: int) -> Rect2: return Rect2(3074 / A, (i * 256 + 2) / A, 1020 / A, 252 / A)
static func sw(n: String, part := Rect2(0, 0, 1, 1)) -> Rect2: var i := SW.find(n); return Rect2(((i % 16) * 256 + 3 + part.position.x * 250) / A, (3584 + (i / 16) * 256 + 3 + part.position.y * 250) / A, 250 * part.size.x / A, 250 * part.size.y / A)
## A piece of a shelf picture, in metres from its left foot (the picture is 4.6 m wide and 2.7 m high).
static func cut(t: String, x: float, y: float, w: float, h: float) -> Rect2: var q := wall(TRADE.find(t)); return Rect2(q.position.x + x / 4.6 * q.size.x, q.position.y + (1.0 - (y + h) / 2.7) * q.size.y, w / 4.6 * q.size.x, h / 2.7 * q.size.y)
static func flip(q: Rect2) -> Rect2: return Rect2(q.end.x, q.position.y, -q.size.x, q.size.y)
static func at(f: float, c := Color.WHITE) -> Color: return Color(c.r, c.g, c.b, f)

# --- little things ------------------------------------------------------------------
static func box(b: MeshBuilder, c: Vector3, s: Vector3, col: Color, faces := "flrt", uv := Rect2()) -> void:      # painted, or with a picture on its front
	var w := sw("white", Rect2(0.4, 0.4, 0.2, 0.2)); var h := s / 2
	if "f" in faces: b.quad(M, c + Vector3(-h.x, -h.y, h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z), col, NONE, uv if uv.size != Vector2.ZERO else w)
	var e := col if uv.size == Vector2.ZERO else Color(0.62, 0.52, 0.42, col.a)
	if "b" in faces: b.quad(M, c + Vector3(h.x, -h.y, -h.z), c + Vector3(-h.x, -h.y, -h.z), c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), e, NONE, w)
	if "l" in faces: b.quad(M, c + Vector3(-h.x, -h.y, -h.z), c + Vector3(-h.x, -h.y, h.z), c + Vector3(-h.x, h.y, h.z), c + Vector3(-h.x, h.y, -h.z), e, NONE, w)
	if "r" in faces: b.quad(M, c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), e, NONE, w)
	if "t" in faces: b.quad(M, c + Vector3(-h.x, h.y, h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(-h.x, h.y, -h.z), e, NONE, w)
	if "d" in faces: b.quad(M, c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z), e, NONE, w)
static func pic(b: MeshBuilder, c: Vector3, w: float, h: float, uv: Rect2, col := Color.WHITE, lean := 0.0) -> void: b.quad(M, c + Vector3(-w / 2, -h / 2, lean), c + Vector3(w / 2, -h / 2, lean), c + Vector3(w / 2, h / 2, -lean), c + Vector3(-w / 2, h / 2, -lean), col, NONE, uv)
## Round things: pots, sacks, glasses. The picture is stretched once round and once up.
static func turn(b: MeshBuilder, c: Vector3, prof: Array, seg: int, col: Color, uv := Rect2(), flat := 1.0) -> void:
	var s := b.surf(M); var q := uv if uv.size != Vector2.ZERO else sw("white", Rect2(0.4, 0.4, 0.2, 0.2)); var k := s.v.size(); var n := prof.size()
	for r in n:
		var p: Vector2 = prof[r]; var d: Vector2 = prof[mini(r + 1, n - 1)] - prof[maxi(r - 1, 0)]
		for i in seg + 1:
			var a := TAU * i / seg; var o := Vector3(cos(a), 0, sin(a) * flat); s.v.append(b.xf * (c + o * p.x + Vector3.UP * p.y)); s.n.append((b.xf.basis * (Vector3(cos(a), 0, sin(a)) * d.y - Vector3.UP * d.x)).normalized()); s.t.append_array([-sin(a), 0.0, cos(a), 1.0])
			s.u.append(Vector2(q.position.x + q.size.x * (0.5 - 0.5 * cos(a)), q.end.y - q.size.y * float(r) / (n - 1))); s.c.append(col)
	for r in n - 1: for i in seg: var e := k + r * (seg + 1) + i; var f := e + seg + 1; s.i.append_array([e, e + 1, f, e + 1, f + 1, f])
## A heap with the picture of what lies in it, higher in the middle.
static func mound(b: MeshBuilder, c: Vector3, w: float, d: float, h: float, what: String, lean := 0.0) -> void:
	var s := b.surf(M); var q := sw(what); var k := s.v.size(); var N := 3
	for j in N + 1:
		for i in N + 1:
			var x := float(i) / N; var z := float(j) / N; var e := minf(minf(x, 1 - x), minf(z, 1 - z)) * 3.0; var y := h * (0.0 if e <= 0 else 1.0) + lean * (1.0 - z)
			s.v.append(b.xf * (c + Vector3((x - 0.5) * w, y, (z - 0.5) * d))); s.n.append((b.xf.basis * Vector3((x - 0.5) * 1.1, 1.0, (z - 0.5) * 1.1 + lean / d)).normalized()); s.t.append_array([1.0, 0.0, 0.0, 1.0]); s.u.append(q.position + q.size * Vector2(x * minf(1.0, w / 0.55), z * minf(1.0, d / 0.55))); s.c.append(Color(1, 1, 1, 0.1) * (0.72 if e <= 0 else 1.0))
	for j in N: for i in N: var e := k + j * (N + 1) + i; s.i.append_array([e, e + 1, e + N + 1, e + 1, e + N + 2, e + N + 1])
static func crate(b: MeshBuilder, c: Vector3, w: float, d: float, h: float, what: String, col := WOOD) -> void: box(b, c + Vector3(0, h / 2, 0), Vector3(w, h, d), col, "flr"); mound(b, c + Vector3(0, h - 0.02, 0), w * 0.96, d * 0.96, 0.10, what)
static func sack(b: MeshBuilder, c: Vector3, r: float, h: float, what: String, k := 0) -> void: turn(b, c, [Vector2(r * 0.86, 0), Vector2(r * 1.04, h * 0.22), Vector2(r, h * 0.75), Vector2(r * 1.05, h * 0.95), Vector2(r * 0.94, h)], 9, Color(1, 1, 1, 0.05), sw("sackprint" if k == 1 else "jute")); mound(b, c + Vector3(0, h - 0.04, 0), r * 1.55, r * 1.55, 0.13, what)
static func strips(b: MeshBuilder, x0: float, x1: float, y: float, z: float, r: RandomNumberGenerator, long := 0.62) -> void:      # small packets hanging in chains
	var x := x0; while x < x1 - 0.1: var q := r.randi() % 4; var L := long * r.randf_range(0.7, 1.0); var t := r.randf_range(-0.012, 0.012); pic(b, Vector3(x + 0.075, y - L / 2, z + t), 0.14, L, sw("strip%d" % (r.randi() % 2), Rect2(q * 0.25, 0, 0.25, 1.0))); x += r.randf_range(0.17, 0.27)
static func garlands(b: MeshBuilder, x0: float, x1: float, y: float, z: float, r: RandomNumberGenerator, gap := 0.16) -> void:
	var x := x0 + gap / 2; var i := 0; while x < x1: var L := r.randf_range(0.8, 1.25); var k: String = ["marigold", "jasmine", "marigold", "rose"][i % 4]; var prof := []; for j in 13: prof.append(Vector2(0.030 if j % 2 == 0 else 0.052, L * j / 12)); turn(b, Vector3(x, y - L, z), prof, 5, Color(1, 1, 1, 0.1).darkened(r.randf() * 0.15), sw(k, Rect2(0.1, 0, 0.25, 0.95))); x += gap; i += 1
static func bananas(b: MeshBuilder, c: Vector3, ripe: bool) -> void:
	var y := Color(0.95, 0.74, 0.10, 0.05) if ripe else Color(0.42, 0.58, 0.14, 0.05); box(b, c + Vector3(0, 0.02, 0), Vector3(0.03, 0.62, 0.03), Color(0.34, 0.40, 0.14, 0), "flr")
	for j in 4: for i in 7: var a := -1.45 + i * 0.483; var o := Vector3(sin(a), 0, cos(a)); var s := Vector3(cos(a), 0, -sin(a)) * 0.024; var p := c + Vector3(0, 0.26 - j * 0.14, 0) + o * 0.05; var q := p + o * 0.10 + Vector3.DOWN * 0.05; var e := q + o * 0.03 + Vector3.DOWN * 0.10; var w := sw("white", Rect2(0.4, 0.4, 0.2, 0.2)); b.quad(M, q - s, q + s, p + s, p - s, y, NONE, w); b.quad(M, e - s * 0.6, e + s * 0.6, q + s, q - s, y.darkened(0.10), NONE, w)
static func pot(b: MeshBuilder, c: Vector3, r: float, col := STEEL, kind := 0) -> void:
	if kind == 0: turn(b, c, [Vector2(0.55, 0) * r, Vector2(1.0, 0.45) * r, Vector2(0.95, 0.9) * r, Vector2(0.50, 1.15) * r, Vector2(0.68, 1.4) * r], 12, col)
	else: turn(b, c, [Vector2(0.85, 0) * r, Vector2(1.0, 0.15) * r, Vector2(1.0, 1.0) * r, Vector2(0.55, 1.15) * r, Vector2(0.0, 1.2) * r], 12, col)
static func table(b: MeshBuilder, c: Vector3, w: float, d: float, h: float, col: Color) -> void: box(b, c + Vector3(0, h - 0.03, 0), Vector3(w, 0.06, d), col); for x in [-w / 2 + 0.04, w / 2 - 0.04]: for z in [-d / 2 + 0.04, d / 2 - 0.04]: box(b, c + Vector3(x, (h - 0.06) / 2, z), Vector3(0.05, h - 0.06, 0.05), col.darkened(0.3), "flr")
static func cloth(b: MeshBuilder, c: Vector3, w: float, h: float, r: RandomNumberGenerator, plain := false) -> void: pic(b, c + Vector3(0, -h / 2, 0), w, h, sw("saree%d" % (r.randi() % 4)) if not plain else sw("white"), at(0.12) if not plain else at(0.12, Color.from_hsv(r.randf(), r.randf_range(0.1, 0.7), r.randf_range(0.35, 0.9))))
static func shirt(b: MeshBuilder, c: Vector3, col: Color, uv := Rect2()) -> void:
	var w := uv if uv.size != Vector2.ZERO else sw("white"); b.quad(M, c + Vector3(-0.19, -0.66, 0), c + Vector3(0.19, -0.66, 0), c + Vector3(0.20, -0.04, 0), c + Vector3(-0.20, -0.04, 0), col, NONE, w)
	for s in [-1.0, 1.0]:
		var p := [c + Vector3(s * 0.30, -0.34, -0.01), c + Vector3(s * 0.18, -0.36, 0), c + Vector3(s * 0.19, -0.05, 0), c + Vector3(s * 0.22, -0.06, -0.01)]
		if s > 0: p = [p[1], p[0], p[3], p[2]]
		b.quad(M, p[0], p[1], p[2], p[3], col.darkened(0.10), NONE, w)
	box(b, c + Vector3(0, -0.35, 0.004), Vector3(0.012, 0.6, 0.004), col.darkened(0.35), "f")
static func doll(b: MeshBuilder, c: Vector3, r: RandomNumberGenerator, saree: bool) -> void:      # a shop figure in new clothes
	var skin := Color(0.80, 0.66, 0.54, 0.1); var k := "saree%d" % (r.randi() % 4); var u := sw(k) if saree else sw("white"); var col := Color(1, 1, 1, 0.12) if saree else Color.from_hsv(r.randf(), 0.55, 0.62, 0.12)
	turn(b, c, [Vector2(0.20, 0.06), Vector2(0.17, 0.5), Vector2(0.155, 0.92), Vector2(0.115, 1.06)] if saree else [Vector2(0.15, 0.06), Vector2(0.14, 0.5), Vector2(0.15, 0.95)], 9, col if saree else Color(0.13, 0.15, 0.22, 0.05), u, 0.7); turn(b, c, [Vector2(0.12 if saree else 0.155, 0.94), Vector2(0.17, 1.24), Vector2(0.19, 1.38), Vector2(0.05, 1.47)], 9, col, sw(k, Rect2(0, 0.76, 1, 0.2)) if saree else u, 0.62)
	turn(b, c, [Vector2(0.05, 1.44), Vector2(0.05, 1.53), Vector2(0.085, 1.60), Vector2(0.092, 1.68), Vector2(0.06, 1.77), Vector2(0.0, 1.79)], 8, skin); for s in [-1.0, 1.0]: box(b, c + Vector3(s * 0.225, 1.12, 0.02), Vector3(0.07, 0.52, 0.08), col if not saree else skin, "flr")
	turn(b, c, [Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0, 0.04)], 9, STEEL)
static func standee(b: MeshBuilder, c: Vector3, w: float, h: float, uv: Rect2, col := Color(0.12, 0.12, 0.13, 0)) -> void: box(b, c + Vector3(0, h / 2 + 0.1, -0.05), Vector3(w + 0.06, h + 0.06, 0.03), col, "flrt"); pic(b, c + Vector3(0, h / 2 + 0.1, 0.0), w, h, uv, at(0.2), 0.02); for s in [-1, 1]: box(b, c + Vector3(s * w * 0.4, 0.08, -0.04), Vector3(0.04, 0.16, 0.2), col, "flr")
static func ball(b: MeshBuilder, c: Vector3, r: float, col: Color) -> void: turn(b, c - Vector3(0, r, 0), [Vector2(0, 0), Vector2(0.72, 0.29) * r, Vector2(1, 1) * r, Vector2(0.72, 1.71) * r, Vector2(0, 2) * r], 8, col)

# --- one shop ---------------------------------------------------------------------------
## W wide, D deep, the opening at z = 0 and the street towards +z. far_ is what you see from a long way off, near_ only from close by.
## own: the board stays plain in this colour, because the owner's own name is painted on it by Hubs.
static func build(far_: MeshBuilder, near_: MeshBuilder, W: float, D: float, H: float, t: String, col: Color, sd: int, own := NONE) -> void:
	var i := TRADE.find(t); var r := RandomNumberGenerator.new(); r.seed = sd; var s := -1.0 if sd % 2 else 1.0; var u := wall(i); var g := at(IN)
	if W < 4.4: var part := W / 4.6; u = Rect2(u.position.x + u.size.x * (1.0 - part) * ((sd / 2) % 3) * 0.5, u.position.y, u.size.x * part, u.size.y)
	if (sd / 2) % 2 and not t in ["tea", "mess", "fish", "chicken", "coffee", "rice", "grocery", "medical", "books", "toys", "xerox"]: u = flip(u)      # writing must not stand mirrored
	var x := W / 2 - 0.20; var top := H - 0.42
	far_.quad(M, Vector3(-x, 0.06, -D), Vector3(x, 0.06, -D), Vector3(x, top, -D), Vector3(-x, top, -D), g, Color(0.72, 0.72, 0.72, IN * 0.8), u)
	var q := cut(t, 0.05, 0.0, 1.35, 2.7); var dk := Color(0.80, 0.80, 0.80, IN * 0.75)
	far_.quad(M, Vector3(-x, 0.06, 0), Vector3(-x, 0.06, -D), Vector3(-x, top, -D), Vector3(-x, top, 0), dk, Color(0.6, 0.6, 0.6, IN * 0.6), q); far_.quad(M, Vector3(x, 0.06, -D), Vector3(x, 0.06, 0), Vector3(x, top, 0), Vector3(x, top, -D), dk, Color(0.6, 0.6, 0.6, IN * 0.6), cut(t, 3.2, 0.0, 1.35, 2.7))
	var w0 := sw("white", Rect2(0.4, 0.4, 0.2, 0.2)); far_.quad(M, Vector3(-x, top, -D), Vector3(x, top, -D), Vector3(x, top, 0), Vector3(-x, top, 0), Color(0.86, 0.85, 0.80, 0.5), NONE, w0); box(far_, Vector3(0, top - 0.05, -D * 0.55), Vector3(minf(1.2, W * 0.4), 0.05, 0.07), Color(1, 0.98, 0.92, 1), "fbd")
	far_.quad("paving", Vector3(-W / 2, 0.06, 0), Vector3(W / 2, 0.06, 0), Vector3(W / 2, 0.06, -D), Vector3(-W / 2, 0.06, -D), Color(0.82, 0.76, 0.70))
	for k in [-1, 1]: far_.box("plaster", Vector3(k * (W / 2 - 0.09), H / 2 - 0.2, -0.10), Vector3(0.18, H + 0.4, 0.20), col, "flr", true)
	far_.box("concrete", Vector3(0, -0.17, 0.02), Vector3(W, 0.46, 0.08), Color(0.62, 0.58, 0.52), "ft"); far_.box("shutter", Vector3(0, H - 0.34, -0.08), Vector3(W - 0.36, 0.30, 0.1), Color(0.50, 0.56, 0.60), "fbd")
	# the counter, with a way in beside it
	var cw := clampf(W - 1.35, 1.2, 3.2); var cx := s * (W / 2 - 0.22 - cw / 2); var cz := -minf(0.42, D * 0.45); var open := t in ["salon", "footwear", "silks", "readymade", "electronics", "cycle", "vessels", "bags", "flower"]; if open: cw = minf(cw, 1.5); cx = s * (W / 2 - 0.24 - cw / 2)
	var fr := front(COUNTER[t]); fr = Rect2(fr.position, Vector2(fr.size.x * minf(1.0, cw / 3.6), fr.size.y)); box(far_, Vector3(cx, 0.52, cz), Vector3(cw, 0.92, 0.46), at(IN), "flrt", fr)
	_board(far_, W, H, t, sd, own); if t != "jewel" and r.randf() < 0.72: _awning(far_, W, H, sd); WaterFx.drip(near_, Vector3(-W / 2 + 0.1, H - 0.92, 0.92 + 0.1 * (sd % 5)), Vector3(W / 2 - 0.1, H - 0.92, 0.92 + 0.1 * (sd % 5)), H - 1.0, (sd % 97) / 97.0)
	else: WaterFx.drip(near_, Vector3(-W / 2 + 0.1, H - 0.26, 0.24), Vector3(W / 2 - 0.1, H - 0.26, 0.24), H - 0.3, (sd % 97) / 97.0)
	_step(far_, near_, W, D, H, t, r, s, cx, cw, cz)
static func _board(b: MeshBuilder, W: float, H: float, t: String, sd: int, own: Color) -> void:
	var sw_ := minf(W - 0.14, 6.4); var sh := minf(sw_ * 0.1875, 1.06); var y := H - 0.24
	if own.a > 0.0: b.box("signpaint", Vector3(0, y + 0.46, 0.12), Vector3(sw_, 0.92, 0.2), own, "ftdlr"); b.box("signpaint", Vector3(0, y + 0.02, 0.13), Vector3(sw_, 0.05, 0.21), Color(0.95, 0.88, 0.62), "fd"); b.box("signpaint", Vector3(0, y + 0.90, 0.13), Vector3(sw_, 0.05, 0.21), Color(0.95, 0.88, 0.62), "ft"); return
	b.box("flat", Vector3(0, y + sh / 2, 0.10), Vector3(sw_ + 0.08, sh + 0.08, 0.2), Color(0.16, 0.16, 0.18), "tdlr"); var i := TRADE.find(t); var second := i >= 16 or (sd / 7) % 2 == 1; var k := i if not second else (i - 16 if i >= 16 else i + 16)
	b.quad("signs2" if second else "signs", Vector3(-sw_ / 2, y, 0.21), Vector3(sw_ / 2, y, 0.21), Vector3(sw_ / 2, y + sh, 0.21), Vector3(-sw_ / 2, y + sh, 0.21), Color.WHITE, NONE, Rect2((k % 2) * 0.5, (k / 2) * 0.0625, 0.5, 0.0625) if second else Rect2((k % 2) * 0.5, (k / 2) * 0.09375, 0.5, 0.09375))
static func _awning(b: MeshBuilder, W: float, H: float, sd: int) -> void:
	var a := Color.from_hsv(fposmod(sd * 0.377, 1.0), 0.62, 0.58); var a2 := Color(0.88, 0.86, 0.78) if sd % 5 < 3 else a.darkened(0.25); var n := 6; var aw := (W - 0.2) / n; var out := 0.9 + 0.1 * (sd % 5); var y := H - 0.30
	for k in n: var c := a if k % 2 else a2; var x := -W / 2 + 0.1 + k * aw; b.quad("flat", Vector3(x, y - 0.46, out), Vector3(x + aw, y - 0.46, out), Vector3(x + aw, y, 0), Vector3(x, y, 0), c); b.quad("flat", Vector3(x + aw, y - 0.47, out), Vector3(x, y - 0.47, out), Vector3(x, y - 0.01, 0), Vector3(x + aw, y - 0.01, 0), c.darkened(0.35)); b.quad("flat", Vector3(x, y - 0.62, out + 0.01), Vector3(x + aw, y - 0.62, out + 0.01), Vector3(x + aw, y - 0.46, out), Vector3(x, y - 0.46, out), c.darkened(0.1))
## What stands on the step and hangs under the roof: this is what tells you the trade from a moving car.
static func _step(F: MeshBuilder, b: MeshBuilder, W: float, D: float, H: float, t: String, r: RandomNumberGenerator, s: float, cx: float, cw: float, cz: float) -> void:
	var y := H - 0.52; var z := 0.10; var x0 := -W / 2 + 0.24; var x1 := W / 2 - 0.24; var ct := 0.99; var L := cx - cw / 2; var d := -s; var free := d * (W / 2 - 0.75)      # free: the side without the counter
	match t:
		"tea":
			table(F, Vector3(cx, 0, 0.42), minf(cw, 1.7), 0.55, 0.82, STEEL); pot(F, Vector3(cx - 0.45, 0.86, 0.42), 0.21, BRASS, 1); box(b, Vector3(cx - 0.45, 0.85, 0.42), Vector3(0.36, 0.05, 0.36), Color(0.12, 0.12, 0.13, 0)); turn(b, Vector3(cx - 0.45, 0.84, 0.42), [Vector2(0.10, 0), Vector2(0.13, 0.03)], 8, Color(0.25, 0.55, 1.0, 1)); pot(b, Vector3(cx + 0.05, 0.84, 0.42), 0.13, STEEL, 0)
			for i in 8: var p := Vector3(cx + 0.30 + (i % 4) * 0.10, 0.82, 0.32 + (i / 4) * 0.13); turn(b, p, [Vector2(0.026, 0), Vector2(0.034, 0.075)], 7, Color(0.58, 0.30, 0.12, 0.2)); turn(b, p + Vector3(0, 0.075, 0), [Vector2(0.034, 0), Vector2(0.037, 0.03)], 7, Color(0.80, 0.86, 0.88, 0.2))
			for i in 4: _jar(b, Vector3(L + 0.25 + i * 0.27, ct, cz), 0.115, 0.30, i)
			strips(b, x0, x1, y, z, r); bananas(b, Vector3(free, y - 0.45, 0.16), true); table(b, Vector3(free, 0, 0.85), 1.1, 0.26, 0.42, WOOD)
		"mess": standee(F, Vector3(free, 0, 0.45), 0.62, 1.05, cut("mess", 0.15, 1.65, 1.6, 0.85)); for i in 3: pot(b, Vector3(L + 0.35 + i * 0.5, ct, cz), 0.18, STEEL, 1)
		"grocery":
			for i in 4: sack(F if i < 2 else b, Vector3(cx + s * (cw / 2 - 0.24 - i * 0.50), 0, 0.40 + 0.04 * (i % 2)), 0.22, 0.52, ["rice", "dal", "dchilli", "potato"][(i + int(cw * 10)) % 4], i % 2)
			strips(b, x0, x1, y, z, r, 0.8); strips(b, x0 + 0.1, x1, y, z - 0.12, r, 0.6); for i in 5: _jar(b, Vector3(L + 0.2 + i * 0.26, ct, cz), 0.11, 0.28, i + 1)
			bananas(b, Vector3(free, y - 0.5, 0.2), r.randf() < 0.5)
		"books":
			box(F, Vector3(cx, 0.45, 0.40), Vector3(minf(cw, 1.8), 0.9, 0.40), WOOD, "lr"); for i in 3: pic(F, Vector3(cx, 0.24 + i * 0.32, 0.52 - i * 0.10), minf(cw, 1.8), 0.34, Rect2(sw("covers").position, sw("covers").size * Vector2(1, 0.5 if i % 2 else 1.0)), at(0.1), 0.06)
			for i in 6: pic(b, Vector3(x0 + 0.3 + i * (W - 1.0) / 5, y - 0.22, z), 0.26, 0.36, sw("covers", Rect2((i % 3) / 3.0, (i / 3) * 0.5, 0.33, 0.49)))
		"medical":
			for k in [Vector3(0.62, 0.20, 0.10), Vector3(0.20, 0.62, 0.10)]: box(F, Vector3(d * (W / 2 - 0.42), H - 0.95, 0.75), k, Color(0.10, 0.80, 0.30, 1), "fblrtd")
			box(F, Vector3(d * (W / 2 - 0.42), H - 0.62, 0.38), Vector3(0.04, 0.04, 0.75), STEEL, "lrt"); box(b, Vector3(cx + 0.3, ct + 0.12, cz), Vector3(0.4, 0.24, 0.05), at(0.3), "flrt", cut("medical", 1.0, 0.42, 0.8, 0.5)); standee(b, Vector3(free, 0, 0.40), 0.5, 0.8, cut("medical", 2.0, 1.06, 0.8, 1.2), Color(0.05, 0.42, 0.22, 0)); box(b, Vector3(cx - 0.5, 0.18, 0.35), Vector3(0.6, 0.36, 0.4), Color(0.62, 0.45, 0.28, 0))
		"icecream":
			box(F, Vector3(cx, 0.46, 0.44), Vector3(minf(cw, 1.7), 0.86, 0.60), at(0.25), "flrt", front(10)); turn(F, Vector3(free, 0.0, 0.42), [Vector2(0.03, 0.02), Vector2(0.24, 0.95)], 10, Color(0.80, 0.52, 0.26, 0.1), sw("jute")); for q in [[-0.09, 1.02, Color(0.95, 0.60, 0.68, 0.15)], [0.10, 1.04, Color(0.96, 0.92, 0.78, 0.15)], [0.0, 1.22, Color(0.42, 0.24, 0.14, 0.1)]]: ball(F, Vector3(free + q[0], q[1], 0.42), 0.19, q[2])
			for i in 3: pic(b, Vector3(x0 + 0.5 + i * 0.75, y - 0.18, z), 0.6, 0.34, cut("icecream", 0.15 + 0.85 * i, 1.55, 0.7, 0.8), at(0.2))
		"silks":
			for k in int((W - 0.6) / 0.42): if absf(x0 + 0.25 + k * 0.42) > 0.55: cloth(F if k % 2 == 0 else b, Vector3(x0 + 0.25 + k * 0.42, y + 0.05, z + 0.03 * (k % 2)), 0.38, 1.25 + 0.2 * (k % 3), r)
			doll(b, Vector3(free, 0.06, 0.12), r, true); doll(b, Vector3(cx, 0.0, 0.46), r, true)
		"mobile":
			for i in 3: standee(F if i == 0 else b, Vector3(cx + (i - 1) * 0.68, 0, 0.38), 0.56, 0.98, cut("mobile", 0.05 + i * 1.17, 2.28, 0.9, 0.4), [Color(0.08, 0.25, 0.70, 0), Color(0.90, 0.35, 0.05, 0), Color(0.5, 0.05, 0.4, 0)][i])
			var n := int((W - 0.6) / 0.2); for i in n: box(b, Vector3(x0 + 0.1 + i * 0.2, y - 0.14 - 0.05 * (i % 2), z), Vector3(0.10, 0.20, 0.012), Color.from_hsv(fposmod(i * 0.23, 1.0), 0.75, 0.75, 0.15), "f"); box(b, Vector3(x0 + 0.1 + i * 0.2, y - 0.14 - 0.05 * (i % 2), z + 0.008), Vector3(0.05, 0.13, 0.004), Color(0.03, 0.03, 0.04, 0.0), "f")
		"cycle":
			for i in 5: _ring(b, Vector3(x0 + 0.35 + i * (W - 1.2) / 4.0, y - 0.32, z + 0.05), 0.31)
			_cycle(b, Vector3(cx, 0, 0.55), Color(0.65, 0.05, 0.05, 0.1)); _cycle(b, Vector3(cx - d * -0.2, 0, 0.85), Color(0.05, 0.20, 0.55, 0.1)); for i in 3: _ring(b, Vector3(free, 0.36, 0.25 + i * 0.10), 0.34)
		"flower":
			garlands(b, x0, x1, y, z, r); garlands(F, x0 + 0.08, x1, y - 0.02, z - 0.12, r, 0.34)
			for i in 3: crate(F, Vector3(cx + (i - 1) * 0.62, 0.30, 0.45), 0.58, 0.55, 0.30, ["marigold", "rose", "jasmine"][i], Color(0.30, 0.42, 0.20, 0))
			box(F, Vector3(cx, 0.15, 0.45), Vector3(1.9, 0.3, 0.5), WOOD, "flr")
			for i in 2: turn(b, Vector3(free + i * 0.32 * s, 0, 0.42), [Vector2(0.11, 0), Vector2(0.15, 0.34)], 9, Color(0.10, 0.30, 0.60, 0)); ball(b, Vector3(free + i * 0.32 * s, 0.44, 0.42), 0.17, [Color(0.75, 0.05, 0.12, 0.1), Color(0.95, 0.92, 0.84, 0.1)][i])
		"bakery":
			box(F, Vector3(cx, 0.46, 0.34), Vector3(cw, 0.92, 0.44), at(0.45), "flrt", Rect2(front(3).position, front(3).size * Vector2(cw / 3.6, 1))); for i in int(cw / 0.30): _jar(b, Vector3(L + 0.18 + i * 0.29, 0.92, 0.34), 0.12, 0.30, i)
			strips(b, x0, x1, y, z, r, 0.4); standee(b, Vector3(free, 0, 0.40), 0.5, 0.85, cut("fastfood", 1.2, 1.62, 1.05, 0.88))
		"tailor":
			for i in 5: shirt(b, Vector3(x0 + 0.4 + i * (W - 1.2) / 4.0, y + 0.02, z), Color.from_hsv(r.randf(), r.randf_range(0.1, 0.6), r.randf_range(0.4, 0.9), 0.1), sw("saree%d" % (i % 4)) if i % 2 else Rect2())
			table(F, Vector3(cx, 0, 0.44), 1.15, 0.5, 0.74, WOOD); box(b, Vector3(cx + 0.12, 0.96, 0.44), Vector3(0.42, 0.09, 0.10), Color(0.03, 0.03, 0.04, 0.0)); box(b, Vector3(cx - 0.12, 0.85, 0.44), Vector3(0.08, 0.22, 0.10), Color(0.03, 0.03, 0.04, 0.0)); box(b, Vector3(cx + 0.28, 0.85, 0.44), Vector3(0.10, 0.22, 0.12), Color(0.03, 0.03, 0.04, 0.0)); _ring(b, Vector3(cx + 0.36, 0.92, 0.46), 0.09); cloth(b, Vector3(cx - 0.35, 0.78, 0.70), 0.42, 0.55, r); doll(b, Vector3(free, 0.06, 0.05), r, false)
		"xerox": standee(F, Vector3(free, 0, 0.42), 0.6, 1.0, cut("xerox", 0.1, 1.62, 1.0, 0.75), Color(0.05, 0.40, 0.45, 0)); strips(b, x0, x1, y, z, r, 0.45); box(b, Vector3(cx, 0.32, 0.36), Vector3(1.3, 0.64, 0.4), at(0.1), "flrt", cut("xerox", 0.45, 0.05, 1.2, 0.85))
		"hardware":
			for i in 4: turn(F if i < 2 else b, Vector3(cx + (i - 1.5) * 0.44, 0, 0.42), [Vector2(0.13, 0), Vector2(0.18, 0.32), Vector2(0.19, 0.33)], 10, [Color(0.08, 0.28, 0.70, 0), Color(0.75, 0.08, 0.06, 0), Color(0.08, 0.45, 0.20, 0), Color(0.92, 0.55, 0.06, 0)][i])
			for i in 3: pic(b, Vector3(x0 + 0.5 + i * 0.95, y - 0.28, z), 0.85, 0.5, cut("hardware", 0.05 + i * 0.85, 1.42, 0.85, 0.5), at(0.15))
			for i in 7: box(b, Vector3(free + (i - 3) * 0.05, 1.15, 0.12), Vector3(0.035, 2.2, 0.035), [Color(0.82, 0.82, 0.80, 0), Color(0.20, 0.35, 0.62, 0), Color(0.55, 0.55, 0.52, 0)][i % 3], "flr")
			for i in 6: turn(b, Vector3(L + 0.2 + (i % 3) * 0.3, ct + (i / 3) * 0.22, cz), [Vector2(0.10, 0), Vector2(0.10, 0.20), Vector2(0, 0.21)], 9, at(0.3), Rect2(cut("hardware", 0.1 + i * 0.31, 0.02, 0.30, 0.36)))
		"rice":
			for i in 5: sack(F if i < 3 else b, Vector3(cx + s * (cw / 2 - 0.24 - i * 0.50), 0, 0.42), 0.23, 0.55, ["rice", "dal", "rice", "dchilli", "rice"][i], 1 - i % 2)
			for i in 6: box(b, Vector3(free, 0.12 + i * 0.17, 0.10), Vector3(0.75, 0.16, 0.44), at(0.1), "flrt", sw("sackprint", Rect2(0, 0.15, 1, 0.65)))
		"fish":
			table(F, Vector3(cx, 0, 0.45), minf(cw, 1.9), 0.70, 0.76, STEEL); mound(F, Vector3(cx, 0.76, 0.45), minf(cw, 1.9) * 0.94, 0.64, 0.07, "fish", 0.10); for i in 2: turn(b, Vector3(free + i * 0.4 * s, 0, 0.42), [Vector2(0.16, 0), Vector2(0.22, 0.30), Vector2(0.23, 0.31)], 10, Color(0.08, 0.35, 0.70, 0)); mound(b, Vector3(free + i * 0.4 * s, 0.22, 0.42), 0.32, 0.32, 0.08, "fish")
			_scale(b, Vector3(cx + cw * 0.3, ct, cz))
		"vegetables":
			var K := ["tomato", "greens", "onion", "potato", "carrot", "chilli", "brinjal", "cabbage", "lemon", "coconut", "orange", "apple", "mango"]; var o := r.randi() % 13; var n := int((W - 1.3) / 0.56); for j in 2: for i in n: crate(F, Vector3(cx + (i - (n - 1) / 2.0) * 0.56, 0.12 + j * 0.30, 0.72 - j * 0.42), 0.54, 0.44, 0.22, K[(o + i + j * 5) % 13])
			box(F, Vector3(cx, 0.16, 0.30), Vector3(n * 0.56, 0.32, 0.40), WOOD, "flr"); box(F, Vector3(cx, 0.06, 0.72), Vector3(n * 0.56, 0.12, 0.40), WOOD, "flr")
			for i in 3: bananas(b, Vector3(cx + (i - 1) * 0.8, y - 0.42, z + 0.05), i != 1)
			_scale(b, Vector3(cx + cw * 0.3, ct, cz)); sack(b, Vector3(free, 0, 0.45), 0.24, 0.42, K[(o + 3) % 13])
		"jewel":
			box(F, Vector3(0, 0.02, 0.40), Vector3(1.5, 0.05, 0.9), Color(0.55, 0.02, 0.05, 0), "flrt"); for k in [-1, 1]: box(F, Vector3(k * (W / 2 - 0.28), 1.42, -0.06), Vector3(0.22, 2.7, 0.18), Color(0.92, 0.66, 0.22, 0.75), "flr"); standee(b, Vector3(k * (W / 2 - 0.62), 0, 0.35), 0.62, 1.15, cut("jewel", 0.3 if k < 0 else 2.6, 0.95, 0.85, 1.1), Color(0.75, 0.50, 0.15, 0.75))
			box(F, Vector3(0, H - 0.56, 0.02), Vector3(W - 0.5, 0.05, 0.05), Color(1, 0.85, 0.5, 1), "fd"); garlands(b, x0, x1, y + 0.1, z, r, 0.55)
		"salon":
			pic(F, Vector3(free, 1.35, 0.05), 0.7, 1.0, cut("salon", 0.9, 1.0, 0.75, 1.0), at(0.2)); for i in 3: pic(b, Vector3(cx + (i - 1) * 0.6, y - 0.12, z), 0.5, 0.5, cut("salon", 1.33 if i % 2 else 2.92, 1.33, 0.34, 0.42), at(0.2))
			table(b, Vector3(cx, 0, 0.62), 1.3, 0.34, 0.42, Color(0.10, 0.12, 0.35, 0))
		"electronics":
			for i in 2: box(F, Vector3(cx + (i - 0.5) * 0.8, 0.50, 0.35), Vector3(0.62, 0.98, 0.5), at(0.15), "flrt", cut("electronics", 0.07 + i * 0.75, 0.0, 0.66, 0.95) if i == 0 else cut("electronics", 3.13, 0.0, 0.66, 1.0))
			box(F, Vector3(cx, 1.42, 0.22), Vector3(1.3, 0.76, 0.06), at(0.5), "flrt", cut("electronics", 0.06, 1.75, 1.05, 0.61)); box(b, Vector3(cx, 1.0, 0.22), Vector3(0.5, 0.05, 0.25), Color(0.03, 0.03, 0.03, 0))
			for i in 3: box(b, Vector3(free, 0.24 + i * 0.46, 0.32), Vector3(0.62 - i * 0.08, 0.44, 0.44), Color(0.66, 0.48, 0.30, 0), "flrt")
			_fan(b, Vector3(free - d * 0.75, 0, 0.35))
		"footwear":
			for i in 3: box(F, Vector3(cx, 0.22 + i * 0.30, 0.62 - i * 0.18), Vector3(minf(cw + 0.3, 2.0), 0.03, 0.24), Color(0.85, 0.85, 0.82, 0.1), "ft"); pic(F, Vector3(cx, 0.36 + i * 0.30, 0.62 - i * 0.18), minf(cw + 0.3, 2.0), 0.24, cut("footwear", 0.2, 0.44 + i * 0.33, 2.0, 0.24), at(0.15), 0.07)
			box(F, Vector3(cx, 0.45, 0.30), Vector3(minf(cw + 0.3, 2.0), 0.9, 0.3), Color(0.25, 0.25, 0.28, 0), "lr"); for i in 6: box(b, Vector3(free + (i % 2) * 0.33 * s, 0.08 + (i / 2) * 0.13, 0.35), Vector3(0.31, 0.12, 0.22), [Color(0.80, 0.26, 0.07, 0), Color(0.88, 0.86, 0.80, 0), Color(0.10, 0.18, 0.42, 0)][i % 3])
			for i in 5: for k in [-0.05, 0.05]: box(b, Vector3(x0 + 0.4 + i * (W - 1.2) / 4.0 + k, y - 0.14, z), Vector3(0.085, 0.26, 0.03), Color.from_hsv(i * 0.21, 0.65, 0.45, 0.1), "flr")
		"sweets":
			box(F, Vector3(cx, 0.46, 0.34), Vector3(cw, 0.92, 0.44), at(0.5), "flrt", Rect2(front(2).position, front(2).size * Vector2(cw / 3.6, 1))); for i in int(cw / 0.42): crate(b, Vector3(L + 0.25 + i * 0.42, 0.92, 0.34), 0.38, 0.38, 0.05, ["laddu", "bun", "laddu", "dal"][i % 4], STEEL)
			garlands(b, x0, x1, y + 0.1, z, r, 0.5); turn(b, Vector3(free, 0, 0.42), [Vector2(0.18, 0), Vector2(0.18, 0.5), Vector2(0.40, 0.66), Vector2(0.43, 0.76)], 12, Color(0.10, 0.10, 0.11, 0)); mound(b, Vector3(free, 0.66, 0.42), 0.6, 0.6, 0.06, "laddu")
		"toys":
			for i in 7: ball(b, Vector3(x0 + 0.3 + i * (W - 0.9) / 6.0, y - 0.18 - 0.14 * (i % 2), z + 0.08), 0.14, Color.from_hsv(i * 0.17, 0.80, 0.85, 0.1))
			turn(F, Vector3(cx, 0, 0.45), [Vector2(0.32, 0), Vector2(0.40, 0.42)], 12, Color(0.90, 0.80, 0.15, 0)); for i in 7: ball(F if i < 4 else b, Vector3(cx + cos(i * 0.9) * 0.22 * float(i > 0), 0.50 + 0.10 * float(i == 0), 0.45 + sin(i * 0.9) * 0.22 * float(i > 0)), 0.14, Color.from_hsv(i * 0.29, 0.8, 0.85, 0.1))
			for i in 2: box(b, Vector3(free, 0.25 + i * 0.42, 0.34), Vector3(0.62, 0.42, 0.3), at(0.1), "flrt", cut("toys", 0.3 + i * 1.8, 0.62 + i * 0.5, 0.9, 0.42))
		"juice":
			for i in 3: crate(F, Vector3(cx + (i - 1) * 0.60, 0.42, 0.42), 0.58, 0.5, 0.24, ["orange", "apple", "mango"][i], Color(0.85, 0.30, 0.06, 0))
			box(F, Vector3(cx, 0.21, 0.42), Vector3(1.8, 0.42, 0.44), Color(0.92, 0.70, 0.12, 0), "flr"); for i in 4: ball(b, Vector3(x0 + 0.4 + i * (W - 1.0) / 3.0, y - 0.22, z), 0.13, Color(0.60, 0.38, 0.08, 0.05)); turn(b, Vector3(x0 + 0.4 + i * (W - 1.0) / 3.0, y - 0.12, z), [Vector2(0.03, 0), Vector2(0.09, 0.14), Vector2(0, 0.06)], 6, Color(0.14, 0.36, 0.10, 0.05))
			for i in 4: turn(b, Vector3(L + 0.25 + i * 0.2, ct, cz), [Vector2(0.05, 0), Vector2(0.07, 0.24)], 9, [Color(0.95, 0.5, 0.05, 0.4), Color(0.75, 0.08, 0.10, 0.4), Color(0.55, 0.75, 0.15, 0.4), Color(0.92, 0.80, 0.3, 0.4)][i])
		"vessels":
			for j in 3: for i in 4 - j: pot(F if j == 0 else b, Vector3(cx + (i - (3 - j) / 2.0) * 0.42, j * 0.27, 0.45), 0.20, BRASS if (i + j) % 4 == 1 else STEEL, (i + j) % 2)
			for i in 6: pot(b, Vector3(x0 + 0.35 + i * (W - 1.0) / 5.0, y - 0.30, z), 0.11, STEEL if i % 3 else BRASS, 0)
			for i in 3: pot(b, Vector3(free, i * 0.31, 0.42), 0.22 - i * 0.03, BRASS, 0)
		"chicken":
			for i in 2: box(F, Vector3(cx + (i - 0.5) * 0.82, 0.34, 0.42), Vector3(0.78, 0.66, 0.5), Color(0.35, 0.36, 0.38, 0), "flrt"); for k in 6: box(b, Vector3(cx + (i - 0.5) * 0.82 - 0.32 + k * 0.128, 0.34, 0.675), Vector3(0.018, 0.62, 0.012), STEEL, "f"); if k < 4: ball(b, Vector3(cx + (i - 0.5) * 0.82 - 0.26 + k * 0.17, 0.20 + 0.22 * (k % 2), 0.60), 0.085, Color(0.92, 0.89, 0.82, 0.05))
			_scale(b, Vector3(cx + cw * 0.3, ct, cz))
		"sports":
			turn(F, Vector3(cx + 0.4, 0, 0.42), [Vector2(0.26, 0), Vector2(0.32, 0.45)], 10, Color(0.06, 0.25, 0.55, 0)); for i in 5: ball(F, Vector3(cx + 0.4 + cos(i * 1.57) * 0.17 * float(i > 0), 0.52 + 0.12 * float(i == 0), 0.42 + sin(i * 1.57) * 0.17 * float(i > 0)), 0.13, [Color(0.90, 0.42, 0.06, 0), Color(0.92, 0.92, 0.90, 0), Color(0.95, 0.82, 0.10, 0)][i % 3])
			for i in 5: shirt(b, Vector3(x0 + 0.4 + i * (W - 1.2) / 4.0, y + 0.02, z), Color.from_hsv(i * 0.19 + 0.55, 0.8, 0.65, 0.1))
			for i in 5: box(b, Vector3(cx - 0.5 + i * 0.13, 0.42, 0.36), Vector3(0.11, 0.58, 0.05), Color(0.80, 0.62, 0.38, 0), "flrt"); box(b, Vector3(cx - 0.5 + i * 0.13, 0.84, 0.36), Vector3(0.035, 0.26, 0.035), Color(0.1, 0.1, 0.4, 0), "flr")
		"computers": standee(F, Vector3(free, 0, 0.40), 0.6, 1.05, cut("computers", 0.2, 1.72, 0.75, 0.44), Color(0.06, 0.20, 0.50, 0)); for i in 3: box(b, Vector3(cx + (i - 1) * 0.55, 0.22, 0.36), Vector3(0.5, 0.42, 0.36), at(0.1), "flrt", cut("computers", 0.05 + i * 0.94, 0.0, 0.45, 0.4)); pic(b, Vector3(cx + (i - 1) * 0.8, y - 0.14, z), 0.7, 0.4, cut("computers", 0.2 + i * 0.85, 1.72, 0.75, 0.44), at(0.3))
		"readymade":
			var n := int((W - 0.6) / 0.46); for i in n: shirt(F if i % 2 == 0 else b, Vector3(x0 + 0.3 + i * 0.46, y + 0.02, z), Color.from_hsv(r.randf(), r.randf_range(0.15, 0.75), r.randf_range(0.35, 0.92), 0.1))
			doll(b, Vector3(free, 0.0, 0.40), r, false); doll(b, Vector3(cx - 0.3, 0.0, 0.42), r, false); box(F, Vector3(cx + 0.55, 0.40, 0.42), Vector3(0.9, 0.78, 0.5), at(0.1), "flrt", cut("readymade", 0.1, 0.05, 1.3, 0.62))
		"bags":
			for i in 6: var c := [Color(0.35, 0.16, 0.07, 0.05), Color(0.05, 0.05, 0.07, 0.05), Color(0.60, 0.08, 0.10, 0.05), Color(0.10, 0.20, 0.40, 0.05), Color(0.70, 0.50, 0.30, 0.05), Color(0.25, 0.35, 0.20, 0.05)][i] as Color; var p := Vector3(x0 + 0.35 + i * (W - 1.0) / 5.0, y - 0.32, z + 0.03); box(b, p, Vector3(0.32, 0.38 if i % 2 else 0.26, 0.16), c, "flrtd"); box(b, p + Vector3(0, -0.06, 0.09), Vector3(0.22, 0.15, 0.03), c.lightened(0.12), "flrt"); box(b, p + Vector3(0, 0.26, 0), Vector3(0.16, 0.14, 0.015), c.darkened(0.3), "f")
			for i in 3: var c := [Color(0.08, 0.18, 0.45, 0.05), Color(0.55, 0.06, 0.07, 0.05), Color(0.10, 0.36, 0.32, 0.05)][i] as Color; box(F, Vector3(cx + (i - 1) * 0.55, 0.40, 0.40), Vector3(0.46, 0.68, 0.26), c); for k in 4: box(b, Vector3(cx + (i - 1) * 0.55 - 0.16 + k * 0.107, 0.40, 0.54), Vector3(0.03, 0.60, 0.02), c.darkened(0.25), "flr")
		"coffee": standee(F, Vector3(free, 0, 0.45), 0.55, 0.95, cut("coffee", 0.25, 1.6, 1.7, 0.95), Color(0.30, 0.17, 0.08, 0)); _cafe(F, b, Vector3(cx, 0, 0.62), WOOD); pot(b, Vector3(L + 0.3, ct, cz), 0.14, BRASS, 1); for i in 5: turn(b, Vector3(L + 0.65 + i * 0.13, ct, cz + 0.06), [Vector2(0.03, 0), Vector2(0.045, 0.08)], 8, Color(0.92, 0.90, 0.86, 0.3))
		"fastfood": standee(F, Vector3(free, 0, 0.45), 0.60, 1.0, cut("fastfood", [0.05, 1.20, 2.35, 3.50][int(cw * 100) % 4], 1.62, 1.05, 0.88), Color(0.70, 0.08, 0.05, 0)); _cafe(F, b, Vector3(cx, 0, 0.62), Color(0.75, 0.10, 0.06, 0)); for i in 3: pic(b, Vector3(cx + (i - 1) * 0.75, y - 0.18, z), 0.66, 0.44, cut("fastfood", 0.1 + 1.15 * i, 1.62, 1.0, 0.88), at(0.4))
static func _jar(b: MeshBuilder, c: Vector3, r: float, h: float, i: int) -> void:
	turn(b, c, [Vector2(r * 0.95, 0), Vector2(r, h * 0.5), Vector2(r * 0.92, h * 0.82), Vector2(r * 0.7, h * 0.86)], 9, Color(1, 1, 1, 0.35), sw(["bun", "laddu", "dal", "potato", "dchilli"][i % 5], Rect2(0.1, 0.1, 0.6, 0.6))); turn(b, c + Vector3(0, h * 0.86, 0), [Vector2(r * 0.78, 0), Vector2(r * 0.78, h * 0.14), Vector2(0, h * 0.15)], 9, [Color(0.75, 0.06, 0.05, 0.2), Color(0.10, 0.30, 0.65, 0.2), Color(0.90, 0.70, 0.10, 0.2)][i % 3])
static func _ring(b: MeshBuilder, c: Vector3, r: float) -> void:      # a tyre seen from the street
	for i in 14: var a := TAU * i / 14; var e := TAU * (i + 1) / 14; var p := Vector3(cos(a), sin(a), 0); var q := Vector3(cos(e), sin(e), 0); b.quad(M, c + p * r * 0.86, c + p * r, c + q * r, c + q * r * 0.86, Color(0.035, 0.035, 0.04, 0), NONE, sw("white", Rect2(0.4, 0.4, 0.2, 0.2)))
static func _bar(b: MeshBuilder, p: Vector3, q: Vector3, w: float, col: Color) -> void: var d := (q - p).normalized(); var n := Vector3(-d.y, d.x, 0) * w / 2; b.quad(M, p - n, q - n, q + n, p + n, col, NONE, sw("white", Rect2(0.4, 0.4, 0.2, 0.2)))
static func _cycle(b: MeshBuilder, c: Vector3, col: Color) -> void:
	for x in [-0.52, 0.52]: _ring(b, c + Vector3(x, 0.34, 0), 0.34); for k in 4: var a := k * PI / 4; _bar(b, c + Vector3(x - cos(a) * 0.3, 0.34 - sin(a) * 0.3, -0.002), c + Vector3(x + cos(a) * 0.3, 0.34 + sin(a) * 0.3, -0.002), 0.008, STEEL)
	for q in [[-0.52, 0.34, -0.2, 0.80], [-0.52, 0.34, -0.08, 0.34], [-0.08, 0.34, -0.22, 0.90], [-0.20, 0.80, 0.34, 0.85], [-0.08, 0.34, 0.34, 0.80], [0.52, 0.34, 0.33, 0.98]]:
		var p := c + Vector3(q[0], q[1], 0.01); var e := c + Vector3(q[2], q[3], 0.01)
		if p.x > e.x: var m := p; p = e; e = m
		_bar(b, p, e, 0.04, col)
	box(b, c + Vector3(-0.22, 0.93, 0), Vector3(0.24, 0.05, 0.12), Color(0.04, 0.04, 0.04, 0)); box(b, c + Vector3(0.31, 1.0, 0), Vector3(0.04, 0.03, 0.5), STEEL)
static func _scale(b: MeshBuilder, c: Vector3) -> void: box(b, c + Vector3(0, 0.06, 0), Vector3(0.34, 0.12, 0.28), Color(0.60, 0.10, 0.08, 0.2)); turn(b, c + Vector3(0, 0.12, 0), [Vector2(0.04, 0), Vector2(0.18, 0.05)], 10, STEEL)
static func _fan(b: MeshBuilder, c: Vector3) -> void: turn(b, c, [Vector2(0.18, 0), Vector2(0.18, 0.03), Vector2(0.02, 0.06), Vector2(0.02, 1.1)], 8, Color(0.85, 0.85, 0.84, 0.1)); _ring(b, c + Vector3(0, 1.25, 0.05), 0.24); for k in 3: var a := k * TAU / 3 + 0.4; _bar(b, c + Vector3(0, 1.25, 0.03), c + Vector3(cos(a) * 0.2, 1.25 + sin(a) * 0.2, 0.03), 0.10, Color(0.10, 0.30, 0.60, 0.1))
static func _cafe(F: MeshBuilder, b: MeshBuilder, c: Vector3, col: Color) -> void:
	turn(F, c, [Vector2(0.17, 0), Vector2(0.03, 0.03), Vector2(0.03, 0.70), Vector2(0.30, 0.72), Vector2(0.30, 0.75), Vector2(0, 0.75)], 10, col)
	for s in [-1, 1]: turn(b, c + Vector3(s * 0.58, 0, 0), [Vector2(0.15, 0), Vector2(0.03, 0.02), Vector2(0.03, 0.44), Vector2(0.17, 0.46), Vector2(0.17, 0.50), Vector2(0, 0.50)], 9, col.lightened(0.12))
	turn(b, c + Vector3(0.08, 0.75, 0.05), [Vector2(0.03, 0), Vector2(0.045, 0.09)], 8, Color(0.92, 0.90, 0.86, 0.1))

# --- which wall is the front of a shop you can enter ------------------------------------------
## Finds the wall behind the door of every shop of the place, and the bay in it: f.front = {q: building, i: edge, k: bay, n: bays, mid, out, w, ref}.
static func find(P: Place) -> void:
	for f in P.head.get("facilities", []):
		if f.has("front") or not OF.has(f.t) or not f.has("p"): continue
		var p := Vector2(f.p[0], f.p[2]); var o := Vector2(sin(f.yaw), cos(f.yaw)); var best := {}; var bs := 2.6; var c := P.chunk_of(Vector3(p.x, 0, p.y))
		for cx in range(-1, 2):
			for cz in range(-1, 2):
				var s := P.span("bld", c + Vector2i(cx, cz))
				for q in range(s.x, s.x + s.y):
					var v0 := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; var style := P.bi[q * 6 + 3]; if not style in [0, 1, 7] or P.bv[v0].distance_to(p) > 90: continue
					for i in n:
						var a := P.bv[v0 + i]; var b := P.bv[v0 + (i + 1) % n]; var L := a.distance_to(b); if L < 2.6: continue
						var d := (b - a) / L; var nn := Vector2(-d.y, d.x); if nn.dot(o) < 0.80: continue
						var s1 := (p - a).dot(d); var off := (p - a).dot(nn); if s1 < -0.3 or s1 > L + 0.3 or off < -0.6: continue
						if absf(off - 0.7) + 0.2 * maxf(0.0, 0.4 - minf(s1, L - s1)) >= bs: continue
						var ref := ref_of(P, q); var m := (a + b) / 2; if P.bf[q * 4 + 1] + ref < ref + FH_MIN or absf(P.height(m.x, m.y) - ref) > 1.1: continue
						var flag := P.be[v0 + i] & 4 != 0 and style != 1; var k := maxi(1, roundi(L / 4.6)) if flag else maxi(1, int(L / 3.1)); var w := L / k; var j := clampi(int(s1 / w), 0, k - 1); var mid := a + d * w * (j + 0.5); if absf(P.height(mid.x, mid.y) - ref) > 0.8: continue
						bs = absf(off - 0.7) + 0.2 * maxf(0.0, 0.4 - minf(s1, L - s1)); best = {"q": q, "i": i, "k": j, "n": k, "w": w, "ref": ref, "mid": Vector3(mid.x, ref, mid.y), "out": Vector3(nn.x, 0, nn.y)}
		if best.is_empty() or P.head.facilities.any(func(e): return e != f and e.has("front") and e.front.q == best.q and e.front.i == best.i and e.front.k == best.k): continue
		f["front"] = best
	for f in P.head.get("facilities", []): if not f.has("front") and OF.has(f.t) and f.has("p"): _booth(P, f)
## No wall behind the door: the shop gets a small house of its own, as deep as the place behind it allows.
static func _booth(P: Place, f: Dictionary) -> void:
	var o := Vector2(sin(f.yaw), cos(f.yaw)); var d := Vector2(o.y, -o.x); var p := Vector2(f.p[0], f.p[2]) - o * 0.7; var room := 1.7; var W := 3.2; var c := P.chunk_of(Vector3(p.x, 0, p.y))
	for g in P.head.facilities: if g != f and g.has("p") and Vector2(g.p[0], g.p[2]).distance_to(p + o * 0.7) < 3.3 and (g.has("front") or not OF.has(g.t)): return
	for cx in range(-1, 2):
		for cz in range(-1, 2):
			var s := P.span("bld", c + Vector2i(cx, cz))
			for q in range(s.x, s.x + s.y):
				var v0 := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; if P.bv[v0].distance_to(p) > 90: continue
				for i in n:
					var a := P.bv[v0 + i]; var b := P.bv[v0 + (i + 1) % n]
					for x in [-1.5, -0.75, 0.0, 0.75, 1.5]: var h = Geometry2D.segment_intersects_segment(p + d * x + o * 0.3, p + d * x - o * 1.8, a, b); if h != null: room = minf(room, (p + d * x - h).dot(o) - 0.04)
	if room < 0.45: return
	for z in [0.0, -room]: for x in [-1.5, 0.0, 1.5]: var e: Vector2 = p + d * x + o * z; if P.on_road(Vector3(e.x, P.height(e.x, e.y), e.y), 0.2): return
	var y := P.height(p.x, p.y); f["front"] = {"q": -1, "i": -1, "k": -1, "n": 1, "w": W, "ref": y, "mid": Vector3(p.x, y, p.y), "out": Vector3(o.x, 0, o.y), "deep": minf(room, 1.6)}
const FH_MIN := 3.3
## The height of the ground floor of a building: the same rule as in ChunkBuilder.
static func ref_of(P: Place, q: int) -> float:
	var v0 := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; var g0 := P.bf[q * 4]; var g1 := P.bf[q * 4 + 2]; if g1 - g0 <= 0.5: return g1
	var best := 0.0; var m := Vector2.INF
	for i in n: var a := P.bv[v0 + i]; var b := P.bv[v0 + (i + 1) % n]; var L := a.distance_to(b) * (2 if P.be[v0 + i] & 2 else 1); if P.be[v0 + i] & 3 and L > best: best = L; m = (a + b) / 2
	return g1 if m == Vector2.INF else clampf(P.height(m.x, m.y) + 0.1, g0, g1)
