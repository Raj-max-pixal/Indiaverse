class_name PhoneCalls extends CanvasLayer
## Calls that come by themselves. The phone rises at the side of the screen, the hero goes on walking. Enter answers, Backspace refuses or hangs up.
## A call is a small tree: {"say": text or [texts], "opts": [[what you answer, Callable that gives the next part or nothing]]}.
const TONES := [["Marigold", "ring_marigold"], ["Veena", "ring_veena"], ["Temple bells", "ring_bells"], ["Old telephone", "ring_old"], ["Street drum", "ring_drum"]]
const OFTEN := ["Never", "Seldom", "Normal", "Often"]
const GAP := [0.0, 620.0, 300.0, 150.0]
const AMMA := {"n": "Amma", "r": "Your mother", "look": "woman_elder", "c": Color("c23a6b"), "id": 11}
const APPA := {"n": "Appa", "r": "Your father", "look": "man_veshti", "c": Color("2f6fb0"), "id": 12}
const NILA := {"n": "Nila", "r": "Your sister", "look": "woman_kurta", "c": Color("7a3fb0"), "id": 13}
const OFFICE := {"n": "Electricity office", "r": "Bill department", "look": "woman_formal", "c": Color("c98a10"), "id": 14}
const ADS := [["policy", {"n": "Kaappu Insurance", "r": "Advertising", "look": "woman_kurta", "c": Color("3a7d44"), "id": 15}], ["loan", {"n": "Quick Paisa Loans", "r": "Advertising", "look": "man_formal", "c": Color("b5442e"), "id": 16}], ["prize", {"n": "Unknown number", "r": "Not in your contacts", "look": "man_formal", "c": Color("555560"), "id": 17}], ["land", {"n": "Dream Plots", "r": "Advertising", "look": "man_formal", "c": Color("6b6f1f"), "id": 18}]]
var main: Node
var cur := {}                      # the one you talk to
var clock := 0.0
var wait := 75.0                   # seconds of play until the next call
var auto := false                  # tests switch the calls by themselves on
var last := ""
var _node := {}
var _say: Array = []
var _line := 0.0
var _idle := 0.0
var _slide := 0.0
var _out := {}                     # you ring somebody
var _card := Control.new()
var _sub := PanelContainer.new()
var _s_who := Style.label("", 16, Style.MARI, true, 800)
var _s_own := Style.label("", 22, Color.WHITE, false, 600)
var _s_eng := Style.label("", 18, Style.CREAM, false, 500)
var _p := AudioStreamPlayer.new()
var _yes := Button.new()
var _no := Button.new()
var _ob: Array[Button] = []
static func book() -> Dictionary:
	var b: Dictionary = GameState.more.get_or_add("calls", {}); for q in [["tone", 0], ["vol", 0.7], ["quiet", 0], ["often", 2], ["log", []], ["n", 0], ["day", {}], ["block", false], ["loan", {}], ["policy", -1], ["last", ""]]: if not b.has(q[0]): b[q[0]] = q[1]
	return b
static func love(c: Dictionary, d: float) -> void:
	if c.n in ["Amma", "Appa", "Nila"] or c.n == Kin.mate().get("n", "-"): Kin.warm(c.n, d)
func _ready() -> void:
	layer = 4; process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(_card); _card.anchor_left = 1; _card.anchor_right = 1; _card.anchor_top = 1; _card.anchor_bottom = 1; _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.draw.connect(_draw); add_child(_p); _p.finished.connect(func(): if _p.has_meta("again"): _p.play())
	for q in [["answer", [KEY_ENTER, KEY_KP_ENTER]], ["hangup", [KEY_BACKSPACE]]]:
		if InputMap.has_action(q[0]): continue
		InputMap.add_action(q[0]); for k in q[1]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(q[0], e)
	for q in [[_yes, answer], [_no, refuse]]: var b: Button = q[0]; b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.add_theme_stylebox_override("hover", Style.box(Color(1, 1, 1, 0.12), 14, 0)); b.pressed.connect(q[1]); _card.add_child(b)
	for i in 3: var b := Style.button("", 14, _pick.bind(i)); b.focus_mode = Control.FOCUS_NONE; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_stylebox_override("normal", Style.box(Color(1, 1, 1, 0.10), 9, 10)); _card.add_child(b); b.position = Vector2(14, 212 + i * 52); b.size = Vector2(222, 47); b.hide(); _ob.append(b)
	_sub.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.82), 10, 18)); add_child(_sub); _sub.anchor_left = 0.5; _sub.anchor_right = 0.5; _sub.anchor_top = 1; _sub.anchor_bottom = 1; _sub.offset_left = -340; _sub.offset_right = 340; _sub.offset_top = -236; _sub.offset_bottom = -146; _sub.grow_vertical = Control.GROW_DIRECTION_BEGIN; _sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -2); _sub.add_child(v); for l in [_s_who, _s_own, _s_eng]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	_sub.hide(); _card.hide()
func arrive() -> void: _stop(); main.phone.ringing = {}; wait = maxf(wait, 40.0)

