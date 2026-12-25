class_name Touch extends CanvasLayer
## Finger controls for phones and tablets: stick on the left, buttons on the right, drag anywhere else to look.
## They appear at the first touch and go away when a key is pressed.
static var on := false
const WALK := [["jump", "JUMP", 95, 95, 52], ["sprint", "RUN", 215, 75, 44], ["punch", "HIT", 90, 215, 44], ["interact", "TALK\nTAKE", 205, 190, 48], ["vehicle", "GET IN", 315, 130, 44]]
const RIDE := [["back", "BRAKE\nBACK", 215, 85, 56], ["forward", "GO", 95, 115, 66], ["vehicle", "GET\nOUT", 75, 260, 42], ["horn", "HORN", 190, 225, 40], ["jump", "SLIDE", 320, 75, 40]]
const FLY := [["sprint", "POWER\n+", 95, 110, 54], ["crouch", "POWER\n-", 215, 85, 50], ["vehicle", "GET\nOUT", 80, 245, 42], ["interact", "NEXT", 200, 215, 42]]
const TOP := [["pause", "II"], ["map", "MAP"], ["phone", "PHONE"], ["travel", "GO TO"], ["events", "RACE"], ["helper", "HELP"]]
var main: Node
var pad := Control.new()
var _who := {}               # finger -> "stick", "look" or a button's action
var _home := Vector2.ZERO
var _stick := Vector2.ZERO
var _run := false
var _edge := {}              # action -> seconds until an unused press is dropped
var _put: Array = []         # what this layer has set in GameInput.virtual

## The same hint, naming buttons instead of keys while fingers play.
static func say(t: String) -> String:
	if not on: return GameInput.words(t)
	for q in [["[E]", "TALK:"], ["[F]", "GET IN / OUT:"], ["Press T ", "Tap GO TO "], ["[TAB]", "PHONE:"], ["Press E", "Tap TALK"], ["Press F", "Tap GET IN"]]: t = t.replace(q[0], q[1])
	return t
func _ready() -> void:
	layer = 3; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(pad); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; pad.draw.connect(_draw_pad)
	on = OS.has_feature("web_android") or OS.has_feature("web_ios")
func _live() -> bool: return on and main.state == main.PLAY and not main.store.on and not main.helper.ui.on and (not main.phone.on or main.phone.shooting)
func _set_buttons() -> Array: var v = main.player.vehicle; return FLY if v is Aeroplane else (RIDE if v else WALK)
func _spots() -> Array:
	var r := []; var s := pad.size
	for b in _set_buttons(): r.append([b[0], b[1], Vector2(s.x - b[2], s.y - b[3]), float(b[4])])
	for i in TOP.size(): r.append([TOP[i][0], TOP[i][1], Vector2(s.x * 0.5 - 82 + i * 84, 44), 34.0])
	return r
func _local(p: Vector2) -> Vector2: return pad.get_global_transform_with_canvas().affine_inverse() * p
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and not on: on = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif e is InputEventKey and e.pressed and on and not OS.has_feature("web_android") and not OS.has_feature("web_ios"): _drop(); on = false
	Input.emulate_mouse_from_touch = not _live()
	if not _live(): _drop(); return
	if e is InputEventScreenTouch:
		var p := _local(e.position)
		if e.pressed:
			for b in _spots(): if p.distance_to(b[2]) < b[3] * 1.18: _press(b[0], e.index); get_viewport().set_input_as_handled(); return
			if p.x < pad.size.x * 0.42 and p.y > pad.size.y * 0.3 and not "stick" in _who.values(): _who[e.index] = "stick"; _home = p; _stick = Vector2.ZERO
			else: _who[e.index] = "look"
		elif _who.has(e.index):
			if _who[e.index] == "stick": _stick = Vector2.ZERO
			_who.erase(e.index)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		match _who.get(e.index, ""):
			"stick": _stick = ((_local(e.position) - _home) / 80.0).limit_length(1.0)
			"look": GameInput._look += e.relative * (1280.0 / maxf(get_window().size.x, 1.0)) * 1.9
		get_viewport().set_input_as_handled()
func _press(a: String, finger: int) -> void:
	match a:
		"pause": _drop(); main.pause()
		"map", "travel", "events": _drop(); main.pause(); main.menu.open(a)
		"helper": _drop(); main.helper.ui.open()
		"sprint" when not main.player.vehicle: _run = not _run
		_: _who[finger] = a; GameInput.virtual[a + "!"] = 1.0; _edge[a + "!"] = 0.2
func _drop() -> void:
	for k in _put + _edge.keys(): GameInput.virtual.erase(k)
	_put.clear(); _edge.clear(); _who.clear(); _stick = Vector2.ZERO; _run = false
func _process(dt: float) -> void:
	pad.visible = _live(); if not pad.visible: if _put.size() > 0: _drop()
	if not pad.visible: return
	for k in _edge.keys(): _edge[k] -= dt; if _edge[k] <= 0: GameInput.virtual.erase(k); _edge.erase(k)
	for k in _put: GameInput.virtual.erase(k)
	_put.clear(); var ride: bool = main.player.vehicle != null; var st := _stick if _stick.length() > 0.15 else Vector2.ZERO
	var want := {"left": maxf(-st.x, 0), "right": maxf(st.x, 0)}
	if not ride or main.player.vehicle is Aeroplane: want.merge({"forward": maxf(-st.y, 0), "back": maxf(st.y, 0)})
	for a in _who.values(): if not a in ["stick", "look"]: want[a] = 1.0
	if _run and not ride and st != Vector2.ZERO: want["sprint"] = 1.0
	for k in want: if want[k] > 0: GameInput.virtual[k] = want[k]; _put.append(k)
	pad.queue_redraw()
func _draw_pad() -> void:
	var f := Style.font(false, 700); var c := _home if "stick" in _who.values() else Vector2(150, pad.size.y - 175)
	pad.draw_circle(c, 88, Color(Style.INK, 0.28)); pad.draw_arc(c, 88, 0, TAU, 48, Color(Style.CREAM, 0.45), 2.5, true); pad.draw_circle(c + _stick * 62, 38, Color(Style.MARI, 0.75))
	for b in _spots():
		var hot: bool = b[0] in _who.values() or b[0] == "sprint" and _run; pad.draw_circle(b[2], b[3], Color(Style.MARI, 0.8) if hot else Color(Style.INK, 0.42)); pad.draw_arc(b[2], b[3], 0, TAU, 40, Color(Style.CREAM, 0.6), 2, true)
		var l: PackedStringArray = b[1].split("\n"); for i in l.size(): pad.draw_string(f, b[2] + Vector2(-b[3], 6 + (i - (l.size() - 1) / 2.0) * 18), l[i], HORIZONTAL_ALIGNMENT_CENTER, b[3] * 2, 16, Style.INK if hot else Style.CREAM)
