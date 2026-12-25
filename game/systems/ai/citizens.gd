class_name Citizens extends Node
## Everybody's day. Each resident has a home, a family, a job with hours and a plan for today.
## Far from the player only this runs: a position moving along the real streets, needs, meetings and gossip, two people a tick.
## Close to the player the same person gets a body (Npc) and walks the same plan; when the body goes, the day simply continues here.

# what they do at work, in words
const DOING := {"doctor": "sees patients", "nurse": "looks after the ward", "teacher": "teaches a class", "student": "is in class", "bank clerk": "serves people at the counter", "shopkeeper": "serves customers", "farmer": "works in the field", "office worker": "works at the desk", "labourer": "carries goods", "driver": "gets the bus ready", "police": "writes reports"}
const TRADES := {"hospital": ["doctor", "nurse"], "bank": ["bank clerk"], "school": ["teacher"], "college": ["teacher"], "clothes": ["shopkeeper"], "grocery": ["shopkeeper"], "pharmacy": ["shopkeeper"], "jewel": ["shopkeeper"], "mobile": ["shopkeeper"], "flower": ["shopkeeper"], "electric": ["shopkeeper"], "shoes": ["shopkeeper"], "bakery": ["shopkeeper"], "gift": ["shopkeeper"], "books": ["shopkeeper"], "market": ["shopkeeper"]}
const WORKS := {"office worker": ["office", "bank", "govt", "rail", "metro", "airport"], "student": ["school", "college"], "labourer": ["grocery", "fuel", "food", "mall", "hotel"], "driver": ["bus"], "police": ["police"]}
const INSIDE := ["home", "work", "visit", "shop", "eat"]      # behind a door; "street" and "field" are out in the open
const WEEK := ["office worker", "student", "teacher", "bank clerk"]      # free on Sundays
var mgr: Node
var P: Place
var all: Array[Brain] = []
var by_id := {}
var _by := {}
var _fields: Array[Vector3] = []
var _sights: Array = []
var linked := {}
var _i := 0
var _day := -1
var _hour := 0.0
var _meet := 2.0
var clock := 0.0
var stats := {"trips": 0, "met": 0, "fell_out": 0, "told": 0}

# --- moving in -----------------------------------------------------------------
## Jobs for a new place: every kind of workplace nearby gets its people first, farmers where there are fields, the rest is mixed.
func jobs(p: Place, n: int) -> Array[String]:
	P = p; _by.clear(); _fields.clear(); _sights.clear(); var c := Vector3(p.head.spawn[0], 0, p.head.spawn[2]); var lists := {}
	_joined(p)
	for f in p.head.get("facilities", []):
		var fe := p.nearest(Vector3(f.p[0], 0, f.p[2]), 11, 6); if fe[0] < 0 or not linked.has(p.enode(fe[0], 0)): continue      # nobody can walk there
		if not _by.has(f.t): _by[f.t] = []
		_by[f.t].append(f)
	for t in _by: (_by[t] as Array).sort_custom(func(a, b): return Vector2(a.p[0] - c.x, a.p[2] - c.z).length_squared() < Vector2(b.p[0] - c.x, b.p[2] - c.z).length_squared())
	for l in p.head.landmarks: if l.type != "houseboat": _sights.append([l.name, Vector3(l.p[0], 0, l.p[2])])
	for q in p.head.get("pois", []): if q[3] == "sight" and _sights.size() < 12: _sights.append([q[2], Vector3(q[0], 0, q[1])])
	var r := RandomNumberGenerator.new(); r.seed = hash(p.id)
	var kinds := [3, 4]; var green := 0; for i in 200: green += int(p.land_at(c.x + r.randf_range(-600, 600), c.z + r.randf_range(-600, 600)) == 1)
	if green > 90 and not _by.has("airport"): kinds.append(1)      # green country without mapped fields: the groves and plots around the houses
	for i in 900:
		var q := c + Vector3(r.randf_range(-700, 700), 0, r.randf_range(-700, 700)); if absf(q.x) > p.R - 30 or absf(q.z) > p.R - 30 or not p.land_at(q.x, q.z) in kinds: continue
		var b := p.nearest(q, 10, 1); if b[0] >= 0 and linked.has(p.enode(b[0], 0)) and b[2] > 8 and b[2] < 70: q.y = p.height(q.x, q.z); _fields.append(q); if _fields.size() >= 10: break
	var o: Array[String] = []; for i in n: o.append("street vendor" if i < 16 else ("police" if i < 20 else ""))
	var k := 20
	for round_ in 6:
		for t in TRADES: if _by.has(t) and round_ < _by[t].size() and (round_ < 2 or TRADES[t][0] != "shopkeeper") and k < n - 44: o[k] = TRADES[t][round_ % TRADES[t].size()]; k += 1
	for q in _fields: if k < n - 34: o[k] = "farmer"; k += 1
	if p.sea: for i in 4: o[k] = "fisher"; k += 1
	for i in mini(20, n - k - 14): o[k] = Work.TRADES[(i + absi(hash(p.id)) % 3) % Work.TRADES.size()] if i > 2 else ["postman", "traffic police", "sweeper"][i]; k += 1
	return o
