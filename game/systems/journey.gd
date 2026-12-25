class_name Journey extends Node
## Travelling as a passenger: you walk inside, sit or stand, the conductor or TTR comes, sellers pass, neighbours talk, and then you arrive.
const CLASSES := {"GEN": ["General", 0.35], "SL": ["Sleeper", 1.0], "3A": ["AC 3 tier", 2.6], "2A": ["AC 2 tier", 3.8], "1A": ["First class", 6.2]}
const CALLS := {"bus": [["Ladies, move inside, move inside!", "Conductor"], ["Next stop! Who is getting down?", "Conductor"], ["Step up, step up. The back is empty!", "Conductor"]], "coach": [["Chai, chai! Garam chai!", "Tea seller"], ["Kaapi, kaapi, filter kaapi!", "Coffee seller"], ["Samosa, vada, bread omelette!", "Pantry boy"], ["Biryani, egg biryani, veg biryani!", "Pantry boy"], ["Water bottle, cool drinks!", "Seller"]], "plane": [["Please fasten your seat belt.", "Cabin crew"], ["We are flying at ten thousand metres. The view is on both sides.", "Captain"], ["Tea, coffee or juice?", "Cabin crew"]]}
const SELL := {"Tea seller": ["Masala chai", 15, 0.06, "glass"], "Coffee seller": ["Filter coffee", 20, 0.07, "glass"], "Pantry boy": ["Hot samosa", 30, 0.28, "food"], "Seller": ["Water bottle", 20, 0.04, "bottle"], "Cabin crew": ["Coffee and a sandwich", 0, 0.35, "glass"]}
const FELLOW := ["Where are you getting down?", "First time on this route? Keep the window open, the wind is free.", "My daughter studies there. I am taking her pickle. Two kilos.", "They say on time. I have never seen on time.", "Is this your bag? Hold it between your feet, that is safest.", "Eat something? My wife made lemon rice for four people.", "In my time this ticket was one rupee."]
var main: Node
var on := false
var kind := ""                     # bus, coach, plane
var t := 0.0
var length := 60.0
var fare := 0
var cls := ""
var paid := false                  # holds a ticket
var checked := false
var speed := 0.0
var sat := false
var to_name := ""
var staff_: Interior.Person = null
var log_: Array[String] = []       # what happened, for the test
var _fin := Callable()
var _way := 0.0
var _stage := 0
var _call := 7.0
var _said := 0.0
var _bub: Bubble
var _snd := AudioStreamPlayer.new()
var metro := Metro.new()
func _ready() -> void: _snd.volume_db = -14; add_child(_snd); metro.main = main; metro.J = self; add_child(metro)
func wants() -> bool: return Settings.v.get("rides", true) and not main.race.active()
## Inside one town: the conductor sells the ticket on the way.
func town(f: Dictionary, fare_: int, h: float, k: String) -> void:
	var L: Life = main.life; if k in ["rail"]: _begin("coach", Life.title(f), fare_, 45.0, "GEN", true, func(): _set_down(f, h)); return
	_begin("bus", Life.title(f), fare_, 48.0, "", false, func(): L._ride_done(f, h))
func _set_down(f: Dictionary, h: float) -> void: main.life._ride_done(f, h)
## To another place: the class is chosen at the counter.
func far(id: String, k: String, fare_: int, h: float) -> void:
	var L: Life = main.life; var nm: String = Place.index()[id].name; var fin := func(): L.skip(h); GameState.arrive = k; GameState.count("ride"); main.travel(id)
	if k == "rail":
		var o := []; for c in CLASSES: var p := maxi(20, int(roundf(fare_ * CLASSES[c][1] / 5) * 5)); o.append(["%s · ₹%d" % [CLASSES[c][0], p], func(): if L.pay(p, "Ticket, " + CLASSES[c][0]): _begin("coach", nm, p, 95.0, c, true, fin)])
		o.append(["Get in without a ticket", func(): _begin("coach", nm, fare_, 95.0, "GEN", false, fin)]); L._list("Booking office", "To %s, %d hours. Which class?" % [nm, ceili(h)], o)
	elif k == "bus": _begin("bus", nm, fare_, 70.0, "", false, fin)
	else:
		var go := func(c: String, p: int): if L.pay(p, "Ticket to " + nm): _begin("plane", nm, p, 85.0, c, true, fin)
		L.ask("Airline counter", "To %s. A window seat?" % nm, [["Economy · ₹%d" % fare_, go.bind("ECO", fare_)], ["Business · ₹%d" % (fare_ * 3), go.bind("BUS", fare_ * 3)], ["Watch the take-off from outside instead · ₹%d" % fare_, L._go_seen.bind(id, k, fare_, h)], ["Not today", L.close]])
