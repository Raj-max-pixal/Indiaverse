class_name Play extends CanvasLayer
## Everything you can do for fun or fitness, as one small timing game: a needle runs over a bar, press E in the green part.
## Also the menu card of eating places, eating what you hold, and the tools from your bag.
const GAMES := {
	"gym_run": {"n": "Running belt", "act": "run", "of": 6, "speed": 1.3, "fit": 0.03, "tired": 0.05, "good": "Keep the rhythm!", "bad": "You nearly stepped off."},
	"gym_lift": {"n": "Weights", "act": "lift", "hold": "dumbbell", "of": 6, "speed": 1.0, "fit": 0.05, "tired": 0.06, "good": "Up! Clean lift.", "bad": "Half a lift. Straight back!"},
	"gym_push": {"n": "Push-ups", "act": "pushup", "of": 8, "speed": 1.2, "fit": 0.04, "tired": 0.05, "good": "One more!", "bad": "Knees on the mat."},
	"pool": {"n": "Pool", "act": "sweep", "hold": "lathi", "of": 7, "speed": 1.5, "price": 40, "win": 100, "good": "In the pocket.", "bad": "The cushion says no."},
	"golf": {"n": "Mini golf", "act": "sweep", "hold": "rod", "of": 3, "speed": 1.7, "price": 60, "win": 150, "good": "It rolls... and drops!", "bad": "Round the edge and out."},
	"carrom": {"n": "Carrom", "act": "kneel", "of": 6, "speed": 1.4, "price": 10, "win": 30, "good": "Pocketed. Cover it!", "bad": "Foul, the striker went in."},
	"dance": {"n": "Dancing", "act": "dance", "of": 8, "speed": 1.6, "fit": 0.015, "tired": 0.03, "good": "The floor makes space for you.", "bad": "Sorry, was that your foot?"},
	"sing": {"n": "On the stage", "act": "mic", "hold": "mic", "of": 6, "speed": 1.3, "win": 200, "good": "They sing with you!", "bad": "Off the note."},
	"air": {"n": "On air", "act": "talk", "of": 6, "speed": 1.0, "win": 420, "radio": true, "good": "Smooth link into the song.", "bad": "Dead air. One second feels like ten."},
	"fish": {"n": "Fishing", "act": "cast", "hold": "rodline", "of": 4, "speed": 0.8, "good": "A bite! Pull!", "bad": "It took the bait and went."},
	"cricket": {"n": "Street cricket", "act": "batting", "hold": "bat", "of": 6, "speed": 1.9, "fit": 0.01, "tired": 0.03, "win": 120, "good": "SIX! Into the coconut trees!", "bad": "Bowled! They are all shouting."},
	"football": {"n": "Penalty kicks", "act": "", "of": 5, "speed": 1.8, "fit": 0.01, "tired": 0.03, "win": 100, "good": "Goal!", "bad": "Over the bar, over the wall."},
	"concert": {"n": "In the crowd", "act": "clap", "of": 6, "speed": 1.4, "good": "The whole crowd claps with you.", "bad": "You clapped alone."},
	"plough": {"n": "Work in the field", "act": "sweep", "hold": "rod", "of": 5, "speed": 1.0, "fit": 0.02, "tired": 0.06, "good": "A straight row.", "bad": "That row walks like a snake."},
	"milk": {"n": "Milking", "act": "kneel", "of": 5, "speed": 1.1, "good": "It rings in the bucket.", "bad": "She moved. Slowly, slowly."},
	"code": {"n": "Fixing the bug", "act": "type", "of": 6, "speed": 1.5, "win": 0, "good": "Test passes.", "bad": "It works on your machine only."},
	"spark": {"n": "The old engine", "act": "kneel", "of": 5, "speed": 1.6, "good": "A cough. Nearly.", "bad": "Nothing. Only the crickets."},
	"stir": {"n": "At the stove", "act": "sweep", "hold": "rod", "of": 5, "speed": 1.2, "good": "It smells right.", "bad": "Too long. A little burnt."},
	"drums": {"n": "Procession drum", "act": "drum", "of": 8, "speed": 1.7, "win": 80, "good": "Dhum dhaka dhum!", "bad": "The others turned to look."},
	"kabaddi": {"n": "The raid", "act": "ready", "of": 5, "speed": 1.7, "fit": 0.02, "tired": 0.05, "good": "Touched! Kabaddi, kabaddi...", "bad": "Somebody has your ankle. Pull!"},
	"kites": {"n": "Kite fight", "act": "lookup", "of": 5, "speed": 1.5, "good": "Cut! It sails away over the roofs.", "bad": "Too much string. It hangs."},
	"balloon": {"n": "Balloon shooting", "act": "point", "hold": "rifle", "of": 6, "speed": 1.7, "price": 30, "good": "Pop!", "bad": "A hole in the sea breeze."},
	"rings": {"n": "Ring toss", "act": "bowl", "of": 5, "speed": 1.6, "price": 20, "good": "It turns, it falls... over the bottle!", "bad": "It rolls away on the sand."},
	"bull": {"n": "Hold the hump", "act": "hang", "of": 3, "speed": 2.2, "fit": 0.02, "tired": 0.06, "good": "It jumps, and you are still there!", "bad": "You sit in the straw. It looks at you kindly."},
	"row": {"n": "Snake boat", "act": "hands", "hold": "rod", "of": 12, "speed": 1.8, "fit": 0.03, "tired": 0.07, "good": "Thi thi thara, thi thi thai!", "bad": "Your oar hits the one in front."},
	"rope": {"n": "Pull the temple car", "act": "haul", "of": 8, "speed": 1.5, "fit": 0.02, "tired": 0.05, "good": "Ho! It rolls!", "bad": "You pulled when nobody else did."},
	"hoops": {"n": "Free throws", "act": "ready", "of": 5, "speed": 1.6, "fit": 0.01, "tired": 0.03, "win": 90, "good": "Nothing but net!", "bad": "Off the rim."},
	"safe": {"n": "The old safe", "act": "kneel", "of": 4, "speed": 2.1, "good": "Click.", "bad": "Nothing. Again."},
}
var main: Node
var on := false
var id := ""
var got := 0
var turn := 0
var needle := 0.0
var zone := Vector2(0.4, 0.6)
var _dir := 1.0
var _done := Callable()
var _c := Control.new()
var _flash_ := 0.0
var _ok := false
var _wait := 0.0
var _at := Vector3.ZERO
func _ready() -> void: layer = 4; add_child(_c); _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _c.draw.connect(_draw); _c.hide()
## Starts an activity. q is the spot in a room (its place and direction), done gets the share of good rounds, 0 to 1.
func begin(k: String, q := [], done := Callable()) -> void:
	if on or not GAMES.has(k): return
	var G: Dictionary = GAMES[k]; var L: Life = main.life
	if G.has("tired") and GameState.energy < 0.08: GameState.toast.emit("Too tired", "Eat and sleep first."); return
	if G.has("price") and not L.pay(G.price, G.n): return
	if k == "air" and GameState.more.get("aired", -1) == GameState.day: GameState.toast.emit("Your show is over", "Come back tomorrow at the same time."); return
	on = true; id = k; got = 0; turn = 0; _done = done; _wait = 0.6; needle = 0.0; _next(); var P: Player = main.player
	if q.size() > 4 and L.room: P.global_position = L.room.position + q[0] + Vector3.UP * 0.02; P.heading = q[4]
	L.busy = {"act": G.act if G.act != "run" else "", "left": INF, "at": P.global_position, "yaw": P.heading, "line": " ", "play": true}; L._hold_player(); P.rig.hold(G.get("hold", "")); _c.show(); main.hud.set_prompt("")
	if G.get("radio", false): GameState.more["aired"] = GameState.day; main.hud.set_dialogue("You, on air", "Vanakkam %s! You are listening to %s, and it is %s." % [World.P.head.name, Life.title(L.room.f) if L.room else "the radio", Brain.clock_word(floorf(GameState.hour))])
