class_name Times extends Node
## The timetable on the phone, the loudspeaker at the station and tickets for a fixed departure.
## Trains are the ones that really run (Hubs keeps the plan), town buses the ones on the boards of the stops, long-distance buses leave from the bays of the bus stand.
const NAMES := ["Kadal Express", "Vaigai Star", "Coromandel Queen", "Palm Tree Passenger", "Monsoon Mail", "Jasmine Express", "Night Owl Special", "Peacock Superfast", "Mango Mail", "Temple Town Passenger"]
const WINGS := ["Vaanam Air", "Garuda Lines", "Blue Kite"]
const EARLY := 22.0                     # game minutes before a departure when the loudspeaker speaks
const TOWN := 6.0                       # minutes a gate stays open
var main: Node
var said := {}                          # what the loudspeaker has said already
var log_: Array[String] = []            # the last announcements, for the phone and the tests
var _t := 0.0
var _st := ""                           # the station chosen on the phone
static func now() -> float: return Hubs.minutes()
static func clock(m: float) -> String: var x := posmod(floori(m), 1440); return "%02d:%02d" % [x / 60, x % 60]
static func book() -> Dictionary: return GameState.more.get_or_add("times", {"ticket": {}, "wake": {}})
static func seed_(t: String) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = hash(t); return r

# --- what leaves when: {k, no, name, to, id, at, late, plat, f, km} -------------------------------------------
## The next departures of one station, stand, stop or airport.
func next(f: Dictionary, n := 6) -> Array:
	var o := []; match str(f.t):
		"rail", "metro": o = _trains(f, n)
		"bus": o = _coaches(f, n)
		"airport": o = _planes(n)
		"stop": o = _town(f, n)
	o.sort_custom(func(a, b): return a.at + a.late < b.at + b.late); return o.slice(0, n)
func _trains(f: Dictionary, n: int) -> Array:
	var R: Array = main.life.routes("rail") if f.t == "rail" else []; var o := []
	for q in main.hubs.trains_at(f, n):
		var L: Dictionary = q[4]; var last: Dictionary = {}; for h in L.halts: if last.is_empty() or (h.s > last.s) == (q[3] > 0): last = h
		var to: String = str(last.get("name", "")); var id := ""; var km := 0.0
		if R.size() > 0: var r: Array = R[posmod(q[2] / 2 + (0 if q[3] > 0 else 3), mini(R.size(), 8))]; id = r[0]; to = r[1]; km = r[2]
		elif to == "" or last.get("f", {}) == f: to = "End of the line"
		o.append({"k": f.t, "no": str(12600 + posmod(q[2] * 7, 380)) if f.t == "rail" else "M%d" % (1 + posmod(q[2], 4)), "name": NAMES[posmod(q[2], NAMES.size())] if f.t == "rail" else "Metro", "to": to, "id": id, "at": q[0], "late": q[1], "plat": "Platform 1" if q[3] > 0 or f.t == "metro" else "Platform 1, other direction", "f": f, "km": km})
	if o.is_empty() and R.size() > 0:      # a station of the map without a track of its own: only the booking hall
		for i in mini(4, R.size()): o.append_array(_every("rail", f, R[i], 180.0 + 60.0 * i, str(16100 + i * 3), NAMES[(i + 3) % NAMES.size()], "Booking hall", 1))
	return o
func _every(k: String, f: Dictionary, r: Array, gap: float, no: String, name_: String, plat: String, n: int) -> Array:
	var off := float(absi(hash([World.P.id, k, r[0], no])) % int(gap)); var m := now(); var o := []; var x := ceilf((m - off) / gap) * gap + off
	for i in n: o.append({"k": k, "no": no, "name": name_, "to": r[1], "id": r[0], "at": x + i * gap, "late": 0.0, "plat": plat, "f": f, "km": r[2]})
	return o
func _coaches(f: Dictionary, n: int) -> Array:
	var T := BusStand.towns(World.P); var R: Array = main.life.routes("bus"); var bays: int = int(f.bays[0]) if f.has("bays") else mini(4, T.size()); var o := []
	for i in bays:
		var to: String = T[i % T.size()]; var r: Array = []; for q in R: if q[1] == to: r = q
		if r.size() > 0: o.append_array(_every("bus", f, r, 45.0 + 15.0 * (i % 3), str(181 + i * 7), "Coach", "Bay %d" % (i + 1), 2))
	return o.slice(0, n * 3)
