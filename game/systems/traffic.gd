class_name Traffic extends Node3D
## The city's life: which residents are out, where vehicles drive, who saw what, and small street events.
var player: Player
var law := Law.new()
var cars: Array[TrafficCar] = []
var people: Array[Npc] = []
var residents: Array[Brain] = []          # the same people come back, and remember you
var taken := {}                           # used places: position -> person
var thief: Npc = null
var victim: Npc = null
var honks := AudioStreamPlayer3D.new()
var stats := {}                           # action -> times seen, for the tests
var fresh := 0.0                          # just arrived: fill the street at once instead of from afar
var closed := false                       # streets closed for a race: nobody drives, crime waits
var clock := 0.0                          # runs the signals
var _claims := {}
var _signals := Signals.new()
var citizens := Citizens.new()
var lines: Array = []                     # bus routes: {name, ends, to}: a way back to each end from every junction
var _stops := {}                          # street edge -> [[distance along it, stop number, side], ...]
var _speaking: Npc = null
var _t := 0.0
var _event := 70.0
var _rng := RandomNumberGenerator.new()
func _ready() -> void: _rng.seed = 77; honks.unit_size = 6; honks.volume_db = -10; add_child(honks); add_child(law); add_child(_signals); citizens.mgr = self; add_child(citizens)
func clear() -> void:
	for o in cars + people: o.queue_free()
	cars.clear(); people.clear(); taken.clear(); _claims.clear(); thief = null; law.clear()
func settle(P: Place) -> void:            # a new place has its own people
	clear(); _signals.open(P); _stops.clear()
	for i in P.head.stops.size():
		var q: Array = P.head.stops[i]; var at := Vector3(q[0], 0, q[2]); var b := P.nearest(at, 6, 2); if b[0] < 0 or b[2] > 14: continue
		var a := P.along(b[0], b[1]); var left := Vector3.UP.cross(a[1]).dot((at - a[0]) * Vector3(1, 0, 1)) > 0; if not _stops.has(b[0]): _stops[b[0]] = []
		_stops[b[0]].append([b[1], i, 1 if left else -1])
	var k := 1000      # running buses also halt in the street in front of every bus stand
	for f in P.head.get("facilities", []):
		if not f.has("bays"): continue
		var b := P.nearest(Vector3(f.bays[1], 0, f.bays[3]), 6, 2); if b[0] < 0 or P.elen[b[0]] < 14: continue
		if not _stops.has(b[0]): _stops[b[0]] = []
		for side in [1, -1]: k += 1; _stops[b[0]].append([clampf(b[1], 5, P.elen[b[0]] - 5), k, side])
	residents.clear(); var J := citizens.jobs(P, 120); for i in J.size(): var b := Brain.make(hash(P.id) + i * 131, P.head.state, J[i]); b.opinion = clampf(float(GameState.people.get(str(b.id), 0.0)), -1, 1); residents.append(b)
	People.cast(residents); citizens.settle(residents); _lines(P)
## Up to four bus lines between the stand or a stop and another stop far from it.
func _lines(P: Place) -> void:
	lines.clear(); var pts := []; for f in P.head.get("facilities", []): if f.has("bays"): pts.append([Life.title(f), Vector3(f.bays[1], 0, f.bays[3])])
	for i in P.head.stops.size(): var q: Array = P.head.stops[i]; var at := Vector3(q[0], 0, q[2]); if pts.all(func(x): return x[1].distance_to(at) > 220): var nm := P.street_name(at); pts.append([nm if nm != P.head.area else P.head.name + " outer stop", at])
	var used := {}; var tries := 0
	for i in pts.size():
		if lines.size() >= 4 or tries >= 6: break
		if used.has(i): continue
		var far := -1; var fd := 250.0; for j in pts.size(): if j != i and not used.has(j): var d: float = pts[i][1].distance_to(pts[j][1]); if d > fd: fd = d; far = j
		if far < 0: continue
		var a := _bus_node(P, pts[i][1]); var b := _bus_node(P, pts[far][1]); if a < 0 or b < 0 or a == b: continue
		tries += 1; var ta := _field(P, a); if not ta.has(b): continue
		var tb := _field(P, b); if not tb.has(a): continue
		used[i] = 1; used[far] = 1; lines.append({"name": "%d%s" % [3 + absi(hash(P.id + str(i))) % 40, ["", "A", "C"][i % 3]], "ends": [pts[i][0], pts[far][0]], "nodes": [a, b], "to": [ta, tb]})
