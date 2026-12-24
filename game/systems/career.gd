class_name Career extends Node
## Offices: you walk in, ask at the desk, sit an interview, get a job letter, and then go to work there every day.
const POSTS := {"engineer": ["Software engineer", 900, "code"], "support": ["Support engineer", 520, "code"], "cyber": ["Cybercrime analyst", 1100, "cyber"], "manager": ["Office manager", 760, "desk"]}
const ASKED := {
	"engineer": [["A page is slow only for some people. What do you do first?", "Measure where the time goes", ["Buy a faster server", "Rewrite everything", "Tell them to refresh"]], ["What does a loop do?", "Repeats steps until a condition says stop", ["Deletes a file", "Connects to the internet", "Draws a circle"]], ["Your change broke the live site. Now?", "Put the old version back, then find the cause", ["Go home", "Hope nobody saw", "Blame the intern"]], ["What is version control for?", "Keeping every change, and going back to one", ["Making videos", "Counting employees", "Faster typing"]], ["Two people edited the same line. This is called...", "A merge conflict", ["A virus", "A power cut", "A promotion"]]],
	"support": [["A customer shouts at you. First thing?", "Listen, then repeat the problem back", ["Shout louder", "Hang up", "Send a bill"]], ["'It does not work.' You ask...", "What did you do, and what did you see?", ["Are you sure?", "Did you pay?", "Who gave you a computer?"]]],
	"cyber": [["A mail says: 'Your bank account closes today, click here.' It is...", "A trick to steal the password", ["A reminder", "A lottery", "A holiday wish"]], ["Which password is best?", "Four random words you use nowhere else", ["password123", "Your birthday", "The name of the company"]], ["You find a stranger's login at 3 at night. You...", "Close the account, keep the logs, tell the team", ["Wait until Monday", "Log in and say hello", "Delete the logs"]]],
	"manager": [["Two teams want the only meeting room.", "Ask who has the fixed deadline", ["Toss a coin always", "Close the room", "Take it yourself"]], ["Somebody is late every day.", "Talk alone, ask what is wrong", ["Shame them on the notice board", "Say nothing for a year", "Lock the gate"]]]}
const CASES := [["Money left 40 accounts at 2 in the night. All 40 had...", "Typed a code to a 'bank officer' on the phone", ["Used the same umbrella", "Eaten at the same hotel", "Slept early"]], ["Three fake shops, one phone number behind them. Next step?", "Ask the phone company who bought the SIM, with a police letter", ["Call and say 'we know'", "Post the number online", "Buy something"]], ["The thief's mail was sent from a cafe. What helps most?", "The cafe camera at that minute", ["The menu", "The weather", "The music"]]]
var main: Node
func post() -> Dictionary: return GameState.more.get("post", {})
func reception(f: Dictionary) -> void:
	var L: Life = main.life; var P := post(); var name_ := Life.title(f); var mine: bool = P.size() > 0 and P.at == Tasks.key(f); var o := []
	if mine: o.append(["Start today's work · ₹%d" % pay(), work.bind(f)]); o.append(["Ask for a promotion", promote]); o.append(["I want to resign", func(): GameState.more.erase("post"); GameState.toast.emit("Resigned", "They cut a cake. You take the plant with you."); L.close()])
	else: for k in POSTS: o.append(["I am here for the %s job · ₹%d a day" % [POSTS[k][0].to_lower(), POSTS[k][1]], interview.bind(f, k)])
	if not mine: o.append(["Only looking", L.close])
	L._list("Reception, " + name_, ("Good morning! Your desk is waiting." if mine else "Welcome to %s. Do you have an appointment?" % name_), o)
var _q := []
var _n := 0
var _good := 0
func interview(f: Dictionary, k: String) -> void:
	var L: Life = main.life; if GameState.more.get("refused", {}).get(k, -1) == GameState.day: GameState.toast.emit("Come tomorrow", "They saw you once today already."); return
	_q = ASKED[k].duplicate(); if _q.size() < 3: _q.append_array(ASKED.engineer.slice(0, 3 - _q.size()))
	_q.shuffle(); _q = _q.slice(0, 3); _n = 0; _good = 0; if GameState.outfit in [1, 2, 4, 6, 8, 12, 13]: _good = 0; GameState.toast.emit("Good shirt", "They notice that you dressed for it.")
	_ask(f, k)
func _ask(f: Dictionary, k: String) -> void:
	var L: Life = main.life; if _n >= _q.size(): _result(f, k); return
	var q: Array = _q[_n]; _n += 1; var o := [[q[1], func(): _good += 1; Sfx.play("coin", -10); _ask(f, k)]]; for w in q[2]: o.append([w, func(): Sfx.play("fail", -14); _ask(f, k)])
	o.shuffle(); L.ask("Interviewer  %d / %d" % [_n, _q.size()], q[0], o)
