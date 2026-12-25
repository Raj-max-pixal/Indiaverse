class_name Fight extends CanvasLayer
## Fist fights that can be won and lost. Keeps the eyes on one opponent, draws back heavy blows, grabs, throws and holds down,
## thinks for whoever fights back, shows what hurts, counts the hits and teaches the keys in the first fight.
const RANGE := 1.45
const WORDS := ["DISHOOM!", "PATAAR!", "THUD!", "DHAMAAL!", "BAM!", "ADI!", "KRACK!", "POW!"]
const LESSON := [["punch", "Left mouse: punch. Three quick ones and the last one floors him."], ["heavy", "Hold the left mouse and let go: a heavy punch."], ["kick", "Right mouse: kick."], ["block", "Hold X: arms up, most of the blow is gone."], ["dodge", "Q or R: step aside when he draws back."], ["grab", "E close to him: grab. Then E throws, X holds him down, left mouse is the knee."]]
var main: Node
var foe: Npc = null                 # the one you look at
var got := {}                       # somebody in your grip: {n, t, stage: "clinch" | "pin", knees}
var hits := 0
var stats := {"won": 0, "heavy": 0, "thrown": 0, "pinned": 0, "back": 0}
var _hit_t := 0.0
var _red := 0.0
var _hp := 100.0
var _lost := 0.0
var _crowd := 0.0
var _charge := -1.0                 # seconds the button is held, -1: not pressed
var _pop: Array = []                # comic words: {text, at, t, c, r}
var _draw := Control.new()
var _edge: GradientTexture2D
var _look := 0.0
var _chair := false
var _tip := ""
var _tip_t := 0.0
func _ready() -> void:
	layer = 2; _draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _draw.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_draw); _draw.draw.connect(_paint)
	var g := Gradient.new(); g.set_color(0, Color(0.75, 0.0, 0.0, 0.0)); g.set_color(1, Color(0.62, 0.0, 0.0, 1.0)); g.add_point(0.62, Color(0.75, 0.0, 0.0, 0.0)); _edge = GradientTexture2D.new(); _edge.gradient = g; _edge.fill = GradientTexture2D.FILL_RADIAL; _edge.fill_from = Vector2(0.5, 0.5); _edge.fill_to = Vector2(1.02, 0.98); _edge.width = 192; _edge.height = 108
	main.player.fight = self; main.player.hit_something.connect(_landed); _hp = GameState.health
static func adult(n) -> bool: return not n.has_meta("child") and n.rig.scale.y > 0.85
static func ready_(n) -> bool: return is_instance_valid(n) and not n.dead and n.state == "fight"
func active() -> bool: return is_instance_valid(foe) or got.size() > 0
func clear() -> void: _drop(false); foe = null; hits = 0; _pop.clear()

# --- the opponent you look at ------------------------------------------------------------------
func _landed(t: Node3D) -> void:
	if not t is Npc: return
	hits += 1; _hit_t = 2.6; if not active() or t.state == "fight": foe = t
	_lost = 0.0; Around.mood(t, "angry")
## A hard hit: a word in the air, the camera feels it.
func hard(at: Vector3, power := 1.0) -> void:
	_pop.append({"text": WORDS[randi() % WORDS.size()], "at": at + Vector3.UP * randf_range(1.5, 1.9), "t": 0.0, "c": [Style.MARI, Color(1.0, 0.45, 0.15), Color(0.35, 0.9, 1.0), Color(1.0, 0.95, 0.85)][randi() % 4], "r": randf_range(-0.22, 0.22)}); if _pop.size() > 3: _pop.pop_front()
	main.player.cam.pitch += 0.012 * power
func _choose() -> void:
	var P: Player = main.player; var p := P.global_position; var best: Npc = null; var bd := 6.5
	for n in main.traffic.people: if ready_(n) and n.target == P: var d: float = n.global_position.distance_to(p); if d < bd: bd = d; best = n
	foe = best
