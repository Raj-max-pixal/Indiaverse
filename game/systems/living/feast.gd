class_name Feast extends Node3D
## The free wedding meal on a banana leaf: you sit at the long table between the guests, the servers come with their buckets one after the other,
## and at the end you fold the leaf. The order changes from house to house; this is one common way in the south.
const COURSES := [["Water on the leaf", "You sprinkle some water and wipe the leaf.", []],
	["Salt, pickle and a drop of payasam", "The sweet first, for a good beginning.", [[-0.23, -0.10, 0.018, Color(0.95, 0.95, 0.93)], [-0.19, -0.10, 0.022, Color(0.62, 0.12, 0.04)], [0.22, 0.09, 0.030, Color(0.90, 0.72, 0.42)]]],
	["Beans poriyal, kootu, potato, appalam, vadai", "\"Enough, enough!\" Nobody listens.", [[-0.13, -0.10, 0.034, Color(0.26, 0.48, 0.12)], [-0.05, -0.10, 0.034, Color(0.80, 0.68, 0.30)], [0.03, -0.10, 0.036, Color(0.78, 0.50, 0.12)], [0.12, -0.10, 0.050, Color(0.93, 0.80, 0.50)], [0.21, -0.09, 0.034, Color(0.62, 0.36, 0.12)]]],
	["Rice, dal and ghee", "A white hill, a yellow lake, and two spoons of ghee.", [[0.0, 0.05, 0.090, Color(0.97, 0.96, 0.92)], [0.0, 0.05, 0.045, Color(0.88, 0.66, 0.16)]]],
	["Sambar", "From the steel bucket, faster than you can say stop.", [[0.02, 0.055, 0.060, Color(0.72, 0.38, 0.08)]]],
	["Rasam", "Pepper, garlic, tamarind. Your nose opens.", [[-0.02, 0.05, 0.055, Color(0.55, 0.20, 0.05)]]],
	["Payasam and a laddu", "Vermicelli, milk, cashew. You drink it from the leaf.", [[0.20, 0.06, 0.045, Color(0.94, 0.84, 0.62)], [0.25, 0.0, 0.026, Color(0.95, 0.62, 0.08)]]],
	["Curd rice, buttermilk and a banana", "Now the stomach is at peace.", [[0.0, 0.05, 0.075, Color(0.98, 0.98, 0.96)], [-0.22, 0.06, 0.030, Color(0.92, 0.78, 0.16)]]],
	["You fold the leaf and take a betel leaf", "\"You ate nothing!\" says the uncle. You cannot stand up.", []]]
var main: Node
var on := false
var i := -1
var _t := 0.0
var _leaf: Node3D
var _srv: CharacterRig
var _seat := Vector3.ZERO
var _yaw := 0.0
var _side := Vector3.RIGHT
static func leaf_mesh() -> ArrayMesh:
	var b := MeshBuilder.new(); var c := Color(0.20, 0.46, 0.12); var n := 10
	for k in n:
		var x0 := -0.32 + 0.64 * k / n; var x1 := -0.32 + 0.64 * (k + 1) / n; var w := func(x: float) -> float: return 0.165 * sqrt(clampf((x + 0.335) / 0.22, 0.0, 1.0))      # the narrow tip lies on the left of the guest
		for s in [1.0, -1.0]:
			var z0: float = w.call(x0) * s; var z1: float = w.call(x1) * s; var A := Vector3(x0, 0.004, 0); var B := Vector3(x1, 0.004, 0); var C := Vector3(x1, 0.010, z1); var D := Vector3(x0, 0.010, z0)
			if s > 0: b.quad("gloss", D, C, B, A, c.lightened(0.05 * (k % 2)))
			else: b.quad("gloss", A, B, C, D, c.lightened(0.05 * (k % 2)))
	b.box("gloss", Vector3(0, 0.008, 0), Vector3(0.63, 0.008, 0.010), Color(0.52, 0.66, 0.26), "fbt"); return b.commit()
static func heap(q: Array) -> MeshInstance3D:
	var b := MeshBuilder.new(); var r: float = q[2]; b.lathe("dirt", Vector3(q[0], 0.008, q[1]), [Vector2(r, 0), Vector2(r * 0.82, r * 0.26), Vector2(r * 0.4, r * 0.42), Vector2(0, r * 0.46)], 12, q[3]); var m := MeshInstance3D.new(); m.mesh = b.commit(); return m
