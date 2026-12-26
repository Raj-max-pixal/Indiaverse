class_name Npc extends AnimatableBody3D
## The body of one person. Brain decides, this carries it out: walking the real streets, using places, talking, fighting, helping, running away.
const SKINS := [Color(0.92, 0.76, 0.64), Color(0.78, 0.62, 0.51), Color(0.64, 0.49, 0.40), Color(0.85, 0.69, 0.57)]
const LOOKS := {
	"man_shirt": {"top": [Color(0.45, 0.65, 0.90), Color(0.92, 0.85, 0.72), Color(0.85, 0.45, 0.40), Color(0.60, 0.80, 0.62), Color(0.72, 0.56, 0.32)], "bottom": [Color(0.18, 0.18, 0.22), Color(0.36, 0.28, 0.20), Color(0.30, 0.34, 0.42)]},
	"man_formal": {"top": [Color(0.90, 0.92, 0.95), Color(0.62, 0.74, 0.90), Color(0.80, 0.72, 0.60), Color(0.70, 0.80, 0.72), Color(0.46, 0.52, 0.64)], "bottom": [Color(0.20, 0.20, 0.24), Color(0.34, 0.29, 0.24), Color(0.24, 0.28, 0.38)]},
	"man_tee": {"top": [Color(0.70, 0.20, 0.17), Color(0.17, 0.19, 0.23), Color(0.88, 0.87, 0.83), Color(0.18, 0.38, 0.32), Color(0.85, 0.62, 0.20), Color(0.24, 0.36, 0.58)], "bottom": [Color(0.32, 0.40, 0.56), Color(0.22, 0.24, 0.30), Color(0.50, 0.46, 0.38)]},
	"man_veshti": {"top": [Color(0.98, 0.97, 0.93), Color(0.70, 0.84, 0.95), Color(0.97, 0.88, 0.66)], "bottom": [Color(0.98, 0.97, 0.94)], "accent": [Color(0.75, 0.10, 0.12), Color(0.10, 0.40, 0.18), Color(0.78, 0.58, 0.15)]},
	"woman_sari": {"bottom": [Color(0.78, 0.10, 0.22), Color(0.08, 0.42, 0.38), Color(0.55, 0.16, 0.48), Color(0.95, 0.55, 0.10), Color(0.12, 0.24, 0.55)], "top": [Color(0.95, 0.74, 0.22)], "accent": [Color(0.90, 0.68, 0.20), Color(0.20, 0.45, 0.30), Color(0.85, 0.80, 0.70)]},
	"woman_elder": {"bottom": [Color(0.55, 0.42, 0.30), Color(0.36, 0.42, 0.50), Color(0.45, 0.22, 0.24), Color(0.80, 0.76, 0.66)], "top": [Color(0.70, 0.55, 0.30)], "accent": [Color(0.72, 0.66, 0.56), Color(0.42, 0.34, 0.30)]},
	"woman_tee": {"top": [Color(0.86, 0.84, 0.80), Color(0.82, 0.50, 0.20), Color(0.30, 0.34, 0.50), Color(0.62, 0.20, 0.30), Color(0.40, 0.56, 0.50)], "bottom": [Color(0.32, 0.40, 0.56), Color(0.20, 0.22, 0.28)]},
	"woman_kurta": {"top": [Color(0.95, 0.42, 0.45), Color(0.25, 0.60, 0.62), Color(0.96, 0.78, 0.30), Color(0.58, 0.45, 0.78)], "bottom": [Color(0.95, 0.93, 0.88), Color(0.16, 0.16, 0.22)], "accent": [Color(0.98, 0.92, 0.80), Color(0.85, 0.20, 0.35)]},
	"woman_salwar": {"top": [Color(0.20, 0.48, 0.56), Color(0.90, 0.56, 0.36), Color(0.70, 0.14, 0.24)], "bottom": [Color(0.95, 0.93, 0.88), Color(0.16, 0.16, 0.22)], "accent": [Color(0.98, 0.92, 0.80), Color(0.95, 0.72, 0.24)]},
	"man_kurta": {"top": [Color(0.96, 0.95, 0.90), Color(0.70, 0.84, 0.95), Color(0.86, 0.62, 0.24)], "bottom": [Color(0.96, 0.95, 0.90)], "accent": [Color(0.85, 0.84, 0.78)]},
	"man_lungi": {"top": [Color(0.70, 0.84, 0.95), Color(0.92, 0.85, 0.72), Color(0.60, 0.80, 0.62)], "bottom": [Color(0.20, 0.34, 0.56), Color(0.52, 0.16, 0.20), Color(0.18, 0.42, 0.34)], "accent": [Color(0.14, 0.18, 0.30)]},
	"man_work": {"top": [Color(0.72, 0.72, 0.70), Color(0.60, 0.62, 0.66)], "bottom": [Color(0.26, 0.38, 0.62), Color(0.42, 0.44, 0.48)]},
}
const BARK := {"shout": ["Hey! What are you doing?", "Are you mad?", "Aiyo! Stop that!", "Somebody stop this!"], "flee": ["Run!", "Aiyo! Help!", "Move, move!"], "cower": ["Please, no!", "Don't hurt me!"], "fight": ["Come on then!", "You picked the wrong person!", "Try that again!"], "call_police": ["Hello, police? Come fast!", "Police station? There's trouble here!"], "film": ["This is going online!", "Did you all see that?", "I'm recording this!"], "help": ["Are you okay? Slowly, slowly.", "Bring some water!", "Hold my hand, get up."], "chase": ["Thief! Catch that one!", "Stop! Give it back!"], "arrest": ["Stop right there!", "Police! Don't move!"], "near": ["Look where you're going!", "Slow down, boss!", "Is this a race track?"], "angry_driver": ["My vehicle! Get out!", "Who will pay for this?", "Are you blind?"], "sell": ["Hot, hot! Come, come!", "Fresh! Just ten rupees!", "Last few pieces!"], "hail_auto": ["Auto! Auto!"], "thanks": ["Thank you! You saved my bag!", "What a brave person!"]}
signal acted(what: String)
var brain: Brain
var named := ""                  # non-empty for mission characters: they stay put
var rig: CharacterRig
var mgr: Traffic
var player: Player
var state := "act"               # act, go, stand, talk, down, or a reaction
var action := "walk"
var e := -1                      # street edge being walked
var dirn := 1
var s := 0.0
var side := 1.0
var goal := Vector3.ZERO
var speed := 1.3
var spot: Array = []             # claimed place [kind, position, yaw]
var partner: Npc = null
var target: Node3D = null        # who or what a reaction is about
var post: Array = []             # vendors return to their own stall
var stolen := false
var _t := 0.0
var _heading := 0.0
var _lod := 0
var _dodge := 0.0
var _wait := false
var _rng := RandomNumberGenerator.new()
var _hit := 0.0
var _slide := Vector3.ZERO
var _arrest := 0.0
var _greeted := 0.0
var _far := Vector3.ZERO
var _say: Bubble
var script_: Array = []          # the conversation this person started: [who, line, mood]
var turn := 0
var turn_t := 0.0
var mood := ""                   # gesture while speaking, "" while listening
var job := {}                    # notes of the trade's own routine, see Work
var break_ := 0.0                # seconds of rest before work goes on
var _task: Array = []
var ride: TrafficCar = null      # vehicle this person is getting into