func next() -> void:      # the other one, when there are more
	var P: Player = main.player; var L: Array = main.traffic.people.filter(func(n): return ready_(n) and n.target == P and n.global_position.distance_to(P.global_position) < 9.0); if L.size() < 2: return
	foe = L[(L.find(foe) + 1) % L.size()]; Sfx.play("click", -12, 1.4)
func facing() -> float: var d: Vector3 = foe.global_position - main.player.global_position; return atan2(d.x, d.z)
## Asked by the player's body every step: may I turn where I like, or do I keep looking at somebody?
func locks() -> bool: return is_instance_valid(foe) and foe.state in ["fight", "held", "down", "arrest"] and not foe.dead and not GameInput.running() and foe.global_position.distance_to(main.player.global_position) < 7.0 and main.player.arms != null and not main.player.arms.drawn()

# --- your hands -----------------------------------------------------------------------------------
## The punch button. True when this class has dealt with it.
func hand(P: Player, dt: float, free: bool) -> void:
	if got.size() > 0: _charge = -1.0; P.rig.wind = 0.0; return
	if free and GameInput.just("punch"): _charge = 0.0
	if _charge < 0: P.rig.wind = move_toward(P.rig.wind, 0.0, dt * 6); return
	if not free: _charge = -1.0; P.rig.wind = 0.0; return
	if GameInput.held("punch"): _charge += dt; P.rig.wind = clampf((_charge - 0.16) / 0.55, 0.0, 1.0); P._stance = 2.5; return
	var big := _charge > 0.42; _charge = -1.0; P._punch_hit = false; P._stance = 2.5
	if big: P._heavy = true; P.rig.punch("R", "swing" if P.rig.club else "heavy"); Sfx.play("swing", -2, 0.72); stats.heavy += 1; learn("heavy")
	else: P._heavy = false; P.rig.punch("", "swing" if P.rig.club else ["jab", "jab", "hook", "upper"][mini(P._combo, 3)]); Sfx.play("swing", -6, randf_range(0.9, 1.15)); learn("punch")
## Called by Main before the E key is looked at. True: the key belongs to the fight.
func tick() -> bool:
	var P: Player = main.player; if P.vehicle or P.rig.rag: return false
	if not is_instance_valid(foe): foe = null
	if got.size() > 0 and not is_instance_valid(got.n): got = {}
	if got.size() > 0:
		var pin: bool = got.stage == "pin"; main.hud.set_prompt(""); main.hud.say_prompt("[E]  Let go" if pin else "[E] Throw     [X] Hold down     [Left mouse] Knee"); return true
	if active() and P.arms.id == "" and (not is_instance_valid(foe) or foe.global_position.distance_to(P.global_position) > 1.7):
		_look -= get_process_delta_time(); if _look <= 0: _look = 0.25; _chair = P.loose != null and P.loose.chair(P.global_position, 1.3, false)
		if _chair:
			main.hud.set_prompt(""); main.hud.say_prompt("[E]  Pick up the chair"); if GameInput.just("interact") and P.loose.chair(P.global_position): _chair = false; Goods.give("chair"); P.arms.take("chair"); P.arms.book()["chair"] = 0
			return true
	if not ready_(foe) or not adult(foe) or foe.global_position.distance_to(P.global_position) > 1.7: return false
	main.hud.set_prompt(""); main.hud.say_prompt("[E]  Grab"); if GameInput.just("interact"): grab(foe)
	return true
func grab(n: Npc) -> void:
	if got.size() > 0 or not adult(n) or n.named != "": return
	learn("grab"); var P: Player = main.player; P.rig.play("shove", 0.45); var weak: bool = n.brain.health < 55 or n.fi.get("stun", 0.0) > 0; if not weak and n._rng.randf() < 0.30 + 0.25 * n.brain.brave: n.rig.play("shove", 0.5); P.velocity = (P.global_position - n.global_position).normalized() * 3.0; n.bark(["Hands off!", "Not so easy!", "Let go!"][randi() % 3]); return
	got = {"n": n, "t": 0.0, "stage": "clinch", "knees": 0}; n.state = "held"; n.rig.act = "held"; n.rig.stance = 0; foe = n; Sfx.play("swing", -8, 0.6)
