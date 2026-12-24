class_name Learn extends Node
## Study and office life: online courses on the laptop, a college with batches, exams and graduation, small programming jobs, and applications for IT work.
## Everything learned is a level from 0 to 10 in one of the SKILLS; jobs ask for levels, and pay more for higher ones.
const SKILLS := {"code": "Programming", "design": "Design", "data": "Data and AI", "office": "Office work", "talk": "English and speaking", "care": "Health care"}
const COURSES := {
	"c_type": ["Computer basics", "office", 3, 0, 0, "Files, folders, typing without looking"], "c_sheet": ["Spreadsheets that add up", "office", 4, 900, 2, "Formulas, pivots, one honest chart"],
	"c_eng": ["Spoken English", "talk", 4, 700, 0, "Say it wrong first, then right"], "c_inter": ["Interview practice", "talk", 3, 1200, 2, "Questions, pauses, salary talk"],
	"c_py": ["Programming from zero", "code", 5, 1500, 0, "Variables, loops, functions"], "c_web": ["Web pages and servers", "code", 6, 3200, 3, "From the button to the database"], "c_sys": ["Systems and testing", "code", 6, 6500, 6, "Why it broke at night"],
	"c_draw": ["Design for screens", "design", 5, 2200, 0, "Type, colour, white space"], "c_proto": ["Design studio", "design", 5, 5200, 4, "Five drafts before lunch"],
	"c_stat": ["Statistics with examples", "data", 5, 2400, 0, "Averages lie politely"], "c_ai": ["Machine learning workshop", "data", 7, 8200, 5, "Train it, test it, doubt it"],
	"c_aid": ["First aid", "care", 3, 500, 0, "Bandage, pulse, calm voice"]}
const DEGREES := {"be": ["B.E. Computer Science", "code", 24000, "Engineering"], "des": ["B.Des. Visual Design", "design", 20000, "Arts"], "bsc": ["B.Sc. Statistics and AI", "data", 21000, "Science"], "ba": ["B.A. English", "talk", 9000, "Arts"], "com": ["B.Com. Accounts", "office", 12000, "Commerce"], "nur": ["B.Sc. Nursing", "care", 26000, "Medical"]}
const BATCH := {"morning": ["Morning batch", 9.0, 12.0], "noon": ["Afternoon batch", 13.0, 16.0], "evening": ["Evening batch", 17.5, 20.0]}
const DAYS := 6                       # class days until the exam
const QUIZ := {
	"code": [["for i in range(3) runs how often?", "Three times", ["Twice", "Four times", "For ever"]], ["A function calls itself and never stops. You get", "a stack overflow", ["a coffee", "a faster program", "a new file"]], ["Two people edit the same file. What helps?", "Version control", ["Shouting", "A bigger screen", "Printing it"]], ["Where do you look first when a program crashes?", "The error message", ["The ceiling", "The last commit of others", "The bin"]]],
	"design": [["Text is hard to read on the photo. You", "raise the contrast", ["add glitter", "make it smaller", "turn the photo"]], ["White space is", "part of the design", ["wasted space", "a printer fault", "only for walls"]], ["A button must look like", "something you can press", ["a cloud", "every other text", "an advert"]]],
	"data": [["Nine people earn 10, one earns 1000. The honest middle is", "the median", ["the mean", "the maximum", "a guess"]], ["A model is perfect on old data and bad on new. It is", "overfitted", ["finished", "shy", "too small a screen"]], ["Ice cream and sunburn rise together because of", "the summer", ["ice cream", "sunburn", "the shop"]]],
	"office": [["The books do not balance by 9. A classic reason is", "two swapped digits", ["bad weather", "the printer", "a holiday"]], ["=SUM(A1:A3) adds", "three cells", ["two cells", "one cell", "the whole sheet"]], ["A mail to the client starts with", "what they need to know", ["your lunch", "all your problems", "a riddle"]]],
	"talk": [["'I look forward to ___ you.'", "meeting", ["meet", "met", "meets"]], ["You did not hear the question. You say", "Could you repeat that, please?", ["What?", "Yes.", "No."]], ["'She has lived here ___ 2020.'", "since", ["for", "from", "at"]]],
	"care": [["A burn. First you", "cool it with running water", ["put toothpaste on it", "cover it with wool", "wait a day"]], ["Somebody faints. You", "lay them flat, legs up", ["give them tea", "stand them up", "take a photo"]], ["You check breathing by", "looking, listening, feeling", ["asking loudly", "waiting", "calling a friend"]]]}
