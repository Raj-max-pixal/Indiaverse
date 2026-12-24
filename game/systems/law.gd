class_name Law extends Node
## Crime only matters when somebody tells the police, an officer sees it or a camera records it. Lose their sight for a while and they give up.
## Killing up to five people is one star, more brings two and then three. Officers remember your clothes and your vehicle.
const WEIGHT := {"assault": 0.6, "knockout": 0.7, "assault_police": 1.6, "hit_and_run": 1.1, "theft": 1.3, "rob": 0.6, "shots": 0.55, "arms": 0.7, "kill": 0.6, "kill_police": 1.9, "robbery": 2.2, "burglary": 1.2, "cyber": 1.0}
const WORDS := {"assault": "an assault", "knockout": "an assault", "assault_police": "an attack on an officer", "hit_and_run": "a hit and run", "theft": "a stolen vehicle", "rob": "a robbery", "shots": "shots fired", "arms": "a person with a gun", "kill": "a killing", "kill_police": "the death of an officer", "robbery": "an armed robbery", "burglary": "a break-in", "cyber": "a hacked account"}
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
var busts := 0                # how often you were caught
func stars() -> int: return 0 if heat < 0.5 else (1 if heat < 1.8 else (2 if heat < 3.2 else 3))
## True when officers may shoot: somebody died, or a gun was used.
func lethal() -> bool: return stars() > 0 and (kills > 0 or stars() == 3 or last in ["shots", "robbery", "kill", "kill_police"])
func add(kind: String, watched: bool) -> void:
	last = kind
	if kind in ["kill", "kill_police"]: kills += 1
	if kind in ["assault_police", "kill_police"]: cops_hurt = true
	if watched or stars() > 0:
		heat = minf(4.5, heat + (WEIGHT[kind] if kind != "kill" else 0.0)); _seen = 14; _describe()
		if kills > 0: heat = maxf(heat, 0.8 if kills <= 5 else (2.0 if kills < 10 else 3.4))
		if kills > 0 and kills <= 5 and not cops_hurt: heat = minf(heat, 1.7)
	else: pending = minf(3.0, pending + WEIGHT[kind])
	_note()
func report() -> void: heat = minf(4.5 if kills == 0 or kills > 5 or cops_hurt else 1.7, heat + maxf(pending, 0.6)); if kills > 5: heat = maxf(heat, 2.0 if kills < 10 else 3.4); pending = 0; _seen = 22; _describe(); _note()
func sees(on: bool) -> void: if on: _seen = maxf(_seen, 12)
func clear() -> void: heat = 0; pending = 0; kills = 0; cops_hurt = false; wears = -1; drives = ""; last = ""; _note()
func _describe() -> void:
	wears = GameState.outfit; var p := get_tree().get_first_node_in_group("player") as Player; if p and p.vehicle: drives = p.vehicle.kind
## Other clothes, another vehicle, and nobody saw the change: the description they have is worth little.
func disguised(p: Player) -> bool: return stars() > 0 and wears >= 0 and GameState.outfit != wears and (p.vehicle == null or p.vehicle.kind != drives)
func bust(p: Player) -> void:
	busts += 1; var n := stars(); var dead := kills; p.leave_vehicle(); Sfx.play("fail", -5); var why := last; clear()
	if Life.current and Life.current.main: Life.current.custody(n, dead, why)
func _note() -> void: var s := stars(); if s != _was: _was = s; changed.emit(s)
func _physics_process(dt: float) -> void:
	_seen -= dt; pending = maxf(0, pending - dt * 0.03)
	if _seen < 0 and heat > 0: heat = maxf(0, heat - dt * 0.18); if heat < 0.5: heat = 0; kills = 0; cops_hurt = false; wears = -1
	_note()