func _planes(n: int) -> Array:
	var R: Array = main.life.routes("airport"); var o := []; var A: Dictionary = main.life.nearest("airport", main.player.global_position); if A.is_empty(): return o
	for i in mini(8, R.size()): o.append_array(_every("airport", A, R[i], 480.0, "%s %d" % [["VA", "GL", "BK"][i % 3], 210 + i * 13], WINGS[i % 3], "Gate %d" % (1 + i % 5), 1))
	return o.slice(0, n * 2)
func _town(f: Dictionary, n: int) -> Array:
	var o := []; for b in main.civic.buses(f.stop): var w := float(Civic.wait_for(b)); for i in 2: o.append({"k": "stop", "no": b[0], "name": "Town bus", "to": b[1], "id": "", "at": floorf(now()) + w + i * float(b[2]), "late": 0.0, "plat": "", "f": f, "km": 0.0})
	return o.slice(0, n * 2)
## Everything in this town that has departures, nearest first: [facility, title, metres].
func stations() -> Array:
	var me: Vector3 = main.player.global_position; var o := []
	for f in World.P.head.get("facilities", []): if f.t in ["rail", "metro", "bus", "airport"]: o.append([f, Life.title(f), Vector2(f.p[0] - me.x, f.p[2] - me.z).length()])
	var near := {}; var nd := INF; for s in World.P.head.stops: var d := Vector2(s[0] - me.x, s[2] - me.z).length(); if d < nd: nd = d; near = {"t": "stop", "n": str(s[4]), "p": [s[0], s[1], s[2]], "yaw": s[3], "stop": s}
	if near.size() > 0: o.append([near, "Bus stop " + near.n if near.n != "" else "The nearest bus stop", nd])
	o.sort_custom(func(a, b): return a[2] < b[2]); return o

# --- the page on the phone -----------------------------------------------------------------------------------------
func app(F: Phone) -> void:
	var S := stations(); var K: Dictionary = book().ticket; var pick: Array = []; for s in S: if _st == s[1]: pick = s
	if pick.is_empty():
		var v := F._title("Timetable", "It is %s. Trains, buses and planes of %s." % [clock(now()), World.P.head.name]); if K.size() > 0: _ticket_card(F, v, K)
		if log_.size() > 0: F._text(v, "Loudspeaker: \"%s\"" % log_[-1], 13, Style.DIM)
		if S.is_empty(): F._text(v, "Nothing leaves from here. Try the cab."); return
		for s in S.slice(0, 9):
			var L := next(s[0], 1); F._btn(v, s[1], func(): _st = s[1]; F.show_app("times"), ("%s to %s, %s" % [clock(L[0].at + L[0].late), L[0].to, "%d m from here" % s[2]]) if L.size() > 0 else "No service now")
		return
	var v := F._title(pick[1], "It is %s. Touch a line to buy, or to be reminded." % clock(now())); F._btn(v, "All stations", func(): _st = ""; F.show_app("times")); F._btn(v, "Show me the way", F._way.bind(Life.front(pick[0]), pick[1]), "%d m" % pick[2])
	for q in next(pick[0]): F._btn(v, "%s   %s" % [clock(q.at), q.to], _choose.bind(F, q), "%s %s%s%s" % [q.no, q.name, ", " + q.plat if q.plat != "" else "", ".  %d min late" % int(q.late) if q.late > 0 else ""])
func _ticket_card(F: Phone, v: Control, K: Dictionary) -> void:
	var p := F._card_(v); p.add_child(Style.label("Your ticket", 14, Style.MARI, false, 700)); F._text(p, "%s to %s\n%s from %s, day %d%s" % [K.name, K.to, clock(K.at), K.from, int(K.at / 1440.0) + 1, "" if K.place == World.P.id else " (in another town)"], 16); F._btn(p, "Give it back", func(): refund(0.8); F.show_app("times"), "₹%d come back" % int(K.fare * 0.8))
