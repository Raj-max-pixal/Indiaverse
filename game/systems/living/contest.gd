class_name Contest extends Node
## One competition a day, and what you do decides it: the photo is judged by what is in it, the hunt by the time you need.
## Five others take part. Their results are made in the morning, before you begin, and do not follow yours.
var main: Node
const DAYS := ["photo", "cook", "sports", "fishing", "dance", "gaming", "hunt", "regional"]
const INFO := {"photo": ["Photo competition", 50, 900, "One photo with the phone camera on today's subject."], "cook": ["Cooking competition", 80, 1100, "One dish, three decisions, and a steady hand."], "sports": ["College sports tournament", 30, 800, "Run, push-ups and penalty kicks."],
	"fishing": ["Fishing competition", 60, 900, "Four casts at any water. The heavier catch wins."], "dance": ["Street dance competition", 20, 700, "Two rounds in the open street."], "gaming": ["Games tournament", 100, 1500, "Three rounds; every opponent is better than the last."],
	"hunt": ["Treasure-hunt competition", 40, 1200, "Four clues across the streets, against the clock."], "regional": ["Regional sports meet", 0, 2500, "Archery, badminton and a run for your state."]}
const NAMES := ["Meena", "Farida", "Joseph", "Lakshmi", "Harpreet", "Arjun", "Nazeer", "Shanthi", "Bala", "Ritu"]
const SUBJECTS := [["a person", "npc"], ["a vehicle", "traffic"], ["an animal", "animal"], ["a famous building", "landmark"], ["the low sun of the evening or morning", "sun"], ["a crowd of four or more", "crowd"]]
const DISHES := [["Lemon rice", ["Mustard seeds first, into hot oil", "Lemon first, into hot oil", "Rice first, into cold oil"], ["Lemon juice after the flame is off", "Lemon juice at the highest flame", "No lemon"], ["Peanuts and curry leaves on top", "Sugar on top", "Coffee powder on top"]],
	["Sambar", ["Boil the dal until it is soft", "Fry the dal until it is black", "Leave the dal out"], ["Tamarind water with the vegetables", "Milk with the vegetables", "Ice with the vegetables"], ["Mustard and asafoetida at the end", "Jam at the end", "Nothing at the end"]],
	["Chapati", ["Let the dough rest for twenty minutes", "Cook the dough at once in water", "Put baking soda, half and half"], ["Roll thin and even", "Roll thick as a book", "Do not roll"], ["Hot pan, turn twice", "Cold pan, never turn", "Into the freezer"]]]
static func today() -> String: return DAYS[(GameState.day * 5 + 2) % DAYS.size()]
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("contest", {}); if int(B.get("day", -1)) != GameState.day: B["day"] = GameState.day; B["done"] = false; B["on"] = false; B["won"] = int(B.get("won", 0))
	GameState.more["contest"] = B; return B
static func subject() -> Array: return SUBJECTS[(GameState.day * 7) % SUBJECTS.size()]
## The others: name and points of 100.
static func rivals() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash([GameState.day, World.P.id, "contest"]); var o := []; var n := NAMES.duplicate(); for i in 5: var k := r.randi() % n.size(); o.append([n[k], r.randi_range(38, 84)]); n.remove_at(k)
	return o
func page() -> void:
	var k := today(); var I: Array = INFO[k]; var B := book(); var r := []
	if B.done: r.append({"n": "Finished for today", "d": "Your points: %d" % int(B.get("points", 0)), "head": true})
	elif B.on: r.append({"n": "You are in", "d": _doing(), "f": (func(): main.board.close()) if k in ["photo", "hunt"] else _play})
	else: r.append({"n": "Take part", "p": "₹%d" % I[1] if I[1] > 0 else "free", "d": I[3] + (" Today: %s." % subject()[0] if k == "photo" else ""), "f": enter})
	r.append({"n": "The others", "head": true}); for q in rivals(): r.append({"n": q[0], "d": "from %s" % World.P.head.name, "p": "%d points" % q[1] if B.done else ""})
	r.append({"n": "Prizes", "d": "First ₹%s, second ₹%s, third ₹%s" % [Store.money(I[2]), Store.money(I[2] / 2), Store.money(I[2] / 5)], "head": true})
	r.append({"n": "Tomorrow: " + INFO[DAYS[((GameState.day + 1) * 5 + 2) % DAYS.size()]][0], "head": true}); main.board.open(I[0], "One competition a day. You have won %d." % int(B.won), r)
