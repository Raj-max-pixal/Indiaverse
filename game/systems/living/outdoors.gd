class_name Outdoors extends Node
## Life outside the town: a stable with horses to ride, a camp site with fire and tents, your own tent, a rock to climb with a rope,
## and a marked trek to the highest ground around.
var main: Node
var horse: Horse
var trek := {}                       # {pts, i, base, top, flags}
var climb := {}                      # {holds, at, to, k, grip, wall, s, t}
var _tent: Node3D
var _tick := 0.0
static func book() -> Dictionary: return GameState.more.get_or_add("outdoors", {"tops": {}, "best": 0.0})
func arrive() -> void:
	if climb.size() > 0: _end_climb()
	horse = null; end_trek(); if is_instance_valid(_tent): _tent.queue_free()
	_tent = null; var c: Dictionary = GameState.more.get("camp", {}); if c.get("place", "") == World.P.id: _tent = _own(Vector3(c.p[0], World.P.height(c.p[0], c.p[1]), c.p[1]), float(c.yaw))
func _process(dt: float) -> void:
	if climb.size() > 0: _climbing(dt)
	_tick -= dt; if _tick > 0: return
	_tick = 0.5; if trek.size() > 0: _trekking()
	if horse and not is_instance_valid(horse): horse = null
	if horse and horse.driver == null and horse.alone > 3.0:
		var far: float = horse.global_position.distance_to(main.player.global_position); var near: bool = horse.global_position.distance_to(horse.stable) < 22
		if near or far > 60 or horse.alone > 240: _give_back(near)
func _give_back(near: bool) -> void: main.vehicles.erase(horse); horse.queue_free(); horse = null; GameState.toast.emit("The horse is back", "Rubbed down and fed." if near else "It found the way to its stable alone.")
# --- horses --------------------------------------------------------------------------------------------
func make_stable(s: Fair.Site) -> void:
	var F: Fair = main.fair; var b := MeshBuilder.new(); var y := F._y(s, 0, -s.r * 0.55); var z := -s.r * 0.55; F._shed(b, 0, y, z, 9.0, 3.6, 2.8, Color(0.50, 0.20, 0.12))
	for i in 4: b.box("wood", Vector3(-4.4 + i * 2.93, y + 0.75, z), Vector3(0.08, 1.5, 3.2), Color(0.38, 0.25, 0.14), "fblrt")
	b.box("wood", Vector3(0, y + 0.9, z - 1.75), Vector3(8.9, 1.8, 0.07), Color(0.42, 0.28, 0.16), "fb"); for i in 3: b.box("cloth", Vector3(-2.93 + i * 2.93, y + 0.05, z), Vector3(2.7, 0.08, 3.0), Color(0.72, 0.58, 0.30), "t")
	b.box("wood", Vector3(s.r * 0.6, F._y(s, s.r * 0.6, 0) + 0.3, 0), Vector3(0.7, 0.6, 2.2), Color(0.36, 0.26, 0.16), "fblr"); b.box("glass", Vector3(s.r * 0.6, F._y(s, s.r * 0.6, 0) + 0.5, 0), Vector3(0.6, 0.02, 2.1), Color(0.35, 0.48, 0.50), "t")
	F._mesh(s, b); F._sign(s, "Riding school · ₹150 a ride", -s.r * 0.6, s.r * 0.55, 0.3, 3.2)
	for i in 2: F._beast(s, "horse", -2.93 + i * 2.93, z, 0.3, 0.5, i + 1)
	F._beast(s, "horse", s.r * 0.3, 0.5, 2.0, 2.0, 0); var m := F._man(s, -2.2, 2.4, 0, "man_shirt", "akimbo"); F._voice(s, m, "Sit straight, hands low!|She is called Rani. She knows it, too.|Never stand behind a horse, sir.")
	F._spot(s, -1.0, 3.2, "Ride a horse · ₹150", hire.bind(s), [6, 19]); F._spot(s, s.r * 0.3, 2.9, "Give the horse a carrot · ₹10", func(): if main.life.pay(10, "Carrots"): F.feed(s.beasts[2]); GameState.toast.emit("Crunch", "Warm breath in your palm, and then the pocket is searched for more."))
