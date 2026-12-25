class_name Deeds extends Node3D
## Small stories in the street, made of steps, and the respect a neighbourhood has for you.
## A step is one of: go (to a kind of place), back (to the person), pick (things on the ground), ask (a question with answers), work (kneel and do it), find (somebody waits there and walks behind you), rest.
## An answer has [words, points of respect, money, what is said]; -1 at the end of an answer means: think again. All people, places and events are invented.
const ALL := {
"medicine": ["Medicine in time", 160, "My father's tablets are finished and I cannot leave him alone. Would you go to %s?", ["pharmacy", "hospital"], [["go", "Fetch the tablets from %s", true], ["back", "Bring the tablets, quickly", 200]], "He is breathing easier already. Bless you."],
"family": ["Family at the roadside", 220, "Our car has stopped, with the children inside! It turns over but will not start. The tank is half full.", ["fuel", "electric", "access"], [["ask", "What could it be?", [["The horn", 0, 0, "The horn works. I tried it on you.", -1], ["The spark plugs", 2, 0, "The plugs! They are black like coal."], ["The seat covers", 0, 0, "Please. The children are listening.", -1]]], ["go", "Get new spark plugs at %s", true], ["back", "Bring the plugs to the family"], ["work", "You change the plugs", 5.0]], "It runs! Children, say thank you."],
"breakin": ["After the break-in", 240, "Somebody broke into the shop last night. Everything was thrown into the street. Will you help me collect it?", [], [["pick", "Collect the thrown boxes", "box", 5, 26.0], ["work", "You put the shelf up again", 5.0], ["ask", "My nephew says he saw who it was. Should we talk to them, or call the police?", [["Talk to them first", 6, 0, "They are a boy with hungry sisters. They will work here on Sundays now."], ["Call the police", 3, 60, "The officer wrote it all down. Four pages."], ["Leave it. A new lock is enough", 1, 0, "Perhaps. I will buy two."]]]], "The shop is open again. Take a cold drink."],
"moving": ["A new house", 230, "We are moving house today and the helpers did not come! Three boxes, only to %s.", ["grocery", "food", "clothes", "bank"], [["go", "Carry the first box to %s", true], ["back", "Go back for the second box"], ["go", "Carry the second box to %s", true], ["ask", "This box has my grandmother's pots. How do we carry it?", [["Throw it, I will catch", 0, 0, "Over my dead body.", -1], ["Slowly, one hand below", 2, 0, "Just like she did."]]]], "First milk on the new stove, and you get the first cup."],
"tourist": ["The lost tourist", 170, "Hello! My phone is dead and my group left without me. They wait near %s. Can you walk with me?", ["hotel", "cinema", "mall", "rail", "bus", "food", "market"], [["lead", "Walk with them to %s", "man_shirt"], ["ask", "Should I pay the auto driver what he asks?", [["Always ask for the meter", 3, 0, "Meter. M-e-t-e-r. Thank you!"], ["Pay whatever he says", 0, 0, "Then I will be poor by Friday."]]]], "There they are! You saved my holiday."],
"child": ["The lost child", 260, "My little one let go of my hand in the crowd! Please, look near %s. A small child in a yellow shirt.", ["clothes", "food", "bakery", "grocery", "bank", "school"], [["find", "Look for the child near %s", "kid"], ["ask", "I want my mother! Who are you?", [["I am a friend. Your mother is looking for you", 3, 0, "Do you know the way? Go slowly."], ["Come with me at once!", 0, 0, "No! Mother says I must not go with shouting people.", -1]]], ["back", "Bring the child home, not too fast"]], "Never again let go of my hand! Oh, come here. Thank you, thank you."],
"elder": ["Slowly to the hospital", 180, "My knees are finished, child, and the doctor sits only until noon. Will you walk with me to %s? Slowly.", ["hospital", "pharmacy"], [["lead", "Walk slowly with grandmother to %s", "woman_elder"], ["ask", "So many steps! What do we do?", [["Take my arm, one step, then rest", 4, 0, "One. Rest. Two. You have a good arm."], ["I will carry you", 1, 0, "Carry me? I carried six children. Give me your arm!", -1], ["You go up, I wait here", -2, 0, "Hm. Then I count the steps alone."]]]], "The doctor says I will bury them all. Take this, buy something sweet."],
"dog": ["Mani is gone", 150, "My dog Mani ran away from the firecrackers. Brown, one white paw. Perhaps near %s?", ["food", "bakery", "grocery", "clothes"], [["find", "Look for Mani near %s", "dog"], ["back", "Mani follows you. Go back slowly"]], "Mani! You bad, bad, good dog."],
"phone": ["The ringing phone", 120, "Listen, a phone rings somewhere here in the dust! I have no time. Will you find it?", [], [["pick", "Look for the ringing phone", "wallet", 1, 24.0], ["ask", "The caller says: that is my phone! It has all photos of my wedding.", [["I will bring it to you", 7, 0, "I am at the corner in five minutes. You are an angel."], ["It has cost me time. 200 rupees", -4, 200, "Fine. Take it. Shame on you."], ["Switch it off and keep it", -12, 900, "The screen goes dark. You feel eyes on your back."]]]], "The phone is where it belongs, or where you put it."],
"blood": ["Blood wanted", 100, "They need blood for an operation at %s, and there is not enough. Are you a grown-up in good health?", ["hospital"], [["go", "Go to %s and give blood"], ["rest", "You give blood", 6.0]], "Drink something sweet. Somebody goes home tomorrow because of you."],
"litter": ["A clean street", 180, "Look at this street! If one begins, others follow. Shall we?", [], [["pick", "Pick up what others dropped", "page", 8, 30.0], ["ask", "And how do we keep it clean?", [["Two bins, wet and dry", 5, 0, "Green and blue. I will paint them myself."], ["A sign with a fine of 500 rupees", 3, 0, "Fear also cleans."], ["It gets dirty again anyway", -1, 0, "With that thinking, yes."]]]], "Look at it now. Even the crows are surprised."],
"festival": ["Lights for the street", 210, "The street festival is tomorrow and half the flowers are missing! Could you get them from %s?", ["flower", "market", "gift", "grocery"], [["go", "Get the flowers from %s", true], ["back", "Bring the flowers"], ["work", "You tie the garlands", 5.0], ["ask", "And which music shall we play?", [["Old songs, so that the grandparents dance", 4, 0, "They will dance us all into the ground."], ["Drums, loud", 3, 0, "Then warn the dogs."], ["Whatever is cheapest", 1, 40, "My cousin sings for free. Sadly."]]]], "Come tomorrow. The first sweet is yours."],
"bell": ["The bell without a hand", 420, "You look curious. The old bell rings at night, and nobody pulls the rope. My grandfather wrote something about it. Ask at %s.", ["books", "library", "school", "college"], [["go", "Ask about the bell at %s"], ["ask", "The book says: when the river was angry, it rang for the guards of the water. What moved it?", [["A ghost", 0, 0, "The page has drawings of wheels, not of ghosts.", -1], ["Water under the floor, on a wheel", 4, 0, "A water wheel! A flood alarm, three hundred years old."]]], ["pick", "Find the three parts of the wheel", "book", 3, 40.0], ["back", "Tell them what you found"], ["ask", "It rang because the water is rising again. What shall we do with this?", [["Tell the whole town", 10, 0, "The drains are cleaned before the rain. The bell gets a guard and a garland."], ["Sell the story to a newspaper", -2, 700, "Front page. Now visitors stand in line, and the water still rises."], ["Keep it our secret", 1, 0, "Then you and I will listen at night."]]]], "A story older than the street, and you ended it."],
"treasure": ["Four lines on palm leaf", 650, "I bought an old box, and in it was a riddle: 'I hold other people's gold and never spend it.' You are quick. Will you hunt with me?", ["bank", "atm", "jewel"], [["go", "First line: 'I hold other people's gold'. Try %s"], ["go2", "Second line: 'I am full of voices, yet all must be silent.' Try %s", ["library", "books", "school", "cinema"]], ["go2", "Third line: 'They come in lying and go out walking.' Try %s", ["hospital", "pharmacy"]], ["pick", "Last line: 'Count the stones from here.' Search the ground", "box", 1, 30.0], ["ask", "Old coins, and a letter: 'For the school of this street.'", [["Give it to the school", 12, 0, "A new roof before the rains. Your name is on a small plate."], ["Half and half", 3, 600, "Fair. The letter did not say you should walk for nothing."], ["Keep all of it", -10, 1500, "The coins are heavy. So is the letter."]]]], "The palm leaf is only a leaf now."],
"empty": ["The house with one light", 380, "Nobody has lived in that house for years, but a light burns there every night. I am too old to look. Start at %s, they sold the lamp oil.", ["grocery", "electric", "market", "food"], [["go", "Ask who buys the lamp oil at %s"], ["ask", "A quiet person in a grey shawl, every Friday. Always pays with small coins. Should I tell you where they went?", [["Please. I only want to help", 3, 0, "Behind the last wall. Be kind."], ["Tell me or there is trouble", -2, 0, "Hm. Behind the last wall. You did not hear it from me."]]], ["pick", "Look behind the walls for a sign", "page", 2, 34.0], ["ask", "The pages are letters to a brother who left forty years ago. The writer waits with a lamp so that he finds the house.", [["Search for the brother on the phone", 9, 0, "He answers. He is crying. He takes the night train."], ["Leave them their light", 4, 0, "You put the pages back, and a bottle of oil."], ["Tell the owner of the land", -6, 500, "The house is locked now. The window is dark."]]]], "Some lights are for one person only."]}
const FIRST := ["medicine", "elder", "child", "dog", "family", "litter", "phone", "tourist", "breakin", "moving", "festival", "blood", "bell", "treasure", "empty"]
var T: Tasks
var step := 0
var _f := {}                     # the place of the step
var _t := 0.0
var _it: Npc = null
var _hello := 20.0
var mate: Mate = null
func setup(t: Tasks) -> void: T = t
static func title(k: String) -> String: return ALL[k][0]
## Which story comes next: those not yet told come first.
static func next_kind() -> String:
	var D: Dictionary = GameState.more.get_or_add("deeds", {}); var best := ""; var n := 999; for k in FIRST: if int(D.get(k, 0)) < n: n = int(D.get(k, 0)); best = k
	return best
