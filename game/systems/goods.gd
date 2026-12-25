class_name Goods
## Everything money can buy, and which kind of shop sells it. Brands and models of goods are invented; shop names come from the map.
## Outfits: [name, colour of the top, colour of the bottom, price, model of the hero]
const OUTFITS := [
	["Teal T-shirt, blue jeans", Color(0.10, 0.36, 0.38), Color(0.36, 0.42, 0.56), 0, "hero"], ["White shirt, khaki trousers", Color(0.92, 0.91, 0.87), Color(0.62, 0.50, 0.34), 850, "hero_formal"], ["Maroon shirt, black trousers", Color(0.46, 0.08, 0.11), Color(0.13, 0.13, 0.15), 900, "hero_formal"], ["Mustard T-shirt, dark denim", Color(0.80, 0.52, 0.10), Color(0.20, 0.25, 0.40), 450, "hero"],
	["Sky blue shirt, grey trousers", Color(0.52, 0.66, 0.86), Color(0.34, 0.35, 0.38), 950, "hero_formal"], ["Silk shirt and cream veshti", Color(0.74, 0.12, 0.28), Color(0.95, 0.90, 0.78), 1800, "hero_veshti"], ["Striped shirt, washed jeans", Color(1, 1, 1), Color(1, 1, 1), 1250, "hero_stripe"], ["Field jacket, striped shirt", Color(1, 1, 1), Color(1, 1, 1), 2900, "hero_jacket"],
	["Grey suit and tie", Color(1, 1, 1), Color(1, 1, 1), 8500, "hero_suit"], ["White shirt and white veshti", Color(0.96, 0.96, 0.93), Color(0.96, 0.95, 0.91), 750, "hero_veshti"], ["Black T-shirt, grey jeans", Color(0.07, 0.07, 0.08), Color(0.40, 0.41, 0.44), 480, "hero"], ["Red T-shirt, black jeans", Color(0.66, 0.08, 0.07), Color(0.13, 0.13, 0.16), 480, "hero"], ["Midnight suit and tie", Color(0.42, 0.50, 0.78), Color(0.42, 0.50, 0.78), 11000, "hero_suit"], ["Olive shirt, brown trousers", Color(0.36, 0.40, 0.24), Color(0.30, 0.22, 0.16), 900, "hero_formal"]]