func hire(s: Fair.Site) -> Horse:
	if horse and is_instance_valid(horse): GameState.toast.emit("You have a horse out", "Bring it back first."); return null
	if main.player.carrying: GameState.toast.emit("Hands full", "A horse needs both hands."); return null
	if not main.life.pay(150, "Horse ride"): return null
	var p: Vector3 = s.to_global(Vector3(1.0, 0, s.r * 0.75)); p.y = World.P.height(p.x, p.z) + 0.05; var c := s.position; horse = Horse.saddle(Transform3D(Basis(Vector3.UP, atan2(p.x - c.x, p.z - c.z)), p), randi() % 3); horse.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(horse); main.vehicles.append(horse)
	horse.reset_physics_interpolation(); main.player.enter_vehicle(horse); GameState.count("horse"); GameState.toast.emit("In the saddle", "Go and steer as always. Hold run to gallop. Get off near the stable to give it back."); return horse
# --- camp ----------------------------------------------------------------------------------------------
static func tent_mesh(b: MeshBuilder, p: Vector3, c: Color, w := 1.1, l := 2.3, h := 1.35) -> void:
	var a := p + Vector3(0, h, -l / 2); var d := p + Vector3(0, h, l / 2)
	for q in [-1.0, 1.0]:
		var e := p + Vector3(q * w, 0, -l / 2); var f := p + Vector3(q * w, 0, l / 2)
		if q > 0: b.quad("cloth", f, e, a, d, c, c.darkened(0.25)); b.quad("cloth", d, a, e, f, c.darkened(0.45))
		else: b.quad("cloth", e, f, d, a, c, c.darkened(0.25)); b.quad("cloth", a, d, f, e, c.darkened(0.45))
	b.quad("cloth", p + Vector3(w, 0, -l / 2), p + Vector3(-w, 0, -l / 2), a, a, c.darkened(0.1)); b.box("cloth", p + Vector3(0, 0.03, 0), Vector3(w * 1.9, 0.05, l), Color(0.20, 0.22, 0.24), "t"); b.box("cloth", p + Vector3(0, 0.10, -0.1), Vector3(0.75, 0.12, 1.9), Color(0.55, 0.20, 0.14), "fblrt")
	for q in [-1.0, 1.0]: b.quad("cloth", p + Vector3(q * w, 0, l / 2), p + Vector3(q * w * 0.45, 0, l / 2 + 0.12), d, d, c.lightened(0.1)); b.quad("cloth", d, d, p + Vector3(q * w * 0.45, 0, l / 2 + 0.12), p + Vector3(q * w, 0, l / 2), c.lightened(0.1))
	for q in [-l / 2, l / 2]: b.box("metal", p + Vector3(0, h / 2, q), Vector3(0.03, h, 0.03), Color(0.6, 0.6, 0.62), "fblr")
static func fire(at: Node3D, p: Vector3) -> void:
	var b := MeshBuilder.new(); for i in 9: var a := i * TAU / 9; b.lathe("ballast", p + Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), [Vector2(0.14, 0), Vector2(0.12, 0.10), Vector2(0, 0.15)], 6, Color(0.5, 0.48, 0.45))
	for i in 4: var a := i * PI / 4; b.xf = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35), p + Vector3(0, 0.14, 0)); b.box("wood", Vector3.ZERO, Vector3(0.08, 0.08, 0.75), Color(0.20, 0.13, 0.08), "fblrtd")
	b.xf = Transform3D(); var m := MeshInstance3D.new(); m.mesh = b.commit(); at.add_child(m)
	var f := VehicleFx.puff(26, 0.7, 0.34, 0.10, Color(1.0, 0.50, 0.12, 0.85), true); f.position = p + Vector3(0, 0.18, 0); at.add_child(f); f.emitting = true; var k := VehicleFx.puff(10, 3.2, 0.2, 0.9, Color(0.5, 0.5, 0.5, 0.16)); k.position = p + Vector3(0, 0.7, 0); at.add_child(k); k.emitting = true
	var l := OmniLight3D.new(); l.position = p + Vector3(0, 0.7, 0); l.light_color = Color(1.0, 0.56, 0.22); l.omni_range = 7.5; l.light_energy = 1.6; l.distance_fade_enabled = true; l.distance_fade_begin = 40; at.add_child(l)
	var w := l.create_tween().set_loops(); w.tween_property(l, "light_energy", 1.1, 0.13); w.tween_property(l, "light_energy", 1.8, 0.19); w.tween_property(l, "light_energy", 1.4, 0.11)