func throw_() -> void:
	var n: Npc = got.n; var P: Player = main.player; got = {}; P.rig.play("throw", 0.8); stats.thrown += 1; hits += 1; _hit_t = 2.6
	get_tree().create_timer(0.30, false).timeout.connect(func():
		if not is_instance_valid(n) or n.dead: return
		var s := Vector3(sin(P.heading + 0.9), 0, cos(P.heading + 0.9)); n.brain.health -= 26; n.fi["down"] = int(n.fi.get("down", 0)) + 1; hard(n.global_position, 1.6); Sfx.at("hit", n.global_position, 0, 0.65); _down(n, s * 3.4 + Vector3.UP * 1.6, 3.4, P); main.traffic.event("fight", n.global_position, P, n))
func _down(n: Npc, push: Vector3, t: float, by: Node3D) -> void:
	n.fi["by"] = by; if n.brain.health <= 0: main.traffic.event("hurt", n.global_position, by, n); main.traffic.crime("knockout", by, n.global_position); t = 12.0; if by is Player: _won(n)
	n._fall(push, t)
func _won(n: Npc) -> void:
	if n.fi.get("won", false): return
	n.fi["won"] = true; stats.won += 1; GameState.count("fight_won"); if n == foe: foe = null
func _drop(push_ := true) -> void:
	if got.is_empty(): return
	var n: Npc = got.n; got = {}; var P: Player = main.player; if P.rig.act in ["clinch", "pin"]: P.rig.act = ""
	if is_instance_valid(n) and n.state == "held": n.rig.act = ""; n.rig.down = 0.0; n.state = "act"; n._start("fight", P, P.global_position); if push_: n.rig.play("shove", 0.5); P.velocity = (P.global_position - n.global_position).normalized() * 3.4
func _grip(dt: float) -> void:
	var n: Npc = got.n; var P: Player = main.player; if not is_instance_valid(n) or n.dead or n.state != "held" or P.rig.rag or P.vehicle: got = {} if not is_instance_valid(n) or n.state != "held" else got; _drop(false); return
	got.t += dt; var f := Vector3(sin(P.heading), 0, cos(P.heading)); P.velocity = Vector3.ZERO; P._stance = 1.0
	if got.stage == "clinch":
		n.global_position = n.global_position.lerp(P.global_position + f * 0.62, 1.0 - exp(-10.0 * dt)); n._heading = lerp_angle(n._heading, P.heading + PI, 1.0 - exp(-10.0 * dt)); n.rotation.y = n._heading
		if GameInput.just("punch") and not P.rig.punching() and got.knees < 3:
			got.knees += 1; P.rig.punch("R", "knee"); P._punch_hit = true; n.brain.health -= 11; n.rig.flinch(); n.rig.play("doubled", 0.6); Sfx.at("hit", n.global_position, -3, 0.75); hits += 1; _hit_t = 2.6; if n.brain.health <= 0: got = {}; _down(n, -f * -1.6, 12.0, P); return
		elif GameInput.just("interact") or GameInput.just("kick"): throw_(); return
		elif GameInput.just("stance") or GameInput.held("stance") and got.t > 0.4: got.stage = "pin"; got.t = 0.0; stats.pinned += 1; n.rig.act = "giveup"; Sfx.at("hit", n.global_position, -6, 0.6); return
		if got.t > 1.6 + 2.2 * (1.0 - n.brain.health / 100.0) + (1.0 - n.brain.brave): n.bark("Leave me!"); _drop()
	else:
		n.rig.down = move_toward(n.rig.down, 1.0, dt * 4.0); n.rig.rotation.x = -n.rig.down * PI / 2; n.rig.position.y = 0.12 * n.rig.down; n._heading = P.heading; n.rotation.y = P.heading; n.global_position = n.global_position.lerp(P.global_position + f * 1.05, 1.0 - exp(-8.0 * dt))
		if GameInput.just("interact"): _drop(false); return
		if got.t > 2.6: got = {}; P.rig.act = ""; n.bark(["Okay, okay! Enough!", "I give up!", "Sorry, brother! Let me go!"][randi() % 3]); n.state = "down"; n._t = 2.5; n.fi["quit"] = true; n.brain.opinion = maxf(-1.0, n.brain.opinion - 0.2); _won(n)