## The clothes and faces of those who are about, so that a newcomer is somebody else.
static func _others(b: Brain) -> Array:
	var o := []; if not b.tints.is_empty(): return o
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("npc"): if n is Npc and n.brain and n.is_inside_tree() and (b.pos == Vector3.ZERO or n.global_position.distance_squared_to(b.pos) < 1600): o.append(n.brain.tints)
	return o
static func make(b: Brain, name_ := "") -> Npc:
	var n := Npc.new(); n.brain = b; b.npc = n; n.named = name_; n._rng.seed = b.id; for i in 1 + LOOKS[b.look].size(): n._rng.randi()
	var t := People.dress(b, _others(b)); if t.who.m in ["full", "full_g"] and b.job in ["police", "traffic police"]: t.who.m = "short"
	if b.job in ["doctor", "nurse"]: t.top = Color(0.95, 0.96, 0.97) if b.job == "doctor" else Color(0.62, 0.80, 0.88)
	if Work.LOOK.has(b.job): t.top = Work.LOOK[b.job]
	if b.job == "student" and absi(b.id) % 3 > 0 and GameState.hour > 7 and GameState.hour < 17 and b.look in ["man_shirt", "woman_tee", "man_formal"]: t.top = Color(0.90, 0.92, 0.95); t.bottom = Color(0.09, 0.12, 0.24)      # uniform on class days
	if b.job == "police": t.top = Color(0.62, 0.50, 0.30); t.bottom = Color(0.58, 0.46, 0.28)
	n.rig = CharacterRig.make(b.look, t); n.add_child(n.rig); n.rig.scale = Vector3.ONE * n._rng.randf_range(0.95, 1.05); n.rig.stride("elder" in b.look or b.job == "retired", b.brave, 1.0 - b.kind if b.job != "retired" else 0.3, float(n.rig.tints.get("who", {}).get("w", [1, 1, 0])[2]), b.id); n.speed = n._rng.randf_range(1.0, 1.55) * (0.8 if b.look in CharacterRig.SKIRTS else 1.0); if name_ == "" and GameState.hour > 6.0 and GameState.hour < 21.0: Folk.give(n.rig, Folk.load_for(b))
	return n
