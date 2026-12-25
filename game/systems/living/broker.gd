class_name Broker extends Node3D
## The property dealer: an office with pictures of houses for sale, sizes and prices; look inside, bargain once, buy or rent.
## A board stands before every house that is for sale. Houses are doors of real buildings; that they are for sale is invented.
const WHERE := {"home": ["corner house", "house with a yard", "old family house"], "flat": ["first-floor flat", "flat near the market"], "villa": ["villa with a high hall", "white villa"], "pent": ["roof flat with a view"]}
const EXTRA := ["flat", "home", "villa", "home", "flat", "pent", "home"]
var main: Node
var _signs: Node3D
var _key := 0
var _t := 0.0
## A small drawing of the house, as the dealer pins it on his board.
class Pic extends Control:
	var f: Dictionary; var state := ""
	func _draw() -> void:
		var r := RandomNumberGenerator.new(); r.seed = hash(Vector2i(int(f.p[0]), int(f.p[2]))); var W := size.x; var H := size.y; var pal: Array = ChunkBuilder.PAL.get(state, ChunkBuilder.NORTH); var c: Color = pal[r.randi() % pal.size()]; var k: String = f.get("rk", "home"); var fl: int = {"home": 2, "flat": 4, "villa": 2, "pent": 5}[k]; var w := W * (0.78 if k in ["home", "villa"] else 0.56); var x := (W - w) / 2; var g := H - 9.0; var h := (g - 14.0) * minf(1.0, fl / 3.6)
		draw_rect(Rect2(0, 0, W, H), Color(0.55, 0.74, 0.90)); draw_rect(Rect2(0, g, W, H - g), Color(0.42, 0.52, 0.30)); draw_circle(Vector2(W * 0.88, 11), 6, Color(1, 0.93, 0.62)); draw_circle(Vector2(x - 5, g - 13), 10, Color(0.22, 0.44, 0.20)); draw_rect(Rect2(x - 6.5, g - 9, 3, 9), Color(0.35, 0.24, 0.15))
		draw_rect(Rect2(x, g - h, w, h), c); draw_rect(Rect2(x - 2, g - h - 4, w + 4, 5), c.lightened(0.35)); var n := 4 if k in ["home", "villa"] else 3; var fh := h / fl
		for i in fl: for j in n:
			var q := Rect2(x + w * (j + 0.22) / n, g - h + fh * (i + 0.22), w * 0.52 / n, fh * 0.52); if i == fl - 1 and j == 1: draw_rect(Rect2(q.position, Vector2(q.size.x, fh * 0.78)), Color(0.36, 0.20, 0.12)); continue
			draw_rect(q.grow(1.2), Color(0.95, 0.94, 0.90)); draw_rect(q, Color(0.20, 0.30, 0.38))
			if (i + j) % 3 == 0 and i < fl - 1: draw_rect(Rect2(q.position.x - 3, q.end.y, q.size.x + 6, 3), Color(0.25, 0.22, 0.20))
		if k == "home" and state in ["Kerala", "Tamil Nadu", "Karnataka"]: draw_colored_polygon(PackedVector2Array([Vector2(x - 5, g - h), Vector2(x + w + 5, g - h), Vector2(x + w * 0.76, g - h - 11), Vector2(x + w * 0.24, g - h - 11)]), Color(0.66, 0.32, 0.20))
		if k == "pent": draw_rect(Rect2(x + w * 0.2, g - h - 10, w * 0.6, 8), Color(0.55, 0.78, 0.86))
		draw_rect(Rect2(0, 0, W, H), Color(0.12, 0.08, 0.10), false, 2.0)

func _ready() -> void: _signs = Node3D.new(); add_child(_signs)
static func book() -> Dictionary:
	var D := Dwell.book(); if not D.has("deal"): D["deal"] = {}
	return D.deal
