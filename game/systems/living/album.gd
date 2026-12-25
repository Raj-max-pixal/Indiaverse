class_name Album
## What a photo remembers: where and when it was, what the sky did, who stood close, which feast it was.
static func book() -> Dictionary: return GameState.more.get_or_add("album", {})
static func of(f: String) -> Dictionary: return book().get(f, {})
static func keep(f: String, main: Node) -> void:
	var P: Player = main.player; var who := []
	for n in main.traffic.people: if is_instance_valid(n) and n.global_position.distance_to(P.global_position) < 7 and (n.brain.opinion > 0.3 or Reply.memory(n.brain).get("friend", false)): who.append(n.brain.name)
	var B := book(); B[f] = {"at": World.place_name(P.global_position), "town": World.P.head.name, "day": GameState.day, "hour": snappedf(GameState.hour, 0.1), "who": who.slice(0, 3), "feast": Fair.festival(GameState.day), "rain": Weather.rain > 0.3, "p": [snappedf(P.global_position.x, 0.1), snappedf(P.global_position.z, 0.1)], "animal": animal_near(main, 16.0), "event": event_near(main), "sight": sight_near()}
	while B.size() > 200: B.erase(B.keys()[0])
## The nearest animal within r metres: a street animal, your own, or one behind the fence of the zoo and the farm.
static func animals(main: Node, r: float) -> Array:
	var p: Vector3 = main.player.global_position; var o := []; if main.life.room != null: return o
	for b in main.pets.strays + ([main.pets.mine] if main.pets.mine else []): if is_instance_valid(b) and b.global_position.distance_to(p) < r: o.append([b.global_position.distance_to(p), b.kind])
	for s in main.fair.sites: if s.global_position.distance_to(p) < r + s.r: for b in s.beasts: if is_instance_valid(b[0]) and b[0].global_position.distance_to(p) < r: o.append([b[0].global_position.distance_to(p), b[0].kind])
	o.sort_custom(func(a, b): return a[0] < b[0]); return o
static func animal_near(main: Node, r: float) -> String: var L := animals(main, r); return L[0][1] if L.size() > 0 else ""
static func event_near(main: Node) -> String:
	for q in Feed.book().posts: if q.p.size() > 2 and q.k != "town" and main.feed.on_now(q) and main.feed.where(q).distance_to(main.player.global_position) < 45.0: return q.k
	return ""
static func sight_near() -> String:
	var p: Vector3 = Life.current.main.player.global_position; for l in World.P.head.landmarks: if str(l.get("name", "")) != "" and Vector2(l.p[0] - p.x, l.p[2] - p.z).length() < 130.0: return l.name
	return ""
static func ago(d: int) -> String: return "Today" if d <= 0 else ("Yesterday" if d == 1 else ("%d days ago" % d if d < 14 else "%d weeks ago" % (d / 7)))
static func text(f: String) -> String:
	var q := of(f); if q.is_empty(): return ""
	var h: float = q.hour; var t := "%s, %s near %s" % [ago(GameState.day - int(q.day)), "early in the morning" if h < 7 else ("in the morning" if h < 12 else ("in the afternoon" if h < 17 else ("in the evening" if h < 20 else "at night"))), q.at]
	if q.who.size() > 0: t += ". With " + " and ".join(q.who)
	if str(q.feast) != "": t += ". It was %s" % q.feast
	return t + (". It rained." if q.rain else ".")
## One from another day if there is one, best with friends in it.
static func pick(files: Array) -> String:
	var L := files.filter(func(f): return of(f).size() > 0 and int(of(f).day) < GameState.day); var W := L.filter(func(f): return of(f).who.size() > 0)
	var M: Array = W if W.size() > 0 else (L if L.size() > 0 else files); return M[randi() % M.size()]