func _bus_node(P: Place, at: Vector3) -> int:
	var best := -1; var bd := 160.0; for n in P.nodes: var d: float = Vector2(P.npos[n].x - at.x, P.npos[n].z - at.z).length(); if d < bd and Array(P.nodes[n]).any(func(q): return TrafficCar.usable(P, q, "bus")): bd = d; best = n
	return best
## Metres to drive from every junction to node n (Dijkstra, backwards from n).
func _field(P: Place, n: int) -> Dictionary:
	var o := {n: 0.0}; var open := {0: [n]}; var k := 0; var top := 0      # junctions waiting, sorted into steps of 20 m
	while k <= top:
		if not open.has(k): k += 1; continue
		var c: int = open[k].pop_back(); if open[k].is_empty(): open.erase(k)
		var at: float = o[c]; if int(at / 20) < k: continue
		for q in P.nodes[c]:
			if not TrafficCar.usable(P, q ^ 1, "bus"): continue
			var a := P.enode(q / 2, 1 - q % 2); var d := at + P.elen[q / 2]; if d >= o.get(a, INF): continue
			o[a] = d; var b := int(d / 20); top = maxi(top, b); if open.has(b): open[b].append(a)
			else: open[b] = [a]
	return o
func remember() -> void:
	citizens.remember()
	for b in residents: if absf(b.opinion) > 0.25: GameState.people[str(b.id)] = snappedf(b.opinion, 0.01)
	else: GameState.people.erase(str(b.id))
func staff_of(f: Dictionary) -> Array: return citizens.on_duty(f)

# --- who saw it ---------------------------------------------------------------
func event(kind: String, at: Vector3, who: Node3D, hurt: Npc = null) -> void: for o in people.duplicate(): if is_instance_valid(o): o.perceive(kind, at, who, hurt)
func crime(kind: String, who: Node3D, at: Vector3) -> void:
	if closed or not who is Player: return
	var cop := false; for o in people: if o.brain.job == "police" and o.global_position.distance_to(at) < 35: cop = true
	law.add(kind, cop)
	if law.stars() > 0: _dispatch()
## Somebody died. Everybody near sees it, the ambulance comes and the police count.
func killed(n: Npc, by: Node3D) -> void:
	event("hurt", n.global_position, by, n); crime("kill_police" if n.brain.job == "police" else "kill", by, n.global_position); residents.erase(n.brain)
	var f: Force = get_parent().force; if f: get_parent().aid.hurt(n); if by is Player: GameState.count("kill"); if law.stars() > 0: f.open_case("kill", n.global_position)
const POCKET := {"police": 60, "driver": 45, "office worker": 90, "shopkeeper": 120, "street vendor": 70, "tourist": 140, "student": 25, "goon": 80, "retired": 40, "home maker": 40}
## Going through the pockets of somebody who lies on the ground: a little money, once, and a crime if it is seen. After a few a day people carry nothing worth the trouble.
func search(n: Npc) -> int:
	if n.purse == 0: return 0
	if n.has_meta("took"): GameState.coins += int(n.get_meta("took")); n.remove_meta("took"); GameState.toast.emit("Your money", "Back in your own pocket.")
	var cap := 600; var day: Array = GameState.more.get("loot", [GameState.day, 0]); if int(day[0]) != GameState.day: day = [GameState.day, 0]
	var got := mini(int(POCKET.get(n.brain.job, 35) * n._rng.randf_range(0.5, 1.6)), maxi(0, cap - int(day[1]))); n.purse = 0; var gold: String = Shade.gold_of(n, maxi(0, cap - int(day[1]) - got)); day[1] = int(day[1]) + got + (0 if gold == "" else int(Goods.info("g_chain").p)); GameState.more["loot"] = day; GameState.coins += got; player._emote = "kneel"
	var extra := ""; if n.brain.job == "police" and Goods.count("ammo_9") < 48 and got > 0: GameState.bag["ammo_9"] = Goods.count("ammo_9") + 6; extra = " and six rounds"
	elif n.brain.job == "goon" and n._rng.randf() < 0.3 and got > 0: GameState.bag["country"] = 1; extra = " and a country-made gun"
	Sfx.play("coin", -8); GameState.toast.emit("Searched %s" % n.brain.name, "₹%d%s." % [got, extra + gold] if got > 0 or gold != "" else "Empty pockets. Word is out: nobody carries cash here today."); GameState.count("loot")
	if n.dead or n.brain.health < 60: crime("rob", player, player.global_position)
	get_tree().create_timer(1.1, false).timeout.connect(func(): if player._emote == "kneel": player._emote = "")
	return got