# --- every step ---------------------------------------------------------------------------------------
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	var P: Player = main.player; _hit_t -= dt; if _hit_t <= 0: hits = 0
	var h := GameState.health; if h < _hp - 0.6: _red = minf(1.0, _red + (_hp - h) * 0.035 + 0.18)
	_hp = h; _red = maxf(0.0, _red - dt * 0.9)
	if got.size() > 0: _grip(dt)
	if not is_instance_valid(foe) or foe.dead or foe.global_position.distance_to(P.global_position) > 9.0: foe = null
	elif foe.state not in ["fight", "held", "down"]: _lost += dt; if _lost > 1.6: foe = null; _lost = 0.0
	if foe == null and Engine.get_physics_frames() % 15 == 0 and not P.vehicle: _choose()
	if active():
		P._stance = maxf(P._stance, 0.4); if GameInput.just("horn") and not P.vehicle: next()
		if GameInput.held("stance"): learn("block")
		var off := angle_difference(P.cam.yaw, facing() + PI + 0.30) if is_instance_valid(foe) else 0.0; if P.cam._idle > 0.5 and absf(off) > 0.55: P.cam.yaw += signf(off) * minf(absf(off) - 0.5, dt * 1.7)      # keeps both in the picture, unless you look elsewhere yourself
		_crowd -= dt; if _crowd <= 0: _crowd = 2.4; _around(P.global_position)
	_tip_t -= dt; for q in _pop: q.t += dt
	_pop = _pop.filter(func(q): return q.t < 0.95); _draw.visible = active() or _red > 0.01 or _pop.size() > 0 or hits > 1 or GameState.health < 30; if _draw.visible: _draw.queue_redraw()
## People near a fight: some shout, some run, some film, somebody calls the police.
func _around(at: Vector3) -> void:
	for n in main.traffic.people:
		if n == foe or n.dead or n.named != "" or n.state not in ["act", "go", "commute", "task", "stand"] or n.global_position.distance_to(at) > 15.0 or n._rng.randf() > 0.6: continue
		var r: float = n._rng.randf(); var k := "film" if r < 0.12 + 0.35 * n.brain.curious else ("shout" if r < 0.45 + 0.25 * n.brain.temper else ("flee" if r > 0.55 + 0.4 * n.brain.brave else ("call_police" if r > 0.80 else "watch")))
		if k == "arrest" or n.brain.job == "police": k = "shout"
		n._start(k, main.player, at, foe); stats[k] = int(stats.get(k, 0)) + 1
		if k in ["shout", "watch"] and n._rng.randf() < 0.6: n.bark(["Stop it, both of you!", "Hit him! Hit him!", "Aiyo, somebody separate them!", "Fight! Fight!", "Leave it, brothers!", "Call his mother!"][n._rng.randi() % 6])