func haul_() -> String: return rig.haul if rig else ""
func _ready() -> void:
	sync_to_physics = false; collision_layer = 4; collision_mask = 0; add_to_group("npc"); add_to_group("interactable"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; if brain.job in ["police", "traffic police", "postman", "security guard"]: rig.wear_cap()
	var c := CollisionShape3D.new(); var q := CapsuleShape3D.new(); q.radius = 0.26; q.height = 1.65; c.shape = q; c.position.y = 0.83; add_child(c)

# --- streets ------------------------------------------------------------------
static func lane(p: Place, e_: int, s_: float, d: int, sd: float) -> Vector3:
	var a := p.along(e_, s_, d); var w := p.ewidth(e_); var n: Vector3 = a[1].cross(Vector3.UP).normalized(); var q: Vector3 = a[0] + n * sd * ((w / 2 + 0.85) if p.epaved(e_) else maxf(0.3, w / 2 - (0.15 if w > 5.5 else 0.45))); if not p.ebridge(e_): q.y = p.height(q.x, q.z) + (0.15 if p.epaved(e_) else 0.04)
	else: q = a[0] + n * sd * maxf(0.2, w / 2 - 0.35); return q      # keep to the deck
	if Nav.at(p, q) >= 0:      # a house stands on the footpath here: walk closer to the street
		for x in [w / 2 - 0.1, w / 2 - 0.8, w / 2 - 1.6, 0.0]: var c: Vector3 = a[0] + n * sd * maxf(0.0, x); if Nav.at(p, c) < 0: q = Vector3(c.x, p.height(c.x, c.z) + 0.04, c.z); break
	return q
func place(e_: int, s_: float, d: int) -> void: e = e_; s = s_; dirn = d; side = 1.0 if _rng.randf() < 0.5 else -1.0; global_position = lane(World.P, e, s, dirn, side); var t: Vector3 = World.P.along(e, s, dirn)[1]; _heading = atan2(t.x, t.z); rotation.y = _heading; _ahead(); _think()
var _away := Vector3.FORWARD
func _ahead() -> void:           # next point to walk to; at a corner, pick another street
	var P := World.P; s += 5.0
	if e < 0: goal = global_position + _away * 6; goal.y = P.height(goal.x, goal.z); return
	if s >= P.elen[e]:
		var o: Array[int] = []; for q in P.nodes[P.enode(e, 1 if dirn > 0 else 0)]: if q / 2 != e and P.ecls(q / 2) <= 11 and P.ecls(q / 2) > 0: o.append(q)
		if o.is_empty(): dirn = -dirn; s = minf(3, P.elen[e]); side = -side
		else: var q: int = o[_rng.randi() % o.size()]; e = q / 2; dirn = 1 if q % 2 == 0 else -1; s = minf(4.0 + 0.5 * P.ewidth(e), P.elen[e] * 0.5); if _rng.randf() < 0.3: side = -side
	goal = lane(P, e, s, dirn, side)
	if s > 6 and s < P.elen[e] - 6 and P.on_road(goal, -0.3, e): var o := lane(P, e, s, dirn, -side); if not P.on_road(o, -0.3, e): side = -side; goal = o      # the kerb here belongs to another carriageway
func _resume() -> void:          # back to the nearest street
	if named == "" and brain.trail.is_empty() and Citizens.now(brain)[1] == "field" and Citizens.due(brain) == brain.step and global_position.distance_to(brain.field) < 14: till(global_position); return
	if brain.visitor: _leave(); _think(); return
	var b := World.P.nearest(global_position, 11, 3); if b[0] >= 0: e = b[0]; s = b[1] if dirn > 0 else World.P.elen[e] - b[1]; s = maxf(0, s); goal = lane(World.P, e, s, dirn, side)
	_leave(); _think()
func _leave() -> void:
	if spot.size() > 0: mgr.taken.erase(spot[1]); spot = []
	if partner and is_instance_valid(partner) and partner.partner == self: partner.partner = null; partner._t = minf(partner._t, 0.6)
	job.erase("on"); partner = null; script_ = []; mood = ""; ride = null; rig.sit = 0; rig.cross = 0; rig.position = Vector3.ZERO

# --- choosing -----------------------------------------------------------------
func _think() -> void:
	if named != "": state = "stand"; return
	if mgr.law.stars() == 0 and mgr.citizens.send(self): return      # the day's plan comes first
	if brain.job == "fisher" and _shore(): return
	if Work.ready_for(self) and _work(): return
	if e >= 0 and not brain.visitor and post.is_empty() and World.P.on_road(global_position, -0.6): _leave(); action = "walk"; state = "act"; rig.act = ""; rig.hold(""); _t = 3.0; return      # never stop in the middle of the road
	var near := {}; for q in World.spots: if q[1].distance_squared_to(global_position) < 1100 and not mgr.taken.has(q[1]) and (q[0] != "vendor" or post == q): near[q[0]] = q
	if brain.visitor: var q := mgr.view_spot(global_position); if q.size() > 0: near["view"] = q
	var pal := _pal(); var a := brain.choose(near, pal != null); if post.size() > 0 and global_position.distance_to(post[1]) > 1.5: a = "sell"
	elif pal and post.is_empty() and brain.know(pal.brain) > 0.4 and _rng.randf() < 0.45: a = "chat"      # people who know each other stop for a word
	_do(a, near, pal)
## One piece of the trade's work: walk there, do it, ask for the next.
func _work() -> bool:
	var w := Work.next(self); if w.is_empty(): return false
	_leave(); _task = w; state = "task"; action = brain.job; goal = Nav.free_(World.P, w[0]); goal.y = global_position.y; rig.act = ""; rig.hold(w[2]); _t = 14.0 + global_position.distance_to(goal) * 1.6; mgr.stats["work"] = mgr.stats.get("work", 0) + 1; return true
## Fishers work at the edge of the water: mend the net, carry the basket, call out the catch.
func _shore() -> bool:
	if DayNight.dark(): return false
	var o := World.spots.filter(func(q): return q[0] == "wade" and q[1].distance_to(global_position) < 45); if o.is_empty(): return false
	var k := int(job.get("n", 0)) + 1; job["n"] = k; var q: Array = o[_rng.randi() % o.size()]; var up: Vector3 = Vector3(sin(q[2]), 0, cos(q[2])) * -_rng.randf_range(4, 7); var at: Vector3 = q[1] + up if k % 3 == 1 else global_position; e = -1
	_leave(); _task = [at, ["shout", "kneel", "kneel"][k % 3], "load", "", [3.0, 9.0, 12.0][k % 3], "Meen! Fresh fish, just now from the sea!" if k % 3 == 0 and _rng.randf() < 0.6 else "", q[2] + (PI if k % 3 == 0 else 0.0)]; state = "task"; action = "fisher"; goal = at; rig.act = ""; rig.hold("load" if k % 3 == 1 else ""); _t = 40.0; mgr.stats["work"] = mgr.stats.get("work", 0) + 1; return true
func _pal() -> Npc:
	for o in mgr.people: if o != self and o.named == "" and o.partner == null and (o.state == "commute" or o.state == "act") and o.action in ["walk", "stroll", "wait", "stand", "look_around", "phone_scroll", "check_time"] and o.global_position.distance_squared_to(global_position) < 150 and o.brain.job != "police": return o
	return null
func _do(a: String, near := {}, pal: Npc = null) -> void:
	_leave(); action = a; var d: Array = Brain.DO[a]; _t = _rng.randf_range(d[3], d[4]); state = "act"; rig.act = ""; rig.hold(d[1])
	if a == "chat" and pal: partner = pal; pal._leave(); pal.partner = self; script_ = Talk.chat(brain, pal.brain); turn = 0; turn_t = 0; _t = 90; pal.script_ = []; mood = ""; pal.mood = ""; pal.action = "chat"; pal.state = "act"; pal._t = _t + 0.5; pal.rig.hold(""); goal = pal.global_position
	elif d[2] != "":
		var q: Array = post if d[2] == "vendor" and post.size() > 0 else near.get(d[2], [])
		if q.is_empty():
			action = "walk"
		else:
			spot = q
			mgr.taken[q[1]] = self
			state = "go"
			goal = q[1]
	elif a in Brain.MOVING: rig.act = d[0]
	else:
		rig.act = d[0]; if a == "hail_auto": mgr.hail(self)
		if a == "sit_ground": goal = global_position
var legs := PackedVector3Array()      # the rest of the way, point by point
func follow(w: PackedVector3Array, door: Vector3) -> void: _leave(); e = -1; legs = w; legs.append(door); action = "walk"; state = "commute"; goal = legs[0]; legs.remove_at(0); _t = 900; _held = 0.0; rig.act = ""; rig.hold("bag" if _rng.randf() < 0.4 else "")
func till(at: Vector3) -> void: _leave(); e = -1; action = "farm"; state = "act"; goal = at; _t = _rng.randf_range(14, 30); rig.act = "sweep"; rig.hold("broom"); _heading += _rng.randf_range(-1.2, 1.2)      # a farmer at work
func say(k: String) -> void: var h := Local.shout(k, _rng); bark(h if h != "" and _rng.randf() < 0.75 else BARK[k][_rng.randi() % BARK[k].size()])
func bark(t: String, keep := 2.8) -> void:
	if not _say: _say = Bubble.on(self, 2.05)
	_say.put(t, keep); Sfx.at("talk", global_position, -4, _rng.randf_range(0.85, 1.25)); var far := global_position.distance_to(player.global_position) if player else 99.0; Voice.say(t, brain.id, brain.look.begins_with("woman"), clampf(1.0 - far / 11.0, 0, 0.8))

# --- the player and the world acting on this person ---------------------------
func prompt() -> String:
	if (dead or state == "down") and purse != 0 and named == "": return "Search " + brain.name
	if dead: return ""
	if state == "hurt": return "Help " + brain.name if not has_meta("aided") else ""
	return "" if brain.job in ["goon", "clerk"] or state in ["held", "carried", "puppet", "flee", "down", "fight", "arrest", "steal", "cower"] else ("Help " + brain.name if named == "" and mgr and mgr.get_parent().tasks.asks(self) else "Talk" + (" to " + named if named != "" else ""))
var mate: Npc = null                 # who this person was chatting with when you walked up
func interact(p: Player) -> void:
	player = p; if dead or state == "down" and named == "": mgr.search(self); return
	if state == "hurt": mgr.get_parent().aid.help(self); return
	if named != "": Missions.current.talk_to(self); return
	if mgr.get_parent().tasks.asks(self): mgr.get_parent().tasks.hear(self); return
	if mgr.get_parent().social.refuses(self): return
	var pal: Npc = partner if action == "chat" and state == "act" and is_instance_valid(partner) else null
	_leave(); mate = pal; state = "talk"; _t = 90.0; rig.act = "greet" if brain.opinion > 0.3 else "talk"; rig.hold(""); mgr.get_parent().converse(self); brain.opinion = minf(1.0, brain.opinion + 0.07); brain.needs.social = maxf(0, brain.needs.social - 0.3)
func _after_fall() -> void:      # up again: what now?
	var by = fi.get("by"); fi.erase("by"); fi["stun"] = 0.5
	if wound > 0 and brain.job in ["police", "goon"] and brain.health > 40.0 and get_meta("foe", null) is Node3D: _start("arrest" if brain.job == "police" else "fight", get_meta("foe"), global_position); return
	if wound > 0: _suffer(); return
	if fi.get("quit", false) or brain.health <= 0: brain.health = maxf(brain.health, 45); fi = {}; rig.lame = 0.6; set_meta("sore", 20.0); _start("flee", player, player.global_position); return
	brain.health = maxf(brain.health, 20)
	if by is Node3D and is_instance_valid(by) and (brain.fights() or brain.job == "goon") and by.global_position.distance_to(global_position) < 9.0:
		_start("fight", by, by.global_position); if _rng.randf() < 0.6: bark(["Now I am angry!", "Is that all?", "You will be sorry!"][_rng.randi() % 3])
	else: brain.health = maxf(brain.health, 45); if brain.opinion < -0.2: _start("flee" if brain.brave < 0.7 else "call_police", player, player.global_position)
func scare(p: Vector3, r: float) -> void: if named == "" and state == "act" and global_position.distance_to(p) < r * 0.6: rig.flinch()
## Something happened nearby. who caused it, victim is the person hurt.
func perceive(ev: String, at: Vector3, who: Node3D, victim: Npc = null) -> void:
	if named != "" or state in ["down", "arrest", "steal", "fight", "help", "hurt", "held", "carried", "puppet"] or has_meta("aid") or victim == self: return
	var d := global_position.distance_to(at); if d > 32: return
	if ev != "horn":
		var st := World.place_name(at); var word: String = Talk.NEWS_WORD.get(ev, "made trouble"); var you := who is Player
		brain.learn({"what": word, "text": ("Somebody %s near %s." if you or ev in ["theft", "crash"] else "There was trouble near %s: somebody %s.") % ([word, st] if you or ev in ["theft", "crash"] else [st, word]), "you": you, "bad": true, "seen": true, "t": Talk.clock})
	if victim: brain.opinion = maxf(-1, brain.opinion - 0.25) if who is Player else brain.opinion
	_start(brain.react(ev, d, false), who, at, victim)
func _start(k: String, who: Node3D, at: Vector3, victim: Npc = null) -> void:
	if k == "arrest" and who is Player and mgr.law.stars() == 0: k = "shout"      # officers near only tell you to stop
	if k == "ignore" or state in ["carried", "puppet"]: return
	if k != "fight": fi.erase("blow"); rig.wind = 0.0
	if k == "call_police" and has_meta("aid"): remove_meta("aid")
	if k == "flinch": rig.flinch(); Around.mood(self, "shock"); return
	Around.mood(self, Around.of(k))
	_leave(); target = who; _far = at; rig.hold(""); state = k; rig.act = {"shout": "shout", "cower": "cower", "call_police": "call", "film": "film", "watch": "look"}.get(k, ""); _t = {"flee": 8.0, "cower": 6.0, "shout": 3.5, "call_police": 5.0, "film": 10.0, "watch": 9.0, "help": 14.0, "fight": 16.0, "chase": 14.0, "arrest": 60.0}.get(k, 4.0) * _rng.randf_range(0.8, 1.2); acted.emit(k)
	if k in ["call_police", "film"]: rig.hold("phone")
	if k == "arrest": rig.hold("lathi")
	if k == "help": target = victim if victim else null; if not target: state = "watch"
	if k == "flee": _flee_from(at)
	if k in BARK and _rng.randf() < 0.75: say(k)
func _flee_from(at: Vector3) -> void:
	_away = ((global_position - at) * Vector3(1, 0, 1)).normalized(); if e < 0: _ahead(); return
	var d := (global_position - at) * Vector3(1, 0, 1); var P := World.P; var t: Vector3 = P.along(e, s, dirn)[1]; if t.dot(d) < 0: dirn = -dirn; s = P.elen[e] - s
	_ahead()
var dead := false
var purse := -1                 # rupees in the pocket; -1 = nobody looked yet
## A bullet. Mission people are never hurt.
var fi := {}                     # what a fighter keeps in mind, see Fight.think
var wound := 0                   # bullets that hit
var crawl := false
var _shot_at := -9999
var _bleed := 0.0
## Hurt too badly to go on: limps or crawls away from the danger, then sits down, holds the place and calls for help until the ambulance comes.
func _suffer() -> void:
	if dead: return
	_leave(); state = "hurt"; _t = 260.0; _bleed = _rng.randf_range(4.0, 7.0); rig.hold(""); rig.act = "wounded"; crawl = brain.health < 36.0; e = -1; Around.mood(self, "sad"); acted.emit("hurt")
	bark(["Aah... it hurts!", "I am hit! Help me!", "Somebody... please...", "Amma! My leg!"][_rng.randi() % 4], 3.5); if mgr and mgr.get_parent().get("aid"): mgr.get_parent().aid.hurt(self)
func _shift(v: Vector3) -> void: var to := global_position + v; if Nav.at(World.P, to) < 0: global_position = to
func on_shot(by: Node3D, dmg: float, dir: Vector3) -> void:
	if dead or state == "carried": return
	if by is Player: player = by
	if named != "": rig.flinch(); return
	if not Fight.adult(self): _start("flee", by, by.global_position); return      # children are never hurt
	var same := Engine.get_physics_frames() - _shot_at < 4; _shot_at = Engine.get_physics_frames()
	rig.flinch(); Sfx.at("hit", global_position, -2, 0.7); if not same: wound += 1
	brain.health = brain.health - dmg if wound > 1 else maxf(brain.health - dmg, 14.0)      # the first bullet always injures, the next ones can kill
	if by is Player: brain.opinion = -1.0; brain.set_meta("shot_by_you", true)
	var cop := brain.job == "police"; if not same: mgr.crime("assault_police" if cop else "assault", by, global_position)
	if brain.health <= 0: die(by, dir); return
	if same and state == "down": return
	if brain.health > 100.0: rig.play("stagger", 0.6); _start("arrest", by, by.global_position); return      # a vest of the special unit
	set_meta("foe", by); _far = by.global_position; if state == "hurt" or state == "down": crawl = true
	_fall(dir * 2.0, 1.6 if cop or brain.job == "goon" else 2.4); mgr.event("hurt", global_position, by, self)
func _show_aim() -> void: rig.hold("pistol"); rig.act = "aim"; if player: rig.aim = 0.0
func die(by: Node3D, dir: Vector3) -> void:
	if dead: return
	dead = true; brain.gone = true; brain.health = 0; remove_from_group("npc"); if stolen: mgr.recovered(self, by)
	_fall(dir * 3.0, 1e9); collision_layer = 0; mgr.killed(self, by)
func on_punched(p: Node3D, power := 1.0, down_ := false) -> void:
	if dead or state == "carried": return
	if not Fight.adult(self): return
	if state == "down" and brain.health <= 0 and p is Player and named == "": brain.health -= 25 * power; if brain.health < -70: die(p, (global_position - p.global_position).normalized()); return
	rig.flinch(); Sfx.at("hit", global_position, -4, 1.0); if p is Player: player = p
	if named != "": GameState.toast.emit(named, "Aiyo! What was that for?"); return
	if state == "down": return
	if state == "held": return
	if state == "fight" and rig.guard > 0.6 and power < 1.7: rig.guard = 1.0; Sfx.at("hit", global_position, -10, 1.3); brain.health -= 3.0 * power; return      # blocked
	if state == "fight" and _rng.randf() < 0.22 * brain.brave and not down_: rig.guard = 1.0; Sfx.at("hit", global_position, -10, 1.3); return
	var thief := stolen; brain.health -= (30 + _rng.randf() * 12) * power * (0.5 if state == "fight" and brain.health < 150 else 1.0); _reel(p, power); if p is Player and not thief: brain.opinion = maxf(-1, brain.opinion - 0.6)
	if brain.job == "goon" and not thief:      # nobody calls the police for a bully
		if brain.health <= 0 or down_: fi["by"] = p; _fall((global_position - p.global_position).normalized() * (1.8 + 1.6 * power), 12.0 if brain.health <= 0 else 2.2)
		elif state != "fight": _start("fight", p, p.global_position)
		return
	if thief: mgr.recovered(self, p); _fall((global_position - p.global_position).normalized() * 2.5, 12); return
	var cop := brain.job == "police"; mgr.crime("assault_police" if cop else "assault", p, global_position); mgr.event("punch", global_position, p, self)
	if brain.health <= 0: mgr.event("hurt", global_position, p, self); mgr.crime("knockout", p, global_position); fi["by"] = p; if p is Player: mgr.get_parent().fight._won(self)
	if brain.health <= 0: _fall((global_position - p.global_position).normalized() * (2.2 + 1.8 * power), _rng.randf_range(10, 16)); return
	if down_:
		if state != "fight" and brain.fights(): _start("fight", p, p.global_position)
		fi["by"] = p; _fall((global_position - p.global_position).normalized() * (1.8 + 1.4 * power), 2.6); return      # floored, but up again in a moment
	if state != "fight": var k := brain.react("punch", 0.5, true); _start("fight" if cop or brain.fights() else (k if k in ["flee", "cower", "fight", "shout", "call_police"] else "flee"), p, p.global_position)
## The blow is felt: the head turns away or the body folds, and the feet take a step back.
func _reel(p: Node3D, power: float) -> void:
	if state == "down": return
	var a := (global_position - p.global_position) * Vector3(1, 0, 1); a = a.normalized() if a.length() > 0.01 else Vector3.BACK; rig.play("stagger" if power > 1.25 else ("reel" if _rng.randf() < 0.65 else "doubled"), 0.75 if power > 1.25 else 0.5); _shift(a * 0.16 * power); fi["stun"] = maxf(float(fi.get("stun", 0.0)), 0.30 + 0.35 * maxf(0.0, power - 0.7)); fi.erase("blow"); rig.wind = 0.0; rig._punch = -1.0
func struck(from: Vector3, v: float, by: Node3D) -> void:      # hit by a vehicle
	if state == "down": return
	if dead: return
	brain.health -= v * 6; brain.opinion = maxf(-1, brain.opinion - 0.5); Sfx.at("hit", global_position, 0, 0.7); var d := (global_position - from).normalized(); d.y = 0; _fall(d * minf(v, 16) * 0.85 + Vector3.UP * minf(v * 0.22, 3.4), 9 + v); mgr.event("hurt", global_position, by, self); if by is Player: mgr.crime("hit_and_run", by, global_position)
	if brain.health < -45 and named == "": die(by, d)
func _fall(push: Vector3, t: float) -> void:
	_leave(); if player and global_position.distance_squared_to(player.global_position) < 3600 and not rig.rag and rig.is_inside_tree(): rig.rotation.x = 0; rig.top_level = true; rig.force_update_transform(); Ragdoll.start(rig, push * 0.55, push * 0.6, 1.25)
	stolen = false; state = "down"; _t = t; _slide = push; rig.act = ""; rig.hold(""); acted.emit("down"); if push.length() > 0.1: _heading = atan2(-push.x, -push.z)
func jump_aside(from: Vector3, f: Vector3) -> void:
	if state in ["aside", "down", "hurt", "held", "carried", "puppet"] or named != "": return
	_leave(); var q := f.cross(Vector3.UP).normalized(); if q.dot(global_position - from) < 0: q = -q
	state = "aside"; _t = 0.55; goal = global_position + q * 2.6; rig.flinch(); rig.act = ""; if _rng.randf() < 0.6: say("near")
func steal_run() -> void: _leave(); _away = Vector3(sin(_heading), 0, cos(_heading)); stolen = true; state = "steal"; _t = 32; rig.act = ""; rig.hold("bag"); s = maxf(0, s); _ahead()

# --- every frame ---------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if not player: player = get_tree().get_first_node_in_group("player"); if not player: return
	var pp := player.global_position; var d := global_position.distance_squared_to(pp); _lod += 1; var every := 1 if d < 140 else (2 if d < 900 or state in ["fight", "arrest", "hurt"] else (4 if d < 2500 else 6))      # far people think and move in bigger steps
	if rig.rag: _t -= dt; _limp(dt); return
	if (_lod + brain.id) % every: return
	dt *= every; _t -= dt; _hit -= dt; _greeted -= dt; var v := 0.0; var face := _heading; var to := (goal - global_position) * Vector3(1, 0, 1); var down := 0.0; var cr := 0.0
	break_ -= dt
	if d < 120 and brain.folk.size() > 0 and state in ["act", "go", "commute"] and named == "" and _rng.randf() < dt * 0.035: var wd := Folk.words(brain, _rng, rig.haul != "" and v == 0.0 and rig.speed > 0.5); if wd != "": bark(wd)
	match state:
		"task":
			brain.tick(dt)
			if to.length() > 0.45 and not _task.is_empty() and not job.get("on", false):
				if (_lod / every) % 3 == 0: _wait = mgr.car_near(global_position + to.normalized() * 2.5)
				v = 0.0 if _wait else (1.9 if brain.job in ["delivery worker", "tea boy", "newspaper boy"] else speed) * (0.8 if _task[2] == "load" else 1.0); face = atan2(to.x, to.z) + _avoid(pp); if _t <= 0: job["on"] = false; _resume()
			else:
				if not job.get("on", false): job["on"] = true; _t = _task[4]; rig.act = _task[1]; rig.hold(_task[3]); if _task[5] != "" and d < 900: bark(_task[5])
				face = _task[6]
				if _t <= 0: job["on"] = false; rig.act = ""; if e >= 0 or brain.job == "fisher": _think()
				else: _resume()
		"act":
			brain.tick(dt)
			if action in Brain.MOVING:
				if to.length() < 0.5: _ahead()
				else:
					v = {"jog": 3.0, "stroll": 0.8, "phone_walk": 1.0, "carry_load": 0.9, "patrol": 1.1}.get(action, speed); face = atan2(to.x, to.z)
					if (_lod / every) % 3 == 0: _wait = to.length() > 7 and mgr.car_near(global_position + to.normalized() * 3.5)
					if _wait and to.length() > 7: v = 0.0
				if (_lod / every) % 4 == 0: _dodge = _avoid(pp)
				face += _dodge; if _dodge != 0: v *= 0.7
				if d < 9 and _greeted <= 0 and absf(brain.opinion) > 0.45:
					_greeted = 40
					if brain.opinion > 0: rig.act = "wave"; var hi := Local.shout("hi", _rng); bark(hi if hi != "" else Brain.HELLO.get(World.P.head.state, "Namaste") + "!"); _t = minf(_t, 1.6)
					else: _start("flee" if brain.brave < 0.5 else "shout", player, pp)
			elif action == "chat":
				if not is_instance_valid(partner): _t = 0
				else:
					var q := (partner.global_position - global_position) * Vector3(1, 0, 1); face = atan2(q.x, q.z); if q.length() > 1.25: v = speed if q.length() > 1.6 else 0.6
					else:
						if script_.size() > 0:
							turn_t -= dt
							if turn_t <= 0:
								if turn >= script_.size(): Talk.shared(brain, partner.brain); acted.emit("talked"); script_ = []; mood = ""; partner.mood = ""; partner._t = 0; _t = 0
								else:
									var l: Array = script_[turn]; var sp: Npc = self if l[0] == 0 else partner; var ot: Npc = partner if l[0] == 0 else self; turn += 1; sp.mood = l[2]; ot.mood = ""; if ot._say: ot._say.visible = false
									turn_t = 1.1 + 0.05 * str(l[1]).get_slice("|", 0).length() + (0.5 if str(l[1]).contains("|") else 0.0); if d < 600 and mgr.speaker(self): sp.bark(l[1], turn_t + 0.2)
						rig.act = mood
			elif action == "sit_ground": rig.sit = move_toward(rig.sit, 1.0, dt * 2); rig.cross = rig.sit; rig.position.y = -0.80 * rig.sit
			elif spot.size() > 0:
				face = spot[2]
				if action == "view_rest": rig.sit = move_toward(rig.sit, 1.0, dt * 2); rig.cross = rig.sit; rig.position.y = -0.80 * rig.sit
				if spot[0] == "bench": rig.sit = move_toward(rig.sit, 1.0, dt * 2); rig.position.y = -0.36 * rig.sit
			elif action == "sell" and _rng.randf() < dt * 0.15: say("sell")
			if action == "bus_wait" and _t <= 0 and not brain.last.has("chat"): _t = 6.0 if _rng.randf() < 0.6 else 0.0
			if action == "hail_auto" and _t < 0 and _rng.randf() < 0.5: say("hail_auto")
			if _t <= 0:
				brain.satisfied(action)
				if action in Brain.MOVING: _think()
				else: _resume()
		"board":
			if not is_instance_valid(ride) or ride.gone_from(self): _resume()
			else:
				var q := (ride.door(global_position) - global_position) * Vector3(1, 0, 1); face = atan2(q.x, q.z); v = 2.6
				if q.length() < 0.7: ride.take(self); return
		"go":
			if to.length() < 0.35: state = "act"; global_position.x = goal.x; global_position.z = goal.z; rig.act = Brain.DO[action][0]
			else: v = speed; face = atan2(to.x, to.z) + _avoid(pp)
			if _t < -25: _resume()
		"commute":
			if (_lod / every) % 3 == 0: _wait = mgr.car_near(global_position + to.normalized() * 3.0)
			v = 0.0 if _wait else speed * 1.15; face = atan2(to.x, to.z) + _avoid(pp)
			if brain.needs.social > 0.30 and _rng.randf() < dt * 0.22 * brain.social: var pal := _pal(); if pal: _do("chat", {}, pal); return      # stops for a word on the way
			if to.length() < 0.7:
				if legs.is_empty(): mgr.at_work(self); return
				goal = legs[0]; legs.remove_at(0)
			if _t <= 0: _resume()
		"stand", "talk":
			if d < 16: face = atan2(pp.x - global_position.x, pp.z - global_position.z)
			elif has_meta("yaw"): face = get_meta("yaw")
			if named != "": rig.act = "talk" if state == "talk" and _t > 0 else ""
			if state == "talk" and _t <= 0:
				if named != "":
					state = "stand"
				else:
					_resume()
		"flee", "steal":
			v = 4.4 if state == "flee" else 5.0; if to.length() < 0.7: _ahead()
			face = atan2(to.x, to.z); 
			if _t <= 0:
				if stolen: mgr.escaped(self)
				_resume()
		"cower": cr = 0.0; if _t <= 0: _start("flee", target, _far)
		"shout", "film", "call_police", "watch":
			var at := target.global_position if is_instance_valid(target) else _far; var q := (at - global_position) * Vector3(1, 0, 1); face = atan2(q.x, q.z)
			if state == "watch" and q.length() > 6.5: v = 1.6
			elif state != "shout" and q.length() < 3.0 and target is Player: v = -1.0
			if _t <= 0:
				if has_meta("aid"): remove_meta("aid")
				elif state == "call_police": mgr.reported()
				_resume()
		"help":
			if not is_instance_valid(target) or target.state != "down": brain.kind = minf(1, brain.kind + 0.02); _resume()
			else:
				var q := (target.global_position - global_position) * Vector3(1, 0, 1); face = atan2(q.x, q.z)
				if q.length() > 1.1: v = 3.4
				else: rig.act = "kneel"; target._t -= dt * 1.5
				if _t <= 0: _resume()
		"fight", "chase", "arrest":
			v = _pursue(dt); var q := ((target.global_position if is_instance_valid(target) else _far) - global_position) * Vector3(1, 0, 1); face = atan2(q.x, q.z)
		"aside":
			face = atan2(to.x, to.z); v = 4.5 if to.length() > 0.2 else 0.0
			if _t <= 0:
				if brain.temper > 0.6: _start("shout", player, pp)
				else: _resume()
		"down":
			down = 1.0; global_position += _slide * dt; _slide = _slide.move_toward(Vector3.ZERO, dt * 8)
			if dead: _t = 1e9
			elif _t <= 0: state = "act"; action = "stand"; _t = 1.5; _after_fall()
		"held": rig.guard = 0.0; rig.animate(dt); return      # in somebody's grip, see Fight
		"carried", "puppet": return      # Aid moves these
		"hurt":
			_bleed -= dt; if has_meta("oncall"): var oc := float(get_meta("oncall")) - dt; set_meta("oncall", oc); if oc <= 0: remove_meta("oncall"); rig.hold("")
			if _bleed > 0 and wound > 0:      # away from there first, slowly
				var q := (global_position - _far) * Vector3(1, 0, 1); face = atan2(q.x, q.z); v = 0.34 if crawl else 0.62; rig.act = "crawl" if crawl else "wounded"
			else:
				var sat := move_toward(rig.sit, 1.0, dt * 1.6); rig.sit = sat; rig.cross = 0.0; rig.position.y = -0.80 * sat; crawl = false
				if not has_meta("oncall"): rig.act = "wounded_call" if fmod(_t, 9.0) < 3.0 else "wounded_sit"
				if d < 900 and _rng.randf() < dt * 0.13: bark(["Ambulance... please...", "Help me... somebody...", "Don't leave me here.", "Water... a little water..."][_rng.randi() % 4], 3.0)
			if _t <= 0: wound = 0; brain.health = 60.0; _resume()
	rig.down = move_toward(rig.down, down, dt * (3.5 if down > 0 else 1.2)); rig.rotation.x = -rig.down * PI / 2; if rig.down > 0: rig.position.y = 0.12 * rig.down
	_low = move_toward(_low, 1.0 if state == "hurt" and crawl else 0.0, dt * 1.8); if _low > 0: rig.rotation.x = _low * 1.42; rig.position = Vector3(0, 0.17 * _low, -0.75 * _low)
	if has_meta("sore"): var so := float(get_meta("sore")) - dt; set_meta("sore", so); v *= 0.6; if so <= 0: remove_meta("sore")
	rig.lame = move_toward(rig.lame, 1.0 if state == "hurt" else (0.6 if has_meta("sore") else 0.0), dt * 2)
	if v != 0 and d < 8100: face = _round(face, signf(v), dt)
	_heading = lerp_angle(_heading, face, 1 - exp(-7 * dt)); rotation.y = _heading
	if v != 0: _walk(v, dt)
	global_position.y = move_toward(global_position.y, _floor(), dt * 3.0)
	rig.guard = move_toward(rig.guard, 0.0, dt * 1.6); if state != "fight": rig.wind = move_toward(rig.wind, 0.0, dt * 4)
	rig.speed = lerpf(rig.speed, absf(v), 0.25); rig.stance = move_toward(rig.stance, 1.0 if state == "fight" else 0.0, dt * 4); if d < 6400: rig.animate(dt)
var _low := 0.0      # on hands and knees
var _turn := 0.0      # which way round the house, while a wall is in the way
var _hug := 0.0
var _held := 0.0
## People go in only where their own way ends at a door, or behind a counter.
func _may_enter() -> bool: return state == "commute" and legs.is_empty() and goal.distance_squared_to(global_position) < 12.0 or action in ["sell", "serve"] or named != "" or e >= 0 and World.P.ebridge(e)
## A wall ahead: turn along it, and keep to that side until the way is open again.
func _round(face: float, sg: float, dt: float) -> float:
	_hug = maxf(0.0, _hug - dt); if _hug <= 0: _turn = 0.0
	if _may_enter(): return face
	var P := World.P; var f := Vector3(sin(face), 0, cos(face)) * sg; if Nav.clear(P, global_position, f, 0.9): _held = maxf(0.0, _held - dt * 0.5); return face
	_held += dt; if _held > 7.0: _held = 0.0; _give_up(); return face + PI
	for k in range(1, 7):
		for t in ([_turn] if _turn != 0 else [1.0, -1.0]):
			var a: float = face + t * k * 0.42; if Nav.clear(P, global_position, Vector3(sin(a), 0, cos(a)) * sg, 0.9): _turn = t; _hug = 1.6; return a
	_turn = -_turn; return face
func _walk(v: float, dt: float) -> void:
	var P := World.P; var to := global_position + Vector3(sin(_heading), 0, cos(_heading)) * v * dt
	if not _may_enter() and Nav.at(P, to + Vector3(sin(_heading), 0, cos(_heading)) * signf(v) * 0.2) >= 0:
		if Nav.at(P, global_position) >= 0: to = global_position.move_toward(Nav.free_(P, global_position), absf(v) * dt)      # pushed inside by something: straight out again
		else: return
	global_position = to
## No way through to where they wanted to go: something else, from the street.
func _give_up() -> void:
	mgr.stats["gave_up"] = mgr.stats.get("gave_up", 0) + 1
	if state == "commute" and legs.size() > 0: goal = legs[0]; legs.remove_at(0); return
	job["on"] = false; if state in ["task", "go", "act", "commute", "board"]: _resume()
	else: _away = -_away; _ahead()
## Lying where the fall ended, until it is time to get up.
func _limp(dt: float) -> void:
	var r := rig.rag; if r.still < 0.4 or r.time < 1.0: r.tick(dt)
	if r.time < 0.7 and _lod % 6 == 0 and player.loose: player.loose.hit(r.pelvis(), 0.55, (r.p[0] - r.o[0]) * 40.0, 1, false)
	if r.time > 1.0 and _lod % 30 == 0: var c0 := r.pelvis(); global_position = Vector3(c0.x, global_position.y, c0.z)      # helpers and the ambulance come to the body, not to where it stood
	if dead or _t > 0 and state == "down": return
	var c := r.pelvis(); _heading = r.facing(); rig.rise(); rig.top_level = false; rig.transform = Transform3D(); rig.down = 0.85; global_position = Vector3(c.x, c.y - 0.1, c.z); rotation.y = _heading; global_position.y = _floor(); reset_physics_interpolation()
func _floor() -> float:
	if spot.size() > 0 and state == "act": var gt := World.surface(spot[1], 1.2, 6.0); return spot[1].y if gt == INF or absf(gt - spot[1].y) < 0.9 else gt + 0.02
	var P := World.P; var h := P.height(global_position.x, global_position.z)
	# one step after a journey the people of the old town may still walk
	if e < 0 or e >= P.elen.size() or state == "go": var gs := World.surface(global_position + Vector3.UP * (h - global_position.y if absf(h - global_position.y) > 1.2 else 0.0), 0.8, 3.0); return (gs if gs != INF else h) + 0.02
	var g := World.surface(global_position, 1.0, 3.0) if global_position.distance_squared_to(player.global_position) < 4900 else INF; var b := P.along(e, s, dirn); if P.ebridge(e): return (g if g != INF else b[0].y) + 0.03
	if g != INF and g > h + 0.25: return g + 0.03      # on a deck or a platform
	var lat: float = absf(((global_position - b[0]) * Vector3(1, 0, 1)).dot(b[1].cross(Vector3.UP).normalized())); return h + (0.15 if P.epaved(e) and lat > P.ewidth(e) / 2 and lat < P.ewidth(e) / 2 + 2.4 else 0.04)
func _avoid(pp: Vector3) -> float:   # side-step the player and each other instead of walking through
	var f := Vector3(sin(_heading), 0, cos(_heading)); var o := pp - global_position; var best := 1.35
	if o.length() > best or o.dot(f) < 0.2:
		for q in mgr.people: if q != self and q != partner: var z: Vector3 = q.global_position - global_position; if z.length_squared() < 1.1 and z.dot(f) > 0.2: o = z; break
	if o.length() > best or o.dot(f) < 0.2 or absf(o.y) > 1.5: return 0.0
	return 0.9 if o.dot(f.cross(Vector3.UP)) > 0 else -0.9
## An officer facing somebody dangerous keeps a distance, calls out and shoots now and then.
func _gunfight(dt: float, L: float) -> float:
	rig.hold("pistol"); rig.act = "aim" if L < 24 else ""; _hit -= dt; if _hit > 0: return 0.0 if L < 13 else 2.6
	_hit = _rng.randf_range(1.3, 2.8); if not is_instance_valid(target): return 0.0
	var a := global_position + Vector3.UP * 1.4; var b := target.global_position + Vector3.UP * 1.2; if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 17)).is_empty(): return 4.6
	mgr.get_parent().arms.npc_fire(self, target, clampf(0.55 - L * 0.013 - target.pace() * 0.035, 0.06, 0.5), 9.0); return 0.0