func make_camp(s: Fair.Site) -> void:
	var F: Fair = main.fair; var b := MeshBuilder.new(); for q in [[-5.5, -3.0, Color(0.85, 0.42, 0.08)], [-6.5, 1.6, Color(0.10, 0.36, 0.50)]]: b.xf = Transform3D(Basis(Vector3.UP, 1.2 if q[1] < 0 else 1.8), Vector3(q[0], F._y(s, q[0], q[1]) + 0.02, q[1])); tent_mesh(b, Vector3.ZERO, q[2])
	b.xf = Transform3D(); for q in [[-1.6, 1.8, 0.4], [1.5, 1.9, -0.5]]: b.xf = Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], F._y(s, q[0], q[1]), q[1])); b.box("wood", Vector3(0, 0.2, 0), Vector3(1.7, 0.36, 0.36), Color(0.36, 0.25, 0.16), "fblrt")
	b.xf = Transform3D(); F._mesh(s, b); fire(s, Vector3(0, F._y(s, 0, 0.2), 0.2)); F._sign(s, "Camp and climbing", s.r * 0.6, s.r * 0.65, -0.4, 2.8)
	var g := F._man(s, 2.6, 3.4, PI, "man_tee", "look", 0, {"top": Color(0.20, 0.36, 0.20)}); F._man(s, -1.6, 1.8, PI, "woman_tee", "", 1.0); F._voice(s, g, "Drink before you are thirsty!|From the top you see the whole town.|Check the knot. Then check it again.")
	_rock(s, Vector3(5.0, 0, -5.2)); F._spot(s, 1.4, 1.2, "Sit by the fire", sit_fire.bind(s, Vector3(1.5, 0, 1.75))); F._spot(s, -3.9, -2.4, "Sleep in the tent · ₹200", func(): if main.life.pay(200, "Camp site"): sleep(s.to_global(Vector3(-5.5, 0, -3.0)), 1.2))
	F._spot(s, 2.6, 2.4, "Trek to the highest ground", start_trek.bind(s)); F._spot(s, 5.0, -2.9, "Climb the rock with a rope · ₹50", start_climb.bind(s))
func sit_fire(s: Node3D, p: Vector3) -> void:
	var L: Life = main.life; var at := s.to_global(p); at.y = World.P.height(at.x, at.z) + 0.02; var yaw := atan2(-p.x, 0.2 - p.z); var food: Array = GameState.bag.keys().filter(func(id): return Goods.info(id).get("slot", "") == "cook" and Goods.count(id) > 0)
	L.busy = {"act": "", "left": 9.0, "sit": 1.0, "at": at, "yaw": yaw, "line": "The fire cracks. Nobody wants anything from you.", "done": func(): GameState.energy = minf(1, GameState.energy + 0.05); L.skip(0.5); main.living.heal(8); GameState.count("campfire"); if food.size() > 0: Goods.take(food[0]); L.eat(0.8, 20); GameState.toast.emit("Cooked on the fire", "Black outside, perfect inside.")}; L._hold_player()
func sleep(p: Vector3, yaw: float) -> void:
	var L: Life = main.life; var P: Player = main.player; if GameState.hour > 8 and GameState.hour < 18 and GameState.energy > 0.6: GameState.toast.emit("Not tired", "It is bright, and the tent is an oven. Come after six."); return
	p.y = World.P.height(p.x, p.z) + 0.16; L.busy = {"lie": true, "act": "", "left": 4.2, "at": p - Vector3(sin(yaw), 0, cos(yaw)) * 0.8, "yaw": yaw, "back": P.global_position, "back_yaw": P.heading, "line": "Crickets. Then nothing."}; L._hold_player(); P.cam.yaw = yaw + 0.7; P.cam.pitch = -0.4; P.cam.snap()
	var t := create_tween(); t.tween_interval(1.4); t.tween_property(L._fade, "color:a", 1.0, 0.9); t.tween_callback(func(): L._rest(); main.living.new_morning(); GameState.count("camp"); main.save()); t.tween_interval(0.5); t.tween_property(L._fade, "color:a", 0.0, 0.9)
