class_name Kin extends Node
## Your family: parents and a sister in another town, a partner, a wedding, children, birthdays and guests.
## The people at home are figures of the room with a day of their own. Children are never targets: nothing in the game can hurt them.
const PALS := [["Amma", "mother", "woman_elder", 5], ["Appa", "father", "man_veshti", 17], ["Nila", "sister", "woman_kurta", 23]]
const MONTH := 28                     # days until the same birthday comes again
const MEET := [["Anbu", "man_shirt", "nurse", "likes old songs"], ["Yazhini", "woman_kurta", "architect", "draws on every napkin"], ["Kavin", "man_formal", "teacher", "laughs before the joke ends"], ["Thenmozhi", "woman_sari", "baker", "wakes at four"], ["Imran", "man_tee", "photographer", "knows every tea stall"], ["Maria", "woman_tee", "vet", "brings home lost kittens"]]
const DATES := {"coffee": ["Coffee and cake", 180, 0.12, ["What did you want to be at ten years old?", "I told you: {0}.", ["Something that lets me sleep late", "Rich, only rich"]]], "film": ["A film together", 320, 0.14, ["Did you like it?", "The quiet scene by the river, yes", ["I looked at my phone", "I slept"]]], "beach": ["A walk in the evening", 0, 0.10, ["Shall we walk to the end?", "To the end, and back again", ["My shoes are new", "It is far"]]], "dinner": ["Dinner in a good place", 900, 0.18, ["What is important to you?", "That we can be honest with each other", ["The bill", "The parking"]]], "park": ["An hour in the park", 0, 0.10, ["What do you hear?", "Birds, children, and you", ["Traffic", "My stomach"]]], "ride": ["A long ride", 60, 0.15, ["Where does this road go?", "Does not matter, as long as you sit there", ["To the workshop, I think", "In circles"]]]}
const HALL := {"temple": ["Small, with family", 8000, 0.10], "hall": ["Marriage hall, 300 guests", 45000, 0.18], "grand": ["Three days, band and lights", 160000, 0.30]}
var main: Node
var _here: Array = []                # [person, id] of those in the room now
var _party := 0.0
var _hour := -1

static func book() -> Dictionary:
	var m: Dictionary = GameState.more.get("kin", {}); GameState.more["kin"] = m
	for q in [["love", {}], ["kids", []], ["mate", {}], ["seen", []], ["bday", 11]]: if not m.has(q[0]): m[q[0]] = q[1]
	return m
static func mate() -> Dictionary: return book().mate
static func wed() -> bool: return mate().get("wed", false)
static func love(n: String) -> float: return float(book().love.get(n, 0.6))
static func warm(n: String, d: float) -> void: book().love[n] = clampf(love(n) + d, 0, 1)
static func birthday(n: String) -> int:
	if n == "you": return int(book().bday)
	for q in PALS: if q[0] == n: return q[3]
	return absi(hash(n)) % MONTH
static func today() -> Array:      # whose birthday it is
	var o := []; var d := GameState.day % MONTH; for n in ["you"] + PALS.map(func(q): return q[0]) + ([mate().n] if mate().size() > 0 else []) + book().kids.map(func(k): return k.n): if birthday(n) == d: o.append(n)
	return o
## Children: a cradle for the first days, then small ones who go to school.
static func age(k: Dictionary) -> int: return maxi(0, GameState.day - int(k.day))
static func baby(k: Dictionary) -> bool: return age(k) < 6