func words(k: String) -> Array:      # [what is said, the place]; an empty place where one is needed: this story does not fit here
	var q: Array = ALL[k]; var f := {}; if not q[3].is_empty(): f = T._shop(45, 520, q[3]); if f.is_empty(): f = T._shop(20, 900, q[3])
	if not q[3].is_empty() and f.is_empty(): return []
	return [q[2] % Life.title(f) if q[2].contains("%s") else q[2], f]
func begin(k: String, n: Npc, f: Dictionary) -> void:
	T.job = {"k": "deed", "id": k, "who": n.brain, "n": n, "f": f, "home": n.global_position, "pay": ALL[k][1], "title": ALL[k][0], "left": -1.0, "respect": 4}; _f = f; step = -1; n._t = 400.0; n.state = "stand"; n.rig.act = ""; T._sign.hide(); T.main.missions._beam.hide(); T.main.missions._clear(); _next()
func now() -> Array: var L: Array = ALL[T.job.id][4]; return L[step] if step < L.size() else []
func stop() -> void: if is_instance_valid(mate): mate.queue_free()
func _next() -> void:
	step += 1; _t = 0.0; var q := now(); var P := T.player; P.carrying = false; if q.is_empty(): _done(); return
	match q[0]:
		"go", "go2", "lead", "find":
			if q[0] == "go2":
				var g := T._shop(30, 700, q[2]); if g.is_empty(): g = T._shop(5, 1500, q[2])
				if g.is_empty(): _next(); return
				_f = g
			var to := Life.front(_f, 1.4); T._point(to); T.main.way = World.P.route(P.global_position, to); T._say(q[1] % Life.title(_f)); if q[0] == "go" and q.size() > 2: P.carrying = false
			if q[0] == "lead": var n := T._body(); mate = Mate.make(P, n.brain.look if n else q[2], n.rig.tints if n else {}, 1.0); add_child(mate); mate.put(n.global_position if n else P.global_position); if n: n.rig.hide()
			if q[0] == "find": mate = Mate.make(P, q[2], {}, 0.62); add_child(mate); mate.waits = true; mate.put(Life.front(_f, 2.6))
		"back": T._point(T.job.home); T.main.way = World.P.route(P.global_position, T.job.home); T._say(q[1]); P.carrying = step > 0 and ALL[T.job.id][4][step - 1].size() > 2 and ALL[T.job.id][4][step - 1][0] == "go"; if q.size() > 2: T.job.left = float(q[2]) + T._gap(T.job.home) / 2.6
		"pick": T.main.missions.scatter(q[2], P.global_position, int(q[3]), q[4]); T._beam.hide(); T.main.way = PackedVector3Array(); T._say(q[1])
		"ask": _ask(q)
		"work", "rest": T._beam.hide(); T._say(q[1]); P._emote = "kneel" if q[0] == "work" else ""; Sfx.play("click", -8)
