class_name Race extends Node3D
## Street racing on the real roads. Every place gets one course, found on its own street network:
## a loop where the streets allow it, else a sprint from one end to the other.
enum { OFF, LOADING, COUNT, RUN, DONE, INTRO }
const STEP := 3.0                    # metres between course samples
const KINDS := {"auto": "Auto-rickshaw rally", "scooter": "Scooter dash", "bike": "Motorbike race", "car": "Street car cup", "sport": "Supercar grand prix"}
const PRIZE := [500, 300, 150, 50, 30, 20]
const NAMES := ["Arjun", "Meena", "Farhan", "Divya", "Joseph", "Kavya", "Ravi", "Nila", "Imran", "Latha"]
const PAINT := [Color(0.62, 0.03, 0.03), Color(0.03, 0.14, 0.42), Color(0.82, 0.50, 0.02), Color(0.03, 0.30, 0.14), Color(0.40, 0.42, 0.45), Color(0.35, 0.04, 0.30)]
static var _cache := {}
var state := OFF
var kind := "auto"
var c := {}                          # the course: pts, w, dir, v, loop, len
var laps := 1
var time := 0.0
var racers: Array[Racer] = []
var car: Vehicle
var player: Player
var lap := 0
var i := 0                           # the player's sample on the course
var place := 0
var result := 0
var _t := 0.0
var _off := 0.0
var _last := -1
var _hidden: Array = []
var _set: Node3D
var show: RaceShow
var boost := 1.0                     # what is left in the bottle, 0..1
var boosting := false
var _beam := MeshInstance3D.new()

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var m := CylinderMesh.new(); m.top_radius = 1; m.bottom_radius = 1; m.height = 14; m.cap_top = false; m.cap_bottom = false; _beam.mesh = m; _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.material_override = Mats.shader("shader_type spatial; render_mode unshaded, cull_disabled, blend_add, shadows_disabled, depth_draw_never, fog_disabled; void fragment(){ float y=clamp(UV.y*2.0,0.0,1.0); ALBEDO=vec3(1.0,0.45,0.08); ALPHA=pow(y,3.0)*0.22; }"); add_child(_beam); _beam.hide()
func active() -> bool: return state != OFF
func n() -> int: return c.pts.size()
func total() -> float: return float(n()) * laps if c.loop else float(c.finish - c.start)
func done_of(l: int, s: float) -> float: return l * n() + s if c.loop else s - c.start

# --- the course ----------------------------------------------------------------
static func course(P: Place) -> Dictionary:
	if _cache.has(P.id): return _cache[P.id]
	var r := {}
	for q in [[6, 5.5], [7, 4.6], [8, 4.0], [10, 3.2]]:
		r = _find(P, q[0], q[1]); if not r.is_empty(): break
	if not r.is_empty(): _finish(P, r)
	_cache[P.id] = r; return r
