class_name Shade extends Node3D
## The quiet side of a town: hideouts where the police do not come, a dealer in old things who asks no questions,
## and gold, stones and sealed packets that somebody lost in the street. What these bring in a day has a limit, so hurting people never pays.
const RADIUS := 8.0
const NAMES := ["Broken brick shed", "Tin roof behind the trees", "The old pump house"]
const FIND := {"g_ring": 0.34, "g_coin": 0.24, "packet": 0.24, "g_chain": 0.10, "stone": 0.08}      # what lies about, and how often
const FINDS_A_DAY := 4                # pieces, from the ground and from people together
const PAY_A_DAY := 2400               # what the dealer pays in one day for small things
const CARS_A_DAY := 2
const SWIPE := ["auto", "scooter", "bike", "hatch", "car", "suv"]
static var current: Shade
var main: Node
var holes: Array = []                 # {p, name, node}
var hid := false                      # nobody knows where you are
var lying := {}                       # number -> node
var _at: Array = []                   # [where, what] of today's lost things
var _day := -1
var _heat := 0.0
var _in := -1
var _tick := 0.0
var _said := -99.0
var _r := RandomNumberGenerator.new()
func _ready() -> void: current = self
static func hidden() -> bool: return current != null and current.hid
static func book() -> Dictionary: return GameState.more.get_or_add("shade", {"found": {}, "burnt": {}, "day": -1, "n": 0, "got": [], "paid": 0, "cars": 0, "trust": 0})
static func now() -> float: return GameState.day * 24.0 + GameState.hour
## The counters of the day start again every morning.
static func today() -> Dictionary:
	var b := book(); if int(b.day) != GameState.day: b.day = GameState.day; b.n = 0; b.got = []; b.paid = 0; b.cars = 0
	return b
func law() -> Law: return main.traffic.law
func arrive() -> void:
	current = self; hid = false; _in = -1; _day = -1; for q in holes: q.node.queue_free()
	holes.clear(); for k in lying: lying[k].queue_free()
	lying.clear(); _at.clear(); var F: Fair = main.fair; var keep: int = F._r.state; F._r.seed = hash(World.P.id) + 4242
	var kept: Array = book().get_or_add("at", {}).get(World.P.id, [])
	if kept.size() > 0:      # a hideout never moves once the town has it
		for i in kept.size(): var k: Array = kept[i]; var p := Vector3(k[0], World.P.height(k[0], k[1]), k[1]); F.taken.append([p, 6.0]); holes.append({"p": p, "name": NAMES[i], "node": _hut(p, float(k[2]), i)})
		F._r.state = keep; return
	for i in 3:
		var p := F.free_land(5.0, 120.0 + i * 90.0, 520.0 + i * 160.0, 0.16); var yaw := 0.0
		if p == Vector3.INF:      # a crowded town: the yard beside a door nobody uses
			var d: Array = main.life.doors(3, 150.0, 900.0, 910 + i); if d.is_empty(): continue
			p = d[i % d.size()].p if d[i % d.size()].p is Vector3 else Vector3(d[i % d.size()].p[0], 0, d[i % d.size()].p[2]); yaw = float(d[i % d.size()].yaw); p += Vector3(sin(yaw), 0, cos(yaw)) * 1.6; p.y = World.P.height(p.x, p.z)
		else: var e := World.P.nearest(p, 9, 3); if e[0] >= 0: var q: Vector3 = World.P.along(e[0], e[1])[0]; yaw = atan2(p.x - q.x, p.z - q.z)      # its back to the road
		F.taken.append([p, 6.0]); holes.append({"p": p, "name": NAMES[i], "node": _hut(p, yaw, i)}); kept.append([p.x, p.z, yaw])
	F._r.state = keep; book().at[World.P.id] = kept