## Your own tent, from the sports shop: on level free ground, outside a room, not on a road.
func pitch() -> String:
	var P: Player = main.player; var p := P.global_position + Vector3(sin(P.heading), 0, cos(P.heading)) * 2.2; if main.life.room or P.vehicle: return "Outside, on your own feet."
	if is_instance_valid(_tent): return "Your tent stands already. Pack it first."
	var lo := INF; var hi := -INF; for k in 8: var y := World.P.height(p.x + cos(k * TAU / 8) * 1.5, p.z + sin(k * TAU / 8) * 1.5); lo = minf(lo, y); hi = maxf(hi, y)
	if World.P.on_road(p, 2.0): return "Not on the road."
	if hi - lo > 0.7: return "Too steep. You would roll out."
	if Sea.wade(p) > 0.0 or main.fair._lake(p, 1.5): return "Too wet here."
	if World.P.corners_near(World.P.chunk_of(p), Vector2(p.x, p.z), 4.0) > 0: return "Too close to a house."
	p.y = World.P.height(p.x, p.z); var yaw := P.heading + PI; main.life._do("kneel", 4.0, func(): GameState.more["camp"] = {"place": World.P.id, "p": [p.x, p.z], "yaw": yaw}; Goods.take("tent"); _tent = _own(p, yaw); GameState.count("tent"); GameState.toast.emit("The tent stands", "Two pegs are left over. They always are.")); return ""
func _own(p: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new(); n.position = p; n.rotation.y = yaw; add_child(n); var b := MeshBuilder.new(); tent_mesh(b, Vector3(0, 0.02, 0), Color(0.16, 0.42, 0.22)); var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); fire(n, Vector3(1.6, 0, 2.0))
	for q in [["Sleep in your tent", Vector3(0, 0, 1.6), func(): sleep(p, yaw)], ["Pack the tent", Vector3(-1.5, 0, 0.6), _pack], ["Sit by the fire", Vector3(1.6, 0, 3.0), func(): _sit_own(n)]]: var s := Fair.Spot.new(); s.label = q[0]; s.position = q[1]; s.f = q[2]; n.add_child(s)
	return n
func _sit_own(n: Node3D) -> void: sit_fire(n, Vector3(1.6, 0, 2.9))
func _pack() -> void: main.life._do("kneel", 2.5, _packed)
func _packed() -> void:
	if is_instance_valid(_tent): _tent.queue_free()
	_tent = null; GameState.more.erase("camp"); Goods.give("tent"); GameState.toast.emit("Packed", "Smaller than when you bought it? Never.")
# --- trek ----------------------------------------------------------------------------------------------
## The way up: a search over the ground that avoids steep slopes, water and houses. Tries the highest places first. Empty when there is no hill near.
func trail(a: Vector3) -> PackedVector3Array:
	var P := World.P; var L := []
	for i in 900:
		var ang := i * 2.399963; var d := 110.0 + 520.0 * sqrt(i / 900.0); var x := a.x + cos(ang) * d; var z := a.z + sin(ang) * d
		if maxf(absf(x), absf(z)) < P.R - 25: L.append(Vector3(x, P.height(x, z), z))
	L.sort_custom(func(p, q): return p.y > q.y); var tried := []
	for q: Vector3 in L:
		if q.y - a.y < 14.0 or tried.size() >= 4: break
		if tried.any(func(p): return p.distance_to(q) < 70.0) or not _open(q): continue
		tried.append(q); var o := _path(a, q); if o.size() > 5: return o
	return PackedVector3Array()