static func _find(P: Place, mx: int, wmin: float) -> Dictionary:
	var g := AStar3D.new(); var link := {}
	for e in P.elen.size():
		if P.ecls(e) > mx or P.ewidth(e) < wmin: continue
		var a := P.enode(e, 0); var b := P.enode(e, 1); if a == b: continue
		var out := false; for k in range(P.ei[e * 8 + 2], P.ei[e * 8 + 2] + P.ei[e * 8 + 3]): if maxf(absf(P.ep[k].x), absf(P.ep[k].z)) > P.R - 25: out = true; break
		if out: continue
		for k in [a, b]: if not g.has_point(k): g.add_point(k, P.npos[k])
		g.connect_points(a, b); var key := Vector2i(mini(a, b), maxi(a, b)); if not link.has(key) or P.elen[e] < P.elen[link[key]]: link[key] = e
	var s0 := Vector3(P.head.spawn[0], 0, P.head.spawn[2]); var best := {}; var bs := INF; var ids := g.get_point_ids(); if ids.size() < 6: return {}
	var starts := []; for k in ids: if g.get_point_connections(k).size() > 1: starts.append(k)
	starts.sort_custom(func(a, b): return g.get_point_position(a).distance_squared_to(s0) < g.get_point_position(b).distance_squared_to(s0))
	for si in [0, 12, 40]:            # loops: out through three far corners and home again, avoiding streets already used
		if si >= starts.size(): break
		var st: int = starts[si]; var at := g.get_point_position(st)
		for d in 8: for R in [170.0, 250.0, 330.0]:
			var u := Vector3(cos(d * TAU / 8), 0, sin(d * TAU / 8)); var sd := Vector3(-u.z, 0, u.x); var way := [st]
			for q in [at + u * R + sd * R, at + u * R * 2, at + u * R - sd * R]: var k := g.get_closest_point(q); if k != way[-1] and k != st: way.append(k)
			if way.size() < 3: continue
			way.append(st); var path: Array[int] = [st]; var used := []; var bad := false
			for k in way.size() - 1:
				var p := g.get_id_path(way[k], way[k + 1]); if p.size() < 2: bad = true; break
				for x in range(1, p.size()): path.append(p[x]); if p[x] != st: g.set_point_weight_scale(p[x], 5.0); used.append(p[x])
			for x in used: g.set_point_weight_scale(x, 1.0)
			if bad: continue
			path = _prune(path); var m := _measure(P, link, path); if m.len < 600: continue
			var sc: float = absf(m.len - 1500) * 0.35 + m.rep * 4.0 + m.narrow * 0.4 + m.sharp * 160
			if m.rep < 0.12 * m.len and sc < bs: bs = sc; best = {"nodes": path, "loop": true, "link": link}
	if not best.is_empty(): return best
	bs = 0                            # no loop here: the longest good sprint
	for si in [0, 6, 20]:
		if si >= starts.size(): break
		for d in 40:
			var a: int = starts[si]; var b: int = ids[(d * 7919) % ids.size()]; var p := Array(g.get_id_path(a, b)); if p.size() < 4: continue
			var m := _measure(P, link, p); if m.len < 500: continue
			var sc: float = minf(m.len, 2000) - m.narrow * 0.3 - m.sharp * 60; if sc > bs: bs = sc; best = {"nodes": p, "loop": false, "link": link}
	return best
## Takes out dead-end detours: a, b, a becomes a.
static func _prune(p: Array[int]) -> Array[int]:
	var again := true
	while again and p.size() > 4:
		again = false
		for k in range(1, p.size() - 1): if p[k - 1] == p[k + 1]: p.remove_at(k); p.remove_at(k); again = true; break
		if not again and p.size() > 4 and p[1] == p[-2]: p.remove_at(p.size() - 1); p.remove_at(0); again = true
	return p
static func _measure(P: Place, link: Dictionary, p: Array) -> Dictionary:
	var l := 0.0; var rep := 0.0; var nar := 0.0; var sh := 0; var seen := {}; var was := Vector3.ZERO
	for k in p.size() - 1:
		var e: int = link[Vector2i(mini(p[k], p[k + 1]), maxi(p[k], p[k + 1]))]; var L := P.elen[e]; l += L; if seen.has(e): rep += L
		seen[e] = 1; if P.ewidth(e) < 6: nar += L
		var dr := 1 if P.enode(e, 0) == p[k] else -1; if was != Vector3.ZERO and was.dot(P.along(e, 0, dr)[1]) < -0.2: sh += 1
		was = P.along(e, P.elen[e], dr)[1]
	return {"len": l, "rep": rep, "narrow": nar, "sharp": sh}