## seat: where you sit; yaw: which way you look (over the table).
func begin(seat: Vector3, yaw: float) -> void:
	if on: return
	if GameState.hunger < 0.05 and int(GameState.more.get("feast", -1)) == GameState.day: GameState.toast.emit("You are full", "The uncle is sad about it. Come back hungry."); return
	on = true; i = -1; _t = 0.0; _seat = seat; _yaw = yaw; var f := Vector3(sin(yaw), 0, cos(yaw)); _side = f.cross(Vector3.UP); _leaf = Node3D.new(); add_child(_leaf); _leaf.global_position = seat + f * 0.62 + Vector3.UP * 0.775; _leaf.rotation.y = yaw + PI; var m := MeshInstance3D.new(); m.mesh = leaf_mesh(); _leaf.add_child(m)
	var P: Player = main.player; main.life.busy = {"act": "eat", "sit": 1.0, "left": 999.0, "done": _over, "at": seat, "yaw": yaw, "line": "The wedding meal", "back": P.global_position, "back_yaw": P.heading}; main.life._hold_player(); P.cam.yaw = yaw + PI + 0.6; P.cam.pitch = -0.42; P.cam._want = 2.4; P.cam.snap()
	_srv = CharacterRig.make("man_veshti", {"skin": Npc.SKINS[1], "top": Color(0.95, 0.94, 0.90)}); add_child(_srv); _srv.global_position = seat + f * 1.5 + _side * 4.0; _srv.hold("bucket"); _next()
func _next() -> void:
	i += 1; if i >= COURSES.size(): main.life.busy.left = 0.0; return
	_t = 3.0 if i != 3 else 3.6; var q: Array = COURSES[i]; for h in q[2]: _leaf.add_child(heap(h))
	if i == COURSES.size() - 1: for c in _leaf.get_children().slice(1): c.queue_free()
	if i == COURSES.size() - 1: (_leaf.get_child(0) as Node3D).scale.z = 0.52
	main.hud.set_dialogue(q[0], q[1]); Sfx.play("click", -14)
func _process(dt: float) -> void:
	if not on: return
	if main.life.busy.is_empty() or main.state != main.PLAY and main.state != main.PAUSED: _end(); return
	_t -= dt; main.life.busy.act = "eat" if i > 0 and i < COURSES.size() - 1 and _t < 2.2 else "wipe" if i == 0 else "pray"; main.hud.say_prompt("[E]  Next course        [F]  Get up")
	var f := Vector3(sin(_yaw), 0, cos(_yaw)); var x := sin(Time.get_ticks_msec() * 0.0011) * 1.3 if _t > 1.8 else _side.dot(_srv.global_position - _seat) + dt * 0.9; var to := _seat + f * 1.5 + _side * clampf(x, -4, 4); to.y = World.ground(to); var d := to - _srv.global_position; _srv.speed = minf(d.length() / maxf(dt, 0.001), 1.2); _srv.global_position = _srv.global_position.move_toward(to, dt * 1.6); _srv.rotation.y = lerp_angle(_srv.rotation.y, _yaw + PI, 0.1); _srv.act = "load" if _t > 2.0 else ""; _srv.animate(dt)
	if GameInput.just("vehicle"): main.life.busy.left = 0.0; return
	if _t <= 0 or GameInput.just("interact"): _next()
func _over() -> void:
	var share := clampf(float(i) / (COURSES.size() - 1), 0.0, 1.0); _end(); main.life.eat(share, 40 * share); main.living.drink(0.8 * share); if share > 0.7: GameState.more["feast"] = GameState.day; GameState.count("feast"); Seen.add("food", "Wedding meal on a banana leaf"); GameState.toast.emit("The wedding meal", "Free, like for every guest. A small bag with coconut and betel leaf goes home with you."); Goods.give("coconut")
func _end() -> void:
	on = false; main.hud.set_dialogue("", ""); main.hud.say_prompt(""); if is_instance_valid(_leaf): _leaf.queue_free()
	if is_instance_valid(_srv): _srv.queue_free()
