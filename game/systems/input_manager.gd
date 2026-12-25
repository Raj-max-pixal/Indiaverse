extends Node
## The only place gameplay reads input from. Keyboard, gamepad and BodySync all
## end up as the same actions, so losing the webcam can never lock the player out.
enum Mode { KEYBOARD, WEBCAM, HYBRID }
const MODE_NAMES := ["KEYBOARD", "WEBCAM", "HYBRID"]
const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "walk": [KEY_ALT], "interact": [KEY_E], "vehicle": [KEY_F],
	"dodge_left": [KEY_Q], "dodge_right": [KEY_R], "stance": [KEY_X], "kick": [KEY_K], "duty": [KEY_Z], "radio": [KEY_Y], "horn": [KEY_H], "pause": [KEY_ESCAPE, KEY_P], "mode": [KEY_F2], "recenter": [KEY_V], "travel": [KEY_T], "emote": [KEY_B], "events": [KEY_J], "fly": [KEY_G], "map": [KEY_M], "pet": [KEY_N], "phone": [KEY_TAB, KEY_O], "whistle": [KEY_L], "opt1": [KEY_1, KEY_KP_1], "opt2": [KEY_2, KEY_KP_2], "opt3": [KEY_3, KEY_KP_3], "opt4": [KEY_4, KEY_KP_4], "opt5": [KEY_5, KEY_KP_5], "opt6": [KEY_6, KEY_KP_6], "opt7": [KEY_7, KEY_KP_7], "opt8": [KEY_8, KEY_KP_8], "opt9": [KEY_9, KEY_KP_9], "weapon": [KEY_0, KEY_KP_0],
	"doors": [KEY_U], "lights": [KEY_I], "left_sig": [KEY_COMMA], "right_sig": [KEY_PERIOD], "hazard": [KEY_SLASH], "wipers": [KEY_BRACKETRIGHT], "belt": [KEY_SEMICOLON], "engine": [KEY_APOSTROPHE], "watch": [KEY_F3], "helper": [KEY_F1, KEY_QUOTELEFT],
}
const PADS := {"phone": JOY_BUTTON_DPAD_UP, "map": JOY_BUTTON_BACK, "jump": JOY_BUTTON_A, "crouch": JOY_BUTTON_B, "interact": JOY_BUTTON_X, "vehicle": JOY_BUTTON_Y, "sprint": JOY_BUTTON_LEFT_STICK, "pause": JOY_BUTTON_START, "punch": JOY_BUTTON_RIGHT_SHOULDER, "kick": JOY_BUTTON_RIGHT_STICK, "duty": JOY_BUTTON_DPAD_DOWN, "dodge_left": JOY_BUTTON_DPAD_LEFT, "dodge_right": JOY_BUTTON_DPAD_RIGHT, "horn": JOY_BUTTON_LEFT_SHOULDER}
signal mode_changed(mode: int)
var enabled := false
var virtual := {}          # used by automated tests: action -> strength
var _look := Vector2.ZERO
var _cam_edges := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in KEYS:
		InputMap.add_action(a, 0.25)
		for k in KEYS[a]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
	for a in Settings.v.keys: if KEYS.has(a): _bind(a, int(Settings.v.keys[a]))
	InputMap.add_action("punch")
	var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; InputMap.action_add_event("punch", m); var m2 := InputEventMouseButton.new(); m2.button_index = MOUSE_BUTTON_RIGHT; InputMap.action_add_event("kick", m2); InputMap.add_action("aim"); InputMap.action_add_event("aim", m2)
	for a in PADS:
		var b := InputEventJoypadButton.new(); b.button_index = PADS[a]; InputMap.action_add_event(a, b)
	for q in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["forward", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0]]:
		var j := InputEventJoypadMotion.new(); j.axis = q[1]; j.axis_value = q[2]; InputMap.action_add_event(q[0], j)
	BodySync.gesture.connect(func(n): _cam_edges[n] = Engine.get_physics_frames())

## Any key of the keyboard can do any thing. If the new key was in use, the two change places.
func _bind(a: String, code: int) -> void:
	for e in InputMap.action_get_events(a): if e is InputEventKey: InputMap.action_erase_event(a, e)
	var e := InputEventKey.new(); e.physical_keycode = code as Key; InputMap.action_add_event(a, e)
func key_of(a: String) -> int: return int(Settings.v.keys.get(a, KEYS[a][0]))
func rebind(a: String, code: int) -> String:
	var old := key_of(a); var other := ""; var d: Dictionary = Settings.v.keys.duplicate()
	for b in KEYS: if b != a and (key_of(b) == code or not d.has(b) and code in KEYS[b]): other = b; break
	if other != "" and key_of(other) == code: d[other] = old; _bind(other, old)
	d[a] = code; _bind(a, code); Settings.put("keys", d); return other