# --- whoever fights back ----------------------------------------------------------------------------
## The head of a fighter: comes close, circles, draws back, strikes, blocks, steps aside. Gives the speed to walk with. fi is its memory.
static func think(n: Npc, dt: float, q: Vector3, L: float) -> float:
	var F := n.fi; var r := n.rig; var t := n.target; var P := t as Player; var rng := n._rng; F["cd"] = float(F.get("cd", 0.4)) - dt; F["stun"] = maxf(0.0, float(F.get("stun", 0.0)) - dt); var skill: float = clampf(0.35 + 0.5 * n.brain.brave + (0.15 if n.brain.job in ["goon", "police"] else 0.0), 0.2, 1.0)
	if F.get("side", 0.0) != 0.0:      # a step out of the way
		F["st"] = float(F.get("st", 0.0)) - dt; if F.st <= 0: F["side"] = 0.0
		else: n._shift(q.normalized().cross(Vector3.UP) * float(F.side) * 3.4 * dt - q.normalized() * 0.8 * dt)
	if F.stun > 0: return -0.7 if F.stun > 0.25 else 0.0
	if F.has("blow"):      # the arm is on its way: it lands when the fist is out, on whoever is still there
		var b: Dictionary = F.blow; b.t -= dt
		if b.get("wind", 0.0) > 0:
			b.wind -= dt; r.wind = minf(1.0, r.wind + dt * 2.6); if b.wind <= 0: r.punch("R", "swing" if r.club else "heavy"); Sfx.at("swing", n.global_position, -4, 0.7); b.t = 0.16
		elif b.t <= 0: F.erase("blow"); _strike(n, t, b, L)
		return 0.8 if L > 1.0 else 0.0
	if L > RANGE:
		var busy := 0; if P: for o in n.mgr.people: if o != n and o.state == "fight" and o.target == P and o.fi.get("near", false): busy += 1
		F["near"] = L < 2.2 or busy < 2; if busy >= 2 and L < 3.2: n._shift(q.normalized().cross(Vector3.UP) * (0.9 if n.brain.id % 2 else -0.9) * dt); return 0.0 if L > 2.4 else -0.8      # two at a time, the others wait around you
		return 4.6 if L > 3.2 else 1.9
	F["near"] = true
	var act: float = P.rig._punch if P else (t.rig._punch if t is Npc else -1.0); var k: float = P.rig._kick if P else -1.0; var w: float = P.rig.wind if P else 0.0
	if (act >= 0 and act < 0.12 or k >= 0 and k < 0.10 or w > 0.7) and not F.get("saw", false):      # sees it coming, now and then
		F["saw"] = true; var z := rng.randf(); if z < skill * 0.30: r.guard = 1.0; F["block"] = 0.45
		elif z < skill * 0.45: F["side"] = 1.0 if rng.randf() < 0.5 else -1.0; F["st"] = 0.24
	elif act < 0 and k < 0 and w < 0.1: F["saw"] = false
	if F.get("block", 0.0) > 0: F.block -= dt; r.guard = 1.0; return 0.0
	if F.cd <= 0:
		var z := rng.randf(); F.cd = rng.randf_range(0.75, 1.5) * lerpf(1.35, 0.85, skill); if int(F.get("run", 0)) > 0: F.run = int(F.run) - 1; F.cd = 0.42
		if z < 0.16: F["blow"] = {"t": 9.0, "wind": 0.55, "dmg": 15.0, "k": "heavy"}
		elif z < 0.38: r.kick(); F["blow"] = {"t": 0.19, "dmg": 9.0, "k": "kick"}; Sfx.at("swing", n.global_position, -8, 0.8)
		else: r.punch("", ["jab", "jab", "hook", "upper"][rng.randi() % 4]); F["blow"] = {"t": 0.12, "dmg": 6.0, "k": "jab"}; Sfx.at("swing", n.global_position, -8, 1.0); if rng.randf() < 0.35 * skill and int(F.get("run", 0)) == 0: F["run"] = 2; F.cd = 0.42
	return 0.0 if L < 1.15 else 0.9
