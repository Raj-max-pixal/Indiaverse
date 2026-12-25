class_name Metro extends Node
## The city metro from inside: a token at the counter, the train that stops at every station of the line, doors that open, a snack trolley, a window seat.
const TOP := 1.4                    # speed in the units of the moving view; one unit is about 11 metres
const RATE := 0.2                   # how quickly it speeds up and slows down
const MENU := [["Filter coffee", 15, 0.07, "glass"], ["Masala sandwich", 40, 0.32, "food"], ["Murukku packet", 20, 0.16, "food"], ["Cold water", 10, 0.04, "bottle"]]
const DOORS := [-6.0, 0.0, 6.0]
const HOLD := 15.0
var main: Node
var J: Journey
var token: Dictionary = {}          # {to: station, from: station, fare}
var stops: Array = []               # stations after the one where you got in
var goal := 0                       # which of them the token is for
var i := 0
var at_: Dictionary = {}            # the station where the train stands; {} on the way
var u := 0.0                        # seconds since the last doors closed, or since the train stands
var long := 20.0                    # seconds to the next station
var open := 0.0
var _r: Dictionary = {}             # the moving parts of the room
var _came := false
var _told := false
var _serve: Array = []
var _way := 0.0
# --- the way ---------------------------------------------------------------------
## The stations from one to the other and on to the end of the line: {stops: [facility], goal}. The line is the real one of the map.
static func route(H: Hubs, F: Array, a: Dictionary, b: Dictionary) -> Dictionary:
	var best: Dictionary = {}; var bd := 220.0
	for L in H.lines:
		if L.k == "metro": var qa := Hubs.project(L, _p(a)); var qb := Hubs.project(L, _p(b)); var d: float = maxf(qa[1], qb[1]); if d < bd and absf(qa[0] - qb[0]) > 200.0: bd = d; best = L
	var o := []; var seen := {a.n: true}; var A := Vector2(a.p[0], a.p[2]); var B := Vector2(b.p[0], b.p[2]); var way := (B - A).normalized()
	for f in F:
		if f.n == "" or seen.has(f.n): continue
		var s := 0.0
		if best.is_empty():
			var v := Vector2(f.p[0], f.p[2]) - A; s = v.dot(way); if f.n != b.n and (s < 150.0 or s > A.distance_to(B) - 150.0 or absf(v.cross(way)) > 350.0): continue
		else:
			var q := Hubs.project(best, _p(f)); s = (q[0] - Hubs.project(best, _p(a))[0]) * signf(Hubs.project(best, _p(b))[0] - Hubs.project(best, _p(a))[0]); if s < 100.0 or q[1] > 220.0 and f.n != b.n: continue
		seen[f.n] = true; o.append([s, f])
	o.sort_custom(func(x, y): return x[0] < y[0]); var out := o.map(func(x): return x[1]); return {"stops": out, "goal": maxi(0, out.map(func(f): return f.n).find(b.n))}
static func _p(f: Dictionary) -> Vector3: var c: Array = f.get("c", [f.p[0], f.p[2]]); return Vector3(c[0], 0, c[1])
static func price(n: int) -> int: return mini(10 + n * 5, 60)
func here_() -> Dictionary:
	var L: Life = main.life; if L.room and L.room.f.get("t", "") == "metro": return _own(L.room.f)
	var p: Vector3 = main.player.global_position if not L.room else L.out_at; var b := {}; var bd := 400.0
	for f in L.facilities("metro"): var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if f.has("halt"): d = minf(d, f.halt.distance_to(p)); if d < bd: bd = d; b = f
	return b
func _own(f: Dictionary) -> Dictionary:
	for q in main.life.facilities("metro"): if q.p == f.p: return q
	return f