## Office jobs one applies for on the laptop. needs: skill and level. The kind is what the day's work looks like.
const IT := {
	"intern": ["Software intern", 480, {"code": 1}, "code", "Small companies look for hands"], "tester": ["Test engineer", 640, {"code": 2, "office": 1}, "code", "Break it before the customer does"], "web": ["Web developer", 980, {"code": 4}, "code", "Pages, forms, payments"],
	"uiux": ["Product designer", 940, {"design": 4, "talk": 1}, "desk", "Draw it, test it, draw it again"], "analyst": ["Data analyst", 1020, {"data": 3, "office": 2}, "desk", "Tables in the morning, answers in the evening"], "cloud": ["Cloud engineer", 1500, {"code": 7, "talk": 2}, "code", "Servers in five cities"], "ml": ["Machine learning engineer", 1750, {"data": 7, "code": 4}, "code", "Models that must explain themselves"], "lead": ["Engineering manager", 2100, {"code": 7, "talk": 5, "office": 3}, "desk", "Less code, more people"]}
const GIGS := [["Fix a tea shop's order form", "code", 1, 300], ["Clean 2000 rows of customer names", "office", 1, 260], ["Draw a menu card", "design", 1, 320], ["Write the app description in English", "talk", 2, 280], ["Chart the rainfall of ten years", "data", 2, 420], ["Repair a slow school website", "code", 3, 650], ["Logo for a fishing co-op", "design", 3, 700], ["Predict tomorrow's idli sales", "data", 4, 900], ["Move a clinic to a new server", "code", 6, 1500]]
var main: Node
var _q := []
var _n := 0
var _good := 0
var _tier := 1

static func book() -> Dictionary:
	var m: Dictionary = GameState.more.get("learn", {}); GameState.more["learn"] = m
	for k in ["lv", "run", "deg"]: if not m.has(k): m[k] = {}
	if not m.has("papers"): m["papers"] = []
	return m
static func level(k: String) -> int: return int(book().lv.get(k, 0))
static func meets(need: Dictionary) -> bool:
	for k in need: if level(k) < int(need[k]): return false
	return true
static func say_needs(need: Dictionary) -> String: return ", ".join(need.keys().map(func(k): return "%s %d%s" % [SKILLS[k], need[k], " ✓" if level(k) >= int(need[k]) else " (you: %d)" % level(k)]))
func raise(k: String, n: int) -> void: var B := book(); B.lv[k] = mini(10, level(k) + n); GameState.skill = maxi(GameState.skill, int(B.lv.values().reduce(func(a, b): return int(a) + int(b), 0)) / 2)
func paper(name_: String) -> void: book().papers.push_front([name_, GameState.day]); Dwell.win(name_, "studying"); GameState.toast.emit("Certificate", name_); Sfx.play("complete", -6)

# --- the laptop -------------------------------------------------------------------
static func best_laptop() -> int:
	var t := 0; for id in ["laptop_a", "laptop_b", "laptop_c"]: if Goods.count(id) > 0 or Goods.owned(id): t = maxi(t, int(Goods.info(id).tier))
	return t
func open_laptop(id: String) -> String: _tier = int(Goods.info(id).get("tier", 1)); desktop(); return ""
func at_desk() -> bool:      # the desk at home: with a laptop it opens, without one there are books
	var t := best_laptop(); if t == 0: return false
	_tier = t; desktop(); return true
