class_name Rate extends Node
## Stars both ways. After you bought, ate or rode somewhere, they ask for five stars; you give what the service was worth, and they remember.
## And the people you drive rate you: your average decides about the tip.
const ASK := {"shop": ["Put a good rating for our shop, boss! Five stars means more customers.", "Sir, madam, one small rating please? My son made the page.", "If you liked it, five stars. If not, tell me, not the phone!"],
	"food": ["How was the food? Put five stars, no? I give extra chutney next time.", "Taste was okay? One rating please, the cook is watching you.", "Five stars, please! My mother-in-law reads all of them."],
	"ride": ["Put five star, bro! I came in the shortest way, you saw.", "Rating mattum five star podunga, please!", "Boss, five stars please. Under four they give me no trips."]}
const HOW := [["rude", ["He did not look up from his phone once.", "You got the change thrown on the counter.", "He shouted at you for having no small coins."]], ["slow", ["You waited longer than the queue at the ration shop.", "He finished his tea first, then he came."]], ["normal", ["Quick and correct.", "Everything as it should be."]], ["kind", ["He smiled and packed it with care.", "He asked about your family and meant it."]], ["super", ["He ran after you with the coin you forgot!", "The best service in the whole street."]]]
const BAD := ["One star! I will read it aloud to my wife.", "Two stars... Sorry, today was a bad day.", "Three is okay. I will try.", "Four! Thank you, boss.", "Five stars! You are a king. Come again!"]
var main: Node
var _q := {}
var _open := false
var _at := Vector3.ZERO
static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get("rate", {}); for k in ["given", "asked"]: if not B.has(k): B[k] = {}
	if not B.has("mine"): B["mine"] = [0, 0]
	GameState.more["rate"] = B; return B
## Something was sold or done: kind is shop, food or ride. Once a day for each place.
func after(kind: String, name_: String, who := "") -> void:
	if not Settings.v.get("ratings", true) or name_ == "" or int(book().asked.get(name_, -1)) == GameState.day: return
	_q = {"k": kind, "n": name_, "w": who if who != "" else ("The driver" if kind == "ride" else name_), "t": 1.2, "left": 25.0}
func _process(dt: float) -> void:
	if main.state != main.PLAY: return
	var L: Life = main.life
	if _open:
		if not L.asking(): _open = false
		elif main.player.global_position.distance_to(_at) > 3.5 or main.player.vehicle: _open = false; L.close()
		return
	if _q.is_empty(): return
	_q.t -= dt; _q.left -= dt; if _q.left <= 0: _q = {}; return
	if _q.t > 0 or L.asking() or L.busy.size() > 0 or main.store.on or main.board.on or main.phone.on or main.partner or main.missions.talking() or main.play.on or main.player.vehicle: return
	_ask(_q); _q = {}
static func how(name_: String) -> int:      # the service of the day in this place, 0 rude to 4 super
	var h := absi(hash([name_, GameState.day])) % 100; return 0 if h < 10 else (1 if h < 24 else (2 if h < 56 else (3 if h < 86 else 4)))
func _ask(q: Dictionary) -> void:
	var B := book(); B.asked[q.n] = GameState.day; var h := how(q.n); var L: Life = main.life; var o := []
	for s in [5, 4, 3, 2, 1]: o.append(["★".repeat(s) + "☆".repeat(5 - s) + ["  Never again", "  Poor", "  Okay", "  Good", "  Super"][s - 1], give.bind(q.n, s, q.w)])
	L.ask(String(q.w), "%s\n(%s)" % [(ASK[q.k] as Array).pick_random(), (HOW[h][1] as Array).pick_random()], o); _open = true; _at = main.player.global_position
func give(name_: String, s: int, who := "") -> void:
	var G: Dictionary = book().given; var a: Array = G.get(name_, [0, 0]); G[name_] = [int(a[0]) + s, int(a[1]) + 1]; GameState.count("rated"); Sfx.play("coin", -12); GameState.toast.emit(who if who != "" else name_, BAD[s - 1])
	if s == 5 and how(name_) >= 2 and randf() < 0.35: Goods.give("candy"); GameState.toast.emit("A free sweet", "He puts one candy in your hand for the five stars.")
	if s <= 2 and how(name_) >= 3: Deeds.add(-1)
static func of(name_: String) -> float: var a: Array = book().given.get(name_, [0, 0]); return float(a[0]) / a[1] if int(a[1]) > 0 else 0.0
## What a customer thinks of your drive: 1 to 5 from time and bumps. Returns the tip.
func ridden(who: String, pay: int, bumps: int, share: float) -> int:
	var s := clampi(5 - bumps - (1 if share < 0.25 else 0) - (1 if share <= 0.02 else 0), 1, 5); var M: Array = book().mine; M[0] = int(M[0]) + s; M[1] = int(M[1]) + 1; var tip := int(pay * [0.0, 0.0, 0.0, 0.05, 0.18][s - 1])
	GameState.toast.emit("%s gave you %s" % [who, "★".repeat(s) + "☆".repeat(5 - s)], ["He walked the last metres to calm down.", "Too many bumps, bro.", "Okay ride.", "Good drive.", "Super drive, bro!"][s - 1] + ("  Tip ₹%d." % tip if tip > 0 else "") + "  Your average: %.1f" % mine()); return tip
static func mine() -> float: var M: Array = book().mine; return float(M[0]) / M[1] if int(M[1]) > 0 else 5.0
