class_name Warm extends Node
## Loads and draws every kind of thing once while the loading screen is up. Without this the game stopped for a moment
## whenever the first animal, tree, dress or vehicle of a kind came into view: read from the disk, sent to the graphics chip, shader built.
const DIRS := ["res://assets/vehicles/", "res://assets/characters/", "res://assets/animals/", "res://assets/nature/", "res://assets/people/"]
static var kept := {}                   # path -> resource; holding them keeps them in memory
static var asked: Array[String] = []
var main: Node
var _shown := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if asked.is_empty():
		for d in DIRS: for f in ResourceLoader.list_directory(d): if f.ends_with(".glb"): asked.append(d + f)
	if not Web.on(): for p in asked: if not kept.has(p): ResourceLoader.load_threaded_request(p)
var _wait := 8.0
var _now := ""
## In a browser loading is slow and memory is short: nothing waits for it, the common things come one by one while you play.
const COMMON := ["vehicles/auto", "characters/man_shirt", "people/head_man_shirt", "people/hair_man_shirt", "characters/woman_sari", "people/head_woman_sari", "people/hair_woman_sari", "vehicles/scooter", "characters/man_tee", "people/head_man_tee", "people/hair_man_tee", "vehicles/car", "characters/man_veshti", "vehicles/moped", "vehicles/bus", "vehicles/hatch", "characters/woman_kurta", "people/head_woman_kurta", "people/hair_woman_kurta", "vehicles/bike"]
func _process(dt: float) -> void:
	if not Web.on(): left(); return
	if main.state != main.PLAY: return
	_wait -= dt; if _wait > 0: return
	_wait = 0.5
	if _now != "":
		if ResourceLoader.load_threaded_get_status(_now) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		kept[_now] = ResourceLoader.load_threaded_get(_now); _now = ""; _wait = 2.0; return
	for q in COMMON: var p: String = "res://assets/%s.glb" % q; if not kept.has(p) and ResourceLoader.exists(p): _now = p; ResourceLoader.load_threaded_request(p); return
	set_process(false)
## How many are still on their way.
func left() -> int:
	if Web.on(): return 0
	var n := 0
	for p in asked:
		if kept.has(p): continue
		match ResourceLoader.load_threaded_get_status(p):
			ResourceLoader.THREAD_LOAD_LOADED: kept[p] = ResourceLoader.load_threaded_get(p)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS: n += 1
			_: kept[p] = null
	if n == 0: set_process(false)
	return n
func share() -> float: return 1.0 if Web.on() else float(kept.size()) / maxf(1.0, asked.size())
## One of everything in front of the camera for a few pictures, hidden behind the loading screen.
func show_all(at: Transform3D) -> void:
	if Web.on(): return
	var k := DayNight.rich(); if _shown == 1 + int(k): return
	_shown = 1 + int(k); var root := Node3D.new(); main.add_child(root); root.global_transform = at; var L: Array[Node3D] = []
	for n in ["neem", "rain", "palm", "oak", "jack", "bougain", "scooter", "auto", "car", "chair", "crate", "tank", "pole", "lamp", "stall", "trash", "tyre", "cement", "fern", "shrub_a", "shrub_b", "rock", "boulder_a", "box_a", "box_b", "wood_crate", "far_neem", "far_palm"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Props.mesh(n); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); mm.set_instance_color(0, Color.WHITE); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; L.append(mi)
		if n in Props.LITE: var m2 := MultiMeshInstance3D.new(); var o := MultiMesh.new(); o.transform_format = MultiMesh.TRANSFORM_3D; o.use_colors = true; o.mesh = Props.lite(n); o.instance_count = 1; o.set_instance_transform(0, Transform3D()); o.set_instance_color(0, Color.WHITE); m2.multimesh = o; L.append(m2)
	for k2 in Vehicle.SPECS: if ResourceLoader.exists("res://assets/vehicles/%s.glb" % k2): L.append(Vehicle.model(k2))
	for k2 in Animal.KINDS: var a := Animal.make(k2, 1); if a: L.append(a)
	for p in kept: if kept[p] is PackedScene and p.begins_with(DIRS[1]): L.append(CharacterRig.make(p.get_file().trim_suffix(".glb")))
	var lamp := OmniLight3D.new(); lamp.omni_range = 60; lamp.position = Vector3(0, 2, -8); root.add_child(lamp)
	for i in L.size(): var q := L[i]; q.process_mode = Node.PROCESS_MODE_DISABLED; root.add_child(q); q.position = Vector3((i % 12 - 5.5) * 1.1, (i / 12 - 3) * 1.0, -14.0); q.scale = Vector3.ONE * 0.12
	for i in 3: await get_tree().process_frame
	lamp.hide()
	for i in 2: await get_tree().process_frame
	root.queue_free()
