class_name HelpNotice extends Node
## Sees when the player is stuck and offers help once, politely: pushing a key without getting anywhere, the same
## thing going wrong again and again, or a mission that stays far away. Then it is quiet for a long time.
## Settings, Life, "Offer help when I am stuck" switches it off.
const PAUSE := 600.0            # seconds of play between two offers
const PUSH := 6.0               # seconds of walking or driving against something
const FAILS := 3                # the same thing went wrong so often ...
const FAIL_TIME := 480.0        # ... in this time
const FAR := 300.0
const FAR_TIME := 360.0
var ui: HelperUi
var clock := 0.0                # seconds played
var _quiet := 25.0              # no offer before this second
var _wait := {}                 # kind -> not before this second
var _times := {}                # kind -> how often it was offered
var _spot := Vector3.INF
var _push := 0.0
var _bad := {}                  # toast title -> [seconds]
var _near := INF
var _away := 0.0
var _goal := Vector3.INF
func _ready() -> void: process_mode = Node.PROCESS_MODE_PAUSABLE; GameState.toast.connect(heard)
func _process(dt: float) -> void:
	var m := ui.help.main; if m == null or m.state != m.PLAY or ui.on or m.photo.on or m.dive.t >= 0: return
	clock += dt; if not GameState.more.has("helper") and clock > 25 and _calm(m): GameState.more["helper"] = 1; ui.offer("o_first", "", 14.0); _quiet = clock + 120; return
	if not Settings.v.get("helper", true): _push = 0; _away = 0; return
	_moving(m, dt); _far_off(m, dt)
func _calm(m: Node) -> bool: return GameInput.enabled and not (m.race.active() or m.player.air or m.fly.on or m.missions.talking() or m.partner or m.life.asking() or m.life.busy.size() > 0 or m.life.flight or m.life.jail > 0 or m.traffic.law.stars() > 0)
func offer(kind: String, words: String, topic: String) -> bool:
	if ui.card.visible or clock < _quiet or clock < _wait.get(kind, 0.0) or not Settings.v.get("helper", true): return false
	var n: int = _times.get(kind, 0) + 1; _times[kind] = n; _quiet = clock + PAUSE; _wait[kind] = clock + PAUSE * pow(2, n); ui.offer(words, topic); return true
## Keys for moving are held, but the player stays within a step and a half.
func _moving(m: Node, dt: float) -> void:
	var P: Player = m.player; var at := P.vehicle.global_position if P.vehicle else P.global_position
	if not _calm(m) or P.vehicle is Boat or P.vehicle is Aeroplane or P.resting.size() > 0 or GameInput.move_vector().length() < 0.5: _push = maxf(0, _push - dt * 0.5); return
	if _spot == Vector3.INF or _spot.distance_to(at) > 1.6: _spot = at; _push = 0; return
	_push += dt; if _push > PUSH: if offer("move", "o_move", "stuck"): _push = 0
func heard(title: String, _body := "") -> void:
	if ui == null or ui.help.main == null or ui.help.main.state != ui.help.main.PLAY: return
	ui.help.load_book(); var t: String = ui.help.say_.fails.get(title, ""); if t == "": return
	var L: Array = _bad.get(title, []); L = L.filter(func(x): return clock - x < FAIL_TIME); L.append(clock); _bad[title] = L
	if L.size() >= FAILS: if offer("fail", "o_fail", t): _bad.erase(title)
## The place of the mission is far and has not come closer for some minutes, while nothing else is being done.
func _far_off(m: Node, dt: float) -> void:
	var k: Vector3 = m.missions.marker; if k == Vector3.INF or not _calm(m) or m.life.room or m.life.shift or m.tasks.busy() or m.way.size() > 1 or m.player.vehicle is Boat or m.player.vehicle is Aeroplane: return
	var d := Vector2(k.x - m.player.global_position.x, k.z - m.player.global_position.z).length()
	if _goal == Vector3.INF or _goal.distance_to(k) > 60: _goal = k; _near = d; _away = 0
	if d < FAR or d < _near - 60: _near = d; _away = 0; return
	_away += dt; if _away > FAR_TIME: if offer("far", "o_far", "whatnow"): _away = 0; _near = d