# --- the page in the phone --------------------------------------------------------------
func page() -> void:
	var B := book(); var rows := []
	for n in today(): rows.append({"n": "Your birthday!" if n == "you" else "%s has a birthday today" % n, "c": Style.MARI, "d": "A cake, some guests, a song" if n == "you" else "Call or give something", "f": party_word if n == "you" else wish.bind(n)})
	rows.append({"head": true, "n": "Your people"})
	for q in PALS: rows.append({"n": "%s, your %s" % [q[0], q[1]], "p": _heart(q[0]), "d": "Birthday on day %d of the month" % (q[3] + 1), "f": call_.bind(q[0])})
	if mate().size() > 0: rows.append({"n": "%s, %s" % [mate().n, "married to you" if wed() else "you are seeing each other"], "p": _heart(mate().n), "d": "%s, %s" % [mate().job, mate().trait], "f": together})
	else: rows.append({"n": "Meet somebody", "d": "Friends of friends, or people you got to know in the street", "f": meet, "c": Style.TEAL})
	for k in B.kids: rows.append({"n": k.n, "p": _heart(k.n), "d": "%s. %s" % [Growth.stage(k).capitalize(), "Sleeps, mostly" if baby(k) else "Works as %s" % k.job if k.has("job") else "School from 8:30 to 15:30, marks %d of 10" % int(k.get("marks", 5))], "f": child_page.bind(k.n)})
	if wed(): rows.append({"n": "Talk about a child", "d": "By birth or by adoption", "f": plan_child})
	rows.append({"n": "Invite friends home", "d": "Snacks, music, two hours", "f": invite}); main.board.open("Family", "People who ask whether you have eaten.", rows)
static func _heart(n: String) -> String: return "♥".repeat(1 + int(love(n) * 4.0))
func call_(n: String) -> void:
	main.board.close(); var B := book(); var key := "%s%d" % [n, GameState.day]; var first: bool = not (key in B.seen); if first: B.seen.append(key); B.seen = B.seen.slice(-20); warm(n, 0.05)
	var t: String = {"Amma": ["Did you eat? What did you eat? That is not food.", "Your father sold the old scooter and is sad about it.", "Wear a dry shirt. I can hear that it is wet."], "Appa": ["Hm. All well? Good. Here is your mother.", "Do not buy land without asking me.", "I read about your city in the paper. Be careful."], "Nila": ["I passed! Don't tell them, I want to tell them.", "Send me money and I will send you gossip.", "When are you coming? The dog looks at the door."]}[n][GameState.day % 3]
	main.life.ask(n, t, [["Send ₹500 home", _send.bind(n)], ["Come and visit me!", visit.bind(n)], ["I will call tomorrow", main.life.close]])
func _send(n: String) -> void:
	if main.life.pay(500, "For " + n): warm(n, 0.10); GameState.toast.emit("Sent", "Three voice messages of thanks.")
	main.life.close()
func wish(n: String) -> void:
	main.board.close(); var g: Array = GameState.bag.keys().filter(func(id): return Goods.info(id).get("slot", "") == "gift" and Goods.count(id) > 0); var o := [["Sing on the phone", func(): warm(n, 0.08); Sfx.play("complete", -8); main.life.close(); GameState.toast.emit(n, "You remembered!")]]
	if g.size() > 0: o.append(["Give: " + Goods.info(g[0]).n, func(): Goods.take(g[0]); warm(n, 0.25); main.life.close(); GameState.toast.emit(n, "It is still wrapped and already loved.")])
	main.life.ask(n, "Today of all days!", o)
func visit(n: String) -> void: book()["guest"] = {"n": n, "day": GameState.day + 1}; main.life.close(); GameState.toast.emit(n, "Tomorrow evening, then. Buy vegetables.")

# --- getting to know, dating, wedding --------------------------------------------------------
## Somebody in the street who likes talking to you. Only grown-ups who are free.
func fond(b: Brain) -> void:
	if mate().size() > 0 or not Reply.can_flirt(b) or Reply.married(b): return
	book()["met"] = {"n": b.name, "look": b.look, "job": b.job, "trait": "met in the street"}; GameState.toast.emit(b.name + " gave you a number", "Phone, Family: ask for a coffee.")
func meet() -> void:
	var rows := []; var M: Array = MEET.duplicate(); if book().has("met"): var q: Dictionary = book().met; M.push_front([q.n, q.look, q.job, q.trait])
	for q in M: rows.append({"n": q[0], "d": "%s, %s" % [str(q[2]).capitalize(), q[3]], "f": begin.bind(q)})
	rows.append({"n": "Back", "f": page}); main.board.open("Meet somebody", "Everybody here is grown up, free, and said yes to one coffee.", rows)
