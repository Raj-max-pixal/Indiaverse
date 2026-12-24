class_name Work
## What each trade really does in the street. Every trade has its own routine: a function that is asked for the next piece of
## work and answers [where, gesture, in the hands on the way, in the hands there, seconds, words or ""].
## The routine only runs for people near the player; far away the day plan in Citizens goes on by itself.
## n.job holds the routine's own notes: how many pieces are done, which house comes next, what is carried.

# trade: [first hour, last hour] in the street
const HOURS := {"sweeper": [5, 12], "postman": [9, 17], "milk seller": [4, 9], "newspaper boy": [4, 9], "electrician": [8, 18], "traffic police": [7, 24], "police": [6, 24], "gardener": [6, 17], "security guard": [6, 24], "delivery worker": [9, 24], "labourer": [7, 18], "mason": [8, 17], "waste collector": [6, 13], "water supplier": [6, 18], "plumber": [8, 18], "home maker": [5, 9], "driver": [6, 24], "fisher": [4, 19], "surveyor": [9, 17], "health worker": [9, 16], "painter": [8, 17], "cobbler": [8, 19], "flower seller": [5, 23], "tea boy": [6, 24]}
const TRADES := ["postman", "electrician", "traffic police", "waste collector", "delivery worker", "gardener", "sweeper", "mason", "security guard", "water supplier", "milk seller", "plumber", "painter", "health worker", "newspaper boy", "surveyor", "cobbler", "flower seller", "tea boy"]
const LOOK := {"postman": Color(0.55, 0.44, 0.26), "traffic police": Color(0.92, 0.93, 0.94), "electrician": Color(0.16, 0.30, 0.52), "security guard": Color(0.20, 0.27, 0.42), "waste collector": Color(0.86, 0.42, 0.10), "sweeper": Color(0.86, 0.42, 0.10), "delivery worker": Color(0.76, 0.12, 0.10), "health worker": Color(0.60, 0.78, 0.86), "gardener": Color(0.24, 0.42, 0.20), "tea boy": Color(0.80, 0.72, 0.50), "surveyor": Color(0.85, 0.78, 0.20)}

static func ready_for(n: Npc) -> bool:
	var h: Array = HOURS.get(n.brain.job, []); if h.is_empty() or n.named != "" or n.brain.visitor or not n.post.is_empty(): return false
	if (GameState.hour < h[0] or GameState.hour > h[1]) and not (h[1] == 24 and GameState.hour < DayNight.DUSK) or Weather.rain > 0.6 and not n.brain.job in ["traffic police", "police", "security guard", "delivery worker"]: return false
	return n.e >= 0 and n.break_ <= 0 and World.P.ecls(n.e) <= 11

## The next piece of work, or [] when there is nothing to do here.
static func next(n: Npc) -> Array:
	var J := n.job; if World.P.on_road(n.global_position, -0.5): return [_on(n, 1.0), "", "", "", 0.3, "", n._heading]      # first off the road
	J["n"] = int(J.get("n", 0)) + 1
	match n.brain.job:
		"sweeper": return _sweep(n, J)
		"postman": return _post(n, J)
		"milk seller": return _doors(n, J, 9.0, "bag", ["kneel", 3.0], ["Paal! Fresh milk!", "Milk, akka!"], 3)
		"newspaper boy": return _doors(n, J, 12.0, "paper", ["wave", 1.4], ["Paper!", "Today's paper!"], 4)
		"health worker": return _doors(n, J, 16.0, "bag", ["read", 7.0] if J.n % 2 else ["talk", 5.0], ["Any fever at home?", "Vaccination camp on Sunday!"], 3)
		"electrician": return _poles(n, J)
		"traffic police": return _junction(n, J)
		"police": return _beat(n, J)
		"gardener": return _green(n, J)
		"security guard": return _gate(n, J)
		"delivery worker": return _deliver(n, J)
		"labourer", "mason": return _site(n, J)
		"waste collector": return _waste(n, J)
		"water supplier": return _cans(n, J)
		"plumber": return _repair(n, J, ["kneel", "kneel", "akimbo", "call"], "The pipe is older than me.")
		"painter": return _repair(n, J, ["wave", "wave", "look", "akimbo"], "Two coats and it shines.")
		"cobbler": return _repair(n, J, ["kneel", "kneel", "shout", "kneel"], "Shoes repaired! Two minutes only!")
		"surveyor": return _survey(n, J)
		"home maker": return _kolam(n, J)
		"driver": return _stand(n, J)
		"fisher": return _fish(n, J)
		"flower seller": return _hawk(n, J, "bag", ["Malli! Jasmine, fresh jasmine!", "Flowers for the pooja!"])
		"tea boy": return _tea(n, J)
	return []

