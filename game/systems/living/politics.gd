class_name Politics extends Node3D
## Town politics with invented parties and invented people: cloth banners at the road, an evening meeting, a march with flags, a peaceful protest, and a vote.
## Every twelve days the town votes. The one who wins really builds what was promised (systems/living/growth.gd).
const PARTIES := [["Steel Tumbler Party", Color(0.10, 0.36, 0.62), "tumbler", "One tumbler of tea for everybody, and the rest we discuss."], ["Coconut Shell Front", Color(0.55, 0.30, 0.10), "coconut", "Hard outside, honest inside."], ["Paper Boat Union", Color(0.62, 0.12, 0.42), "boat", "We float, whatever the monsoon says."], ["Ceiling Fan League", Color(0.05, 0.48, 0.42), "fan", "Fresh air in every office!"]]
const LEADERS := [["Muthulakshmi Anbarasan", "woman_sari"], ["Kesavan Thirumalai", "man_veshti"], ["Noor Jahan Rahmani", "woman_kurta"], ["Balwinder Chopra-Dhillon", "man_formal"], ["Philomena D'Costa", "woman_elder"], ["Raghunath Palkar", "man_shirt"], ["Devika Nambisan", "woman_kurta"], ["Yakub Thangal", "man_veshti"]]
const PROMISE := ["trees in every street", "a square with benches", "lamps in the dark corners", "a water pump that works"]
const WANT := [["WATER EVERY DAY", "Three days without water, and the bill came on time!"], ["LAMPS FOR OUR STREET", "Our daughters walk home in the dark!"], ["SAVE THE TREES", "Shade is free. Do not cut it!"], ["REPAIR THE ROAD", "The hole has a birthday. It is four years old!"]]
var main: Node
var _deco: Node3D = null
var _deco_at := Vector3.INF
var _deco_day := -1
var crowd := {}                        # {k, node, folk, ...}: the meeting, the march or the protest that is on now
var _booth: Node3D = null
var _slow := 3.0
var _said := 0.0
var _seen := {}
static func book() -> Dictionary: return GameState.more.get_or_add("politics", {})
static func town() -> Dictionary: return book().get_or_add(World.P.id, {"won": -1, "help": [0, 0, 0], "voted": -1, "round": -1})
## Which day of the twelve: 0 the winner is known, 2 protest, 5 to 10 posters, 7 meeting, 9 march, 11 the vote.
static func phase(d := -1) -> int: return posmod((GameState.day if d < 0 else d) + absi(hash(World.P.id)) % 5 + 6, 12)
static func round_no() -> int: return (GameState.day + absi(hash(World.P.id)) % 5 + 6) / 12
## Three who stand for the vote here: [name, look, party, promise].
static func who() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash("%s vote %d" % [World.P.id, round_no()]); var a := r.randi() % LEADERS.size(); var p := r.randi() % PARTIES.size(); var w := r.randi() % 4
	return range(3).map(func(i): return [LEADERS[(a + i * 3) % LEADERS.size()][0], LEADERS[(a + i * 3) % LEADERS.size()][1], (p + i) % PARTIES.size(), (w + i) % 4])
func arrive() -> void: _clear()
func _clear() -> void:
	for n in [_deco, _booth, crowd.get("node")]: if n and is_instance_valid(n): n.queue_free()
	_deco = null; _booth = null; crowd = {}; _deco_at = Vector3.INF
func morning() -> void:
	if World.P == null: return
	_clear(); _seen = {}; var T := town(); var C := who(); var h := phase()
	if int(T.round) != round_no(): T.round = round_no(); T.help = [0, 0, 0]; T.voted = -1
	match h:
		5: main.town._news("Three want to lead the town", "%s, %s and %s stand for the vote. It is in six days." % C.map(func(c): return c[0]))
		10: Phone.msg("Election office", "Tomorrow is voting day, eight to six, in the school. Bring yourself. Everything else is there.")
		0: _result()