func reported() -> void:
	if law.pending > 0.3 or law.stars() > 0: law.report(); GameState.toast.emit("Someone called the police", "Get out of sight, or face them."); _dispatch()
func _dispatch() -> void:
	for o in people: if o.brain.job == "police" and o.state != "arrest" and o.state != "down" and o.global_position.distance_to(player.global_position) < 70: o._start("arrest", player, player.global_position)

# --- vehicles -----------------------------------------------------------------
func claim(n: int, c: TrafficCar) -> bool:
	var q = _claims.get(n); var now := Time.get_ticks_msec(); var free: bool = q == null or not is_instance_valid(q[0])
	if free or q[0] == c or now - q[1] > 7000: _claims[n] = [c, now if free or q[0] != c else q[1]]; return true
	return false
func release(n: int, c: TrafficCar) -> void: if _claims.has(n) and is_instance_valid(_claims[n][0]) and _claims[n][0] == c: _claims.erase(n)
func honk(c: TrafficCar) -> void: honks.global_position = c.global_position; honks.stream = Sfx.stream(Vehicle.SPECS[c.kind].horn); honks.play()
func car_near(p: Vector3) -> bool:
	for c in cars: if c.speed > 1.5 and c.global_position.distance_squared_to(p) < 30: return true
	return false
## Only one conversation is heard at a time: the nearest one.
func speaker(n: Npc) -> bool:
	if is_instance_valid(_speaking) and _speaking != n and _speaking.script_.size() > 0 and _speaking.global_position.distance_to(player.global_position) < n.global_position.distance_to(player.global_position) + 2.0: return false
	_speaking = n; return true
## Whoever is standing in front of a waiting vehicle gets a honk and steps to the side.
func make_way(c: TrafficCar, f: Vector3) -> void:
	for o in people:
		var q := o.global_position - c.global_position; var z := q.dot(f); if z > 0 and z < c.size.z / 2 + 4.5 and absf(q.dot(f.cross(Vector3.UP))) < c.size.x / 2 + 0.6 and o.state in ["act", "go", "talk"]: honk(c); o.jump_aside(c.global_position, f); return
## Somebody is waving for an auto: the nearest one coming their way pulls up.
func hail(n: Npc) -> void:
	var best: TrafficCar = null; var bd := 55.0
	for c in cars: if c.kind == "auto" and not c.busy(): var q := n.global_position - c.global_position; var d := q.length(); if d < bd and d > 5 and q.dot(Vector3(sin(c.rotation.y), 0, cos(c.rotation.y))) > 0.75 * d: bd = d; best = c
	if best: best.fare = n; n._t = 16.0
func boarded(n: Npc) -> void:
	stats["boarded"] = stats.get("boarded", 0) + 1; var c := n.ride; n._leave(); n.brain.npc = null; citizens.gone(n); n.brain.cab = c if c and c.kind == "auto" else null; if n.brain.cab == null: citizens.arrive(n.brain)      # the bus takes them where they wanted to go
	people.erase(n); n.queue_free()
## A bus has stopped: people waiting here get in, and now and then somebody gets out.
func bus_at(c: TrafficCar, at: Vector3) -> void:
	stats["bus_stop"] = stats.get("bus_stop", 0) + 1
	for o in people.duplicate(): if o.named == "" and o.state == "act" and o.action == "bus_wait" and o.global_position.distance_to(at) < 14: o._leave(); o.ride = c; o.state = "board"
	if people.size() < Settings.v.npcs and at.distance_to(player.global_position) < 80: for i in 30: var b: Brain = residents[_rng.randi() % residents.size()]; if not b.away() and not b.job in ["street vendor", "police"]: b.visitor = false; _step_out(b, c); break
