class_name MyPlace extends Node3D
## Your own real house or shop. Stand before the building in the game that is yours in real life: it becomes your home for nothing, or your shop, with your name
## on a board over the door and, if you like, your own photograph beside it. Kept in one file on this computer, for every saved game; nothing is sent anywhere.
const FILE := "user://my_places.json"
const PHOTOS := "user://my_places/"
const COLS := {"Green": Color(0.02, 0.33, 0.20), "Blue": Color(0.04, 0.18, 0.45), "Red": Color(0.52, 0.06, 0.07), "Yellow": Color(0.86, 0.62, 0.05), "Black": Color(0.05, 0.05, 0.06)}
const KINDS := {"Tea and food": "food", "Grocery": "grocery", "Clothes": "clothes", "Phones and electronics": "electronics", "Only the name": ""}
static var _all := {}
static var _read := false
var main: Node
var _root: Node3D
var _key := ""
static func all() -> Dictionary:
	if not _read: _read = true; var d = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null; _all = d if d is Dictionary else {}
	return _all
static func here() -> Array: return all().get(World.P.id, []) if World.P else []
static func store() -> void: var f := FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(JSON.stringify(_all, " "))
static func more(H: Array) -> void:      # your houses are homes like the others, only that they cost nothing
	for q in here(): if q.kind == "home": H.push_front({"t": "home", "n": q.name, "p": q.p.duplicate(), "yaw": q.yaw, "c": q.c, "rk": "home", "rent": 0, "own_place": true, "sale": true})
