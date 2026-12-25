class_name Kinds
## Kinds of places in every town of the game, for the search and the filter of the map. Read from data/own.json, made by tests/night_world.gd.
const LIST := [["Any kind", []], ["Shopping mall", ["mall"]], ["Theatre, cinema", ["cinema"]], ["Park", ["park"]], ["Beach, lake side", ["beach", "lake"]], ["Secret dealer", ["dealer"]], ["Drive-in garage", ["garage", "workshop"]], ["Yard that buys vehicles", ["vyard"]], ["Vehicle showroom", ["motors"]],
	["Petrol", ["fuel"]], ["Food", ["food", "tea", "coffee", "pizza", "burger", "momo", "cakes", "bakery"]], ["Shops", ["grocery", "clothes", "shoes", "jewel", "mobile", "electric", "books", "gift", "flower", "access", "sports", "vegetables", "fishshop", "meat", "laptops", "tailor", "market"]], ["Gym", ["gym"]], ["Hospital, medicine", ["hospital", "pharmacy"]], ["Bank, ATM", ["bank", "atm"]],
	["Hotel", ["hotel"]], ["Temple, church, mosque", ["temple", "church", "mosque"]], ["School, college", ["school", "college", "library"]], ["Police, fire", ["police", "fire"]], ["Train, bus, metro, flight", ["rail", "bus", "metro", "airport", "ferry"]], ["Club, games", ["club", "games", "radio"]], ["Weapons", ["arms"]], ["Salon", ["salon"]], ["Office", ["office", "govt"]], ["Sights", ["sight"]]]
static func title(k: String) -> String: return OwnPlaces.TITLE[k] if k in ["lake", "garage", "vyard"] else Life.TITLE.get(k, BigMap.SITES.get(k, k.capitalize()))
static func pic(k: String) -> String: return OwnPlaces.SIGN.get(k, k)
## The kinds that a word means: "shopping mall", "gym", "petrol".
static func of(t: String) -> Array:
	t = t.strip_edges().to_lower(); if t.length() < 2: return []
	var o := []; for k in Compass.WORDS: for w in Compass.WORDS[k].split(" "): if w.begins_with(t) or t.length() > 3 and t.begins_with(w) and w.length() > 3 or t.contains(" ") and t.split(" ").has(w) and not w in ["shop", "station", "market"]: o.append(k); break
	for k in Life.TITLE: if Life.TITLE[k].to_lower().contains(t) and not k in o: o.append(k)
	if t.contains("mall"): o = ["mall"]
	return o
static func latlon(id: String, x: float, z: float) -> Vector2: return Atlas.latlon(id, Vector3(x, 0, z))
## [[kind, name, lat and lon, town, is it one of ours, kilometres from here], ...], the towns near by first. city "" means all of them, words may name a place.
static func find(ks: Array, city := "", own := false, words := "", each := 40) -> Array:
	var o := []; var ix := Place.index(); var me := Vector2(World.P.head.lat, World.P.head.lon) if World.P else Vector2(13, 80); words = words.strip_edges().to_lower()
	for id in ([city] if city != "" else ix.keys()):
		if not ix.has(id): continue
		var K: Dictionary = Doors.baked(id).get("k", {}); var got := []; if K.is_empty() and World.P and World.P.id == id: K = live()
		var far := Geo.dist(me, Vector2(ix[id].lat, ix[id].lon))
		for k in K:
			if not ks.is_empty() and not k in ks: continue
			for q in K[k]:
				var ours: bool = q.size() > 3; if own and not ours or words != "" and not str(q[0]).to_lower().contains(words): continue
				got.append([k, q[0], latlon(id, q[1], q[2]), id, ours, far])
		got.sort_custom(func(a, b): return a[4] and not b[4]); o.append_array(got.slice(0, each))
	o.sort_custom(func(a, b): return a[5] < b[5] if a[5] != b[5] else (a[4] and not b[4])); return o
## The same list for a place that the World Maker built on this computer.
static func live() -> Dictionary:
	var K := {}; for q in OwnPlaces.list(World.P): K.get_or_add(q.t, []).append([q.n, q.p[0], q.p[2], 1])
	for f in World.P.head.get("facilities", []): if not f.get("own", false): K.get_or_add(f.t, []).append([Life.title(f), f.p[0], f.p[2]])
	for q in World.P.head.get("pois", []): K.get_or_add(q[3], []).append([q[2], q[0], q[1]])
	return K
static func choice(items: Array, f: Callable) -> OptionButton:
	var b := OptionButton.new(); b.add_theme_font_override("font", Style.font(false, 600)); b.add_theme_font_size_override("font_size", 16); b.clip_text = true; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.fit_to_longest_item = false; b.custom_minimum_size.x = 150
	for q in [["normal", 0.14], ["hover", 0.24], ["pressed", 0.24]]: b.add_theme_stylebox_override(q[0], Style.box(Color(Style.CREAM, q[1]), 5, 10))
	b.add_theme_stylebox_override("focus", Style.box(Color.TRANSPARENT, 5, 10, Style.MARI, 2)); b.add_theme_color_override("font_color", Style.CREAM); var p := b.get_popup(); p.add_theme_font_override("font", Style.font(false, 600)); p.add_theme_font_size_override("font_size", 17); p.max_size = Vector2i(420, 460)
	for i in items.size(): b.add_item(str(items[i]), i)
	b.item_selected.connect(func(i): Sfx.play("click", -10); f.call(i)); return b