## The count: a little luck, what people think of the promise, what you did for somebody, and your own vote.
func _result() -> void:
	var b := book(); var T := town(); var r := RandomNumberGenerator.new(); r.seed = hash("%s count %d" % [World.P.id, round_no()]); var last := round_no()
	var C: Array = T.get("list", []); if C.size() < 3: return
	var V: Array = []; for i in 3: V.append(int(r.randf_range(800, 2600)) + int(T.get("was", [0, 0, 0])[i]) * 260 + (1 if int(T.get("mine", -1)) == i else 0))
	var w := V.find(V.max()); T["won"] = int(C[w][2]); T["leader"] = C[w][0]; T.erase("list"); T.erase("mine"); b["last"] = last; var lead := int(V[w]) - int(V.duplicate().reduce(func(a, x): return maxi(a, x) if x != V[w] else a, 0))
	main.town._news("%s wins" % C[w][0], "%s, %d votes ahead. Promised: %s." % [PARTIES[int(C[w][2])][0], lead, PROMISE[int(C[w][3])]]); GameState.toast.emit("%s wins the vote" % C[w][0], "\"Now I must really do it.\"")
	var g := Growth.of(World.P.id); if g.work.is_empty():
		var p: Vector3 = main.fair.free_land(3.4, 30, 700); if p != Vector3.INF: g.work = {"k": int(C[w][3]), "p": [p.x, p.y, p.z], "done": GameState.day + 3}; main.growth.show_()
func _keep() -> void: var T := town(); if phase() >= 5: T["list"] = who(); T["was"] = T.help
## For the loudspeaker in the market.
func lines() -> Array:
	var h := phase(); var C := who(); if h == 11: return ["Voting is open until six, in the school. One finger, one vote.", "Grandmothers first in the queue, please."]
	if h >= 5: var c: Array = C[GameState.day % 3]; return ["Vote for %s! %s" % [c[0], PARTIES[c[2]][3]], "%s promises %s." % [c[0], PROMISE[c[3]]]]
	return []

func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null or World.P.head.kind in ["ruins", "island"]: return
	var out: bool = main.life.room == null; for n in [_deco, _booth, crowd.get("node")]: if n and is_instance_valid(n): n.visible = out
	if crowd.size() > 0 and out: _live(dt)
	_slow -= dt; if _slow > 0 or not out or main.fly.on: return
	_slow = 2.0; var h := phase(); var p: Vector3 = main.player.global_position; var t: float = GameState.hour; if h >= 5 and not town().has("list"): _keep()
	if h >= 5 and h <= 11 and (_deco == null or p.distance_to(_deco_at) > 110): banners(p)
	if h == 11 and t >= 8 and t < 18: if _booth == null: booth()
	elif _booth: _booth.queue_free(); _booth = null
	if crowd.size() > 0 or main.fair.parade.size() > 0 or main.player.pace() > 9: return
	if h == 7 and t > 17 and t < 20.5 and not _seen.has("meeting"): _seen["meeting"] = true; meeting()
	elif h == 9 and t > 10 and t < 18 and not _seen.has("march") and randf() < 0.15: _seen["march"] = true; march()
	elif h == 2 and t > 9.5 and t < 17 and not _seen.has("protest") and randf() < 0.15: _seen["protest"] = true; protest()

# --- what one sees -----------------------------------------------------------------------------------------------
## The sign of a party, drawn from simple shapes, looking along +z.
static func symbol(b: MeshBuilder, k: String, c: Vector3, s: float, ink := Color(0.98, 0.96, 0.90)) -> void:
	var x0 := b.xf; b.xf = x0 * Transform3D(Basis().scaled(Vector3.ONE * s), c)
	match k:
		"tumbler": b.quad("flat", Vector3(-0.24, -0.42, 0), Vector3(0.24, -0.42, 0), Vector3(0.34, 0.42, 0), Vector3(-0.34, 0.42, 0), ink); b.box("flat", Vector3(0, 0.38, 0.005), Vector3(0.74, 0.08, 0.01), ink, "f")
		"boat": b.quad("flat", Vector3(-0.28, -0.40, 0), Vector3(0.28, -0.40, 0), Vector3(0.55, -0.02, 0), Vector3(-0.55, -0.02, 0), ink); b.quad("flat", Vector3(-0.24, 0.03, 0), Vector3(0.24, 0.03, 0), Vector3(0.001, 0.48, 0), Vector3(-0.001, 0.48, 0), ink)
		"fan": for i in 3: var a := i * TAU / 3 + 0.4; var u := Vector3(cos(a), sin(a), 0); var v := Vector3(-u.y, u.x, 0); b.quad("flat", u * 0.08 - v * 0.06, u * 0.50 - v * 0.02, u * 0.50 + v * 0.20, u * 0.08 + v * 0.06, ink)
		_: for i in 16: var a := i * TAU / 16; var d := (i + 1) * TAU / 16; for q in [[0.44, ink, 0.0], [0.30, Color(0.35, 0.20, 0.08), 0.004]]: b.quad("flat", Vector3(0, 0, q[2]), Vector3(cos(a), sin(a) * 0.9, 0) * q[0] + Vector3(0, 0, q[2]), Vector3(cos(d), sin(d) * 0.9, 0) * q[0] + Vector3(0, 0, q[2]), Vector3(0, 0, q[2]), q[1])
	b.xf = x0