## id: n name, p price, slot where it is worn, m model, c colour, eat / heal / skill, d description
static var ITEMS: Dictionary = GoodsMore.items(BASE)
static var SOLD: Dictionary = GoodsMore.sold(SELLS)
const BASE := {
	"sandal": {"n": "Leather sandals", "p": 250, "slot": "shoes", "m": "sandals", "c": Color(0.95, 0.80, 0.65)}, "sneaker": {"n": "Running shoes", "p": 0, "slot": "shoes", "m": "shoes02", "c": Color.WHITE}, "sneaker_red": {"n": "Red sports shoes", "p": 1900, "slot": "shoes", "m": "shoes02", "c": Color(1.0, 0.30, 0.25)}, "sneaker_blue": {"n": "Blue sports shoes", "p": 1900, "slot": "shoes", "m": "shoes02", "c": Color(0.35, 0.55, 1.0)},
	"brown": {"n": "Brown leather shoes", "p": 2200, "slot": "shoes", "m": "shoes01", "c": Color.WHITE}, "black": {"n": "Black office shoes", "p": 2400, "slot": "shoes", "m": "shoes03", "c": Color.WHITE}, "tan": {"n": "Tan loafers", "p": 1600, "slot": "shoes", "m": "shoes01", "c": Color(1.0, 0.86, 0.60)},
	"cap_red": {"n": "Red cricket cap", "p": 180, "slot": "cap", "m": "cap", "c": Color(0.62, 0.06, 0.06)}, "cap_blue": {"n": "Blue cricket cap", "p": 180, "slot": "cap", "m": "cap", "c": Color(0.08, 0.20, 0.55)}, "cap_black": {"n": "Black cap", "p": 220, "slot": "cap", "m": "cap", "c": Color(0.05, 0.05, 0.06)}, "glasses": {"n": "Sunglasses", "p": 650, "slot": "eyes", "m": "glasses", "c": Color(0.03, 0.03, 0.035)}, "aviator": {"n": "Gold-rim glasses", "p": 1400, "slot": "eyes", "m": "glasses", "c": Color(0.75, 0.55, 0.20)},
	"watch": {"n": "Steel watch", "p": 2500, "slot": "wrist", "m": "watch", "c": Color(0.75, 0.76, 0.78)}, "watch_gold": {"n": "Gold watch", "p": 9800, "slot": "wrist", "m": "watch", "c": Color(0.85, 0.62, 0.20)}, "bag": {"n": "Backpack", "p": 1200, "slot": "back", "m": "pack", "c": Color(0.12, 0.18, 0.28)}, "bag_red": {"n": "Red travel bag", "p": 1500, "slot": "back", "m": "pack", "c": Color(0.48, 0.08, 0.07)},
	"chain": {"n": "Gold chain, 16 grams", "p": 92000, "slot": "neck", "m": "chain", "c": Color(0.95, 0.70, 0.22)}, "silver": {"n": "Silver chain", "p": 3800, "slot": "neck", "m": "chain", "c": Color(0.82, 0.83, 0.86)}, "kada": {"n": "Silver kada", "p": 2600, "slot": "wrist", "m": "kada", "c": Color(0.82, 0.83, 0.86)}, "kada_gold": {"n": "Gold bracelet", "p": 48000, "slot": "wrist", "m": "kada", "c": Color(0.95, 0.70, 0.22)},
	"phone_a": {"n": "Kural A1", "p": 0, "slot": "phone", "c": Color(0.10, 0.10, 0.12), "d": "6.1 inch, one camera", "px": 720}, "phone_b": {"n": "Kural Neo 5G", "p": 12999, "slot": "phone", "c": Color(0.12, 0.34, 0.52), "d": "6.5 inch, sharper photos", "px": 1080}, "phone_c": {"n": "Nila Pro", "p": 34999, "slot": "phone", "c": Color(0.42, 0.20, 0.46), "d": "6.7 inch, night photos", "px": 1440}, "phone_d": {"n": "Nila Ultra Gold", "p": 89999, "slot": "phone", "c": Color(0.80, 0.62, 0.30), "d": "Full 4K photos, gold frame", "px": 2160},
	"headset": {"n": "Over-ear headphones", "p": 2800, "slot": "ears", "m": "headset", "c": Color(0.06, 0.06, 0.07)}, "headset_w": {"n": "White headphones", "p": 3200, "slot": "ears", "m": "headset", "c": Color(0.90, 0.90, 0.88)}, "speaker": {"n": "Bluetooth speaker", "p": 1900, "slot": "home", "d": "Better sound at home"}, "tv": {"n": "65 inch television", "p": 58000, "slot": "home", "d": "Replaces the small TV in your hall"},
	"jasmine": {"n": "Jasmine string", "p": 30, "slot": "gift", "love": 0.15}, "roses": {"n": "Rose bouquet", "p": 250, "slot": "gift", "love": 0.45}, "marigold": {"n": "Marigold garland", "p": 80, "slot": "gift", "love": 0.2}, "lotus": {"n": "Lotus, a pair", "p": 60, "slot": "gift", "love": 0.2}, "mixed": {"n": "Big mixed bouquet", "p": 600, "slot": "gift", "love": 0.6},
	"teddy": {"n": "Teddy bear", "p": 450, "slot": "gift", "love": 0.45}, "toycar": {"n": "Toy car", "p": 220, "slot": "gift", "love": 0.25}, "frame": {"n": "Photo frame", "p": 300, "slot": "gift", "love": 0.25}, "bat": {"n": "Cricket bat", "p": 1400, "slot": "gift", "love": 0.35}, "ball": {"n": "Football", "p": 700, "slot": "gift", "love": 0.3},
	"novel": {"n": "Tamil novel", "p": 220, "slot": "read", "skill": 1}, "guide": {"n": "Exam guide", "p": 480, "slot": "read", "skill": 2}, "comics": {"n": "Comics", "p": 60, "slot": "gift", "love": 0.15},
	"groceries": {"n": "Rice, dal and vegetables", "p": 180, "slot": "cook", "d": "Cook it at home: two full meals", "uses": 2}, "fish": {"n": "Fresh fish, one kilo", "p": 320, "slot": "cook", "d": "Cook it at home", "uses": 2}, "fruit": {"n": "Fruit basket", "p": 160, "eat": 0.4, "heal": 30, "slot": "food"}, "banana": {"n": "Bananas and biscuits", "p": 40, "eat": 0.35, "slot": "food"}, "bread": {"n": "Bread, eggs and milk", "p": 70, "eat": 0.5, "slot": "food"}, "water": {"n": "Water bottle", "p": 20, "eat": 0.08, "heal": 15, "slot": "food"}, "cola": {"n": "Cold drink", "p": 40, "eat": 0.1, "heal": 20, "slot": "food"},
	"dosa": {"n": "Ghee roast dosa", "p": 90, "eat": 0.55, "slot": "food"}, "meals": {"n": "Full meals", "p": 130, "eat": 0.9, "heal": 40, "slot": "food"}, "biryani": {"n": "Chicken biryani", "p": 190, "eat": 1.0, "heal": 40, "slot": "food"}, "parotta": {"n": "Parotta and salna", "p": 110, "eat": 0.7, "heal": 30, "slot": "food"},
	"puff": {"n": "Egg puff", "p": 25, "eat": 0.25, "slot": "food"}, "cake": {"n": "Black forest cake", "p": 90, "eat": 0.4, "slot": "food"}, "laddu": {"n": "Laddu, half a kilo", "p": 220, "slot": "gift", "love": 0.35}, "halwa": {"n": "Tirunelveli halwa", "p": 180, "eat": 0.4, "slot": "food"}, "ice": {"n": "Ice cream cone", "p": 60, "eat": 0.2, "heal": 15, "slot": "food"}, "popcorn": {"n": "Popcorn", "p": 120, "eat": 0.25, "slot": "food"}, "bun": {"n": "Tea and a bun", "p": 25, "eat": 0.25, "slot": "food"},
	"firstaid": {"n": "First-aid kit", "p": 90, "heal": 100, "slot": "med", "d": "Use it from My things"}, "glucose": {"n": "Glucose drink", "p": 30, "eat": 0.12, "heal": 25, "slot": "food"},
	"hair_black": {"n": "Haircut and natural black", "p": 150, "slot": "hair", "c": Color.WHITE}, "hair_brown": {"n": "Brown colour", "p": 700, "slot": "hair", "c": Color(3.4, 2.1, 1.3)}, "hair_red": {"n": "Henna red", "p": 500, "slot": "hair", "c": Color(4.2, 1.3, 0.7)}, "hair_blond": {"n": "Golden highlights", "p": 1500, "slot": "hair", "c": Color(6.5, 4.8, 2.6)}, "hair_grey": {"n": "Salt and pepper", "p": 900, "slot": "hair", "c": Color(4.0, 4.2, 4.6)}}
