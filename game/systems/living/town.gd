class_name Town extends Node
## The town goes on without you: shops change hands, close and open again, rivals cut their prices, a site grows floor by floor, a shop wall that was hit stays broken until it is mended.
const NEW := ["%s and Sons", "New %s", "%s Brothers", "Sri %s Stores", "%s Corner"]
const WHO := ["Kannan", "Fathima", "Joseph", "Lakshmi", "Basheer", "Selvi", "Prakash", "Rani"]
const SKIP := ["bank", "atm", "police", "hospital", "govt", "school", "college", "rail", "metro", "bus", "airport", "home", "temple", "petrol", "mall", "cinema", "library", "port", "fire"]
var main: Node
var _site: Node3D = null
static func book() -> Dictionary:
	var m: Dictionary = GameState.more.get("town", {}); GameState.more["town"] = m
	for q in [["shops", {}], ["news", []], ["site", {}], ["hits", []]]: if not m.has(q[0]): m[q[0]] = q[1]
	return m
static func key(f: Dictionary) -> String: return "%s|%s|%d|%d" % [World.P.id if World.P else "", f.t, int(f.p[0]), int(f.p[2])]
static func state(f: Dictionary) -> Dictionary: return GameState.more.get("town", {}).get("shops", {}).get(key(f), {})
static func shut(f: Dictionary) -> bool: return state(f).has("shut")
static func rival(t: String) -> float:        # what the neighbours ask now, 1 is usual
	var n := 0; for k in GameState.more.get("town", {}).get("shops", {}): var q: Dictionary = GameState.more.town.shops[k]; if q.has("cheap") and k.get_slice("|", 1) == t and k.begins_with((World.P.id if World.P else "") + "|"): n += 1
	return clampf(1.0 - 0.06 * n, 0.82, 1.0)
func _news(t: String, d: String, at := Vector3.INF) -> void: main.feed.town_news(t, d, at); var N: Array = book().news; N.push_front([t, d, GameState.day, World.P.id]); book().news = N.slice(0, 8)
func morning() -> void:
	if World.P == null: return
	var r := RandomNumberGenerator.new(); r.seed = hash("%s%d" % [World.P.id, GameState.day]); var S: Dictionary = book().shops
	for k in S.keys():
		var q: Dictionary = S[k]
		if q.has("shut") and GameState.day >= int(q.shut): q.erase("shut"); q["n"] = NEW[r.randi() % NEW.size()] % WHO[r.randi() % WHO.size()]; if k.begins_with(World.P.id + "|"): _news("%s has opened" % q.n, "Where the %s was. Sweets for the first hundred customers." % str(Life.TITLE.get(k.get_slice("|", 1), "shop")).to_lower())
		if q.has("cheap") and GameState.day >= int(q.cheap): q.erase("cheap")
		if q.is_empty(): S.erase(k)
	var L: Array = World.P.head.get("facilities", []).filter(func(f): return not f.t in SKIP and not Tasks.key(f) in GameState.owned and f.t in Life.NIGHT_SHUT); if L.size() < 6: return
	var f: Dictionary = L[r.randi() % L.size()]; var k := key(f); var many := L.filter(func(q): return q.t == f.t).size()
	if GameState.day % 4 == 2 and many > 2 and not S.has(k): S[k] = {"shut": GameState.day + 3}; _news("%s has closed" % Life.title(f), "Too many shops, too few customers. A new owner is painting the walls.")
	elif GameState.day % 2 == 1: S[k] = S.get(k, {}); S[k]["cheap"] = GameState.day + 3; _news("Price war", "%s sells cheaper this week. The others in the street are watching." % Life.title(f))
	var W: Array = book().hits; for q in W.duplicate(): if GameState.day - int(q[4]) >= 2: W.erase(q); _news("Mended", "The broken wall near %s is whole again." % World.place_name(Vector3(q[1], q[2], q[3])))
	grow()

# --- a building site that gets one floor more every second day -----------------------------------------
func clear() -> void: if _site: _site.queue_free(); _site = null
func arrive() -> void:
	clear(); var B: Dictionary = book().site; if World.P.head.kind in ["ruins", "island"]: return
	if not B.has(World.P.id):
		var p: Vector3 = main.fair.free_land(8.0, 60, 1300); if p == Vector3.INF: p = main.fair.free_land(6.5, 60, 1500)
		B[World.P.id] = [p.x, p.y, p.z, GameState.day - 2] if p != Vector3.INF else []
	grow()
