class_name Social extends Node
## What makes the people of the street feel like neighbours: they are in a hurry, get tired of being stopped, remember a quarrel and a promise,
## say sorry, sit with their own circle, keep festivals, fall ill, get promoted, change work and move house.
## Each part is worked out from the person and the day, so nothing runs every frame.
var main: Node
var _t := 0.0
var _hi := {}                          # who greeted you today
var _lamps: Array[Node3D] = []
const HURRY := ["Sorry, I am late for work!", "Not now, not now. The bus will go!", "Walk with me or let me go. I am late.", "Later! My manager is already calling."]
const AGAIN := ["Again? I told you everything already.", "Please. Let me walk in peace.", "Do you have no work? I have."]
const ENOUGH := ["ENOUGH! Leave me alone!", "One more word and I call everybody here!", "What do you want from me? GO!"]
const DARK := ["Current gone!", "Again! In the middle of my serial!", "Bring the candle, bring the candle!", "Wait, my phone has a torch.", "Did somebody pay the bill?", "At least now we can see the stars."]
const LIGHT := ["Ah, it is back!", "Quick, charge the phone!", "Finally!"]
const COUGH := ["*cough* Fever since last night.", "I am going to the doctor.", "Don't come close, I have a cold."]
const PROUD := ["I got promoted! Take a sweet!", "From today I am senior! Senior!", "My mother is telling the whole street."]
const GIFTS := ["jasmine", "roses", "cake", "laddu", "novel", "teddy"]
const SWAP := {"office worker": ["shopkeeper", "bank clerk"], "shopkeeper": ["office worker", "driver"], "driver": ["labourer", "shopkeeper"], "labourer": ["driver", "shopkeeper"], "bank clerk": ["office worker"]}
static func dice(b: Brain, what: String, day: int, one_in: int) -> bool: return absi(hash([b.id, what, day])) % one_in == 0
static func moved() -> Dictionary: var M: Dictionary = GameState.more.get("moved", {}); GameState.more["moved"] = M; return M
static func sick(b: Brain, day: int) -> bool: return not b.job in ["tourist", "doctor", "nurse"] and (dice(b, "ill", day, 45) or dice(b, "ill", day - 1, 45))
static func proud(b: Brain, day: int) -> bool: return b.job in Citizens.WEEK and b.job != "student" and dice(b, "up", day, 60)
# --- being stopped in the street ------------------------------------------------------------
static func late(b: Brain) -> bool:
	if b.trail.is_empty() or b.plan.is_empty() or b.opinion > 0.35: return false
	var q: Array = b.plan[Citizens.due(b)]; return q[1] == "work" and GameState.hour > float(q[0]) and (b.id % 3 != 0)
## True if this person does not stop for you. Called before a talk begins.
func refuses(n: Npc) -> bool:
	var b := n.brain; if n.named != "" or b.job == "police": return false
	var m := Reply.memory(b); var P: Array = (m.get("stops", []) as Array).filter(func(q): return Talk.clock - float(q) < 100.0 and float(q) <= Talk.clock); P.append(Talk.clock); m["stops"] = P
	if P.size() >= 7: b.opinion = maxf(-1, b.opinion - 0.25); n.bark(ENOUGH[randi() % 3]); n.rig.act = "argue"; m["quarrel"] = GameState.day; return true
	if P.size() >= 5: b.opinion = maxf(-1, b.opinion - 0.10); n.bark(AGAIN[randi() % 3]); GameState.count("pest"); return true
	if late(b): n.bark(HURRY[randi() % HURRY.size()]); return true
	return false