func _next() -> void: var w := maxf(0.10, 0.24 - 0.012 * turn); var a := randf_range(0.12, 0.88 - w); zone = Vector2(a, a + w)
func stop() -> void:
	if not on: return
	on = false; _c.hide(); main.player.rig.hold(""); main.hud.set_dialogue("", ""); main.life._stop_busy()
func tick() -> void:
	main.hud.say_prompt("[E]  now, in the green        [F]  Stop"); var G: Dictionary = GAMES[id]
	if id == "gym_run": main.player.rig.speed = 3.2
	if GameInput.just("vehicle"): stop(); return
	if _wait <= 0 and (GameInput.just("interact") or GameInput.just("jump") or GameInput.just("punch")): hit(needle)
func hit(x: float) -> void:
	var G: Dictionary = GAMES[id]; _ok = x >= zone.x and x <= zone.y; _flash_ = 0.9; _wait = 0.75; turn += 1; if _ok: got += 1
	Sfx.play({"cricket": "bat", "football": "ball", "pool": "ball", "drums": "hit"}.get(id, "coin") if _ok else "fail", -8, 1.0 + 0.05 * got); if id in ["cricket", "football", "concert", "sing"] and _ok: Sfx.play("cheer", -10)
	if id == "football": main.player.rig.kick()
	if id == "hoops": main.around.shot(_ok)
	if id == "row": main.customs.stroke(_ok)
	main.hud.set_dialogue(G.n, G.good if _ok else G.bad)
	if turn >= int(G.of): _finish()
	else: _next()
