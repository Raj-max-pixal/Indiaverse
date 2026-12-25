class_name Dining extends Node
## Eating like people do: you take a seat, the waiter comes to the table, the food comes a moment later, and the family beside you wants to know where you are from.
const ASK := [["You are new here? How are you?", [["I am fine, and you?", "Fine, fine. Only the sambar is too thin today."], ["Hungry!", "Then you are in the right place. Take the vada, trust me."], ["A little tired", "Eat well, sleep well. My doctor says the same and takes two hundred rupees."]]],
	["Where are you from?", [["From here", "Really? Then you know my cousin. Everybody knows my cousin."], ["From far away", "And you came for our food! Tell them at home."], ["From everywhere", "Ah, a philosopher. They always order coffee."]]],
	["Is that good, what you have?", [["Very good", "I will take the same. Waiter! The same!"], ["Try some", "No, no. Well, one bite. Oh! Oh, that is good."], ["My mother makes it better", "Every mother does. Tell her that today."]]],
	["What do you do, if I may ask?", [["This and that", "The best job. No boss, no pension."], ["I look for work", "Ask at the counter here. They always need somebody who smiles."], ["I help people", "Then God will pay you. He pays late, but he pays."]]]]
var main: Node
var on := false
var state := ""                    # "", "come", "ask", "cook", "bring", "eat"
var dish: Array = []
var got := 0.0                     # how much of the dish is eaten
var talked := 0
var waiter: Interior.Person
var _seat := Vector3.ZERO          # in the room
var _yaw := 0.0
var _top := Vector3.ZERO           # where the plate stands
var _t := 0.0
var _talk := 0.0
var _plate: Node3D
var _own: Node3D                   # stool and table that were brought for you
var _done: Callable
var _held := false
## True when this spot of a room is a free seat at a table.
func at_spot(q: Array) -> bool:
	if q[1] != "dine": return false
	sit(q[3][0], q[3][1], q[3][2]); return true
func sit(seat: Vector3, yaw: float, top: Vector3) -> void:
	var L: Life = main.life; var P: Player = main.player; _end(); on = true; state = "come"; _seat = seat; _yaw = yaw; _top = top; _t = 0.0; talked = 0; _talk = 9.0; L.close()
	L.busy = {"act": "", "sit": 1.0, "left": INF, "at": L.room.position + seat + Vector3.UP * 0.02, "yaw": yaw, "line": "[E]  Call the waiter        [F]  Get up", "back": P.global_position, "back_yaw": P.heading}; L._hold_player(); P.cam.yaw = yaw + PI + 0.7; P.cam.pitch = -0.30; P.cam._want = 2.3; P.cam.snap()
	waiter = Cast.person(L.room, main, "man_formal", L.room.position + _kitchen(), 0.0, "", "Waiter", {"top": Color(0.93, 0.92, 0.88), "bottom": Color(0.12, 0.12, 0.14)}); waiter.player = null; waiter.go = _beside(); waiter.pace = 1.5
func _kitchen() -> Vector3:
	for s in main.life.room.spots: if s[1] == "counter": return Vector3(s[0].x - 1.6, _seat.y, s[0].z - 0.3)
	return Vector3(_seat.x + 2.0, _seat.y, _seat.z)
func _beside() -> Vector3: var f := Vector3(sin(_yaw), 0, cos(_yaw)); var r := f.cross(Vector3.UP); return _seat + r * (0.95 if (_kitchen() - _seat).dot(r) > 0 else -0.95) + f * 0.25
func _look_at_you() -> void: var d := _seat - waiter.position; waiter.yaw = atan2(d.x, d.z)
## One dish of the menu for here. Takes a seat first when you still stand.
func serve(f: Dictionary, x: Array, done: Callable) -> bool:
	var L: Life = main.life; if L.room == null or main.journey.on: return false
	if not on:
		var q: Array = []; for s in L.room.spots: if s[1] == "dine": q = s; break
		if q.is_empty(): _bring_table()
		else: sit(q[3][0], q[3][1], q[3][2])
		waiter.position = _beside(); waiter.go = Vector3.INF
	dish = x; _done = done; got = 0.0; state = "cook"; _t = 0.0; _talk = 1.0; _look_at_you(); waiter.go = _kitchen(); waiter.pace = 2.2; L.busy.line = "%s is coming        [F]  Get up" % x[1]; _clear(); return f.size() >= 0