## Their first words, when something lies between you. "" if nothing does.
func opening(n: Npc) -> String:
	var b := n.brain; var m := Reply.memory(b); var today := GameState.day; var p: Dictionary = m.get("promise", {})
	if p.size() > 0 and today > int(p.day) + 1: m.erase("promise"); b.opinion = maxf(-1, b.opinion - 0.2); return "You promised me %s. I waited the whole day, you know." % Goods.info(p.what).n.to_lower()
	if m.has("quarrel") and today > int(m.quarrel) and b.opinion > -0.75 and b.kind + 0.3 > b.temper: m.erase("quarrel"); b.opinion = maxf(b.opinion, 0.0) + 0.05; return "About the other day... I was too loud. Sorry. Let us forget it."
	if proud(b, today): Goods.give("sweets") if not m.get("sweet", -1) == today and Goods.info("sweets").size() > 0 else null; m["sweet"] = today; b.opinion = minf(1, b.opinion + 0.1); return "I got promoted today! Here, take a sweet. No, take two."
	if sick(b, today): return "*cough* Don't come so close. I have fever, I am on the way to the doctor."
	var M: Dictionary = moved().get(str(b.id), {}); if int(M.get("day", -99)) > today - 5 and not m.get("told", -1) == int(M.day): m["told"] = int(M.day); return ("I have new work! I am a %s now." % b.job) if M.has("job") else "We moved house. Boxes everywhere, and nobody knows where the salt is."
	var old := Growth.remembered(b); if old != "" and int(m.get("story", -99)) < today - 6: m["story"] = today; b.opinion = minf(1.0, b.opinion + 0.05); return old
	if m.get("friend", false) and Reply.my_name() != "": return Reply.pick(b, ["%s! I saw you from far.", "%s! Where were you all these days?", "Look who is here. %s!"]) % Reply.my_name()
	return ""
## One place in the list of answers changes with how things stand between you.
func option(n: Npc) -> Array:
	var b := n.brain; var m := Reply.memory(b); if b.opinion < -0.1: return ["sorry", "I am sorry. That was wrong of me"]
	if holding(b): return ["keep", "Here is the %s, as promised" % Goods.info(m.promise.what).n.to_lower()]
	if m.get("friend", false) and (m.get("phone", false) or b.id % 7 == 0) and not m.has("promise"): return ["promise", "Tomorrow I will bring you something"]
	if b.look == "woman_elder" and int(told.get(b.id, -9)) != GameState.day and b.opinion > -0.1: return ["story", "Tell me a story from the old days"]
	return []
var told := {}
static func holding(b: Brain) -> bool: var p: Dictionary = Reply.memory(b).get("promise", {}); return p.size() > 0 and Goods.count(p.what) > 0
func said(n: Npc, k: String) -> Array:
	var b := n.brain; var m := Reply.memory(b)
	match k:
		"sorry":
			if int(m.get("sorry", -1)) == GameState.day: return [Reply.pick(b, ["You said that already. Show it, don't say it.", "Words, words. Give me one day."]), 0.0, "fold"]
			m["sorry"] = GameState.day; GameState.count("sorry"); m.erase("quarrel"); if b.temper > 0.75 and b.kind < 0.4: return ["Sorry will not repair it. But I heard you.", 0.12, "fold"]
			return [Reply.pick(b, ["All right. Everybody has a bad day. Finished.", "It takes courage to say that. Come, forget it.", "Hm. Okay. But not a second time."]), maxf(0.3, 0.05 - b.opinion), "greet"]
		"promise":
			var L := GIFTS.filter(func(id): return Goods.info(id).size() > 0); var id: String = L[absi(hash([b.id, GameState.day])) % L.size()]; m["promise"] = {"what": id, "day": GameState.day + 1}; GameState.toast.emit("A promise", "%s for %s, by tomorrow night." % [Goods.info(id).n, b.name])
			return ["%s? For me? I will wait for you tomorrow. Don't forget!" % Goods.info(id).n, 0.05, "greet"]
		"keep":
			if not holding(b): return ["Where is it? In your other pocket?", 0.0, "laugh"]
			Goods.take(m.promise.what); m.erase("promise"); m["kept"] = int(m.get("kept", 0)) + 1; GameState.count("kept"); return [Reply.pick(b, ["You really came. People say many things, you did it.", "I told them you would come! I told them."]), 0.35, "greet"]
	return ["", 0.0, "talk"]
# --- circles of friends --------------------------------------------------------------------
## People of like age who like company sit together in the evening, always at their own place.
static func circles(C: Citizens) -> void:
	var by := {}
	for b in C.all:
		b.circle = []; if b.social <= 0.45 or b.visitor or b.home == Vector3.INF or b.job in Citizens.LATE or b.job == "police": continue
		var k := "%d %s" % [Citizens.stage(b), Citizens.woman(b)]; if not by.has(k): by[k] = []
		by[k].append(b)
	for k in by:
		var L: Array = by[k]; L.sort_custom(func(x, y): return x.home.x + x.home.z * 0.5 < y.home.x + y.home.z * 0.5); var i := 0
		while i + 2 < L.size():
			var g: Array = L.slice(i, i + 3 + absi(hash(L[i].id)) % 3); i += g.size(); if g.size() < 3: break
			var r := RandomNumberGenerator.new(); r.seed = hash(g[0].id); var f := C._food(g[0].home); var at: Vector3 = C._kerb(Life.front(f, 2.5)) if f.size() > 0 and r.randf() < 0.6 else C._out(g[0].home, r, 90); var nm := Life.title(f) if f.size() > 0 else "the corner"; var hr := r.randf_range(17.4, 19.2)
			var ids := g.map(func(q): return q.id); for b in g: b.circle = [ids, hr, at, nm]; for o in g: if o != b: b.friends[o.id] = maxf(b.know(o), 0.72)