func _word(n: Node3D, t: String, p: Vector3, yaw: float, w: float, h: float, c := Color(0.98, 0.96, 0.90)) -> void:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 800); l.font_size = 72; l.pixel_size = minf(h / 90.0, w / maxf(1, l.font.get_string_size(t, 0, -1, 72).x)); l.modulate = c; l.outline_size = 0; l.double_sided = false; l.position = p; l.rotation.y = yaw; l.visibility_range_end = 70; n.add_child(l)
## Cloth banners on two bamboo poles beside the road, and small flags on a string over it.
func banners(p: Vector3) -> void:
	if _deco: _deco.queue_free()
	_deco = Node3D.new(); add_child(_deco); _deco_at = p; var P := World.P; var C := who(); var b := MeshBuilder.new(); var done: Array = []; var r := RandomNumberGenerator.new(); r.seed = int(p.x) * 7 + int(p.z)
	for i in 90:
		if done.size() >= 9: break
		var a := r.randf() * TAU; var e := P.nearest(p + Vector3(cos(a), 0, sin(a)) * r.randf_range(8, 100), 6, 2); if e[0] < 0 or P.ebridge(e[0]) or P.ewidth(e[0]) > 14 or P.elen[e[0]] < 16: continue
		var c := P.along(e[0], clampf(e[1], 7, P.elen[e[0]] - 7)); var n: Vector3 = c[1].cross(Vector3.UP).normalized(); var at: Vector3 = c[0] + n * (P.ewidth(e[0]) / 2 + 1.1); at.y = World.ground(at); if done.any(func(q): return q.distance_to(at) < 17) or P.on_road(at, 0.3) or main.fair._lake(at, 1.0): continue
		if P.head.facilities.any(func(f): return Life.front(f, 1.0).distance_to(at) < 4.5) or P.head.get("civic", []).any(func(q): return Vector2(q[0] - at.x, q[2] - at.z).length() < maxf(q[5], q[6]) + 1.6): continue      # never before a door
		var ck := P.chunk_of(at); if P.has_chunk(ck) and P.corners_near(ck, Vector2(at.x, at.z), 1.3) > 0: continue
		done.append(at); var k: Array = C[done.size() % 3]; var col: Color = PARTIES[k[2]][1]; var yaw := atan2(-n.x, -n.z); b.xf = Transform3D(Basis(Vector3.UP, yaw), at)
		for s in [-1, 1]: b.box("wood", Vector3(s * 0.98, 1.65, -0.03), Vector3(0.06, 3.3, 0.06), Color(0.56, 0.44, 0.24), "fblr")
		b.box("cloth", Vector3(0, 2.2, 0), Vector3(1.9, 1.9, 0.02), col, "f"); b.box("cloth", Vector3(0, 2.2, -0.012), Vector3(1.9, 1.9, 0.01), col.darkened(0.35), "b"); b.box("cloth", Vector3(0, 3.08, 0.012), Vector3(1.9, 0.14, 0.01), Color(0.96, 0.78, 0.20), "f"); symbol(b, PARTIES[k[2]][2], Vector3(0.52, 2.45, 0.02), 0.72); _bust(b, k, Vector3(-0.45, 2.15, 0.018))
		var T := Transform3D(Basis(Vector3.UP, yaw), at); _word(_deco, k[0], T * Vector3(0, 1.62, 0.03), yaw, 1.75, 0.20); _word(_deco, PARTIES[k[2]][0], T * Vector3(0, 1.38, 0.03), yaw, 1.6, 0.13, Color(1.0, 0.86, 0.35)); b.xf = Transform3D()
		if done.size() % 3 == 0: _flags(b, c[0], n, P.ewidth(e[0]) / 2 + 1.4, col)
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 170; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _deco.add_child(m); _deco.set_meta("n", done.size())
## A painted head and shoulders, as the sign painters do it: always the same colours for the same person.
func _bust(b: MeshBuilder, k: Array, o: Vector3) -> void:
	var s := absi(hash(k[0])); var skin := Color(0.60, 0.40, 0.27).lerp(Color(0.80, 0.60, 0.44), (s % 7) / 7.0); var hair := Color(0.10, 0.08, 0.07) if k[1] != "woman_elder" else Color(0.72, 0.70, 0.68); var fem: bool = k[1].begins_with("woman"); var cloth := Color.from_hsv((s % 13) / 13.0, 0.55, 0.75) if fem else Color(0.93, 0.92, 0.88)
	var oval := func(c: Vector3, rx: float, ry: float, q: Color): for i in 14: var a := i * TAU / 14; var d := (i + 1) * TAU / 14; b.quad("flat", c, c + Vector3(cos(a) * rx, sin(a) * ry, 0), c + Vector3(cos(d) * rx, sin(d) * ry, 0), c, q)
	oval.call(o + Vector3(0, 0.34, 0), 0.235 if fem else 0.205, 0.27, hair); b.quad("flat", o + Vector3(-0.40, -0.28, 0.002), o + Vector3(0.40, -0.28, 0.002), o + Vector3(0.20, 0.10, 0.002), o + Vector3(-0.20, 0.10, 0.002), cloth); b.box("flat", o + Vector3(0, 0.09, 0.004), Vector3(0.14, 0.18, 0.001), skin * 0.9, "f"); oval.call(o + Vector3(0, 0.30, 0.006), 0.165, 0.215, skin)
	for x in [-1, 1]: oval.call(o + Vector3(x * 0.065, 0.335, 0.008), 0.030, 0.014, Color(0.97, 0.96, 0.93)); oval.call(o + Vector3(x * 0.065, 0.335, 0.010), 0.013, 0.014, Color(0.10, 0.06, 0.04)); b.box("flat", o + Vector3(x * 0.066, 0.378, 0.008), Vector3(0.07, 0.012, 0.001), hair * 0.9, "f")
	b.box("flat", o + Vector3(0, 0.205, 0.008), Vector3(0.10, 0.018, 0.001), Color(0.55, 0.20, 0.18), "f"); b.box("flat", o + Vector3(0, 0.275, 0.008), Vector3(0.035, 0.012, 0.001), skin * 0.72, "f"); if fem: oval.call(o + Vector3(0, 0.405, 0.010), 0.013, 0.013, Color(0.75, 0.06, 0.06))
	elif s % 2 == 0: b.box("flat", o + Vector3(0, 0.236, 0.009), Vector3(0.13, 0.026, 0.001), hair, "f")