static func floors(since: int) -> int: return clampi((GameState.day - since) / 2, 0, 5)
func grow() -> void:
	clear(); var q: Array = book().site.get(World.P.id, []); if q.is_empty(): return
	var n := floors(int(q[3])); var b := MeshBuilder.new(); _site = Node3D.new(); _site.position = Vector3(q[0], q[1], q[2]); add_child(_site); var grey := Color(0.55, 0.54, 0.51); var brick := Color(0.62, 0.30, 0.20); var body := StaticBody3D.new(); body.collision_layer = 16; body.collision_mask = 0; _site.add_child(body)
	b.box("flat", Vector3(0, 0.0, 0), Vector3(9, 0.7, 8), grey, "fblrt"); var add := func(c: Vector3, s: Vector3): var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = s; cs.shape = bx; cs.position = c; body.add_child(cs)
	add.call(Vector3.ZERO, Vector3(9, 0.7, 8)); var done := n >= 5
	for i in maxi(1, n):
		var y := 0.35 + i * 3.1; for x in [-4.2, 0.0, 4.2]: for z in [-3.7, 3.7]: b.box("flat", Vector3(x, y + 1.5, z), Vector3(0.3, 3.0, 0.3), grey, "fblr"); if i == 0: add.call(Vector3(x, y + 1.5, z), Vector3(0.3, 3.0, 0.3))
		if i < n: b.box("flat", Vector3(0, y + 3.05, 0), Vector3(9, 0.16, 8), grey, "fblrtd")
		if i < n - 1 or done:
			for z in [-3.7, 3.7]: b.box("flat", Vector3(0, y + 0.55, z), Vector3(8.2, 1.1, 0.2), brick if not done else Color(0.86, 0.80, 0.62), "fb"); b.box("flat", Vector3(0, y + 2.7, z), Vector3(8.2, 0.6, 0.2), brick if not done else Color(0.86, 0.80, 0.62), "fbd"); b.box("daylight" if done else "paint", Vector3(0, y + 1.75, z), Vector3(8.2, 1.3, 0.05), Color(0.32, 0.42, 0.50) if done else Color(0.1, 0.1, 0.1), "fb")
			for x in [-4.4, 4.4]: b.box("flat", Vector3(x, y + 1.5, 0), Vector3(0.2, 3.0, 7.2), brick if not done else Color(0.84, 0.76, 0.58), "lr")
			if i == 0: add.call(Vector3(0, y + 1.5, 0), Vector3(8.8, 3.0, 7.4))
	if not done:
		for x in [-4.9, -1.6, 1.6, 4.9]: b.box("wood", Vector3(x, 0.3 + (n + 1) * 1.55, 4.6), Vector3(0.09, (n + 1) * 3.1, 0.09), Color(0.62, 0.48, 0.26), "fblr")
		for i in n + 1: b.box("wood", Vector3(0, 1.9 + i * 3.1, 4.6), Vector3(10.2, 0.07, 0.6), Color(0.58, 0.44, 0.24), "fblrtd")
		b.box("flat", Vector3(6.0, 0.35, 2.0), Vector3(1.6, 0.9, 1.1), brick, "fblrt"); b.lathe("flat", Vector3(6.4, 0, -1.8), [Vector2(1.3, 0), Vector2(0.7, 0.5), Vector2(0, 0.85)], 14, Color(0.72, 0.62, 0.42))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 320; _site.add_child(m)
	var l := Label3D.new(); l.text = "Flats to let" if done else "Work in progress\nFloor %d of 5" % n; l.font = Style.font(false, 700); l.font_size = 64; l.pixel_size = 0.006; l.modulate = Color(0.95, 0.75, 0.15); l.position = Vector3(0, 1.2, 4.0 if done else 4.95); l.visibility_range_end = 70; _site.add_child(l)
	if not done:
		for i in 2:
			var w := Interior.Person.new(); w.rig = CharacterRig.make("man_tee", {"skin": Npc.SKINS[2], "top": Color(0.95, 0.45, 0.08)}); w.add_child(w.rig); w.player = main.player; w.position = Vector3(5.6 + i * 0.6, World.P.height(q[0] + 5.6, q[2] + 3.4 - i * 6) - q[1], 3.4 - i * 6.0); w.yaw = [PI, 0.6][i]; w.act = ["carry_load", "sweep"][i]; w.set_meta("site", true); _site.add_child(w)
func _process(_dt: float) -> void:
	if _site == null: return
	var d: float = main.player.global_position.distance_to(_site.global_position); var day: bool = GameState.hour > 8 and GameState.hour < 18; for w in _site.get_children(): if w is Interior.Person: w.visible = d < 60 and day; w.set_process(w.visible)

# --- a wall that was hit -----------------------------------------------------------------------------------
func hit(at: Vector3, n: Vector3, hard: float) -> void:
	var W: Array = book().hits; if hard < 12.0 or W.any(func(q): return Vector3(q[1], q[2], q[3]).distance_to(at) < 3.0): return
	W.append([World.P.id, at.x, at.y, at.z, GameState.day, n.x, n.z]); if W.size() > 10: W.pop_front()
	scar(W[-1])
func scar(q: Array) -> void:
	if q[0] != World.P.id: return
	var n := Vector3(q[5], 0, q[6]).normalized(); var b := MeshBuilder.new(); var r := RandomNumberGenerator.new(); r.seed = int(q[1] * 7 + q[3] * 13)
	for i in 9: var u := n.cross(Vector3.UP); var c := u * r.randf_range(-1.1, 1.1) + Vector3.UP * r.randf_range(0.1, 1.1) + n * 0.02; b.box("flat", c, Vector3(0.3, 0.2, 0.3) * r.randf_range(0.6, 1.5), Color(0.56, 0.28, 0.20) * r.randf_range(0.6, 1.0), "fblrt")
	for i in 14: var c := n * r.randf_range(0.2, 1.6) + n.cross(Vector3.UP) * r.randf_range(-1.4, 1.4) + Vector3.UP * 0.05; b.box("flat", c, Vector3(0.22, 0.13, 0.12) * r.randf_range(0.5, 1.3), Color(0.60, 0.32, 0.22) * r.randf_range(0.6, 1.0), "fblrt")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 120; m.position = Vector3(q[1], World.ground(Vector3(q[1], q[2] + 0.8, q[3])), q[3]); m.set_meta("scar", true); (_site if _site else self).add_child(m); m.global_position = m.position if _site else m.global_position