func _finish() -> void:
	var G: Dictionary = GAMES[id]; var share := float(got) / int(G.of); var k := id; var L: Life = main.life; var f := _done; stop(); GameState.count("play")
	if G.has("tired"): GameState.energy = maxf(0, GameState.energy - G.tired); GameState.hunger = minf(1, GameState.hunger + G.tired * 0.5)
	if G.has("fit"): main.body.train(G.fit * share)
	var win := int(int(G.get("win", 0)) * share) if share >= 0.5 else 0; if win > 0: GameState.coins += win; L.note(G.n, win)
	if not f.is_valid(): GameState.toast.emit("%s: %d of %d" % [G.n, got, int(G.of)], ("You get ₹%d." % win) if win > 0 else ("You feel stronger." if G.has("fit") and share > 0.4 else ("Good fun." if share >= 0.5 else "Next time.")))
	if k == "air": L.skip(1.5)
	if f.is_valid(): f.call(share)
func _process(dt: float) -> void:
	_flash_ = maxf(0, _flash_ - dt); if not on: return
	_wait -= dt; if _wait <= 0: needle += _dir * dt * float(GAMES[id].speed) * 0.75; if needle > 1: needle = 1; _dir = -1
	if needle < 0: needle = 0; _dir = 1
	_c.queue_redraw()
func _draw() -> void:
	if not on: return
	var S := _c.size; var w := minf(560.0, S.x * 0.6); var o := Vector2((S.x - w) / 2, S.y * 0.66); var F := Style.font(true, 800); var G: Dictionary = GAMES[id]
	_c.draw_style_box(Style.box(Color(Style.INK, 0.85), 8, 0), Rect2(o - Vector2(16, 42), Vector2(w + 32, 88))); _c.draw_string(F, o - Vector2(0, 14), G.n, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.MARI); for i in int(G.of): _c.draw_circle(o + Vector2(w - 10 - i * 20, -22), 6, Style.TEAL.lightened(0.3) if int(G.of) - 1 - i < got else Color(Style.CREAM, 0.2))
	_c.draw_style_box(Style.box(Style.PLUM, 4, 0), Rect2(o, Vector2(w, 24))); _c.draw_rect(Rect2(o + Vector2(zone.x * w, 0), Vector2((zone.y - zone.x) * w, 24)), Color(0.25, 0.72, 0.36) if _flash_ < 0.5 else (Color(0.6, 1.0, 0.5) if _ok else Style.VERM)); _c.draw_rect(Rect2(o + Vector2(needle * w - 3, -6), Vector2(6, 36)), Style.CREAM)