func _flags(b: MeshBuilder, at: Vector3, n: Vector3, half: float, col: Color) -> void:
	at.y = World.ground(at + Vector3.UP); for s: float in [-1.0, 1.0]: var q := at + n * half * s; q.y = World.ground(q + Vector3.UP); b.box("wood", Vector3(q.x, (q.y + at.y + 5.6) / 2, q.z), Vector3(0.08, at.y + 5.6 - q.y, 0.08), Color(0.50, 0.38, 0.22), "fblr")
	var N := int(half * 2 / 0.5); var y := atan2(n.x, n.z)
	for i in N + 1: var t := float(i) / N; b.xf = Transform3D(Basis(Vector3.UP, y), at + n * lerpf(-half, half, t) + Vector3.UP * (5.5 - 0.6 * sin(t * PI))); b.box("wood", Vector3.ZERO, Vector3(0.012, 0.012, 0.52), Color(0.2, 0.17, 0.12), "fblrtd"); b.box("cloth", Vector3(0, -0.17, 0), Vector3(0.01, 0.30, 0.24), col if i % 2 else Color(0.96, 0.92, 0.80), "lr")
	b.xf = Transform3D()

# --- crowds: grown-ups only, eleven at most ------------------------------------------------------------------------
func _figure(n: Node3D, look: String, p: Vector3, yaw: float, act := "", tint := {}) -> CharacterRig:
	var t := {"skin": Npc.SKINS[randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][randi() % Npc.LOOKS[look][k].size()]
	t.merge(tint, true); var g := CharacterRig.make(look, t); g.act = act; g.set_meta("act", act); n.add_child(g); g.position = p; g.rotation.y = yaw; g.until(90); return g
func _board(g: Node3D, t: String, col: Color, k := "") -> void:      # a sign on a stick, or a flag, in the hand
	var b := MeshBuilder.new(); b.box("wood", Vector3(0.24, 1.55, 0.22), Vector3(0.03, 1.5, 0.03), Color(0.56, 0.44, 0.24), "fblr"); if t != "": b.box("flat", Vector3(0.24, 2.3, 0.24), Vector3(0.95, 0.5, 0.02), col, "fblrtd"); _word(g, t, Vector3(0.24, 2.3, 0.26), 0.0, 0.88, 0.20, Color(0.12, 0.10, 0.10))
	else: b.box("cloth", Vector3(0.24, 2.1, -0.05), Vector3(0.02, 0.42, 0.56), col, "lrfb"); b.xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.252, 2.1, -0.05)); symbol(b, k, Vector3.ZERO, 0.34)
	var m := MeshInstance3D.new(); m.mesh = b.commit(); g.add_child(m)
