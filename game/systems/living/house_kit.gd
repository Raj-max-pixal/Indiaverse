class_name HouseKit
## What a home is made of beyond its walls: where the switches, taps, seats, drying rack and ironing board stand in each kind of home,
## and the small models for them. Used by systems/living/house.gd.
## lamps: the name of the room for each lamp, in the order in which the rooms hang them.
## sw: [lamps it switches, place on the wall, direction it faces, where you stand]
const KIT := {
	"home": {"lamps": ["Hall", "Bedroom", "Bathroom", "Kitchen", "Study"], "fans": ["Hall", "Bedroom", "Study"],
		"sw": [[[0], Vector3(-1.5, 1.25, 0.075), 0.0, Vector3(-1.6, 0, 0.55)], [[1], Vector3(-1.5, 1.25, -0.075), PI, Vector3(-1.6, 0, -0.55)], [[2], Vector3(2.3, 1.25, -0.075), PI, Vector3(2.3, 0, -0.55)], [[3], Vector3(2.375, 1.25, 3.25), PI / 2, Vector3(2.85, 0, 3.2)], [[4], Vector3(5.4, 1.25, -0.075), PI, Vector3(5.4, 0, -0.55)]],
		"tap": Vector3(6.33, 1.14, 3.6), "by_tap": Vector3(5.5, 0, 3.6), "tap_room": "Kitchen", "ac": Vector3.INF, "ac_yaw": 0.0,
		"way": {"Hall": [Vector3(-0.6, 0, 1.6)], "Kitchen": [Vector3(1.2, 0, 2.4), Vector3(3.1, 0, 2.5), Vector3(4.9, 0, 2.9)], "Bedroom": [Vector3(-0.9, 0, 1.1), Vector3(-0.9, 0, -1.2)], "Bathroom": [Vector3(1.6, 0, 1.0), Vector3(1.6, 0, -0.9)], "Study": [Vector3(1.2, 0, 2.4), Vector3(3.1, 0, 2.2), Vector3(4.6, 0, 1.0), Vector3(4.6, 0, -1.2)]},
		"seats": [[Vector3(-4.95, 0, 4.50), PI], [Vector3(-3.31, 0, 3.40), -PI / 2]], "to_seat": [Vector3(-1.0, 0, 4.45), Vector3(-3.9, 0, 4.3)],
		"rack": [Vector3(5.5, 0, -2.7), 0.0], "iron": [Vector3(-1.9, 0, -4.55), PI / 2], "cover": [1.76, 0.555, 0.10]},
	"flat": {"lamps": ["Hall", "Bedroom", "Bathroom", "Kitchen"], "fans": ["Hall"],
		"sw": [[[0, 3], Vector3(-1.3, 1.25, 0.075), 0.0, Vector3(-1.4, 0, 0.6)], [[1], Vector3(-1.3, 1.25, -0.075), PI, Vector3(-1.4, 0, -0.6)], [[2], Vector3(3.0, 1.25, -0.075), PI, Vector3(3.0, 0, -0.6)]],
		"tap": Vector3(3.92, 1.14, 2.75), "by_tap": Vector3(3.05, 0, 2.75), "tap_room": "Kitchen", "ac": Vector3(-2.6, 2.42, -3.67), "ac_yaw": 0.0,
		"way": {"Hall": [Vector3(-0.3, 0, 1.4)], "Kitchen": [Vector3(1.6, 0, 2.2)], "Bedroom": [Vector3(-0.6, 0, 1.0), Vector3(-0.6, 0, -1.0)], "Bathroom": [Vector3(2.2, 0, 0.9), Vector3(2.2, 0, -1.0)]},
		"seats": [[Vector3(-1.46, 0, 2.75), -PI / 2], [Vector3(-1.46, 0, 1.45), -PI / 2]], "to_seat": [Vector3(-0.2, 0, 0.8), Vector3(-2.3, 0, 0.85), Vector3(-2.2, 0, 2.3)],
		"rack": [Vector3(-2.7, 0, 3.40), 0.0], "iron": [Vector3(-2.3, 0, -0.40), 0.0], "cover": [1.52, 0.50, 0.18]},
	"villa": {"lamps": ["Hall", "Hall, back", "Dining room", "Kitchen", "Bedroom", "Bathroom", "Sitting room", "Gallery"], "fans": [],
		"sw": [[[0, 1], Vector3(1.525, 1.25, 3.0), -PI / 2, Vector3(1.0, 0, 3.0)], [[2, 3], Vector3(1.675, 1.25, 3.0), PI / 2, Vector3(2.2, 0, 3.0)], [[4], Vector3(1.675, 4.25, -2.4), PI / 2, Vector3(2.2, 3, -2.4)], [[5], Vector3(5.9, 4.25, -3.075), PI, Vector3(5.9, 3, -3.6)], [[6], Vector3(7.6, 4.25, 0.475), 0.0, Vector3(7.4, 3, 1.1)], [[7], Vector3(1.525, 4.25, -2.4), -PI / 2, Vector3(1.05, 3, -2.4)]],
		"tap": Vector3(7.72, 1.14, -2.2), "by_tap": Vector3(6.85, 0, -2.2), "tap_room": "Kitchen", "ac": Vector3(-7.88, 2.75, 0.2), "ac_yaw": PI / 2,
		"way": {"Hall": [Vector3(-0.6, 0, 1.0)], "Kitchen": [Vector3(0.6, 0, 1.9), Vector3(2.5, 0, 1.4), Vector3(6.3, 0, 0.2)], "Dining room": [Vector3(0.6, 0, 1.9), Vector3(2.5, 0, 1.6)], "Hall, back": [Vector3(-1.0, 0, -1.8)]},
		"seats": [[Vector3(-5.35, 0, 5.80), PI], [Vector3(-6.2, 0, 5.80), PI]], "to_seat": [Vector3(-2.4, 0, 5.1), Vector3(-5.0, 0, 5.0)],
		"rack": [Vector3(-6.9, 0, -0.1), 0.0], "iron": [Vector3(-3.0, 0, -3.1), 0.0], "cover": [1.92, 0.50, 0.18]},
	"pent": {"lamps": ["Living room", "Living room, right", "Bedroom", "Bathroom", "Kitchen"], "fans": [],
		"sw": [[[0, 1, 4], Vector3(-1.9, 1.25, -0.925), 0.0, Vector3(-2.0, 0, -0.35)], [[2], Vector3(-1.9, 1.25, -1.075), PI, Vector3(-2.0, 0, -1.6)], [[3], Vector3(6.2, 1.25, -1.075), PI, Vector3(6.2, 0, -1.6)]],
		"tap": Vector3(7.72, 1.14, 1.9), "by_tap": Vector3(6.85, 0, 1.9), "tap_room": "Kitchen", "ac": Vector3(-2.6, 2.5, -5.36), "ac_yaw": 0.0,
		"way": {"Living room": [Vector3(-0.6, 0, 1.4)], "Living room, right": [Vector3(2.4, 0, 1.4)], "Kitchen": [Vector3(2.6, 0, 0.0), Vector3(6.5, 0, 0.1)], "Bedroom": [Vector3(-3.0, 0, 0.2), Vector3(-3.0, 0, -2.0)], "Bathroom": [Vector3(5.2, 0, 0.0), Vector3(5.2, 0, -2.0)]},
		"seats": [[Vector3(-5.4, 0, -0.28), 0.0], [Vector3(-6.2, 0, -0.28), 0.0]], "to_seat": [Vector3(-2.6, 0, 0.35), Vector3(-5.0, 0, 0.35)],
		"rack": [Vector3(-3.4, 0, 4.75), 0.0], "iron": [Vector3(2.7, 0, -2.6), PI / 2], "cover": [2.02, 0.50, 0.18]}}