static func _finish(P: Place, r: Dictionary) -> void:
	var raw: Array[Vector3] = []; var rw: Array[float] = []; var br: Array[bool] = []; var p: Array = r.nodes
	for k in p.size() - 1:
		var e: int = r.link[Vector2i(mini(p[k], p[k + 1]), maxi(p[k], p[k + 1]))]; var o := P.ei[e * 8 + 2]; var m := P.ei[e * 8 + 3]; var fw: bool = P.enode(e, 0) == p[k]
		for x in m: var v := P.ep[o + x if fw else o + m - 1 - x]; if raw.is_empty() or raw[-1].distance_to(v) > 0.05: raw.append(v); rw.append(P.ewidth(e)); br.append(P.ebridge(e))
	var L := 0.0; for k in range(1, raw.size()): L += raw[k].distance_to(raw[k - 1])
	var cnt := int(L / STEP); var st := L / cnt; var pts := PackedVector3Array(); var w := PackedFloat32Array(); var bridge := []; var k := 1; var acc := 0.0
	for x in cnt:
		var want := x * st; while k < raw.size() - 1 and acc + raw[k].distance_to(raw[k - 1]) < want: acc += raw[k].distance_to(raw[k - 1]); k += 1
		var d := raw[k].distance_to(raw[k - 1]); pts.append(raw[k - 1].lerp(raw[k], clampf((want - acc) / maxf(d, 0.001), 0, 1))); w.append(minf(rw[k], rw[k - 1])); bridge.append(br[k])
	var loop: bool = r.loop; var ix := func(q: int) -> int: return posmod(q, cnt) if loop else clampi(q, 0, cnt - 1)
	for pass_ in 5:
		var q := pts.duplicate(); for x in cnt: q[x] = pts[ix.call(x - 1)] * 0.25 + pts[x] * 0.5 + pts[ix.call(x + 1)] * 0.25
		pts = q
	var y0 := PackedFloat32Array(); for x in cnt: y0.append(pts[x].y if bridge[x] else P.height(pts[x].x, pts[x].z)); w[x] = minf(w[x], minf(w[ix.call(x - 2)], w[ix.call(x + 2)]))
	for x in cnt: pts[x].y = y0[x]
	if loop:                          # start on the longest, widest straight
		var bi := 0; var bb := -INF
		for x in range(0, cnt, 2):
			var d: Vector3 = (pts[ix.call(x + 1)] - pts[x]).normalized(); var good: float = w[x] * 0.6 - (40.0 if range(-16, 3).any(func(y): return bridge[ix.call(x + y)]) else 0.0); for y in range(-16, 12): good += (pts[ix.call(x + y + 1)] - pts[ix.call(x + y)]).normalized().dot(d) * 1.0 - 1.0
			if good > bb: bb = good; bi = x
		var p2 := PackedVector3Array(); var w2 := PackedFloat32Array(); var b2 := []; for x in cnt: p2.append(pts[(x + bi) % cnt]); w2.append(w[(x + bi) % cnt]); b2.append(bridge[(x + bi) % cnt])
		pts = p2; w = w2; bridge = b2
	var dir := PackedVector3Array(); var curve := PackedFloat32Array()
	for x in cnt: dir.append((pts[ix.call(x + 1)] - pts[ix.call(x - 1)]).normalized())
	for x in cnt: var a: Vector3 = dir[ix.call(x - 1)]; var b: Vector3 = dir[ix.call(x + 1)]; curve.append(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)) / (2 * STEP))
	r.pts = pts; r.w = w; r.dir = dir; r.curve = curve; r.bridge = bridge; r.len = L; r.start = 0 if loop else 15; r.finish = cnt if loop else cnt - 8; r.erase("link"); r.erase("nodes")
## Fastest speed at every sample for one kind of vehicle: slow enough for the bend, and able to brake for the next one.
static func speeds(co: Dictionary, k: String) -> PackedFloat32Array:
	var sp: Dictionary = Vehicle.SPECS[k]; var cnt: int = co.pts.size(); var v := PackedFloat32Array(); var grip: float = {"auto": 6.0, "scooter": 7.0, "bike": 9.0, "car": 8.5, "sport": 13.0}[k]
	for x in cnt: v.append(minf(sp.top * 0.98, sqrt(grip / maxf(absf(co.curve[x]), 0.002))))
	for r in 2: for x in range(cnt - 1, -1, -1): var nx := (x + 1) % cnt; if co.loop or x < cnt - 1: v[x] = minf(v[x], sqrt(v[nx] * v[nx] + 2 * sp.brake * 0.55 * STEP))
	return v
func at(s: float, lane := 0.0) -> Vector3:
	var m := n(); var a := floori(s); var f := s - a; var q0 := posmod(a, m) if c.loop else clampi(a, 0, m - 1); var q1 := posmod(a + 1, m) if c.loop else clampi(a + 1, 0, m - 1); var p: Vector3 = c.pts[q0].lerp(c.pts[q1], f); var d: Vector3 = c.dir[q0]
	p += Vector3.UP.cross(d).normalized() * lane; if not c.bridge[q0]: p.y = World.P.height(p.x, p.z)
	p.y += 0.05; return p
func idx(s: float) -> int: return posmod(int(floorf(s)), n()) if c.loop else clampi(int(s), 0, n() - 1)
func slot(k: int) -> Array:           # grid place k: [sample, lane]
	var w: float = c.w[idx(c.start - 5)]; return [c.start - 2.2 - (k / 2) * 2.7 - (k % 2) * 0.8, (w / 4) * (1 if k % 2 == 0 else -1)] if w >= 6.5 else [c.start - 2.2 - k * (2.3 if kind in ["car", "sport"] else 1.8), 0.0]