func _open(p: Vector3) -> bool: return World.P.corners_near(World.P.chunk_of(p), Vector2(p.x, p.z), 6.0) == 0 and not main.fair._lake(p, 2.0)
func _path(a: Vector3, top: Vector3) -> PackedVector3Array:
	var P := World.P
	const C := 9.0; var lo := Vector2(minf(a.x, top.x), minf(a.z, top.z)) - Vector2(90, 90); var hi := Vector2(maxf(a.x, top.x), maxf(a.z, top.z)) + Vector2(90, 90); lo = lo.clampf(-P.R + 12, P.R - 12); hi = hi.clampf(-P.R + 12, P.R - 12); var n := Vector2i(((hi - lo) / C).ceil()); var g := AStarGrid2D.new(); g.region = Rect2i(Vector2i.ZERO, n + Vector2i.ONE); g.update()
	for j in n.y + 1: for i in n.x + 1:
		var x := lo.x + i * C; var z := lo.y + j * C; var gx := P.height(x + 3, z) - P.height(x - 3, z); var gz := P.height(x, z + 3) - P.height(x, z - 3); var sl := sqrt(gx * gx + gz * gz) / 6.0
		if sl > 0.95 or P.sea and P.height(x, z) < 0.5: g.set_point_solid(Vector2i(i, j))
		else: g.set_point_weight_scale(Vector2i(i, j), 1.0 + 9.0 * sl * sl)
	var ia := Vector2i(((Vector2(a.x, a.z) - lo) / C).round()); var ib := Vector2i(((Vector2(top.x, top.z) - lo) / C).round()); g.set_point_solid(ia, false); g.set_point_solid(ib, false)
	var seen := {}; var look := func(q: Vector2i) -> bool:      # true when something stands or flows there
		if q == ia or q == ib or seen.has(q) or not g.region.has_point(q): return false
		seen[q] = true; if g.is_point_solid(q): return false
		var p := Vector3(lo.x + q.x * C, 0, lo.y + q.y * C); if P.corners_near(P.chunk_of(p), Vector2(p.x, p.z), 3.2) == 0 and (P.on_road(p, 3.0, -1, true) or not main.fair._lake(p, 2.0)): return false      # roads lead over the water
		g.set_point_solid(q); return true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700:
		var w := g.get_id_path(ia, ib); if w.is_empty(): break
		var hit := []; for q: Vector2i in w: if look.call(q): hit.append(q)
		if hit.size() > 0:
			for q: Vector2i in hit: for x in range(-2, 3): for z in range(-2, 3): look.call(q + Vector2i(x, z))
			continue
		var o := PackedVector3Array(); for q in w: o.append(_on(Vector3(lo.x + q.x * C, 0, lo.y + q.y * C)))
		return o
	return PackedVector3Array()
## On the ground, or on the deck where a bridge carries the way.
func _on(p: Vector3) -> Vector3:
	var P := World.P; p.y = P.height(p.x, p.z); if main.fair._lake(p, 0.5) and P.on_road(p, 3.0, -1, true): var b := P.nearest(p, 11, 1); if b[0] >= 0: p.y = maxf(p.y, P.along(b[0], b[1])[0].y)
	return p
func start_trek(s: Node3D) -> void:
	if trek.size() > 0: end_trek(); GameState.toast.emit("Trek ended", "The hill will wait."); return
	var o := trail(s.to_global(Vector3(2.6, 0, 4.0))); if o.size() < 6: GameState.toast.emit("No hill here", "\"This land is flat as a plate. Ask me again in a hill town.\""); return
	var pts := PackedVector3Array(); for i in range(4, o.size(), 5): pts.append(o[i])
	if pts[-1] != o[-1]: pts.append(o[-1])
	var n := Node3D.new(); add_child(n); var b := MeshBuilder.new(); for i in pts.size():
		var p := pts[i]; var last := i == pts.size() - 1; for k in 3: b.lathe("ballast", p + Vector3(0, k * 0.16 - 0.05, 0), [Vector2(0.34 - k * 0.09, 0), Vector2(0.28 - k * 0.08, 0.15), Vector2(0, 0.17)], 7, Color(0.62, 0.60, 0.56))
		var h := 3.2 if last else 1.7; b.box("wood", p + Vector3(0.45, h / 2, 0), Vector3(0.05, h, 0.05), Color(0.5, 0.36, 0.2), "fblr"); b.box("cloth", p + Vector3(0.45 + (0.45 if last else 0.2), h - 0.25, 0), Vector3(0.9 if last else 0.4, 0.5 if last else 0.24, 0.02), Color(0.95, 0.45, 0.05) if last else Color(0.90, 0.12, 0.10), "fb")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); n.add_child(m); trek = {"pts": pts, "i": 0, "base": o[0].y, "top": o[-1].y, "flags": n, "all": o}; main.way = o
	var l := 0.0; for i in o.size() - 1: l += o[i].distance_to(o[i + 1])
	GameState.toast.emit("Trek: %d m up" % int(o[-1].y - o[0].y), "%d m of path, red flags mark it. Take water with you." % int(l))