# --- the token -------------------------------------------------------------------
## At the counter of a station, or at the open door of a train.
func counter() -> void:
	var L: Life = main.life; var a := here_(); var at_train := L.room == null; if a.is_empty(): L.ask("Metro", "No services from here today.", [["All right", L.close]]); return
	if token.size() > 0 and at_train and token.from.n == a.n: L.close(); board(); return
	var o := []; var seen := {a.n: true}
	for f in L.facilities("metro"):
		if f.n == "" or seen.has(f.n) or Vector2(f.p[0] - a.p[0], f.p[2] - a.p[2]).length() < 200: continue
		seen[f.n] = true; var q := route(main.hubs, L.facilities("metro"), a, f); var n: int = q.goal + 1; o.append([n, "%s · %d stop%s · ₹%d" % [f.n, n, "" if n == 1 else "s", price(n)], _buy.bind(a, f, price(n), at_train)])
	o.sort_custom(func(x, y): return x[0] < y[0]); var items := o.map(func(x): return [x[1], x[2]])
	if items.is_empty(): L.ask("Metro", "No services from here today.", [["All right", L.close]])
	else: L._list("Metro tokens", "Where to? You have ₹%d." % L.have(), items)
func _buy(a: Dictionary, b: Dictionary, n: int, at_train: bool) -> void:
	var L: Life = main.life; L.close(); if not L.pay(n, "Metro token"): return
	token = {"from": a, "to": b, "fare": n}; GameState.count("ticket"); Sfx.play("click", -10)
	if at_train or not a.has("halt"): board(); return
	L.ask("Metro counter", "One token to %s. Hold it at the gate, then walk to the platform." % b.n, [["To the platform", func(): L.go_out(a.halt + Vector3.UP * 0.1); GameState.toast.emit("Token to " + b.n, "Step in when a train stands here with open doors.")], ["A train is standing there. Run!", board]])
func board() -> void:
	if token.is_empty(): counter(); return
	var L: Life = main.life; L.close(); var q := route(main.hubs, L.facilities("metro"), token.from, token.to); ride(token.from, q.stops, q.goal, token.fare)
## The ride itself: from a station over all the next ones.
func ride(a: Dictionary, s: Array, g: int, fare: int) -> void:
	stops = s; goal = clampi(g, 0, s.size() - 1); i = 0; at_ = a; u = HOLD - 7.0; open = 1.0; _came = false; _told = false; _serve = []; _way = 0.0; token = {}
	J._begin("metro", s[goal].n, fare, 9999.0, "", true, Callable()); J.checked = true; _r = main.life.room.get_meta("metro"); _names(a.n); _doors(); main.player.teleport(main.life.room.position + Vector3(0.1, 0.05, 0.6), PI); J.staff_.position = Vector3(0, 0, -8.0); _cart(J.staff_)
func _cart(p: Interior.Person) -> void:
	var b := MeshBuilder.new(); b.box("rail", Vector3(0, 0.50, 0.52), Vector3(0.40, 0.72, 0.56), Color(0.72, 0.74, 0.77)); b.box("rail", Vector3(0, 0.89, 0.52), Vector3(0.44, 0.03, 0.60), Color(0.85, 0.86, 0.88)); b.box("signpaint", Vector3(0, 0.55, 0.805), Vector3(0.34, 0.40, 0.01), Color(0.10, 0.36, 0.52))
	for k in 6: b.lathe("gloss", Vector3(-0.13 + (k % 3) * 0.13, 0.905, 0.40 + (k / 3) * 0.13), [Vector2(0.032, 0), Vector2(0.032, 0.13), Vector2(0.012, 0.17), Vector2(0.012, 0.20)], 8, [Color(0.30, 0.62, 0.80), Color(0.85, 0.40, 0.08)][k / 3])
	b.lathe("rail", Vector3(0.02, 0.905, 0.68), [Vector2(0.08, 0), Vector2(0.09, 0.22), Vector2(0.03, 0.27), Vector2(0, 0.28)], 12, Color(0.75, 0.76, 0.78)); b.box("rail", Vector3(0, 1.0, 0.24), Vector3(0.42, 0.025, 0.025), Color(0.6, 0.6, 0.62)); for x in [-0.15, 0.15]: for z in [0.32, 0.72]: b.box("flat", Vector3(x, 0.07, z), Vector3(0.04, 0.14, 0.14), Color(0.05, 0.05, 0.05))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m)