func _tabs(k: int) -> Array: return [["Courses", desktop.bind(0), k == 0], ["Small jobs", desktop.bind(1), k == 1], ["Office jobs", desktop.bind(2), k == 2], ["My work", desktop.bind(3), k == 3], ["Papers", desktop.bind(4), k == 4]]
func desktop(k := 0) -> void:
	var rows := []; var B := book(); var sub := "  ".join(SKILLS.keys().map(func(s): return "%s %d" % [SKILLS[s], level(s)]))
	match k:
		0:
			for id in COURSES:
				var c: Array = COURSES[id]; var done: bool = B.papers.any(func(p): return p[0] == c[0]); var at: int = int(B.run.get(id, -1)); var q := {"n": c[0], "p": "done" if done else ("lesson %d of %d" % [at + 1, c[2]] if at >= 0 else ("free" if c[3] == 0 else "₹" + Store.money(c[3]))), "d": "%s.  %s, %d lessons of one hour" % [c[5], SKILLS[c[1]], c[2]], "c": Style.TEAL if done else Style.MARI}
				if done: q["off"] = "You have the certificate"
				elif level(c[1]) < int(c[4]): q["off"] = "Needs %s %d" % [SKILLS[c[1]], c[4]]
				else: q["f"] = lesson.bind(id)
				rows.append(q)
		1:
			var done: Array = B.get("gig_day", [-1, 0]); var left := 3 - (int(done[1]) if int(done[0]) == GameState.day else 0)
			for i in GIGS.size(): var g: Array = GIGS[i]; rows.append(_gig_row(i, g, left))
		2:
			for id in IT: rows.append(_it_row(id))
		3:
			var P: Dictionary = main.work.post(); if P.is_empty(): rows.append({"head": true, "n": "You have no office job. Look under Office jobs."})
			else: rows.append({"n": "Work from home today", "p": "₹%d" % main.work.pay(), "d": "%s at %s.  Twice a week, the other days at the office" % [main.work.title_(), P.firm], "f": home_office}); rows.append({"n": "Your record", "d": "%d good days, level %d.  Review: %s" % [int(P.days), int(P.level) + 1, main.work.review()]}); rows.append({"n": "Ask for a promotion", "d": "Your manager answers at once", "f": func(): main.board.close(); main.work.promote()}); rows.append({"n": "Resign", "c": Style.VERM, "f": func(): GameState.more.erase("post"); GameState.toast.emit("Resigned", "They cut a cake. You take the plant with you."); desktop(2)})
		4:
			if B.papers.is_empty(): rows.append({"head": true, "n": "No certificates yet."})
			for p in B.papers: rows.append({"n": p[0], "p": "day %d" % (int(p[1]) + 1), "c": Style.MARI, "d": "Hangs at home as well"})
	main.board.open("Laptop", sub, rows, _tabs(k))
func _gig_row(i: int, g: Array, left: int) -> Dictionary:
	var q := {"n": g[0], "p": "₹%d" % int(g[3] * (0.85 + 0.15 * _tier)), "d": "%s %d.  About two hours" % [SKILLS[g[1]], g[2]], "f": gig.bind(i)}
	if level(g[1]) < int(g[2]): q["off"] = "You are at %d" % level(g[1])
	elif left <= 0: q["off"] = "Three a day is enough"
	return q
func _it_row(id: String) -> Dictionary:
	var j: Array = IT[id]; var q := {"n": j[0], "p": "₹%d a day" % j[1], "d": "%s.  9 to 6, tiring\nNeeds %s" % [j[4], say_needs(j[2])], "f": apply.bind(id)}
	if not meets(j[2]): q["off"] = "Not yet: learn more first"
	return q
func _type(line: String, secs: float, hours: float, f: Callable) -> void:
	main.board.close(); main.life._do("type", secs, func(): GameState.energy = maxf(0.0, GameState.energy - 0.035 * hours); main.life.skip(hours); f.call(), Vector3.INF, INF, line)
func _tired() -> bool:
	if GameState.energy < 0.12: GameState.toast.emit("Your eyes close", "Sleep or eat first."); return true
	return false