# --- eating places ------------------------------------------------------------------------------
const WHEN := {"tiffin": [5, 12, "Breakfast and tiffin"], "rice": [11, 16, "Meals"], "curry": [11, 24, "Roti, parotta and curry"], "street": [15, 24, "Chaat and snacks"], "sweet": [0, 24, "Sweets"], "drink": [0, 24, "Tea, coffee and drinks"]}
func menu_card(f: Dictionary) -> void:
	var L: Life = main.life; var o := []; var kinds: Array = WHEN.keys() if f.t in ["food", "hotel"] else (["street", "sweet", "drink"] if f.t != "mall" else ["street", "rice", "sweet", "drink"])
	for k in kinds: o.append([WHEN[k][2] + ("" if GameState.hour >= WHEN[k][0] and GameState.hour < WHEN[k][1] else "  (from the morning)" if k == "tiffin" else ""), dishes.bind(f, k)])
	if f.t == "hotel" and L.has_method("_hotel"): o.append(["A room for the night", L._hotel.bind(f)])
	if L.job_here(f.t).size() > 0: o.append(["Ask for work", L._job_menu.bind(f)])
	L._list(Life.title(f), "Come, sit! What will you have?" if f.t != "hotel" else "Welcome. A table, or a room?", o)
func dishes(f: Dictionary, k: String) -> void:
	var st: String = World.P.head.state; var q: Array = GoodsMore.FOOD.filter(func(x): return x[4] == k); q.sort_custom(func(a, b): return _near(a, st) > _near(b, st)); main.life._list(WHEN[k][2], "From %s first. All of it hot." % st, q.map(func(x): return ["%s · ₹%d" % [x[1], x[2]], _where.bind(f, x)]))
static func _near(x: Array, st: String) -> int: return 3 if x[5] == st else (2 if x[5] in ["South", "Coast"] and st in ["Tamil Nadu", "Kerala", "Karnataka", "Andhra Pradesh", "Telangana", "Puducherry", "Goa"] else 0)
var served := ""
## Every place asks it.
func _where(f: Dictionary, x: Array) -> void: main.life.ask(x[1], "Eat here or parcel?", [["Eat here · ₹%d" % x[2], order.bind(f, x)], ["Parcel, into my bag · ₹%d" % x[2], parcel.bind(x)], ["Something else", menu_card.bind(f)]])
func parcel(x: Array) -> void:
	if not main.life.pay(x[2], x[1]): return
	main.life.close(); Goods.give("f_" + str(x[0])); GameState.count("parcel"); GameState.toast.emit("Parcel: " + str(x[1]), "Packed in a banana leaf and newspaper. It is in your bag.")
func order(f: Dictionary, x: Array) -> void:
	var L: Life = main.life; if not L.pay(x[2], x[1]): return
	L.close(); served = x[1]; if main.culture.dining.serve(f, x, _served_.bind(x)): return
	var seat := []; if L.room: for s in L.room.spots: if s[1] == "sit": seat = s; break
	var act := "drink" if x[4] == "drink" else "eat"; main.player.rig.hold("glass" if act == "drink" else "plate")
	var done := func(): main.player.rig.hold(""); L.eat(x[3], 25 + 40 * x[3]); main.living.drink(maxf(GoodsNew.wets("f_" + str(x[0])), 0.25)); GameState.count("eat"); main.rate.after("food", Life.title(L.room.f) if L.room else "Food", "The waiter"); Seen.add("food", x[1]); _wash_after(act); GameState.toast.emit(x[1], ["Eaten to the last grain. They bring more sambar without asking.", "You lick your fingers. Nobody minds.", "The cook looks out from the kitchen and nods."][randi() % 3] if act == "eat" else "Hot, sweet, and gone in four sips.")
	if seat.size() > 0 and seat.size() > 3 and seat[3] is Array: L.busy = {"act": act, "sit": 1.0, "left": 7.0, "done": done, "at": L.room.position + seat[3][0], "yaw": seat[3][1], "line": x[1], "back": main.player.global_position}; L._hold_player()
	else: L._do(act, 5.0, done, Vector3.INF, INF, x[1])