func _result(f: Dictionary, k: String) -> void:
	var L: Life = main.life; var smart: bool = GameState.outfit in [1, 2, 4, 6, 8, 12, 13]; if _good + (1 if smart and _good > 0 else 0) >= 2:
		GameState.more["post"] = {"k": k, "at": Tasks.key(f), "firm": Life.title(f), "level": 0, "days": 0, "last": -1}; GameState.count("hired"); L.ask("Interviewer", "Good. %s, starting today. Your ID card is at the desk." % POSTS[k][0], [["Thank you!", L.close], ["Can I start now?", work.bind(f)]]); Phone.msg(Life.title(f), "Welcome to the team! Office hours 9 to 6. The coffee machine is broken again.")
	else: var R: Dictionary = GameState.more.get("refused", {}); R[k] = GameState.day; GameState.more["refused"] = R; L.ask("Interviewer", "Thank you for coming. We will call you. (They will not call you.)%s" % ("" if smart else " Next time, come in a proper shirt."), [["All right", L.close]])
static func _role(k: String) -> Array: return POSTS[k] if POSTS.has(k) else [Learn.IT[k][0], Learn.IT[k][1], Learn.IT[k][3]]
func title_() -> String: var P := post(); return ("" if int(P.level) == 0 else ["Senior ", "Lead ", "Principal "][mini(int(P.level), 3) - 1]) + _role(P.k)[0]
## Salary: the role, the level reached, and one per cent for every skill level above what the job asks.
func pay() -> int:
	var P := post(); var extra := 0; if Learn.IT.has(P.k): var need: Dictionary = Learn.IT[P.k][2]; for s in need: extra += maxi(0, Learn.level(s) - int(need[s]))
	return int(_role(P.k)[1] * (1.0 + 0.4 * int(P.level)) * (1.0 + 0.03 * extra))
func review() -> String: var P := post(); var r: float = P.get("mark", 0.7); return "excellent" if r > 0.85 else ("good" if r > 0.6 else "needs work")
func work(f: Dictionary) -> void:
	var L: Life = main.life; var P := post(); if P.is_empty(): return
	if int(P.last) == GameState.day: GameState.toast.emit("Done for today", "Nobody pays you twice for one day."); return
	if GameState.hour < 7 or GameState.hour > 18: GameState.toast.emit("The office is dark", "Come between 7 and 18."); return
	L.close(); if _role(P.k)[2] == "cyber": _case(f); return
	day_(f)
func day_(f: Dictionary) -> void:
	if _role(post().k)[2] == "desk": main.learn.ask_quiz("Today at work", {"uiux": "design", "analyst": "data"}.get(post().k, "office"), 2, func(ok: bool): _paid(f, 1.0 if ok else 0.4)); return
	main.play.begin("code", [], func(s: float): _paid(f, s))
func _case(f: Dictionary) -> void:
	var q: Array = CASES[(GameState.day + int(post().days)) % CASES.size()]; var o := [[q[1], _paid.bind(f, 1.0)]]; for w in q[2]: o.append([w, _paid.bind(f, 0.35)])
	o.shuffle(); main.life.ask("Case file %d" % (100 + GameState.day), q[0], o)
func _paid(_f: Dictionary, s: float) -> void:
	var P := post(); P.last = GameState.day; P.days = int(P.days) + (1 if s >= 0.5 else 0); P["mark"] = lerpf(float(P.get("mark", 0.7)), s, 0.3); var n := int(pay() * (0.4 + 0.6 * s)); var L: Life = main.life; L.close(); if not GameState.bank.open: GameState.bank.open = true
	GameState.bank.balance += n; L.note("Salary, " + str(P.firm), n); GameState.count("shift"); if s >= 0.5 and int(P.days) % 5 == 0: var bo := int(pay() * 0.8); GameState.bank.balance += bo; L.note("Bonus", bo); Phone.msg(str(P.firm), "Five good days. A bonus of ₹%d is in your account." % bo); if int(P.days) == 10: Dwell.win("Employee of the month", "ten good days at %s" % P.firm)
	GameState.energy = maxf(0, GameState.energy - 0.25); L.skip(maxf(0.5, 17.5 - GameState.hour)); GameState.toast.emit("A day at the office", "₹%d to your account. %s" % [n, "The team lead says well done." if s >= 0.5 else "The team lead wants to talk tomorrow."])
func promote() -> void:
	var P := post(); var L: Life = main.life; if int(P.days) >= 3 * (int(P.level) + 1) and int(P.level) < 3: P.level = int(P.level) + 1; L.ask("Your manager", "You earned it. %s now, ₹%d a day." % [["Senior", "Lead", "Principal"][int(P.level) - 1], pay()], [["Thank you", L.close]]); Sfx.play("complete", -8)
	else: L.ask("Your manager", "Give me %d more good days first." % maxi(1, 3 * (int(P.level) + 1) - int(P.days)) if int(P.level) < 3 else "Above you there is only my chair.", [["All right", L.close]])