func _ask(q: Array) -> void:
	var L: Life = T.main.life; var o := []
	for a in q[2]: o.append([a[0], func(): L.close(); _answered(a)])
	L.ask(T.job.title, q[1], o)
func _answered(a: Array) -> void:
	GameState.toast.emit(T.job.title, a[3]); if a.size() > 4: get_tree().create_timer(1.6, false).timeout.connect(func(): if T.busy() and T.job.k == "deed" and now().size() > 0 and now()[0] == "ask": _ask(now())); return
	T.job.respect += int(a[1]); T.job.pay += int(a[2]); if int(a[1]) < 0: T.job["bad"] = true
	_next()
func tick(dt: float) -> void:
	var q := now(); if q.is_empty(): return
	var P := T.player; var M: Missions = T.main.missions; var n := T._body(); if n: n._t = 60.0; n.state = "stand" if n.state != "down" else n.state
	match q[0]:
		"go", "go2": if T._gap(T.job.to) < 3.2 and P.vehicle == null: Sfx.play("objective", -8); _next()
		"lead": if T._gap(T.job.to) < 3.6 and P.vehicle == null and mate.near(): Sfx.play("objective", -8); _next()
		"find": if mate.global_position.distance_to(P.global_position) < 2.6 and P.vehicle == null: mate.waits = false; Sfx.play("objective", -8); _next()
		"back":
			if n: T._point(n.global_position)
			if T._gap(T.job.to) < 2.8 and P.vehicle == null and (not is_instance_valid(mate) or mate.near()): _next()
		"pick":
			if M._picked(): T._say("%s    %d left" % [q[1], M.items.size()])
			if M.items.is_empty(): _next()
		"ask": if not T.main.life.asking() and _t == 0.0: _t = 1.0
		"work", "rest":
			_t += dt; if q[0] == "work" and P._emote != "kneel" and _t < q[2]: P._emote = "kneel"
			T._say("%s   %d%%" % [q[1], mini(100, int(_t / q[2] * 100))]); if P.velocity.length() > 1.0 and q[0] == "work": _t = maxf(0.0, _t - dt * 3)
			if _t >= q[2]: P._emote = ""; if q[0] == "rest": GameState.health = maxf(20.0, GameState.health - 15.0)
			if _t >= q[2]: _next()