func _served_(x: Array) -> void: main.living.heal(25 + 40 * x[3]); main.living.ate(); GameState.count("eat"); main.living.drink(maxf(GoodsNew.wets("f_" + str(x[0])), 0.25)); main.rate.after("food", Life.title(main.life.room.f) if main.life.room else "Food", "The waiter"); Seen.add("food", x[1]); GameState.toast.emit(x[1], ["Eaten to the last grain. They bring more sambar without asking.", "You lick your fingers. Nobody minds.", "The cook looks out from the kitchen and nods."][randi() % 3] if x[4] != "drink" else "Hot, sweet, and gone in four sips.")
func _wash_after(act: String) -> void: if act == "eat": Body.book().dirt = maxf(0, Body.book().dirt - 0.02)
## Eating or drinking what came out of the bag.
func bite(held: String, name_: String, line: String) -> void:
	if main.player.vehicle or not main.life.busy.is_empty(): GameState.toast.emit(name_, line); return
	main.player.rig.hold(held); main.life._do("drink" if held in ["glass", "bottle"] else "eat", 2.6, func(): main.player.rig.hold(""); GameState.toast.emit(name_, line), Vector3.INF, INF, name_); Dining.floor_(main)

# --- tools --------------------------------------------------------------------------------------
func use_tool(what: String) -> String:
	var P: Player = main.player; var p := P.global_position; var L: Life = main.life
	match what:
		"rodline": return fish()
		"tent": return main.outdoors.pitch()
		"brush":
			return main.living.brush()
		"soap": 
			if Sea.wade(p) > 0.4 or L.room and L.room.f.t in ["home", "hotel"]: L._do("splash", 4.0, func(): main.body.wash(); GameState.toast.emit("Clean", "You smell of sandal.")); return ""
			return "You need water: at home, a river or the sea."
		"umbrella": var up: bool = P.rig._held_n == "umbrella"; P.rig.hold("" if up else "umbrella"); return "Folded." if up else "Dry under it."
		"puncture":
			var v: Vehicle = main.garage.near(); if v == null: return "Stand beside a vehicle with a flat tyre."
			var S := Garage.state(v); if not S.tyres.any(func(t): return t <= 0): return "All tyres are good."
			S.tyres = [100.0, 100.0, 100.0, 100.0]; Goods.take("puncture"); return "Patched and pumped up."
		"seeds", "feed": return main.fair.use(what)
		"licence": return "Arms licence no. %d. Carry it with you." % (4000 + GameState.day)
	return "Nothing to do with it here."
const CATCH := [["Sardines", 60], ["Mackerel", 110], ["Pomfret", 380], ["Seer fish", 620], ["Red snapper", 450], ["Tilapia", 90], ["An old sandal", 0], ["Squid", 240], ["Tiger prawns", 420]]
func fish() -> String:
	var P: Player = main.player; var p := P.global_position; var d := Vector3(sin(P.heading), 0, cos(P.heading)); var wet := false
	for r in [3.0, 6.0, 10.0, 14.0]: if Sea.height(p + d * r) - World.ground(p + d * r) > 0.3: wet = true
	if P.vehicle is Boat: wet = true
	if not wet: return "Face the water: the sea, a river, a harbour."
	if P.vehicle: P.leave_vehicle.call_deferred(); return "Stand up in the boat first."
	begin("fish", [], func(s: float): _landed(s)); return ""
func _landed(s: float) -> void:
	if s < 0.5: GameState.toast.emit("Nothing today", "The fish have a meeting somewhere else."); return
	var q: Array = CATCH[randi() % CATCH.size()]; if q[1] == 0: GameState.toast.emit(q[0], "Somebody lost it in 1998."); return
	var L: Array = GameState.more.get("fish", []); L.append([q[0], int(q[1] * (0.7 + s * 0.6))]); GameState.more["fish"] = L; GameState.count("fish"); GameState.toast.emit("You caught: " + q[0], "The fish market pays about ₹%d." % L[-1][1])