# --- places along the kerb ----------------------------------------------------------
## d metres on from here, staying on this street; turns round at its end. The kerb is always clear to walk.
static func _on(n: Npc, d: float) -> Vector3:
	var L := World.P.elen[n.e]; var s := n.s + d
	if s > L - 2 or s < 2: n.dirn = -n.dirn; n.s = clampf(L - n.s, 0, L); n.side = -n.side; s = n.s + absf(d)
	n.s = clampf(s, minf(2, L / 2), maxf(L - 2, L / 2)); return _kerb(n)
## The kerb here, or a little further on where this one belongs to another carriageway.
static func _kerb(n: Npc) -> Vector3:
	var P := World.P; var s0 := n.s; var L := P.elen[n.e]
	for i in 7:
		var s := clampf(s0 + [0.0, 3.0, -3.0, 6.0, -6.0, 10.0, -10.0][i], 0.5, L - 0.5)
		for k in [1.0, -1.0]: var q := Npc.lane(P, n.e, s, n.dirn, n.side * k); if not P.on_road(q, 0.25, n.e): n.s = s; n.side *= k; return q
	return Npc.lane(P, n.e, n.s, n.dirn, n.side)
## Facing the houses, away from the street.
static func _house(n: Npc) -> float: var t: Vector3 = World.P.along(n.e, n.s, n.dirn)[1]; var o := t.cross(Vector3.UP) * n.side; return atan2(o.x, o.z)
static func _street(n: Npc) -> float: return _house(n) + PI
static func _pick(n: Npc, a: Array) -> String: return a[n._rng.randi() % a.size()]
static func _near(n: Npc, kind: String, r: float) -> Vector3:
	var best := Vector3.INF; var bd := r * r
	for c in n.player.loose.main.world.chunks.values(): for m in c.get_meta("marks", {}).get(kind, []): var q: Vector3 = c.position + m; var d := q.distance_squared_to(n.global_position); if d < bd and not n.job.get("seen", []).has(q): bd = d; best = q
	return best
## The nearest thing of a kind beside this very street: go to the kerb next to it.
static func _beside(n: Npc, kind: String, r: float) -> Vector3:
	var q := _near(n, kind, r); if q == Vector3.INF: return q
	var b := World.P.nearest(q, 11, 1); if b[0] != n.e: return Vector3.INF
	var seen: Array = n.job.get("seen", []); seen.append(q); if seen.size() > 6: seen.pop_front()
	n.job["seen"] = seen; n.s = clampf(b[1] if n.dirn > 0 else World.P.elen[n.e] - b[1], 1, World.P.elen[n.e]); n.job["look"] = q
	var a := World.P.along(n.e, n.s, n.dirn); n.side = 1.0 if ((q - a[0]) as Vector3).dot((a[1] as Vector3).cross(Vector3.UP)) > 0 else -1.0; n.s = clampf(n.s - 0.7, 0, World.P.elen[n.e]); return Npc.lane(World.P, n.e, n.s, n.dirn, n.side)
static func _to(n: Npc, q: Vector3) -> float: return atan2(q.x - n.goal.x, q.z - n.goal.z)

# --- the trades ---------------------------------------------------------------------
## Sweeps the kerb metre by metre, then gathers the heap and carries it off.
static func _sweep(n: Npc, J: Dictionary) -> Array:
	match J.n % 6:
		5: return [_on(n, 0.8), "kneel", "broom", "", 4.0, "", _street(n)]
		0: return [_on(n, 14.0), "kneel", "load", "", 2.5, _pick(n, ["", "Throw it in the bin, not on my road!"]), _house(n)]
	return [_on(n, 2.6), "sweep", "broom", "broom", n._rng.randf_range(5, 8), "", _house(n) + n._rng.randf_range(1.2, 1.9)]