func settle(brains: Array[Brain]) -> void:
	all = brains; by_id.clear(); var used := {}; var c := Vector3(P.head.spawn[0], 0, P.head.spawn[2]); var nf := 0
	for b in all:
		Social.apply_job(b); by_id[b.id] = b; var o := []; for t in TRADES: if b.job in TRADES[t]: o.append_array(_by.get(t, []))
		for t in WORKS.get(b.job, []): o.append_array(_by.get(t, []))
		if b.job in TRADES.values().reduce(func(x, y): return x + y, []):      # one post after another, so that every shop and school finds somebody
			o.sort_custom(func(x, y): return used.get(x.p, 0) < used.get(y.p, 0))
			if o.size() > 0: b.work = o[0]; used[o[0].p] = used.get(o[0].p, 0) + 1
		elif o.size() > 0: b.work = o[absi(hash(b.id)) % o.size()]
		if b.job == "farmer" and _fields.size() > 0: b.field = _fields[nf % _fields.size()]; nf += 1
	# --- households of one to four share a front door
	var line: Array[Brain] = all.duplicate(); var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + 5
	for i in range(line.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t := line[i]; line[i] = line[j]; line[j] = t
	var streets: Array[int] = []
	for reach in [[500.0, 5], [900.0, 4], [99999.0, 0]]:
		if streets.size() < 8: streets.clear(); for e in P.elen.size(): if linked.has(P.enode(e, 0)) and P.ecls(e) > reach[1] and P.ecls(e) <= 11 and P.elen[e] > 8 and not P.ebridge(e) and not P.low.has(e) and P.along(e, P.elen[e] / 2)[0].distance_to(Vector3(c.x, P.height(c.x, c.z), c.z)) < reach[0]: streets.append(e)
	while line.size() > 0:
		var house: Array[Brain] = []; for i in mini(line.size(), [1, 2, 3, 3, 4, 4][r.randi() % 6]): house.append(line.pop_back())
		var e: int = streets[r.randi() % streets.size()]; var door := Npc.lane(P, e, P.elen[e] * r.randf_range(0.1, 0.9), 1 if r.randf() < 0.5 else -1, 1.0); door = Nav.doorstep(P, door)
		var ini: String = "ABDGJKMNPRSTV"[r.randi() % 13]; for b in house: b.home = door; b.full = "%s %s." % [b.name, ini]
		_family(house)
	_day = GameState.day; _hour = GameState.hour
	for b in all: _recall(b); Social.apply_home(b)
	Social.circles(self); for b in all: plan(b); _snap(b)
static func stage(b: Brain) -> int: return 2 if b.job == "retired" or b.look == "woman_elder" else (0 if b.job == "student" else 1)      # child, grown up, elder
static func woman(b: Brain) -> bool: return b.look.begins_with("woman")
func _family(h: Array[Brain]) -> void:
	var couple := {}; for b in h: if stage(b) == 1 and not couple.has(woman(b)): couple[woman(b)] = b
	for a in h:
		for b in h:
			if a == b: continue
			var s := stage(b) - stage(a); var w := woman(b); a.friends[b.id] = 1.0      # b is a's ...
			if s == 0: a.family[b.id] = ("wife" if w else "husband") if couple.size() == 2 and a in couple.values() and b in couple.values() else ("sister" if w else "brother") if stage(a) < 2 else ("wife" if w else "husband") if woman(a) != w else ("sister" if w else "brother")
			elif s == 1: a.family[b.id] = "mother" if w else "father"
			elif s == 2: a.family[b.id] = "grandmother" if w else "grandfather"
			elif s == -1: a.family[b.id] = "daughter" if w else "son"
			else: a.family[b.id] = "granddaughter" if w else "grandson"

## The largest set of junctions that can be walked to from each other. People live, work and walk only there.
func _joined(p: Place) -> void:
	linked = {}; var seen := {}
	for n in p.nodes:
		if seen.has(n): continue
		var part := {n: 1}; var open: Array[int] = [n]; seen[n] = 1
		while open.size() > 0:
			for q in p.nodes[open.pop_back()]: var a := p.enode(q / 2, 1 - q % 2); if p.ecls(q / 2) > 0 and p.ecls(q / 2) <= 11 and not seen.has(a): seen[a] = 1; part[a] = 1; open.append(a)
		if part.size() > linked.size(): linked = part

# --- a plan for the day ----------------------------------------------------------
# step: [hour it starts, kind, what they do there, where, name of the place]
const LATE := ["shopkeeper", "street vendor", "driver", "security guard"]      # still at it after midnight
const EARLY := ["milk seller", "newspaper boy", "fisher", "sweeper", "farmer", "flower seller"]
func plan(b: Brain) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash([b.id, GameState.day]); var J: Array = Brain.JOBS.get(b.job, Brain.JOBS["office worker"]); var o := []; var j := r.randf_range(-0.4, 0.4)
	var h0: float = J[0] + j; var h1: float = J[1] + j; var free: bool = b.job in WEEK and GameState.day % 7 == 6; var add := func(h: float, k: String, what: String, at: Vector3, name_: String) -> void: o.append([h, k, what, at, name_])
	var late: bool = b.job in LATE; var owl: bool = not late and r.randf() < 0.25 + 0.3 * b.social and not b.job in EARLY
	if late and b.work.size() > 0: add.call(0.0, "work", DOING.get(b.job, "works"), Life.front(b.work, 0.6), Life.title(b.work)); add.call(1.6 + 0.3 * j, "home", "is asleep", b.home, "home")
	elif late or owl: add.call(0.0, "street", "sells the last pieces" if b.job == "street vendor" else ("waits for passengers" if b.job == "driver" else "is out for a late walk"), _out(b.home, r, 220), "the street"); add.call(1.2 + 0.5 * j, "home", "is asleep", b.home, "home")
	else: add.call(0.0, "home", "is asleep", b.home, "home")
	h0 = maxf(h0, 6.4 + j) if not b.job in EARLY else h0; if late: h1 = 24.5
	add.call(maxf(3.0, minf(h0 - 1.3, 7.5 + j)), "home", "is getting ready", b.home, "home")
	if b.job == "police":
		h1 = 21.0; if b.work.size() > 0: add.call(6.5 + j, "work", "reports for duty", Life.front(b.work, 0.6), Life.title(b.work))
		for k in 5: add.call(7.5 + j + 2.6 * k, "street", "is on patrol", _out(b.home, r, 420), "the street")
	elif b.work.size() > 0 and not free:
		var door := Life.front(b.work, 0.6); var nm := Life.title(b.work); var act: String = DOING.get(b.job, "works"); if b.job == "shopkeeper": add.call(h0 - 0.4, "work", "opens the shop", door, nm); add.call(h0 + 0.5, "work", act, door, nm)
		else: add.call(h0 - 0.4, "work", act, door, nm)
		if h1 - h0 > 5:
			var l := 12.4 + r.randf() * 1.2; var e := _food(door) if r.randf() < 0.55 else {}
			if e.size() > 0: add.call(l, "eat", "eats lunch", Life.front(e, 0.6), Life.title(e))
			else: add.call(l, "work", "takes a lunch break", door, nm)
			add.call(l + 0.8, "work", act, door, nm)
	elif b.field != Vector3.INF:
		add.call(h0 - 0.3, "field", "works in the field", b.field, "the fields"); add.call(11.6 + j, "home", "rests from the heat", b.home, "home"); add.call(14.6 + j, "field", "waters the field", b.field, "the fields")
	elif b.job in ["street vendor", "driver", "labourer"] or Work.TRADES.has(b.job) or b.job == "fisher": add.call(h0, "street", {"street vendor": "sells from the cart", "driver": "waits for passengers", "labourer": "carries for the builders", "sweeper": "sweeps the street", "postman": "brings the post", "electrician": "checks the poles and wires", "traffic police": "directs the traffic", "waste collector": "collects the waste", "delivery worker": "delivers parcels", "gardener": "looks after the trees", "mason": "builds a wall", "security guard": "guards a gate", "water supplier": "brings water cans", "milk seller": "brings the milk", "plumber": "mends pipes", "painter": "paints a house", "health worker": "visits families", "newspaper boy": "brings the paper", "surveyor": "measures the road", "cobbler": "mends shoes", "flower seller": "sells flowers", "tea boy": "carries tea to people at work", "fisher": "mends the nets at the shore"}[b.job], _out(b.home, r, 260), "the street")
	else:
		var h := h0; for k in 3: var q := _errand(b, r, h); add.call(h, q[0], q[1], q[2], q[3]); h += 1.2 + r.randf() * 1.3; if h > 12.5: break
		add.call(maxf(h, 12.4), "home", "eats lunch at home", b.home, "home"); if h1 > 14: add.call(15.5 + j, "street", "is out for a walk", _out(b.home, r, 300), "the street")
	var back := maxf(o[-1][0] + 0.8, h1); if back < 20.0 and not (b.job in ["street vendor", "police"]): var q := _errand(b, r, maxf(back, 16.5)); add.call(maxf(back, 16.5), q[0], q[1], q[2], q[3])
	if o[-1][0] < 18.6 and r.randf() < 0.3 + 0.5 * b.social and back < 19: var q := _friend(b, r); if q.size() > 0: add.call(maxf(18.3, o[-1][0] + 0.7), "visit", "visits " + q[0], q[1], "the home of " + q[0])
	if late: Social.special(b, self, o, r); b.plan = o; return
	var din := maxf(20.0 + r.randf() * 0.8, back + 0.3); add.call(din, "home", "has dinner with the family" if b.family.size() > 0 else "cooks dinner", b.home, "home")
	if owl: var q := _errand(b, r, 21.5); add.call(minf(din + 0.9, 23.2), q[0], q[1], q[2], q[3])
	elif b.job in EARLY: add.call(maxf(din + 0.8, 22.2 + j * 1.5), "home", "is asleep", b.home, "home")
	else: add.call(minf(din + 0.9, 23.4), "home", "watches TV", b.home, "home")
	Social.special(b, self, o, r); b.plan = o
func _errand(b: Brain, r: RandomNumberGenerator, h: float) -> Array:
	var w := {"walk": 0.6 + b.curious, "shop": 0.7, "tea": 0.7, "temple": 0.2 + b.needs.faith * (2.0 if h < 9 or h > 17 else 0.4), "sight": 0.4 + b.curious}
	if b.job == "home maker": w.shop = 2.4
	if b.job in ["tourist", "devotee"]: w.sight = 3.0
	if b.job == "student": w.tea = 1.4
	var t: float = r.randf() * (w.walk + w.shop + w.tea + w.temple + w.sight); var pick := "walk"; for k in w: t -= w[k]; if t <= 0: pick = k; break
	match pick:
		"shop": var f := _near(["market", "grocery", "clothes", "pharmacy", "flower"], b.home, r); if f.size() > 0: return ["shop", "does the shopping", Life.front(f, 0.6), Life.title(f)]
		"tea": var f := _food(b.home); if f.size() > 0: return ["eat", "has tea and a snack", Life.front(f, 0.6), Life.title(f)]
		"temple", "sight": if _sights.size() > 0: var s: Array = _sights[r.randi() % _sights.size()]; return ["street", "prays near" if pick == "temple" else "enjoys the view at", _kerb(s[1]), s[0]]
	return ["street", "is out for a walk", _out(b.home, r, 300), "the street"]
func _friend(b: Brain, r: RandomNumberGenerator) -> Array:
	var best: Brain = null; var bv := 0.4; for id in b.friends: if not b.family.has(id) and by_id.has(id) and by_id[id].home != Vector3.INF: var v: float = b.friends[id] * r.randf_range(0.7, 1.0); if v > bv: bv = v; best = by_id[id]
	return [best.name, best.home] if best else []
func _food(p: Vector3) -> Dictionary: return _near(["food", "bakery"], p, null)
func _near(kinds: Array, p: Vector3, r) -> Dictionary:
	var o := []; for t in kinds: for f in _by.get(t, []): var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d < 700: o.append([d, f])
	if o.is_empty(): return {}
	o.sort_custom(func(x, y): return x[0] < y[0]); return o[0 if r == null else r.randi() % mini(4, o.size())][1]
func _kerb(p: Vector3) -> Vector3: var q := P.nearest(p, 10, 4); return Npc.lane(P, q[0], q[1], 1, 1.0) if q[0] >= 0 else p
func _out(p: Vector3, r: RandomNumberGenerator, d: float) -> Vector3: return _kerb((p if p != Vector3.INF else Vector3(P.head.spawn[0], 0, P.head.spawn[2])) + Vector3(r.randf_range(-d, d), 0, r.randf_range(-d, d)))
static func due(b: Brain) -> int:
	var k := 0; for i in b.plan.size(): if b.plan[i][0] <= GameState.hour: k = i
	return k
static func now(b: Brain) -> Array: return b.plan[clampi(b.step, 0, b.plan.size() - 1)] if b.plan.size() > 0 else [0.0, "street", "is out", b.pos, "the street"]
static func tell(b: Brain) -> String:      # in words, for the phone and for a chat
	if b.trail.size() > 0: var q: Array = b.plan[due(b)]; return "is on the way " + ("home" if q[1] == "home" else "to " + str(q[4]))
	var s := now(b); return s[2] if s[1] in ["home", "field"] or s[4] == "the street" or str(s[2]).begins_with("visits") else (str(s[2]) + (" " if str(s[2]).ends_with("near") or str(s[2]).ends_with("at") else " at ") + str(s[4]))

# --- the far simulation -------------------------------------------------------------
func _snap(b: Brain) -> void: b.step = due(b); b.trail = PackedVector3Array(); b.run = 0.0; b.pos = now(b)[3]; b.seen_at = clock
func _physics_process(dt: float) -> void:
	if all.is_empty(): return
	clock += dt
	if GameState.day != _day: _day = GameState.day; for b in all: plan(b); b.step = mini(b.step, b.plan.size() - 1)
	if absf(GameState.hour - _hour) > 0.5 and absf(GameState.hour - _hour) < 23.5: for b in all: if not b.away(): _snap(b)      # the player slept, travelled or worked
	_hour = GameState.hour
	for k in 2: _i = (_i + 1) % all.size(); _tick(all[_i])
	_meet -= dt; if _meet <= 0: _meet = 1.0; _meeting()
func _tick(b: Brain) -> void:
	var dt := clampf(clock - b.seen_at, 0.0, 5.0); b.seen_at = clock
	if is_instance_valid(b.npc): b.pos = b.npc.global_position; return
	if is_instance_valid(b.cab): b.pos = b.cab.global_position; return
	b.tick(dt); var want := due(b)
	if b.trail.is_empty():
		if want == b.step: _live(b, dt); return
		var to: Vector3 = b.plan[want][3]; if b.pos.distance_to(to) < 8 or to == Vector3.INF: arrive(b); return
		b.trail = P.route(b.pos, to); b.trail.append(to); b.run = 0.0; b.haste = maxf(1.4, _length(b.trail) / 28.0); stats.trips += 1
	b.run += b.haste * dt; var left := b.run
	for i in range(1, b.trail.size()):
		var l := b.trail[i].distance_to(b.trail[i - 1]); if left <= l: b.pos = b.trail[i - 1].lerp(b.trail[i], left / maxf(l, 0.01)); return
		left -= l
	arrive(b)
static func _length(w: PackedVector3Array) -> float:
	var l := 0.0; for i in range(1, w.size()): l += w[i].distance_to(w[i - 1])
	return l
func arrive(b: Brain) -> void: b.step = due(b); b.trail = PackedVector3Array(); b.run = 0.0; b.pos = now(b)[3]
func _live(b: Brain, dt: float) -> void:      # what a place does for them
	var s := now(b); var N: Dictionary = b.needs
	match s[1]:
		"home": N.tired = maxf(0, N.tired - dt * 0.02); N.hunger = maxf(0.1, N.hunger - dt * 0.01); N.thirst = maxf(0.1, N.thirst - dt * 0.02); b.health = minf(100, b.health + dt * 0.3)
		"eat": N.hunger = maxf(0, N.hunger - dt * 0.03); N.thirst = maxf(0, N.thirst - dt * 0.04)
		"visit": N.social = maxf(0, N.social - dt * 0.03); N.fun = maxf(0, N.fun - dt * 0.02)
		"street": N.fun = maxf(0, N.fun - dt * 0.015)
	if str(s[2]).begins_with("prays"): N.faith = maxf(0, N.faith - dt * 0.03)
## Two people in the same place meet: they get closer, or fall out, and pass on what they heard.
func _meeting() -> void:
	var a := all[a_random()]; if a.away() or a.trail.size() > 0 or now(a)[2] == "is asleep": return
	for k in 40:
		var b := all[a_random()]; if b == a or b.away() or b.trail.size() > 0 or b.pos.distance_squared_to(a.pos) > 36: continue
		stats.met += 1; for q in [[a, b], [b, a]]: var n: Dictionary = q[0].news_for(q[1]); if not n.is_empty(): q[1].learn(n); stats.told += 1
		var clash: bool = a.temper + b.temper > 1.2 and a.r.randf() < 0.25; stats.fell_out += int(clash)
		for q in [[a, b], [b, a]]: q[0].friends[q[1].id] = clampf(q[0].know(q[1]) + (-0.3 if clash else 0.08 + 0.10 * q[0].social), 0.5 if q[0].family.has(q[1].id) else 0.0, 1.0)
		a.needs.social = maxf(0, a.needs.social - 0.3); b.needs.social = maxf(0, b.needs.social - 0.3); return
func a_random() -> int: return a_r.randi() % all.size()
var a_r := RandomNumberGenerator.new()

# --- bodies --------------------------------------------------------------------------
## Somebody whose own day brings them close to p now: on the way somewhere, or out in the open.
func near(p: Vector3, lo: float, hi: float) -> Brain:
	var from := a_random()
	for i in all.size():
		var b := all[(from + i) % all.size()]; if b.away() or b.job == "street vendor" or b.trail.is_empty() and not now(b)[1] in ["street", "field"]: continue
		var d := Vector2(b.pos.x - p.x, b.pos.z - p.z).length(); if d > lo and d < hi: return b
	return null
## Gives a body the rest of the way as points beside the road. False if there is nowhere to go.
func send(n: Npc) -> bool:
	var b := n.brain; if b.plan.is_empty() or b.job == "street vendor" or b.visitor and b.job == "tourist": return false
	var want := due(b); if want == b.step and b.trail.is_empty(): return false
	var to: Vector3 = b.plan[want][3]; if to == Vector3.INF or n.global_position.distance_to(to) < 3: n.brain.trail = PackedVector3Array(); b.step = want; return false
	var w := P.route(n.global_position, to); if w.size() < 2: b.trail = PackedVector3Array(); b.step = want; return false
	b.visitor = false; b.trail = w; b.trail.append(to); b.run = 0.0; b.haste = maxf(1.4, _length(b.trail) / 28.0); n.follow(beside(w, n.side), to); return true
func beside(w: PackedVector3Array, side: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in range(1, w.size()):
		var d := (w[i] - w[i - 1]) * Vector3(1, 0, 1); if d.length() < 1.5: continue
		var e := P.nearest((w[i] + w[i - 1]) / 2, 11, 1); var wd: float = P.ewidth(e[0]) if e[0] >= 0 else 4.0; var off := (wd / 2 + 0.85) if e[0] >= 0 and P.epaved(e[0]) else maxf(0.3, wd / 2 - 0.4); if e[0] >= 0 and P.ebridge(e[0]): off = maxf(0.2, wd / 2 - 0.35)
		var n := d.normalized().cross(Vector3.UP) * side * off
		for q: Vector3 in [w[i - 1] + n, w[i] + n]:
			var g := q; if Nav.at(P, g) >= 0: for k in [0.7, 0.4, 0.0]: g = q - n * (1.0 - k); if Nav.at(P, g) < 0: break
			o.append(g)
	return o
## The body reached the end of its way. True if it goes in through a door and leaves the street.
func reached(n: Npc) -> bool: arrive(n.brain); return now(n.brain)[1] in INSIDE
func gone(n: Npc) -> void: var b := n.brain; b.pos = n.global_position; b.trail = PackedVector3Array(); b.seen_at = clock; if due(b) == b.step and b.pos.distance_to(now(b)[3]) > (300.0 if now(b)[1] == "street" else 12.0): b.step = -1      # not where the plan says: go there
func on_duty(f: Dictionary) -> Array: return all.filter(func(b): return b.work.size() > 0 and b.work.p == f.p and b.job != "student" and b.trail.is_empty() and now(b)[1] == "work")

# --- between games -------------------------------------------------------------------------
func remember() -> void:
	for b in all:
		var t := []; for id in b.friends: if b.friends[id] > 0.6 and not b.family.has(id): t.append([snappedf(b.friends[id], 0.01), id])
		t.sort_custom(func(x, y): return x[0] > y[0]); var m := ["", false]; for q in b.news: if q.you: m = [q.what, q.bad]
		if t.is_empty() and m[0] == "": GameState.bonds.erase(str(b.id))
		else: GameState.bonds[str(b.id)] = {"f": t.slice(0, 3), "m": m}
func _recall(b: Brain) -> void:
	var d = GameState.bonds.get(str(b.id)); if not d is Dictionary: return
	for q in d.get("f", []): if q is Array and q.size() == 2 and by_id.has(int(q[1])): b.friends[int(q[1])] = clampf(float(q[0]), 0, 1)
	var m = d.get("m", []); if m is Array and m.size() == 2 and str(m[0]) != "": b.news.append({"what": str(m[0]), "text": "I still remember you. You %s." % str(m[0]), "you": true, "bad": bool(m[1]), "seen": true, "t": -9999.0})
