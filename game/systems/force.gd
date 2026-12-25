class_name Force extends Node3D
## Police, ambulance and fire brigade. How many come, in what, and what they may do depends on how serious it is.
const MAX := {1: ["police"], 2: ["police", "police_bike"], 3: ["police", "police_bike", "police", "police_bike"], 4: ["police", "police_bike", "police", "police_bike", "police"], 5: ["police", "special", "police", "police_bike", "special", "police"], 6: ["special", "police", "special", "police_bike", "police", "special", "police"], 7: ["special", "police", "special", "special", "police_bike", "police", "special", "police"]}
const WAIT := [0, 14.0, 9.0, 6.0, 5.0, 4.0, 3.0, 2.5]      # seconds between two units being sent
const WORD := ["", "Officers come to look", "Patrols are on their way", "Cars and bikes are after you", "Helicopter called in", "Special unit called in", "The whole city is looking for you", "Every unit of the state is coming"]
static func is_police(k: String) -> bool: return k.begins_with("police") or k == "special"
const CAMERAS := ["bank", "atm", "mall", "jewel", "airport", "rail", "metro", "govt", "police"]
var main: Node
var player: Player
var units: Array[Responder] = []
var heli: Heli = null
var fires: Array[Fire] = []
var bodies: Array[Npc] = []
var case_ := {}                       # an open investigation: {what, at, day, proof, asked}
var attacker: Npc = null              # who hit you last, for a complaint
var attacked := -999.0
var stats := {"sent": 0, "nabbed": 0, "rescued": 0, "fires": 0}
var _next := 0.0
var _was := 0
var _t := 0.0
var _amb := 0.0
func _ready() -> void: player.arms = main.arms
func clear() -> void:
	for u in units: u.queue_free()
	units.clear(); bodies.clear(); main.aid.clear(); main.fight.clear(); main.scenes.arrive(); for f in fires: f.queue_free()
	fires.clear(); if heli: heli.queue_free(); heli = null
func law() -> Law: return main.traffic.law
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P or main.life.room: return
	_t += dt; _next -= dt; var s := law().stars()
	if s > _was: _next = maxf(_next, 5.0 if _was == 0 else 1.5); GameState.toast.emit("Police", WORD[s])      # first the call, then somebody starts driving
	_was = s
	if s > 0 and not player.air and not main.traffic.closed:
		var want: Array = MAX[s]; var have := units.filter(func(u): return is_police(u.kind) and not u.leaving); if have.size() < want.size() and _next <= 0 and not Shade.hidden(): _next = WAIT[s]; send(want[have.size()], Vector3.INF, player)
		if law().blind < 70.0 and not Shade.hidden() and have.any(func(u): return not u.there): law()._seen = maxf(law()._seen, 2.0)      # the case stays open until the first unit has reached the place
		if s >= 4 and not heli and _t > 1 and not Shade.hidden(): heli = Heli.new(); heli.force = self; add_child(heli); heli.global_position = player.global_position + Vector3(330, 80, 210); GameState.toast.emit("Police helicopter", "It sees you from above. Get under a roof or lose it in the traffic.")
		for u in have: if u.global_position.distance_to(player.global_position) < 55 and Engine.get_physics_frames() % 30 == 0 and not Shade.hidden() and _sight(u.global_position + Vector3.UP * 1.6): var lost: bool = law().blind > 6.0; law().sees(true); if lost: main.traffic._dispatch()
		if Engine.get_physics_frames() % 60 == 0 and law().disguised(player) and not watched(player.global_position, 26): law().heat = maxf(0.0, law().heat - 1.4); law().wears = -1; law()._seen = minf(law()._seen, 1.0); GameState.toast.emit("They lost your description", "Other clothes, and nobody saw you change.")
	else:
		for u in units: if is_police(u.kind) and not u.leaving and not u.job.has("case") and not u.job.has("nab") and not u.job.has("report"): u.gone_quiet()
		if heli: heli.leaving = true
	_amb -= dt; if _amb <= 0: _amb = 3.0; _care()
	for i in range(units.size() - 1, -1, -1): if units[i].there: _on_site(units[i], dt)