# --- the event -------------------------------------------------------------------
func start(k: String) -> bool:
	stop(); c = course(World.P); if c.is_empty(): c = {}; GameState.toast.emit("No race here", "The streets of this place are too narrow."); return false
	kind = k; laps = 1 if not c.loop or c.len > 1900 else 2; var main := get_parent(); player.resting = []; if player.vehicle: player.leave_vehicle()
	main.traffic.closed = true; main.traffic.clear(); if is_instance_valid(car): main.vehicles.erase(car); car.queue_free()
	for v in main.vehicles: if is_instance_valid(v): for x in range(0, n(), 2): if v.global_position.distance_to(c.pts[x]) < c.w[x] / 2 + 2.5: _hidden.append([v, v.collision_layer]); v.visible = false; v.collision_layer = 0; break
	var v0 := speeds(c, k); var pool := NAMES.duplicate(); pool.shuffle(); var sl: Array
	for q in 5:
		var r := Racer.make(self, k, PAINT[q], pool[q], [0.90, 0.93, 0.955, 0.975, 1.0][q], v0); sl = slot(4 - q); r.s = sl[0]; r.lane = sl[1]; r.want_lane = sl[1]; add_child(r); r.put(1.0); racers.append(r)
	sl = slot(5); var p := at(sl[0], sl[1]); var d: Vector3 = c.dir[idx(sl[0])]; car = Vehicle.make(k, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), p), Color(0.90, 0.30, 0.02)); car.process_mode = Node.PROCESS_MODE_PAUSABLE; main.add_child(car); main.vehicles.append(car); car.frozen = true; _grid = p
	player.teleport(p + Vector3.UP * 0.2, car.rotation.y); player.enter_vehicle(car); player.cam.yaw = car.rotation.y + PI; player.cam.snap(); player.cam._idle = 9; GameState.health = 100; _dress()
	i = idx(sl[0]); lap = 0 if not c.loop else -1; time = 0; _t = 0; _off = 0; _last = -1; result = 0; state = LOADING; return true
var _grid := Vector3.ZERO
## Start and finish arches, and arrow boards on the outside of sharp bends.
func _dress() -> void:
	_set = Node3D.new(); add_child(_set); show = RaceShow.make(self); _set.add_child(show)
	for q in ([[c.start, "START"]] if c.loop else [[c.start, "START"], [c.finish, "FINISH"]]):
		var x := idx(q[0]); var a := Vehicle.model("arch"); _set.add_child(a); var d: Vector3 = c.dir[x]; var sc := clampf((c.w[x] + 2.6) / 10.0, 0.75, 1.7); a.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)).scaled(Vector3.ONE * sc), at(x) - Vector3.UP * 0.05)
		for f in [-1, 1]: var l := Label3D.new(); l.text = "INDIAVERSE  %s" % ("GRAND PRIX" if c.loop else q[1]); l.font = Style.font(true, 800); l.font_size = 96; l.pixel_size = 0.0062; l.outline_size = 0; l.modulate = Style.MARI; l.position = Vector3(0, 4.35, 0.07 * f); l.rotation.y = 0.0 if f > 0 else PI; l.double_sided = false; a.add_child(l)
	var b := MeshBuilder.new()
	var last := -20
	for x in range(6, n() - 6):
		var a0: Vector3 = c.dir[x - 4]; var a1: Vector3 = c.dir[x + 4]; var t := Vector2(a0.x, a0.z).angle_to(Vector2(a1.x, a1.z)); if absf(t) < 0.75 or x - last < 14: continue
		var pk := x; for y in range(x, mini(x + 8, n() - 5)): if absf(c.curve[y]) > absf(c.curve[pk]): pk = y
		last = pk; var d: Vector3 = c.dir[maxi(pk - 5, 0)]; var side := Vector3.UP.cross(d).normalized(); var o: Vector3 = at(pk) + d * (c.w[pk] / 2 + 0.6) + side * (1.0 if t > 0 else -1.0) * 0.0
		for k in 3:
			var q: Vector3 = o + side * (k - 1) * 1.15; q.y = World.P.height(q.x, q.z) + 0.75; var e := side * 0.5; var u := Vector3.UP * 0.42; var back := -d * 0.03; b.quad("wire", q - e - u, q + e - u, q + e + u, q - e + u, Color(0.05, 0.05, 0.05)); var h := side * (-0.32 if t > 0 else 0.32)
			for f in [back, back * -1]: b.quad("wire", q + f - h - u * 0.75, q + f - u * 0.75 - h * 0.1, q + f + h, q + f + h * 0.1, Color(1.0, 0.75, 0.05)); b.quad("wire", q + f - h + u * 0.75, q + f + u * 0.75 - h * 0.1, q + f + h, q + f + h * 0.1, Color(1.0, 0.75, 0.05))
			b.box("metal", q - u - Vector3.UP * 0.2, Vector3(0.05, 0.5, 0.05), Color(0.4, 0.4, 0.4))
	if not b.surfs.is_empty(): var m := MeshInstance3D.new(); m.mesh = b.commit(); _set.add_child(m)