func _trekking() -> void:
	var p: Vector3 = main.player.global_position; var pts: PackedVector3Array = trek.pts; if main.life.room or main.player.vehicle: return
	for i in range(trek.i, mini(trek.i + 3, pts.size())): if Vector2(pts[i].x - p.x, pts[i].z - p.z).length() < 7.0:
		trek.i = i + 1; Sfx.play("coin", -10); main.way = trek.all.slice(maxi(0, trek.all.find(pts[i]))); break
	if trek.i < pts.size(): return
	var up := int(trek.top - trek.base); var B := book(); var first: bool = not B.tops.has(World.P.id); B.tops[World.P.id] = maxi(up, int(B.tops.get(World.P.id, 0))); GameState.count("trek"); main.body.train(0.02 + up * 0.0003); Sfx.play("complete", -6); main.way = PackedVector3Array()
	GameState.toast.emit("The top of %s" % World.P.head.name, ("%d m above the camp. The first time here: %d tops so far. Take a photo." % [up, B.tops.size()]) if first else "%d m above the camp. The wind is the same, the town is bigger." % up); end_trek(20.0)
func end_trek(stay := 0.0) -> void:
	if trek.is_empty(): return
	var n: Node3D = trek.flags; trek = {}
	if stay > 0: get_tree().create_timer(stay, false).timeout.connect(n.queue_free)      # a freed node drops its connections
	else: n.queue_free()
# --- climbing ------------------------------------------------------------------------------------------
const WALL_H := 8.6
static func bulge(x: float, y: float) -> float: return 0.35 * sin(x * 1.3 + 0.7) * cos(y * 0.9) + 0.18 * sin(x * 3.1 + y * 2.3) + 0.10 * sin(y * 4.7 - x * 2.0)
static func holds() -> Array:      # [x, y, how good it is]
	var r := RandomNumberGenerator.new(); r.seed = 77; var o := []
	for j in 9: for i in 5:
		var good := r.randf(); if i == 2 and j % 3 == 0: good = 0.95
		if good > 0.22 or i == 2: o.append([(i - 2) * 0.95 + r.randf_range(-0.2, 0.2), 1.7 + j * 0.82 + r.randf_range(-0.14, 0.14), good])
	return o