const LOOKS := ["man_veshti", "woman_sari", "man_shirt", "woman_kurta", "man_tee", "woman_elder"]
func _start(k: String, at: Vector3, len: float, c: int) -> Node3D:
	var n := Node3D.new(); add_child(n); n.global_position = at; crowd = {"k": k, "node": n, "folk": [], "left": len, "c": c, "bub": null}; _said = 2.0; return n
func meeting() -> bool:
	var at: Vector3 = main.fair.free_land(6.0, 10, 420); if at == Vector3.INF: return false
	var c := randi() % 3; var C: Array = who()[c]; var n := _start("meeting", at, 300.0, c); var b := MeshBuilder.new(); var col: Color = PARTIES[C[2]][1]; var e := World.P.nearest(at, 8, 3); var to: Vector3 = World.P.along(e[0], e[1])[0] - at if e[0] >= 0 else Vector3.BACK; n.rotation.y = atan2(to.x, to.z)
	b.box("wood", Vector3(0, 0.35, -3.6), Vector3(4.6, 0.7, 2.4), Color(0.44, 0.30, 0.18), "fblrt"); b.box("cloth", Vector3(0, 2.4, -4.75), Vector3(4.6, 3.2, 0.05), col, "fb"); symbol(b, PARTIES[C[2]][2], Vector3(1.5, 2.6, -4.70), 1.5); b.box("metal", Vector3(0, 1.3, -2.75), Vector3(0.03, 1.2, 0.03), Color(0.3, 0.3, 0.3), "fblr"); b.lathe("metal", Vector3(0, 1.9, -2.75), [Vector2(0, 0), Vector2(0.04, 0.03), Vector2(0.04, 0.12), Vector2(0, 0.16)], 8, Color(0.15, 0.15, 0.15))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); _word(n, PARTIES[C[2]][0], Vector3(-0.7, 3.5, -4.70), 0, 2.8, 0.34); _word(n, C[0], Vector3(-0.7, 3.0, -4.70), 0, 2.6, 0.28, Color(1, 0.86, 0.35)); var s := StaticBody3D.new(); s.collision_layer = 16; s.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4.6, 0.7, 2.4); cs.shape = bx; cs.position = Vector3(0, 0.35, -3.6); s.add_child(cs); n.add_child(s)
	var l := _figure(n, C[1], Vector3(0, 0.7, -3.1), 0, "talk"); crowd.folk.append(l); crowd.bub = Bubble.on(l, 2.1); for i in 9: var q := Vector3((i % 5 - 2) * 1.0 + 0.2 * (i / 5), 0, 0.2 + (i / 5) * 1.3); q.y = World.ground(n.to_global(q)) - at.y; crowd.folk.append(_figure(n, LOOKS[i % 6], q, PI, ["clap", "", "phone", "", "nod"][i % 5]))
	var sp := Fair.Spot.new(); sp.position = Vector3(0, 0, -1.7); sp.label = "Ask %s something" % C[0]; sp.f = _question.bind(c); n.add_child(sp); GameState.toast.emit("A meeting tonight", "%s speaks near %s." % [C[0], World.place_name(at)]); return true