## Shift: a burst of speed. It fills again while you slide or follow close behind somebody.
func _boost(dt: float) -> void:
	var near := racers.any(func(r): var q: Vector3 = r.global_position - car.global_position; return q.length() < 9 and q.dot(Vector3(sin(car.rotation.y), 0, cos(car.rotation.y))) > 3)
	boosting = GameInput.held("sprint") and boost > 0.02 and car.speed > 2; boost = clampf(boost + (-0.42 if boosting else (0.16 if car.sliding else (0.12 if near else 0.045))) * dt, 0, 1); car.boost = 1.0 if boosting else 0.0
func stop() -> void:
	_beam.hide(); if state == OFF: return
	player.cam.cam.current = true; boost = 1.0; boosting = false; if is_instance_valid(car): car.boost = 0.0
	state = OFF; for r in racers: r.queue_free()
	racers.clear(); if _set: _set.queue_free(); _set = null
	for q in _hidden: if is_instance_valid(q[0]): q[0].visible = true; q[0].collision_layer = q[1]
	_hidden.clear(); if is_instance_valid(car): car.frozen = false
	var main := get_parent(); main.traffic.closed = false; main.traffic.fresh = 2.0; main.hud.race_line("", ""); main.hud.big(""); main.missions.begin()
func mine() -> float: return done_of(lap, i)
func _physics_process(dt: float) -> void:
	if state == OFF: return
	var main := get_parent(); _t += dt; if not player.vehicle or not is_instance_valid(car): stop(); return
	match state:
		LOADING:
			car.global_position = _grid; car.velocity = Vector3.ZERO      # nothing to stand on until the streets are there
			if main.world.ready_at(_grid) and main.world.pending() == 0 and _t > 1.2 or _t > 25: state = INTRO; _t = 0
		INTRO:
			car.global_position = _grid; car.velocity = Vector3.ZERO; show.intro(_t / 4.2); if _t > 4.2 or GameInput.just("jump") or GameInput.just("interact"): state = COUNT; _t = 0; player.cam.cam.current = true; player.cam.snap()
		COUNT:
			var k := 3 - int(_t); if k != _last: _last = k; show.lamps(3 - k); main.hud.big(str(k) if k > 0 else "GO!"); Sfx.play("beep", -4, 1.0 if k > 0 else 2.0); if k <= 0: state = RUN; _t = 0; car.frozen = false
		RUN:
			time += dt; if _t > 0.9: main.hud.big("")
			for r in racers: r.drive(dt)
			_boost(dt); _track(dt, main)
		DONE:
			car.speed = move_toward(car.speed, 0, 5.0 * dt)      # over the line: the vehicle rolls out
			for r in racers: r.drive(dt)
			if _t > 1.2 and _t < 8.6: show.orbit(_t)
			if _t > 9: stop()
	if state in [COUNT, RUN]:
		var ahead := 0; for r in racers: if r.done() > mine(): ahead += 1
		place = ahead + 1; main.hud.race_line("%d / %d" % [place, racers.size() + 1], ("Lap %d of %d    " % [clampi(lap + 1, 1, laps), laps] if c.loop else "") + "%d:%04.1f" % [int(time) / 60, fmod(time, 60)])