# --- hideouts --------------------------------------------------------------------------------
## Three walls and a roof with their back to the road, sacks to sit on, a lamp that hardly burns.
func _hut(p: Vector3, yaw: float, i: int) -> Node3D:
	var n := Node3D.new(); n.position = Vector3(p.x, World.P.height(p.x, p.z), p.z); n.rotation.y = yaw; add_child(n); var b := MeshBuilder.new(); var c: Color = [Color(0.50, 0.30, 0.22), Color(0.42, 0.45, 0.44), Color(0.52, 0.50, 0.44)][i]; var m: String = ["paint", "metal", "concrete"][i]
	var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; n.add_child(bd)
	for q in [[Vector3(0, 0.9, -2.0), Vector3(4.4, 3.0, 0.14)], [Vector3(-2.13, 0.9, 0), Vector3(0.14, 3.0, 4.0)], [Vector3(2.13, 0.9, 0), Vector3(0.14, 3.0, 4.0)]]:
		b.box(m, q[0], q[1], c, "fblrt", true); var s := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; s.shape = x; s.position = q[0]; bd.add_child(s)
	b.box("metal", Vector3(0, 2.45, 0.1), Vector3(4.8, 0.07, 4.7), Color(0.40, 0.31, 0.26), "fblrtd"); for q in [Vector3(-1.4, 0.22, -1.3), Vector3(-0.5, 0.22, -1.4), Vector3(1.4, 0.3, -1.2)]: b.box("cloth", q, Vector3(0.8, 0.44, 0.6), Color(0.60, 0.50, 0.34), "fblrt", true)
	b.box("wood", Vector3(1.5, 0.35, 0.6), Vector3(0.6, 0.7, 0.6), Color(0.42, 0.29, 0.17), "fblrt", true); b.lathe("gloss", Vector3(1.5, 0.70, 0.6), [Vector2(0.07, 0), Vector2(0.08, 0.10), Vector2(0.04, 0.2), Vector2(0.0, 0.22)], 10, Color(0.95, 0.70, 0.25))
	var mi := MeshInstance3D.new(); mi.mesh = b.commit(); mi.visibility_range_end = 140; n.add_child(mi); var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.72, 0.38); l.light_energy = 0.5; l.omni_range = 4.0; l.position = Vector3(1.3, 1.1, 0.5); l.distance_fade_enabled = true; l.distance_fade_begin = 30.0; n.add_child(l)
	var sp := Fair.Spot.new(); sp.label = "Sit down and wait an hour"; sp.position = Vector3(-0.6, 0, -0.5); sp.f = rest_; n.add_child(sp); return n
func rest_() -> void:
	if law().stars() > 0 and not hid: GameState.toast.emit("Not now", "They saw you come in here."); return
	main.life._do("sit_ground", 2.5, func(): law().clear(); main.life.skip(1.0); GameState.energy = minf(1.0, GameState.energy + 0.05); GameState.toast.emit("An hour goes by", "A gecko looks at you. It will not tell anybody."))
func key(i: int) -> String: return "%s/%d" % [World.P.id, i]
func knows(i: int) -> bool: return book().found.has(key(i))
func burnt(i: int) -> bool: return float(book().burnt.get(key(i), -1.0)) > now()
func inside(p: Vector3) -> int:
	for i in holes.size(): if Vector2(p.x - holes[i].p.x, p.z - holes[i].p.z).length() < RADIUS: return i
	return -1
func learn(i: int, how: String) -> void:
	if knows(i): return
	book().found[key(i)] = GameState.day; GameState.count("hideout"); Sfx.play("complete", -10); GameState.toast.emit("A quiet place: " + holes[i].name, how)