## Glass walls that are not built as windows get one long curtain.
const EXTRA := {"pent": [[Vector3(-3.15, 1.45, 5.485), 7.4, 2.5, PI]]}
const CLOTHS := [Color(0.80, 0.30, 0.22), Color(0.95, 0.92, 0.84), Color(0.16, 0.42, 0.55), Color(0.92, 0.70, 0.20), Color(0.35, 0.20, 0.42), Color(0.60, 0.78, 0.70)]
const SHEETS := [["Blue", Color(0.16, 0.34, 0.46)], ["Marigold", Color(0.93, 0.62, 0.16)], ["White with red", Color(0.95, 0.92, 0.90)], ["Leaf green", Color(0.30, 0.52, 0.30)], ["Rose", Color(0.86, 0.48, 0.52)]]

static func node(b: MeshBuilder) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = b.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
## One half of a curtain, hanging from its outer edge at x = 0 towards +x. Folding it up is only a scale.
static func curtain(w: float, h: float, c: Color) -> MeshInstance3D:
	var b := MeshBuilder.new(); var n := maxi(6, int(w / 0.09))
	for i in n:
		var x := (i + 0.5) * w / n
		b.box("linen", Vector3(x, 0, 0.13 + 0.035 * (i % 2)), Vector3(w / n + 0.035, h, 0.045), c * (0.82 if i % 2 else 1.0), "flrb", true)
	return node(b)