func _rock(s: Fair.Site, at: Vector3) -> void:
	var y0: float = main.fair._y(s, at.x, at.z) - 0.3; var b := MeshBuilder.new(); var W := 6.4; var D := 3.4
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var N := 44; var M := 34      # one closed boulder: a flat face to climb, rough round the back
	var f := func(i: int, j: int) -> Vector3:
		var a := TAU * i / N; var h := float(j) / M; var y := (WALL_H + 0.3) * h; var ca := cos(a); var sa := sin(a); var e := 0.42; var x := signf(ca) * pow(absf(ca), e) * W / 2 * (1.0 - 0.10 * h); var d := signf(sa) * pow(absf(sa), e)      # a rounded box seen from above
		var face := smoothstep(0.55, 0.95, d); var rough := 0.22 * sin(a * 5.0 + y * 1.1) + 0.14 * sin(a * 11.0 - y * 2.3); var top := smoothstep(0.93, 1.0, h) * 0.22 * (1.0 - face)
		return Vector3(at.x + x * (1.0 - top) + rough * (1.0 - face) * ca, y0 + y + top * sin(x * 2.0) * 0.6, at.z - D / 2 + (d * D / 2) * (1.0 - top) + rough * (1.0 - face) * sa + bulge(x, y) * face)
	for j in M: for i in N:
		var p: Vector3 = f.call(i, j); var q: Vector3 = f.call(i + 1, j); var r: Vector3 = f.call(i + 1, j + 1); var u: Vector3 = f.call(i, j + 1)
		for v: Vector3 in [p, q, r, p, r, u]: st.set_color(Color.WHITE.darkened(0.10 + 0.10 * sin(v.x * 0.9 + v.y * 0.5) + 0.22 * exp(-(v.y - y0) * 1.6))); st.add_vertex(v)
	var mid := Vector3(at.x, y0 + WALL_H + 0.42, at.z - D / 2); for i in N: for v: Vector3 in [f.call(i, M), f.call(i + 1, M), mid]: st.set_color(Color.WHITE.darkened(0.06)); st.add_vertex(v)
	st.index(); st.generate_normals(); var rm := StandardMaterial3D.new(); rm.albedo_texture = Mats.tex("rock.jpg"); rm.normal_enabled = true; rm.normal_texture = Mats.tex("rock_n.jpg"); rm.uv1_triplanar = true; rm.uv1_world_triplanar = true; rm.uv1_scale = Vector3.ONE * 0.33; rm.vertex_color_use_as_albedo = true; rm.albedo_color = Color(0.98, 1.06, 1.16); rm.roughness = 0.92; st.set_material(rm)
	var rk := MeshInstance3D.new(); rk.mesh = st.commit(); rk.visibility_range_end = 220; s.add_child(rk)
	for q in holds(): var z := bulge(q[0], q[1]); var r := 0.05 + 0.07 * float(q[2]); b.box("paint", Vector3(at.x + q[0] * 0.95, y0 + 0.3 + q[1], at.z + z + 0.09), Vector3(r * 2.2, r, 0.2), Color(0.10, 0.55, 0.28) if q[2] > 0.6 else (Color(0.95, 0.70, 0.10) if q[2] > 0.4 else Color(0.80, 0.14, 0.12)), "fblrtd")
	b.box("rail", Vector3(at.x, y0 + WALL_H + 0.75, at.z - 0.2), Vector3(0.08, 1.0, 0.08), Color(0.7, 0.7, 0.72), "fblr"); b.lathe("metal", Vector3(at.x, y0 + WALL_H + 0.9, at.z + 0.15), [Vector2(0.14, 0), Vector2(0.11, 0.12), Vector2(0, 0.18)], 10, Color(0.85, 0.65, 0.2)); main.fair._mesh(s, b)
	var bd := StaticBody3D.new(); bd.collision_layer = 16; bd.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(W, WALL_H, D); cs.shape = bx; cs.position = Vector3(at.x, y0 + WALL_H / 2, at.z - D / 2); bd.add_child(cs); s.add_child(bd); s.set_meta("wall", Vector3(at.x, y0 + 0.3, at.z))
func start_climb(s: Fair.Site) -> void:
	if climb.size() > 0 or not main.life.pay(50, "Rope and harness"): return
	var L: Life = main.life; var H := holds(); climb = {"holds": H, "at": 2, "to": -1, "k": 0.0, "grip": 1.0, "wall": s.to_global(s.get_meta("wall")), "s": s, "t": 0.0, "fall": false}
	for i in H.size(): if absf(H[i][0]) < absf(H[climb.at][0]) and H[i][1] < 2.0: climb.at = i
	L.busy = {"act": "climb", "left": INF, "at": _hang(climb.at), "yaw": PI, "line": " ", "play": true}; L._hold_player(); main.player.cam.yaw = 0.35; main.player.cam.pitch = -0.1; main.player.cam.snap(); GameState.toast.emit("On the rope", "Move towards a hold. Green ones rest you, yellow and red ones tire you. Jump lets go.")
	var b := MeshBuilder.new(); b.box("cloth", Vector3(0, 0.5, 0), Vector3(0.022, 1.0, 0.022), Color(0.9, 0.35, 0.1), "fblr"); var m := MeshInstance3D.new(); m.mesh = b.commit(); add_child(m); climb["rope"] = m