func next() -> Dictionary: return stops[i] if i < stops.size() else {}
func halted() -> bool: return at_.size() > 0
func left() -> int: return ceili(maxf(0.0, long - u))
# --- the ride --------------------------------------------------------------------
func step(dt: float) -> void:
	var L: Life = main.life; if _r.is_empty(): return
	var v := 0.0; u += dt; var z := INF
	if halted():
		z = 0.0; var last: bool = at_.n == stops[-1].n; open = move_toward(open, 1.0 if u > 0.6 and u < HOLD - 1.6 else 0.0, dt * 1.1)
		if u > 0.7 and u - dt <= 0.7: _people(); Sfx.play("door_open", -10)
		if L.asking() and u > HOLD - 3.0 and u < HOLD - 1.7: u -= dt       # the doors wait while you talk
		if u > HOLD and last: _out(true); return
		if u >= HOLD: var d := _p(at_).distance_to(_p(next())); long = clampf(d / 15.0 + 7.0, 17.0, 32.0); at_ = {}; u = 0.0; _told = false; _settle(); J._say("Doors are closing. The next station is %s." % next().n); _board("Next: " + next().n)
	else:
		var rem := long - u; v = clampf(minf(minf(TOP, u * RATE), rem * RATE), 0.0, TOP); if u < 9.0: z = 11.0 * RATE * u * u / 2.0
		elif rem < 9.0: z = -11.0 * RATE * rem * rem / 2.0
		if u >= 9.0 and u - dt < 9.0 or rem < 9.0 and not _told: _names(next().n)
		if rem < 9.0 and not _told: _told = true; J._say("%s. Doors open on the left." % next().n + (" Last stop, everybody please get out." if next().n == stops[-1].n else "")); if i == goal: GameState.toast.emit(next().n, "This is your station.")
		if rem <= 0.0: at_ = next(); i += 1; u = 0.0; J.log_.append("station " + at_.n); _board(at_.n)
		if not _came and u > 7.0 and u < long - 6.0 and not L.asking() and _serve.is_empty(): _came = true; order("Coffee, sandwich, murukku, water! What can I give?")
	_way += v * dt; J.speed = v; J._way = _way
	for m in (L.room as RoomsMore).view: m.set_shader_parameter("way", _way)
	(_r.posts as Node3D).position.z = fposmod(_way * 11.0, 14.0) - 7.0; var pl: Node3D = _r.plat; pl.visible = absf(z) < 70.0; pl.position.z = z if pl.visible else 0.0
	for w in _r.walkers:
		var p: Interior.Person = w.p
		if w.out and p.go == Vector3.INF and w.way.is_empty(): p.visible = absf(z) < 40.0; p.position.z = w.z + (z if p.visible else 0.0)
		if p.go == Vector3.INF and not w.way.is_empty(): p.go = w.way.pop_front()
	_doors(); main.cam.cam.h_offset = sin(_way * 19.0) * 0.003 * v / TOP; main.cam.cam.v_offset = sin(_way * 27.0) * 0.004 * v / TOP; J._snd.pitch_scale = 0.75 + 0.5 * v / TOP; J._snd.volume_db = -26 + 10 * v / TOP
	if _serve.size() > 0: _serve[1] -= dt; if _serve[1] <= 0 or J.staff_.go == Vector3.INF: var q: Array = _serve[0]; _serve = []; J._sold(q)
	for q in L.room.spots: if q[1] == "metro_door": q[2] = ("Get out at %s" % at_.n if open > 0.5 else "The doors close") if halted() else "%s in %d s" % [next().n, left()]
func _doors() -> void: for k in _r.doors.size(): var d: Node3D = _r.doors[k]; d.position.z = d.get_meta("z") + (0.72 if k % 2 else -0.72) * smoothstep(0.0, 1.0, open)
func _names(n: String) -> void: for l in _r.names: l.text = n
func _board(t: String) -> void: for l in _r.leds: l.text = t
## Some get out, some come in.
func _people() -> void:
	for w in _r.walkers:
		var d := Vector3(-1.05, 0, w.door); w.out = not w.out; w.p.visible = true
		if w.out: w.z = w.door + randf_range(-1.6, 1.6); w.way = [d, Vector3(-2.2, 0, w.door), Vector3(randf_range(-4.4, -3.0), 0, w.z)]
		else: w.way = [Vector3(-2.2, 0, w.door), d, w["in"]]