func _sight(p: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, player.global_position + Vector3.UP * 1.2, 17)).is_empty()
func watched(p: Vector3, r: float) -> bool: return main.traffic.people.any(func(o): return o.brain.job == "police" and not o.dead and o.global_position.distance_to(p) < r) or units.any(func(u): return is_police(u.kind) and u.global_position.distance_to(p) < r) or heli != null and not heli.leaving
## Shops and banks have cameras: what happens in front of them is on record.
static func camera(p: Vector3) -> Dictionary:
	for f in World.P.head.get("facilities", []): if f.t in CAMERAS and Vector2(f.p[0] - p.x, f.p[2] - p.z).length() < 16.0: return f
	return {}
const NEAR_ := 170.0        # no unit starts closer than this
func send(k: String, at := Vector3.INF, chase_: Node3D = null) -> Responder:
	var P := World.P; var from := player.global_position; var goal := at if at != Vector3.INF else chase_.global_position; var best := Vector3.INF; var bl := 1e9
	if is_police(k):      # from the station, when there is one a drive away
		for f in P.head.get("facilities", []):
			if f.t != "police": continue
			var q := Vector3(f.p[0], 0, f.p[2]); var d := q.distance_to(from); if d < NEAR_ or d > 650.0 or units.size() % 2 == 1: continue
			var b := P.nearest(q, 8, 3); if b[0] < 0 or P.route(P.along(b[0], b[1])[0], goal).size() < 2: continue
			if d < bl: bl = d; best = P.along(b[0], b[1])[0]
	if best == Vector3.INF:      # or from somewhere on their round, streets away and never in view
		var a := randf() * TAU; var tried := 0; var close := Vector3.INF; var cd := 0.0
		for i in 40:
			var q := World.clamp_pos(from + Vector3(cos(a + i * 0.8), 0, sin(a + i * 0.8)) * randf_range(NEAR_ + 20.0, 330)); var b := P.nearest(q, 6, 4); if b[0] < 0 or P.elen[b[0]] < 10: continue
			var p: Vector3 = P.along(b[0], b[1])[0]; var far := p.distance_to(from); var w := P.route(p, goal); if w.size() < 2: continue
			if far < NEAR_: if far > cd: cd = far; close = p
			if far < NEAR_: continue
			var l := 0.0; for j in range(1, w.size()): l += w[j].distance_to(w[j - 1])
			if l < bl: bl = l; best = p
			tried += 1; if tried >= 6: break
		if best == Vector3.INF and cd > 90.0: best = close
	if best == Vector3.INF: return null
	var u := Responder.make(k, self); u.goal = goal; u.chase = chase_; u.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(u); u.start(best); units.append(u); stats.sent += 1; stats["closest"] = minf(stats.get("closest", 1e9), best.distance_to(from)); return u
func drop(u: Responder) -> void: units.erase(u); u.queue_free()
func officer(at: Vector3, armed := false) -> Npc:
	var b := Brain.make(randi() & 0xffffff, World.P.head.state, "police"); b.brave = maxf(b.brave, 0.8); return step_out(b, at)
func step_out(b: Brain, at: Vector3) -> Npc:
	var T: Traffic = main.traffic; var n := Npc.make(b); n.mgr = T; n.player = player; T.add_child(n); n.global_position = at; n._resume(); T.people.append(n); n.acted.connect(func(x): T.stats[x] = T.stats.get(x, 0) + 1); return n
func arrived(u: Responder) -> void:
	var d := u.get_node_or_null("driver"); if d: d.visible = false
	for i in u.crew:
		var job: String = {"ambulance": "nurse", "fire_engine": "fireman", "towing": "mechanic"}.get(u.kind, "police"); var n := officer(u.door(1.0 if i % 2 == 0 else -1.0)) if job == "police" else step_out(Brain.make(randi() & 0xffffff, World.P.head.state, "health worker" if job == "nurse" else ("labourer" if job == "mechanic" else "security guard")), u.door(1.0 if i % 2 == 0 else -1.0)); u.out.append(n)
		if job == "police":
			if u.kind == "special": n.brain.health = 180; n.brain.brave = 1.0; n.rig.wear_cap()
			if u.job.has("nab") and is_instance_valid(u.job.nab): n._start("chase", u.job.nab, u.job.nab.global_position); n._t = 40
			elif u.job.has("report"): n._start("watch", player, u.goal); n._t = 25; n.rig.hold("paper"); n.rig.act = "read"
			elif u.job.has("case"): n._start("watch", player, u.goal); n._t = 25
			elif law().stars() > 0: n._start("arrest", player, player.global_position)
		else: n.state = "task"; n._task = [u.goal, "kneel" if job in ["nurse", "mechanic"] else "spray", "", "extinguisher" if job == "fireman" else "", 60.0, "", 0.0]; n.goal = u.goal + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.8 if job == "nurse" else (1.6 if job == "mechanic" else 2.6)); n._t = 80; n.e = -1; n.speed = 3.0
	u.job["t"] = 0.0; if u.job.has("report"): _report(u)
	if u.job.has("case"): _investigate(u)