func _done() -> void:
	var k: String = T.job.id; var D: Dictionary = GameState.more.get_or_add("deeds", {}); D[k] = int(D.get(k, 0)) + 1; var r := int(T.job.respect); add(r); var n := T._body(); if n: n.rig.show(); n._t = 0.0
	stop(); T._end(true, ALL[k][5] + ("" if r > 0 else "  People will talk about this."))

# --- respect -------------------------------------------------------------------------------
## -100 to 100 for each town. Good deeds raise it, hurting people lowers it, time brings it slowly back to the middle.
static func respect() -> int: return int(GameState.more.get("respect", {}).get(World.P.id if World.P else "", 0))
static func add(n: int) -> void:
	if not World.P or n == 0: return
	var R: Dictionary = GameState.more.get_or_add("respect", {}); var a := int(R.get(World.P.id, 0)); R[World.P.id] = clampi(a + n, -100, 100); var w := word(a); if word(R[World.P.id]) != w: GameState.toast.emit("In this town you are now: " + word(R[World.P.id]), "")
static func word(n: int) -> String: return "a legend" if n >= 80 else ("honoured" if n >= 50 else ("liked" if n >= 20 else ("nobody special" if n > -20 else ("disliked" if n > -50 else "feared"))))
static func new_day() -> void: var R: Dictionary = GameState.more.get("respect", {}); for k in R: R[k] = int(R[k]) - signi(int(R[k]))
const WARM := ["There goes the one who helps!", "Namaste! My mother told me about you.", "Tea is on me next time!", "People like you keep this street alive."]
const COLD := ["That is the one. Do not look.", "Children, come inside.", "I know what you did.", "Not in our street."]
func greet(dt: float) -> void:
	_hello -= dt; if _hello > 0 or not T._calm(): return
	_hello = randf_range(16.0, 34.0); var r := respect(); if absi(r) < 20: return
	for n in T.main.traffic.people:
		if not is_instance_valid(n) or n.named != "" or not n.state in ["act", "go", "commute"] or T._gap(n.global_position) > 6.5 or T._gap(n.global_position) < 1.2: continue
		if r > 0:
			n.rig.act = "greet"; n.bark(WARM[randi() % WARM.size()]); var G: Dictionary = GameState.more; if r >= 40 and int(G.get("flower_day", -1)) != GameState.day: G["flower_day"] = GameState.day; Goods.give("jasmine"); GameState.toast.emit(n.brain.name, "gives you flowers. For what you did here.")
		else: n.bark(COLD[randi() % COLD.size()])
		return