func begin(q: Array) -> void: book()["mate"] = {"n": q[0], "look": q[1], "job": q[2], "trait": q[3], "wed": false, "since": GameState.day, "last": -1}; book().love[q[0]] = 0.25; Phone.msg(q[0], "Hi! Yes, coffee sounds good. You choose where."); together()
func together() -> void:
	var m := mate(); var rows := []
	for k in DATES: var d: Array = DATES[k]; var q := {"n": d[0], "p": "₹%d" % d[1] if d[1] > 0 else "free", "d": "Two hours together, told quickly", "f": date.bind(k)}; _add(rows, q, "Tomorrow again" if int(m.last) == GameState.day else "")
	_add(rows, {"n": "Go out for real", "c": Style.TEAL, "d": "Walk or ride there together: cafe, beach, park, film, dinner, long ride", "f": main.buddy.places}, "Tomorrow again" if int(m.last) == GameState.day else "")
	rows.append({"n": "Go home" if main.buddy.along else "Come with me", "d": "%s walks with you, rides behind you and helps" % m.n if not main.buddy.along else "Thank you for today", "f": main.buddy.toggle})
	if not wed(): _add(rows, {"n": "Ask to marry", "c": Style.MARI, "d": "They say yes when it is real", "f": propose}, "" if love(m.n) >= 0.55 else "Too early, you hardly know each other"); rows.append({"n": "Say goodbye", "c": Style.VERM, "d": "It ends here, without shouting", "f": part})
	else: rows.append({"n": "Do the housework together", "d": "Clean floor, better mood", "f": chores})
	rows.append({"n": "Back", "f": page}); main.board.open(m.n, _heart(m.n), rows)
static func _add(rows: Array, q: Dictionary, off: String) -> void:
	if off != "": q["off"] = off
	rows.append(q)
func date(k: String) -> void:
	var d: Array = DATES[k]; if d[1] > 0 and not main.life.pay(d[1], d[0]): return
	var m := mate(); m.last = GameState.day; main.board.close(); main.life.skip(2.0); question(k, 1.0)
func question(k: String, more: float) -> void:
	var m := mate(); var d: Array = DATES[k]; var q: Array = d[3]; var right: String = str(q[1]).format(["a bus driver"]); var o := [[right, _date_end.bind(d[2] * 1.4 * more)]]; for w in q[2]: o.append([w, _date_end.bind(d[2] * 0.3 * more)])
	o.shuffle(); main.life.ask(m.n, q[0], o)
func _date_end(x: float) -> void: warm(mate().n, x); main.life.close(); GameState.count("date"); GameState.energy = minf(1.0, GameState.energy + 0.06); GameState.toast.emit(mate().n, "That was a good evening." if x > 0.1 else "Hm. Well. Good night.")
func part() -> void: main.buddy.leave(""); book()["mate"] = {}; page()
func propose() -> void:
	var rows := []; for k in HALL: rows.append({"n": HALL[k][0], "p": "₹" + Store.money(HALL[k][1]), "d": "Tomorrow at 10 in the morning, muhurtham by the calendar", "f": book_hall.bind(k)})
	main.board.open("%s said yes!" % mate().n, "Both families are already arguing about the menu.", rows)
func book_hall(k: String) -> void: if main.life.pay(HALL[k][1], "Wedding"): book()["wedding"] = {"k": k, "day": GameState.day + 1}; main.board.close(); Phone.msg("Amma", "The wedding is tomorrow at 10. Wear the good clothes. Do NOT be late."); GameState.toast.emit("Wedding tomorrow", "10 in the morning. The phone will call you: Family.")
func marry() -> void:
	var k: String = book().wedding.k; book().erase("wedding"); var m := mate(); m["wed"] = true; warm(m.n, HALL[k][2]); GameState.count("wedding"); main.life._blink(); var s: Fair.Site = main.fair.site("wedding"); if main.life.room: main.life.go_out()
	if s: main.player.teleport(s.position + Vector3(0, 0.3, s.r * 0.55), PI)
	main.player.rig.hold("garland") if main.player.rig.has_method("garland") else null
	Sfx.play("procession", -4); Sfx.play("cheer", -8); main.fair.fireworks(main.player.global_position); Dwell.win("Wedding of you and %s" % m.n, "saying yes"); main.life.ask("Priest, uncles, everybody", "Tie the knot, three times. Not so tight!", [["Tie it, and laugh", _married.bind(k)]])