func _step_out(b: Brain, c: TrafficCar) -> void: var n := Npc.make(b); n.mgr = self; n.player = player; add_child(n); var p := Nav.free_(World.P, c.door(c.global_position)); p.y = World.ground(p) + 0.1; n.global_position = p; n._resume(); people.append(n); n.acted.connect(func(a): stats[a] = stats.get(a, 0) + 1); stats["got_off"] = stats.get("got_off", 0) + 1
func gap_ahead(c: Node3D, f: Vector3, shift := 0.0) -> float:
	var sd := f.cross(Vector3.UP); var best := 99.0; var p := c.global_position + sd * shift; var hz: float = c.size.z / 2; var hx: float = c.size.x / 2
	var chk := func(q: Vector3, l: float, w: float) -> float: var d := q - p; var z := d.dot(f); return z - hz - l if z > 0 and z < 30 and absf(d.dot(sd)) < hx + w and absf(d.y) < 4 else 99.0
	for o in cars: if o != c: var same := absf(f.dot(Vector3(sin(o.rotation.y), 0, cos(o.rotation.y)))); best = minf(best, chk.call(o.global_position, lerpf(o.size.x, o.size.z, same) / 2, lerpf(o.size.z, o.size.x, same) / 2 + 0.2))
	if player.vehicle == null and not (c is Errand and c.mine): best = minf(best, chk.call(player.global_position, 0.8, 0.6))
	for o in get_tree().get_nodes_in_group("drivable"): if o.global_position.distance_squared_to(p) < 1200: best = minf(best, chk.call(o.global_position, o.size.z / 2, o.size.x / 2))
	for o in get_tree().get_nodes_in_group("animals"): if o.global_position.distance_squared_to(p) < 900: best = minf(best, chk.call(o.global_position, o.half, 0.35))
	var wk: Node3D = get_parent().fair.works if get_parent().get("fair") else null; if wk and is_instance_valid(wk): best = minf(best, chk.call(wk.global_position, 5.0, 1.1))
	for o in people: if o.global_position.distance_squared_to(p) < 400: best = minf(best, chk.call(o.global_position, 0.8, 0.24))
	return best
## The driver gets out: thrown out by a carjacker, or angry about a crash.
func driver_out(c: TrafficCar, by: Node3D, jacked: bool) -> Npc:
	var n := Npc.make(c.brain); n.mgr = self; n.player = player; add_child(n); var sd := c.global_basis.x * (c.size.x / 2 + 0.6); var p := c.global_position + sd; p.y = World.ground(p) + 0.1; n.global_position = p; n._resume(); people.append(n); var r := c.get_node_or_null("driver"); if r: r.visible = false
	n.brain.opinion = maxf(-1, n.brain.opinion - 0.7); if jacked: n._fall(sd.normalized() * 2.5, 2.5) if n.brain.brave < 0.6 else n._start("chase", by, by.global_position)
	else: n._start("fight" if n.brain.temper * n.brain.brave > 0.42 else "shout", by, by.global_position)
	n.say("angry_driver"); return n
## GTA's favourite button: take the vehicle from traffic.
func hijack(c: TrafficCar) -> Vehicle:
	var v := Vehicle.make(c.kind, c.global_transform, c.tint); driver_out(c, player, true); cars.erase(c); for k in _claims.keys(): if is_instance_valid(_claims[k][0]) and _claims[k][0] == c: _claims.erase(k)
	c.queue_free(); get_parent().add_child(v); v.process_mode = Node.PROCESS_MODE_PAUSABLE; v.stolen = true; crime("theft", player, v.global_position); event("theft", v.global_position, player); return v

# --- a pickpocket now and then --------------------------------------------------
func start_theft() -> bool:
	var o := people.filter(func(n): return n.state == "act" and n.named == "" and n.brain.job != "police" and n.global_position.distance_to(player.global_position) < 40 and not n.brain.look in ["woman_sari", "woman_elder"])
	var bad := o.filter(func(n): return n.brain.work.is_empty() and n.legs.is_empty())      # nobody turns thief on the way to the bank counter
	if o.size() < 2 or bad.is_empty(): return false
	bad.sort_custom(func(a, b): return a.brain.kind < b.brain.kind); thief = bad[0]; o.erase(thief); victim = o[0]; thief.global_position = victim.global_position + Vector3(2.4, 0, 1.2); thief._resume(); thief.steal_run(); thief._flee_from(victim.global_position); victim._start("shout", thief, thief.global_position)
	get_tree().create_timer(1.6, false).timeout.connect(func(): if is_instance_valid(thief) and is_instance_valid(victim) and thief.stolen and victim.state != "down": victim._start("chase", thief, thief.global_position))
	GameState.toast.emit("Pickpocket!", "Someone grabbed a bag. Stop the thief."); return true