func _on_site(u: Responder, dt: float) -> void:
	u.job.t = float(u.job.get("t", 0.0)) + dt; var done := false
	match u.kind:
		"ambulance":
			var n: Npc = u.job.body if is_instance_valid(u.job.get("body")) else null; done = u.job.t > 9.0 and (n == null or not main.aid.carrying(n))
			if done and n and not u.job.has("up"): u.job["up"] = true; bodies.erase(n); stats.rescued += 1; if main.aid.load_up(u, n): done = false      # treated, now onto the stretcher and away
			if u.job.t > 60.0: done = true
		"towing": done = u.job.t > 12.0
		"fire_engine": for f in fires: if f.global_position.distance_to(u.global_position) < 30: f.heat -= dt * 0.09
		_: done = u.job.t > 26.0 and (u.job.has("case") or u.job.has("nab") or u.job.has("report"))
	if u.kind == "fire_engine": done = u.job.t > 4 and not fires.any(func(f): return f.global_position.distance_to(u.global_position) < 40)
	if done:
		for n in u.out: if is_instance_valid(n) and not n.dead: main.traffic.people.erase(n); n.queue_free()
		u.out.clear(); u.gone_quiet(); var d := u.get_node_or_null("driver"); if d: d.visible = true
# --- the hurt and the dead --------------------------------------------------------------
func fallen(n: Npc) -> void: if not n in bodies: bodies.append(n)
func _care() -> void:
	bodies = bodies.filter(func(n): return is_instance_valid(n) and (n.dead or n.state in ["down", "hurt"]))
	if bodies.is_empty() or units.any(func(u): return u.kind == "ambulance"): return
	var n := bodies[0]; if n.global_position.distance_to(player.global_position) > 140: bodies.erase(n); n.remove_meta("called"); return
	var u := send("ambulance", n.global_position); if u: u.job["body"] = n; _amb = 30.0
# --- fires ------------------------------------------------------------------------------
func burn(at: Vector3, big := 1.0) -> Fire:
	var f := Fire.new(); f.force = self; f.big = big; add_child(f); f.global_position = at; fires.append(f); stats.fires += 1; main.traffic.event("fire", at, null); get_tree().create_timer(5.0, false).timeout.connect(func(): if is_instance_valid(f) and not units.any(func(u): return u.kind == "fire_engine"): send("fire_engine", at)); return f
# --- traffic accidents -------------------------------------------------------------------------
var _wrote := -999.0
## Two vehicles met too hard: after some minutes a patrol drives up, looks at the marks and writes it down.
func accident(at: Vector3, hard: float) -> void:
	main.civic.crash(at)
	if hard < 6.0 or _t - _wrote < 300.0 or law().stars() > 0 or units.size() > 2: return
	_wrote = _t; stats["accidents"] = int(stats.get("accidents", 0)) + 1
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if law().stars() == 0 and World.P: var u := send("police_bike", at); if u: u.job["report"] = true)
func _report(u: Responder) -> void:
	for n in u.out: if is_instance_valid(n): n.bark(["Show me the papers of both vehicles.", "Who came from which side?", "I am writing it down. Drive slowly."][randi() % 3], 4.0)
	stats["reports"] = int(stats.get("reports", 0)) + 1; if player.global_position.distance_to(u.goal) > 35.0 or main.life.room or main.life.asking(): return
	main.life.ask("Traffic police", "Was that you? Nobody is dead, good. The other driver wants the dent paid.", [["Yes. I will pay · ₹800", func(): if main.life.pay(800, "Accident"): GameState.toast.emit("Settled", "The report is signed by both drivers.")], ["They drove into me", func(): GameState.toast.emit("Written down", "The insurance will decide. It usually does, some day.")], ["I saw nothing", main.life.close]])