func _choose(F: Phone, q: Dictionary) -> void:
	for c in F._page.get_children(): F._page.remove_child(c); c.queue_free()
	var v := F._title(q.to, "%s %s, %s" % [q.no, q.name, clock(q.at + q.late)]); var mins := q.at + q.late - now() as float
	if q.id != "": F._btn(v, "Buy the ticket · ₹%d" % fare(q), func(): buy(q); F.show_app("times"), "Be at %s in %d minutes" % [Life.title(q.f), maxi(0, int(mins))])
	F._btn(v, "Remind me", func(): book()["wake"] = {"at": q.at + q.late, "t": "%s to %s leaves from %s at %s." % [q.name, q.to, Life.title(q.f) if q.k != "stop" else "the bus stop", clock(q.at + q.late)]}; GameState.toast.emit("Reminder set", "The phone tells you half an hour before."); F.show_app("times"))
	F._btn(v, "Show me the way", F._way.bind(Life.front(q.f), Life.title(q.f) if q.k != "stop" else "Bus stop")); F._btn(v, "Back", func(): F.show_app("times"))
static func fare(q: Dictionary) -> int: var T: Array = Life.TRANSIT[q.k]; return maxi(T[3], int(roundf(float(q.km) * T[1] / 5) * 5))
static func hours(q: Dictionary) -> float: return 0.3 + float(q.km) / float(Life.TRANSIT[q.k][2])

# --- a ticket for one departure -------------------------------------------------------------------------------------
func buy(q: Dictionary) -> bool:
	if book().ticket.size() > 0: GameState.toast.emit("One ticket at a time", "First use or give back the one to %s." % book().ticket.to); return false
	if not main.life.pay(fare(q), "Ticket to " + q.to): return false
	book()["ticket"] = {"k": q.k, "id": q.id, "to": q.to, "at": q.at + q.late, "no": q.no, "name": q.name, "from": Life.title(q.f), "p": q.f.p, "place": World.P.id, "fare": fare(q), "h": hours(q), "plat": q.plat, "halt": [q.f.halt.x, q.f.halt.y, q.f.halt.z] if q.f.has("halt") else []}
	Phone.msg("Tickets", "%s %s to %s, %s from %s, %s. Please be there in time." % [q.no, q.name, q.to, clock(q.at + q.late), Life.title(q.f), q.plat]); GameState.toast.emit("Ticket bought", "%s to %s at %s." % [q.name, q.to, clock(q.at + q.late)]); return true
func refund(share: float) -> void:
	var K: Dictionary = book().ticket; if K.is_empty(): return
	var n := int(K.fare * share); GameState.coins += n; main.life.note("Ticket back", n); book()["ticket"] = {}
func at_station(K: Dictionary, r := 70.0) -> bool:
	if K.place != World.P.id: return false
	var p: Vector3 = main.player.global_position if main.life.room == null else main.life.out_at; if Vector2(K.p[0] - p.x, K.p[2] - p.z).length() < r: return true
	return K.halt.size() == 3 and Vector2(K.halt[0] - p.x, K.halt[2] - p.z).length() < 130.0
func _ticket() -> void:
	var K: Dictionary = book().ticket; if K.is_empty(): return
	var left: float = float(K.at) - now(); var here := at_station(K)
	if left > 1.0 and left < 30.0 and not said.has("tk%d" % int(K.at)): said["tk%d" % int(K.at)] = 1; GameState.toast.emit("%s in %d minutes" % [K.name, int(left)], "To %s, %s. %s" % [K.to, K.plat, "You are at the right place." if here else "From %s: hurry!" % K.from])
	if left <= 2.0 and left > -TOWN and here and not main.life.asking() and not main.phone.on and not main.board.on and main.life.busy.is_empty() and main.partner == null and not main.journey.on and not said.has("in%d" % int(K.at)):
		said["in%d" % int(K.at)] = 1; main.life.ask(K.from, "%s to %s, %s: everybody on board, please!" % [K.name, K.to, K.plat], [["Get in", board], ["Let it go", func(): refund(0.5); GameState.toast.emit("Half the money back", "The clerk stamps the ticket twice.")]])
	elif left < -TOWN and not main.life.asking(): refund(0.3); Phone.msg("Tickets", "%s to %s left without you. Three tenths of the fare came back." % [K.name, K.to]); GameState.toast.emit("You missed it", "%s to %s has left." % [K.name, K.to])
