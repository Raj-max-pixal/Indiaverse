class_name Morning extends Node3D
## Exercise in the open: a trainer and the early risers on mats from 5 to 9, and mats that are free all day.
const DO := {"sun": ["Sun salutation, 12 rounds", ["yoga", "pushup", "stretch"], 9.0, 0.03, 0.03], "push": ["Push-ups, 20", ["pushup"], 7.0, 0.05, 0.05], "jump": ["Skipping and jumping, 50", ["clap", "stretch"], 7.0, 0.05, 0.06], "squat": ["Squats, 25", ["kneel", "stretch"], 8.0, 0.05, 0.05], "breath": ["Slow breathing", ["pray", "yoga"], 8.0, 0.01, -0.04]}
var main: Node
var site: Fair.Site
var folk: Array = []
var _t := 0.0
var _set := []
func open(P: Place) -> void:
	folk.clear(); _set = []; if is_instance_valid(site): site.queue_free()
	site = null; if P.head.kind == "island": return
	var at := Vector3.INF; var P0 := P.head.get("pois", []) as Array
	for q in P0:
		if at != Vector3.INF or not q[3] in ["park", "beach"]: continue
		for i in 24: var a := i * 2.4; var c := Vector3(q[0], 0, q[1]) + Vector3(cos(a), 0, sin(a)) * (4.0 + i * 1.6); if maxf(absf(c.x), absf(c.z)) < P.R - 30 and _flat(P, c): at = c; at.y = P.height(c.x, c.z); break
	if at == Vector3.INF or Vector2(at.x, at.z).distance_to(Vector2(main.spawn_point().x, main.spawn_point().z)) > 900: var f: Vector3 = main.fair.free_land(5.5, 40, 700); at = f if f != Vector3.INF else at
	if at == Vector3.INF: return
	main.fair.taken.append([at, 5.5]); site = Fair.Site.new(); site.kind = "exercise"; site.r = 5.5; site.fair = main.fair; add_child(site); site.global_position = at; var F: Fair = main.fair; var b := MeshBuilder.new()
	for i in 8: var c := Vector3(-3.0 + (i % 4) * 2.0, 0, 0.2 + int(i / 4) * 2.4); c.y = F._y(site, c.x, c.z) + 0.02; b.box("cloth", c, Vector3(0.72, 0.025, 1.8), [Color(0.55, 0.16, 0.42), Color(0.12, 0.42, 0.50), Color(0.70, 0.40, 0.08), Color(0.20, 0.45, 0.22)][i % 4], "fblrt")
	F._mesh(site, b); F._sign(site, "Morning exercise · free for all", 0, -4.6, 0, 3.0); F._spot(site, -3.0, 1.4, "Morning exercise", menu)
	F._spot(site, 3.0, 2.8, "Morning exercise", menu)
func _flat(P: Place, c: Vector3) -> bool:
	var lo := INF; var hi := -INF; for k in 8: var q := c + Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * 4.5; var y := P.height(q.x, q.z); lo = minf(lo, y); hi = maxf(hi, y); if P.on_road(q, 1.5) or Arrive.inside(P, q) or Sea.height(Vector3(q.x, y, q.z)) > y - 0.3: return false
	return hi - lo < 0.9 and not P.on_road(c, 2.0) and not Arrive.inside(P, c)
static func early() -> bool: return GameState.hour >= 5.0 and GameState.hour < 9.0
func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0:
		_t = 1.5; var want: bool = is_instance_valid(site) and early() and main.player.global_position.distance_to(site.global_position) < 120
		if want and folk.is_empty(): _come()
		elif not want and folk.size() > 0: _leave()
		if not want: folk.clear()
		if folk.size() > 0: var a: String = ["yoga", "stretch", "clap", "pray"][int(Time.get_ticks_msec() / 6000) % 4]; for g in folk: g.act = a if g != folk[0] or a != "pray" else "point"
	# your own set: several moves one after the other
	if _set.size() > 0 and main.life.busy.size() > 0: _set[1] += dt; var A: Array = DO[_set[0]][1]; main.life.busy.act = A[int(_set[1] / (0.9 if _set[0] in ["squat", "jump"] else 1.6)) % A.size()]; if _set[0] == "jump": main.life.busy["hop"] = 0.0
func _leave() -> void:
	for g in folk: if is_instance_valid(site): site.folk.erase(g)
	for g in folk: g.queue_free()
func _come() -> void:
	var F: Fair = main.fair; folk.append(F._man(site, 0, -2.6, 0, "man_tee", "stretch")); for i in 7: if i != 0: var c := Vector2(-3.0 + (i % 4) * 2.0, 0.2 + int(i / 4) * 2.4); folk.append(F._man(site, c.x, c.y, PI, ["woman_kurta", "man_tee", "woman_elder", "man_shirt"][i % 4], "stretch"))
	for g in folk: g.player = null
func menu() -> void:
	var o := []; for k in ["sun", "push", "squat", "jump", "breath"]: o.append([DO[k][0], go.bind(k)])
	main.life.ask("Trainer" if early() else "The mats", "Breathe in, arms up! Who comes before nine gets the morning bonus." if early() else "The mats are free all day. The group and the morning bonus are here from 5 to 9.", o)
func go(k: String) -> void:
	var q: Array = DO[k]; if q[4] > 0 and GameState.energy < 0.08: GameState.toast.emit("Too tired", "Eat and sleep first."); return
	_set = [k, 0.0]; main.life._do(q[1][0], q[2], func(): _done(k), Vector3.INF, INF, q[0])
func _done(k: String) -> void:
	var q: Array = DO[k]; _set = []; var first: bool = early() and int(GameState.more.get("morning", -1)) != GameState.day; GameState.energy = clampf(GameState.energy - q[4], 0, 1); GameState.count("exercise"); var B := Body.book(); if B.has("fit"): B.fit = minf(1.0, float(B.fit) + q[3] * (1.5 if early() else 1.0))
	main.living.drink(-0.04 if q[4] > 0 else 0.0); GameState.health = minf(100, GameState.health + 4)
	if first: GameState.more["morning"] = GameState.day; GameState.energy = minf(1, GameState.energy + 0.20); GameState.toast.emit("Morning bonus", "Fresh for the day: more energy, more breath. Drink some water.")
	else: GameState.toast.emit(q[0], "Done. You feel your legs." if q[4] > 0 else "The day becomes quiet.")