## Does an officer see you at this moment? Being near is not enough: there has to be a free line.
func eyes() -> bool:
	var F: Force = main.force; var p: Vector3 = main.player.global_position
	for o in main.traffic.people: if o.brain.job == "police" and not o.dead and o.state != "down" and o.global_position.distance_to(p) < 42.0 and F._sight(o.global_position + Vector3.UP * 1.6): return true
	for u in F.units: if Force.is_police(u.kind) and not u.leaving and u.global_position.distance_to(p) < 55.0 and F._sight(u.global_position + Vector3.UP * 1.6): return true
	return F.heli != null and not F.heli.leaving and F._sight(F.heli.global_position)
func burn(i: int, why: String) -> void: hid = false; book().burnt[key(i)] = now() + 24.0; GameState.toast.emit("This place is burnt", why + " For a day it is no hideout."); Sfx.play("fail", -8)
func _hide(i: int) -> void:
	hid = true; var L := law(); _heat = L.heat; L.pending = 0.0; var c: Vector3 = holes[i].p
	if L.last_at == Vector3.INF or L.last_at.distance_to(c) < RADIUS + 45.0:      # they look where they saw you last, streets away
		var a := randf() * TAU; L.last_at = World.P.roadside(c + Vector3(cos(a), 0, sin(a)) * 90.0, 1.0, 1.0)
	if main.force.heli: main.force.heli.leaving = true
	GameState.toast.emit("Nobody saw you", "Stay inside and keep quiet. They will get tired of looking.")
func _keep_out(i: int) -> void:      # a patrol that strays near thinks of something else to do
	var c: Vector3 = holes[i].p
	for o in main.traffic.people:
		if o.brain.job != "police" or o.dead or o.state == "down" or o.global_position.distance_to(c) > RADIUS + 5.0: continue
		var away: Vector3 = (o.global_position - c) * Vector3(1, 0, 1); if away.length() < 0.5: away = Vector3.RIGHT
		var q: Vector3 = World.P.roadside(c + away.normalized() * 60.0, 1.0, 1.0); o.follow(PackedVector3Array([o.global_position + away.normalized() * 6.0]), q)
func _hole(dt: float) -> void:
	var P: Player = main.player; var i := -1 if main.life.room or P.air else inside(P.global_position); var L := law()
	if i < 0: if hid: hid = false; if L.stars() > 0: GameState.toast.emit("Out in the open", "They are still looking for you.")
	if i < 0: _in = -1; return
	if not knows(i): learn(i, "No window, no neighbour, no police. Remember the way: it is on your map now.")
	if hid:
		if L.heat > _heat + 0.05: burn(i, "The noise was heard three streets away."); return
		L.blind = maxf(L.blind, 12.0); L._seen = minf(L._seen, 0.0); L.pending = 0.0; L.heat = maxf(0.0, L.heat - dt * 0.12); _heat = L.heat; _keep_out(i)
		if L.stars() == 0: hid = false; L.clear(); main.traffic.stats["hid"] = int(main.traffic.stats.get("hid", 0)) + 1; GameState.count("hid"); GameState.toast.emit("They gave up", "The street is quiet again.")
	elif L.stars() > 0 and burnt(i):
		if _in != i: GameState.toast.emit("Not here", "They know this place since yesterday.")
	elif L.stars() > 0:
		if eyes(): burn(i, "An officer saw you go in.")
		else: _hide(i)
	_in = i

# --- lost things -----------------------------------------------------------------------------
static func left() -> int: return maxi(0, FINDS_A_DAY - int(today().n))
static func pocket(id: String) -> bool:
	if left() <= 0: return false
	today().n = int(today().n) + 1; Goods.give(id); GameState.count("found"); return true
func _scatter() -> void:
	_day = GameState.day; for k in lying: lying[k].queue_free()
	lying.clear(); _at.clear(); _r.seed = hash(World.P.id) + GameState.day * 131; var c: Vector3 = main.spawn_point()
	for i in 9:
		var a := _r.randf() * TAU; var q := World.clamp_pos(c + Vector3(cos(a), 0, sin(a)) * _r.randf_range(40.0, 420.0)); var e := World.P.nearest(q, 9, 2); if e[0] < 0 or World.P.ebridge(e[0]): continue
		var p: Vector3 = World.P.roadside(World.P.along(e[0], e[1])[0], 1.0 if i % 2 else -1.0, _r.randf_range(0.5, 1.4)); if World.P.on_road(p, -0.2): continue
		var w := _r.randf(); var id := "g_ring"; for k in FIND: w -= FIND[k]; if w <= 0.0: id = k; break
		p.y = World.ground(p) + 0.03; _at.append([p, id])