static func rail(w: float, h: float) -> MeshInstance3D:
	var b := MeshBuilder.new(); b.box("rail", Vector3(0, h / 2 + 0.06, 0.14), Vector3(w + 0.5, 0.03, 0.03), Color(0.70, 0.55, 0.30), "fblrtd"); return node(b)
## A window leaf: a frame with bars that swings into the room.
static func leaf(w: float, h: float) -> MeshInstance3D:
	var b := MeshBuilder.new(); var g := Color(0.42, 0.29, 0.19)
	for y in [-h / 2, 0.0, h / 2]: b.box("paint", Vector3(w / 2, y, 0), Vector3(w, 0.05, 0.035), g, "fblrtd")
	for x in [0.025, w - 0.025]: b.box("paint", Vector3(x, 0, 0), Vector3(0.05, h, 0.035), g, "fblrtd")
	b.box("frost", Vector3(w / 2, 0, 0), Vector3(w - 0.06, h - 0.06, 0.008), Color(0.80, 0.92, 0.95, 0.35), "fb"); return node(b)
static func board(n: int) -> MeshInstance3D:
	var b := MeshBuilder.new(); b.box("gloss", Vector3(0, 0, 0.008), Vector3(0.10 + 0.05 * n, 0.12, 0.016), Color(0.95, 0.95, 0.92), "flrtd")
	for i in n: b.box("gloss", Vector3((i - (n - 1) / 2.0) * 0.05, 0, 0.020), Vector3(0.028, 0.055, 0.010), Color(0.98, 0.98, 0.97), "flrtd")
	b.box("room_light", Vector3((0.05 * n) / 2.0 + 0.01, -0.035, 0.017), Vector3(0.012, 0.012, 0.004), Color(0.9, 0.15, 0.08), "f"); return node(b)
static func ac_box() -> MeshInstance3D:
	var b := MeshBuilder.new(); b.box("gloss", Vector3.ZERO, Vector3(0.95, 0.28, 0.22), Color(0.94, 0.95, 0.95), "fblrtd"); b.box("paint", Vector3(0, -0.10, 0.112), Vector3(0.85, 0.05, 0.004), Color(0.2, 0.2, 0.22), "f"); return node(b)