# --- complaints and cases ---------------------------------------------------------------
func hit_by(n: Npc) -> void: attacker = n; attacked = _t
func can_complain() -> bool: return is_instance_valid(attacker) and not attacker.dead and _t - attacked < 120 and attacker.brain.job != "police"
## You called: officers come for the person who hit you.
func complain() -> bool:
	if not can_complain(): return false
	attacker.set_meta("wanted", true); var u := send("police", attacker.global_position, attacker); if not u: return false
	u.job["nab"] = attacker; return true
func nabbed(n: Npc, by: Npc) -> void:
	stats.nabbed += 1; n._leave(); n.state = "stand"; n.rig.act = "hands"; n.named = n.brain.name; n.remove_meta("wanted"); by._leave(); by.state = "stand"; by.rig.act = "point"; by.set_meta("yaw", by._heading); by.bark("You are coming with us to the station."); GameState.toast.emit("Arrested", "The police took %s away." % n.brain.name); GameState.count("nabbed"); n.brain.gone = true; n.brain.opinion = -1.0; if attacker == n: attacker = null
	get_tree().create_timer(4.0, false).timeout.connect(func():
		if is_instance_valid(n): main.traffic.people.erase(n); n.queue_free()
		if is_instance_valid(by): by._resume())
## Something bad happened and nobody caught you: officers come, look, ask people and check cameras.
func open_case(what: String, at: Vector3) -> void:
	var cam := camera(at); var seen: int = main.traffic.people.filter(func(o): return not o.dead and o.brain.job != "police" and o.global_position.distance_to(at) < 26).size()
	if case_.is_empty(): case_ = {"what": what, "at": at, "day": GameState.day, "proof": 0.0, "t": 0.0, "place": World.P.id}
	case_.proof = clampf(case_.proof + 0.14 * seen + (0.5 if not cam.is_empty() else 0.0), 0, 1.5); if not cam.is_empty(): case_["cam"] = Life.title(cam)
	if not units.any(func(u): return u.job.has("case")) and law().stars() == 0: var u := send("police", at); if u: u.job["case"] = true
func _investigate(u: Responder) -> void:
	for n in u.out: n.bark(["Keep back, please.", "Who saw what happened here?", "Check the camera of the shop."][randi() % 3], 3.5)
	var w: Array = main.traffic.people.filter(func(o): return o.named == "" and not o.dead and o.brain.job != "police" and o.global_position.distance_to(u.goal) < 30); for o in w.slice(0, 3): case_.proof = float(case_.get("proof", 0)) + (0.12 if o.brain.news.any(func(q): return q.you) else 0.0); o._start("watch", u, u.goal)
## Next morning: what the evidence is worth. Called by Life when a new day starts.
func morning() -> void:
	if case_.is_empty(): return
	var c := case_; case_ = {}; if c.proof < 0.45: Phone.msg("News", "Police have no suspect in %s near %s." % [Law.WORDS.get(c.what, "the case"), World.P.head.area]); return
	GameState.more["summons"] = {"what": c.what, "day": GameState.day, "cam": c.get("cam", ""), "fine": 400 if c.what != "kill" else 2500}; Phone.msg("Police", "You are asked to come to the station about %s%s. If you do not come within two days, officers will look for you." % [Law.WORDS.get(c.what, "a case"), ", recorded by the camera at " + c.cam if c.has("cam") else ""])
func overdue() -> bool: var s: Dictionary = GameState.more.get("summons", {}); return s.size() > 0 and GameState.day > int(s.day) + 1