func _lost() -> void:
	if _day != GameState.day: _scatter()
	var P: Player = main.player; var got: Array = today().got
	for i in _at.size():
		var k := "%s/%d" % [World.P.id, i]; var d: float = _at[i][0].distance_to(P.global_position); var gone: bool = k in got or left() <= 0
		if d < 45.0 and not gone and not lying.has(i): lying[i] = _thing(_at[i][1], _at[i][0])
		elif lying.has(i) and (d > 60.0 or gone): lying[i].queue_free(); lying.erase(i)
		if d < 1.5 and not gone and P.vehicle == null and not main.life.room and pocket(_at[i][1]): got.append(k); Sfx.play("coin", -6, 1.3); GameState.toast.emit("Found: " + Goods.info(_at[i][1]).n, "Somebody will miss it. The dealer in old things will not ask who.   %d more today" % left())
func _thing(id: String, p: Vector3) -> Node3D:
	var b := MeshBuilder.new(); var gold := Color(0.95, 0.70, 0.22); match id:
		"packet": b.box("paint", Vector3(0, 0.05, 0), Vector3(0.24, 0.10, 0.16), Color(0.55, 0.42, 0.27), "fblrt", true); b.box("cloth", Vector3(0, 0.052, 0), Vector3(0.02, 0.105, 0.165), Color(0.85, 0.80, 0.68), "fblrt"); b.box("cloth", Vector3(0, 0.052, 0), Vector3(0.245, 0.105, 0.02), Color(0.85, 0.80, 0.68), "fblrt")
		"stone": b.lathe("glass", Vector3.ZERO, [Vector2(0.0, 0.0), Vector2(0.05, 0.045), Vector2(0.035, 0.065), Vector2(0.0, 0.066)], 8, Color(0.75, 0.92, 1.0))
		"g_coin": b.lathe("metal", Vector3.ZERO, [Vector2(0.06, 0), Vector2(0.06, 0.012), Vector2(0, 0.014)], 18, gold)
		_: for i in 20: var a := TAU * i / 20.0; b.box("metal", Vector3(cos(a), 0, sin(a)) * (0.05 if id == "g_ring" else 0.11) + Vector3(0, 0.012, 0), Vector3(0.018, 0.018, 0.018), gold, "fblrt")
	var n := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); add_child(n); n.global_position = p
	var g := Label3D.new(); g.text = "✦"; g.font_size = 60; g.pixel_size = 0.004; g.billboard = BaseMaterial3D.BILLBOARD_ENABLED; g.modulate = Color(1.0, 0.9, 0.5) if id != "packet" else Color(0.9, 0.85, 0.7); g.outline_size = 0; g.position.y = 0.28; g.visibility_range_end = 26.0; n.add_child(g); return n
## Some people like to show what they have. Never children, students or officers.
static func rich(b: Brain) -> bool: return b.job in ["shopkeeper", "office worker", "tourist", "retired", "home maker", "doctor", "bank clerk"] and absi(hash(b.id)) % 9 == 0
## Called when pockets are searched: gold counts for the same few pieces a day and the same limit of rupees.
static func gold_of(n: Npc, room_: int) -> String:
	if not rich(n.brain) or room_ < int(Goods.info("g_chain").p) or not pocket("g_chain"): return ""
	return " and a gold chain"