func recovered(t: Npc, by: Node3D) -> void:
	if t != thief: return
	thief = null; t.stolen = false
	if by is Player: GameState.coins += 60; GameState.toast.emit("Thief stopped", "The owner thanks you with ₹60."); Sfx.play("coin", -5); if is_instance_valid(victim): victim.brain.opinion = 1.0; victim._resume(); victim.say("thanks"); victim.rig.act = "greet"
	if by is Player: for o in people: if o.global_position.distance_to(t.global_position) < 25: o.brain.opinion = minf(1, o.brain.opinion + 0.3); o.brain.learn({"what": "caught a thief", "text": "Someone caught a bag thief near %s and gave the bag back!" % World.place_name(t.global_position), "you": true, "bad": false, "seen": true, "t": Talk.clock})
func escaped(t: Npc) -> void: t.stolen = false; if t == thief: thief = null

# --- keeping the street alive --------------------------------------------------
func _physics_process(dt: float) -> void:
	clock += dt; Talk.clock += dt
	_t -= dt; if _t > 0 or not player or not World.P or residents.is_empty(): return
	_t = 0.15; var p := player.global_position; _event -= 0.15
	for i in range(cars.size() - 1, -1, -1):      # a wreck is towed when nobody looks, so that a crash never empties the street
		var w := cars[i]; if not w.wrecked or w.stuck < 20.0: continue
		if w.stuck > 75.0 and w.global_position.distance_to(p) > 9.0 or not _in_view(w.global_position): stats["towed"] = stats.get("towed", 0) + 1; w.queue_free(); cars.remove_at(i)
	var dead := cars.filter(func(c): return c.wrecked).size()
	for i in range(cars.size() - 1, -1, -1): var d := cars[i].global_position.distance_to(p); if d > 200 or (cars[i].stuck > 5 and d > 60) or cars.size() - dead > Settings.v.traffic + 6: cars[i].queue_free(); cars.remove_at(i)
	for i in range(people.size() - 1, -1, -1):
		var o := people[i]; var away := o.global_position.distance_to(p); if o.has_meta("wanted") and away < 140: continue
		if o.has_meta("keep"): continue      # waits at the kerb for you, also far ahead
		if away > 85 or people.size() > Settings.v.npcs + 3 * law.stars() and (away > 30 or Settings.v.npcs == 0): o._leave(); o.brain.npc = null; citizens.gone(o); o.queue_free(); people.remove_at(i)
	for k in taken.keys(): if not is_instance_valid(taken[k]): taken.erase(k)
	if closed: law.clear()
	elif cars.size() - mini(dead, 6) < roundi(Settings.v.traffic * Growth.crowd()) + (6 if _signals.hand.size() > 0 and Settings.v.traffic > 0 else 0): for i in (4 if cars.size() < Settings.v.traffic * 0.7 else 1): _add_car(p)
	fresh -= 0.15; for i in (12 if fresh > 0 else 1): if people.size() < roundi(Settings.v.npcs * Growth.crowd()): _add_visitor(p) if law.stars() == 0 and _rng.randf() < 0.5 and people.filter(func(o): return o.brain.visitor).size() < Settings.v.npcs * 0.55 else _add_npc(p)
	if _event <= 0: _event = 90.0 + 80.0 * _rng.randf(); if law.stars() == 0 and not closed and not player.air and not player.vehicle and GameState.playtime > 60: start_theft()
	for c in cars:
		if c.speed < 3.5 or player.vehicle: continue
		var d := player.global_position - c.global_position; var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); if absf(d.y) < 1 and d.dot(f) > 0 and d.dot(f) < c.size.z / 2 + 0.7 and absf(d.dot(f.cross(Vector3.UP))) < c.size.x / 2 + 0.25: player.damage(c.speed * 3); player.velocity += f * c.speed + Vector3.UP * 3
