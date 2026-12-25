class_name Growth extends Node
## A town that changes while you live in it: property prices, how full the streets are, public works that begin and get finished,
## children who grow up, and what people remember of the story. Everything moves once a night, so it costs nothing while you play.
const WORKS := [["trees", "New trees", "Young trees along the street, each with a fence against the goats."], ["park", "A small square", "Benches, a lamp and a flower bed where rubbish used to lie."], ["lamps", "New street lamps", "Four lamps for the dark corner."], ["well", "A hand pump", "Water for everybody, also on dry days."]]
const TOLD := [                    # after how many missions, where, what a stranger may say about it
	[5, "chennai", ["You threw those men out of Anbu's shop. The whole street sleeps better.", "Since that day nobody asks our shops for 'protection'. Thank you."]],
	[7, "chennai", ["The pages in the wind, that was you? My children still tell it.", "Keep your eyes open. That officer has friends."]],
	[10, "nagercoil", ["You put the flower boxes back yourself. We saw that.", "The market has not been this quiet for years."]],
	[14, "kanyakumari", ["Vetri ran like a goat! The fishermen laugh about it every evening.", "Our nets are safe since you were here."]],
	[15, "", ["You are the one from the paper, with the blue ledger!", "My father lost land to them. Now he has the paper back. Because of you."]]]
var main: Node
var _new := Node3D.new()
func _ready() -> void: add_child(_new)
static func book() -> Dictionary: return GameState.more.get_or_add("growth", {})
static func of(id: String) -> Dictionary: return book().get_or_add(id, {"price": 1.0, "crowd": 1.0, "good": 0.0, "work": {}, "built": []})
static func _place() -> String: return World.P.id if World.P else GameState.place
## What houses, land and shops cost here now, 1 is where it began.
static func price(id := "") -> float: return clampf(float(book().get(id if id != "" else _place(), {}).get("price", 1.0)), 0.6, 2.2)
static func crowd() -> float: return clampf(float(book().get(_place(), {}).get("crowd", 1.0)), 0.7, 1.12)
## How well the town does: your shops, finished stories and works lift it, deaths and robberies press it down.
static func fortune(id: String) -> float:
	var own := 0; for k in GameState.owned: own += int(GameState.owned[k].get("place", "") == id)
	return clampf(own * 0.04 + mini(GameState.mission, 16) * 0.012 + of(id).built.size() * 0.03 + float(GameState.more.get("respect", {}).get(id, 0)) * 0.01, -0.35, 0.9)
func morning() -> void:
	if World.P == null: return
	var id: String = World.P.id; var g := of(id); var r := RandomNumberGenerator.new(); r.seed = hash("%s grow %d" % [id, GameState.day]); var was: float = g.price
	g.price = clampf(float(g.price) + (1.0 + fortune(id) - float(g.price)) * 0.05 + r.randf_range(-0.012, 0.014), 0.7, 2.0)
	g.crowd = clampf(0.88 + 0.16 * (float(g.price) - 1.0) + r.randf_range(-0.06, 0.06) + (0.10 if GameState.day % 7 >= 5 else 0.0), 0.72, 1.12)
	if GameState.day % 7 == 0: var now := roundi((float(g.price) / maxf(0.1, float(g.get("week", 1.0))) - 1.0) * 100); g["week"] = g.price; if now != 0: main.town._news("Houses cost %d %% %s" % [absi(now), "more" if now > 0 else "less"], "Compared with last week in %s." % World.P.head.name)
	_works(g, r); _children()

# --- public works: a fenced spot for three days, then something that stays ---------------------------------
func _works(g: Dictionary, r: RandomNumberGenerator) -> void:
	if not g.work.is_empty() and GameState.day >= int(g.work.done): var w: Dictionary = g.work; g.built.append([w.k, w.p, GameState.day]); g.work = {}; main.town._news(WORKS[int(w.k)][1], WORKS[int(w.k)][2])
	elif g.work.is_empty() and GameState.day % 4 == 1 and g.built.size() < 6:
		var p: Vector3 = main.fair.free_land(3.4, 30, 700)
		if p != Vector3.INF: g.work = {"k": g.built.size() % WORKS.size() if g.built.size() < 4 else r.randi() % WORKS.size(), "p": [p.x, p.y, p.z], "done": GameState.day + 3}; main.town._news("Digging near %s" % World.place_name(p), "The town builds: %s. Three days, they say." % str(WORKS[int(g.work.k)][1]).to_lower(), p)
	show_()
func arrive() -> void: show_()
func show_() -> void:
	for c in _new.get_children(): c.queue_free()
	if World.P == null or not book().has(World.P.id): return
	var g := of(World.P.id); if not g.work.is_empty(): _fence(Vector3(g.work.p[0], g.work.p[1], g.work.p[2]), int(g.work.done) - GameState.day, WORKS[int(g.work.k)][1])
	for q in g.built: _stand(int(q[0]), Vector3(q[1][0], q[1][1], q[1][2]), GameState.day - int(q[2]))