static func meets(b: Brain, day: int) -> bool: return b.circle.size() > 0 and absi(hash([b.circle[0][0], day])) % 5 < 3 and not dice(b, "miss", day, 6)
# --- a plan for a special day ---------------------------------------------------------------
## Changes the usual plan of the day. add is the same list the plan is made of.
static func special(b: Brain, C: Citizens, o: Array, r: RandomNumberGenerator) -> void:
	var day := GameState.day
	if sick(b, day):
		o.clear(); o.append([0.0, "home", "is asleep", b.home, "home"]); var h := C._near(["hospital", "pharmacy"], b.home, null)
		if h.size() > 0 and dice(b, "ill", day, 45): o.append([9.0 + r.randf() * 2.0, "work", "waits for the doctor", Life.front(h, 0.6), Life.title(h)]); o.append([11.8 + r.randf(), "home", "rests with fever", b.home, "home"])
		else: o.append([7.0, "home", "rests with fever", b.home, "home"])
		o.append([13.0, "home", "drinks hot rasam", b.home, "home"]); o.append([20.5, "home", "is asleep", b.home, "home"])
		return
	if Fair.festival(day) != "" and not b.job in ["police", "street vendor", "doctor", "nurse", "driver"] and not b.visitor:
		var S: Array = C._sights; if S.size() > 0 and b.id % 3 != 0: var s: Array = S[b.id % S.size()]; _put(o, 7.2 + r.randf() * 1.5, 1.3, ["street", "prays near", C._kerb(s[1]), s[0]], b)
		_put(o, 17.0 + r.randf(), 2.2, ["street", "looks at the festival lights in", C._out(Vector3(C.P.head.spawn[0], 0, C.P.head.spawn[2]), r, 120), "the main street"], b)
	if meets(b, day): _put(o, float(b.circle[1]) + r.randf() * 0.2, 1.3, ["street", "sits with friends at", b.circle[2], b.circle[3]], b)
## Puts something into the plan and takes up afterwards what was going on.
static func _put(o: Array, h: float, long: float, q: Array, b: Brain) -> void:
	var was: Array = [0.0, "home", "is at home", b.home, "home"]; for x in o: if float(x[0]) <= h + long: was = x
	for i in range(o.size() - 1, 0, -1): if float(o[i][0]) >= h and float(o[i][0]) <= h + long: o.remove_at(i)
	o.append([h, q[0], q[1], q[2], q[3]]); o.append([h + long, was[1], was[2], was[3], was[4]]); o.sort_custom(func(x, y): return x[0] < y[0])