## Somebody who walks in your steps: a child, a lost visitor, a dog. They use the way you walked yourself, so they never go through a wall.
class Mate extends Node3D:
	var P: Player
	var rig: CharacterRig = null
	var dog: Animal = null
	var waits := false
	var trail := PackedVector3Array()
	var v := 0.0
	static func make(p: Player, k: String, tints: Dictionary, size: float) -> Mate:
		var m := Mate.new(); m.P = p
		if k == "dog": m.dog = Animal.make("dog", 1); m.add_child(m.dog)
		else:
			m.rig = CharacterRig.make("man_shirt" if k == "kid" else k, tints if k != "kid" else {"skin": Npc.SKINS[1], "top": Color(0.95, 0.75, 0.08), "bottom": Color(0.15, 0.2, 0.45)}); m.add_child(m.rig); if k == "kid": Kin.small(m.rig, size)
		return m
	func put(p: Vector3) -> void: global_position = Vector3(p.x, World.ground(p + Vector3.UP) + 0.02, p.z); trail = PackedVector3Array()
	var ride: Vehicle = null
	func fig() -> Node3D: return rig if rig else dog
	## Gets in with you: nobody has to run behind a vehicle.
	func _aboard(w: Vehicle) -> void:
		ride = w; trail = PackedVector3Array(); v = 0.0; var small := dog != null or rig.scale.x < 0.9; Seats.put(w, fig(), small, dog != null); if rig and small and Seats.two(w): Seats.helmet(rig, true)
		Sfx.at("click", w.global_position, -8, 0.6)
	func _down() -> void:
		var at := P.global_position; if is_instance_valid(ride): at = ride.to_global(Vector3(ride.size.x / 2 + 0.7, 0, -0.4))
		ride = null; if not is_instance_valid(fig()): return
		Seats.off(fig(), self); if rig: rig.sit = 0.0; Seats.helmet(rig, false)
		put(at)
	func _exit_tree() -> void: if is_instance_valid(ride) and is_instance_valid(fig()) and fig().get_parent() == ride: fig().queue_free()
	func near() -> bool: return global_position.distance_to(P.global_position) < 9.0
	func _physics_process(dt: float) -> void:
		if ride:
			if not is_instance_valid(ride) or P.vehicle != ride: _down(); return
			if not is_instance_valid(fig()): return
			global_position = ride.global_position
			if rig: rig.sit = 1.0; rig.speed = 0.0; rig.animate(dt)
			else: dog.act = "sit"; dog.speed = 0.0; dog.wag = 1.0; dog.animate(dt)
			return
		var to := P.global_position; var d := global_position.distance_to(to); var want := 0.0
		if not waits and P.vehicle and Seats.open(P.vehicle) and d < 14.0 + P.vehicle.size.z / 2: _aboard(P.vehicle); return
		if waits: rotation.y = lerp_angle(rotation.y, atan2(to.x - global_position.x, to.z - global_position.z), 1 - exp(-3 * dt))
		else:
			if trail.is_empty() or trail[-1].distance_to(to) > 0.7: trail.append(to)
			if trail.size() > 220: put(to - Vector3(sin(P.heading), 0, cos(P.heading)) * 1.2); return
			if d > 1.7 and trail.size() > 0:
				want = clampf(d * 0.9, 1.2, 6.6); var q := trail[0]; var f := Vector3(q.x - global_position.x, 0, q.z - global_position.z)
				if f.length() < 0.35: trail.remove_at(0)
				else: rotation.y = lerp_angle(rotation.y, atan2(f.x, f.z), 1 - exp(-10 * dt)); global_position += f.normalized() * minf(f.length(), v * dt); global_position.y = lerpf(global_position.y, World.ground(global_position + Vector3.UP * 0.8) + 0.02, 1 - exp(-12 * dt))
		v = move_toward(v, want, 9 * dt)
		if rig: rig.speed = v / maxf(rig.scale.x, 0.4); rig.act = "wave" if waits and d > 3 else ""; rig.animate(dt)
		if dog: dog.speed = v; dog.act = "sit" if v < 0.1 else ""; dog.wag = 1.0; dog.animate(dt)
