class_name Vault extends Node
## The bank from the inside: counters, fixed deposit, loan, a private locker, and what happens when somebody asks for the vault instead.
## All of it is play money and a needle game. The money of a robbery counts only when the police have lost you.
const BAG := 5200                     # one bag from the shelves in the vault
const CLOCK := 75.0                   # seconds from the first word to the police at the door
var main: Node
var job := {}                         # {t, take, open, loud, bags}
var _calm := 0.0
var _busts := 0
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("vault", {}); GameState.more["vault"] = B
	for q in [["fd", []], ["loan", 0], ["box", {}], ["hot", 0], ["last", -9], ["score", 0]]: if not B.has(q[0]): B[q[0]] = q[1]
	return B
static func armed() -> bool: return GameState.bag.keys().any(func(id): return Goods.info(id).get("slot", "") == "weapon" and Goods.count(id) > 0)

# --- at the counter ---------------------------------------------------------------------
func desk(n: String) -> void:
	var L: Life = main.life; if not GameState.bank.open: L._bank(n); return
	if GameState.day - int(book().last) < 3: L.ask(n, "Counters are closed. The police are still measuring the vault. The machine outside works.", [["I see", L.close]]); return
	var o := [["Cash and account", L._bank.bind(n)], ["Fixed deposit", fixed.bind(n)], ["Loan" if int(book().loan) == 0 else "Pay the loan back · ₹%s" % Store.money(int(book().loan)), loan.bind(n)]]
	if armed(): o.append(["Quietly: open the vault", threat.bind(n)])
	o.append(["Nothing today", L.close]); L.ask("Clerk", "Token forty-one? That is you. What can we do?", o)
func fixed(n: String) -> void:
	var rows := []; main.life.close(); for a in [5000, 20000, 100000]: Kin._add(rows, {"n": "Put away ₹%s for 7 days" % Store.money(a), "p": "+₹%s" % Store.money(int(a * 0.06)), "d": "Six in a hundred, if you do not touch it", "f": _fix.bind(a, n)}, "" if GameState.bank.balance >= a else "Not enough in the account")
	for q in book().fd: rows.append({"n": "₹%s" % Store.money(int(q[0])), "p": "day %d" % (int(q[1]) + 1), "d": "Break it now: the money without interest", "f": _break.bind(q, n)})
	main.board.open("Fixed deposit", "Money that sleeps, and earns while it sleeps.", rows)
func _fix(a: int, n: String) -> void: if GameState.bank.balance >= a: GameState.bank.balance -= a; main.life.note("Fixed deposit", -a); book().fd.append([a, GameState.day + 7]); fixed(n)
func _break(q: Array, n: String) -> void: book().fd.erase(q); GameState.bank.balance += int(q[0]); main.life.note("Deposit broken", int(q[0])); fixed(n)
## How much they lend depends on a job, property and on old loans that were paid back.
static func limit() -> int: return 5000 + 2500 * mini(8, int(GameState.skill)) + 20000 * int(GameState.home.get("owned", false)) + 10000 * mini(5, int(book().score)) + 15000 * mini(3, GameState.owned.size())
func loan(n: String) -> void:
	var L: Life = main.life; var B := book(); if int(B.loan) > 0:
		if L.pay(int(B.loan), "Loan"): B.loan = 0; B.score = int(B.score) + 1; GameState.toast.emit("Loan closed", "Next time they lend you more.")
		L.close(); return
	var m := limit(); var o := []; for k in [0.3, 0.6, 1.0]: var a := int(m * k / 500) * 500; o.append(["₹%s" % Store.money(a), _lend.bind(a)])
	o.append(["Better not", L.close]); L.ask("Clerk", "Up to ₹%s for you. One in a hundred comes on top every day, until you bring it back." % Store.money(m), o)
func _lend(a: int) -> void: book().loan = a; GameState.bank.balance += a; main.life.note("Loan", a); main.life.close(); GameState.toast.emit("₹%s in your account" % Store.money(a), "It is not a present.")
## The steel boxes: things you do not want to carry or lose.
func lockers() -> void:
	var L: Life = main.life; if not GameState.bank.open: GameState.toast.emit("Lockers", "For customers with an account."); return
	var B: Dictionary = book().box; var rows := []; rows.append({"n": "In the box", "head": true}); for id in B: rows.append({"n": Goods.info(id).n, "p": "x%d" % int(B[id]), "d": "Take it out", "f": _box.bind(id, false)})
	rows.append({"n": "With you", "head": true}); for id in GameState.bag: if Goods.count(id) > 0 and Goods.info(id).get("slot", "") in ["jewel", "neck", "ring", "gift", "weapon", "ammo", "paper", "wrist"] and rows.size() < 14: rows.append({"n": Goods.info(id).n, "p": "x%d" % Goods.count(id), "d": "Put it in", "f": _box.bind(id, true)})
	L.close(); main.board.open("Your locker, number 27", "Two keys: one is yours, one is the bank's.", rows)
func _box(id: String, inn: bool) -> void:
	var B: Dictionary = book().box; if inn and Goods.count(id) > 0: Goods.take(id); B[id] = int(B.get(id, 0)) + 1
	elif not inn and int(B.get(id, 0)) > 0: B[id] = int(B[id]) - 1; Goods.give(id); if int(B[id]) == 0: B.erase(id)
	lockers()