func lesson(id: String) -> void:
	var c: Array = COURSES[id]; var B := book(); if _tired(): return
	if not B.run.has(id):
		if c[3] > 0 and not main.life.pay(c[3], c[0]): return
		B.run[id] = 0
	_type("Lesson %d: %s" % [int(B.run[id]) + 1, c[0]], 3.0, 1.0, _learned.bind(id))
func _learned(id: String) -> void:
	var c: Array = COURSES[id]; var B := book(); B.run[id] = int(B.run[id]) + 1
	if int(B.run[id]) < int(c[2]): GameState.toast.emit("Lesson done", "%d of %d" % [B.run[id], c[2]]); desktop(0); return
	ask_quiz("Final test: " + c[0], c[1], 2, func(ok: bool):
		if ok: B.run.erase(id); raise(c[1], 2); paper(c[0])
		else: B.run[id] = int(c[2]) - 1; GameState.toast.emit("Not passed", "Repeat the last lesson, then try again."))
## Questions one after the other; f gets true if all but one were right.
func ask_quiz(who: String, k: String, n: int, f: Callable) -> void: _q = QUIZ[k].duplicate(); _q.shuffle(); _q = _q.slice(0, n); _n = 0; _good = 0; _next(who, f)
func _next(who: String, f: Callable) -> void:
	if _n >= _q.size(): main.life.close(); f.call(_good >= maxi(1, _q.size() - 1)); return
	var q: Array = _q[_n]; _n += 1; var o := [[q[1], _hit.bind(who, f, 1)]]; for w in q[2]: o.append([w, _hit.bind(who, f, 0)])
	o.shuffle(); main.life.ask("%s  %d / %d" % [who, _n, _q.size()], q[0], o)
func _hit(who: String, f: Callable, n: int) -> void: _good += n; Sfx.play("coin" if n else "fail", -12); _next(who, f)
## A small job: code is typed by hand, everything else is a question from the field.
func gig(i: int) -> void:
	var g: Array = GIGS[i]; if _tired(): return
	var B := book(); var d: Array = B.get("gig_day", [-1, 0]); B["gig_day"] = [GameState.day, (int(d[1]) if int(d[0]) == GameState.day else 0) + 1]; main.board.close()
	if g[1] == "code": main.play.begin("code", [], _paid.bind(i))
	else: ask_quiz(g[0], g[1], 2, func(ok: bool): _paid(1.0 if ok else 0.3, i))
func _paid(s: float, i: int) -> void:
	var g: Array = GIGS[i]; var n := int(g[3] * (0.85 + 0.15 * _tier) * (0.35 + 0.65 * s)); main.life.close(); GameState.energy = maxf(0, GameState.energy - 0.07); main.life.skip(2.0); main.dwell._paid(n, "Small job")
	var B := book(); B["gigs"] = int(B.get("gigs", 0)) + 1; if int(B.gigs) == 10: paper("Ten happy customers")
	if s >= 0.6 and randf() < 0.34 and level(g[1]) < 5: raise(g[1], 1)
	GameState.toast.emit("Sent", "₹%d came in. %s" % [n, "'Exactly what we needed!'" if s >= 0.6 else "'It works. Mostly.'"])

# --- office jobs -----------------------------------------------------------------------
func apply(id: String) -> void:
	var j: Array = IT[id]; if GameState.more.get("refused", {}).get(id, -1) == GameState.day: GameState.toast.emit("Come tomorrow", "They saw you once today already."); return
	var k: String = j[2].keys()[0]; main.board.close(); ask_quiz("Interview: " + j[0], k, 3, _heard.bind(id))
func _heard(ok: bool, id: String) -> void:
	var j: Array = IT[id]
	if not ok: var R: Dictionary = GameState.more.get("refused", {}); R[id] = GameState.day; GameState.more["refused"] = R; main.life.ask("Interviewer", "Thank you. This time we chose somebody else. Try the interview course, and come again.", [["All right", main.life.close]]); return
	var L: Life = main.life; var fs: Array = L.facilities("office"); if fs.is_empty(): GameState.toast.emit("No office here", "The company has no branch in this place."); return
	var f: Dictionary = fs[0]; GameState.more["post"] = {"k": id, "at": Tasks.key(f), "firm": Life.title(f), "level": 0, "days": 0, "last": -1}; GameState.count("hired"); L.ask("Interviewer", "We would like you to start: %s, ₹%d a day at %s." % [j[0], main.work.pay(), Life.title(f)], [["Thank you!", L.close]]); Phone.msg(Life.title(f), "Welcome! 9 to 6. Two days a week you may work from home.")