## In a hall without tables a small one is put before you.
func _bring_table() -> void:
	var L: Life = main.life; var P: Player = main.player; var p := P.global_position - L.room.position; var f := Vector3(sin(P.heading), 0, cos(P.heading)); _own = Node3D.new(); L.room.add_child(_own); _own.position = p; _own.rotation.y = P.heading; var b := MeshBuilder.new(); b.box("wood", Vector3(0, 0.42, 0), Vector3(0.40, 0.05, 0.36), Color(0.45, 0.28, 0.15), "fblrtd"); b.box("wood", Vector3(0, 0.73, 0.62), Vector3(0.62, 0.04, 0.50), Color(0.50, 0.32, 0.18), "fblrtd")
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: b.box("wood", Vector3(x * 0.16, 0.2, z * 0.14), Vector3(0.04, 0.42, 0.04), Color(0.38, 0.23, 0.12), "fblr"); b.box("wood", Vector3(x * 0.27, 0.36, 0.62 + z * 0.21), Vector3(0.04, 0.72, 0.04), Color(0.38, 0.23, 0.12), "fblr")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); _own.add_child(m); sit(p, P.heading, p + f * 0.58 + Vector3.UP * 0.755)
func _clear() -> void: if is_instance_valid(_plate): _plate.queue_free()
static func colour(k: String) -> Color: return {"tiffin": Color(0.93, 0.86, 0.66), "rice": Color(0.96, 0.92, 0.80), "curry": Color(0.70, 0.26, 0.08), "street": Color(0.82, 0.55, 0.20), "sweet": Color(0.92, 0.52, 0.18), "drink": Color(0.50, 0.30, 0.16)}.get(k, Color(0.9, 0.8, 0.6))
## What stands on the table: a leaf with the dish and its small sides, or a tumbler in its bowl.
static func plate(k: String, name_: String) -> Node3D:
	var n := Node3D.new(); var c := colour(k)
	if k == "drink":
		var b := MeshBuilder.new(); b.lathe("metal", Vector3.ZERO, [Vector2(0, 0), Vector2(0.050, 0.0), Vector2(0.062, 0.035), Vector2(0.056, 0.035), Vector2(0.046, 0.006)], 16, Color(0.86, 0.84, 0.78)); b.lathe("metal", Vector3(0, 0.004, 0), [Vector2(0.030, 0), Vector2(0.032, 0.085), Vector2(0.038, 0.095), Vector2(0.033, 0.092)], 16, Color(0.86, 0.84, 0.78)); b.lathe("flat", Vector3(0, 0.086, 0), [Vector2(0.033, 0), Vector2(0.0, 0.004)], 14, Color(0.80, 0.62, 0.42) if "offee" in name_ or "chai" in name_ else c); var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); return n
	var l := MeshInstance3D.new(); l.mesh = Feast.leaf_mesh(); l.scale = Vector3(0.78, 1, 0.85); n.add_child(l); var H: Array = [[0.0, 0.03, 0.085, c]]; if k in ["tiffin", "rice"]: H.append_array([[-0.17, -0.04, 0.034, Color(0.72, 0.38, 0.08)], [0.15, -0.05, 0.032, Color(0.94, 0.94, 0.90)], [0.17, 0.03, 0.026, Color(0.62, 0.14, 0.05)]])
	elif k == "curry": H.append_array([[-0.15, 0.0, 0.060, Color(0.94, 0.86, 0.66)], [0.16, -0.03, 0.028, Color(0.80, 0.30, 0.45)]])
	if "dosa" in name_.to_lower() or "Uttapam" in name_: H[0] = [0.0, 0.03, 0.02, c]; var b := MeshBuilder.new(); b.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.16, 0.045, 0.02)); b.lathe("dirt", Vector3.ZERO, [Vector2(0.026, 0), Vector2(0.036, 0.02), Vector2(0.036, 0.30), Vector2(0.026, 0.32)], 12, Color(0.80, 0.52, 0.20)); var d := MeshInstance3D.new(); d.mesh = b.commit(); n.add_child(d)
	for q in H: n.add_child(Feast.heap(q))
	return n