const SELLS := {"clothes": ["outfits"], "shoes": ["sandal", "sneaker", "sneaker_red", "sneaker_blue", "brown", "tan", "black"], "access": ["cap_red", "cap_blue", "cap_black", "glasses", "aviator", "watch", "watch_gold", "bag", "bag_red"], "jewel": ["silver", "kada", "kada_gold", "chain", "watch_gold"], "mobile": ["phone_a", "phone_b", "phone_c", "phone_d", "headset", "headset_w"], "electric": ["tv", "speaker", "headset", "phone_b"],
	"flower": ["jasmine", "marigold", "lotus", "roses", "mixed"], "gift": ["teddy", "toycar", "frame", "ball"], "books": ["novel", "guide", "comics"], "sports": ["bat", "ball", "cap_blue", "cap_red", "sneaker_blue", "sneaker_red"], "bakery": ["puff", "cake", "ice", "halwa", "laddu"], "grocery": ["groceries", "banana", "bread", "fruit", "water", "cola"], "market": ["groceries", "fish", "fruit", "jasmine", "marigold"], "pharmacy": ["firstaid", "glucose", "water"], "fuel": ["bun", "water", "cola"], "snacks": ["popcorn", "ice", "cola", "puff", "water"], "salon": ["hair_black", "hair_brown", "hair_red", "hair_blond", "hair_grey"]}
const LABEL := {"clothes": "Dress", "shoes": "Shoes", "access": "Accessories", "jewel": "Jewellery", "mobile": "Mobiles", "electric": "Electronics", "flower": "Flowers", "gift": "Gifts and toys", "books": "Books", "sports": "Sports", "bakery": "Bakery and sweets", "grocery": "Grocery", "market": "Market", "pharmacy": "Medicines", "fuel": "Snacks", "salon": "Salon", "snacks": "Snacks", "arms": "Licensed arms", "gang": "Under the table", "tiffin": "Tiffin", "rice": "Rice", "curry": "Curry", "street": "Street food", "sweet": "Sweets", "drink": "Drinks"}
const HELLO := {"clothes": "New stock today. Try anything on.", "shoes": "Tell me your size, I will bring the pair.", "access": "Caps, glasses, watches, bags.", "jewel": "All pieces are hallmarked.", "mobile": "Have a look, all phones are switched on.", "electric": "Delivery to your house is free.", "flower": "Fresh this morning. For the temple or for somebody special?", "gift": "Shall I wrap it?", "books": "Read a page first if you like.", "sports": "Play today, boss?", "bakery": "Straight from the oven.", "grocery": "What do you need?", "market": "Fresh, fresh! Best price here!", "pharmacy": "Do you have a prescription?", "fuel": "Air check is free.", "snacks": "The show has begun, but the popcorn is hot.", "salon": "Sit, sit. What shall we do today?"}