static func more(L: Life, H: Array) -> void:      # houses for sale, besides those that owners let
	var d: Array = L.doors(26, 60, 1100, 733, 1800.0); var n := 0
	for q in d:
		if n >= EXTRA.size(): return
		if H.any(func(h): return Vector2(h.p[0] - q.p[0], h.p[2] - q.p[2]).length() < 24): continue
		var k: String = EXTRA[n]; var s := absi(hash(Vector2i(int(q.p[0]), int(q.p[2])))); H.append({"t": "home", "n": "", "p": q.p, "yaw": q.yaw, "c": q.c, "rk": k, "guess": 1, "sale": true, "rent": {"home": 280, "flat": 130, "villa": 1450, "pent": 2300}[k] + (s % 9 - 3) * {"home": 20, "flat": 10, "villa": 110, "pent": 160}[k]}); n += 1
static func feet(f: Dictionary) -> int: return {"home": 1150, "flat": 620, "villa": 2900, "pent": 1850}[f.get("rk", "home")] + absi(hash(int(f.p[0]))) % 24 * 10
static func called(f: Dictionary) -> String: var o: Array = WHERE[f.get("rk", "home")]; return String(o[absi(hash(int(f.p[2]))) % o.size()]).capitalize()
static func make(F: Fair, st: Fair.Site) -> void:
	var b := MeshBuilder.new(); var y := F._y(st, 0, -2.0) + 0.12; var W := Color(0.94, 0.90, 0.80); var C := Color(0.10, 0.36, 0.38); b.box("tile", Vector3(0, y - 0.6, -1.2), Vector3(6.4, 1.3, 5.2), Color(0.72, 0.66, 0.58), "fblrt"); y += 0.05
	b.box("plaster", Vector3(0, y + 1.55, -3.7), Vector3(6.2, 3.1, 0.18), W, "fblr"); for s in [-1, 1]: b.box("plaster", Vector3(s * 3.02, y + 1.55, -1.7), Vector3(0.18, 3.1, 4.0), W, "fblr"); b.box("pane", Vector3(s * 2.1, y + 1.5, 0.28), Vector3(1.7, 2.4, 0.03), Color(0.75, 0.88, 0.90, 0.14), "f"); b.box("signpaint", Vector3(s * 2.1, y + 0.5, 0.30), Vector3(1.7, 0.4, 0.02), Color(0.10, 0.36, 0.38), "f"); b.box("wood", Vector3(s * 1.22, y + 1.5, 0.28), Vector3(0.08, 2.9, 0.10), Color(0.35, 0.21, 0.12), "fblr")
	b.box("concrete", Vector3(0, y + 3.18, -1.5), Vector3(6.8, 0.16, 5.4), W.darkened(0.1), "fblrtd"); b.box("signpaint", Vector3(0, y + 3.62, 1.14), Vector3(6.2, 0.78, 0.08), C, "fblrtd"); b.box("bulb", Vector3(0, y + 3.05, -1.5), Vector3(1.2, 0.05, 0.10), Color(0.95, 0.97, 1.0), "fblrd")
	b.box("wood", Vector3(0, y + 0.40, -2.1), Vector3(1.9, 0.78, 0.75), Color(0.42, 0.25, 0.14), "fblrt"); b.box("gloss", Vector3(0.55, y + 0.96, -2.15), Vector3(0.46, 0.30, 0.03), Color(0.08, 0.09, 0.10), "fblrt"); b.box("flat", Vector3(-0.5, y + 0.81, -2.0), Vector3(0.32, 0.03, 0.42), Color(0.95, 0.94, 0.90), "fblrt")
	for x in [-0.55, 0.55]: b.box("cloth", Vector3(x, y + 0.45, -1.15), Vector3(0.5, 0.08, 0.5), Color(0.56, 0.16, 0.14), "fblrtd"); b.box("cloth", Vector3(x, y + 0.75, -0.90), Vector3(0.5, 0.55, 0.06), Color(0.56, 0.16, 0.14), "fblrt"); for q in [[-0.2, -0.2], [0.2, -0.2], [-0.2, 0.2], [0.2, 0.2]]: b.box("metal", Vector3(x + q[0], y + 0.21, -1.15 + q[1]), Vector3(0.03, 0.42, 0.03), Color(0.25, 0.25, 0.27), "fblr")
	var pal: Array = ChunkBuilder.PAL.get(World.P.head.state, ChunkBuilder.NORTH)
	for i in 10:      # photographs of houses on the back wall and by the window
		var p := Vector3(-2.3 + (i % 5) * 1.15, y + 1.55 + (i / 5) * 0.72, -3.60); b.box("flat", p, Vector3(0.98, 0.62, 0.02), Color(0.98, 0.97, 0.94), "fblrt"); b.box("flat", p + Vector3(0, 0.03, 0.012), Vector3(0.90, 0.48, 0.01), Color(0.52, 0.72, 0.88), "f"); var c: Color = pal[i % pal.size()]; b.box("flat", p + Vector3(0.02 * (i % 3), -0.05, 0.018), Vector3(0.5, 0.31, 0.01), c, "f"); for q in 4: b.box("flat", p + Vector3(0.02 * (i % 3) - 0.16 + 0.11 * q, -0.01, 0.024), Vector3(0.06, 0.09, 0.005), Color(0.18, 0.25, 0.32), "f")
	F._mesh(st, b); var l := Label3D.new(); l.text = "VEEDU · HOUSES FOR SALE"; l.font = Style.font(false, 800); l.font_size = 60; l.pixel_size = 0.0068; l.modulate = Color(1, 0.95, 0.80); l.outline_size = 0; l.position = Vector3(0, y + 3.62, 1.19); st.add_child(l)
	var bd := StaticBody3D.new(); bd.collision_layer = 17; bd.collision_mask = 0; for q in [[Vector3(0, y - 0.6, -1.2), Vector3(6.4, 1.3, 5.2)], [Vector3(0, y + 1.55, -3.7), Vector3(6.2, 3.1, 0.2)], [Vector3(-3.02, y + 1.55, -1.7), Vector3(0.2, 3.1, 4.0)], [Vector3(3.02, y + 1.55, -1.7), Vector3(0.2, 3.1, 4.0)], [Vector3(-2.1, y + 1.5, 0.28), Vector3(1.7, 3, 0.1)], [Vector3(2.1, y + 1.5, 0.28), Vector3(1.7, 3, 0.1)], [Vector3(0, y + 0.4, -2.1), Vector3(1.9, 0.8, 0.75)]]: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = q[1]; cs.shape = bx; cs.position = q[0]; bd.add_child(cs)
	var step := CollisionShape3D.new(); var sb := BoxShape3D.new(); sb.size = Vector3(3.2, 0.2, 3.0); step.shape = sb; step.transform = Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, y - 0.32, 2.75)); bd.add_child(step); st.add_child(bd)
	var m := F._man(st, 0, -2.9, 0, "man_shirt", "talk"); m.position.y = y; var B: Broker = F.main.broker; var sp := Fair.Spot.new(); sp.label = "Ask the property dealer"; sp.f = B.desk; sp.position = Vector3(0, y, -0.9); st.add_child(sp); F._voice(st, m, "Good water, good neighbours, clear papers!|This one? Sold last week. But I have a better one.|Buy land today, thank me in ten years.")

