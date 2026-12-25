class_name TalkScene extends CanvasLayer
## A talk told like a film: black bars, the camera on the one who speaks, the line in the language of the state with English below, one key for the next line.
## TalkScene.play(main, {"Amma": person}, [["Amma", "Did you eat?"], ["You", "Yes."], {"w": "Amma", "t": "Really?", "opts": [["Yes", [["You", "Yes!"]]], ["No", some_callable]]}], done)
## A person is any Node3D with a "rig". "You" is the player. A line may carry "f", called when it is shown, and "act", a gesture of the speaker.
static var on: TalkScene = null
var main: Node
var cast := {}
var lines: Array = []
var done := Callable()
var i := -1
var opts: Array = []
var _bars: Array[ColorRect] = []
var _who := Style.label("", 21, Style.MARI, true, 800)
var _own := Style.label("", 27, Color.WHITE, false, 600)
var _eng := Style.label("", 20, Style.CREAM, false, 500)
var _hint := Style.label("", 16, Style.MARI, false, 700)
var _opt := Style.label("", 20, Style.MARI, false, 600)
var _age := 0.0
var _face: Face
var _acted: Array = []
var _side := 1.0
static func play(m: Node, people: Dictionary, l: Array, f := Callable()) -> TalkScene:
	if on: on._end()
	var s := TalkScene.new(); s.main = m; s.cast = people.duplicate(); s.cast["You"] = m.player; s.lines = l.duplicate(); s.done = f; on = s; m.culture.add_child(s); return s
func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_PAUSABLE
	for k in 2:
		var c := ColorRect.new(); c.color = Color.BLACK; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c); c.set_anchors_preset(Control.PRESET_TOP_WIDE if k == 0 else Control.PRESET_BOTTOM_WIDE); _bars.append(c)
		var t := create_tween(); t.tween_property(c, "offset_bottom" if k == 0 else "offset_top", 76.0 if k == 0 else -128.0, 0.35)
	for l in [_who, _own, _eng, _opt]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var big: float = [0.85, 1.0, 1.25, 1.5][int(Settings.v.text)]; for q in [[_who, 21], [_own, 26], [_eng, 20], [_opt, 20]]: q[0].add_theme_font_size_override("font_size", int(q[1] * big)); q[0].add_theme_color_override("font_outline_color", Color.BLACK); q[0].add_theme_constant_override("outline_size", 8)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.alignment = BoxContainer.ALIGNMENT_END; add_child(v); v.anchor_left = 0.12; v.anchor_right = 0.88; v.anchor_top = 0.4; v.anchor_bottom = 1.0; v.offset_bottom = -12; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; for l in [_opt, _who, _own, _eng]: v.add_child(l)
	add_child(_hint); _hint.anchor_left = 1; _hint.anchor_right = 1; _hint.anchor_top = 1; _hint.anchor_bottom = 1; _hint.offset_left = -190; _hint.offset_right = -22; _hint.offset_top = -36; _hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	main.life.close(); GameInput.enabled = false; main.hud.root.visible = false; var P: Player = main.player; P.velocity = Vector3.ZERO; P._emote = ""
	for n in cast: if n != "You" and is_instance_valid(cast[n]): _turn(P, cast[n]); break
	next()
static func _turn(a: Node3D, b: Node3D) -> void: var d := b.global_position - a.global_position; if d.length() > 0.2: a.set("heading", atan2(d.x, d.z)); a.set("yaw", atan2(d.x, d.z))
func _line(q) -> Dictionary: return q if q is Dictionary else {"w": q[0], "t": q[1], "act": q[2] if q.size() > 2 else ""}
func next() -> void:
	i += 1; _age = 0.0; opts = []; if i >= lines.size(): _end(); return
	var q := _line(lines[i]); var t: String = q.t; var own := Tongue.own(t); var eng := Tongue.english(t); var who: String = q.w; var n: Node3D = cast.get(who)
	_who.text = who; _own.visible = own != ""; _own.text = own; _eng.text = eng; _eng.add_theme_color_override("font_color", Style.CREAM if own == "" else Style.DIM)
	if q.has("opts"): opts = q.opts; var s := ""; for k in opts.size(): s += "%s[%d]  %s" % ["" if k == 0 else "      ", k + 1, opts[k][0]]; _opt.text = s
	_opt.visible = not opts.is_empty(); _hint.text = Touch.say("Choose" if not opts.is_empty() else "Enter   Next line")
	if is_instance_valid(_face): _face.off()
	_face = null
	if is_instance_valid(n) and n.get("rig"):
		for a in _acted: if is_instance_valid(a[0]): a[0].set("_emote" if a[0] is Player else "act", a[1])
		_acted.clear(); var act: String = q.get("act", "talk") if q.get("act", "") != "" else "talk"; _acted.append([n, "" if n is Player else n.act]); n.set("_emote" if n is Player else "act", act)
		_face = Face.on(n.rig); if _face: _face.say(t.get_slice("|", 1) if own != "" else t, Face.mood(eng))
		_look(who, n)
	if who == "You": Voice.me(eng)
	else: Tongue.say(t, absi(hash(who)) % 97, _woman(n))
	if q.has("f"): q.f.call()