func _begin(k: String, nm: String, fare_: int, secs: float, c: String, paid_: bool, fin: Callable) -> void:
	var L: Life = main.life; if L.room: L.go_out()
	main.end_talk(); kind = k; to_name = nm; fare = fare_; length = secs; cls = c; paid = paid_; checked = false; t = 0; speed = 0; sat = false; _stage = 0; _call = 9.0; _fin = fin; _tun = 0.0; _halt = 0.0; _halted = false; _shouted = false; log_.clear(); var p: Vector3 = main.player.global_position
	L.go_in({"t": "ride_" + {"bus": "bus", "coach": "train", "plane": "plane", "metro": "metro"}[k], "n": "", "p": [p.x, p.y, p.z], "yaw": main.player.heading, "cls": c, "ride": true}); on = true; _snd.stream = Sfx.stream({"bus": "engine_bus", "coach": "train", "plane": "engine_jet", "metro": "train"}[k]); _snd.play()
	var S: Vector3 = Interior.SIZE[L.room.kind]; main.player.teleport(L.room.position + Vector3(0.0 if k != "coach" else 0.95, 0.05, S.z / 2 - 1.2), PI); GameState.toast.emit("On the way to " + nm, "Walk inside. Sit where there is place, or stand and hold on.")
	staff_ = L.room._who(Vector3(0.0 if k != "coach" else 0.95, 0, -S.z / 2 + (2.2 if k == "bus" else 0.9)), 0, "man_shirt" if k != "plane" else "woman_kurta", "", 0, {"bus": {"top": Color(0.62, 0.52, 0.34), "bottom": Color(0.5, 0.42, 0.28)}, "coach": {"top": Color(0.92, 0.92, 0.92), "bottom": Color(0.08, 0.08, 0.10)}, "plane": {"top": Color(0.55, 0.06, 0.16), "bottom": Color(0.10, 0.10, 0.16)}, "metro": {"top": Color(0.10, 0.36, 0.52), "bottom": Color(0.10, 0.10, 0.14)}}[k]); staff_.player = main.player; staff_.pace = 1.1; _bub = Bubble.on(staff_, 1.95)
func stop() -> void:
	if not on: return
	on = false; _snd.stop(); _fin = Callable(); staff_ = null; main.cam.cam.h_offset = 0; main.cam.cam.v_offset = 0; var L: Life = main.life; if L.busy.has("ride"): L._stop_busy()
func progress() -> float: return clampf(t / length, 0, 1)
func _walk_to_me() -> void:
	var L: Life = main.life; var p: Vector3 = main.player.global_position - L.room.position; var S: Vector3 = Interior.SIZE[L.room.kind]; staff_.go = Vector3(0.0 if kind != "coach" else 0.95, 0, clampf(p.z - 0.8, -S.z / 2 + 0.8, S.z / 2 - 0.8))
func _physics_process(dt: float) -> void:
	if not on or main.state != main.PLAY: return
	var L: Life = main.life; if not L.room or not L.room.f.has("ride"): stop(); return
	if L.asking(): dt *= 0.25
	if kind == "metro": metro.step(dt); return
	t += dt; _extras(dt); var halt: bool = kind == "coach" and _halt > 0.0; var top: float = {"bus": 0.55, "coach": 1.4, "plane": 0.35}[kind]; var stopping: bool = kind == "bus" and fmod(t, 16.0) > 13.5 or t > length - 4.0 or halt; speed = move_toward(speed, 0.0 if stopping or t < 2.5 else top, dt * top * 0.5); _way += speed * dt
	for m in (L.room as RoomsMore).view: m.set_shader_parameter("way", _way); m.set_shader_parameter("tun", _tun)
	_snd.pitch_scale = 0.75 + 0.45 * speed / top if kind == "bus" else (0.7 + 0.3 * speed / top); _snd.volume_db = -16 + 5 * speed / top
	main.cam.cam.h_offset = sin(_way * 19.0) * 0.006 * speed / top; main.cam.cam.v_offset = sin(_way * 31.0) * 0.008 * speed / top
	_call -= dt; if _call <= 0 and staff_ and not L.asking(): _next()
	if t >= length: _arrive()