## A folding rack; n pieces of washing hang on it.
static func rack(n: int, wet: bool) -> MeshInstance3D:
	var b := MeshBuilder.new(); var g := Color(0.78, 0.80, 0.82)
	for x in [-0.62, 0.62]:
		for z in [-0.24, 0.24]: b.box("rail", Vector3(x, 0.52, z), Vector3(0.025, 1.04, 0.025), g, "fblr")
		b.box("rail", Vector3(x, 1.03, 0), Vector3(0.025, 0.025, 0.52), g, "fblrtd")
	for i in 5: b.box("rail", Vector3(0, 1.03, -0.24 + i * 0.12), Vector3(1.24, 0.012, 0.012), g, "fblrtd")
	for i in mini(n, 8):
		var c: Color = CLOTHS[i % CLOTHS.size()] * (0.62 if wet else 1.0); c.a = 1.0; var p := Vector3(-0.45 + 0.30 * (i % 4), 1.03, -0.12 if i < 4 else 0.12); var L := 0.46 + 0.10 * (i % 3)
		b.box("linen", p + Vector3(0, -L / 2, 0.012), Vector3(0.26, L, 0.012), c, "fblrd", true); b.box("linen", p + Vector3(0, -L * 0.4, -0.016), Vector3(0.26, L * 0.8, 0.012), c * 0.9, "fblrd", true)
		for s in [-0.09, 0.09]: b.box("gloss", p + Vector3(s, 0.012, 0), Vector3(0.014, 0.05, 0.04), Color(0.95, 0.55, 0.1), "fblrt")
	return node(b)
static func iron_board() -> MeshInstance3D:
	var b := MeshBuilder.new(); b.box("linen", Vector3(0, 0.86, 0), Vector3(1.15, 0.035, 0.36), Color(0.36, 0.54, 0.62), "fblrtd"); b.box("linen", Vector3(-0.62, 0.86, 0), Vector3(0.12, 0.034, 0.22), Color(0.36, 0.54, 0.62), "fblrtd")
	for s in [-1, 1]: b.xf = Transform3D(Basis(Vector3.BACK, s * 0.62), Vector3(0, 0.43, s * 0.10)); b.box("rail", Vector3.ZERO, Vector3(0.028, 1.02, 0.028), Color(0.75, 0.76, 0.78), "fblr")
	b.xf = Transform3D(); b.box("gloss", Vector3(0.36, 0.905, 0), Vector3(0.22, 0.05, 0.11), Color(0.10, 0.32, 0.52), "fblrtd"); b.box("gloss", Vector3(0.36, 0.975, 0), Vector3(0.16, 0.025, 0.03), Color(0.06, 0.06, 0.07), "fblrtd"); b.box("rail", Vector3(0.36, 0.882, 0), Vector3(0.24, 0.008, 0.12), Color(0.85, 0.86, 0.88), "fblr")
	b.box("linen", Vector3(-0.12, 0.885, 0), Vector3(0.44, 0.014, 0.32), Color(0.94, 0.94, 0.96), "fblrt"); return node(b)
static func keys() -> MeshInstance3D:
	var b := MeshBuilder.new(); b.box("wood", Vector3.ZERO, Vector3(0.24, 0.07, 0.02), Color(0.40, 0.25, 0.14), "fblrtd")
	for i in 3: b.box("gold", Vector3(-0.07 + i * 0.07, -0.02, 0.022), Vector3(0.010, 0.02, 0.024), Color.WHITE, "fblrtd")
	b.box("gold", Vector3(0, -0.085, 0.026), Vector3(0.012, 0.09, 0.005), Color.WHITE, "fblrtd"); b.box("gold", Vector3(0.012, -0.12, 0.026), Vector3(0.018, 0.018, 0.005), Color.WHITE, "fblrtd"); return node(b)
## Pots at the front door. k: what grows, g: 0 only earth, 1 ready to pick.
const PLANTS := {
	"tomato": ["Tomatoes", 3, "tomato", Color(0.86, 0.12, 0.06), "Tomatoes from your own pot"],
	"brinjal": ["Brinjal", 4, "brinjal", Color(0.34, 0.12, 0.42), "Small, shiny and yours"],
	"greens": ["Spinach", 2, "greens", Color(0.22, 0.50, 0.14), "Cut this morning"],
	"jasmine": ["Jasmine", 3, "jasmine", Color(0.98, 0.97, 0.90), "The whole street smells it"],
	"roses": ["Roses", 5, "roses", Color(0.80, 0.08, 0.16), "Mind the thorns"],
	"marigold": ["Marigolds", 2, "marigold", Color(0.97, 0.56, 0.05), "Enough for a garland"]}
