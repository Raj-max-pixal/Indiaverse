class_name AmmaTemple extends Node3D
## Amma calls: she waits at the temple. Find her in the hall of pillars, talk, pray together, and bring her home in an auto while she tells what she always wanted to tell.
const WAY := ["", "Your father still keeps the blue bicycle. He says it is for you. It has no wheels, but it is for you.", "When you were six you stood in this temple and asked the god for a bicycle and a lorry. We could only manage the bicycle.", "You are thinner. Do not say no. A mother has scales in her eyes.", "I do not need money. I need you to pick up the phone after the second ring. Third ring at most.", "Look, that shop was a tamarind tree. I met your father under it. He was holding a broken umbrella. It was not raining.", "Whatever work you do, come home with clean hands. Then I sleep well.", "Slowly, driver! My child is sitting in here, not potatoes."]
var main: Node
var step := ""                    # "", go, talk, pray, out, ride
var man: Interior.Person
var mate: Deeds.Mate
var auto_: Node3D
var home := {}
var where := Vector3.INF
var _spot: Fair.Spot
var _mark := Label3D.new()
var _sub := CanvasLayer.new()
var _own := Style.label("", 25, Color.WHITE, false, 600)
var _eng := Style.label("", 20, Style.CREAM, false, 500)
var _next := 0.0
var _said := 0
var _told := false
func _ready() -> void:
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _mark.font = Style.font(true, 800); _mark.font_size = 48; _mark.pixel_size = 0.006; _mark.modulate = Style.MARI; _mark.outline_modulate = Style.INK; _mark.outline_size = 14; _mark.text = "Amma"; _mark.visibility_range_end = 45; _mark.hide(); add_child(_mark)
	_sub.layer = 4; add_child(_sub); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_END; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; _sub.add_child(v); v.anchor_left = 0.14; v.anchor_right = 0.86; v.anchor_top = 0.5; v.anchor_bottom = 0.86; for l in [_own, _eng]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 8); v.add_child(l)
	_sub.hide()
static func book() -> Dictionary: return GameState.more.get_or_add("amma_temple", {"day": -9, "n": 0})
func on() -> bool: return step != ""
func arrive() -> void: stop()
func stop() -> void:
	step = ""; _said = 0; _told = false; _sub.hide(); _mark.hide(); for n in [man, mate, auto_, _spot]: if is_instance_valid(n): n.queue_free()
	man = null; mate = null; auto_ = null; _spot = null
func free_() -> bool: return step == "" and TempleSite.here(main) != null and int(book().day) + 4 <= GameState.day and GameState.hour > 6.0 and GameState.hour < 19.0 and not main.culture.meet.on()
## The call. Amma asks for it now and then; the first time soon after the first calls.
func amma() -> Dictionary: return call_() if free_() else {}
func call_() -> Dictionary:
	book().day = GameState.day - 3; var T := TempleSite.here(main); return {"say": [Tongue.t("temple"), "I am in the hall of pillars at %s. Come, we pray together, and then you bring me home." % T.name_], "opts": [["I am coming, Amma", func(): start(); return {"say": "Good child. Slippers off at the gate. I will keep a place for you."}], ["I cannot today", func(): PhoneCalls.love(PhoneCalls.AMMA, -0.03); return {"say": "Then I pray for both of us. The bus takes me home."}]]}
func start() -> bool:
	var T := TempleSite.here(main); if T == null or step != "": return false
	stop(); step = "go"; book().day = GameState.day; where = T.at(0, 17.0); main.nav.go(where, "Amma, " + T.name_); GameState.toast.emit("Amma waits at the temple", "Slippers off at the gate. She is in the hall of pillars."); return true
func _use(p: Vector3, l: String, f: Callable) -> void:
	if is_instance_valid(_spot): _spot.queue_free()
	_spot = Fair.Spot.new(); _spot.label = l; _spot.f = f; add_child(_spot); _spot.global_position = p
func _stands(T: TempleSite) -> void:
	man = Cast.person(self, main, "woman_elder", T.at(3.4, -2.7), T.face(PI), "pray", "Amma"); _mark.global_position = man.global_position + Vector3.UP * 1.95; _mark.show(); _use(man.global_position, "Talk to Amma", talk)