## A free place to stand with a monument in view, reachable in a straight line from where the visitor is now.
func view_spot(from: Vector3, first := false) -> Array:
	var L: Dictionary = {}; var bd := 190.0
	for l in World.P.head.landmarks: var d := Vector2(l.p[0] - from.x, l.p[2] - from.z).length(); if l.type != "houseboat" and d < bd: bd = d; L = l
	if L.is_empty(): return []
	var sp := get_world_3d().direct_space_state; var c := Vector3(L.p[0], 0, L.p[2])
	for i in 8:
		var a := _rng.randf() * TAU; var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * (L.clear + _rng.randf_range(4, 45)) if first and i % 2 == 0 else (from + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(12, 60)) if first else from + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(3, 14); var h := World.P.height(q.x, q.z)
		if h < World.water_level() + 0.3 or not first and Vector2(q.x - c.x, q.z - c.z).length() > 190: continue
		if Nav.at(World.P, q) >= 0 or World.P.land_at(q.x, q.z) > 15 or absf(World.P.height(q.x + 1.5, q.z) - h) > 0.8 or absf(World.P.height(q.x, q.z + 1.5) - h) > 0.8: continue
		var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, h + 25, q.z), Vector3(q.x, h - 1, q.z), 17)); if r.is_empty() or r.position.y > h + 0.6: continue
		q.y = r.position.y; if not first and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.9, q + Vector3.UP * 0.9, 16)).is_empty(): continue
		return ["view", q, atan2(c.x - q.x, c.z - q.z)]
	return []
## Nobody appears out of nothing: not in front of the camera, unless far down the street.
func _in_view(q: Vector3) -> bool:
	if fresh > 0: return false
	var c := get_viewport().get_camera_3d(); return c != null and c.global_position.distance_to(q) < 58.0 and c.is_position_in_frustum(q + Vector3.UP) and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, q + Vector3.UP * 1.5, 17)).is_empty()
func _add_visitor(p: Vector3) -> void:
	var q := view_spot(p, true); if q.is_empty() or _in_view(q[1]) or q[1].distance_to(p) > 80 or q[1].distance_to(p) < 9: return
	var b: Brain = null; for i in 30: var c: Brain = residents[_rng.randi() % residents.size()]; if not c.away() and c.due() == "out" and c.trail.is_empty() and c.job in ["tourist", "student", "home maker", "retired", "devotee", "office worker"]: b = c; break
	if not b: return
	b.visitor = true; var n := Npc.make(b); n.mgr = self; n.player = player; add_child(n); people.append(n); n.e = -1; n.goal = q[1]; n.global_position = q[1]; n._heading = q[2]; n._think(); n.acted.connect(func(a): stats[a] = stats.get(a, 0) + 1)
func _edge(p: Vector3, r: float) -> int:
	var q := p + Vector3(_rng.randf_range(-r, r), 0, _rng.randf_range(-r, r)); var g: PackedInt32Array = World.P.grid.get(Vector2i(floori(q.x / 50), floori(q.z / 50)), PackedInt32Array()); return g[_rng.randi() % g.size()] if g.size() > 0 else -1
const MIX := ["auto", "auto", "auto", "car", "hatch", "hatch", "suv", "taxi", "scooter", "moped", "moped", "bike", "bike", "bus", "bus", "lorry", "pickup", "tractor", "digger", "cycle", "cycle", "escooter", "cruiser", "streetbike", "racer", "sedan", "van", "tipper", "coach", "raja", "raja", "kutti", "kutti", "rani", "jeep", "vandi", "vandi"]
func _add_car(p: Vector3) -> void:
	var P := World.P; var k: String = MIX[_rng.randi() % MIX.size()]; var e := _edge(p, 170); if e < 0 or P.elen[e] < 12: return
	if _signals.hand.size() > 0: var near := P.nearest(P.npos[_signals.hand.k] + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 110.0, 6, 3); if near[0] >= 0 and P.elen[near[0]] > 12: e = near[0]      # whoever comes near a crossing that is directed by hand wants to cross it
	var d := 0 if P.eoneway(e) or _rng.randf() < 0.5 else 1; if not TrafficCar.usable(P, e * 2 + d, k): return
	var f := _rng.randf(); var at := P.along(e, P.elen[e] * f, 1 if d == 0 else -1); var far: float = at[0].distance_to(p); if far < (30 if cars.size() < 4 or _signals.hand.size() > 0 else (65 if _in_view(at[0]) else 45)) or far > 185: return
	for c in cars: if c.global_position.distance_to(at[0]) < 13: return
	for o in get_tree().get_nodes_in_group("drivable"): if o.global_position.distance_to(at[0]) < 9: return
	var c := TrafficCar.make(k, Brain.make(_rng.randi() & 0xffffff, P.head.state, "driver"))
	if k == "bus" and lines.size() > 0: c.line = lines[_rng.randi() % lines.size()]; c.heading_to = _rng.randi() % 2; if not c.line.to[0].has(P.enode(e, 0)) and not c.line.to[0].has(P.enode(e, 1)): c.line = {}
	if c.line.size() > 0: BusDress.tell(c._model, c.line.name, c.line.ends[c.heading_to])
	c.mgr = self; add_child(c); c.start(e, 1 if d == 0 else -1, f); cars.append(c)