func _woman(n) -> bool: return is_instance_valid(n) and bool(n.get_meta("woman", true))
## The camera looks at the speaker past the shoulder of the other one, from a side where nothing stands between.
func _look(who: String, n: Node3D) -> void:
	var o: Node3D = main.player
	if who == "You": o = null; for k in cast: if k != "You" and is_instance_valid(cast[k]): o = cast[k]; break
	if o == null or o.get("rig") == null: return
	var a := Film.eyes(o); var b := Film.eyes(n); var d := (b - a) * Vector3(1, 0, 1); if d.length() < 0.3: d = Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * -1.0
	d = d.normalized(); var s := Vector3(-d.z, 0, d.x); var F: Film = main.film
	for kind in ([["over", "close", "side"], ["close", "side", "over"], ["side", "over", "close"]][i % 3]) + ["near", "far"]:
		for sd in [_side, -_side]:
			var p := Vector3.ZERO; var to := b; var f := 40.0
			match kind:
				"over": p = a - d * 0.8 + s * sd * 0.46 + Vector3.UP * 0.12; f = 42
				"close": p = b - d * 1.15 + s * sd * 0.34 + Vector3.UP * 0.02; f = 38
				"side": p = (a + b) * 0.5 + s * sd * maxf(2.1, a.distance_to(b) * 1.2) + Vector3.UP * 0.05; to = (a + b) * 0.5 - Vector3.UP * 0.14; f = 46
				"near": p = b - d * 0.8 + s * sd * 0.25; f = 46
				"far": p = (a + b) * 0.5 + s * sd * 3.6 + Vector3.UP * 1.2; to = (a + b) * 0.5; f = 44
			if not F.clear_(to, p): continue
			F.shot(Transform3D(Basis.looking_at(to - p, Vector3.UP), p), f, 9999.0, kind, (to - p).normalized() * 0.015); return
func _pressed() -> bool:
	for a in ["interact", "answer", "jump", "punch"]:
		if Input.is_action_just_pressed(a): return true
		if GameInput.virtual.has(a + "!"): GameInput.virtual.erase(a + "!"); return true
	return false
func _process(dt: float) -> void:
	_age += dt; GameInput.enabled = false; var P: Player = main.player; P.velocity.x = 0; P.velocity.z = 0
	for n in cast: if n != "You" and not is_instance_valid(cast[n]): _end(); return
	if _age < 0.25: return
	if not opts.is_empty():
		for k in opts.size():
			var a := "opt%d" % (k + 1); if Input.is_action_just_pressed(a) or GameInput.virtual.has(a + "!"): GameInput.virtual.erase(a + "!"); choose(k); return
		return
	if Input.is_action_just_pressed("pause"): skip()
	elif _pressed(): Sfx.play("click", -14); next()
func _input(e: InputEvent) -> void: if e is InputEventScreenTouch and e.pressed and _age > 0.25 and opts.is_empty(): next()
func choose(k: int) -> void:
	var r = opts[k][1]; Sfx.play("click", -10); var said: String = opts[k][0]; var add: Array = [["You", said]] if opts[k].size() < 3 else []
	if r is Callable: r = r.call()
	if r is Array: add.append_array(r)
	var rest := lines.slice(i + 1); lines = lines.slice(0, i + 1) + add + rest; next()
## Runs to the next choice, or to the end. What the lines do still happens.
func skip() -> void:
	while i + 1 < lines.size():
		var q := _line(lines[i + 1]); if q.has("opts"): next(); return
		i += 1; if q.has("f"): q.f.call()
	i = lines.size(); _end()
func _end() -> void:
	if on != self: return
	on = null; Voice.hush(); if is_instance_valid(_face): _face.off()
	for a in _acted: if is_instance_valid(a[0]): a[0].set("_emote" if a[0] is Player else "act", a[1])
	main.film.stop(); main.hud.root.visible = true; if main.state == main.PLAY: GameInput.enabled = true; main._handed = Engine.get_process_frames()
	var f := done; queue_free(); if f.is_valid(): f.call()
## The place is left or the game ends: nothing more happens.
static func drop() -> void: if on: on.done = Callable(); on._end()