func _question(c: int) -> void:
	var C: Array = who()[c]; var L: Life = main.life
	L.ask(C[0], "Yes, you there in front!", [["When will it be done?", _heard.bind(c, "In three days it begins. If not, you may take my chair, my microphone and my brother-in-law.", 0)], ["Who pays for it?", _heard.bind(c, "A good question. You do. That is why I ask you what to build, not how to thank me.", 0)], ["You have my help", _heard.bind(c, "Then carry a flag on the day of the march. And bring an aunt. Aunts decide.", 1)], ["I do not believe you", _heard.bind(c, "Good! Come and check me every week. I would do the same.", -1)], ["Nothing", L.close]])
func _heard(c: int, t: String, n: int) -> void: main.life.close(); help(c, n); crowd.bub.put(t, 7.0); Voice.say(t, 50 + c, who()[c][1].begins_with("woman"), 1.0, true); GameState.toast.emit(who()[c][0], t)
func help(c: int, n: int) -> void: var T := town(); var k := "h%d" % c; if n != 0 and int(T.get(k, -1)) != GameState.day: T[k] = GameState.day; T.help[c] = int(T.help[c]) + n; T["was"] = T.help
func march() -> bool:
	var p: Vector3 = main.player.global_position; var P := World.P; var e := P.nearest(p, 6, 3); if e[0] < 0 or P.ebridge(e[0]): return false
	var a := P.along(e[0], e[1]); var way := P.route(World.clamp_pos(a[0] - a[1] * 70.0), World.clamp_pos(a[0] + a[1] * 240.0)); if way.size() < 3: way = P.route(a[0], World.clamp_pos(a[0] - a[1] * 240.0))
	if way.size() < 3: return false
	var c := randi() % 3; var C: Array = who()[c]; _start("march", Vector3.ZERO, 240.0, c); crowd["way"] = way; crowd["s"] = 10.0; crowd["len"] = 0.0; for i in range(1, way.size()): crowd.len += way[i].distance_to(way[i - 1])
	for i in 11: var g := _figure(crowd.node, C[1] if i == 0 else LOOKS[i % 6], Vector3.ZERO, 0, "wave" if i == 0 else ["clap", "", "wave", ""][i % 4]); g.set_meta("off", Vector2(0.0 if i == 0 else (0.8 if i % 2 else -0.8), 0.0 if i == 0 else -1.2 - int((i - 1) / 2) * 1.25)); crowd.folk.append(g); if i > 0 and i % 2: _board(g, "", PARTIES[C[2]][1], PARTIES[C[2]][2])
	crowd.bub = Bubble.on(crowd.folk[0], 2.1); var sp := Fair.Spot.new(); sp.label = "Walk along with a flag"; sp.f = _join.bind(c); crowd.folk[1].add_child(sp); GameState.toast.emit("A march with flags", "%s and friends walk through the street." % C[0]); return true
func _join(c: int) -> void:
	if not crowd.has("mine"): crowd["mine"] = 0.0; crowd["by"] = c
	GameState.toast.emit("You walk with them", "Stay close to the flags for a while.")
func protest() -> bool:
	var p: Vector3 = main.player.global_position; var P := World.P; var at := Vector3.INF; var yaw := 0.0
	for i in 40:
		var a := randf() * TAU; var e := P.nearest(p + Vector3(cos(a), 0, sin(a)) * randf_range(25, 80), 6, 2); if e[0] < 0 or P.ebridge(e[0]) or P.elen[e[0]] < 20: continue
		var c := P.along(e[0], clampf(e[1], 8, P.elen[e[0]] - 8)); var n: Vector3 = c[1].cross(Vector3.UP).normalized(); var q: Vector3 = c[0] + n * (P.ewidth(e[0]) / 2 + 2.3); q.y = World.ground(q); var bad: bool = P.on_road(q, 1.2) or main.fair._lake(q, 2.0)
		for k in 6: var o := q + Vector3(cos(k * TAU / 6), 0, sin(k * TAU / 6)) * 2.0; if P.has_chunk(P.chunk_of(o)) and P.corners_near(P.chunk_of(o), Vector2(o.x, o.z), 0.9) > 0: bad = true
		if not bad: at = q; yaw = atan2(-n.x, -n.z); break
	if at == Vector3.INF: return false
	var w := (GameState.day / 12) % WANT.size(); var n := _start("protest", at, 260.0, w); n.rotation.y = yaw
	for i in 8:
		var q := Vector3((i % 4 - 1.5) * 1.05, 0, -0.9 * (i / 4)); q.y = World.ground(n.to_global(q)) - at.y; var g := _figure(n, LOOKS[(i + 1) % 6], q, 0, ["", "clap", "", "wave"][i % 4]); g.sit = 0.0; crowd.folk.append(g); if i % 3 == 0: _board(g, WANT[w][0], Color(0.96, 0.94, 0.86))
	crowd.bub = Bubble.on(crowd.folk[1], 2.1); var o := _figure(n, "man_shirt", Vector3(3.6, 0, 0.4), -0.6, "akimbo", {"top": Color(0.62, 0.50, 0.30), "bottom": Color(0.55, 0.44, 0.26), "plain": true}); o.position.y = World.ground(n.to_global(o.position)) - at.y; o.wear_cap(); crowd.folk.append(o)
	var sp := Fair.Spot.new(); sp.position = Vector3(0, 0, 1.0); sp.label = "Talk to the people with the signs"; sp.f = _sign_it.bind(w); n.add_child(sp); GameState.toast.emit("People with signs", "\"%s\", near %s. All is peaceful." % [WANT[w][0].capitalize(), World.place_name(at)]); return true