## House after house: reads the address, calls, hands the letter over. After ten houses the round is done and tea is due.
static func _post(n: Npc, J: Dictionary) -> Array:
	if J.n % 3 == 1: return [_on(n, n._rng.randf_range(9, 15)), "read", "bag", "paper", 3.5, "", _house(n)]
	if J.n % 3 == 2: return [n.global_position, "shout", "paper", "paper", 1.6, _pick(n, ["Post!", "Letter for you!", "Registered post, sign here!"]), _house(n)]
	J["posted"] = int(J.get("posted", 0)) + 1; n.mgr.stats["post"] = n.mgr.stats.get("post", 0) + 1; if J.posted % 10 == 0: n.break_ = 40.0
	return [n.global_position, "greet", "", "", 2.0, "", _house(n)]
static func _doors(n: Npc, J: Dictionary, gap: float, held: String, act: Array, call: Array, every: int) -> Array:
	return [_on(n, gap * n._rng.randf_range(0.8, 1.3)), act[0], held, held if act[0] in ["read"] else "", act[1], _pick(n, call) if J.n % every == 0 else "", _house(n)]
## From pole to pole: looks up at the wires, points out the fault, rings the office.
static func _poles(n: Npc, J: Dictionary) -> Array:
	var k: int = J.n % 4; if k == 1: var q := _beside(n, "pole", 75.0); J["at"] = q != Vector3.INF; n.goal = q if J.at else _on(n, 22.0); return [n.goal, "lookup", "bag", "", 6.0, "", _to(n, J.look) if J.at else _house(n)]
	var face: float = n._heading
	return [n.global_position, ["call", "", "point", "kneel"][k], "", "phone" if k == 0 else "", [6.0, 1.0, 3.0, 6.0][k], ["Supply back in ten minutes, sir.", "", "That line there. See the spark?", ""][k] if n._rng.randf() < 0.6 else "", face]
## At the corner of the junction: holds back the side that has red and waves the other one through. Whistles at whoever pushes.
static func _junction(n: Npc, J: Dictionary) -> Array:
	var P := World.P; var S: Signals = n.mgr._signals
	if not J.has("node") or P.npos[J.node].distance_to(n.global_position) > 60:
		var bd := 45.0 * 45.0; J.erase("node"); for k in [P.enode(n.e, 0), P.enode(n.e, 1)]: var d: float = P.npos[k].distance_squared_to(n.global_position); if P.nodes[k].size() > 2 and d < bd: bd = d; J["node"] = k
		if not J.has("node"): return [_on(n, 24.0), "akimbo", "", "", 3.0, "", _street(n)]
		var first: bool = P.enode(n.e, 0) == J.node; n.s = minf(3.5 + P.ewidth(n.e) * 0.6, P.elen[n.e] / 2); if first != (n.dirn > 0): n.s = P.elen[n.e] - n.s
		var q := Npc.lane(P, n.e, n.s, n.dirn, n.side)
		for i in 24:
			if not P.on_road(q, 0.25, n.e): break
			n.side = -n.side; if i % 2: n.s = maxf(1, n.s - 1.5) if first != (n.dirn > 0) else minf(P.elen[n.e] - 1, n.s + 1.5)
			q = Npc.lane(P, n.e, n.s, n.dirn, n.side)
		return [q, "akimbo", "", "", 2.0, "", _street(n)]
	var c := P.npos[J.node] as Vector3; var car: TrafficCar = null; var bd := 30.0
	for o in n.mgr.cars: var d: float = o.global_position.distance_to(c); if d < bd: bd = d; car = o
	if not car: return [n.global_position, ["fold", "look", "akimbo"][J.n % 3], "", "", 4.0, "", atan2(c.x - n.global_position.x, c.z - n.global_position.z)]
	var f := Vector3(sin(car.rotation.y), 0, cos(car.rotation.y)); var free: bool = S.go(J.node, f) and car._gap > 5; var q := car.global_position - n.global_position; if J.n % 4 == 0: Sfx.at("swing", n.global_position, -3, 2.2)
	n.mgr.stats["directed"] = n.mgr.stats.get("directed", 0) + 1; return [n.global_position, "wave" if free else "halt", "", "", 3.0, "" if J.n % 5 else ("Go, go, go!" if free else "Stop! Behind the line!"), atan2(q.x, q.z)]