func _married(k: String) -> void: main.life.close(); var n: int = {"temple": 6000, "hall": 21000, "grand": 60000}[k]; main.dwell._paid(n, "Wedding envelopes"); main.life.skip(4.0); GameState.toast.emit("Married!", "%s moves in with you. The envelopes hold ₹%s." % [mate().n, Store.money(n)])
func chores() -> void: main.board.close(); Living.book().floor = 1.0; warm(mate().n, 0.06); main.life.skip(1.5); GameState.toast.emit("The house shines", "You washed, %s dried." % mate().n)

# --- children -------------------------------------------------------------------------------
func plan_child() -> void:
	main.board.close(); var B := book(); if B.has("wait"): main.life.ask(mate().n, "Soon. The bed is already painted.", [["I will buy a teddy", main.life.close]]); return
	if B.kids.size() >= 3: main.life.ask(mate().n, "Three are three. Look at the washing.", [["You are right", main.life.close]]); return
	if GameState.home.is_empty(): main.life.ask(mate().n, "First a home of our own, then we talk.", [["All right", main.life.close]]); return
	main.life.ask(mate().n, "Do you really want that? Nights without sleep, for years.", [["Yes. With you, yes", _await.bind(5, "born")], ["Let us adopt", _await.bind(3, "adopted")], ["Not yet", main.life.close]])
func _await(days: int, how: String) -> void: book()["wait"] = {"day": GameState.day + days, "how": how}; main.life.close(); GameState.toast.emit("A child", "In %d days everything changes." % days)
func arrive_child() -> void:
	var w: Dictionary = book().wait; book().erase("wait"); var names := ["Kayal", "Iniyan", "Zoya", "Arjun", "Mithra", "Kabir", "Oviya", "Dev"]; names = names.filter(func(n): return not book().kids.any(func(k): return k.n == n)); var n: String = names[randi() % names.size()]
	book().kids.append({"n": n, "day": GameState.day - (6 if w.how == "adopted" else 0), "look": ["man_tee", "woman_tee"][absi(hash(n)) % 2], "marks": 5, "fee": GameState.day + 7}); book().love[n] = 0.7; Phone.msg(mate().get("n", "Hospital"), "%s is here. Come home. Slowly, on the road!" % n); Dwell.win("Welcome, %s" % n, "becoming a parent")
func child_page(n: String) -> void:
	var k: Dictionary = book().kids.filter(func(q): return q.n == n)[0]; var rows := []; var done: bool = int(k.get("did", -1)) == GameState.day
	if baby(k): _add(rows, {"n": "Rock to sleep", "d": "And do not move for one hour", "f": care.bind(n, "Sleeping, finally.", 1.0, 0)}, "Asleep. Tiptoe!" if done else "")
	else:
		_add(rows, {"n": "Homework together", "d": "Better marks", "f": care.bind(n, "Seven times eight is now known.", 1.0, 1)}, "Enough for today" if done else ""); _add(rows, {"n": "Play in the park", "d": "Swing, slide, ice cream", "p": "₹40", "f": care.bind(n, "Higher! Higher!", 1.5, 0)}, "Tired from today" if done else "")
		_add(rows, {"n": "Pay the school fee", "p": "₹1200", "d": "Due on day %d, for 14 days" % (int(k.get("fee", 0)) + 1), "f": fee.bind(n)}, "Paid" if int(k.get("fee", 0)) > GameState.day + 7 else "")
	rows.append({"n": "Back", "f": page}); main.board.open(n, _heart(n), rows)
func care(n: String, say: String, h: float, marks: int) -> void: var k: Dictionary = book().kids.filter(func(q): return q.n == n)[0]; k["did"] = GameState.day; k["marks"] = clampi(int(k.get("marks", 5)) + marks, 0, 10); warm(n, 0.08); main.board.close(); main.life.skip(h); GameState.toast.emit(n, say)
func fee(n: String) -> void: var k: Dictionary = book().kids.filter(func(q): return q.n == n)[0]; if main.life.pay(1200, "School fee"): k["fee"] = maxi(GameState.day, int(k.get("fee", 0))) + 14; child_page(n)