func _sign_it(w: int) -> void:
	var L: Life = main.life; var T := town(); if int(T.get("signed", -1)) == GameState.day: GameState.toast.emit("You signed already", "\"We counted you once. We are honest people.\""); return
	L.ask("Speaker of the street", WANT[w][1] + " We ask politely. We only ask loudly.", [["Sign the letter to the town", func(): L.close(); T["signed"] = GameState.day; T["names"] = int(T.get("names", 40 + GameState.day * 7 % 31)) + 1; Deeds.add(2); GameState.toast.emit("Name number %d" % int(T.names), "The letter goes to the town office tonight."); Phone.msg("Town office", "We have received a letter with %d names. We are reading. Please, no more letters today." % int(T.names))], ["Stand with them for a while", func(): L.close(); L._do("clap", 6.0, func(): L.skip(0.5); Deeds.add(2); GameState.toast.emit("Half an hour with the others", "Somebody shared their water with you."))], ["I have to go", L.close]])
func _live(dt: float) -> void:
	if crowd.k == "march":
		crowd.s += dt * 0.8; if crowd.s > crowd.len - 6: crowd.node.queue_free(); crowd = {}; return
		for g: CharacterRig in crowd.folk: var o: Vector2 = g.get_meta("off"); var a := Fair.at_way(crowd.way, crowd.s + o.y); var q: Vector3 = a[0] + Vector3.UP.cross(a[1]) * (o.x + 1.6); var y := World.surface(q, 2, 5); g.global_position = Vector3(q.x, y if y != INF else World.ground(q), q.z); g.rotation.y = lerp_angle(g.rotation.y, atan2(a[1].x, a[1].z), 1 - exp(-5 * dt)); g.speed = 0.8
	crowd.left -= dt; var me: Vector3 = main.player.global_position; var c: Vector3 = crowd.folk[0].global_position; var d := c.distance_to(me); if crowd.left < 0 and d > 45 or crowd.left < -90 and d > 20 or d > (650.0 if crowd.k == "meeting" else 330.0) and crowd.left < 270: crowd.node.queue_free(); crowd = {}; return
	_said -= dt; if _said < 0 and d < 55: _said = randf_range(8, 13); _shout(d)
	if crowd.k == "march":
		for k in main.traffic.cars: var v: Vector3 = c - k.global_position; if v.length() < 15 and v.dot(Vector3(sin(k.rotation.y), 0, cos(k.rotation.y))) > 0: k.halted = maxf(k.halted, 1.2)
		if crowd.has("mine") and crowd.mine >= 0.0 and d < 12: crowd.mine += dt; if crowd.mine > 20.0: crowd.mine = -1.0; help(crowd.by, 1); GameState.count("march"); GameState.toast.emit("You walked with them", "\"Laddu for everybody who carried a flag!\""); Goods.give("laddu")
	if d < 60: for g: CharacterRig in crowd.folk: g.animate(dt)
