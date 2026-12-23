class_name Law extends Node
## Crime only matters when somebody tells the police or an officer sees it. Lose their sight for a while and they give up.
const WEIGHT := {"assault": 0.6, "knockout": 0.7, "assault_police": 1.6, "hit_and_run": 1.1, "theft": 1.3}
signal changed(stars: int)
var heat := 0.0
var pending := 0.0            # crimes seen by people but not reported yet
var _seen := 0.0
var _was := 0
var busts := 0                # how often you were caught
func stars() -> int: return 0 if heat < 0.5 else (1 if heat < 1.8 else (2 if heat < 3.2 else 3))
func add(kind: String, watched: bool) -> void:
	if watched or stars() > 0: heat = minf(4.5, heat + WEIGHT[kind]); _seen = 14
	else: pending = minf(3.0, pending + WEIGHT[kind])
	_note()
func report() -> void: heat = minf(4.5, heat + maxf(pending, 0.6)); pending = 0; _seen = 22; _note()
func sees(on: bool) -> void: if on: _seen = maxf(_seen, 12)
func clear() -> void: heat = 0; pending = 0; _note()
func bust(p: Player) -> void:
	busts += 1; var fine := mini(GameState.coins, 60 * stars()); GameState.coins -= fine; clear(); p.leave_vehicle(); p.teleport(World.P.roadside(p.global_position + Vector3(60, 0, 40), 1.0)); GameState.toast.emit("Busted", "A night at the station and a ₹%d fine. Behave!" % fine); Sfx.play("fail", -5)
func _note() -> void: var s := stars(); if s != _was: _was = s; changed.emit(s)
func _physics_process(dt: float) -> void:
	_seen -= dt; pending = maxf(0, pending - dt * 0.03)
	if _seen < 0 and heat > 0: heat = maxf(0, heat - dt * 0.18); if heat < 0.5: heat = 0
	_note()