func _process(_dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	if _key != World.P.id: _key = World.P.id; build()
## The door of the building nearest to p: the wall that faces p. Empty when no building stands within reach.
static func door(p: Vector3, reach := 14.0) -> Dictionary:
	var P := World.P; var g := Vector2(p.x, p.z); var best := []
	for q in P.bi.size() / 6:
		var o := P.bi[q * 6]; var n := P.bi[q * 6 + 1]; if n < 3 or P.bv[o].distance_to(g) > 90: continue
		var mid := Vector2.ZERO; for i in n: mid += P.bv[o + i] / n
		for i in n:
			var a := P.bv[o + i]; var b := P.bv[o + (i + 1) % n]; if a.distance_to(b) < 2.2: continue
			var m := Geometry2D.get_closest_point_to_segment(g, a.lerp(b, minf(0.45, 1.1 / a.distance_to(b))), b.lerp(a, minf(0.45, 1.1 / a.distance_to(b)))); var nn := (b - a).orthogonal().normalized(); if nn.dot((a + b) / 2 - mid) < 0: nn = -nn
			var d := m.distance_to(g); if nn.dot(g - m) > 0.0 and d < reach and (best.is_empty() or d < best[0]): best = [d, m, nn, mid]
	if best.is_empty(): return {}
	var w: Vector2 = best[1] + best[2] * 0.7; return {"p": [w.x, P.height(w.x, w.y), w.y], "yaw": atan2(best[2].x, best[2].y), "c": [best[3].x, best[3].y]}
func mine_near() -> Dictionary:
	var p: Vector3 = main.player.global_position; for q in here(): if Vector2(q.p[0] - p.x, q.p[2] - p.z).length() < 9.0: return q
	return {}
func open() -> void:
	var L: Life = main.life; var q := mine_near(); if L.room or main.player.vehicle: GameState.toast.emit("My real house", "Go outside and stand on foot before the building."); return
	if not q.is_empty():
		L.ask("My place", "“%s” is yours. What do you want to change?" % q.name, [["Another name", func(): L.close(); _name(func(t): q.name = t; _changed())], ["Colour of the board", _colour.bind(q)], ["My own photo beside the door", _photo.bind(q)], ["Take it away", func(): L.close(); all()[World.P.id].erase(q); _changed()], ["Leave it", L.close]]); return
	var d := door(main.player.global_position); if d.is_empty(): GameState.toast.emit("My real house", "No building here. Find yours on the map, go there and stand before its door."); return
	L.ask("My real house", "Is the building before you yours in real life? Then it can be your home or your shop here too. It costs nothing and stays on this computer.", [["This is my home", func(): L.close(); _name(_make.bind(d, "home", ""))], ["This is my shop", _shop.bind(d)], ["No, another one", L.close]])
func _shop(d: Dictionary) -> void:
	var o := []; for k in KINDS: o.append([k, func(): main.life.close(); _name(_make.bind(d, "shop", KINDS[k]))])
	main.life.ask("My shop", "What do people buy there?", o)
func _name(f: Callable) -> void: main.typing.open(f, "The name on the board, for example: Anbu Illam")
func _make(t: String, d: Dictionary, kind: String, sells: String) -> void:
	add(t, d, kind, sells); if kind == "home": GameState.toast.emit("Welcome home", "Your door is open. E goes in.")
	else: GameState.toast.emit("Your shop", "The board with your name hangs over the door.")
func add(t: String, d: Dictionary, kind: String, sells := "") -> Dictionary:
	var q := d.duplicate(true); q.name = t.left(28); q.kind = kind; q.sells = sells; q.col = "Green" if kind == "home" else "Red"; q.photo = ""; if not all().has(World.P.id): all()[World.P.id] = []
	all()[World.P.id].append(q); _changed()
	if kind == "home": main.dwell.keep_old(); GameState.home = {"place": World.P.id, "x": q.p[0], "z": q.p[2], "rent": 0, "rk": "home", "owned": true, "due": GameState.day + 7}
	return q
func _changed() -> void: store(); main.life._homes_for = ""; build()
func _colour(q: Dictionary) -> void:
	var o := []; for k in COLS: o.append([k, func(): main.life.close(); q.col = k; _changed()])
	main.life.ask("Colour of the board", "Which one?", o)
## Pictures are put into a folder by the player; the newest one is taken.
func _photo(q: Dictionary) -> void:
	main.life.close(); DirAccess.make_dir_recursive_absolute(PHOTOS); var L := Array(DirAccess.get_files_at(PHOTOS)).filter(func(f): return f.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"])
	if L.is_empty(): OS.shell_open(ProjectSettings.globalize_path(PHOTOS)); GameState.toast.emit("Your photo", "A folder opens. Put a picture into it, then choose this again."); return
	L.sort_custom(func(a, b): return FileAccess.get_modified_time(PHOTOS + a) > FileAccess.get_modified_time(PHOTOS + b)); q.photo = L[0]; _changed()
func build() -> void:
	if _root: _root.queue_free()
	_root = Node3D.new(); add_child(_root); for q in here(): _board(q)
func _board(q: Dictionary) -> void:
	var c: Color = COLS.get(q.col, COLS.Green); var ink := Color(1, 0.96, 0.84) if q.col != "Yellow" else Color(0.12, 0.07, 0.04); var W := clampf(1.6 + String(q.name).length() * 0.15, 2.2, 5.0); var b := MeshBuilder.new(); var H := 0.62
	b.box("wood", Vector3(0, 2.78, -0.60), Vector3(W + 0.14, H + 0.14, 0.07), Color(0.42, 0.26, 0.14), "fblrtd"); b.box("signpaint", Vector3(0, 2.78, -0.555), Vector3(W, H, 0.03), c, "f"); for s in [-1, 1]: b.box("metal", Vector3(s * W * 0.36, 3.20, -0.42), Vector3(0.03, 0.03, 0.5), Color(0.2, 0.2, 0.2), "fblrtd"); b.box("bulb", Vector3(s * W * 0.36, 3.17, -0.18), Vector3(0.12, 0.08, 0.12), Color(1, 0.9, 0.7), "fblrd")
	if q.kind == "home":      # a tulsi pot, a mat and mango leaves over the door
		b.lathe("paint", Vector3(1.15, 0, -0.15), [Vector2(0.16, 0), Vector2(0.13, 0.12), Vector2(0.20, 0.40), Vector2(0.22, 0.44)], 10, Color(0.62, 0.24, 0.14)); b.box("cloth", Vector3(0, 0.02, 0.15), Vector3(0.95, 0.03, 0.55), Color(0.45, 0.16, 0.12), "fblrt")
		for i in 9: b.quad("leaf_solid", Vector3(-0.50 + i * 0.125 - 0.04, 2.20, -0.60), Vector3(-0.50 + i * 0.125 + 0.04, 2.20, -0.60), Vector3(-0.50 + i * 0.125 + 0.05, 2.40, -0.60), Vector3(-0.50 + i * 0.125 - 0.05, 2.40, -0.60), Color(0.5, 0.8, 0.3))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 150; _root.add_child(m); m.position = Vector3(q.p[0], World.P.height(q.p[0], q.p[2]), q.p[2]); m.rotation.y = q.yaw; var l: Label3D = main.hubs._text(q.name, W - 0.25, H - 0.16, ink, 0.01); l.position = Vector3(0, 2.78, -0.53); m.add_child(l)
	if q.get("photo", "") != "" and FileAccess.file_exists(PHOTOS + q.photo):
		var im := Image.load_from_file(PHOTOS + q.photo); if im: im.resize(512, maxi(64, int(512.0 * im.get_height() / maxi(1, im.get_width())))); im.generate_mipmaps(); var pm := QuadMesh.new(); pm.size = Vector2(1.2, 1.2 * im.get_height() / 512.0); var sm := StandardMaterial3D.new(); sm.albedo_texture = ImageTexture.create_from_image(im); sm.roughness = 0.6; pm.material = sm; var ph := MeshInstance3D.new(); ph.mesh = pm; ph.position = Vector3(-1.35, 1.65, -0.60); m.add_child(ph); m.set_meta("photo", true)
	if q.kind == "shop" and q.get("sells", "") != "": var sp := Fair.Spot.new(); sp.label = q.name; sp.f = func(): main.store.open([q.sells], q.name); m.add_child(sp); sp.position = Vector3(0, 0, 0.4)