func _node(p: Vector3, b: MeshBuilder, solid := []) -> Node3D:
	var n := Node3D.new(); n.position = p; var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 160; n.add_child(m); _new.add_child(n)
	if solid.size() > 0:
		var s := StaticBody3D.new(); s.collision_layer = 16; s.collision_mask = 0; n.add_child(s)
		for q in solid: var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = q[1]; c.shape = x; c.position = q[0]; s.add_child(c)
	return n
func _fence(p: Vector3, left: int, what: String) -> void:
	var b := MeshBuilder.new(); var S := []; var red := Color(0.80, 0.16, 0.10); var white := Color(0.92, 0.90, 0.86)
	for k in 4:
		var a := k * PI / 2; var o := Vector3(sin(a), 0, cos(a)) * 2.6; var along := k % 2 == 0
		for i in 5: b.box("flat", o + (Vector3((i - 2) * 1.04, 0.85, 0) if along else Vector3(0, 0.85, (i - 2) * 1.04)), Vector3(1.04, 0.24, 0.05) if along else Vector3(0.05, 0.24, 1.04), red if i % 2 == 0 else white, "fblrtd")
		for i in [-1, 1]: b.box("flat", o + (Vector3(i * 2.4, 0.5, 0) if along else Vector3(0, 0.5, i * 2.4)), Vector3(0.08, 1.0, 0.08), Color(0.3, 0.3, 0.32), "fblrt")
		S.append([o + Vector3.UP * 0.5, Vector3(5.2, 1.0, 0.1) if along else Vector3(0.1, 1.0, 5.2)])
	b.lathe("flat", Vector3(-0.8, 0, 0.5), [Vector2(1.0, 0), Vector2(0.55, 0.45), Vector2(0, 0.75)], 12, Color(0.55, 0.38, 0.24)); b.box("flat", Vector3(1.0, 0.25, -0.6), Vector3(1.2, 0.5, 0.8), Color(0.62, 0.30, 0.20), "fblrt")
	var n := _node(p, b, S); var l := Label3D.new(); l.text = "%s\n%s" % [what, "ready tomorrow" if left <= 1 else "%d days left" % left]; l.font = Style.font(false, 700); l.font_size = 48; l.pixel_size = 0.005; l.modulate = Color(0.12, 0.10, 0.08); l.outline_size = 0; l.position = Vector3(0, 1.35, 2.66); l.visibility_range_end = 40; l.double_sided = true; n.add_child(l)
func _stand(k: int, p: Vector3, age: int) -> void:
	var b := MeshBuilder.new(); var S := []; var iron := Color(0.16, 0.20, 0.20); var stone := Color(0.66, 0.63, 0.57); var green := Color(0.20, 0.40, 0.14)
	match k:
		0:      # trees that really get taller with the weeks
			var h := lerpf(1.5, 3.6, clampf(age / 40.0, 0, 1))
			for i in 3:
				var o := Vector3((i - 1) * 2.2, 0, 0); b.lathe("flat", o, [Vector2(0.06, 0), Vector2(0.04, h * 0.7)], 7, Color(0.36, 0.26, 0.18)); b.lathe("flat", o + Vector3.UP * h * 0.55, [Vector2(0.05, 0), Vector2(h * 0.26, h * 0.16), Vector2(h * 0.22, h * 0.34), Vector2(0, h * 0.5)], 9, green.lightened(0.06 * i)); S.append([o + Vector3.UP * 0.6, Vector3(0.7, 1.2, 0.7)])
				for q in 6: var a := q * TAU / 6; b.box("flat", o + Vector3(sin(a) * 0.35, 0.55, cos(a) * 0.35), Vector3(0.04, 1.1, 0.04), iron, "fblrt")
		1:
			b.box("flat", Vector3(0, 0.05, 0), Vector3(5.4, 0.1, 5.4), stone, "fblrt"); b.box("flat", Vector3(0, 0.22, 0), Vector3(1.8, 0.36, 1.8), Color(0.56, 0.28, 0.19), "fblr"); b.box("flat", Vector3(0, 0.38, 0), Vector3(1.6, 0.05, 1.6), Color(0.28, 0.20, 0.13), "t"); S.append([Vector3(0, 0.2, 0), Vector3(1.8, 0.5, 1.8)])
			for i in 14: var a := i * 2.4; var o := Vector3(sin(a) * 0.08 * (i % 9 + 1), 0.4, cos(a) * 0.08 * (i % 9 + 1)); b.box("flat", o + Vector3.UP * 0.10, Vector3(0.03, 0.22, 0.03), green, "fblr"); b.box("flat", o + Vector3.UP * 0.24, Vector3(0.10, 0.06, 0.10), [Color(0.95, 0.60, 0.08), Color(0.80, 0.12, 0.20), Color(0.95, 0.85, 0.25)][i % 3], "fblrt")
			for s in [-1, 1]: b.box("wood", Vector3(s * 2.0, 0.48, 0), Vector3(0.45, 0.07, 1.7), Color(0.50, 0.34, 0.20), "fblrtd"); S.append([Vector3(s * 2.0, 0.28, 0), Vector3(0.45, 0.5, 1.7)]); for z in [-0.7, 0.7]: b.box("flat", Vector3(s * 2.0, 0.26, z), Vector3(0.36, 0.40, 0.08), iron, "fblr")
			_lamp(b, Vector3(2.3, 0, 2.3), S)
		2: for i in 4: _lamp(b, Vector3((i % 2 - 0.5) * 5.0, 0, (i / 2 - 0.5) * 5.0), S)
		3:
			b.box("flat", Vector3(0, 0.06, 0), Vector3(2.4, 0.12, 2.0), stone, "fblrt"); b.lathe("flat", Vector3(0, 0.12, 0), [Vector2(0.11, 0), Vector2(0.09, 0.9), Vector2(0.13, 0.95), Vector2(0.11, 1.25), Vector2(0, 1.32)], 12, Color(0.10, 0.36, 0.42)); b.box("flat", Vector3(0, 1.02, 0.26), Vector3(0.07, 0.07, 0.42), iron, "fblrtd"); b.box("flat", Vector3(0, 1.36, -0.34), Vector3(0.05, 0.05, 0.9), iron, "fblrtd"); S.append([Vector3(0, 0.7, 0), Vector3(0.3, 1.3, 0.3)])
	_node(p, b, S)