# --- when ------------------------------------------------------------------------------------------------
func ringing() -> bool: return main.phone.ringing.size() > 0
func talking() -> bool: return cur.size() > 0
## Nothing is going on that a call would spoil.
func free_() -> bool:
	if main.state != main.PLAY or main.phone.on or main.store.on or main.bag.on or main.board.on or main.typing.on or main.sport.on or main.helper.ui.on or main.tutor.on or main.dive.t >= 0: return false
	if main.race.active() or main.fly.on or main.player.air or main.partner or main.life.asking() or main.life.busy.size() > 0 or main.life.flight or main.missions.talking() or TalkScene.on or talking() or ringing(): return false
	return main.traffic.law.stars() == 0 and not main.film.robbing() and not main.player.rig.rag and not (main.player.vehicle is Aeroplane)
func _tick(dt: float) -> void:
	if not (Settings.persist or auto) or int(book().often) == 0: return
	wait -= dt; if wait > 0 or not free_(): return
	var h := GameState.hour; if h < 6.5 or h > 22.2: wait = 30.0; return
	wait = GAP[int(book().often)] * randf_range(0.7, 1.35); var q := choose_call(); if q.size() > 0: ring(q[0], q[1])
## Who calls now, and why: [caller, tree]. The first ones are always the parents.
func choose_call() -> Array:
	var B := book(); var n := int(B.n); if n == 0: return [AMMA, _first]
	if n == 1: return [APPA, _appa]
	var o: Array = []; var H := House.book(); var D: Dictionary = B.day
	var today := func(k: String) -> bool: return int(D.get(k, -1)) == GameState.day
	if int(H.owe) > 0 and not today.call("bill"): return [OFFICE, _bill]
	if B.loan.size() > 0 and GameState.day >= int(B.loan.due) and not today.call("back"): return [ADS[1][1], _payback]
	if n > 2 and int(AmmaTemple.book().n) == 0 and main.culture.way_home.free_(): return [AMMA, main.culture.way_home.call_]
	o.append([AMMA, _amma]); o.append([AMMA, _amma]); o.append([APPA, _appa]); o.append([NILA, _nila])
	var m := Kin.mate(); if m.size() > 0: for i in 2: o.append([{"n": m.n, "r": "You are married" if Kin.wed() else "You are seeing each other", "look": m.look, "c": Color("d0406a"), "id": absi(hash(m.n)) % 90 + 20}, _mate])
	for c in Reply.contacts().slice(-4): o.append([_friend_of(c), _friend.bind(c)])
	if not bool(B.block): var a: Array = ADS[(GameState.day + n) % ADS.size()]; if not today.call("ad"): o.append([a[1], Callable(self, "_ad_" + a[0])])
	for x in main.culture.parts: if x.has_method("callers"): o.append_array(x.callers())
	var pick: Array = o[randi() % o.size()]; for i in 4: if pick[0].n == str(B.last): pick = o[randi() % o.size()]
	return pick
static func _friend_of(c: Dictionary) -> Dictionary: return {"n": c.name, "r": str(c.job).capitalize(), "look": "woman_kurta" if bool(c.woman) else "man_shirt", "c": Color("1f8a80"), "id": int(c.id), "contact": c}
func _mark(k: String) -> void: book().day[k] = GameState.day

# --- ringing ---------------------------------------------------------------------------------------------
func ring(c: Dictionary, tree: Callable) -> void:
	main.phone.ringing = {"name": c.n, "id": c.id, "num": c.get("r", ""), "woman": Cast.woman(c.look), "tree": tree, "who": c}; main.phone._ring_t = 18.0; book().last = c.n; book().n = int(book().n) + 1; last = c.n
func _sound() -> void:
	var on := ringing() and _out.is_empty(); var B := book(); var q := int(B.quiet)
	if not on: 
		if _p.has_meta("again") and not _p.has_meta("try"): _p.remove_meta("again"); _p.stop()
		return
	if _p.has_meta("again") or q == 2: return
	_play(TONES[clampi(int(B.tone), 0, TONES.size() - 1)][1] if q == 0 else "ring_buzz")
func _play(n: String) -> void: _p.stream = Sfx.stream(n); _p.volume_db = linear_to_db(maxf(0.01, float(book().vol))) - 4.0; _p.set_meta("again", true); _p.play()
func answer() -> void:
	if not ringing(): return
	var r: Dictionary = main.phone.ringing; main.phone.ringing = {}; var c: Dictionary = r.get("who", {}); var t: Callable = r.get("tree", Callable()); if c.is_empty(): c = _friend_of(r); t = _friend.bind(r)
	_note(c.n, "answered"); GameState.count("call"); begin(c, t)
func refuse() -> void:
	if talking() or _out.size() > 0: hang(); return
	if not ringing(): return
	var r: Dictionary = main.phone.ringing; main.phone.ringing = {}; _note(r.name, "refused"); Sfx.play("click", -10, 0.7); if r.has("who") and r.who.n in ["Amma", "Appa", "Nila"]: Phone.msg(r.name, "Busy? All right. Call me when you are free."); wait = maxf(wait, 200.0)