## Walks the beat, checks shutters, asks people how things are, reports by phone.
static func _beat(n: Npc, J: Dictionary) -> Array:
	if n.mgr.law.stars() > 0: return []
	match J.n % 5:
		1: return [_on(n, 22.0), "look", "lathi", "lathi", 4.0, "", _house(n)]
		2: return [_on(n, 12.0), "point", "lathi", "lathi", 2.0, _pick(n, ["", "Park properly!", "No crowding here, move on."]), _street(n)]
		3: return [_on(n, 18.0), "akimbo", "lathi", "lathi", 5.0, "", _street(n)]
		4: return [_on(n, 6.0), "call", "lathi", "phone", 6.0, _pick(n, ["", "Control, all quiet on my beat."]), _street(n)]
	return [_on(n, 26.0), "greet", "lathi", "", 1.6, "", _street(n)]
## From tree to tree: digs the bed, waters, picks up leaves.
static func _green(n: Npc, J: Dictionary) -> Array:
	var k: int = J.n % 3; if k == 1: var q := _beside(n, "tree", 60.0); if q != Vector3.INF: n.goal = q; return [q, "kneel", "bag", "", 8.0, "", _to(n, J.look)]
	if k == 1: return [_on(n, 10.0), "kneel", "bag", "", 7.0, "", _house(n)]
	return [_on(n, 1.2), ["sweep", "", "splash"][k], "broom" if k == 0 else "", "broom" if k == 0 else "", 6.0, _pick(n, ["", "", "Trees give shade to all, no?"]), _house(n)]
## Keeps one door: greets, looks, stretches the legs, never leaves the gate.
static func _gate(n: Npc, J: Dictionary) -> Array:
	if not J.has("gate"): J["gate"] = _on(n, 1.0); J["yaw"] = _street(n)
	if J.n % 7 == 6: return [J.gate + (Npc.lane(World.P, n.e, clampf(n.s + 5, 0, World.P.elen[n.e]), n.dirn, n.side) - J.gate).limit_length(5), "look", "lathi", "lathi", 3.0, "", J.yaw]
	var close: bool = n.player.global_position.distance_to(J.gate) < 5
	return [J.gate, "greet" if close and J.n % 2 else ["akimbo", "look", "fold", "stretch"][J.n % 4], "lathi", "" if close else "lathi", 6.0, "Good day. Token first, please." if close and J.n % 2 and n._rng.randf() < 0.5 else "", J.yaw]
## Shop to doorstep: hurries with the parcel, checks the phone for the number, rings, hands over.
static func _deliver(n: Npc, J: Dictionary) -> Array:
	match J.n % 5:
		1: return [_on(n, n._rng.randf_range(20, 34)), "scroll", "bag", "phone", 3.0, "", _house(n)]
		2: return [_on(n, 7.0), "call", "bag", "phone", 5.0, _pick(n, ["Your order, sir. I'm downstairs.", "Akka, which house? Blue gate?"]), _house(n)]
		3: return [n.global_position, "talk", "bag", "bag", 3.0, _pick(n, ["", "Five stars please!"]), _house(n)]
		4: return [n.global_position, "greet", "", "", 1.6, "", _house(n)]
	return [_on(n, 18.0), "watch", "", "", 1.5, "", _street(n)]
## Two heaps and a long day: carries from one to the other, sets down, walks back empty.
static func _site(n: Npc, J: Dictionary) -> Array:
	if not J.has("a"): J["a"] = _on(n, 1.0); var f := _house(n); J["b"] = _on(n, 13.0); J["yaw"] = f
	var there: bool = J.n % 2 == 1; if J.n % 12 == 0: n.break_ = 30.0; J.erase("a"); return [n.global_position, "stretch", "", "", 4.0, _pick(n, ["", "Tea! My back is finished."]), n._heading]
	return [J.b if there else J.a, "kneel", "load" if there else "", "", 3.0, "", J.yaw]