static func ids(t: String) -> Array: return range(OUTFITS.size()).map(func(i): return "o%d" % i) if t == "clothes" else SOLD.get(t, [])
static func info(id: String) -> Dictionary:
	if id.begins_with("o") and id.substr(1).is_valid_int(): var o: Array = OUTFITS[clampi(int(id.substr(1)), 0, OUTFITS.size() - 1)]; return {"n": o[0], "p": o[3], "slot": "outfit", "c": o[1], "c2": o[2], "m": o[4]}
	return ITEMS.get(id, {})
static func one_time(id: String) -> bool: return info(id).get("slot", "") in ["weapon", "hands", "swim", "paper", "outfit", "shoes", "cap", "eyes", "wrist", "back", "neck", "ears", "phone", "home", "computer"]
static func owned(id: String) -> bool:
	var q := info(id); if q.get("slot", "") == "outfit": return int(id.substr(1)) in GameState.wardrobe
	return q.get("p", 1) == 0 or int(GameState.bag.get(id, 0)) > 0
static func worn(id: String) -> bool:
	var q := info(id); if q.get("slot", "") == "outfit": return GameState.outfit == int(id.substr(1))
	return GameState.worn.get(q.get("slot", "-"), {"shoes": "sneaker", "phone": "phone_a", "hair": "hair_black"}.get(q.get("slot", ""), "")) == id
static func count(id: String) -> int: return int(GameState.bag.get(id, 0))
static func take(id: String, n := 1) -> void:
	GameState.bag[id] = count(id) - n; if GameState.bag[id] <= 0: GameState.bag.erase(id)
## Puts something bought into the wardrobe or the bag. Food bought over the counter is eaten there.
static func give(id: String, n := 1) -> void:
	if n > 1: give(id, n - 1)
	var q := info(id)
	if q.slot == "outfit":
		if not int(id.substr(1)) in GameState.wardrobe: GameState.wardrobe.append(int(id.substr(1)))
	elif q.slot != "hair": GameState.bag[id] = count(id) + int(q.get("uses", 1))
## Wears, eats or reads something you have. Returns what happened, in words.
static func use(id: String, player: Player) -> String:
	var q := info(id)
	match q.get("slot", ""):
		"outfit": GameState.outfit = int(id.substr(1)); dress(player); return "You are wearing it."
		"shoes", "cap", "eyes", "wrist", "back", "neck", "ears", "hair", "phone":
			if worn(id) and not q.slot in ["shoes", "hair", "phone"]: GameState.worn.erase(q.slot); dress(player); return "Taken off."
			GameState.worn[q.slot] = id; dress(player); return "Your number and photos are on the new phone." if q.slot == "phone" else ("Looking good." if q.slot == "hair" else "You are wearing it.")
		"armour":
			if count(id) <= 0: return ""
			take(id); Arms.book().armour = maxf(Arms.book().armour, q.arm); return "You are protected."
		"hands":
			if GameState.worn.get("hands", "") == id: GameState.worn.erase("hands"); return "Taken off."
			GameState.worn["hands"] = id; return "Your fists are wrapped."
		"weapon": Life.current.main.arms.take("" if Life.current.main.arms.id == id else id); return "Ready." if Life.current.main.arms.id == id else "Put away."
		"ammo": return "It goes into the gun by itself. [R] loads."
		"loot": return "This is only for carrying or selling. The dealer in old things buys it."
		"swim": return "You put it on by itself when you go into the water."
		"tool", "farm", "paper": return Life.current.main.play.use_tool(id)
		"food":
			if count(id) <= 0: return ""
			take(id); Seen.add("food", q.n); Life.current.eat(q.get("eat", 0.0), q.get("heal", 15)); Life.current.main.living.drink(GoodsNew.wets(id)); return "That helps."
		"care", "med", "gear", "ingr", "house", "computer", "party": return Life.current.main.living.use_item(id)
		"read": if count(id) <= 0: return ""
		_: return "Cook it in your kitchen." if q.get("slot", "") == "cook" else ("Talk to somebody and give it." if q.get("slot", "") == "gift" else "It stands in your hall.")
	take(id); GameState.skill += int(q.skill); Life.current.skip(1.0); return "An hour well spent. Study level %d." % GameState.skill