## Nobody picked up. The phone itself writes the message.
func missed(r: Dictionary) -> void: _note(r.name, "missed"); GameState.toast.emit("Missed call", "%s. Phone, Calls: ring back." % r.name)
func _note(n: String, what: String) -> void: var l: Array = book().log; l.push_front([n, what, GameState.day, GameState.hour]); while l.size() > 14: l.pop_back()
func begin(c: Dictionary, t: Callable) -> void:
	cur = c; clock = 0.0; _idle = 0.0; _hand(true); var n = t.call(); _part(n if n is Dictionary else {"say": "Hello?"})
func _hand(on: bool) -> void:
	var P: Player = main.player; if not is_instance_valid(P): return
	if on and P.vehicle == null and P.air == null: P.rig.hold("phone"); P.rig.ear = true
	elif P.rig.ear: P.rig.ear = false; P.rig.hold("")
func _part(n: Dictionary) -> void: _node = n; _say = n.say.duplicate() if n.say is Array else [n.say]; _idle = 0.0; _next_line()
func _next_line() -> void:
	if _say.is_empty(): _line = 0.0; return
	var t: String = _say.pop_front(); var own := Tongue.own(t); _s_who.text = cur.n; _s_own.text = own; _s_own.visible = own != ""; _s_eng.text = Tongue.english(t); _line = clampf(Tongue.english(t).length() / 15.0, 1.6, 8.0); Tongue.say(t, int(cur.id), Cast.woman(cur.look))
func _pick(i: int) -> void:
	if not talking() or _say.size() > 0 or i >= _opts().size(): return
	var q: Array = _opts()[i]; Sfx.play("click", -12); Voice.me(q[0]); var n = q[1].call() if q[1].is_valid() else null
	if not talking(): return
	if n is Dictionary: _part(n)
	else: hang()
func _opts() -> Array: return _node.get("opts", []) if talking() and _say.is_empty() else []
func hang() -> void: if talking() or _out.size() > 0: Sfx.play("click", -10, 0.7); _stop()
func _stop() -> void: cur = {}; _node = {}; _say = []; _out = {}; _p.remove_meta("again"); _p.stop(); _sub.hide(); _hand(false); Voice.hush()
## You ring somebody: three seconds of ringing, then they are there.
func dial(c: Dictionary, t: Callable) -> void:
	if talking(): return
	if ringing(): main.phone.ringing = {}
	main.phone.close(); _out = {"c": c, "t": t, "s": 2.6}; _hand(true); Sfx.play("ring", -10); _note(c.n, "you called")
func _process(dt: float) -> void:
	_tick(dt); _sound(); var up := ringing() or talking() or _out.size() > 0; if _p.has_meta("try") and Time.get_ticks_msec() > int(_p.get_meta("try")): _p.remove_meta("try"); _p.remove_meta("again"); _p.stop()
	_slide = move_toward(_slide, 1.0 if up and not main.phone.on and not TalkScene.on else 0.0, dt * 4.0); _card.visible = _slide > 0.0; var k := 1.0 - pow(1.0 - _slide, 3.0); _card.offset_left = -272; _card.offset_right = -22; _card.offset_top = -404 * k; _card.offset_bottom = _card.offset_top + 380
	if _out.size() > 0: _out.s -= dt; if _out.s <= 0: var o := _out; _out = {}; begin(o.c, o.t)
	if talking():
		clock += dt; if _line > 0: _line -= dt; if _line <= 0 and _say.size() > 0: _next_line()
		if _line <= 0 and _say.is_empty():
			_idle += dt; if _opts().is_empty() and _idle > 0.7: hang()
			elif _idle > 40.0: _part({"say": "Hello? Hello? I cannot hear you. I will call again."})
		if main.player.air or main.life.flight or main.missions.talking() or main.race.active(): hang()
	_sub.visible = talking() and not main.hud._dlg.visible and not TalkScene.on and not main.phone.on
	var opt := _opts() if main.partner == null and not main.life.asking() and not TalkScene.on else []; for i in 3: _ob[i].visible = i < opt.size(); if i < opt.size(): _ob[i].text = Touch.say("[%d]  %s" % [i + 1, opt[i][0]])
	_yes.visible = ringing(); _no.visible = up; _yes.position = Vector2(20, 300); _yes.size = Vector2(98, 66); _no.position = Vector2(132, 300) if ringing() else Vector2(170, 118); _no.size = Vector2(98, 66) if ringing() else Vector2(66, 64)
	if _card.visible: _card.queue_redraw()
	if main.phone.on or TalkScene.on or main.state != main.PLAY or main.typing.on or not GameInput.enabled: return
	if ringing() and GameInput.just("answer"): answer()
	elif up and GameInput.just("hangup"): refuse()
	elif opt.size() > 0: for i in opt.size(): if GameInput.just("opt%d" % (i + 1)): _pick(i); return