func _add_npc(p: Vector3) -> void:
	var b: Brain = null; var post: Array = []; var P := World.P; var cops := 0; var sellers := 0; for o in people: cops += int(o.brain.job == "police"); sellers += int(o.post.size() > 0)
	if true: for q in World.spots: if sellers < Settings.v.npcs * 0.35 and q[0] == "vendor" and not taken.has(q[1]) and q[1].distance_to(p) < 60 and _rng.randf() < 0.5: post = q; break
	var _shore := Vector3.INF; if World.P.sea and GameState.hour > 4 and GameState.hour < 19 and _rng.randf() < 0.5 and people.filter(func(o): return o.brain.job == "fisher").size() < 3: for q in World.spots: if q[0] == "wade" and q[1].distance_to(p) < 70 and q[1].distance_to(p) > 9 and _rng.randf() < 0.4: _shore = q[1]; break
	var want := "street vendor" if post.size() > 0 and not DayNight.dark() else ("fisher" if _shore != Vector3.INF else ("police" if law.stars() == 0 and cops == 0 and _rng.randf() < 0.02 else ""))
	if post.is_empty() and want == "" and _passer(p): return
	for i in 40: var c: Brain = residents[_rng.randi() % residents.size()]; if not c.away() and (c.due() == "out" and c.trail.is_empty() and Citizens.now(c)[1] != "field" or i > 30 and not Citizens.now(c)[1] in ["work", "field"]) and (c.job == want if want != "" else not c.job in ["fisher", "street vendor", "police"]): b = c; break
	if not b: return
	if want == "fisher": b.visitor = false; var f := Npc.make(b); f.mgr = self; f.player = player; add_child(f); people.append(f); f.e = -1; f.goal = _shore; f.global_position = _shore; f._think(); f.acted.connect(func(a): stats[a] = stats.get(a, 0) + 1); return
	b.visitor = false; var e := _edge(p, 32 if fresh > 0 else 60); if e < 0 or P.ecls(e) > 10 or P.ecls(e) == 0: return
	var sp := _rng.randf() * P.elen[e]; var at := Npc.lane(P, e, sp, 1, 1.0); var far := at.distance_to(p)
	if want != "street vendor" and (far < (5 if fresh > 0 else (8 if people.size() < 6 else 28)) or far > 75): return
	if absf(at.y - p.y) > 40 or want != "street vendor" and _in_view(at): return
	var n := Npc.make(b); n.mgr = self; n.player = player; add_child(n); people.append(n); if b.health < 60: b.health = 80
	if want == "street vendor": n.post = post
	b.trail = PackedVector3Array(); b.step = Citizens.due(b); n.place(e, sp, 1 if _rng.randf() < 0.5 else -1)
	if post.size() > 0 and want == "street vendor": n._do("sell", {"vendor": post}); n.global_position = post[1]
	n.acted.connect(func(a): stats[a] = stats.get(a, 0) + 1)
## A resident whose own day brings them past here: walking to work, coming home, out in the field.
func _passer(p: Vector3) -> bool:
	var b := citizens.near(p, 6 if fresh > 0 or people.size() < 6 else 26, 74); if not b or _in_view(b.pos): return false
	b.visitor = false; var n := Npc.make(b); n.mgr = self; n.player = player; add_child(n); people.append(n); n.acted.connect(func(a): stats[a] = stats.get(a, 0) + 1); n.e = -1; n.global_position = Nav.free_(World.P, b.pos); n.side = 1.0 if b.id % 2 else -1.0; if b.health < 60: b.health = 80
	stats["passer"] = stats.get("passer", 0) + 1; if b.trail.is_empty(): n._resume(); return true
	if citizens.send(n) and n.legs.size() > 0: n.global_position = Geometry3D.get_closest_point_to_segment(n.global_position, n.goal, n.legs[0]); n.global_position.y = World.ground(n.global_position) + 0.1
	else: n._resume()
	return true
func at_work(n: Npc) -> void:
	if not citizens.reached(n): n._resume(); return
	stats["at_work"] = stats.get("at_work", 0) + 1; n._leave(); n.brain.npc = null; people.erase(n); n.queue_free()