func board() -> void:
	var K: Dictionary = book().ticket; if K.is_empty(): return
	book()["ticket"] = {}; main.life.close(); GameState.count("timed_ride"); var id: String = K.id; var h: float = K.h; var k: String = K.k; var L: Life = main.life
	var fin := func(): L.skip(h); GameState.arrive = k; GameState.count("ride"); main.travel(id)
	if main.journey.wants(): main.journey._begin({"rail": "coach", "bus": "bus", "airport": "plane"}[k], K.to, int(K.fare), 85.0, {"rail": "SL", "airport": "ECO"}.get(k, ""), true, fin)
	else: fin.call()

# --- the loudspeaker ------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	_t -= dt; if _t > 0 or main.state != main.PLAY or not World.P: return
	_t = 1.0; step()
func step() -> void:
	var W: Dictionary = book().wake; if W.size() > 0 and float(W.at) - now() < 30.0:
		book()["wake"] = {}; if float(W.at) > now() - 5.0: Phone.msg("Timetable", W.t); GameState.toast.emit("Time to go", W.t); Sfx.play("coin", -10, 1.6)
	_ticket(); var f := near_(); if f.is_empty() or main.journey.on: return
	for q in next(f, 3):
		var left: float = q.at + q.late - now(); var id := "%s%d" % [q.no, int(q.at)]; if left > EARLY: continue
		var t := ""; if not said.has(id) and left > 3.0: said[id] = 1; t = _words(q, left)
		elif not said.has(id + "go") and left <= 1.0: said[id] = 1; said[id + "go"] = 1; t = {"rail": "%s to %s stands on %s. Mind the gap." % [q.name, q.to, q.plat.to_lower()], "metro": "This train goes to %s. Please let people get out first." % q.to, "bus": "%s, %s! Leaving now, leaving now!" % [q.to, q.to], "airport": "Last call for %s to %s, %s." % [q.no, q.to, q.plat]}[q.k]
		if t != "": announce(t); break
	if said.size() > 160: said.clear()
func _words(q: Dictionary, left: float) -> String:
	var late := " It is %d minutes late. We are sorry, as always." % int(q.late) if q.late > 4.0 else ""
	match q.k:
		"rail": return "Attention please. Train %s, %s to %s, is arriving on %s.%s" % [" ".join(str(q.no).split("")), q.name, q.to, q.plat.to_lower(), late]
		"metro": return "The next train to %s arrives in %d minutes. Please stand behind the yellow line." % [q.to, int(left)]
		"airport": return "Passengers for %s, flight %s, please go to %s now." % [q.to, q.no, q.plat.to_lower()]
	return "Coach %s to %s, %s, leaves in %d minutes." % [q.no, q.to, q.plat.to_lower(), int(left)]
func announce(t: String) -> void:
	log_.append(t); if log_.size() > 12: log_.pop_front()
	Sfx.play("beep", -12, 1.3); get_tree().create_timer(0.35, false).timeout.connect(func(): Sfx.play("beep", -12, 1.0)); GameState.toast.emit("Loudspeaker", t); GameState.count("announced"); if main.partner == null: Voice.say(t, 33, true, 0.8)
## The station, stand or airport the player stands at. {} anywhere else.
func near_() -> Dictionary:
	var p: Vector3 = main.player.global_position; if main.life.room: return main.life.room.f if main.life.room.f.t in ["rail", "metro", "bus", "airport"] and main.life.room.f.has("p") else {}
	var best := {}; var bd := INF
	for f in World.P.head.get("facilities", []):
		if not f.t in ["rail", "metro", "bus", "airport"]: continue
		var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d > 45.0: d = INF
		if f.has("halt") and absf(f.halt.y - p.y) < 3.0: var h := Vector2(f.halt.x - p.x, f.halt.z - p.z).length(); if h < 120.0: d = minf(d, h * 0.4)
		if f.has("bays"): var b := Vector2(f.bays[1] - p.x, f.bays[3] - p.z).length(); if b < 25.0: d = minf(d, b)
		if d < bd: bd = d; best = f
	return best