func desk() -> void: main.life.ask("Dealer Varghese", "Houses, flats, villas, roofs with a view. I show you everything, also the wet wall. Two rupees in a hundred are for me.", [["Show me what is for sale", cards], ["What is my house worth?", main.dwell.estate], ["Goodbye", main.life.close]])
func cards() -> void:
	var me: Vector3 = main.player.global_position; var rows := []
	for f in main.life.homes():
		if main.life.is_mine(f): continue
		var K := Dwell.kind(f); rows.append({"n": called(f), "p": "₹" + Store.money(Dwell.price(f)), "pic": f, "state": World.P.head.state, "d": "%d sq ft, %s\n%s\n%d m from here. Rent ₹%s a week" % [feet(f), World.P.head.area, K[2], int(Vector2(f.p[0] - me.x, f.p[2] - me.z).length()), Store.money(f.rent)], "f": one.bind(f)})
	main.board.open("Houses for sale", "%s. Touch a picture." % World.P.head.name, rows)
func one(f: Dictionary) -> void:
	var L: Life = main.life; main.board.close(); var c := Dwell.price(f); var k := Dwell.key(f); var K := Dwell.kind(f)
	L.ask("Dealer Varghese", "%s, %d square feet. %s. The owner wants ₹%s." % [called(f), feet(f), K[2], Store.money(c)], [["Take me there", func(): L.close(); L._ride_to(f, 10, 0.2)], ["Show the way on the map", func(): L.close(); main.phone._way(Life.front(f), called(f))]] + ([] if book().has(k) else [["Ask for a lower price", haggle.bind(f)]]) + [["Buy it now · ₹%s" % Store.money(c), func(): L.close(); L._take_home(f, true, c)], ["Other houses", cards], ["Goodbye", L.close]])