func _track(dt: float, main: Node) -> void:
	var p := player.global_position; var bd := INF; var bx := i
	for x in range(i - 6, i + 14):
		if not c.loop and (x < 0 or x >= n()): continue
		var q: Vector3 = c.pts[idx(x)]; var d := Vector2(q.x - p.x, q.z - p.z).length() + absf(x - i) * 0.05; if d < bd: bd = d; bx = x
	var lim: float = c.w[idx(bx)] / 2 + 9
	if bd < lim:
		if c.loop and bx >= n():
			lap += 1; bx -= n()
			if lap > 0 and lap < laps: Sfx.play("objective", -4); main.hud.toast("Lap %d" % (lap + 1), "Position %d" % place)
		elif c.loop and bx < 0: lap -= 1; bx += n()
		i = bx; _off = maxf(0, _off - dt * 2)
	else: _off += dt
	var d2: Vector3 = c.dir[idx(i)]; var f := Vector3(sin(car.rotation.y), 0, cos(car.rotation.y)); var wrong := d2.dot(f) < -0.4 and car.speed > 3
	missions_text(main, "Wrong way. Turn around, or press R." if wrong else ("Press R to get back on the road." if _off > 2.0 or absf(car.speed) < 0.6 and time > 5 else "Follow the yellow line on the map."))
	if GameInput.just("dodge_right"): back_on_road()
	var ck := idx(mini(i + 14, c.finish) if not c.loop else i + 14); _beam.show(); _beam.position = c.pts[ck] + Vector3.UP * 7
	if mine() >= total() - (0.0 if c.loop else 0.5): _done(main)
func back_on_road() -> void: var d: Vector3 = c.dir[idx(i)]; car.global_position = at(i); car.rotation.y = atan2(d.x, d.z); car.speed = 0; car.reset_physics_interpolation(); player.cam.yaw = car.rotation.y + PI; _off = 0
var _txt := ""
func missions_text(main: Node, t: String) -> void: if t != _txt or main.hud._title.text != KINDS[kind]: _txt = t; main.hud.set_objective(t, KINDS[kind])
func _done(main: Node) -> void:
	state = DONE; _t = 0; car.boost = 0.0; show.confetti(car.global_position); result = place; _beam.hide(); var pay: int = PRIZE[place - 1]; var k := "%s/%s" % [World.P.id, kind]; var rec: bool = not GameState.best.has(k) or time < GameState.best[k]; if rec: GameState.best[k] = snappedf(time, 0.01)
	GameState.races += 1; GameState.count("race"); GameState.wins += int(place == 1); GameState.coins += pay; Sfx.play("complete" if place <= 3 else "fail", -3); main.hud.big(""); main.hud.big_done(["1st place!", "2nd place", "3rd place", "4th place", "5th place", "6th place"][place - 1], "%d:%05.2f   +₹%d%s" % [int(time) / 60, fmod(time, 60), pay, "   New record" if rec else ""])
	main.hud.race_line("", "")