## Nobody is left between the doors when they close.
func _settle() -> void:
	for w in _r.walkers: w.way = []; w.p.go = Vector3.INF; w.p.rig.speed = 0; w.p.position = Vector3(minf(w.p.position.x, -2.6), 0, w.z) if w.out else w["in"]; w.p.yaw = 0.0 if not w.out else PI / 2
## The trolley goes in front, so it stops one step before you.
func _roll() -> void: J._walk_to_me(); J.staff_.go.z = maxf(J.staff_.go.z - 0.7, -8.0)
func order(line := "Yes, please? Coffee is hot, sandwich is fresh.") -> void:
	var L: Life = main.life; if L.asking() or _serve.size() > 0: return
	_roll(); J._say(line); L.ask("Snack trolley", line, MENU.map(func(q): return ["%s · ₹%d" % [q[0], q[1]], _ask_for.bind(q)]) + [["Nothing, thank you", L.close]])
func _ask_for(q: Array) -> void:
	main.life.close(); if main.life.have() < q[1]: J._say("Next time, no problem."); return
	_serve = [q, 6.0]; _roll(); J.log_.append("ordered " + q[0])
func use(q: Array) -> bool:
	match q[1]:
		"metro_door":
			if halted() and open > 0.5: _out(false)
			else: GameState.toast.emit("It is moving" if not halted() else "Mind the doors", "Next station: %s." % next().get("n", "") if not halted() else "They close now.")
		"metro_look": var L: Life = main.life; J.log_.append("look out"); L.busy = {"ride": true, "act": "", "left": INF, "at": L.room.position + q[3][0] + Vector3.UP * 0.02, "yaw": q[3][1], "back": main.player.global_position, "back_yaw": q[3][1]}; L._hold_player(); main.cam.yaw = q[3][1] + PI; main.cam.pitch = -0.02; main.cam._want = 0.9; main.cam._height = 1.6; main.cam.snap()
		"metro_seat": J.sit(q[3]); main.cam.yaw = q[3][1] + PI + 0.75 * signf(q[3][0].x); main.cam.pitch = -0.05; main.cam._want = 1.3; main.cam._height = 1.32; main.cam.snap()
		_: return false
	return true
func seated() -> void:
	var L: Life = main.life; if L.asking(): return
	var up := "Get up" if J.sat else "Turn round"
	if halted() and open > 0.5: main.hud.say_prompt("%s%s        [E]  Get out here   [R]  Order   [F]  %s" % [at_.n, "  (your station)" if at_.n == J.to_name else "", up]); if GameInput.just("interact"): _out(false); return
	if not (halted() and open > 0.5): main.hud.say_prompt("Next: %s in %d s        [R]  Order something   [E]  Talk   [Q]  Doze till the station   [F]  %s" % [next().get("n", "-") if not halted() else at_.n, left() if not halted() else 0, up]); if GameInput.just("interact"): J.neighbour()
	if GameInput.just("dodge_right"): order()
	if GameInput.just("dodge_left") and not halted(): L._blink(); u = maxf(u, long - 9.5)
	if GameInput.just("vehicle") or GameInput.just("jump"): J.sat = false; L.busy.left = 0.0
## Out of the train, onto the platform of the station where it stands.
func _out(last: bool) -> void:
	var f := at_; var L: Life = main.life; var d := i - 1; var km: float = _p(f).distance_to(_p(stops[0])) / 1000.0; J.log_.append("out " + f.n); J.stop(); _r = {}
	if d < 0: L.go_out(); GameState.toast.emit("Changed your mind", "The token is used up."); if f.has("halt"): main.player.teleport(f.halt + Vector3.UP * 0.15, f.yaw)
	if d < 0: return
	L._ride_done(f, 0.08 + km / 30.0); if d > goal: var n := mini(5 * (d - goal), L.have()); L.pay(n, "Excess fare"); GameState.toast.emit("Excess fare ₹%d" % n, "Your token was only up to %s." % stops[goal].n)
	elif last and d == goal: GameState.toast.emit(f.n, "Last stop. The train goes to sleep.")