func _shine() -> void:      # hang the chain on those who wear one, when they come near
	for o in main.traffic.people: if not o.has_meta("shine") and o.global_position.distance_to(main.player.global_position) < 30.0: o.set_meta("shine", rich(o.brain)); if o.get_meta("shine") and o.rig.skel.find_bone("neck") >= 0: Goods._attach(o.rig, "chain", Color(0.95, 0.70, 0.22)); return

# --- the dealer ------------------------------------------------------------------------------
const WHO := "Kuruvi Mama"
static func trust() -> int: return int(book().trust)
func dealer() -> void:
	var L: Life = main.life; var H: Heist = main.heist; if H.job.size() > 0 or H.plan.size() > 0: H.boss(); return
	var o := [["Buy something", buy], ["Sell small things", sell], ["Sell a vehicle", vehicles_], ["Work for me?", work]]; if range(holes.size()).any(func(i): return not knows(i)): o.append(["Where does nobody look? · ₹250", tip])
	o.append(["Only looking", L.close]); L._list(WHO, ["Old things, odd things, things that fell off a lorry. I ask nothing.", "You again! Wipe your feet. What fell off the lorry today?", "My favourite pair of eyes. Tea is coming."][clampi(trust() / 2, 0, 2)], o)
static func price(id: String) -> int: return int(Goods.info(id).p * (0.4 if Goods.info(id).get("slot", "") == "weapon" else 1.0) * (1.0 + 0.04 * mini(trust(), 5)))
## Under the counter: a little dearer than the arms shop, and nobody asks for a paper. What he has changes from day to day.
const STOCK := ["country", "pistol", "revolver", "smg", "ammo_9", "ammo_12", "ammo_303", "lathi", "rod", "vest", "gloves", "crackers", "phone_a"]
static func cost(id: String) -> int: return int(ceilf(Goods.info(id).p * (1.15 - 0.02 * mini(trust(), 5)) / 5.0)) * 5
func stock() -> Array:
	var o := []; for id in STOCK: if not Goods.info(id).is_empty() and int(Goods.info(id).p) > 0 and (id.begins_with("ammo") or absi(hash([id, GameState.day, World.P.id])) % 10 < 7): o.append(id)
	return o
func buy() -> void:
	var o := []; for id in stock(): o.append(["%s · ₹%s%s" % [Goods.info(id).n, Store.money(cost(id)), "  (you have one)" if Goods.one_time(id) and Goods.count(id) > 0 else ""], buy_one.bind(id)])
	o.append(["Back", dealer]); main.life._list(WHO, "No bill, no name, no questions. What is on the table is on the table.", o)
func buy_one(id: String) -> void:
	if Goods.one_time(id) and Goods.count(id) > 0: main.life.ask(WHO, "You have one of these already. One pair of hands, one gun.", [["True", buy]]); return
	if not main.life.pay(cost(id), Goods.info(id).n): return
	Goods.give(id); GameState.count("shady"); Sfx.play("click", -6); GameState.toast.emit(Goods.info(id).n, "Wrapped in newspaper. Do not open it in the street."); buy()
static func loot() -> Array:      # what he takes from you: finds, and weapons at forty percent
	return FIND.keys() + GameState.bag.keys().filter(func(id): return Goods.info(id).get("slot", "") == "weapon" and int(Goods.info(id).get("p", 0)) > 0)
func sell() -> void:
	var o := []; var b := today(); for id in loot():
		var n := Goods.count(id); if n <= 0: continue
		o.append(["%s, %d in your pocket · ₹%d each" % [Goods.info(id).n, n, price(id)], sell_one.bind(id)])
	if o.is_empty(): main.life.ask(WHO, "Your pockets are as empty as my tea glass. Look at the roadside, people lose everything.", [["I will look", main.life.close]]); return
	o.append(["Back", dealer]); main.life._list(WHO, "Gold by weight, stones by light, sealed packets unopened. I have ₹%s left for today." % Store.money(maxi(0, PAY_A_DAY - int(b.paid))), o)