# --- every morning ----------------------------------------------------------------------------
func morning() -> void:
	var B := book(); if B.has("wait") and GameState.day >= int(B.wait.day): arrive_child()
	for n in today(): Phone.msg("Calendar", "Today is your birthday. There is an app for cake, but a party at home is better." if n == "you" else "Birthday: %s." % n)
	if GameState.day > 0 and mate().size() > 0:
		if GameState.day - int(mate().get("last", GameState.day)) > 3: warm(mate().n, -0.04)
		if wed(): GameState.bank.balance += 260 if GameState.bank.open else 0; if love(mate().n) < 0.12: Phone.msg(mate().n, "We live in one house and I miss you. Can we go out one evening?")
	for k in B.kids:
		if baby(k): continue
		if int(k.get("fee", 0)) < GameState.day: k["marks"] = maxi(0, int(k.marks) - 1); if GameState.day % 3 == 0: Phone.msg("School office", "The fee for %s is open." % k.n)
		if GameState.day % 14 == 13: Phone.msg("School office", "Report of %s: %d of 10. %s" % [k.n, int(k.marks), "Excellent!" if int(k.marks) > 7 else "Can do more with some help at home."]); if int(k.marks) > 7: Dwell.win("Best of class: " + k.n, "homework together")
	var fr: Array = MEET.filter(func(q): return q[0] != mate().get("n", "")); if GameState.day % 9 == 4: Phone.msg(fr[GameState.day % fr.size()][0], "I am getting married on Sunday! Come to the wedding ground, eat until you cannot stand.")

# --- people in your rooms ------------------------------------------------------------------------
## Who is at home at this hour, and what they do there.
static func at_home(h: float) -> Array:
	var o := []; if wed(): var m := mate(); if h < 9.0 or h > 17.5 or GameState.day % 7 == 6: o.append([m.n, m.look, 1.0, "mate"])
	for k in book().kids: if baby(k) or h < 8.5 or h > (15.5 if not k.has("job") else 18.0) or GameState.day % 7 == 6: o.append([k.n, k.look, Growth.tall(k), "child"])
	var g: Dictionary = book().get("guest", {}); if g.size() > 0 and int(g.day) == GameState.day and h > 16 and h < 22: for q in PALS: if q[0] == g.n: o.append([q[0], q[2], 1.0, "guest"])
	return o
func settle() -> void:
	for q in _here: if is_instance_valid(q[0]): q[0].queue_free()
	_here.clear(); var R: Interior = main.life.room; if R == null: return
	R.spots = R.spots.filter(func(s): return s[1] != "kin"); if not (R.f.t == "home" and main.life.is_mine(R.f)): return
	var places := []; for w in ["tv", "fridge", "study", "stove", "wardrobe", "cupboard"]: for s in R.spots: if s[1] == w and s[0].y < 1.0: places.append(s); break
	var i := 0; for q in at_home(GameState.hour):
		if i >= places.size(): break
		put(R, places[i][0] + Vector3(0.55, 0, 0.35), q[0], q[1], q[2], q[3]); i += 1
func put(R: Interior, p: Vector3, n: String, look: String, size: float, what: String) -> void:
	p.x = clampf(p.x, -Interior.SIZE[R.kind].x / 2 + 0.5, Interior.SIZE[R.kind].x / 2 - 0.5); p.z = clampf(p.z, -Interior.SIZE[R.kind].z / 2 + 0.5, Interior.SIZE[R.kind].z / 2 - 0.9); var w := R._who(p, randf() * TAU, look, "" if size < 1 else ["talk", "look", "fold"][absi(hash(n)) % 3]); w.who = n; w.player = main.player; small(w.rig, size); _here.append([w, n])
	R.spots.append([p + Vector3(0, 0, 0.5), "kin", ("Hug " if what == "child" else "Talk to ") + n, [n, what], 0.0])
## A child is not a shrunk adult: the head stays bigger, the body gets short.
static func small(r: CharacterRig, size: float) -> void:
	if size >= 1.0: return
	r.scale = Vector3.ONE * size; var b := r.skel.find_bone("head"); if b >= 0: r.skel.set_bone_pose_scale(b, Vector3.ONE * lerpf(1.45, 1.0, clampf((size - 0.4) / 0.6, 0, 1)))