# --- what the hero looks like ---------------------------------------------------------
static var _none: ShaderMaterial
static var _wm := {}
static func dress(player: Player) -> void:
	var o: Array = OUTFITS[clampi(GameState.outfit, 0, OUTFITS.size() - 1)]; var tint := {"skin": Player.SKIN, "feet": Player.SKIN, "top": o[1], "bottom": o[2], "accent": Color(0.80, 0.62, 0.25)}
	if o[4] == "hero_formal": tint.accent = Color(0.10, 0.07, 0.05)      # the belt
	var hc: Color = ITEMS.get(GameState.worn.get("hair", "hair_black"), ITEMS.hair_black).c; tint["hair"] = hc; tint["brow"] = hc if hc.r < 5 else Color(2, 1.5, 1.2)
	if player.look != o[4]: player.set_look(o[4], tint)
	var rig := player.rig; var sh: Dictionary = ITEMS.get(GameState.worn.get("shoes", "sneaker"), ITEMS.sneaker)
	if _none == null: _none = Mats.shader("shader_type spatial; render_mode unshaded, shadows_disabled; void vertex(){ POSITION=vec4(0.0,0.0,-9.0,1.0); } void fragment(){ ALBEDO=vec3(0.0); }")
	for i in rig.mesh.mesh.get_surface_count():
		var src: StandardMaterial3D = rig.mesh.mesh.surface_get_material(i); var n := src.resource_name; var m: Material = _none
		var show := true; if n in ["sandals", "shoes01", "shoes02", "shoes03"]: show = n == sh.m and not TempleSite.bare()
		elif n == "feet": show = sh.m == "sandals" or TempleSite.bare()
		if show: var q: StandardMaterial3D = src.duplicate(); q.vertex_color_use_as_albedo = true; q.vertex_color_is_srgb = true; q.albedo_color = sh.c if n == sh.m else tint.get(n, Color.WHITE); m = q
		rig.mesh.set_surface_override_material(i, m)
	for c in rig.skel.get_children(): if c.has_meta("worn"): rig.skel.remove_child(c); c.queue_free()
	for s in ["cap", "eyes", "wrist", "back", "neck", "ears"]:
		var id: String = GameState.worn.get(s, ""); if ITEMS.has(id): _attach(rig, ITEMS[id].m, ITEMS[id].c)
	rig.phone_col = ITEMS.get(GameState.worn.get("phone", "phone_a"), ITEMS.phone_a).c