static func pot(k: String, g: float, dry: bool) -> MeshInstance3D:
	var b := MeshBuilder.new(); var clay := Color(0.66, 0.34, 0.20)
	b.lathe("flat", Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.18, 0.26), Vector2(0.205, 0.27), Vector2(0.205, 0.31), Vector2(0.17, 0.31), Vector2(0.165, 0.27), Vector2(0.0, 0.275)], 14, clay)
	b.lathe("flat", Vector3(0, 0.272, 0), [Vector2(0.165, 0.0), Vector2(0.0, 0.008)], 12, Color(0.42, 0.30, 0.20) if dry else Color(0.16, 0.10, 0.07))
	if k == "" : return _far(b)
	var q: Array = PLANTS[k]; var h := lerpf(0.05, 0.62 if k in ["tomato", "brinjal", "roses", "jasmine"] else 0.26, g); var green := Color(0.52, 0.52, 0.20) if dry else Color(0.16, 0.42, 0.12)
	b.lathe("flat", Vector3(0, 0.27, 0), [Vector2(0.010, 0), Vector2(0.005, h)], 6, Color(0.30, 0.34, 0.14)); var n := 5 + int(g * 15)
	for i in n:
		var a := i * 2.399; var y := 0.29 + h * (0.25 + 0.75 * float(i) / n); var r := lerpf(0.05, 0.17, g) * (1.0 - 0.45 * float(i) / n); var o := Vector3(0, y, 0); var e := o + Vector3(cos(a) * r, 0.03 if not dry else -0.03, sin(a) * r); var s := Vector3(-sin(a), 0, cos(a)) * (0.022 + 0.035 * g)
		b.quad("wire", o, (o + e) / 2 + s, e, (o + e) / 2 - s, green * (0.8 + 0.3 * (i % 3) / 2.0))
	if g >= 0.6:
		var m := 0 if k == "greens" else (10 if g >= 1.0 else 4)
		for i in m:
			var a := i * 2.399 + 0.8; var p := Vector3(cos(a) * 0.13, 0.30 + h * (0.35 + 0.60 * float(i) / m), sin(a) * 0.13); var s := (0.016 if k == "jasmine" else 0.032) * (1.0 if g >= 1.0 else 0.6)
			b.lathe("gloss" if k in ["tomato", "brinjal"] else "flat", p - Vector3(0, s, 0), [Vector2(0, 0), Vector2(s * 0.8, s * 0.35), Vector2(s, s), Vector2(s * 0.7, s * 1.7), Vector2(0, s * 2.0)], 8, q[3] if g >= 1.0 or k in ["jasmine", "roses", "marigold"] else Color(0.40, 0.56, 0.16))
	return _far(b)
static func _far(b: MeshBuilder) -> MeshInstance3D: var m := node(b); m.visibility_range_end = 45.0; return m

## The two buckets by the door, and the bags that wait in them.
static func bin(n: int) -> MeshInstance3D:
	var b := MeshBuilder.new(); for s in [-1, 1]: b.lathe("paint", Vector3(s * 0.17, 0, 0), [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.155, 0.40), Vector2(0.14, 0.40), Vector2(0.11, 0.06), Vector2(0, 0.06)], 14, Color(0.10, 0.50, 0.20) if s < 0 else Color(0.10, 0.28, 0.66))
	for i in mini(n, 5): b.lathe("cloth", Vector3(-0.17 + 0.34 * (i % 2), 0.22 + 0.13 * (i / 2), 0.02 * i), [Vector2(0, 0), Vector2(0.13, 0.05), Vector2(0.12, 0.17), Vector2(0.03, 0.24), Vector2(0.05, 0.29), Vector2(0, 0.29)], 9, Color(0.16, 0.17, 0.18) if i % 2 else Color(0.22, 0.30, 0.20))
	return node(b)