func at_spot(q: Array) -> bool:
	if q[1] != "kin": return false
	var n: String = q[3][0]; match q[3][1]:
		"mate": main.life.ask(n, ["There is sambar on the stove. Eat, then talk.", "The tap drips again. I named it.", "You were in the news? No? Good.", "Sit with me for five minutes."][(GameState.day + int(GameState.hour)) % 4], [["Eat together", func(): main.life.close(); main.life.eat(0.6, 15); warm(n, 0.03); main.life.skip(0.7)], ["Plan the evening", func(): main.life.close(); together()], ["A hug, and out", func(): main.life.close(); warm(n, 0.01)]])
		"child": main.life._do("kneel", 2.0, func(): warm(n, 0.02); GameState.toast.emit(n, "\"Carry me!\"" if not book().kids.any(func(k): return k.n == n and baby(k)) else "A very small hand holds your finger.")); main.board.close()
		"friend": main.life.ask(n, ["Your music is terrible. Louder!", "Who made these snacks? You? Really?", "Next time at my place."][randi() % 3], [["Dance!", func(): main.life.close(); main.player.rig.act = "dance"], ["Eat something", func(): main.life.close(); main.life.eat(0.2, 5)]])
		_: call_(n) if PALS.any(func(p): return p[0] == n) else main.life.close()
	return true

# --- guests and parties ----------------------------------------------------------------------------
func invite() -> void:
	main.board.close(); var R: Interior = main.life.room; if R == null or R.f.t != "home" or not main.life.is_mine(R.f): GameState.toast.emit("Be at home first", "Guests ring at your door, not in the street."); return
	if main.life.pay(350, "Snacks for guests"): _guests(3); GameState.toast.emit("The bell rings", "Three friends, one of them with a guitar.")
func party_word() -> String:
	main.board.close(); var R: Interior = main.life.room; if R == null or R.f.t != "home" or not main.life.is_mine(R.f): return "Bring the party things home first."
	var cake := ""; for id in ["bcake", "cake"]: if Goods.count(id) > 0: cake = id; break
	if cake == "" and Goods.count("balloons") == 0: GameState.toast.emit("No cake", "Cake shops sell them. A birthday needs one."); return "First a cake."
	if cake != "": Goods.take(cake)
	if Goods.count("balloons") > 0: Goods.take("balloons")
	var who := today(); _guests(4); Sfx.play("cheer", -6); Sfx.play("song_beat", -14); for n in who: if n != "you": warm(n, 0.3)
	for k in book().kids: warm(k.n, 0.1)
	if "you" in who and int(book().get("feast", -1)) != GameState.day: book()["feast"] = GameState.day; main.dwell._paid(1500, "Birthday envelopes"); Dwell.win("Birthday, day %d" % (GameState.day + 1), "a cake and friends")
	return "Everybody sings, nobody in the same key."
func _guests(n: int) -> void:
	var R: Interior = main.life.room; _party = 120.0; var M := MEET.filter(func(q): return q[0] != mate().get("n", "")); for i in n: var a := TAU * i / n; var q: Array = M[(i + GameState.day) % M.size()]; put(R, R.enter * Vector3(1, 0, 1) + Vector3(cos(a) * 0.9 - 1.2, 0, sin(a) * 0.7 - 1.5), q[0], q[1], 1.0, "friend"); _here[-1][0].act = ["dance", "talk", "laugh", "clap"][i % 4]
func _process(dt: float) -> void:
	if main.state != main.PLAY: return
	if _party > 0.0: _party -= dt; if _party <= 0.0: settle(); GameState.toast.emit("The guests go home", "Shoes are mixed up at the door.") if main.life.room else null
	var h := int(GameState.hour); if h != _hour: _hour = h; _tick()
func _tick() -> void:
	var B := book(); if main.life.room and _party <= 0.0: settle()
	if B.has("wedding") and GameState.day >= int(B.wedding.day) and GameState.hour >= 10.0 and main.life.busy.is_empty() and not main.missions.talking() and not main.race.active() and not main.player.vehicle: marry()
