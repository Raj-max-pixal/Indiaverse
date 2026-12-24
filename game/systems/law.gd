class_name Law extends Node
## Crime only matters when somebody tells the police, an officer sees it or a camera records it. Lose their sight for a while and they give up.
## Seven stars. Hitting people, a stolen scooter or a few deaths bring no police: people shout, run, hit back and remember it. The first jeep comes after ten deaths, more at 15, 20 and 30.
## Hurting an officer or robbing a bank brings them at once. Officers remember your clothes and your vehicle.
const SMALL := ["assault", "knockout", "hit_and_run", "theft", "rob", "shots", "arms", "kill"]      # no star by themselves
const WEIGHT := {"assault": 0.2, "knockout": 0.2, "assault_police": 0.8, "hit_and_run": 0.3, "theft": 0.3, "rob": 0.2, "shots": 0.15, "arms": 0.1, "kill": 0.0, "kill_police": 3.3, "robbery": 3.3, "burglary": 2.0, "cyber": 1.0}
const WORDS := {"assault": "an assault", "knockout": "an assault", "assault_police": "an attack on an officer", "hit_and_run": "a hit and run", "theft": "a stolen vehicle", "rob": "a robbery", "shots": "shots fired", "arms": "a person with a gun", "kill": "a killing", "kill_police": "the death of an officer", "robbery": "an armed robbery", "burglary": "a break-in", "cyber": "a hacked account"}
const STEPS := [0.5, 1.8, 3.2, 4.6, 6.0, 7.4, 8.8]          # heat needed for each star
const DEAD := [10, 15, 20, 30, 40, 50, 65]                  # deaths needed for each star
const LIMIT := {"assault": 3.1, "knockout": 3.1, "arms": 1.7, "cyber": 1.7, "hit_and_run": 3.1, "theft": 3.1, "rob": 3.1, "shots": 4.5, "burglary": 3.1, "robbery": 7.3, "assault_police": 4.5}
const TOP := 9.6
signal changed(stars: int)
var heat := 0.0
var pending := 0.0            # crimes seen by people but not reported yet
var kills := 0                # people dead since the police last lost you
var cops_hurt := false
var wears := -1               # what the police say you are wearing
var drives := ""              # and what you drive
var last := ""                # the crime they talk about
var _seen := 0.0
var _was := 0
var trouble := 0.0            # seconds since violence near you ran out: children stay indoors
var _day := -1
var busts := 0                # how often you were caught
var blind := 0.0              # seconds since an officer or the helicopter last saw you
var last_at := Vector3.INF    # and where that was
func stars() -> int:
	var n := 0; for q in STEPS: n += int(heat >= q)
	return n
func _dead_heat() -> float:
	var n := 0; for q in DEAD: n += int(kills >= q)
	return 0.0 if n == 0 else STEPS[n - 1] + 0.2
## Somebody with a record is taken more seriously.
static func known() -> float: return 1.0 + 0.06 * mini(int(GameState.more.get("record", 0)), 5)
## True when officers may shoot: somebody died, or a gun was used.
func lethal() -> bool: return stars() > 0 and (kills > 0 or stars() >= 4 or last in ["shots", "robbery", "kill", "kill_police"])
func add(kind: String, watched: bool) -> void:
	last = kind; if kind != "theft" and kind != "cyber": trouble = 45.0
	if kills > 0 and stars() == 0 and GameState.day != _day: kills = 0
	_day = GameState.day; if kind in ["kill", "kill_police"]: kills += 1
	if kind in ["assault_police", "kill_police"]: cops_hurt = true
	if watched and kind != "cyber": Deeds.add({"kill": -9, "kill_police": -10, "robbery": -8, "rob": -5, "assault": -2, "knockout": -3}.get(kind, -1))
	if stars() > 0 or not kind in SMALL and (watched or kind in ["assault_police", "kill_police", "robbery"]):
		heat = maxf(heat, minf(LIMIT.get(kind, TOP), heat + WEIGHT[kind] * known())); _seen = 14; _spot(); _describe()
	elif not kind in SMALL: pending = maxf(pending, minf(3.0, pending + WEIGHT[kind]))
	if kills >= DEAD[0] and heat < _dead_heat(): heat = _dead_heat(); _seen = 22; _spot(); _describe()
	_note()
func report() -> void:
	if pending <= 0.0 and heat <= 0.0: return
	heat = maxf(heat, minf(TOP if cops_hurt else 3.1, heat + pending)); pending = 0; _seen = 22; _spot(); _describe(); _note()
func sees(on: bool) -> void: if on: _seen = maxf(_seen, 12); _spot()
func _spot() -> void:
	blind = 0.0; var p := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null; if p: last_at = p.global_position
func clear() -> void: trouble = 0; heat = 0; pending = 0; kills = 0; cops_hurt = false; wears = -1; drives = ""; last = ""; _note()
func _describe() -> void:
	wears = GameState.outfit; var p := get_tree().get_first_node_in_group("player") as Player; if p and p.vehicle: drives = p.vehicle.kind
## Other clothes, another vehicle, and nobody saw the change: the description they have is worth little.
func disguised(p: Player) -> bool: return stars() > 0 and wears >= 0 and GameState.outfit != wears and (p.vehicle == null or p.vehicle.kind != drives)
func bust(p: Player) -> void:
	busts += 1; var n := stars(); var dead := kills; p.leave_vehicle(); Sfx.play("fail", -5); var why := last; clear()
	if Life.current and Life.current.main: Life.current.custody(n, dead, why)
func _note() -> void: var s := stars(); if s != _was: _was = s; changed.emit(s)
func _physics_process(dt: float) -> void:
	_seen -= dt; blind += dt; trouble = maxf(0, trouble - dt); pending = maxf(0, pending - dt * 0.03)
	if _seen < 0 and heat > 0: heat = maxf(0, heat - dt * 0.18); if heat < 0.5: heat = 0; kills = 0; cops_hurt = false; wears = -1
	_note()