func home_office() -> void:
	var P: Dictionary = main.work.post(); var B := book(); var w: Array = B.get("wfh", [-1, 0]); if int(w[0]) != GameState.day / 7: w = [GameState.day / 7, 0]
	if int(w[1]) >= 2: GameState.toast.emit("Office day", "Two days a week at home, the others at your desk in %s." % P.firm); return
	if int(P.last) == GameState.day or GameState.hour > 18: GameState.toast.emit("Done for today", "Start before 18, once a day."); return
	w[1] = int(w[1]) + 1; B["wfh"] = w; main.board.close(); main.work.day_({})

# --- college ------------------------------------------------------------------------------
static func fest(day: int) -> String: return ["", "", "", "", "sports", "", "", "", "", "fest", "", "", "", "grad"][day % 14]
func office(f: Dictionary) -> void:
	var D: Dictionary = book().deg; var n := Life.title(f); var ev := fest(GameState.day); var rows := []
	if ev != "": rows.append({"n": {"sports": "Sports day: run the 100 metres", "fest": "College fest: go on the stage", "grad": "Graduation day: sit with the families"}[ev], "d": "Today only, everybody is here", "c": Style.MARI, "f": join.bind(ev)})
	if D.has("k"): var g: Array = DEGREES[D.k]; var b: Array = BATCH[D.batch]; rows.append({"n": "%s, %s" % [g[0], b[0].to_lower()], "p": "%d of %d days" % [D.days, DAYS], "d": "Classes from %s to %s. Sit down in the classroom in time." % [_t(b[1]), _t(b[2])], "f": attend})
	if D.has("k") and int(D.days) >= DAYS: rows.append({"n": "Take the final exam", "d": "Three questions from your subject", "c": Style.MARI, "f": exam})
	if D.has("k"): rows.append({"n": "Leave the course", "d": "The fee is gone", "f": func(): book().deg = {}; office(f)})
	else:
		for k in DEGREES:
			var g: Array = DEGREES[k]; var q := {"n": g[0], "p": "₹" + Store.money(g[2]), "d": "%s.  %d class days, then an exam.  %s" % [g[3], DAYS, SKILLS[g[1]]], "f": batch.bind(k, f)}
			if book().papers.any(func(p): return p[0] == g[0]): q["off"] = "You have this degree"
			rows.append(q)
	rows.append({"n": "Sit in on a class", "p": "free", "d": "One hour, any subject", "f": func(): main.board.close(); main.life.skip(1.0); GameState.skill += 1; GameState.toast.emit("You learned something", "Study level %d. Each level adds 2%% to every salary, up to 20%%." % GameState.skill)}); main.board.open(n, "Engineering, arts, science, commerce, medical. Three batches a day.", rows)
static func _t(h: float) -> String: return "%d:%02d" % [int(h), int(fmod(h, 1.0) * 60)]
func batch(k: String, f: Dictionary) -> void:
	var rows := []; for b in BATCH: rows.append({"n": BATCH[b][0], "p": "%s to %s" % [_t(BATCH[b][1]), _t(BATCH[b][2])], "d": "₹%s for the whole course" % Store.money(DEGREES[k][2]), "f": join_batch.bind(k, b)})
	rows.append({"n": "Back", "f": office.bind(f)}); main.board.open(DEGREES[k][0], "Which batch fits your day?", rows)