static func _strike(n: Npc, t: Node3D, b: Dictionary, L: float) -> void:
	if not is_instance_valid(t): return
	var P := t as Player; var d := (t.global_position - n.global_position) * Vector3(1, 0, 1); if d.length() > RANGE + 0.25 or d.normalized().dot(Vector3(sin(n._heading), 0, cos(n._heading))) < 0.35: return      # thin air
	var F: Fight = n.mgr.get_parent().fight; F.stats.back += 1
	if P:
		if P._dodge > 0: F.learn("dodge"); F._say("Dodged!"); return
		n.mgr.get_parent().force.hit_by(n); var dmg: float = (float(b.dmg) + 5.0 * n.brain.brave) * (0.6 if n.brain.job == "goon" else 1.0); var up: bool = P.rig.guard > 0.6; P._hurt = minf(P._hurt, 4.3); P.damage_quick(dmg, n.global_position)
		if up: F._say("Blocked!")
		else: Sfx.at("hit", P.global_position, -3, 0.9); P.rig.play({"kick": "doubled", "heavy": "stagger"}.get(b.k, "reel"), 0.55 if b.k != "heavy" else 0.75); if b.k == "heavy": F.hard(P.global_position); P.velocity += d.normalized() * 2.5
	elif t.has_method("on_punched"): t.on_punched(n, 1.5 if b.k == "heavy" else 1.0, b.k == "heavy")

# --- the lesson and the picture ----------------------------------------------------------------------
func learn(k: String) -> void:
	var L: Array = GameState.more.get("fight_known", []); if k in L or not active() and k != "punch": return
	L.append(k); GameState.more["fight_known"] = L
func lesson() -> String:
	var L: Array = GameState.more.get("fight_known", []); for q in LESSON: if not q[0] in L: return q[1]
	return ""
func _say(t: String) -> void: _tip = t; _tip_t = 0.8
func _word(f: Font, at: Vector2, t: String, s: int, c: Color, r := 0.0) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x; _draw.draw_set_transform(at, r, Vector2.ONE); _draw.draw_string_outline(f, Vector2(-w / 2, s * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, maxi(6, s / 5), Color(0.05, 0.02, 0.05, c.a)); _draw.draw_string(f, Vector2(-w / 2, s * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c); _draw.draw_set_transform(Vector2.ZERO)
func _paint() -> void:
	var S := _draw.size; var low := clampf((32.0 - GameState.health) / 32.0, 0.0, 1.0); var a := clampf(_red + low * (0.45 + 0.20 * sin(Time.get_ticks_msec() * 0.006)), 0.0, 0.95); if a > 0.01: _draw.draw_texture_rect(_edge, Rect2(Vector2.ZERO, S), false, Color(1, 1, 1, a))
	var cam := get_viewport().get_camera_3d(); var f := Style.font(true, 900); if cam == null: return
	for q in _pop:
		if cam.is_position_behind(q.at): continue
		var u: float = q.t / 0.95; var z := lerpf(1.7, 1.0, smoothstep(0.0, 0.14, u)); _word(f, cam.unproject_position(q.at) + Vector2(0, -34 * u), q.text, int(46 * z), Color(q.c, 1.0 - smoothstep(0.65, 1.0, u)), q.r)
	if hits > 1: _word(f, Vector2(S.x * 0.82, S.y * 0.40), "%d hits" % hits, 40 + mini(hits, 10), Color(Style.MARI, clampf(_hit_t, 0, 1)), -0.06)
	if _tip_t > 0: _word(f, Vector2(S.x * 0.5, S.y * 0.36), _tip, 30, Color(Style.CREAM, clampf(_tip_t * 3, 0, 1)))
	if is_instance_valid(foe) and foe.state in ["fight", "held", "down"]:
		var at := foe.global_position + Vector3.UP * 2.05; if not cam.is_position_behind(at): var p := cam.unproject_position(at); var k := clampf(foe.brain.health / 100.0, 0, 1); _draw.draw_rect(Rect2(p + Vector2(-38, -4), Vector2(76, 8)), Color(0, 0, 0, 0.55)); _draw.draw_rect(Rect2(p + Vector2(-36, -2), Vector2(72 * k, 4)), Style.VERM.lerp(Style.MARI, k))
		var t := lesson(); if t != "": var w := minf(S.x * 0.6, 760); var r := Rect2(S.x / 2 - w / 2, S.y - 168, w, 44); _draw.draw_rect(r, Color(Style.INK, 0.82)); var g := Style.font(false, 700); _draw.draw_string(g, r.position + Vector2(0, 29), t, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Style.CREAM)