func _shout(d: float) -> void:
	var t := ""; var C: Array = who()[mini(int(crowd.c), 2)]
	match crowd.k:
		"meeting": t = ["My friends, I promise you %s!" % PROMISE[C[3]], PARTIES[C[2]][3], "They say it cannot be done. My mother said that too, about my marriage!", "I will not speak long. (He looked at the clock and turned a page.)" if C[1].begins_with("man") else "I will not speak long. My tea gets cold."][randi() % 4]
		"march": t = ["%s! %s!" % [C[0].get_slice(" ", 0), C[0].get_slice(" ", 0)], "%s now!" % PROMISE[C[3]].capitalize(), "Come out, come along!"][randi() % 3]
		"protest": t = [WANT[crowd.c][0].capitalize() + "!", WANT[crowd.c][1], "We sit here until somebody listens!"][randi() % 3]
	crowd.bub.put(t, 4.5); if d < 26 and main.partner == null: Voice.say(t, 50 + int(crowd.c), C[1].begins_with("woman"), clampf(1.2 - d / 26.0, 0.2, 1.0))

# --- the vote --------------------------------------------------------------------------------------------------
func booth() -> bool:
	var L: Array = World.P.head.facilities.filter(func(f): return f.t in ["school", "college", "library", "post", "townhall"]); if L.is_empty(): L = World.P.head.facilities.filter(func(f): return f.t in ["bank", "hospital", "police"])
	if L.is_empty(): return false
	var c: Vector3 = main.spawn_point(); L.sort_custom(func(a, b): return Life.front(a, 1).distance_to(c) < Life.front(b, 1).distance_to(c)); var f: Dictionary = L[0]; var at := Life.front(f, 2.4) + Basis(Vector3.UP, float(f.yaw)) * Vector3(2.6, 0, 0); at.y = World.ground(at); _booth = Node3D.new(); add_child(_booth); _booth.global_transform = Transform3D(Basis(Vector3.UP, float(f.yaw)), at)
	var b := MeshBuilder.new(); b.box("wood", Vector3(0, 0.74, 0), Vector3(1.4, 0.05, 0.6), Color(0.46, 0.32, 0.19), "fblrtd"); for x in [-0.6, 0.6]: b.box("wood", Vector3(x, 0.36, 0), Vector3(0.05, 0.74, 0.5), Color(0.40, 0.28, 0.16), "fblr")
	b.box("flat", Vector3(0.3, 0.93, 0), Vector3(0.42, 0.34, 0.34), Color(0.70, 0.72, 0.70), "fblrt"); b.box("flat", Vector3(0.3, 1.105, 0), Vector3(0.18, 0.012, 0.03), Color(0.08, 0.08, 0.08), "t"); for s in [-1, 1]: b.box("cloth", Vector3(s * 0.95, 1.1, 0.0), Vector3(0.03, 2.2, 1.0), Color(0.90, 0.88, 0.82), "fblrt")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); _booth.add_child(m); _word(_booth, "VOTE HERE", Vector3(0, 2.05, 0.52), 0, 1.6, 0.26, Color(0.12, 0.16, 0.36)); var sp := Fair.Spot.new(); sp.position = Vector3(0, 0, 1.0); sp.label = "Vote"; sp.f = vote_menu; _booth.add_child(sp); _booth.set_meta("f", f)
	for i in 4: var q := Interior.Person.new(); var g := _figure(q, LOOKS[(i + GameState.day) % 6] if i > 0 else "woman_kurta", Vector3.ZERO, 0); q.rig = g; q.position = Vector3(-0.25, 0, -0.65) if i == 0 else Vector3(1.6 + 0.8 * i, 0, 1.0); q.yaw = 0.0 if i == 0 else -PI / 2; q.act = "" if i % 2 else "look"; q.player = main.player; _booth.add_child(q); q.position.y = World.ground(q.global_position) - at.y
	return true
func vote_menu() -> void:
	var T := town(); if int(T.voted) == round_no(): GameState.toast.emit("The ink is still on your finger", "One vote for each. Even for you."); return
	var o := []; var C := who(); for i in 3: o.append(["%s · %s" % [C[i][0], PARTIES[C[i][2]][0]], vote.bind(i)])
	o.append(["None of them", vote.bind(-1)]); o.append(["Not now", main.life.close]); main.life.ask("Behind the curtain", "Three names, one stamp. Nobody sees what you do here.", o)
func vote(i: int) -> void:
	var T := town(); T.voted = round_no(); T["mine"] = i; T["list"] = who(); T["was"] = T.help; main.life.close(); Sfx.play("click", -6); GameState.count("vote"); Deeds.add(2); GameState.toast.emit("You have voted", "A drop of blue ink on the finger. The result is known tomorrow.")