func keys_back() -> void:
	Settings.put("keys", {}); for a in KEYS:
		for e in InputMap.action_get_events(a): if e is InputEventKey: InputMap.action_erase_event(a, e)
		for k in KEYS[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
static func key_name(code: int) -> String: return {KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_BRACKETRIGHT: "]", KEY_BRACKETLEFT: "[", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/"}.get(code, OS.get_keycode_string(code))
## The words on the screen name the keys as they are set now.
func words(t: String) -> String:
	if Settings.v.keys.is_empty() or not t.contains("["): return t
	var o := t; for a in Settings.v.keys:
		if KEYS.has(a): o = o.replace("[%s]" % key_name(KEYS[a][0]).to_upper(), "[%s ]" % key_name(key_of(a)).to_upper())
	return o.replace(" ]", "]")
var _run := false
func running() -> bool:      # for players who cannot hold a key down: press once to run, once more to stop
	if not Settings.v.run_lock: return held("sprint")
	if Input.is_action_just_pressed("sprint"): _run = not _run
	if move_vector().length() < 0.1: _run = false
	return _run or virtual.get("sprint", 0.0) > 0.0
func mode() -> int: return Settings.v.control_mode
func set_mode(m: int) -> void:
	Settings.put("control_mode", m); mode_changed.emit(m)
	if m != Mode.KEYBOARD: BodySync.start()

## The one switch in the webcam menu: on means it also controls the game, beside the keyboard.
func use_camera(yes: bool) -> void:
	if yes: set_mode(Mode.HYBRID if mode() == Mode.KEYBOARD else mode())
	else: BodySync.stop(); set_mode(Mode.KEYBOARD)

## Camera gestures count only while tracking is live; otherwise keyboard takes over everywhere.
func body_live() -> bool: return mode() != Mode.KEYBOARD and BodySync.tracking()
func keys_live() -> bool: return mode() != Mode.WEBCAM or not BodySync.tracking()

func move_vector() -> Vector2:
	if not enabled: return Vector2.ZERO
	var r := Vector2.ZERO
	if not virtual.is_empty(): r = Vector2(virtual.get("right", 0.0) - virtual.get("left", 0.0), virtual.get("back", 0.0) - virtual.get("forward", 0.0))
	if keys_live(): r += Input.get_vector("left", "right", "forward", "back")
	if body_live() and BodySync.drive == 0: r.y -= BodySync.walk      # marching works in Hybrid too
	return r.limit_length(1.0)

func held(a: String) -> bool:
	if not enabled: return false
	if virtual.get(a, 0.0) > 0.0: return true
	if Input.is_action_pressed(a) and (keys_live() or a == "pause"): return true
	return body_live() and BodySync.held.get(a, false)

func just(a: String) -> bool:
	if not enabled: return false
	if virtual.has(a + "!"): virtual.erase(a + "!"); return true
	if Input.is_action_just_pressed(a) and keys_live(): return true
	if body_live() and _cam_edges.has(a):
		var f: int = _cam_edges[a]; _cam_edges.erase(a)
		return Engine.get_physics_frames() - f < 12
	return false

func steer() -> float:
	var s := move_vector().x
	if body_live() and BodySync.wheel_valid: s += BodySync.wheel
	return clampf(s, -1, 1)
func throttle() -> float:
	var t := -move_vector().y
	if body_live() and absf(t) < 0.1: t = -0.55 if BodySync.drive < 0 else (lerpf(0.8, 0.42, absf(BodySync.wheel)) if BodySync.wheel_valid else t)      # hands forward: go, slower in bends. Both hands up: brake, then reverse
	return clampf(t, -1, 1)

func look_delta(dt: float) -> Vector2:
	var d: Vector2 = _look * 0.0024 * Settings.v.mouse_sens; _look = Vector2.ZERO
	if not enabled: return Vector2.ZERO
	var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if s.length() > 0.18: d += s * 2.6 * dt * Settings.v.pad_sens
	d += Vector2(virtual.get("look_x", 0.0), virtual.get("look_y", 0.0)) * dt
	if body_live() and mode() == Mode.WEBCAM and absf(BodySync.head.x) > 0.3: d.x -= (BodySync.head.x - 0.3 * signf(BodySync.head.x)) * 2.4 * dt
	if Settings.v.invert_y: d.y = -d.y
	return d

var _wheel := 0.0
func wheel() -> float: var w := _wheel; _wheel = 0.0; return (w if enabled else 0.0) + virtual.get("wheel", 0.0)
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and enabled and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _wheel = clampf(_wheel + (3.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -3.0), -9, 9)
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _look += e.relative
	elif enabled and e.is_action_pressed("mode"): set_mode((mode() + 1) % 3)