static func _waste(n: Npc, J: Dictionary) -> Array:
	var q := _beside(n, "bin", 60.0) if J.n % 3 == 1 else Vector3.INF
	if q != Vector3.INF: n.goal = q; return [q, "kneel", "load", "", 5.0, "", _to(n, J.look)]
	return [_on(n, 9.0), "kneel" if J.n % 2 else "shout", "load", "" if J.n % 2 else "load", 3.0, "" if J.n % 2 else "Kuppai! Bring out the waste!", _house(n)]
static func _cans(n: Npc, J: Dictionary) -> Array:
	if J.n % 2: return [_on(n, 11.0), "kneel", "load", "", 3.0, _pick(n, ["Water can!", ""]), _house(n)]
	return [_on(n, -11.0) if J.n % 4 == 0 and n.s > 14 else _on(n, 4.0), "stretch", "", "", 2.5, "", _street(n)]
## Works at one house for a while, then moves to the next.
static func _repair(n: Npc, J: Dictionary, acts: Array, word: String) -> Array:
	if J.n % 9 == 1: return [_on(n, 20.0), "look", "bag", "", 3.0, "", _house(n)]
	var a: String = acts[J.n % acts.size()]; return [n.global_position, a, "", "phone" if a == "call" else "", 6.0, word if n._rng.randf() < 0.15 else "", n._heading]
static func _survey(n: Npc, J: Dictionary) -> Array:
	match J.n % 4:
		1: return [_on(n, 15.0), "film", "paper", "phone", 4.0, "", _street(n)]
		2: return [n.global_position, "read", "", "paper", 5.0, "", n._heading]
		3: return [n.global_position, "point", "", "", 2.5, _pick(n, ["", "The new drain comes through here."]), _street(n) + 0.6]
	return [_on(n, 6.0), "akimbo", "paper", "", 3.0, "", _street(n)]
## A kolam in front of the own door before the day begins, then sweeping the step.
static func _kolam(n: Npc, J: Dictionary) -> Array:
	if n.global_position.distance_to(n.brain.home) > 25: return []
	if J.n > 6: n.break_ = 200.0; J["n"] = 0; return []
	return [n.brain.home, "sweep" if J.n < 3 else "kneel", "broom" if J.n < 3 else "", "broom" if J.n < 3 else "", 8.0, "Mind the kolam!" if J.n > 3 and n.player.global_position.distance_to(n.global_position) < 4 else "", _street(n)]
static func _stand(n: Npc, J: Dictionary) -> Array:
	return [_on(n, 1.5) if J.n % 6 == 1 else n.global_position, ["fold", "shout", "watch", "read", "akimbo", "hail"][J.n % 6], "", "paper" if J.n % 6 == 3 else "", 6.0, _pick(n, ["Auto? Beach, temple, station!", "Come, come, meter only!"]) if J.n % 6 == 1 else "", _street(n)]
## Down at the water: mends the net, carries baskets along the sand, sells the catch.
static func _fish(n: Npc, J: Dictionary) -> Array:
	return []      # fishers have no street; see Npc._shore
static func _hawk(n: Npc, J: Dictionary, held: String, call: Array) -> Array:
	return [_on(n, 12.0) if J.n % 2 else n.global_position, "shout" if J.n % 2 else "akimbo", held, held, 4.0, _pick(n, call) if J.n % 4 == 1 else "", _street(n)]
## Runs glasses of tea to whoever is working or waiting nearby.
static func _tea(n: Npc, J: Dictionary) -> Array:
	if J.n % 2:
		for o in n.mgr.people: if o != n and o.e == n.e and o.state in ["task", "act"] and o.brain.job != "tea boy" and o.global_position.distance_to(n.global_position) < 40 and o.global_position.distance_to(n.global_position) > 3:
			var q: Vector3 = o.global_position + (n.global_position - o.global_position).normalized() * 0.9; n.goal = q; o.brain.needs.thirst = 0.0; n.mgr.stats["tea_brought"] = n.mgr.stats.get("tea_brought", 0) + 1; return [q, "talk", "glass", "", 2.5, _pick(n, ["Hot tea, anna!", "One tea, no sugar!"]), _to(n, o.global_position)]
	return [_on(n, 14.0), "look", "glass", "glass", 2.0, "", _street(n)]