func _draw() -> void:
	var c := _card; var f := Style.font(false, 700); var d := Style.font(true, 800); var r: Dictionary = main.phone.ringing; var w: Dictionary = cur if talking() else (_out.c if _out.size() > 0 else (r.get("who", {}) if r.has("who") else (_friend_of(r) if r.size() > 0 else {}))); if w.is_empty(): return
	var sh := sin(Time.get_ticks_msec() * 0.06) * 1.6 if ringing() and int(book().quiet) < 2 else 0.0; var o := Vector2(sh, 0); c.draw_style_box(Style.box(Color(0.03, 0.03, 0.04, 0.97), 26, 0, Color(0.34, 0.34, 0.38), 3), Rect2(o, Vector2(250, 390))); c.draw_style_box(Style.box(Color("14263a"), 20, 0), Rect2(o + Vector2(7, 7), Vector2(236, 376)))
	var mid := func(t: String, y: float, s: int, col: Color, fo := f) -> void: c.draw_string(fo, o + Vector2(10, y), t, HORIZONTAL_ALIGNMENT_CENTER, 230, s, col)
	mid.call("%02d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1) * 60)], 27, 13, Color(1, 1, 1, 0.6))
	if talking():
		c.draw_circle(o + Vector2(46, 82), 30, w.c); c.draw_string(d, o + Vector2(16, 95), String(w.n).left(1), HORIZONTAL_ALIGNMENT_CENTER, 60, 36, Color.WHITE)
		c.draw_string(d, o + Vector2(86, 78), w.n, HORIZONTAL_ALIGNMENT_LEFT, 150, 21, Color.WHITE); c.draw_string(f, o + Vector2(86, 98), w.get("r", ""), HORIZONTAL_ALIGNMENT_LEFT, 150, 12, Color(1, 1, 1, 0.65)); c.draw_string(d, o + Vector2(20, 156), "%02d:%02d" % [int(clock) / 60, int(clock) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.TEAL.lightened(0.3))
		_knob(o + Vector2(203, 146), 21, Style.VERM, false); c.draw_string(f, o + Vector2(163, 186), "Backspace", HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(1, 1, 1, 0.8))
		if _opts().is_empty(): for i in 7: var h := 5.0 + 15.0 * absf(sin(Time.get_ticks_msec() * 0.006 + i * 0.9)) * float(_line > 0.0); c.draw_rect(Rect2(o + Vector2(82 + i * 13, 268 - h), Vector2(6, h * 2)), Color(Style.TEAL, 0.7))
		return
	mid.call("Calling" if _out.size() > 0 else "Incoming call", 58, 16, Color(1, 1, 1, 0.85)); var pu := 4.0 * absf(sin(Time.get_ticks_msec() * 0.004)); c.draw_circle(o + Vector2(125, 126), 51 + pu, Color(w.c, 0.30)); c.draw_circle(o + Vector2(125, 126), 47, w.c); c.draw_string(d, o + Vector2(75, 148), String(w.n).left(1), HORIZONTAL_ALIGNMENT_CENTER, 100, 60, Color.WHITE)
	mid.call(w.n, 212, 27 if String(w.n).length() < 13 else 19, Color.WHITE, d); mid.call(w.get("r", ""), 236, 14, Color(1, 1, 1, 0.65))
	if _out.size() > 0: _knob(o + Vector2(203, 146), 21, Style.VERM, false); return
	_knob(o + Vector2(69, 322), 24, Color("2faa4a"), true); _knob(o + Vector2(181, 322), 24, Style.VERM, false)
	c.draw_string(f, o + Vector2(14, 366), "Enter", HORIZONTAL_ALIGNMENT_CENTER, 110, 14, Color.WHITE); c.draw_string(f, o + Vector2(126, 366), "Backspace", HORIZONTAL_ALIGNMENT_CENTER, 110, 14, Color.WHITE)
func _knob(p: Vector2, r: float, col: Color, up: bool) -> void:
	_card.draw_circle(p, r, col); var a := -0.8 if up else PI * 0.5 + 0.02; var x := Vector2(cos(a), sin(a)); var y := Vector2(-x.y, x.x); if not up: x = Vector2(0, 1); y = Vector2(1, 0)
	if up: _card.draw_arc(p + Vector2(r * 0.28, -r * 0.28), r * 0.62, PI * 0.55, PI * 0.98 , 12, Color.WHITE, r * 0.2); _card.draw_circle(p + Vector2(-r * 0.32, -r * 0.24), r * 0.16, Color.WHITE); _card.draw_circle(p + Vector2(r * 0.22, r * 0.32), r * 0.16, Color.WHITE)
	else: _card.draw_arc(p + Vector2(0, r * 0.42), r * 0.62, PI * 1.2, PI * 1.8, 12, Color.WHITE, r * 0.22); for s in [-1, 1]: _card.draw_circle(p + Vector2(s * r * 0.50, r * 0.08), r * 0.17, Color.WHITE)

# --- pages in the phone ----------------------------------------------------------------------------------
func rows(ph: Phone, v: Control) -> void:
	ph._btn(v, "Ringtone and calls", page.bind(ph), "%s, %s" % [TONES[int(book().tone)][0], ["ringing", "only buzzing", "silent"][int(book().quiet)]])
	for c in [[AMMA, _amma], [APPA, _appa], [NILA, _nila]]: ph._btn(v, c[0].n, dial.bind(c[0], c[1]), c[0].r)
	var l: Array = book().log; if l.size() > 0: ph._text(v, "Recent", 14, Style.MARI); for q in l.slice(0, 4): ph._text(v, "%s, %s    day %d, %02d:%02d" % [q[0], q[1], int(q[2]) + 1, int(q[3]), int(fmod(float(q[3]), 1) * 60)], 13, Style.VERM.lightened(0.3) if q[1] == "missed" else Style.CREAM)
func page(ph: Phone) -> void:
	ph.app = "call"; for q in ph._page.get_children(): ph._page.remove_child(q); q.queue_free()
	var B := book(); var v := ph._title("Ringtone", "Touch one to hear it.")
	for i in TONES.size(): ph._btn(v, ("✓ " if i == int(B.tone) else "    ") + TONES[i][0], func(): B.tone = i; test_tone(); page(ph))
	ph._btn(v, "Loudness: %d %%" % int(float(B.vol) * 100), func(): B.vol = 0.25 if float(B.vol) > 0.95 else minf(1.0, float(B.vol) + 0.25); test_tone(); page(ph), "Touch for louder, then soft again")
	ph._btn(v, "Mode: " + ["Ring", "Buzz only", "Silent"][int(B.quiet)], func(): B.quiet = (int(B.quiet) + 1) % 3; page(ph)); ph._btn(v, "People call me: " + OFTEN[int(B.often)], func(): B.often = (int(B.often) + 1) % 4; page(ph))
	ph._btn(v, "Advertising calls: " + ("blocked" if bool(B.block) else "allowed"), func(): B.block = not bool(B.block); page(ph)); if B.loan.size() > 0: ph._btn(v, "Pay the loan back: ₹%d" % int(B.loan.n), func(): pay_loan(); page(ph), "Due on day %d" % (int(B.loan.due) + 1))
func test_tone() -> void: _play(TONES[int(book().tone)][1]); _p.set_meta("try", Time.get_ticks_msec() + 3500)

# --- why they call ---------------------------------------------------------------------------------------
func _bye(t: String) -> Dictionary: return {"say": t}
func _food() -> Dictionary:
	var f: Dictionary = main.life.nearest("food", main.nav.here()); if not f.is_empty(): main.nav.go(Life.front(f, 2.0), Life.title(f))
	return _bye("Then go now! %sEat slowly." % ("There is %s near you, I looked. " % Life.title(f) if not f.is_empty() else ""))
func _first() -> Dictionary:
	return {"say": [Tongue.t("where"), "Did you arrive well? I was looking at the phone all morning.", Tongue.t("eat")], "opts": [["Yes, Amma, I ate well", func(): love(AMMA, 0.05); return _bye("Good. Call me when you want to hear a voice from home. " + Tongue.english(Tongue.t("care")))],
		["Not yet", _food], ["I am working, I will call later", func(): return _bye("Work, work. All right. Drink water at least.")]]}
func _amma() -> Dictionary:
	var o: Array = []; var r := Weather.rain > 0.3; var C := AMMA
	if r: return {"say": ["It is raining there, I saw it on television.", "Do you have an umbrella? And a dry shirt?"], "opts": [["Yes, Amma, I am dry", func(): love(C, 0.03); return _bye("Good. Hot tea, then. Not cold drinks.")], ["I am wet to the bone", func(): love(C, 0.02); return _bye("Aiyo! Go under a roof, dry your head, and eat something hot.")]]}
	if GameState.hunger > 0.6: return {"say": [Tongue.t("eat"), "I can hear from your voice that you did not."], "opts": [["You are right", _food], ["I ate, I ate!", func(): return _bye("Hm. A mother hears everything.")]]}
	for x in main.culture.parts: if x.has_method("amma"): var t: Dictionary = x.amma(); if t.size() > 0: o.append(t)
	if not main.culture.meet.on(): o.append_array([_buy("milk" if Goods.ITEMS.has("milk") else "bread", "I am making payasam and the milk is finished.", "milk for the payasam"), _buy("jasmine", "I want a string of jasmine for my hair, for the wedding of Selvi's daughter.", "jasmine"), _buy("groceries", "The kitchen is empty and your father is talking about lunch.", "rice, dal and vegetables")])
	o.append({"say": [Tongue.t("home"), "I am cooking your favourite tonight. Come home, sit, eat. That is all I want."], "opts": [["I am coming, Amma", _home], ["Not today, Amma", func(): love(C, -0.02); return _bye("The food will wait. I will wait too.")]]})
	return o[randi() % o.size()]
func _home() -> Dictionary:
	love(AMMA, 0.04); for f in main.life.homes(): if main.life.is_mine(f): main.nav.go(Life.front(f, 2.0), "Home"); return _bye("Good child. The way is short, but look left and right.")
	if main.culture.meet.on(): return _bye("First meet the one who waits for you. Then we eat.")
	var s: Array = main.culture.meet.find("food"); if main.culture.meet.ask(AMMA, s, func(_m): return [["Amma", Tongue.t("came")], ["Amma", "I packed lemon rice, potato and curd rice. Sit, eat now, while I look at you."], ["You", "Nobody cooks like you, Amma."], ["Amma", "Of course not. Take the box with you, and bring it back washed."]], func(): GameState.hunger = maxf(0.0, GameState.hunger - 0.6); main.living.heal(30); love(AMMA, 0.10); GameState.toast.emit("Lemon rice from Amma", "You are full, and a little less far from home.")): return _bye("You have no kitchen there yet. Then I come with the lunch box! Wait for me at %s." % s[1])
	return _bye("Then come when you can, child.")
func _buy(id: String, why: String, what: String) -> Dictionary:
	return {"say": [why, "Can you buy %s and bring it to me?" % what], "opts": [["Of course, where are you?", func(): return _bring_to(AMMA, id, what)], ["Send Nila, I have no time", func(): love(AMMA, -0.02); return _bye("Nila also has no time. Nobody has time. All right.")]]}
func _bring_to(c: Dictionary, id: String, what: String) -> Dictionary:
	var s: Array = main.culture.meet.find("bus"); var ok: bool = main.culture.meet.ask(c, s, _handover.bind(id, what), Callable(), id, 9.0); if not ok: return _bye("Never mind, the neighbour will go.")
	GameState.toast.emit("Buy: " + Goods.info(id).n, "In a shop or with the Shop app. Then bring it to %s." % c.n); return _bye("I am at %s. Buy it first, then come. I have my umbrella and my patience." % s[1])
func _handover(m: Meet, id: String, what: String) -> Array:
	var n: String = m.who.n; if Goods.count(id) < 1: return [[n, "You came! But your hands are empty."], ["You", "The %s! I forgot." % what], [n, "Your head is full, like your father's. Never mind. It is nice to see your face."]]
	return [[n, Tongue.t("came")], {"w": "You", "t": "Here, %s. Fresh." % what, "f": func(): Goods.take(id); love(m.who, 0.12); GameState.coins += 50; Sfx.play("coin", -8); GameState.count("errand")}, [n, "Good quality! And here is ₹50. Take it. Do not argue with me in the street."], [n, Tongue.t("care")]]
func _appa() -> Dictionary:
	var o: Array = []
	o.append({"say": ["Hm. All well?", "My phone needs ₹199, and this app asks for things I never heard of. Can you do it for me?"], "opts": [["I do it now, Appa", _topup], ["Ask in the shop at the corner", func(): return _bye("Yes, yes. He has more patience than you, too.")]]})
	if not main.culture.meet.on(): o.append({"say": ["I am in your town today, for the land papers.", "One tea together? I have half an hour."], "opts": [["I am coming, Appa", _tea], ["I am at work, Appa", func(): return _bye("Work comes first. Good. Next time.")]]})
	o.append({"say": ["Did you see the match? Two runs short. Two!", "Tell me honestly: do you save some money every month?"], "opts": [["A little, in the bank", func(): love(APPA, 0.04); return _bye("Good. A little every month is a house one day.")], ["I spend it all", func(): return _bye("Hm. I did the same at your age. Then I had two children. Think about it.")]]})
	return o[randi() % o.size()]
func _topup() -> Dictionary:
	if main.life.pay(199, "Phone top-up for Appa"): love(APPA, 0.10); return _bye("Oh! It says recharged. So fast! Hm. Good. Here is your mother.")
	return _bye("You have no money either? Then eat well, and I will ask in the shop.")
func _tea() -> Dictionary:
	var s: Array = main.culture.meet.find("tea"); if main.culture.meet.ask(APPA, s, func(_m): return [["Appa", "You are on time. That you have from me."], ["You", "How is the knee, Appa?"], ["Appa", "It tells me the weather. Two teas, less sugar!"], {"w": "Appa", "t": "Tell me. Are you happy here?", "opts": [["Yes, Appa. It is hard, but it is mine", [["Appa", "Then I am also happy. Do not tell your mother that I said it like this."]]], ["I miss home", [["Appa", "Home has a door, and the key is under the flower pot. You know that."]]]]}, ["Appa", "My bus will not wait. Take this, buy a good shirt."]], func(): love(APPA, 0.14); GameState.coins += 300; Sfx.play("coin", -8); main.life.eat(0.05, 10.0); main.living.drink(0.3); GameState.toast.emit("Tea with Appa", "He put ₹300 into your hand and looked at the bus.")): return _bye("At %s, then. I sit where the shade is." % s[1])
	return _bye("The bus is here already. Next time, then.")
func _nila() -> Dictionary:
	var o: Array = []
	o.append({"say": ["Quick, before Amma comes back!", "The college wants ₹400 for the exam form, today. Can you send it?"], "opts": [["Sent. Study well", _exam], ["Ask Appa", func(): return _bye("He will want the receipt, and a receipt for the receipt.")]]})
	if not main.culture.meet.on(): o.append({"say": ["Guess where I am? In your town! College trip.", "The bus goes in a while. Come, I want an ice cream from you."], "opts": [["Wait there, I am coming", _trip], ["I cannot leave now", func(): love(NILA, -0.03); return _bye("Fine! I will eat two and send you the picture.")]]})
	o.append({"say": ["Secret news: Appa is learning to dance. For your wedding, he says.", "You have no wedding. I told him. He dances anyway."], "opts": [["Send me a video!", func(): love(NILA, 0.05); Phone.msg("Nila", "Video, 14 seconds: Appa, a broom and an old song. Delete after watching!"); return _bye("Sent! If he asks, you found it in the internet.")], ["Leave him, he is happy", func(): love(APPA, 0.03); return _bye("I know. I dance with him.")]]})
	return o[randi() % o.size()]
func _exam() -> Dictionary:
	if main.life.pay(400, "Exam form for Nila"): love(NILA, 0.12); return _bye("You are the best! And I will deny that I ever said it.")
	return _bye("It says no money. You are as poor as me! I will ask Appa.")
func _trip() -> Dictionary:
	var s: Array = main.culture.meet.find("bus"); if main.culture.meet.ask(NILA, s, func(_m): return [["Nila", "There you are! You got thin. Or is it the shirt?"], ["You", "And you got taller, or is it the shoes?"], ["Nila", "Shoes. Do not tell Amma what they cost."], {"w": "Nila", "t": "So. Ice cream?", "opts": [["Two big ones", func(): return [["Nila", "Mango and mango! You did not forget."]] if main.life.pay(120, "Ice cream with Nila") else [["Nila", "Empty purse! Then I pay. Write the date down."]]], ["Next time", [["Nila", "Next time, next time. You sound like Appa."]]]]}, ["Nila", "The driver is hooting. Come home for the festival, yes? Really."]], func(): love(NILA, 0.14); GameState.toast.emit("Nila", "She waves from the bus until the corner.")): return _bye("I am at %s! Bring money and good mood." % s[1])
	return _bye("Oh, the bus is leaving already! Next time!")
func _mate() -> Dictionary:
	var c := cur; if main.culture.meet.on() or main.buddy.along: return {"say": "I only wanted to hear your voice. That was all. Go on with your day."}
	return {"say": [["Where are you? I was thinking about you.", "I found a quiet corner, away from all the horns."][randi() % 2], "Do you have time for me now?"], "opts": [["Always. Where?", _mate_meet.bind(c)], ["Tonight, I promise", func(): return _bye("I will remember that. I remember everything.")]]}
func _mate_meet(c: Dictionary) -> Dictionary:
	var s: Array = main.culture.meet.find("park" if randf() < 0.5 else "food"); var n: String = c.n; if main.culture.meet.ask(c, s, func(_m): return [[n, "You really came. I counted buses. Eleven."], ["You", "I would have come with the first one."], {"w": n, "t": "What did you do all day?", "opts": [["Tell the whole day", [[n, "I like it when you talk. Go on."], ["You", "And then I came here. That was the best part."]]], ["I thought about you", [[n, "Now I have to look at the floor for a moment."]]]]}, [n, "Walk me to the corner? And call me tomorrow. Not a message. A call."]], func(): Kin.warm(n, 0.10); GameState.toast.emit(n, "An hour can be short.")): return _bye("At %s. I will be the one who smiles." % s[1])
	return _bye("Hm, everything is far today. Tomorrow, then?")
func _friend(c: Dictionary) -> Dictionary:
	var k: Dictionary = _friend_of(c); var o: Array = [{"say": [["Nothing, nothing. I just called to hear if you are alive.", "Guess who got the corner seat in the bus? Me!"][randi() % 2], "How are things?"], "opts": [["All good, and you?", func(): return _bye("Same same. Let us meet soon, yes?")], ["Tired, honestly", func(): return _bye("Then sleep early today. Order of the doctor. I am no doctor, but still.")]]}]
	if not main.culture.meet.on() and str(c.get("place", World.P.id)) == World.P.id: for i in 2: o.append({"say": ["I am near you, with nothing to do.", "One tea? You pay, I talk."], "opts": [["Five minutes, I am coming", _friend_tea.bind(k)], ["Not today, nanba", func(): return _bye("All right, all right. Busy person!")]]})
	return o[randi() % o.size()]
func _friend_tea(c: Dictionary) -> Dictionary:
	var n: String = c.n; var s: Array = main.culture.meet.find("tea"); if main.culture.meet.ask(c, s, func(_m): return [[n, "There you are! I ordered already. You pay already."], {"w": "You", "t": "Of course. What is new?", "f": func(): main.life.pay(30, "Two teas")}, [n, "My uncle bought a goat, the goat ate his ticket, now both stay another week."], ["You", "Your family should be on television."], [n, "They are, in the crowd, at every match. Come, drink, it gets cold."]], func(): _fond(c); main.living.drink(0.35); main.life.eat(0.05, 10.0); GameState.toast.emit("Tea with " + n, "A good half hour.")): return _bye("At %s. I am the one laughing alone." % s[1])
	return _bye("Hm, all shut here. Tomorrow!")
func _fond(c: Dictionary) -> void: for b in main.traffic.residents: if b.id == int(c.id): b.opinion = minf(1.0, b.opinion + 0.15)
func _bill() -> Dictionary:
	_mark("bill"); var n := int(House.book().owe) + (50 if House.book().off else 0); return {"say": ["Good day, this is the electricity and water office.", "Your bill of ₹%d is open. Shall we settle it now?" % n], "opts": [["Pay now, ₹%d" % n, func(): return _bye("Received. Thank you, and have a bright evening.") if main.house.pay_bill() else _bye("The payment did not go through. Please check your account.")], ["I will pay later", func(): return _bye("Please, within three days. After that the line is switched off, and nobody likes that.")]]}
func _ad_policy() -> Dictionary:
	_mark("ad"); if int(book().policy) >= GameState.day: return {"say": "Your health policy is running, sir, madam. Stay healthy!"}
	return {"say": ["Good day! One minute only! Kaappu health policy.", "₹299, and for 28 days we pay every hospital bill of yours. Interested?"], "opts": [["Yes, ₹299", _take_policy], ["No, thank you", func(): return _bye("Even with a free pen? No? Have a nice day.")], ["Take my number off your list", _block]]}
func _take_policy() -> Dictionary:
	if not main.life.pay(299, "Health policy"): return _bye("Your account says no. We will call again. And again.")
	book().policy = GameState.day + 28; Phone.msg("Kaappu Insurance", "Your policy runs until day %d. Hospital bills are paid by us." % (GameState.day + 29)); return _bye("Wonderful! The paper is in your messages.")
func _block() -> Dictionary: book().block = true; return _bye("Oh. As you wish. Nobody from us will call again.")
func _ad_loan() -> Dictionary:
	_mark("ad"); if book().loan.size() > 0: return {"say": "Your loan of ₹%d is due on day %d. Until then, enjoy!" % [int(book().loan.n), int(book().loan.due) + 1]}
	return {"say": ["Congratulations! You are chosen for a quick loan!", "₹5,000 now, no questions. In seven days you give back ₹6,000. Shall I send it?"], "opts": [["Yes, send ₹5,000", _take_loan], ["₹1,000 for one week? No", func(): love(APPA, 0.02); return _bye("Most people do not count. ... Good day.")], ["Take my number off your list", _block]]}
func _take_loan() -> Dictionary: GameState.coins += 5000; Sfx.play("coin", -6); book().loan = {"n": 6000, "due": GameState.day + 7}; Phone.msg("Quick Paisa Loans", "₹5,000 sent. Please pay ₹6,000 by day %d: Phone, Ringtone and calls." % (GameState.day + 8)); return _bye("Done! Seven days. We never forget a customer.")
func pay_loan() -> bool:
	var l: Dictionary = book().loan; if l.is_empty() or not main.life.pay(int(l.n), "Loan paid back"): return false
	book().loan = {}; Phone.msg("Quick Paisa Loans", "Loan closed. Thank you."); return true
func _payback() -> Dictionary:
	_mark("back"); var l: Dictionary = book().loan; return {"say": ["Quick Paisa here. Your seven days are over.", "₹%d, please. Every day of waiting costs ₹100 more." % int(l.n)], "opts": [["Pay ₹%d now" % int(l.n), func(): return _bye("Received. Your loan is closed. Another one?") if pay_loan() else _late()], ["I cannot pay today", _late]]}
func _late() -> Dictionary: book().loan.n = mini(9000, int(book().loan.n) + 100); return _bye("Then ₹%d tomorrow. We will call." % int(book().loan.n))
func _ad_prize() -> Dictionary:
	_mark("ad"); return {"say": ["Dear customer, your bank card will be blocked today!", "To save it, read me the six numbers that just came to your phone."], "opts": [["I never tell such numbers. Goodbye", _smart], ["The numbers are...", _fooled]]}
func _smart() -> Dictionary: GameState.count("smart"); GameState.toast.emit("Well done", "A bank never asks for these numbers. That was a thief."); return _bye("...")
func _fooled() -> Dictionary:
	var n := mini(500, int(GameState.bank.balance) + GameState.coins); if n > 0: main.life.pay(n, "Taken by a trickster")
	Phone.msg("Bank", "₹%d left your account. A bank never asks for the secret number. Never tell it to anybody." % n); return _bye("Thank you, thank you. All is safe now. Very safe. With me.")
func _ad_land() -> Dictionary:
	_mark("ad"); return {"say": ["Do you dream of your own plot? Sea view! Well, sky view.", "Only ninety minutes from the city, if there is no traffic, and there is never no traffic. Shall I come and show you pictures?"], "opts": [["No, thank you", func(): return _bye("I understand. My mother also said no.")], ["How far is it really?", func(): return _bye("Four hours. But a very nice road for the first two. ... Hello?")], ["Take my number off your list", _block]]}