# --- the coach -------------------------------------------------------------------
## Builds the inside: real openings in the walls, a landscape far outside, and a platform that slides by.
static func build(R: RoomsMore, S: Vector3) -> void:
	var x := S.x / 2; var z := S.z / 2; var b := R._b; var W := Color(0.90, 0.91, 0.93); var B := Color(0.10, 0.36, 0.52); var G := Color(0.80, 0.81, 0.84); var o := {"doors": [], "names": [], "leds": [], "walkers": []}; R.spots.clear()
	for k in 4: R._lamp(Vector3(0, S.y, -6.6 + k * 4.4), 0.75, 5.0, 0.34)
	for s: float in [-1.0, 1.0]:
		for q in [[-z, -6.75], [-5.25, -0.75], [0.75, 5.25], [6.75, z]]:
			var c: float = (q[0] + q[1]) / 2; var l: float = q[1] - q[0]; b.box("paint", Vector3(s * x, 0.44, c), Vector3(0.08, 0.88, l), W, "lrt"); b.box("paint", Vector3(s * x, 2.08, c), Vector3(0.08, 0.60, l), W, "lrd"); b.box("paint", Vector3(s * (x - 0.045), 0.84, c), Vector3(0.012, 0.05, l), B, "lrtd")
			for e in ([q[0] + 0.09, q[1] - 0.09] if l < 3 else [q[0] + 0.09, c, q[1] - 0.09]): b.box("paint", Vector3(s * x, 1.33, e), Vector3(0.09, 0.92, 0.18 if e != c else 0.09), W, "lrfb")
			if l > 3:
				b.box("gloss", Vector3(s * (x - 0.27), 0.42, c), Vector3(0.44, 0.07, 3.9), B, "lrfbtd"); b.box("gloss", Vector3(s * (x - 0.075), 0.66, c), Vector3(0.05, 0.46, 3.9), B.lightened(0.1), "lrfbt"); b.box("paint", Vector3(s * (x - 0.16), 0.19, c), Vector3(0.20, 0.38, 3.7), Color(0.35, 0.36, 0.38), "lrfb"); R._solid(Vector3(s * (x - 0.25), 0.25, c), Vector3(0.42, 0.5, 3.9)); for e in [-1.98, 1.98]: b.box("rail", Vector3(s * (x - 0.48), 1.2, c + e), Vector3(0.032, 2.3, 0.032), G, "lrfb")
				for k in 7:
					var p := Vector3(s * (x - 0.29), 0, c - 1.65 + k * 0.55); if k > 0: b.box("paint", p + Vector3(0, 0.462, -0.275), Vector3(0.40, 0.008, 0.02), Color(0.75, 0.80, 0.85), "t")
					if k in [1, 4] and R._r.randf() < 0.75 or k == 6 and R._r.randf() < 0.3: R._who(p, -s * PI / 2, ["man_shirt", "woman_sari", "woman_kurta", "man_tee", "woman_elder", "man_veshti"][R._r.randi() % 6], ["scroll", "read", "look", ""][R._r.randi() % 4], 1.0)
					elif k in [2, 5]: R._spot(p + Vector3(-s * 0.55, 0, 0), "metro_seat", "Sit down", [p, -s * PI / 2])
			else: R._spot(Vector3(s * 0.75, 0, c), "metro_look", "Look out of the window", [Vector3(s * 0.72, 0, c), s * PI / 2]); b.box("rail", Vector3(s * (x - 0.09), 0.98, c), Vector3(0.03, 0.03, l - 0.3), G, "lrtd")
		b.box("rail", Vector3(s * 0.62, 2.02, 0), Vector3(0.032, 0.032, S.z - 1.0), G, "lrtd"); for k in 22: b.box("rail", Vector3(s * 0.62, 1.90, -z + 1.2 + k * 0.76), Vector3(0.012, 0.22, 0.012), Color(0.2, 0.2, 0.2), "lrfb"); b.box("gloss", Vector3(s * 0.62, 1.77, -z + 1.2 + k * 0.76), Vector3(0.02, 0.07, 0.12), Color(0.93, 0.72, 0.12), "lrfbtd")
		for d: float in DOORS:
			b.box("paint", Vector3(s * x, 2.19, d), Vector3(0.08, 0.38, 1.5), W, "lrd"); b.box("signpaint", Vector3(s * (x - 0.045), 2.17, d), Vector3(0.012, 0.22, 1.3), Color(0.96, 0.96, 0.94), "l" if s > 0 else "r")
			for e: float in [-0.375, 0.375]:
				if s > 0: _leaf(b, Vector3(s * x, 0, d + e)); continue
				var m := MeshBuilder.new(); _leaf(m, Vector3.ZERO); var n := MeshInstance3D.new(); n.mesh = m.commit(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = Vector3(s * (x + 0.015), 0, d + e); n.set_meta("z", d + e); R.add_child(n); o.doors.append(n)
			if s < 0: b.box("flat", Vector3(-x + 0.25, 0.006, d), Vector3(0.34, 0.012, 1.4), Color(0.93, 0.72, 0.10), "t"); R._spot(Vector3(-x + 0.55, 0, d), "metro_door", "Doors")
	for d in [-3.0, 3.0]: b.box("rail", Vector3(0, 1.17, d), Vector3(0.036, 2.34, 0.036), G, "lrfb")
	for e: float in [-1.0, 1.0]:
		var f := "b" if e > 0 else "f"; b.box("paint", Vector3(0, S.y / 2, e * (z - 0.13)), Vector3(S.x, S.y, 0.06), W, f); b.box("paint", Vector3(0, 1.0, e * (z - 0.165)), Vector3(0.86, 2.0, 0.02), Color(0.62, 0.65, 0.68), f + "lrt"); b.box("carglass", Vector3(0, 1.35, e * (z - 0.18)), Vector3(0.5, 0.8, 0.012), Color.WHITE, f); b.box("flat", Vector3(0, 2.17, e * (z - 0.18)), Vector3(1.7, 0.22, 0.03), Color(0.03, 0.03, 0.035), f + "lrtd")
		o.leds.append(_label(R, "", Vector3(0, 2.17, e * (z - 0.21)), PI if e > 0 else 0.0, 44, 0.0028, Color(1.0, 0.62, 0.12)))
	# outside: the town far away, posts of the line, the platform
	for s: float in [-1.0, 1.0]: R._landscape(0.0, Vector3(s * 11.0, 1.9, 0), 90, 15, s); (R.view[-1] as ShaderMaterial).set_shader_parameter("side", s * 90.0 / 19.0)
	var P := Node3D.new(); R.add_child(P); o["posts"] = P; var pm := MeshBuilder.new(); for s in [-1.0, 1.0]: pm.box("concrete", Vector3(s * 6.6, -0.35, 0), Vector3(0.25, 1.1, 58), Color(0.66, 0.65, 0.62), "lrt"); for k in 4: pm.box("paint", Vector3(s * 6.3, 2.2, -21 + k * 14.0), Vector3(0.16, 6.0, 0.20), Color(0.46, 0.50, 0.53), "lrfb"); pm.box("concrete", Vector3(s * 6.44, -0.35, -14 + k * 7.0), Vector3(0.08, 1.12, 0.3), Color(0.5, 0.49, 0.47), "lrfbt")
	_add(P, pm); var T := Node3D.new(); R.add_child(T); o["plat"] = T; var t := MeshBuilder.new(); var Y := -0.02
	t.box("paving", Vector3(-3.95, Y - 0.05, 0), Vector3(4.7, 0.10, 44), Color(0.80, 0.78, 0.74), "trfb"); t.box("flat", Vector3(-2.05, Y + 0.004, 0), Vector3(0.28, 0.008, 44), Color(0.93, 0.72, 0.10), "t"); t.box("gloss", Vector3(-6.2, 1.5, 0), Vector3(0.12, 3.2, 44), Color(0.86, 0.87, 0.86), "r"); t.box("signpaint", Vector3(-6.13, 2.25, 0), Vector3(0.03, 0.62, 44), B, "r"); t.box("tin", Vector3(-3.9, 3.15, 0), Vector3(4.8, 0.08, 44), Color(0.80, 0.82, 0.84), "drfb")
	for k in 8: var kz := -19.6 + k * 5.6; t.box("room_light", Vector3(-3.4, 3.09, kz), Vector3(0.22, 0.03, 1.8), Color(1, 0.98, 0.92), "d"); t.box("paint", Vector3(-4.9, 1.55, kz + 2.8), Vector3(0.24, 3.1, 0.24), Color(0.20, 0.32, 0.42), "lrfb"); t.box("rail", Vector3(-5.6, 0.44, kz), Vector3(0.46, 0.05, 1.9), Color(0.62, 0.64, 0.66), "lrfbtd"); t.box("rail", Vector3(-5.82, 0.74, kz), Vector3(0.04, 0.46, 1.9), Color(0.62, 0.64, 0.66), "lrfbt"); for e in [-0.8, 0.8]: t.box("rail", Vector3(-5.6, 0.2, kz + e), Vector3(0.4, 0.4, 0.05), Color(0.3, 0.3, 0.32), "lrfb")
	for k in 7: var ad: Color = [Color(0.92, 0.55, 0.12), Color(0.20, 0.50, 0.30), Color(0.60, 0.16, 0.22)][k % 3]; t.box("signpaint", Vector3(-6.12, 1.15, -16.8 + k * 5.6), Vector3(0.03, 1.1, 1.7), ad, "r"); _label(T, ["Kadalai Soap\nfor soft hands", "Vandi Tyres\nhold the road", "Read a book.\nThe town library"][k % 3], Vector3(-6.09, 1.15, -16.8 + k * 5.6), PI / 2, 60, 0.0030, Color.WHITE)
	for k in 3: var li := OmniLight3D.new(); li.position = Vector3(-3.6, 2.6, -9.0 + k * 9.0); li.light_energy = 1.3; li.omni_range = 8.5; li.light_color = Color(1, 0.97, 0.90); li.shadow_enabled = false; T.add_child(li)
	_add(T, t); for k in 5: o.names.append(_label(T, "", Vector3(-6.10, 2.25, -16.8 + k * 8.4), PI / 2, 90, 0.0050, Color.WHITE))
	for k in 5: var d: float = DOORS[k % 3]; var pl := Vector3(0.95 if k < 3 else 0.45, 0, d + (0.35 if k < 3 else 1.1)); var w := R._who(pl, -PI / 2, ["man_shirt", "woman_kurta", "man_tee", "woman_sari", "man_shirt"][k], "" if k % 2 else "scroll"); w.pace = 1.25; o.walkers.append({"p": w, "in": pl, "door": d, "out": k % 2 == 1, "z": d + 0.8 - k * 0.4, "way": []}); if k % 2 == 1: w.position = Vector3(-3.4, 0, d + 0.8 - k * 0.4); w.yaw = PI / 2
	R.set_meta("metro", o)
static func _leaf(b: MeshBuilder, c: Vector3) -> void:
	var W := Color(0.78, 0.80, 0.83); b.box("paint", c + Vector3(0, 0.46, 0), Vector3(0.05, 0.92, 0.745), W, "lrt"); b.box("paint", c + Vector3(0, 1.90, 0), Vector3(0.05, 0.20, 0.745), W, "lrd"); for e in [-0.31, 0.31]: b.box("paint", c + Vector3(0, 1.36, e), Vector3(0.05, 0.90, 0.125), W, "lrfb")
	b.box("flat", c + Vector3(0, 1.0, 0.368), Vector3(0.056, 2.0, 0.012), Color(0.1, 0.1, 0.1), "lr")
static func _add(n: Node3D, b: MeshBuilder) -> void: var m := MeshInstance3D.new(); m.mesh = b.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
static func _label(n: Node3D, t: String, p: Vector3, yaw: float, size: int, px: float, c: Color) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 700); l.font_size = size; l.pixel_size = px; l.outline_size = 0; l.modulate = c; l.double_sided = false; l.position = p; l.rotation.y = yaw; n.add_child(l); return l