func join_batch(k: String, b: String) -> void: if main.life.pay(DEGREES[k][2], DEGREES[k][0]): book().deg = {"k": k, "batch": b, "days": 0, "last": -1}; main.board.close(); GameState.toast.emit("Welcome", "%s, %s. Your ID card is ready." % [DEGREES[k][0], BATCH[b][0].to_lower()]); Phone.msg("College office", "%s starts at %s. The canteen opens before." % [BATCH[b][0], _t(BATCH[b][1])])
func attend() -> bool:
	var D: Dictionary = book().deg; main.board.close(); if not D.has("k"): GameState.toast.emit("Not in this batch", "Enrol at the office of the college."); return false
	var b: Array = BATCH[D.batch]; if int(D.last) == GameState.day: GameState.toast.emit("Class is over", "The next one is tomorrow at %s." % _t(b[1])); return false
	if GameState.hour < b[1] - 0.5: GameState.toast.emit("Too early", "Your batch starts at %s. Tea in the canteen?" % _t(b[1])); return false
	if GameState.hour > b[1] + 1.0: GameState.toast.emit("Too late", "The door is closed after an hour. Your batch starts at %s." % _t(b[1])); return false
	main.life._do("type", 4.0, _sat.bind(b), Vector3.INF, INF, "In class"); return true
func _sat(b: Array) -> void: var D: Dictionary = book().deg; D.last = GameState.day; D.days = int(D.days) + 1; main.life.skip(maxf(0.5, b[2] - GameState.hour)); GameState.energy = maxf(0, GameState.energy - 0.10); if int(D.days) % 3 == 0: raise(DEGREES[D.k][1], 1)
func exam() -> void: var D: Dictionary = book().deg; main.board.close(); ask_quiz("Final exam", DEGREES[D.k][1], 3, func(ok: bool): _graded(ok))
func _graded(ok: bool) -> void:
	var D: Dictionary = book().deg
	if not ok: D.days = DAYS - 2; main.life.ask("Examiner", "Two more days in class, then we will try again.", [["All right", main.life.close]]); return
	var g: Array = DEGREES[D.k]; raise(g[1], 4); raise("talk", 1); book().deg = {}; paper(g[0]); Sfx.play("cheer", -4); main.life.ask("Principal", "%s. Come up on the stage, everybody claps for you!" % g[0], [["Throw the hat", func(): main.life.close(); main.player.rig.act = "cheer"; GameState.count("degree")]])
func join(ev: String) -> void:
	main.board.close(); var B := book(); if int(B.get("ev", -1)) == GameState.day: GameState.toast.emit("Once is enough", "Watch the others now."); return
	B["ev"] = GameState.day
	match ev:
		"sports": main.play.begin("gym_run", [], _ran)
		"fest": main.play.begin("dance", [], _danced)
		"grad": Sfx.play("cheer", -4); main.life.skip(1.5); GameState.toast.emit("Graduation day", "Hats in the air, parents with wet eyes, a hundred photos.")
func _danced(s: float) -> void:
	Sfx.play("cheer", -4); GameState.toast.emit("On the stage", "The hall shouts your name." if s > 0.6 else "They clap politely."); if s > 0.6: Dwell.win("College fest star", "dancing at the fest")
func _ran(s: float) -> void: var won := s > 0.7; Dwell.win("Sports day %s" % ("gold" if won else "medal"), "college sports"); main.dwell._paid(500 if won else 100, "Sports day"); Sfx.play("cheer", -4)
func at_spot(q: Array) -> bool:
	match q[1]:
		"class_": attend()
		"campus": office(main.life.room.f)
		"lab": if not at_desk(): _tier = 1; desktop()
		"canteen": main.play.menu_card({"t": "food", "n": "Canteen", "p": main.life.room.f.p})
		"shelf_b": main.life._do("read", 3.0, func(): main.player.rig.hold(""); main.life.skip(1.0); GameState.skill += 1; GameState.toast.emit("One hour with a book", "Study level %d" % GameState.skill), Vector3.INF, INF, "Reading"); main.player.rig.hold("paper")
		"stage":
			if fest(GameState.day) != "": join(fest(GameState.day))
			else: GameState.toast.emit("The hall is empty", "Sports day, fest and graduation are written on the board: next in %d days." % _until())
		_: return false
	return true
static func _until() -> int:
	for i in range(1, 15): if fest(GameState.day + i) != "": return i
	return 0