## Smoke, flames and a light, until somebody puts it out.
class Fire extends Node3D:
	var force: Force; var heat := 1.0; var big := 1.0; var _q: Array[MeshInstance3D] = []; var _l := OmniLight3D.new(); var _t := 0.0
	func _ready() -> void:
		_l.light_color = Color(1, 0.55, 0.2); _l.omni_range = 9; _l.position.y = 1.2; add_child(_l)
		var n := 0
		for i in 14:
			var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.9, 1.3); m.mesh = q; var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_texture = Arms._dot(); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; if i < 8: s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			add_child(m); _q.append(m); n += 1
	func _process(dt: float) -> void:
		_t += dt; heat -= dt * 0.004; _l.light_energy = (2.5 + sin(_t * 17) * 0.6) * heat * big
		for i in _q.size(): var u := fposmod(_t * (0.9 if i < 8 else 0.35) + i * 0.137, 1.0); var a := i * 2.4; var m := _q[i]; m.position = Vector3(cos(a) * 0.5 * (1 - u), 0.3 + u * (1.6 if i < 8 else 5.0), sin(a) * 0.5 * (1 - u)) * big; m.scale = Vector3.ONE * (1.0 - u * 0.7 if i < 8 else 0.8 + u * 2.6) * big * clampf(heat, 0.1, 1.0); (m.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.55 - 0.4 * u, 0.1, 0.8 * (1 - u)) if i < 8 else Color(0.10, 0.10, 0.10, 0.45 * (1 - u) * clampf(heat, 0, 1))
		if heat <= 0: force.fires.erase(self); queue_free()
		elif force.player.global_position.distance_to(global_position) < 1.3 * big and not force.player.vehicle: force.player.damage(8); force.main.living.add_wound("burn")

## Circles overhead, lights you up at night, and an officer in the door shoots now and then.
class Heli extends Node3D:
	var force: Force; var leaving := false; var health := 260.0; var _a := 0.0; var _r: Node3D; var _shot := 5.0; var _spot := SpotLight3D.new(); var _snd := AudioStreamPlayer3D.new(); var _tail: Node3D
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var m := Vehicle.model("heli", Color.WHITE, false); add_child(m); _r = m.find_child("rotor", true, false); _tail = m.find_child("tailrotor", true, false); _spot.spot_range = 70; _spot.spot_angle = 9; _spot.light_energy = 14; add_child(_spot)
		_snd.stream = Sfx.stream("heli"); _snd.unit_size = 22; _snd.max_distance = 320; _snd.volume_db = -4; add_child(_snd); _snd.play()
		var b := AnimatableBody3D.new(); b.collision_layer = 8; b.sync_to_physics = false; var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = Vector3(2.2, 2.4, 9); c.shape = x; b.add_child(c); add_child(b)
	func _physics_process(dt: float) -> void:
		_a += dt * 0.22; var p := force.player.global_position; var g := p + Vector3(cos(_a) * 26, 27, sin(_a) * 26); if leaving: g = global_position + Vector3(20, 6, 14)
		var v := (g - global_position); global_position += v.limit_length(30.0) * minf(1.0, dt * (0.9 if v.length() < 60 else 0.6)); var look := Vector3(-sin(_a), 0, cos(_a)) if not leaving else v; rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), dt * 1.5); rotation.z = 0.12
		if _r: _r.rotate_y(dt * 34)
		if _tail: _tail.rotate_x(dt * 50)
		_spot.visible = World.night > 0.3 and not leaving; if _spot.visible: _spot.look_at(p + Vector3.UP, Vector3.FORWARD)
		if leaving:
			if global_position.distance_to(p) > 190: force.heli = null; queue_free()
		else:
			if DayNight.indoors: return
			if Engine.get_physics_frames() % 40 == 0 and force._sight(global_position): force.law().sees(true)
			_shot -= dt; if _shot <= 0: _shot = randf_range(2.0, 4.5); if force.law().lethal() and not force.player.surrendered() and force._sight(global_position): var ok := randf() < clampf(0.30 - force.player.pace() * 0.018, 0.04, 0.3); var to := p + Vector3.UP + (Vector3.ZERO if ok else Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))); force.main.arms.tracer(global_position, to); force.main.arms.puff(to, Color(0.7, 0.65, 0.55), 0.6); Sfx.at("shot", to, 2, 0.85); if ok: force.player._hurt = minf(force.player._hurt, 4.0); force.player.damage(8)
	func on_shot(_by: Node3D, d: float, _dir: Vector3) -> void: health -= d; if health <= 0 and not leaving: leaving = true; GameState.toast.emit("Helicopter hit", "It is smoking and turns away.")
