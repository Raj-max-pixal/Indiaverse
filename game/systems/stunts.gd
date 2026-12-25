class_name Stunts extends Node
## Two-wheelers: how the rider holds on, and what a brave one can do. Q lifts the front wheel, R stands the bike on its nose while braking, X stands up on the pegs.
## Keep the balance: held too long, it goes over backwards.
const GRIP := {"bike": Vector3(0.36, 1.12, 0.30), "police_bike": Vector3(0.36, 1.12, 0.30), "scooter": Vector3(0.31, 1.04, 0.39), "moped": Vector3(0.31, 1.04, 0.39), "escooter": Vector3(0.31, 1.04, 0.39), "vandi": Vector3(0.31, 1.07, 0.46), "cruiser": Vector3(0.38, 1.13, 0.25), "streetbike": Vector3(0.35, 1.10, 0.36), "racer": Vector3(0.28, 0.98, 0.42), "cycle": Vector3(0.27, 1.02, 0.42)}
var main: Node
var up := 0.0                      # metres on the back wheel
var nose := 0.0
var best := 0.0
var msg := 0.0
var stand := 0.0
var _boo := 0.0
var _said := false
## Legs, back and hands of someone on this vehicle. {} for all that have a seat to lean on.
static func pose(k: String) -> Dictionary:
	if not GRIP.has(k): return {}
	var o := {"hand": GRIP[k], "th": 1.38, "sh": 1.50, "splay": 0.10, "lean": 0.24, "fwd": 0.12}
	match k:
		"bike", "police_bike", "streetbike": o.merge({"th": 1.12, "sh": 1.62, "splay": 0.24, "lean": 0.26, "fwd": 0.0 if k != "streetbike" else 0.06}, true)
		"racer": o.merge({"th": 1.22, "sh": 1.88, "splay": 0.22, "lean": 0.68, "fwd": 0.04}, true)
		"cruiser": o.merge({"th": 1.28, "sh": 1.12, "splay": 0.24, "lean": 0.04, "fwd": 0.0}, true)
		"cycle": o.merge({"th": 0.95, "sh": 1.15, "splay": 0.10, "lean": 0.42, "fwd": 0.06}, true)
	return o
static func two(v: Vehicle) -> bool: return v != null and is_instance_valid(v) and GRIP.has(v.kind)
func tricks() -> Dictionary:
	if not GameState.more.has("stunts"): GameState.more["stunts"] = {"wheelie": 0.0, "nose": 0.0, "falls": 0}
	return GameState.more["stunts"]
func _physics_process(dt: float) -> void:
	var v: Vehicle = main.player.vehicle if main.state == main.PLAY else null
	if not two(v) or v.driver == null or v.frozen or main.race.active(): _off(); return
	var q := GameInput.held("dodge_left") and v.kind != "cycle" or GameInput.held("dodge_left") and v.speed > 2.0; var r := GameInput.held("dodge_right"); var w := v.lift
	if q and v.speed > 3.0 and w >= 0.0: w += (1.05 + 0.35 * w) * dt
	elif r and w <= 0.0 and v.speed > (6.0 if w == 0.0 else 1.2): w = maxf(w - 1.5 * dt, -0.62); v.speed = move_toward(v.speed, 0, 7.5 * dt)
	else: w = move_toward(w, 0.0, (1.5 + absf(w) * 1.6) * dt)
	if w > 0.0 and GameInput.throttle() < -0.05: w = move_toward(w, 0.0, 2.2 * dt)      # the back brake brings it down
	v.lift = w
	if w > 1.12: v.lift = 0.0; tricks().falls += 1; _say("Too far back! Let Q go sooner."); _end(v); var f := Vector3(sin(v.rotation.y), 0, cos(v.rotation.y)); v.speed = maxf(v.speed, 10.5); v._crash(f); return
	if w > 0.16: up += absf(v.speed) * dt
	elif w < -0.16: nose += absf(v.speed) * dt
	elif up > 0.0 or nose > 0.0: _end(v)
	stand = move_toward(stand, 1.0 if GameInput.held("stance") and v.speed > 1.0 else 0.0, dt * 3.0)
	if up > 6.0 or nose > 3.0: _boo -= dt; if _boo <= 0: _boo = 1.6; _crowd(v)
	if not _said and v.speed > 7.0: _said = true; if not GameState.more.get("knows_stunts", false): GameState.more["knows_stunts"] = true; main.hud.toast("Bike tricks", "Hold [Q]: front wheel up. Hold [R]: stand on the front wheel. Hold [X]: stand up. Let go in time.")
func _end(v: Vehicle) -> void:
	var T := tricks(); if up > 4.0: _score("wheelie", up, "Wheelie"); Sfx.at("hit", v.global_position, -16, 1.4); v._jolt(0.5)
	if nose > 2.0: _score("nose", nose, "On the front wheel")
	up = 0.0; nose = 0.0
func _score(k: String, m: float, t: String) -> void:
	var T := tricks(); var rec: bool = m > float(T[k]) + 0.5; if rec: T[k] = snappedf(m, 0.1)
	_say("%s: %d metres%s" % [t, roundi(m), "   Your best!" if rec else ""])
func _say(t: String) -> void: main.hud.toast("Stunt", t); best = up
func _off() -> void:
	if up > 0 or nose > 0 or stand > 0: up = 0.0; nose = 0.0; stand = 0.0
	_said = false
## People near turn, film and shout.
func _crowd(v: Vehicle) -> void:
	for n in main.traffic.people: if is_instance_valid(n) and n.state == "act" and n.named == "" and n.global_position.distance_to(v.global_position) < 18.0 and randf() < 0.5: n._start("film" if randf() < 0.4 else "watch", main.player, v.global_position); if randf() < 0.3: n.bark(["Super, nanba!", "Machan, look at that!", "Slowly, slowly!", "Somebody's mother is worried.", "Whistle podu!"].pick_random())