func _doing() -> String: return "Take a photo of %s." % subject()[0] if today() == "photo" else (clue() if today() == "hunt" else "Touch to go on")
func enter() -> void:
	var k := today(); if not main.life.pay(INFO[k][1], INFO[k][0]): return
	var B := book(); B.on = true; GameState.count("contest"); main.board.close()
	if k == "photo": GameState.toast.emit("Photo competition", "Today: %s. Phone, Camera. The first photo counts." % subject()[0])
	elif k == "hunt": _hunt()
	else: _play()
func _play() -> void:
	main.board.close(); var S: Sport = main.sport; var P: Play = main.play
	match today():
		"cook": _cook(0, 0)
		"sports": P.begin("gym_run", [], func(a: float): P.begin.call_deferred("gym_push", [], func(b: float): P.begin.call_deferred("football", [], func(c: float): finish((a + b + c) / 3.0 * 100))))
		"fishing":
			var w: String = main.play.fish(); if w != "": GameState.toast.emit("Fishing competition", w); return
			main.play._done = func(s: float): finish(s * 92 + randf() * 8)
		"dance": P.begin("dance", [], func(a: float): P.begin.call_deferred("dance", [], func(b: float): finish((a + b) * 50)))
		"gaming": _round(0, 0.0)
		"regional": S.begin("archery", "Vetri", 0.5, func(a: float): if a < 0: finish(0) else: S.begin.call_deferred("badminton", "Sana", 0.5, func(b: float): if b < 0: finish(a * 30) else: P.begin.call_deferred("gym_run", [], func(c: float): finish(a * 32 + b * 32 + c * 36))))
func _round(i: int, sum: float) -> void:
	var g: String = ["carrom", "tabletennis", "pool"][i]; main.sport.begin(g, rivals()[i][0], 0.35 + 0.2 * i, func(r: float): _next_round(i, sum, r))
func _next_round(i: int, sum: float, r: float) -> void:
	if r < 0: finish(sum); return
	var s: float = sum + r * [28, 32, 40][i]; if i == 2 or r < 0.4: finish(s)
	else: GameState.toast.emit("Round %d won" % (i + 1), "The next one is better."); _round.call_deferred(i + 1, s)
func _cook(i: int, right: int) -> void:
	var D: Array = DISHES[GameState.day % DISHES.size()]; if i >= 3: main.play.begin("stir", [], func(s: float): finish(right * 22 + s * 34)); return
	var o: Array = D[i + 1].duplicate(); var good: String = o[0]; o.shuffle(); main.life.ask("The jury", "%s. Step %d of 3: what do you do?" % [D[0], i + 1], o.map(func(t): return [t, _cook.bind(i + 1, right + int(t == good))]))
# --- judging a photo ---------------------------------------------------------------------------
## Points for one photo, by what the camera really sees: subject in the picture, its size, its place, the light.
func judge() -> int:
	var C: Camera3D = main.get_viewport().get_camera_3d(); var k: String = subject()[1]; var L := []; var S := Vector2(main.get_viewport().get_visible_rect().size)
	match k:
		"npc", "crowd": for n in main.traffic.people: if is_instance_valid(n) and not n.dead: L.append([n.global_position + Vector3.UP, 1.7])
		"traffic": for q in main.get_tree().get_nodes_in_group("traffic"): if q is Node3D: L.append([q.global_position + Vector3.UP, 2.6])
		"animal": for q in main.find_children("*", "Animal", true, false): if q.is_visible_in_tree(): L.append([q.global_position + Vector3.UP * 0.5, 1.0])
		"landmark": for l in World.P.head.landmarks: L.append([Vector3(l.p[0], World.P.height(l.p[0], l.p[2]) + 8.0, l.p[2]), 22.0])
	if k == "traffic": for v in main.vehicles: if is_instance_valid(v): L.append([v.global_position + Vector3.UP, 2.6])
	if k == "sun": var h := GameState.hour; var low := maxf(0.0, 1.0 - minf(absf(h - 6.7), absf(h - 18.3)) / 1.6); return int(clampf(low, 0, 1) * 78 + 12)
	var best := 0.0; var seen := 0; var R := get_viewport().world_3d.direct_space_state
	for q in L:
		if C.is_position_behind(q[0]) or C.global_position.distance_to(q[0]) > (260.0 if k == "landmark" else 40.0): continue
		var p: Vector2 = C.unproject_position(q[0]) / S; if p.x < 0.02 or p.x > 0.98 or p.y < 0.02 or p.y > 0.98: continue
		if k != "landmark" and not R.intersect_ray(PhysicsRayQueryParameters3D.create(C.global_position, q[0], 1 | 16)).is_empty(): continue
		seen += 1; var size := rad_to_deg(2.0 * atan(q[1] / 2.0 / C.global_position.distance_to(q[0]))) / C.fov; var fill := clampf(size / 0.45, 0, 1) if size < 0.9 else 0.55; var third := 1.0 - clampf(minf(absf(p.x - 0.33), minf(absf(p.x - 0.67), absf(p.x - 0.5))) * 5.0, 0, 1); best = maxf(best, 0.62 * fill + 0.38 * third)
	if seen == 0: return 8
	if k == "crowd": return int(clampf(seen / 5.0, 0, 1) * 72 + best * 22)
	var light := clampf(1.0 - minf(absf(GameState.hour - 7.5), absf(GameState.hour - 17.5)) / 6.0, 0, 1); return int(30 + best * 54 + light * 14)
