class_name Signs
## The little pictures of places: on the maps, in the search and above the doors. Made by tools/make_signs.py.
const KINDS := ["dealer", "hide", "gang", "hospital", "school", "college", "bank", "atm", "police", "fire", "govt", "fuel", "food", "cinema", "mall", "clothes", "grocery", "hotel", "pharmacy", "office", "library", "gym", "radio", "club", "games", "workshop", "arms", "motors", "coffee", "pizza", "burger", "cakes", "laptops", "vegetables", "fishshop", "meat", "tea", "momo", "tailor", "shoes", "jewel", "mobile", "electric", "flower", "gift", "access", "books", "bakery", "sports", "salon", "market", "farm", "stable", "camp", "yard", "fishmarket", "cricket", "zoo", "stage", "wedding", "home", "rail", "metro", "bus", "airport", "ferry", "park", "beach", "temple", "church", "mosque", "sight", "stop", "custom", "pet", "exercise", "love", "court", "cart", "shed"]
static var _sheet: Texture2D
static var _cut := {}
static var _plates: Texture2D
static var _cut2 := {}
## The same picture on a white round board, for the street.
static func plate(k: String) -> AtlasTexture:
	if _cut2.has(k): return _cut2[k]
	if not _plates: _plates = load("res://assets/signs_street.png")
	var i := maxi(KINDS.find(k), 0); var a := AtlasTexture.new(); a.atlas = _plates; a.region = Rect2(i % 10 * 96, i / 10 * 116, 96, 116); _cut2[k] = a; return a
static func has(k: String) -> bool: return k in KINDS
static func pic(k: String) -> AtlasTexture:
	if _cut.has(k): return _cut[k]
	if not _sheet: _sheet = load("res://assets/signs.png")
	var i := maxi(KINDS.find(k), 0); var a := AtlasTexture.new(); a.atlas = _sheet; a.region = Rect2(i % 10 * 64, i / 10 * 64, 64, 64); _cut[k] = a; return a
static var _gold := {}
## The board of a place that the game made itself: golden ring, dark red star field, larger in the street.
static func gold(k: String) -> Texture2D:
	k = OwnPlaces.SIGN.get(k, k); if _gold.has(k): return _gold[k]
	var im: Image = (load("res://assets/signs_street.png") as Texture2D).get_image(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8); var i := maxi(KINDS.find(k), 0); im = im.get_region(Rect2i(i % 10 * 96, i / 10 * 116, 96, 116))
	for y in 116:
		for x in 96:
			var c := im.get_pixel(x, y); var d := Vector2(x - 47.5, y - 47.5).length(); if c.a < 0.05: continue
			if d <= 38.5 and y <= 86: continue
			var g := Color("ffd23c").lerp(Color("c8780a"), clampf(y / 116.0, 0, 1))
			if d > 44.5 and y < 88: g = Color("7a1420")
			g.a = c.a; im.set_pixel(x, y, g)
	im.resize(192, 232, Image.INTERPOLATE_CUBIC); im.generate_mipmaps(); _gold[k] = ImageTexture.create_from_image(im); return _gold[k]
## Drawn on a map: a golden disc with a star at its shoulder.
static func own(c: CanvasItem, s: Vector2, k: String, r := 14.0) -> void:
	c.draw_circle(s, r + 3.4, Color("7a1420")); c.draw_circle(s, r + 2.0, Color("ffc62e")); c.draw_circle(s, r - 0.6, Color("fff8e6")); c.draw_texture_rect(pic(OwnPlaces.SIGN.get(k, k)), Rect2(s - Vector2.ONE * r * 0.72, Vector2.ONE * r * 1.44), false)
	var o := s + Vector2(r * 0.86, -r * 0.86); var p := PackedVector2Array(); for i in 10: p.append(o + Vector2(0, -1).rotated(i * TAU / 10) * r * (0.56 if i % 2 == 0 else 0.25))
	c.draw_circle(o, r * 0.50, Color("7a1420")); c.draw_colored_polygon(p, Color("ffd23c"))
## The red pin of a marked place, its tip at s.
static func pin(c: CanvasItem, s: Vector2, r := 11.0) -> void:
	var red := Color("ea4335"); var o := s + Vector2(0, -r * 2.1); c.draw_circle(s, r * 0.42, Color(0, 0, 0, 0.28))
	for q in [[r + 1.6, Color("9c1f14"), 1.6], [r, red, 0.0]]:
		var pts := PackedVector2Array(); for i in 15: var a: float = PI * 0.86 + i / 14.0 * (PI * 1.28); pts.append(o + Vector2(cos(a), sin(a)) * q[0])
		pts.append(s + Vector2(0, q[2])); c.draw_colored_polygon(pts, q[1])
	c.draw_circle(o, r * 0.38, Color("8a1a10"))
## You: a blue dot with a white ring and the light of where you look.
static func me(c: CanvasItem, s: Vector2, ang: float, r := 7.0) -> void:
	var b := Color("1a73e8"); var pts := PackedVector2Array([s]); var cols := PackedColorArray([Color(b, 0.55)])
	for i in 9: var a := ang - PI / 2 + (i / 8.0 - 0.5) * 1.15; pts.append(s + Vector2(cos(a), sin(a)) * r * 4.2); cols.append(Color(b, 0.0))
	c.draw_polygon(pts, cols); c.draw_circle(s, r + 3.6, Color(0, 0, 0, 0.25)); c.draw_circle(s, r + 2.6, Color.WHITE); c.draw_circle(s, r, b)
const BLUE := Color("1a73e8")
const EDGE := Color("0b4fb3")