## A long train ride has a tunnel, and a small station where everybody buys something through the window.
const PLATFORM := [["Banana leaf curd rice", 40, 0.45, "food"], ["Hot vada, two pieces", 25, 0.30, "food"], ["Station tea in a clay cup", 12, 0.05, "glass"], ["Cold buttermilk", 15, 0.06, "bottle"]]
var _tun := 0.0
var _halt := 0.0
var _halted := false
var _shouted := false
func _extras(dt: float) -> void:
	if kind != "coach" or length < 60: _tun = 0.0; _halt = 0.0; return
	var u := t / length; var inside := u > 0.24 and u < 0.36; _tun = move_toward(_tun, 1.0 if inside else 0.0, dt * 2.5); if inside and not _shouted: _shouted = true; log_.append("tunnel"); _say("Tunnel! Oooooh!"); GameState.toast.emit("A tunnel", "All children shout. Some grandfathers too.")
	if u > 0.58 and not _halted and not main.life.asking(): _halted = true; _halt = 16.0
	if _halt <= 0: return
	_halt -= dt; if speed < 0.05 and _shouted and not "station" in log_ and not main.life.asking(): log_.append("station"); _call = maxf(_call, _halt + 2.0); _platform()
func _platform() -> void:
	var L: Life = main.life; Sfx.play("crowd", -16); var o := []; for q in PLATFORM: o.append(["%s · ₹%d" % [q[0], q[1]], _sold.bind(q)])
	o.append(["Only look out", L.close]); L.ask("Seller at the window", "Five minutes stop! Curd rice, vada, tea, buttermilk! Give the money first, the train does not wait.", o)
func _say(q: String) -> void: _bub.put(q, 3.0); Voice.say(q, 77 if kind != "plane" else 78, kind == "plane", 1.0, true); log_.append(q)
func _next() -> void:
	_call = 11.0; _stage += 1; var L: Life = main.life; _walk_to_me()
	if not checked and _stage >= 1 and not staff_.go.is_equal_approx(staff_.position):
		if staff_.position.distance_to(staff_.go) > 1.6: _call = 0.6; _stage -= 1; return
	if not checked: _check(); return
	var c: Array = CALLS[kind][(_stage + randi()) % CALLS[kind].size()]; _say(c[0]); log_.append(c[1])
	if SELL.has(c[1]): var q: Array = SELL[c[1]]; if randf() < 0.75: L.ask(c[1], c[0], [["Yes, one %s · %s" % [q[0], "₹%d" % q[1] if q[1] > 0 else "free"], _sold.bind(q)], ["No, thank you", L.close]])
func _sold(q: Array) -> void:
	var L: Life = main.life; if q[1] > 0 and not L.pay(q[1], q[0]): return
	log_.append("bought " + q[0]); main.player.rig.hold(q[3])
	if L.busy.size() > 0: L.busy.act = "drink" if q[3] != "food" else "eat"; get_tree().create_timer(5.0, false).timeout.connect(func(): if L.busy.has("ride"): L.busy.act = ""; main.player.rig.hold(""))
	else: L._do("drink" if q[3] != "food" else "eat", 3.0, func(): main.player.rig.hold(""))
	L.eat(q[2], 12); L.main.living.drink(0.45 if q[3] in ["bottle", "glass", "cup"] or "chai" in str(q[0]).to_lower() or "coffee" in str(q[0]).to_lower() or "tea" in str(q[0]).to_lower() else 0.0); GameState.toast.emit(q[0], "Hot. The whole coach smells it now." if q[3] != "bottle" else "Cold.")
func _check() -> void:
	var L: Life = main.life; checked = true
	match kind:
		"bus": _say("Ticket, ticket!"); L.ask("Conductor", "Where to? %s? ₹%d. Change illa, exact only." % [to_name, fare], [["One ticket · ₹%d" % fare, _ticket.bind(fare)], ["I have a pass", func(): _say("Which pass? Show. ... This is a shopping card."); _off()], ["I have no money", _off]])
		"coach":
			_say("Tickets please."); if paid: L.ask("TTR", "Ticket and ID, please. %s, %s." % [CLASSES[cls][0], to_name], [["Show the ticket", func(): _say("Okay. Next!"); GameState.count("ticket")], ["Can I move to a better class?", _upgrade]])
			else: L.ask("TTR", "No ticket? Fare is ₹%d and the fine is ₹250." % fare, [["Pay ₹%d" % (fare + 250), _ticket.bind(fare + 250)], ["Please sir, just this once", _beg], ["Get down here", _off]])
		"plane": _say("Welcome on board. Boarding pass, please."); L.ask("Cabin crew", "Welcome on board, your seat is by the window.", [["Thank you", L.close], ["Can I have a blanket?", func(): _say("Of course. One moment."); GameState.energy = minf(1, GameState.energy + 0.05)]])