func haggle(f: Dictionary) -> void:
	var k := Dwell.key(f); var r := RandomNumberGenerator.new(); r.seed = hash([k, GameState.day]); var x := r.randf(); var off := 0.0 if x < 0.3 else (0.04 if x < 0.65 else 0.08); book()[k] = 1.0 - off
	GameState.toast.emit("Bargaining", "\"Not one rupee less.\" The owner stays firm." if off == 0.0 else "The owner thinks, drinks his tea, and takes off %d in a hundred." % int(off * 100)); one(f)
# --- boards before the houses --------------------------------------------------------------------------
func _process(dt: float) -> void:
	_t -= dt; if _t > 0 or main.state != main.PLAY or World.P == null: return
	_t = 0.7; var k := hash([World.P.id, GameState.home, Dwell.book().props.size()]); if k != _key: _key = k; _build()
	_signs.visible = main.life.room == null
func _build() -> void:
	for c in _signs.get_children(): c.queue_free()
	for f in main.life.homes():
		if not f.get("sale", false) or main.life.is_mine(f): continue
		var b := MeshBuilder.new(); var o := Life.front(f, 1.1) + Vector3(cos(f.yaw), 0, -sin(f.yaw)) * 1.5; o.y = World.ground(o + Vector3.UP); if World.P.on_road(o, 0.1): continue
		b.box("wood", Vector3(0, 0.75, 0), Vector3(0.07, 1.6, 0.07), Color(0.40, 0.28, 0.17), "fblr"); b.box("signpaint", Vector3(0, 1.45, 0.05), Vector3(0.95, 0.62, 0.03), Color(0.96, 0.93, 0.84), "fblrtd"); b.box("signpaint", Vector3(0, 1.66, 0.07), Vector3(0.95, 0.20, 0.01), Color(0.74, 0.12, 0.10), "f"); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 90; m.position = o; m.rotation.y = f.yaw; _signs.add_child(m)
		for q in [["FOR SALE", 1.66, Color.WHITE, 0.0024], ["₹" + Store.money(Dwell.price(f)), 1.42, Color(0.12, 0.12, 0.16), 0.0026], ["Dealer Varghese", 1.24, Color(0.35, 0.30, 0.28), 0.0014]]: var l := Label3D.new(); l.text = q[0]; l.font = Style.font(false, 800); l.font_size = 56; l.pixel_size = q[3]; l.modulate = q[2]; l.outline_size = 0; l.position = Vector3(0, q[1], 0.085); l.visibility_range_end = 45; m.add_child(l)
