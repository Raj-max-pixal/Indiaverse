class_name Album
## What a photo remembers: where and when it was, what the sky did, who stood close, which feast it was.
static func book() -> Dictionary: return GameState.more.get_or_add("album", {})
static func of(f: String) -> Dictionary: return book().get(f, {})
static func keep(f: String, main: Node) -> void:
	var P: Player = main.player; var who := []
	for n in main.traffic.people: if is_instance_valid(n) and n.global_position.distance_to(P.global_position) < 7 and (n.brain.opinion > 0.3 or Reply.memory(n.brain).get("friend", false)): who.append(n.brain.name)
	var B := book(); B[f] = {"at": World.place_name(P.global_position), "town": World.P.head.name, "day": GameState.day, "hour": snappedf(GameState.hour, 0.1), "who": who.slice(0, 3), "feast": Fair.festival(GameState.day), "rain": Weather.rain > 0.3}
	while B.size() > 200: B.erase(B.keys()[0])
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