func talk() -> void:
	if step != "go" or TalkScene.on: return
	step = "talk"; _mark.hide(); if is_instance_valid(_spot): _spot.queue_free()
	var first: bool = int(book().n) == 0; var a := [["Amma", Tongue.t("came")], ["You", "I came as fast as I could, Amma."], ["Amma", Tongue.t("eat")]]
	a.append({"w": "Amma", "t": "The truth, please. We are in a temple.", "opts": [["Yes, I ate well", [["You", "Yes, Amma. Two dosas."], ["Amma", "Only two? All right. Two is a beginning.", "laugh"]]], ["No, not yet", [["You", "Not yet, Amma."], ["Amma", "I knew it. First god, then lunch. He understands."]]]]})
	a.append_array([["Amma", "Since you left, I set two plates every evening. Then I put one back."], ["You", "I think of home too. Every day."], ["Amma", "People say the big city eats good children. I told them: not mine."]] if first else [["Amma", "I tied a thread at the old tree for you. Do not ask what I wished."], ["You", "Was it a wedding again?"], ["Amma", "I said do not ask.", "laugh"]])
	a.append({"w": "Amma", "t": "Is the work honest? Tell me.", "opts": [["I do my best, Amma", [["Amma", "That is all I ever prayed for."]]], ["It is not easy here", [["You", "It is hard sometimes."], ["Amma", "Hard is fine. Crooked is not. When it is hard, call me."]]]]})
	a.append(["Amma", Tongue.t("pray")]); TalkScene.play(main, {"Amma": man}, a, pray)
func pray() -> void:
	step = "pray"; var T := TempleSite.here(main); if T == null: stop(); return
	T.pray(); man.player = null; man.global_position = T.at(1.05, -5.45); man.yaw = T.face(PI); man.rotation.y = man.yaw; man.act = "pray"; _next = 1.0
func _prayed() -> void:
	step = "talk"; man.player = main.player; TalkScene.play(main, {"Amma": man}, [["Amma", Tongue.t("with")], ["Amma", "I asked for one thing only. That you sleep without worry."], ["You", "Come, Amma. I will bring you home."], ["Amma", Tongue.t("go")]], _out)
func _out() -> void:
	step = "out"; var T := TempleSite.here(main); if T == null: stop(); return
	var p := man.global_position; var t: Dictionary = man.rig.tints; man.queue_free(); man = null; mate = Deeds.Mate.make(main.player, "woman_elder", t, 1.0); add_child(mate); mate.global_position = p
	var g := T.at(0, 26.0); var e := World.P.nearest(g, 8, 3); var a: Array = World.P.along(e[0], e[1]) if e[0] >= 0 else [g, Vector3.BACK]; where = World.P.roadside(g, -1.1); where.y = World.ground(where) + 0.03
	auto_ = Vehicle.model("auto", Color(0.95, 0.72, 0.05)); add_child(auto_); auto_.global_position = where; var d: Vector3 = a[1]; auto_.rotation.y = atan2(d.x, d.z); var dr := TrafficCar.driver("auto", 7); if dr: auto_.add_child(dr)
	_use(World.P.roadside(g, 0.9) + Vector3.UP * 0.2, "Get in with Amma, and go home", ride); main.nav.go(where, "The auto outside"); GameState.toast.emit("Bring Amma home", "Slippers on at the gate. An auto stands at the road.")
## Your own house, or that of her sister when you have none yet.
func house() -> Dictionary:
	for f in main.life.homes(): if main.life.is_mine(f): return f
	var L: Array = main.life.homes().filter(func(f): var d: float = where.distance_to(Life.at(f)); return d > 220.0 and d < 1400.0); L.sort_custom(func(a, b): return where.distance_to(Life.at(a)) < where.distance_to(Life.at(b))); return L[0] if L.size() > 0 else main.life.nearest("home", where)