func _beg() -> void:
	if randf() < 0.3: paid = true; _say("Student? Go, go. Next time I will not see you."); return
	_say("Everybody says that."); _ticket(fare + 250)
func _ticket(n: int) -> void:
	if main.life.pay(n, "Ticket"): paid = true; GameState.count("ticket"); _say("Here. Keep it, checking inspector may come."); Sfx.play("click", -10)
	else: _off()
func _upgrade() -> void:
	var k := CLASSES.keys(); var i := k.find(cls); if i >= k.size() - 1: _say("You are in first class, sir. Above this only the engine."); return
	var c: String = k[i + 1]; var n := maxi(50, int(fare * (CLASSES[c][1] / CLASSES[cls][1] - 1.0))); if main.life.pay(n, "Upgrade"): var keep := t; var f := _fin; var L: Life = main.life; _begin("coach", to_name, fare + n, length, c, true, f); t = keep; checked = true
## Put off at the next stop: a walk home.
func _off() -> void: log_.append("put off"); var L: Life = main.life; _say("Get down, get down at the next stop!"); stop(); L.go_out(World.P.roadside(L.out_at + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60)), 1.0) if kind == "bus" else Vector3.INF); GameState.toast.emit("Out you go", "Without a ticket nobody travels.")
func _arrive() -> void:
	var f := _fin; var L: Life = main.life; stop()
	main.cam.cam.h_offset = 0; main.cam.cam.v_offset = 0
	if L.room: L.go_out()
	if f.is_valid(): f.call()
## Something in the vehicle was used.
func use(q: Array) -> void:
	var L: Life = main.life; if kind == "metro" and metro.use(q): return
	match q[1]:
		"ride_seat": sit(q[3])
		"berth": sat = true; L.busy = {"ride": true, "lie": true, "act": "", "left": INF, "at": L.room.position + q[3][0], "yaw": q[3][1], "back": main.player.global_position, "back_yaw": 0.0, "berth": true}; L._hold_player(); log_.append("berth"); main.cam.pitch = -0.3; main.cam._want = 1.7
		"ride_door": GameState.toast.emit("At the door", "Wind in the face. Hold the bar."); main.player._emote = "look"
		"exit": GameState.toast.emit("It is moving", "Wait until it stops at %s." % to_name)
func sit(q: Array) -> void:
	var L: Life = main.life; sat = true; log_.append("sat"); L.busy = {"ride": true, "act": "", "sit": 1.0, "left": INF, "at": L.room.position + q[0] + Vector3.UP * 0.02, "yaw": q[1], "back": main.player.global_position, "back_yaw": q[1]}; L._hold_player(); main.cam.yaw = q[1] + PI + (0.9 if q[0].x < 0 else -0.9) * 0.6; main.cam.pitch = -0.10; main.cam._want = 1.45; main.cam._height = 1.25; main.cam.snap(); _said = 0.0
func neighbour() -> void: var L: Life = main.life; var q: String = FELLOW[randi() % FELLOW.size()]; main.hud.set_dialogue("The person beside you", q); Voice.say(q, 99 + randi() % 9, randf() < 0.5, 1.0, true); log_.append("neighbour"); get_tree().create_timer(4.0, false).timeout.connect(func(): if not L.asking() and not main.partner: main.hud.set_dialogue("", ""))
func seated() -> void:
	if kind == "metro": metro.seated(); return
	var L: Life = main.life; var left := length - t
	if L.busy.has("berth"): main.hud.say_prompt("[E]  Sleep until %s        [F]  Get up" % to_name); if GameInput.just("interact"): GameState.energy = minf(1, GameState.energy + 0.6); GameState.health = minf(100, GameState.health + 30); log_.append("slept"); L._blink(); t = maxf(t, length - 3.0)
	else: main.hud.say_prompt("%s in %d s        [E]  Talk to the neighbour   [Q]  Skip to the end   [F]  Stand up" % [to_name, maxi(0, int(left))]); if GameInput.just("interact"): neighbour()
	if GameInput.just("dodge_left") and checked: t = maxf(t, length - 3.0)
	if GameInput.just("vehicle") or GameInput.just("jump"): sat = false; L.busy.left = 0.0