## A rival: follows the racing line, brakes for bends, changes lane to overtake and never drives through anyone.
class Racer extends AnimatableBody3D:
	var race: Race
	var kind := ""
	var who := ""
	var skill := 1.0
	var s := 0.0
	var lap := 0
	var lane := 0.0
	var want_lane := 0.0
	var speed := 0.0
	var size: Vector3
	var _v: PackedFloat32Array
	var _model: Node3D
	var _wheels: Array[Node3D] = []
	var _bump := 0.0
	var _tag: Label3D
	var _engine := AudioStreamPlayer3D.new()
	static func make(r: Race, k: String, tint: Color, name_: String, sk: float, v: PackedFloat32Array) -> Racer:
		var o := Racer.new(); o.race = r; o.kind = k; o.who = name_; o.skill = sk; o._v = v; o.size = Vehicle.SPECS[k].size; o._model = Vehicle.model(k, tint if k != "auto" else tint.lightened(0.15)); o.add_child(o._model); for w in o._model.find_children("wheel*", "", true, false): o._wheels.append(w)
		var d := TrafficCar.driver(k, hash(name_)); if d: o.add_child(d)
		return o
	func _ready() -> void:
		sync_to_physics = false; collision_layer = 8; collision_mask = 0; var q := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; q.shape = b; q.position.y = size.y / 2 + 0.3; add_child(q)
		_engine.stream = Sfx.stream(Vehicle.SPECS[kind].engine); _engine.unit_size = 5; _engine.max_distance = 70; _engine.volume_db = -12; add_child(_engine); _engine.play()
		_tag = Label3D.new(); _tag.text = who; _tag.font = Style.font(false, 700); _tag.font_size = 44; _tag.pixel_size = 0.0042; _tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _tag.modulate = Style.CREAM; _tag.outline_modulate = Style.INK; _tag.outline_size = 12; _tag.position.y = size.y + 0.85; _tag.visibility_range_end = 60; add_child(_tag)
	func done() -> float: return race.done_of(lap if race.c.loop else 0, s)
	func bumped(_by: Node3D, _v2: float) -> void: _bump = 0.8
	func drive(dt: float) -> void:
		var c := race.c; var k := race.idx(s); _bump -= dt; var gap := race.mine() - done(); var help := clampf(1.0 + gap * 0.0012, 0.93, 1.06)      # the field stays together, gently
		var want: float = _v[k] * skill * help; if race.state == Race.DONE: want *= 0.6
		if not c.loop and s > c.finish + 2: want = 0
		if _bump > 0: want *= 0.6
		var room: float = maxf(0, c.w[k] / 2 - size.x / 2 - 1.4); if absf(want_lane) > room: want_lane = signf(want_lane) * room
		var all: Array = race.racers.map(func(o): return [o.done(), o.lane, o.speed, o]); if race.player.vehicle: var pd := race.player.global_position - race.at(race.i); all.append([race.mine(), pd.dot(Vector3.UP.cross(c.dir[race.idx(race.i)]).normalized()), race.car.speed, null])
		for o in all:
			if o[3] == self: continue
			var ds: float = (o[0] - done()) * Race.STEP; if o[3] and absf(ds) < size.z and absf(o[1] - lane) < size.x + 0.2: lane = clampf(lane + (1.0 if lane > o[1] or lane == o[1] and get_index() > o[3].get_index() else -1.0) * 1.6 * dt, -room - 0.6, room + 0.6); want = minf(want, speed * (0.97 if ds > 0 else 1.0))
			if ds <= 0 or ds > size.z + 3 + speed * 0.7: continue
			if absf(o[1] - lane) < size.x + 0.35:
				if room > size.x * 0.45: want_lane = clampf(o[1] + (size.x + 0.7) * (1 if o[1] < 0 or o[1] == 0 and lane > 0 else -1), -room, room)
				if ds < size.z + 1.5 + maxf(0, speed - o[2]) * 0.6: want = minf(want, maxf(0, o[2] - 0.4) if ds > size.z + 0.6 else maxf(0, o[2] - 4.0))
		var sp: Dictionary = Vehicle.SPECS[kind]; speed = move_toward(speed, want, (sp.brake if want < speed else sp.acc * (1.15 - speed / sp.top)) * dt); s += speed * dt / Race.STEP
		if c.loop and s >= race.n(): s -= race.n(); lap += 1
		if _bump <= 0 and randf() < dt * 0.25: want_lane = lerpf(want_lane, -signf(c.curve[race.idx(s + 8)]) * room * 0.5, 0.5)
		lane = move_toward(lane, clampf(want_lane, -room, room), minf(3.2, speed * 0.4) * dt); put(dt); _engine.pitch_scale = 0.75 + speed / sp.top * 1.25; for w in _wheels: Vehicle.spin(w, speed * dt, 0)
	func put(dt: float) -> void:
		var k := race.idx(s); var d: Vector3 = race.c.dir[k].lerp(race.c.dir[race.idx(s + 1)], s - floorf(s)); var q := race.at(s, lane); q.y = World.ride(global_position.y, q, speed, dt, race.c.bridge[race.idx(s)]) if dt < 1 else q.y; global_position = q; var y := atan2(d.x, d.z); rotation.y = lerp_angle(rotation.y, y, 1.0 if dt >= 1 else 1 - exp(-12 * dt)); var lean := clampf(race.c.curve[k] * speed * speed * 0.055, -0.6, 0.6) if kind in ["bike", "scooter"] else clampf(-race.c.curve[k] * speed * speed * 0.006, -0.06, 0.06); _model.rotation.z = lerpf(_model.rotation.z, lean, minf(1, dt * 6)); _model.rotation.x = -asin(clampf(d.y, -0.5, 0.5)); var r := get_node_or_null("driver"); if r: r.rotation.z = _model.rotation.z
	func _exit_tree() -> void: _engine.stop()