func _hang(i: int) -> Vector3: var q: Array = climb.holds[i]; return climb.wall + Vector3(q[0] * 0.95, q[1] - 1.72, bulge(q[0], q[1]) + 0.42)
## The best hold in the direction pushed, within an arm's reach. -1 when there is none.
func reach(d: Vector2) -> int:
	var H: Array = climb.holds; var a: Array = H[climb.at]; var best := -1; var bs := 0.35; for i in H.size(): if i != climb.at:
		var v := Vector2(H[i][0] - a[0], H[i][1] - a[1]); var l := v.length(); if l < 1.25 and l > 0.2: var sc := v.normalized().dot(d) - l * 0.12 + 0.18 * float(H[i][2]); if sc > bs: bs = sc; best = i
	return best
func _climbing(dt: float) -> void:
	var L: Life = main.life; var P: Player = main.player; if not L.busy.get("play", false): _end_climb(); return
	var c := climb; c.t += dt; var fit: float = clampf(float(main.body.book().fit), 0, 1); var top: Vector3 = c.wall + Vector3(0, WALL_H + 0.6, 0.1)
	if c.fall:
		P.global_position.y -= 2.6 * dt; P.rig.act = "hang"; if P.global_position.y <= World.P.height(P.global_position.x, P.global_position.z) + 0.05: var got: float = c.high; _end_climb(); GameState.toast.emit("Back on the ground", "%.1f m high. Shake your arms and try again." % got); return
	elif c.to >= 0:
		c.k += dt / (1.5 - 0.35 * fit); var u := smoothstep(0.0, 1.0, minf(c.k, 1.0)); P.global_position = _hang(c.at).lerp(_hang(c.to), u); if c.k >= 1.0:
			c.at = c.to; c.to = -1; if c.holds[c.at][1] > WALL_H - 0.75: _won(); return
	else:
		var good: float = c.holds[c.at][2]; c.grip = clampf(c.grip + (0.16 if good > 0.6 else -(0.05 + 0.10 * (1.0 - good)) * (1.25 - 0.5 * fit)) * dt, 0, 1); var mv := GameInput.move_vector(); if mv.length() > 0.5: var n := reach(Vector2(mv.x, -mv.y).normalized()); if n >= 0: c.to = n; c.k = 0.0; c.grip -= (0.05 + 0.07 * (1.0 - float(c.holds[n][2]))) * (1.25 - 0.5 * fit); Sfx.play("step1", -12, 1.3)
		if c.grip <= 0 or GameInput.just("jump") or GameInput.just("vehicle"): c.fall = true; c["high"] = P.global_position.y - c.wall.y; Sfx.play("swing", -6)
	if climb.is_empty(): return
	var h := P.global_position + Vector3(0, 1.0, 0.0); var m: MeshInstance3D = c.rope; m.global_position = h; m.scale = Vector3(1, maxf(0.1, h.distance_to(top)), 1); m.global_basis = Basis(Quaternion(Vector3.UP, (top - h).normalized())) * Basis.from_scale(Vector3(1, maxf(0.1, h.distance_to(top)), 1))
	var g := int(ceil(c.grip * 10)); main.hud.say_prompt("Grip %s%s     %.1f m     [Space]  Let go" % ["■".repeat(g), "□".repeat(10 - g), P.global_position.y - c.wall.y])
func _won() -> void:
	var t: float = climb.t; var B := book(); var rec: bool = float(B.best) == 0.0 or t < float(B.best); if rec: B.best = t
	_end_climb(); Sfx.play("bell", -4); main.body.train(0.03); GameState.energy = maxf(0, GameState.energy - 0.06); GameState.count("climb"); GameState.toast.emit("You ring the bell", "%d seconds%s. The rope lets you down slowly." % [int(t), ", your best" if rec else ""])
func _end_climb() -> void:
	var c := climb; climb = {}; if c.is_empty(): return
	if is_instance_valid(c.get("rope")): c.rope.queue_free()
	main.life._stop_busy(); if is_instance_valid(c.s): var p: Vector3 = c.wall + Vector3(0, 0, 1.9); p.y = World.P.height(p.x, p.z) + 0.05; main.player.teleport(p, PI)
