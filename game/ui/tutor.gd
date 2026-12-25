class_name Tutor extends CanvasLayer
## Lessons on the street, one small thing after the other. A step is done when the player has really done it. It can be stopped at any time.
var main: Node
var on := false
var i := 0
var _t := 0.0
var _n := 0.0                      # how far the present step has come
var _yaw := 0.0
var _at := Vector3.ZERO
var _box := PanelContainer.new()
var _head := Style.label("", 15, Style.MARI, false, 700)
var _text := Style.label("", 21, Style.CREAM, false, 600)
var _bar := ProgressBar.new()
## [words (K:action becomes the key), how much, what to measure]
const STEPS := [
	["Move the mouse and look around you.", 3.0, "look"], ["Walk with K:forward K:left K:back K:right.", 8.0, "walk"], ["Hold K:sprint while you walk: you run.", 12.0, "run"], ["Press K:jump to jump.", 1.0, "jump"],
	["K:recenter changes the view: near, far, through your own eyes.", 1.0, "view"], ["Go near somebody and press K:interact to talk.", 1.0, "talk"], ["Press K:phone: this is your phone. Press it again to put it away.", 1.0, "phone"], ["Press K:map: the map. Every place has its mark.", 1.0, "map"],
	["Stand beside a parked vehicle and press K:vehicle.", 1.0, "in"], ["Drive a little: K:forward goes, K:back brakes, K:left and K:right steer.", 60.0, "drive"], ["Press K:horn for the horn.", 1.0, "horn"], ["Stop and press K:vehicle to get out.", 1.0, "out"],
	["Any question? K:helper opens the helper. Ask in English or Tamil.", 1.0, "help"]]
func _ready() -> void:
	layer = 4; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_box); _box.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.9), 8, 16)); var v := VBoxContainer.new(); _box.add_child(v); v.add_child(_head); _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _text.custom_minimum_size.x = 460; v.add_child(_text)
	_bar.show_percentage = false; _bar.custom_minimum_size.y = 6; _bar.add_theme_stylebox_override("background", Style.box(Color(Style.INK, 0.7), 3, 0)); _bar.add_theme_stylebox_override("fill", Style.box(Style.TEAL, 3, 0)); v.add_child(_bar); _box.anchor_left = 0.5; _box.anchor_right = 0.5; _box.offset_left = -246; _box.offset_right = 246; _box.offset_top = 96; _box.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box.hide()
func start() -> void: on = true; i = 0; _show()
func stop() -> void: on = false; _box.hide(); Settings.put("taught", true)
static func words(t: String) -> String:
	for a in GameInput.KEYS: t = t.replace("K:%s " % a, "[%s] " % GameInput.key_name(GameInput.key_of(a))).replace("K:%s." % a, "[%s]." % GameInput.key_name(GameInput.key_of(a))).replace("K:%s:" % a, "[%s]:" % GameInput.key_name(GameInput.key_of(a)))
	return t
func _show() -> void:
	_n = 0.0; _yaw = main.cam.yaw; _at = main.player.global_position; _head.text = "Lesson %d of %d" % [i + 1, STEPS.size()]; _text.text = words(STEPS[i][0]); _bar.max_value = STEPS[i][1]; _bar.value = 0; _box.reset_size(); _box.modulate.a = 0.0; _box.create_tween().tween_property(_box, "modulate:a", 1.0, 0.25)
func _process(dt: float) -> void:
	if not on: return
	var P: Player = main.player; var st: String = STEPS[i][2]; _box.visible = main.state == main.PLAY and main.dive.t < 0.0
	if _t > 0.0: _t -= dt; if _t <= 0.0: _next(); return
	if _t > 0.0 or main.state in [main.MENU, main.LOADING]: return
	var d := Vector2(P.global_position.x - _at.x, P.global_position.z - _at.z).length(); d = d if d < 4.0 else 0.0; _at = P.global_position; var v := P.vehicle
	match st:
		"look": _n += absf(wrapf(main.cam.yaw - _yaw, -PI, PI)); _yaw = main.cam.yaw
		"walk": if v == null: _n += d
		"run": if v == null and P.pace() > 4.0: _n += d
		"jump": if not P.is_on_floor() and P.velocity.y > 1.0 and v == null: _n = 1
		"view": if main.cam.view != 0: _n = 1
		"talk": if main.life.asking() or main.missions.talking() or main.typing.on: _n = 1
		"phone": if main.phone.on: _n = 1
		"map": if main.menu.page == "map" or main.state == main.PAUSED and main.menu.page != "pause": _n = 1
		"in": if v != null: _n = 1
		"drive": if v != null: _n += d
		"horn": if v != null and GameInput.held("horn"): _n = 1
		"out": if v == null: _n = 1
		"help": if main.helper.ui.on: _n = 1
	_bar.value = _n; if _n >= STEPS[i][1]: _t = 0.9; _head.text = "Good!"; Sfx.play("objective", -10)
func _next() -> void:
	i += 1; if i < STEPS.size(): _show(); return
	stop(); GameState.toast.emit("That is all you need", "The city is yours. The keys are in the pause menu, under Controls.")