static func _attach(rig: CharacterRig, what: String, c: Color) -> void:
	var sk := rig.skel; var o := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	var eye := Vector3.ZERO; for i in rig.mesh.mesh.get_surface_count(): if rig.mesh.mesh.surface_get_material(i).resource_name == "eyes": var box := AABB(); var a: PackedVector3Array = rig.mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; box = AABB(a[0], Vector3.ZERO); for v in a: box = box.expand(v); eye = box.get_center(); eye.z = box.end.z; break
	var bone := "head"; var b := MeshBuilder.new(); var H: Vector3 = o.call("head"); var E := eye - H
	match what:
		"cap":
			var top := E + Vector3(0, 0.045, -0.088); b.xf = Transform3D(Basis(Vector3.RIGHT, -0.10), top); b.lathe("cloth", Vector3.ZERO, [Vector2(0.100, -0.012), Vector2(0.103, 0.03), Vector2(0.094, 0.072), Vector2(0.066, 0.102), Vector2(0.0, 0.116)], 24, c)
			b.lathe("cloth", Vector3(0, 0.112, 0), [Vector2(0.010, 0), Vector2(0.008, 0.006), Vector2(0, 0.008)], 8, c.darkened(0.2)); var P := []; for i in 9: var t := lerpf(-1.05, 1.05, i / 8.0); P.append([Vector3(sin(t) * 0.098, 0.0, cos(t) * 0.098), Vector3(sin(t) * 0.098, -0.020 * cos(t * 1.4) - 0.004, cos(t) * 0.098 + 0.072 * cos(t * 0.92))])
			for i in 8: b.quad("cloth", P[i][1], P[i + 1][1], P[i + 1][0], P[i][0], c.darkened(0.12)); b.quad("cloth", P[i][0], P[i + 1][0], P[i + 1][1], P[i][1], c.darkened(0.45))
		"glasses":
			var y := E + Vector3(0, 0.0, 0.016); for s in [-1, 1]:
				var m := y + Vector3(s * 0.033, -0.003, 0); b.box("carglass", m, Vector3(0.050, 0.038, 0.004), Color.WHITE, "fblrtd"); for q in [[0, 0.020, 0.054, 0.004], [0, -0.020, 0.050, 0.003], [-0.026, 0, 0.003, 0.040], [0.026, 0, 0.003, 0.040]]: b.box("gloss", m + Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.007), c)
				b.box("gloss", y + Vector3(s * 0.067, 0.008, -0.052), Vector3(0.004, 0.006, 0.108), c)
			b.box("gloss", y + Vector3(0, 0.006, 0), Vector3(0.016, 0.004, 0.006), c)
		"headset":
			for s in [-1, 1]: b.xf = Transform3D(Basis(Vector3.BACK, -s * PI / 2), E + Vector3(s * 0.074, -0.012, -0.088)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.0, 0.026), Vector2(0.030, 0.024), Vector2(0.036, 0.012), Vector2(0.034, 0.0)], 16, c)
			b.xf = Transform3D(); for i in 14: var a0 := PI * i / 14.0; var a1 := PI * (i + 1) / 14.0; var m := E + Vector3(0, 0.0, -0.088); var p0 := m + Vector3(cos(a0) * 0.094, sin(a0) * 0.126, 0); var p1 := m + Vector3(cos(a1) * 0.094, sin(a1) * 0.126, 0); var w := Vector3(0, 0, 0.011); b.quad("gloss", p0 + w, p0 - w, p1 - w, p1 + w, c); b.quad("gloss", p1 + w, p1 - w, p0 - w, p0 + w, c)
		"watch", "kada":
			bone = "forearm_L"; var d: Vector3 = (o.call("hand_L") - o.call("forearm_L")); var at := d * (0.90 if what == "watch" else 0.86); var y := d.normalized(); var x := Vector3.BACK.cross(y).normalized(); b.xf = Transform3D(Basis(x, y, x.cross(y)), at)
			b.lathe("metal" if what == "kada" else "gloss", Vector3(0, -0.007, 0), [Vector2(0.034, 0), Vector2(0.0365, 0.003), Vector2(0.0365, 0.011), Vector2(0.034, 0.014)], 20, c if what == "kada" else c.darkened(0.1))
			if what == "watch": b.xf = Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI / 2), at) ; b.lathe("metal", Vector3(0, 0.031, 0), [Vector2(0.020, 0), Vector2(0.020, 0.008), Vector2(0.016, 0.010)], 18, c); b.lathe("signpaint", Vector3(0, 0.041, 0), [Vector2(0.016, 0), Vector2(0.0, 0.0005)], 18, Color(0.03, 0.05, 0.09))
		"chain":
			bone = "chest"; var N: Vector3 = o.call("neck") - o.call("chest"); for i in 60:
				var a := TAU * i / 60.0; var fr := maxf(0, cos(a)); b.box("metal", N + Vector3(sin(a) * 0.085, 0.030 - 0.115 * fr * fr, cos(a) * 0.072 + 0.022 + 0.052 * fr), Vector3(0.012, 0.007, 0.009), c)
		"pack":
			bone = "chest"; var C := Vector3(0, 0.02, -0.215); for q in [[0.0, 0.0, 0.29, 0.40, 0.15], [0.0, -0.07, 0.23, 0.18, 0.21]]: b.box("cloth", C + Vector3(q[0], q[1], -q[4] / 2 + 0.07), Vector3(q[2], q[3], q[4]), c if q[4] < 0.2 else c.lightened(0.10), "fblrtd", true)
			b.box("rail", C + Vector3(0, 0.06, -0.085), Vector3(0.20, 0.006, 0.006), Color(0.8, 0.8, 0.8)); for s in [-1, 1]: b.box("cloth", Vector3(s * 0.115, 0.205, -0.03), Vector3(0.045, 0.012, 0.30), c.darkened(0.3)); b.box("cloth", Vector3(s * 0.125, 0.10, 0.140), Vector3(0.045, 0.22, 0.012), c.darkened(0.3))
	var a := BoneAttachment3D.new(); a.bone_name = bone; a.set_meta("worn", true); sk.add_child(a); var mi := MeshInstance3D.new(); mi.mesh = b.commit(); a.add_child(mi)