func sell_one(id: String) -> void:
	var b := today(); var p := price(id); if int(b.paid) + p > PAY_A_DAY: main.life.ask(WHO, "My tin box is empty for today. Come tomorrow.", [["Tomorrow, then", main.life.close]]); return
	if Goods.count(id) <= 0: return
	Goods.take(id); if Goods.count(id) <= 0 and Goods.info(id).get("slot", "") == "weapon" and main.arms.id == id: main.arms.take("")
	b.paid = int(b.paid) + p; GameState.coins += p; GameState.count("fence"); main.life.note("Old things", p); Sfx.play("coin", -4); sell()
## Vehicles you took, standing near his door.
func hot() -> Array:
	var at: Vector3 = main.life.out_at if main.life.room else main.player.global_position; return main.vehicles.filter(func(v): return is_instance_valid(v) and v.stolen and v.global_position.distance_to(at) < 40.0)
static func offer(v: Vehicle) -> int: var w := Motors.worth({"kind": v.kind, "st": Garage.state(v)}); return clampi(int(w * 0.02 / 10.0) * 10, 200, 2600) / (1 + int(today().cars))
func vehicles_() -> void:
	var h := hot(); if h.is_empty(): main.life.ask(WHO, "I see no vehicle at my door. Park it close, and do not honk.", [["I will bring one", main.life.close]]); return
	if int(today().cars) >= CARS_A_DAY: main.life.ask(WHO, "Two in one day is enough. My yard is not a bus stand.", [["Tomorrow, then", main.life.close]]); return
	if law().stars() > 0: main.life.ask(WHO, "You bring sirens to my door? Go. Come back alone.", [["Sorry", main.life.close]]); return
	var o := []; for v in h: o.append(["%s · ₹%d" % [str(v.spec.name).capitalize(), offer(v)], sell_vehicle.bind(v)])
	o.append(["Back", dealer]); main.life._list(WHO, "By evening it has another colour, and by morning another town.", o)
func sell_vehicle(v: Vehicle) -> void:
	if not is_instance_valid(v) or int(today().cars) >= CARS_A_DAY: return
	var p := offer(v); today().cars = int(today().cars) + 1; main.vehicles.erase(v); v.queue_free(); GameState.coins += p; GameState.count("fence"); main.life.note("Old things", p); Sfx.play("coin", -2); main.life.close(); GameState.toast.emit("Sold · ₹%d" % p, "He counts slowly, so that you count too.")
func tip() -> void:
	var L: Life = main.life; var best := -1; var bd := INF; for i in holes.size(): var d: float = holes[i].p.distance_to(L.out_at if L.room else main.player.global_position); if not knows(i) and d < bd: bd = d; best = i
	if best >= 0 and L.pay(250, "A tip"): learn(best, "About %d metres from here. Marked on your map. Go in only when nobody in khaki looks." % (int(bd / 10.0) * 10)); L.close()
func work() -> void:
	var o := []; for k in Heist.DEAL: o.append(["%s · ₹%d" % [Heist.DEAL[k][0], main.heist.fee(k)], main.heist.deal.bind(k)])
	o.append(["Back", dealer]); main.life._list(WHO, "Three little errands. Nobody gets hurt if you use your head.", o)
## Signs on the map: his shop always, hideouts once you know them.
func signs() -> Array:
	var o := []; for i in holes.size(): if knows(i): o.append({"t": "hide", "n": holes[i].name + (" (burnt today)" if burnt(i) else ""), "p": [holes[i].p.x, holes[i].p.y, holes[i].p.z]})
	return o
## Officers who catch you keep the sealed packets.
static func seized() -> int:
	var n := Goods.count("packet"); if n > 0: GameState.bag.erase("packet")
	return n

func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	_tick -= dt; if _tick > 0.0: return
	_tick = 0.2; _hole(0.2); _lost(); _shine()