func _pursue(dt: float) -> float:
	if not is_instance_valid(target) or _t <= 0 and state != "arrest": _resume(); return 0.0
	var P := target as Player; var q := (target.global_position - global_position) * Vector3(1, 0, 1); var L := q.length(); var ride := P != null and P.vehicle != null
	if state == "arrest":
		if mgr.law.stars() == 0: _resume(); return 0.0
		if _lod % 8 == 0 and L < 45 and not (P and Shade.hidden()): mgr.law.sees(L < 7 or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6, target.global_position + Vector3.UP * 1.3, 17)).is_empty())
		if P and mgr.law.blind > 9.0: _resume(); return 0.0      # lost: they ask around instead of knowing where you are
		if P and mgr.law.lethal() and L > 4.5 and L < 32 and not P.surrendered(): return _gunfight(dt, L)
		if P and ride and L < 3.2 and P.pace() < 2.2 and Cabin.sealed(P.vehicle): mgr.get_parent().cabin.knock(self, dt); rig.act = "point"; _arrest = 0.0
		elif P and L < (2.6 if ride else 1.5) and P.pace() < 2.2:
			_arrest += dt; rig.act = "point"; if _arrest > 1.1: _arrest = 0; mgr.law.bust(P)
		else: _arrest = maxf(0, _arrest - dt); rig.act = ""
		return 5.3 if L > 1.2 else 0.0
	if ride and state == "fight" or L > 22: _resume(); return 0.0
	if state == "chase" and L < 1.3:
		if target is Npc and target.has_meta("wanted"): mgr.get_parent().force.nabbed(target, self); return 0.0
		if target is Npc: target._fall(q.normalized(), 6); mgr.recovered(target, self); _resume(); return 0.0
		state = "fight"; _t = 8
	if state == "fight":
		if _t < 6.0 and L < 6.0: _t = 10.0      # it is over when it is over
		if brain.health < 26 and brain.job != "goon" and brain.brave < 0.72: bark(["Enough! Enough!", "Leave me, I am going!", "You win, okay?"][_rng.randi() % 3]); if P: mgr.get_parent().fight._won(self)
		if brain.health < 26 and brain.job != "goon" and brain.brave < 0.72: set_meta("sore", 20.0); _start("flee", target, target.global_position); return 0.0
		if target is Npc and (target.dead or target.state == "down"): _resume(); return 0.0
		return Fight.think(self, dt, q, L)
	return 4.6 if L > 3 else 2.2