func ride() -> void:
	if step != "out" or main.customs.ride != null: return
	home = house(); if home.is_empty(): GameState.toast.emit("No way home from here", "Amma takes the bus."); _finish(); return
	if mate.global_position.distance_to(main.player.global_position) > 14.0: GameState.toast.emit("Wait for Amma", "She walks slowly, and she stops at every flower."); return
	var T := TempleSite.here(main); if T and T.bare(): T.wear(true); GameState.toast.emit("Your slippers!", "Amma brought them with her, of course.")
	var t: Dictionary = mate.rig.tints; mate.queue_free(); mate = null; auto_.queue_free(); auto_ = null; _spot.queue_free(); _spot = null
	var C: Customs = main.customs; var to: Array[Vector3] = [World.P.roadside(Life.front(home, 1.6), 0.6)]; C.ride = Errand.make(main, "auto", Color(0.95, 0.72, 0.05), where, to); C.ride.top = 7.5; C.ride.mine = true; C._to = home; C._talk = []; C._next_talk = INF; C.ride.stopped.connect(func(_i): C._get_down(true))
	var g := CharacterRig.make("woman_elder", t); C.ride.add_child(g); g.position = Vector3(-0.22, 0.02, -0.55); g.sit = 1.0; g.act = "talk"; C._fellows.append(g); var L: Life = main.life; L.busy = {"act": "", "sit": 1.0, "left": INF, "at": C._seat_at(), "yaw": C.ride.rotation.y, "line": " ", "auto": true}; L._hold_player(); step = "ride"; _next = 2.0; _said = 0; main.nav.go(Life.front(home, 2.0), "Home")
func _say(t: String) -> void: _own.text = Tongue.own(t); _own.visible = _own.text != ""; _eng.text = Tongue.english(t); _sub.show(); Tongue.say(t, 11, true)
func _process(dt: float) -> void:
	if step == "" or main.state != main.PLAY or World.P == null: return
	var T := TempleSite.here(main); if T == null: stop(); return
	var p: Vector3 = main.player.global_position
	match step:
		"go":
			if man == null and T.stage == 2 and p.distance_to(T.global_position) < 90.0: _stands(T)
			if man and not _told and T.inside(p): _told = true; GameState.toast.emit("Amma is here", "In the hall of pillars, on the right.")
			if GameState.hour > 21.0: stop(); Phone.msg("Amma", "The temple closes. I took the bus. Next time, child."); PhoneCalls.love(PhoneCalls.AMMA, -0.05)
		"pray":
			if main.life.busy.size() > 0: _next = 1.0
			elif man and not main.life.asking() and not TalkScene.on:
				_next -= dt; if _next < 0.0: _prayed()
		"out": if p.distance_to(where) > 400.0: _alone()
		"ride":
			_next -= dt
			if _next < 0.0 and _said < WAY.size(): _say(Tongue.t("care", "The auto is fast today.") if _said == 0 else WAY[_said]); _next = 9.0; _said += 1
			elif _next < 2.0: _sub.hide()
			if not is_instance_valid(main.customs.ride):
				_sub.hide()
				if p.distance_to(Life.at(home)) < 30.0: _home()
				else: _alone()
func _alone() -> void: stop(); GameState.toast.emit("Amma goes on alone", "\"Go, go, you have work. I know the way.\""); PhoneCalls.love(PhoneCalls.AMMA, -0.02)
func _home() -> void:
	step = "talk"; main.life.close(); var q := Life.front(home, 2.6); var x := Vector3(cos(float(home.get("yaw", 0.0))), 0, -sin(float(home.get("yaw", 0.0)))); var at := Pairs.room_at(q + x * 0.6); if at == Vector3.INF: at = q + x * 1.4
	man = Cast.person(self, main, "woman_elder", Cast.ground(at), 0.0, "", "Amma"); TalkScene.play(main, {"Amma": man}, [["Amma", "Home. You see? The way is short when somebody sits beside you."], ["Amma", "Take this. Lemon rice, and five hundred rupees. Do not argue with your mother.", "greet"], ["You", "Amma..."], ["Amma", Tongue.t("care")]], _finish)
func _finish() -> void:
	var B := book(); B.n = int(B.n) + 1; B.day = GameState.day; GameState.coins += 500; main.life.note("From Amma", 500); Goods.give("f_lemon"); PhoneCalls.love(PhoneCalls.AMMA, 0.15); Deeds.add(2); GameState.count("amma_temple"); GameState.toast.emit("Amma is home", "Lemon rice in your bag and ₹500 from her. She will call again."); Sfx.play("coin", -8)
	var m := man; man = null; stop(); if is_instance_valid(m): m.player = null; get_tree().create_timer(12.0, false).timeout.connect(func(): if is_instance_valid(m): m.queue_free())