func photo_taken() -> void: if today() == "photo" and book().on and not book().done: finish(judge())
# --- the hunt -------------------------------------------------------------------------------------
var spots: Array = []; var at := 0; var clock := 0.0; var far := 0.0; var _tick := 0.0
func _hunt() -> void:
	spots = []; at = 0; clock = 0.0; var p: Vector3 = main.player.global_position; var c := p; far = 0.0; var F: Array = World.P.head.facilities.filter(func(f): return f.t != "home")
	for i in 4:
		var near := F.filter(func(f): var d := Vector2(f.p[0] - c.x, f.p[2] - c.z).length(); return d > 60 and d < 420 and not spots.any(func(s): return s[1] == f)); if near.is_empty(): break
		var f: Dictionary = near[randi() % near.size()]; var d := Life.front(f, 1.4); far += c.distance_to(d); spots.append([d, f]); c = d
	if spots.is_empty(): finish(50); return
	GameState.toast.emit("Clue 1 of %d" % spots.size(), clue())
const HINT := {"temple": "where the bell is louder than the traffic", "bank": "where money sleeps", "food": "where the plate is a leaf", "bakery": "where the morning smells of bread", "school": "where forty voices say the same table", "hospital": "where nobody wants a long stay", "police": "where even honest people walk slowly", "fuel": "where every vehicle drinks", "pharmacy": "under the green cross", "clothes": "where dolls wear the best dress", "grocery": "where rice stands in sacks", "bus": "where everybody waits and nobody knows how long", "market": "where the price begins at double", "hotel": "where the bed is not yours", "books": "where stories stand in rows", "cinema": "where it is night at noon"}
func clue() -> String:
	if at >= spots.size(): return ""
	var d: Vector3 = spots[at][0] - main.player.global_position; var w: String = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(roundi(atan2(d.x, -d.z) / (PI / 4)), 8)]; return "Look %s, about %d steps to the %s." % [HINT.get(spots[at][1].t, "at the door of \"%s\"" % Life.title(spots[at][1])), int(d.length() / 0.75 / 10) * 10, w]
func _process(dt: float) -> void:
	if spots.is_empty() or at >= spots.size() or main.state != main.PLAY: return
	clock += dt; _tick -= dt; if _tick > 0: return
	_tick = 0.3; if main.player.global_position.distance_to(spots[at][0]) > 6.0: return
	at += 1; Sfx.play("objective", -6); if at < spots.size(): GameState.toast.emit("Found! Clue %d of %d" % [at + 1, spots.size()], clue()); return
	var need := far * 1.35 / 4.2; spots = []; finish(clampf(100.0 - maxf(0.0, clock / need - 0.8) * 42.0, 10, 100))
# --- the result --------------------------------------------------------------------------------------
func finish(points: float) -> void:
	var B := book(); if B.done: return
	B.done = true; B.on = false; B["points"] = clampi(int(points), 0, 100); var T := rivals(); T.append(["You", B.points]); T.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[0] == "You"); var place := 0; for i in T.size(): if T[i][0] == "You": place = i
	var I: Array = INFO[today()]; var prize: int = [I[2], I[2] / 2, I[2] / 5, 0, 0, 0][place]; B["place"] = place + 1; if place == 0: B.won = int(B.won) + 1; GameState.count("contest_won"); Sfx.play("complete", -4); Sfx.play("cheer", -6)
	if prize > 0: main.dwell._paid(prize, I[0])
	var r := []; for i in T.size(): r.append({"n": "%d.  %s" % [i + 1, T[i][0]], "p": "%d points" % T[i][1], "c": Style.MARI if T[i][0] == "You" else Style.INK})
	r.append({"n": "Close", "f": func(): main.board.close()}); main.board.open.call_deferred("Result: " + I[0], ("First place! ₹%s" % Store.money(prize)) if place == 0 else ("Place %d of 6.%s" % [place + 1, "  ₹%s" % Store.money(prize) if prize > 0 else ""]), r)