func _lamp(b: MeshBuilder, o: Vector3, S: Array) -> void: b.lathe("flat", o, [Vector2(0.10, 0), Vector2(0.05, 0.4), Vector2(0.04, 3.4)], 8, Color(0.14, 0.18, 0.18)); b.box("flat", o + Vector3.UP * 3.5, Vector3(0.28, 0.30, 0.28), Color(1.0, 0.92, 0.70), "fblrtd"); S.append([o + Vector3.UP * 1.7, Vector3(0.2, 3.4, 0.2)])

# --- children grow up -----------------------------------------------------------------------------------------
static func stage(k: Dictionary) -> String: var a := Kin.age(k); return "baby" if a < 6 else ("child" if a < 40 else ("teen" if a < 75 else "grown"))
static func tall(k: Dictionary) -> float: return 0.42 if Kin.baby(k) else lerpf(0.62, 1.0, clampf((Kin.age(k) - 6) / 60.0, 0, 1))
static func trade(k: Dictionary) -> String: var m := int(k.get("marks", 5)); return "doctor" if m >= 9 else ("engineer" if m >= 7 else ("teacher" if m >= 5 else "mechanic"))
func _children() -> void:
	for k in Kin.book().kids:
		var s := stage(k); if k.get("stage", "") == s: continue
		var first: bool = not k.has("stage"); k["stage"] = s; if first and s in ["baby", "child"]: continue
		match s:
			"child": Phone.msg(k.n, "First day at school. The bag is bigger than the child.")
			"teen": Phone.msg(k.n, "I am not a baby any more. Knock before you come in!"); GameState.toast.emit(k.n, "Taller than the kitchen shelf now.")
			"grown": k["job"] = trade(k); Phone.msg(k.n, "I got the job! %s %s. I will send something home every week." % ["An" if k.job == "engineer" else "A", k.job]); GameState.toast.emit("%s is grown up" % k.n, "And works as %s %s." % ["an" if k.job == "engineer" else "a", k.job])
	if GameState.day % 7 == 1:
		for k in Kin.book().kids: if k.has("job"): var n: int = {"doctor": 1500, "engineer": 1100, "teacher": 700}.get(k.job, 500); GameState.coins += n; GameState.toast.emit("₹%d from %s" % [n, k.n], "\"Buy something nice, not vegetables.\"")

# --- what the story left behind --------------------------------------------------------------------------------
## Now and then somebody speaks about what you did. "" when there is nothing to say.
static func story() -> int: var n := maxi(int(book().get("story", 0)), GameState.mission); book()["story"] = n; return n
static func remembered(b: Brain) -> String:
	if (b.id + GameState.day) % 5 != 0: return ""
	var L := []; for q in TOLD: if story() >= int(q[0]) and (q[1] == "" or q[1] == _place()): L = q[2]
	return L[b.id % L.size()] if L.size() > 0 else ""
## Without the men who took protection money the shops of these three towns ask a little less.
static func relief() -> float: return 0.95 if story() >= 15 and _place() in ["chennai", "nagercoil", "kanyakumari"] else 1.0
