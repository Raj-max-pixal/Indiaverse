class_name BusRun extends Node3D
## Passengers of the bus you drive as a job: they wait at each stop, get in when you halt, sit at the windows and get out where they want to go.
var main: Node
var folk: Array = []             # [rig, where it goes, "in" | "out", done]
var on_board := 0
var _wait: Array = []
var _left := 0.0
var _busy := false
var _rows: Array = []
const SAY := ["Move inside, move inside!", "Two tickets, bus stand!", "Conductor, one Gandhi Street!", "Hold right, hold right!", "Driver sir, slowly please, there are eggs in my bag."]
func _new(p: Vector3) -> CharacterRig:
	var look: String = ["man_shirt", "woman_sari", "man_veshti", "woman_kurta", "man_tee", "woman_elder"].pick_random(); var t := {"skin": Npc.SKINS[randi() % Npc.SKINS.size()]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k].pick_random()
	var r := CharacterRig.make(look, t); add_child(r); r.global_position = Vector3(p.x, World.ground(p), p.z); return r
func clear() -> void:
	for r in _wait: r.queue_free()
	for f in folk: f[0].queue_free()
	for r in _rows: if is_instance_valid(r): r.queue_free()
	_wait = []; folk = []; _rows = []; on_board = 0; _busy = false
## A new stop is on: people stand there, on the left side of the road.
func stop(s: Dictionary) -> void:
	if int(s.i) == 0: clear()
	for r in _wait: r.queue_free()
	_wait = []; _busy = false; var P := World.P; var b := P.nearest(s.beam, 8, 2); if b[0] < 0: return
	var a := P.along(b[0], b[1]); var way: PackedVector3Array = P.route(main.player.global_position, s.beam); var t: Vector3 = a[1]; if way.size() > 1 and t.dot(way[-1] - way[-2]) < 0: t = -t
	var n: Vector3 = Vector3.UP.cross(t).normalized(); s["side"] = n
	for i in randi_range(2, 4) if int(s.i) < int(s.of) - 1 else 0: var q: Vector3 = a[0] + n * (P.ewidth(b[0]) / 2 + 1.0) + t * (i * 0.8 - 1.2); var r := _new(q); r.rotation.y = atan2(-n.x, -n.z); r.act = ["", "look", "fold", "call"][i % 4]; _wait.append(r)
## Called while the bus stands at the stop: true when everybody is in and out.
func served(s: Dictionary) -> bool:
	var v: Vehicle = main.player.vehicle; if v == null: return false
	if not _busy:
		_busy = true; _left = 9.0; var out := mini(on_board, randi_range(1, 3)) if int(s.i) < int(s.of) - 1 else on_board; var side := v.global_basis.x; if side.dot(s.get("side", side)) < 0: side = -side
		var door := v.global_position + side * (v.size.x / 2 + 0.35) + v.global_basis.z * (v.size.z * 0.28)
		for i in mini(out, 5): var r := _new(door + v.global_basis.z * -0.4 * i); folk.append([r, door + side * (4.0 + i * 0.7) + v.global_basis.z * (i * 1.6 - 3.0), "out", false])
		on_board -= out; for r in _wait: folk.append([r, door, "in", false])
		if out > 0: s["tips"] = int(s.get("tips", 0)) + out * 4
		_wait = []; Sfx.play("lock", -8); if folk.size() > 0: GameState.toast.emit("Conductor", SAY.pick_random())
	_left -= get_process_delta_time(); if folk.all(func(f): return f[3] or f[2] == "out" and f[0].global_position.distance_to(v.global_position) > 3.0) or _left <= 0 or folk.is_empty(): _finish(v); return true
	main.hud.say_prompt("Passengers are getting in and out · %d on board" % on_board); return false
func _finish(v: Vehicle) -> void:
	for f in folk: if f[2] == "in" and not f[3]: on_board += 1; f[3] = true; f[0].hide()
	main.hud.say_prompt(""); _busy = false; _fill(v); GameState.toast.emit("Bus", "%d passengers on board. Off we go." % on_board)
## Heads at the windows.
func _fill(v: Vehicle) -> void:
	for r in _rows: if is_instance_valid(r): r.queue_free()
	_rows = []; for i in mini(on_board, 6): var r := _new(v.global_position); r.reparent(v); r.position = Vector3(0.62 if i % 2 else -0.62, 0.75, v.size.z * 0.20 - int(i / 2) * 1.5); r.rotation = Vector3.ZERO; r.sit = 1.0; r.animate(0.1); _rows.append(r)
func _process(dt: float) -> void:
	var s: Dictionary = main.life.shift
	if s.get("id", "") != "bus": if folk.size() + _wait.size() + _rows.size() > 0: clear()
	if s.get("id", "") != "bus": return
	for r in _wait: r.speed = 0; r.animate(dt)
	for f in folk.duplicate():
		var r: CharacterRig = f[0]; if f[3] and f[2] == "in": r.queue_free(); folk.erase(f); continue
		var w: Vector3 = (f[1] - r.global_position) * Vector3(1, 0, 1); if w.length() < 0.35:
			if f[2] == "in": f[3] = true; on_board += 1; r.hide()
			else: r.queue_free(); folk.erase(f)
			continue
		r.act = ""; r.speed = 1.7; r.global_position += w.limit_length(1.7 * dt); r.global_position.y = World.ground(r.global_position); r.rotation.y = lerp_angle(r.rotation.y, atan2(w.x, w.z), 1 - exp(-8 * dt)); r.animate(dt)