# --- a life that changes --------------------------------------------------------------------
static func apply_job(b: Brain) -> void: var M: Dictionary = moved().get(str(b.id), {}); if M.has("job"): b.job = str(M.job)
static func apply_home(b: Brain) -> void: var h = moved().get(str(b.id), {}).get("home"); if h is Array and h.size() == 3: b.home = Vector3(h[0], h[1], h[2])
func morning() -> void:
	_hi.clear(); var C: Citizens = main.traffic.citizens; if C == null or C.all.is_empty(): return
	var r := RandomNumberGenerator.new(); r.seed = hash([World.P.id, GameState.day, "life"]); var M := moved(); while M.size() > 60: M.erase(M.keys()[0])
	for k in (30 if r.randf() < 0.5 else 0):
		var b: Brain = C.all[r.randi() % C.all.size()]; if not SWAP.has(b.job) or b.away() or M.has(str(b.id)): continue
		var to: String = SWAP[b.job][r.randi() % SWAP[b.job].size()]; var w: Array = C.all.filter(func(q): return q.job == to and q.work.size() > 0); if w.is_empty(): continue
		M[str(b.id)] = {"job": to, "day": GameState.day}; b.job = to; b.work = w[r.randi() % w.size()].work; _tell(b, "I have new work. From today I am a %s!" % to); C.plan(b); break
	for k in (30 if r.randf() < 0.4 else 0):
		var b: Brain = C.all[r.randi() % C.all.size()]; var o: Brain = C.all[r.randi() % C.all.size()]; if b.away() or b.home == Vector3.INF or o.home == Vector3.INF or b.home.distance_to(o.home) < 60: continue
		var at := Nav.doorstep(World.P, o.home + Vector3(3, 0, 3)); if at == Vector3.INF: continue
		for id in [b.id] + b.family.keys(): if C.by_id.has(int(id)): var q: Brain = C.by_id[int(id)]; var d: Dictionary = M.get(str(q.id), {}); d["home"] = [at.x, at.y, at.z]; d["day"] = GameState.day; M[str(q.id)] = d; q.home = at; C.plan(q)
		_tell(b, "We moved house! Come and see. Bring your own chair."); break
	for c in Reply.contacts():
		var b: Brain = C.by_id.get(int(c.id)); if b == null: continue
		if proud(b, GameState.day): Phone.msg(c.name, "I got promoted!! Sweets for everybody. Where are you?")
		elif sick(b, GameState.day) and dice(b, "ill", GameState.day, 45): Phone.msg(c.name, "Fever since the night. Going to the doctor today. Everything tastes like cardboard.")
		var p: Dictionary = Reply.memory(b).get("promise", {}); if p.size() > 0 and int(p.day) == GameState.day: Phone.msg(c.name, "You remember? %s, today!" % Goods.info(p.what).n)
func _tell(b: Brain, t: String) -> void: if Reply.memory(b).get("phone", false): Phone.msg(b.full if b.full != "" else b.name, t)
# --- a power cut -----------------------------------------------------------------------------
func dark(on: bool) -> void:
	for l in _lamps: if is_instance_valid(l): l.queue_free()
	_lamps.clear(); var k := 0; var p: Vector3 = main.player.global_position
	for n in main.traffic.people:
		if not is_instance_valid(n) or n.named != "" or n.dead or n.state != "act" or n.partner != null or n.global_position.distance_to(p) > 35: continue
		k += 1; if k > 6: return
		n._leave(); n.state = "act"; n._t = randf_range(5, 9); n.action = "look_around"; n.rig.act = "lookup" if on else "greet"; get_tree().create_timer(0.3 + k * 0.7, false).timeout.connect(_cry.bind(n, on))
		if on and _lamps.size() < 3: var L := OmniLight3D.new(); L.light_color = Color(0.85, 0.92, 1.0); L.omni_range = 5.0; L.light_energy = 1.3; L.shadow_enabled = false; L.position = Vector3(0.2, 1.3, 0.45); n.add_child(L); _lamps.append(L); n.rig.hold("phone"); n.rig.act = "scroll"
func _cry(n: Npc, on: bool) -> void: if is_instance_valid(n) and not n.dead: n.bark(DARK[randi() % DARK.size()] if on else LIGHT[randi() % LIGHT.size()])
# --- friends see you first --------------------------------------------------------------------
func _process(dt: float) -> void:
	if main.state != main.PLAY or main.player == null: return
	_t -= dt; if _t > 0 or main.partner or main.player.vehicle or main.traffic.law.stars() > 0: return
	_t = 1.5
	for n in main.traffic.people:
		if not is_instance_valid(n) or n.named != "" or n.dead or not n.state in ["act", "commute"] or n.partner or _hi.has(n.brain.id) or n.global_position.distance_to(main.player.global_position) > 6.0: continue
		var b: Brain = n.brain; var M: Dictionary = GameState.more.get("minds", {}); var m: Dictionary = M.get(str(b.id), {}); var t := ""
		if proud(b, GameState.day): t = PROUD[randi() % 3]
		elif sick(b, GameState.day): t = COUGH[randi() % 3]
		elif m.get("friend", false) and b.opinion > 0.0: t = "%s%s! Come, talk." % [Brain.HELLO.get(World.P.head.state, "Namaste"), " " + Reply.my_name() if Reply.my_name() != "" else ""]
		elif b.opinion < -0.4 and m.size() > 0: t = "You. I have not forgotten."
		if t == "": continue
		_hi[b.id] = true; n.bark(t); if b.opinion > 0 and n.state == "act": n.rig.act = "greet"
		_t = 8.0; return