# --- the other kind of customer --------------------------------------------------------------
func threat(n: String) -> void: main.life.ask("Clerk", "You... are you sure? There are cameras. There is my mother at home.", [["Everybody stay calm. The vault", start], ["Sorry. A joke. A bad one", func(): main.life.close(); main.traffic.crime("arms", main.player, main.player.global_position)]])
func start() -> void:
	var R := main.life.room as RoomsNew; main.life.close(); if R == null or R.kind != "bank": return
	job = {"t": CLOCK, "take": 0, "open": false, "loud": false, "bags": []}; _busts = main.traffic.law.busts
	for i in R.staff.size(): var w: Interior.Person = R.staff[i]; w.act = "surrender" if w.sit == 0.0 else "cower"; if w.sit > 0.0: w.sit = 0.0
	GameState.toast.emit("Nobody moves", "The door to the vault is behind the counter. Somebody has a foot on the button."); Sfx.play("lock", -4); main.missions.objective.emit("Open the vault", "The bank")
func use(q: Array) -> bool:
	match q[1]:
		"vaultdoor":
			if job.is_empty(): GameState.toast.emit("Vault", "Thirty centimetres of steel. Staff only."); return true
			if not job.open: main.play.begin("safe", q, _opened)
			return true
		"cash":
			if job.is_empty() or not job.open: GameState.toast.emit("Not yours", "Every bundle has a number."); return true
			if q[3] in job.bags: GameState.toast.emit("Empty", "This shelf is done."); return true
			main.life._do("carry_load", 2.4, _grab.bind(q[3]), q[0], INF, "Filling the bag"); return true
		"lockers": lockers(); return true
		"guard": main.life.ask("Guard", ["Helmet off inside, please.", "Token machine is on the left. It is slow today.", "I was in the army for eighteen years. This chair is harder."][GameState.day % 3], [["Thank you", main.life.close]]); return true
		"token": GameState.toast.emit("Token 41", "Now serving 41. That never happens."); Sfx.play("beep", -6); return true
		"manager": loan(Life.shop_name(main.life.room.f)); return true
	return false
func _opened(s: float) -> void:
	if job.is_empty(): return
	if s < 0.5: _alarm(); GameState.toast.emit("It did not open", "Try again. The bell is ringing."); return
	job.open = true; if s < 0.75: _alarm()
	Sfx.play("lock", 0, 0.6); var R := main.life.room as RoomsNew; if R: R.swing_vault()
func _grab(i: int) -> void: if not job.is_empty() and not i in job.bags: job.bags.append(i); job.take += BAG; Sfx.play("coin", -4); GameState.toast.emit("₹%s in the bag" % Store.money(job.take), "%d more on the shelves." % (6 - job.bags.size()))
func _alarm() -> void: if not job.loud: job.loud = true; Sfx.play("ring", 2); GameState.toast.emit("The alarm!", "They are on the way."); job.t = minf(job.t, 40.0)
## Out of the door: the town knows, the police know, the bag is heavy.
func leaving() -> void:
	if job.is_empty(): return
	var n: int = job.take; var B := book(); job = {}; B.last = GameState.day; B.hot = int(B.hot) + n; _calm = 0.0; var p: Vector3 = main.life.out_at; main.traffic.crime("robbery", main.player, p); main.traffic.law.report(); main.force.open_case("robbery", p); GameState.count("robbery")
	if n == 0: GameState.toast.emit("Out, with nothing", "And still they are coming."); return
	if main.heist.plan.size() > 0 and int(main.heist.plan.step) == 2: main.heist.plan.take = n; B.hot = int(B.hot) - n; main.heist.plan.step = 3; main.heist._show_step()
	GameState.toast.emit("₹%s in the bag" % Store.money(n), "It is yours when nobody follows you any more.")
func _process(dt: float) -> void:
	if main.state != main.PLAY: return
	if not job.is_empty():
		if main.life.room == null: leaving(); return
		if not main.play.on: job.t -= dt
		main.hud.say_prompt("%s   %d s      In the bag: ₹%s" % ["ALARM" if job.loud else "Silent alarm", maxi(0, ceili(job.t)), Store.money(job.take)])
		if job.t <= 0.0: main.play.stop(); main.life.go_out(); return
	var B: Dictionary = GameState.more.get("vault", {}); if int(B.get("hot", 0)) > 0 and main.life.room == null:
		if main.traffic.law.busts != _busts: _busts = main.traffic.law.busts; GameState.toast.emit("The money went back", "₹%s, counted twice by the bank." % Store.money(int(B.hot))); B.hot = 0; return
		_calm = _calm + dt if main.traffic.law.stars() == 0 else 0.0; if _calm > 12.0: _calm = 0.0; var n := int(B.hot); B.hot = 0; GameState.coins += n; GameState.toast.emit("Nobody follows you", "₹%s. You look at your hands for a while." % Store.money(n)); Sfx.play("complete", -6)
	else: _busts = main.traffic.law.busts
func morning() -> void:
	var B := book(); for q in B.fd.duplicate(): if int(q[1]) <= GameState.day: B.fd.erase(q); var s := int(q[0] * 1.06); GameState.bank.balance += s; main.life.note("Deposit with interest", s); Phone.msg("Bank", "Your fixed deposit is ready: ₹%s." % Store.money(s))
	if int(B.loan) > 0:
		B.loan = int(B.loan) + maxi(1, int(int(B.loan) * 0.01)); if GameState.day % 7 == 0: Phone.msg("Bank", "Your loan stands at ₹%s. A small part now saves a big part later." % Store.money(int(B.loan)))
	if GameState.day - int(B.last) == 1: Phone.msg("News", "Robbery at a bank in %s. Nobody was hurt. The branch opens again in two days." % World.P.head.area)