func order_menu() -> void: state = "ask"; main.play.menu_card(main.life.room.f)
func stand_up() -> void:
	var L: Life = main.life; var b := L.busy; L.close(); _end(); if b.has("at"): L._stop_busy(); if b.has("back"): main.player.teleport(b.back, b.back_yaw)
func _end() -> void:
	on = false; state = ""; _clear(); if is_instance_valid(waiter): waiter.queue_free()
	if is_instance_valid(_own): _own.queue_free()
	if _held: main.player.rig.hold(""); _held = false
func arrive() -> void: _end()
func _process(dt: float) -> void:
	if not on: return
	var L: Life = main.life; if L.room == null or L.busy.is_empty() or not is_instance_valid(waiter): _end(); return
	if main.state != main.PLAY: return
	_t += dt; if not L.asking() and (GameInput.just("vehicle") or GameInput.just("jump")): stand_up(); return
	match state:
		"come":
			if waiter.go == Vector3.INF: _look_at_you(); if _t > 0.6: order_menu()
			else: _t = 0.0
		"ask": if not L.asking() and GameInput.just("interact"): order_menu()
		"cook": if _t > 1.9: state = "bring"; waiter.position = _kitchen() if waiter.go == Vector3.INF else waiter.position; waiter.go = _beside(); waiter.rig.hold("glass" if dish[4] == "drink" else "plate")
		"bring":
			if waiter.go == Vector3.INF or _t > 6.0:
				waiter.go = Vector3.INF; waiter.position = _beside(); waiter.rig.hold(""); _look_at_you(); _plate = plate(dish[4], dish[1]); L.room.add_child(_plate); _plate.position = _top; _plate.rotation.y = _yaw + PI; Sfx.play("click", -8, 0.8); state = "eat"; _t = 0.0; L.busy.act = "drink" if dish[4] == "drink" else "eat"; L.busy.line = dish[1]; if dish[4] == "drink": main.player.rig.hold("glass"); _held = true
				waiter.go = _kitchen() if dish[4] != "" else Vector3.INF; waiter.pace = 1.2
		"eat":      # hunger goes with every bite, not at the end
			var x := minf(dt / 6.0, 1.0 - got); got += x; GameState.hunger = maxf(0.0, GameState.hunger - float(dish[3]) * x); if is_instance_valid(_plate) and dish[4] != "drink": for c in _plate.get_children().slice(1): c.scale = Vector3.ONE * maxf(0.12, 1.0 - got)
			if got >= 0.999: L.busy.act = ""; state = "ask"; L.busy.line = "[E]  Order something more        [F]  Get up"; if _held: main.player.rig.hold(""); _held = false
			if got >= 0.999: _done.call()
	_talk -= dt; if _talk < 0.0 and state in ["cook", "eat"] and not L.asking() and talked < 2: _neighbour()
## Somebody who sits near talks to you.
func _neighbour() -> void:
	var L: Life = main.life; _talk = 7.0; var best: Interior.Person = null; var bd := 7.0; for q in L.room.staff: var d: float = q.position.distance_to(_seat); if q.sit > 0.5 and d < bd: bd = d; best = q
	if best == null: talked = 9; return
	var k: int = (GameState.day + talked + absi(hash(L.room.f.get("n", "")))) % ASK.size(); talked += 1; var w := "Aunty at the next table" if best.get_meta("woman", false) else "Uncle at the next table"; if best.act == "eat": best.act = "talk"
	var after := func(a: String) -> void: Voice.say(a, 31, best.get_meta("woman", false)); L.ask(w, a, [["Nice to meet you", L.close]]); GameState.count("tabletalk"); if is_instance_valid(best): best.act = "eat"
	Voice.say(ASK[k][0], 31, best.get_meta("woman", false)); L.ask(w, ASK[k][0], ASK[k][1].map(func(o): return [o[0], after.bind(o[1])]))
## Eating at home or anywhere in a room: down on the floor, legs crossed, the plate before you.
static func floor_(m: Node) -> void:
	var L: Life = m.life; if L.room == null or L.busy.is_empty() or L.busy.has("sit"): return
	L.busy["sit"] = 1.0; L.busy["cross"] = true
