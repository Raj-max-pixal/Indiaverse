class_name Customs extends Node3D
## What a state is known for, each at home where it belongs: bull taming in Tamil Nadu (the bull is held at the hump for three jumps, never hit, and walks home with a garland),
## snake boats in Kerala, kites in the north, kabaddi in between. And two things of every day: the share auto, and one day as traffic police.
const OF := {"Tamil Nadu": "bull", "Puducherry": "bull", "Kerala": "boats", "Uttar Pradesh": "kites", "Rajasthan": "kites", "Delhi": "kites"}
const NAME := {"bull": "Jallikattu ground", "boats": "Snake boat race", "kites": "Kite ground", "kabaddi": "Kabaddi ground"}
const KITE := [Color(0.90, 0.12, 0.16), Color(0.98, 0.74, 0.06), Color(0.10, 0.45, 0.80), Color(0.12, 0.60, 0.28), Color(0.85, 0.25, 0.62), Color(0.96, 0.46, 0.05)]
## Who rides along: [look, name, what they say, your answers and what comes back]
const RIDERS := [
	["woman_sari", "Flower seller", "Forty garlands before seven. If one bride changes her mind, I eat jasmine for lunch.", [["Are they heavy?", "Only the bill is heavy."], ["May I buy one?", "Take it. You asked nicely, that is rare in an auto."]]],
	["man_formal", "Clerk", "Move a little. My file has been to four offices, it has seen more than I have.", [["What is in the file?", "Nobody knows. That is why it keeps moving."], ["Four offices? Only four?", "Ha! You also have a file."]]],
	["man_tee", "Student", "The exam started ten minutes ago. Driver, brother, fly!", [["What subject?", "Time management."], ["All the best!", "Say it to the driver."]]],
	["woman_elder", "Grandmother", "In my time this road was a pond. We came by bullock cart, and it was faster than this.", [["What did you do here?", "Swam. And fell in love, but don't tell the driver."], ["Shall I hold your bag?", "Hold it well. There is a hen in it."]]],
	["man_veshti", "Temple cook", "Two hundred laddus today. I am not allowed to taste them. Look at my face.", [["Not one?", "Officially, not one."], ["What is the secret?", "Ghee. Then more ghee, then prayer."]]],
	["woman_kurta", "Nurse", "Night duty finished, and three babies were born. All shouting louder than this auto.", [["Congratulations!", "Tell their fathers. One fainted."], ["Sleep well", "In this auto? I have done it before."]]],
	["man_shirt", "Musician", "Careful, that is not a coffin, it is a thavil. People always ask.", [["Play something!", "Dhom ta ka... Sorry, uncle, was that your knee?"], ["Where do you play?", "Weddings, funerals, elections. Same songs, other speed."]]],
	["man_tee", "Night baker", "You go home, I go to work. Your breakfast is born at two in the night.", [["What do you bake?", "Bun, bun, bun, and one cake with a name on it."], ["Are you not tired?", "The oven keeps me awake. And the rats."]]]]
var main: Node
var what := ""
var ground: Node3D = null               # the custom of this place
var kites: Array = []                   # [node, string, where it hangs, phase, falling]
var boats: Array = []                   # [node, rowers, how far]
var duty := {}                          # the day as traffic police
var ride: Errand = null
var _fellows: Array[CharacterRig] = []
var _talk: Array = []
var _next_talk := 6.0
var _to := {}
var _bull: Animal = null
var _holder: Interior.Person = null
var _raid: Interior.Person = null
var _t := 0.0
var _row := 0.0                         # the player's stroke in the boat race
var _way := [Vector3.ZERO, Vector3.ZERO]
var _post: Node3D = null
static func of(state: String) -> String: return OF.get(state, "kabaddi")
static func book() -> Dictionary: return GameState.more.get_or_add("customs", {})

func arrive() -> void:
	stop(); if ground: ground.queue_free(); ground = null
	if _post: _post.queue_free(); _post = null
	kites = []; boats = []; _bull = null; _holder = null; _raid = null; what = ""; if World.P == null or World.P.head.kind in ["ruins", "island"]: return
	what = of(World.P.head.state); _posting(); if what == "boats": if _lay_water(): return
	if what == "boats": what = "kabaddi"
	var s: Fair.Site = main.fair.site("custom"); if s == null: what = ""; return
	ground = Node3D.new(); s.add_child(ground); call("_make_" + what, s)
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	_t += dt; if ride != null: _riding(dt)
	if duty.size() > 0: _directing(dt)
	if ground == null or main.life.room or not ground.is_inside_tree(): return
	var p: Vector3 = main.player.global_position; if boats.size() > 0: _race(dt); return
	if ground.global_position.distance_to(p) > 130: return
	if what == "kites": _fly(dt)
	elif what == "bull": _run(dt)
	elif what == "kabaddi": _raiding()
func stop() -> void:
	if duty.size() > 0: _duty_over(false)
	if ride != null: _get_down(false)
func tick() -> bool:
	if duty.size() > 0:
		main.hud.set_prompt(""); main.hud.say_prompt("[E]  Turn and wave the other street through        [F]  Give back the whistle"); if GameInput.just("vehicle"): _duty_over(false)
		elif GameInput.just("interact"): duty.side = 1 - int(duty.side); duty.turns += 1; Sfx.play("whistle", -8); _wave()
		return true
	if ride != null and not main.life.asking():
		main.hud.set_prompt(""); main.hud.say_prompt("[E]  Doze until we are there        [F]  Get down here"); if GameInput.just("vehicle"): _get_down(false)
		elif GameInput.just("interact"): _get_down(true)
		return true
	return false

# --- kabaddi ------------------------------------------------------------------------------------------------------
func _make_kabaddi(s: Fair.Site) -> void:
	var F: Fair = main.fair; var b := MeshBuilder.new(); var y: float = F._y(s, 0, 0); b.box("flat", Vector3(0, y + 0.02, 0), Vector3(8.2, 0.05, 11.2), Color(0.55, 0.30, 0.16), "fblrt"); for z in [-5.5, -2.6, 0.0, 2.6, 5.5]: b.box("flat", Vector3(0, y + 0.05, z), Vector3(8.0, 0.01, 0.07), Color.WHITE, "t")
	for x in [-4.0, 4.0]: b.box("flat", Vector3(x, y + 0.05, 0), Vector3(0.07, 0.01, 11.0), Color.WHITE, "t")
	F._mesh(s, b); F._sign(s, NAME.kabaddi, 0, 8.0, 0, 3.2); var red := {"top": Color(0.72, 0.08, 0.10), "bottom": Color(0.10, 0.10, 0.12)}; var blue := {"top": Color(0.06, 0.22, 0.58), "bottom": Color(0.10, 0.10, 0.12)}
	for i in 5: var q := F._man(s, (i - 2) * 1.15, -3.6 - 0.5 * absf(i - 2), 0, "man_tee", ["ready", "halt"][i % 2], 0, blue); q.position.y += 0.05
	_raid = F._man(s, 0, 1.2, PI, "man_tee", "ready", 0, red); _raid.pace = 2.6; for i in 3: F._man(s, (i - 1) * 1.4, 4.6, PI, "man_tee", ["clap", "akimbo", "stretch"][i], 0, red)
	for i in 4: F._man(s, 5.6, -3 + i * 2.0, -PI / 2, "", ["clap", "shout", "watch", "film"][i])
	F._voice(s, _raid, "Kabaddi kabaddi kabaddi kabaddi!|Touch the line, touch the line!|Hold the ankle, not the shirt!"); F._spot(s, -5.2, 3.4, "Raid for the red side", func(): _play("kabaddi", 160), [6, 21])
func _raiding() -> void:
	if _raid.go != Vector3.INF: return
	var home: bool = _raid.position.z > 0.5; _raid.go = Vector3(sin(_t * 1.7) * 2.4, _raid.position.y, -2.3) if home else Vector3(sin(_t) * 1.5, _raid.position.y, 1.4)
func _play(k: String, prize: int) -> void:
	main.play.begin(k, [], _played.bind(k, prize))
func _played(sh: float, k: String, prize: int) -> void:
	var won := sh >= 0.6; var first: bool = won and int(book().get(k, -1)) != GameState.day; GameState.count("custom"); if first: book()[k] = GameState.day; GameState.coins += prize; Deeds.add(2)
	Sfx.play("cheer" if won else "fail", -8); GameState.toast.emit({"kabaddi": "Three touched, and home again" if won else "They hold your ankle", "kites": "The sky is yours" if won else "Your string is cut", "bull": "Three jumps, and you are still there" if won else "The bull is faster"}[k] + (" · ₹%d" % prize if first else ""), {"kabaddi": "The breath decides, not the arms.", "kites": "Children run after the falling kites.", "bull": "It walks home with a garland, and gets the first banana."}[k])

# --- kites --------------------------------------------------------------------------------------------------------
func _make_kites(s: Fair.Site) -> void:
	var F: Fair = main.fair; F._sign(s, NAME.kites, 0, 8.6, 0, 3.0)
	for i in 6:
		var a := i * TAU / 6 + 0.3; var x := cos(a) * 5.5; var z := sin(a) * 5.5; var g := F._man(s, x, z, -a - PI / 2, "", "lookup"); g.player = null; var b := MeshBuilder.new(); var c: Color = KITE[i]; var d: Color = KITE[(i + 2) % 6]
		b.quad("cloth", Vector3(0, -0.5, 0), Vector3(0.45, 0.05, 0), Vector3(0, 0.5, 0), Vector3(-0.45, 0.05, 0), c); b.quad("cloth", Vector3(0, -0.5, -0.004), Vector3(-0.45, 0.05, -0.004), Vector3(0, 0.5, -0.004), Vector3(0.45, 0.05, -0.004), c); b.quad("cloth", Vector3(-0.11, -0.1, 0.006), Vector3(0.11, -0.1, 0.006), Vector3(0.11, 0.14, 0.006), Vector3(-0.11, 0.14, 0.006), d)
		b.quad("cloth", Vector3(-0.10, -0.80, 0), Vector3(0.10, -0.80, 0), Vector3(0, -0.46, 0), Vector3(0, -0.46, 0), d); b.quad("cloth", Vector3(0.10, -0.80, 0), Vector3(-0.10, -0.80, 0), Vector3(0, -0.46, 0), Vector3(0, -0.46, 0), d)
		var k := MeshInstance3D.new(); k.mesh = b.commit(); k.scale = Vector3.ONE * 1.5; ground.add_child(k); var l := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.012, 0.012, 1); l.mesh = bx; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.95, 0.95, 0.92); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; l.material_override = m; l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ground.add_child(l); kites.append([k, l, Vector3(x * 0.96, g.position.y + 1.3, z * 0.96), i * 1.7, 0.0])
	F._voice(s, s.folk[0], "Pull! Pull now! Let it go, let it go!|Woh kaata! It is cut!|The wind comes from the mango tree."); F._spot(s, 0, 0.5, "Fly a kite against the others", func(): _play("kites", 140), [6, 19])
func _fly(dt: float) -> void:
	for i in kites.size():
		var q: Array = kites[i]; var k: MeshInstance3D = q[0]; var hand: Vector3 = q[2]; var w := _t * 0.6 + float(q[3]); var up := hand + Vector3(9.0 + 3.5 * sin(w) + i * 0.8, 19.0 + 2.6 * sin(w * 1.7) + i * 1.4, 7.0 + 4.0 * cos(w * 0.8))
		if main.play.on and main.play.id == "kites" and main.play.got > i and q[4] == 0.0: q[4] = 0.01
		if q[4] > 0.0: q[4] += dt; up += Vector3(q[4] * 1.6, -q[4] * 1.5, sin(q[4] * 3.0) * 1.2); if q[4] > 14.0 or up.y < hand.y - 1.0: q[4] = 0.0
		k.position = up; k.rotation = Vector3(-0.5 + 0.2 * sin(w * 2.1), PI + 0.5 * sin(w) , 0.5 * sin(w * 1.3) + float(q[4]) * 0.9); q[1].visible = q[4] == 0.0
		if q[1].visible: var d := up - hand; q[1].position = (up + hand) / 2; q[1].basis = Basis.looking_at(d.normalized(), Vector3.RIGHT).scaled_local(Vector3(1, 1, d.length()))

# --- the bull -----------------------------------------------------------------------------------------------------
func _make_bull(s: Fair.Site) -> void:
	var F: Fair = main.fair; var b := MeshBuilder.new(); var c := Color(0.52, 0.38, 0.22); for x in [-2.2, 2.2]: for i in 8: var z := -7.5 + i * 2.1; var y := F._y(s, x, z); b.box("wood", Vector3(x, y + 0.75, z), Vector3(0.12, 1.5, 0.12), c, "fblrt"); for h in [0.45, 0.85, 1.25]: if i < 7: b.box("wood", Vector3(x, y + h, z + 1.05), Vector3(0.07, 0.09, 2.1), c.lightened(0.1), "fblrtd")
	for x in [-1.1, 1.1]: b.box("wood", Vector3(x, F._y(s, x, -8.2) + 1.3, -8.2), Vector3(0.24, 2.6, 0.24), c.darkened(0.2), "fblrt")
	b.box("signpaint", Vector3(0, F._y(s, 0, -8.2) + 2.75, -8.2), Vector3(3.0, 0.5, 0.12), Color(0.70, 0.10, 0.10), "fblrtd"); for i in 16: b.lathe("cloth", Vector3(-1.4 + i * 0.187, F._y(s, 0, -8.2) + 2.38 - 0.14 * absf(sin(i * 0.6)), -8.12), [Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0, 0.09)], 6, KITE[i % 2 * 4 + 1 - i % 2])
	b.box("straw", Vector3(0, F._y(s, 0, 0) + 0.03, 0), Vector3(4.2, 0.06, 15.0), Color(0.62, 0.52, 0.32), "t"); F._mesh(s, b); F._sign(s, NAME.bull, 0, 8.8, 0, 3.0)
	_bull = Animal.make("cow", 3); _bull.scale = Vector3.ONE * 1.12; _bull.position = Vector3(0, F._y(s, 0, -7), -7); ground.add_child(_bull); var g := MeshBuilder.new(); for i in 12: var a := i * TAU / 12; g.lathe("cloth", Vector3(cos(a) * 0.30, 1.12 + sin(a) * 0.32, 0.72 - 0.10 * sin(a)), [Vector2(0, 0), Vector2(0.055, 0.03), Vector2(0, 0.09)], 6, KITE[1] if i % 2 else KITE[5])
	var gm := MeshInstance3D.new(); gm.mesh = g.commit(); _bull.add_child(gm); _holder = F._man(s, 1.0, -3, PI, "man_tee", "ready", 0, {"top": Color(0.95, 0.80, 0.10)}); _holder.player = null
	for i in 8: var q := F._man(s, 3.1 if i % 2 else -3.1, -5.5 + int(i / 2) * 3.2, -PI / 2 if i % 2 else PI / 2, "", ["clap", "shout", "film", "wave"][i % 4]); if i == 0: F._voice(s, q, "Hold the hump, only the hump!|Nobody touches the tail! Nobody!|He is not angry, he is proud.")
	F._spot(s, 0, 6.4, "Hold on to the bull for three jumps", func(): _play("bull", 260), [6, 18]); F._spot(s, -3.4, 7.4, "Feed the bull a banana", func(): GameState.toast.emit("It licks your hand", "Then your shirt. Then your ticket."); Deeds.add(1) if int(book().get("fed", -1)) != GameState.day else null; book()["fed"] = GameState.day)
func _run(dt: float) -> void:      # out of the gate with leaps, a hold of three jumps, then quietly back: 16 seconds
	var F: Fair = main.fair; var s: Fair.Site = main.fair.site("custom"); var u := fmod(_t, 16.0); var z := lerpf(-7.0, 6.0, clampf(u / 5.0, 0, 1)) if u < 7.0 else lerpf(6.0, -7.0, clampf((u - 7.0) / 8.0, 0, 1)); var hop := absf(sin(u * 4.2)) * 0.42 if u > 0.4 and u < 5.0 else 0.0
	_bull.speed = 3.4 if u < 5.0 else (0.0 if u < 7.0 else 1.6); _bull.position = Vector3(0.3 * sin(u * 1.3), F._y(s, 0, z) + hop, z); _bull.rotation = Vector3(-0.18 * cos(u * 4.2) if hop > 0 else 0.0, lerp_angle(_bull.rotation.y, 0.0 if u < 7.0 else PI, 1 - exp(-4 * dt)), 0); _bull.animate(dt)
	var on := u > 1.6 and u < 5.0; var h := Vector3(0.62, 0, z - 0.1) if on else Vector3(1.2, 0, 1.0); h.y = F._y(s, h.x, h.z) + hop * 0.8; _holder.go = Vector3.INF; _holder.position = _holder.position.lerp(h, 1 - exp(-(9.0 if on else 1.6) * dt)); _holder.yaw = -0.35 if on else PI; _holder.act = "hang" if on else "akimbo"

# --- snake boats --------------------------------------------------------------------------------------------------
## A straight of 90 metres of real water near the start.
func _lay_water() -> bool:
	var P := World.P; var c: Vector3 = main.spawn_point(); var wet := func(q: Vector3) -> bool: return Sea.height(q) > P.height(q.x, q.z) + 0.5 and not P.on_road(q, 3.0, 0, true)
	for r in range(60, 1000, 45):
		for i in 14:
			var a := i * TAU / 14 + r; var m := c + Vector3(cos(a), 0, sin(a)) * r; if maxf(absf(m.x), absf(m.z)) > P.R - 70 or not wet.call(m): continue
			for k in 6:
				var d := Vector3(cos(k * PI / 6), 0, sin(k * PI / 6)); var n := d.cross(Vector3.UP); var ok := true
				for j in 13: for w in [-5.0, 0.0, 5.0]: if ok and not wet.call(m + d * (j - 6) * 7.5 + n * w): ok = false
				if not ok: continue
				var bank := Vector3.INF; for j in range(6, 160, 3):
					for sd in [-1, 1]: var q: Vector3 = m + n * (j * sd); if bank == Vector3.INF and Sea.height(q) < P.height(q.x, q.z) - 0.25: bank = q
				if bank == Vector3.INF: continue
				ground = Node3D.new(); add_child(ground); _way = [m - d * 42, m + d * 42]; for j in 2: _boat(j, n * (2.6 if j else -2.6))
				var sp := Fair.Spot.new(); sp.label = "Row in the snake boat"; sp.hours = [6, 19]; sp.f = _join; ground.add_child(sp); sp.global_position = Vector3(bank.x, P.height(bank.x, bank.z), bank.z); ground.set_meta("bank", sp.global_position); ground.set_meta("spot", sp); return true
	return false
func _boat(j: int, off: Vector3) -> void:
	var n := Node3D.new(); ground.add_child(n); var b := MeshBuilder.new(); var c := Color(0.20, 0.11, 0.06); var L := 16.0
	for i in 16:      # a long hull, the stern rising like a cobra's hood
		var f := func(k: int) -> Array: var u := k / 16.0; var w := 0.62 * pow(sin(PI * clampf(u * 0.92 + 0.04, 0, 1)), 0.5); var up := pow(maxf(0, (0.22 - u) / 0.22), 2.0) * 2.3 + pow(maxf(0, (u - 0.9) / 0.1), 2.0) * 0.5; return [Vector3(w, up, (u - 0.5) * L), w]
		var p: Array = f.call(i); var q: Array = f.call(i + 1); var z0: float = p[0].z; var z1: float = q[0].z; var y0: float = p[0].y; var y1: float = q[0].y
		for sd in [-1.0, 1.0]:
			var A := Vector3(sd * p[1], y0 + 0.42, z0); var B := Vector3(sd * q[1], y1 + 0.42, z1); var C := Vector3(sd * q[1] * 0.45, y1 - 0.12, z1); var D := Vector3(sd * p[1] * 0.45, y0 - 0.12, z0)
			if sd > 0: b.quad("wood", A, B, C, D, c); b.quad("wood", D, C, B, A, c.lightened(0.12)) 
			else: b.quad("wood", D, C, B, A, c); b.quad("wood", A, B, C, D, c.lightened(0.12))
		b.quad("wood", Vector3(-p[1] * 0.8, y0 + 0.10, z0), Vector3(-q[1] * 0.8, y1 + 0.10, z1), Vector3(q[1] * 0.8, y1 + 0.10, z1), Vector3(p[1] * 0.8, y0 + 0.10, z0), c.lightened(0.18))
	b.lathe("gold", Vector3(0, 2.6, -L / 2 + 0.1), [Vector2(0, 0), Vector2(0.10, 0.06), Vector2(0.07, 0.20), Vector2(0, 0.34)], 9, Color(1, 0.8, 0.3)); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 260; n.add_child(m); var R := []
	for i in 9:
		var last := i == 8; var g := CharacterRig.make("man_veshti", {"skin": Npc.SKINS[(i + j) % 4], "top": Color(0.95, 0.94, 0.90), "bottom": KITE[2] if j else KITE[0]}); n.add_child(g); g.position = Vector3(0.0 if last else (0.24 if i % 2 else -0.24), 0.16 if not last else 1.0, 5.0 - i * 1.25 if not last else -6.0); g.sit = 0.0 if last else 1.0; g.act = "shout" if last else "hands"; g.until(140); var o: MeshInstance3D = null
		if not last: g.position.y -= 0.30; var ob := MeshBuilder.new(); ob.lathe("wood", Vector3(0, -0.75, 0), [Vector2(0.02, 0), Vector2(0.10, 0.10), Vector2(0.09, 0.42), Vector2(0.018, 0.55), Vector2(0.018, 1.5)], 7, Color(0.70, 0.52, 0.28)); o = MeshInstance3D.new(); o.mesh = ob.commit(); n.add_child(o); o.position = g.position + Vector3(0.55 if i % 2 else -0.55, 0.85, 0.35)
		R.append([g, o])
	n.set_meta("off", off); boats.append([n, R, 0.0])
func _race(dt: float) -> void:
	var p: Vector3 = main.player.global_position; var d: Vector3 = _way[1] - _way[0]; var L := d.length(); var f := d / L; if p.distance_to(_way[0] + d / 2) > 240: return
	var mine: bool = main.play.on and main.play.id == "row"; _row = move_toward(_row, 0.0, dt * 0.35)
	for j in 2:
		var q: Array = boats[j]; var n: Node3D = q[0]; var v := 3.1 + 0.4 * sin(_t * 0.5 + j * 2.0); if mine: v = (2.2 + 2.2 * _row) if j == 0 else 3.3
		if mine: q[2] = minf(float(q[2]) + v * dt, L)
		else: q[2] = fmod(float(q[2]) + v * dt * 0.6, L * 2.0)
		var s: float = q[2] if q[2] <= L else 2 * L - q[2]; var at: Vector3 = _way[0] + f * s + n.get_meta("off"); at.y = Sea.height(at) + 0.02; n.global_position = at; n.rotation = Vector3(0.012 * sin(_t * 5), atan2(f.x, f.z) if q[2] <= L else atan2(-f.x, -f.z), 0.02 * sin(_t * 1.3 + j)); var st := _t * (4.2 if mine else 2.6) + j
		if at.distance_to(p) < 120: for r in q[1]: r[0].speed = 0; r[0].animate(dt); if r[1]: r[1].rotation = Vector3(0.75 * sin(st), 0, 0.18 if r[1].position.x > 0 else -0.18); r[0].rotation.x = 0.16 + 0.16 * sin(st)
func _join() -> void:
	for q in boats: q[2] = 0.0
	_row = 0.4; var was: Vector3 = main.player.global_position; main.play.begin("row", [], func(sh: float): _landed(sh, was))
	if main.play.on: main.life.busy["boat"] = true; _seat(boats[0][0])
func _seat(n: Node3D) -> void: main.player.global_position = n.to_global(Vector3(0, 0.0, -4.6)); main.life.busy["at"] = main.player.global_position; main.life.busy["yaw"] = n.global_rotation.y; main.life.busy["sit"] = 1.0
func _landed(sh: float, was: Vector3) -> void:
	main.player.teleport(was + Vector3.UP * 0.1, main.player.heading); var won := sh >= 0.65; GameState.count("custom"); var first := won and int(book().get("boats", -1)) != GameState.day; if first: book()["boats"] = GameState.day; GameState.coins += 300; Deeds.add(2)
	Sfx.play("cheer" if won else "fail", -7); GameState.toast.emit(("Half a length in front" if won else "Second, and wet") + (" · ₹300" if first else ""), "Thi thi thara! The whole bank sings with you." if won else "The oar must fall with the song, not after it.")
## Called by Play after every stroke.
func stroke(ok: bool) -> void: _row = clampf(_row + (0.45 if ok else -0.25), 0, 1.4)

# --- share auto ---------------------------------------------------------------------------------------------------
func share_menu() -> void:
	var L: Life = main.life; var p: Vector3 = main.player.global_position; var o := []; var seen := {}; var night := GameState.hour >= 21.5 or GameState.hour < 5.0
	for t in ["home", "rail", "bus", "hospital", "mall", "market", "food", "cinema", "college"]:
		var f: Dictionary = L.nearest(t, p); if t == "home": for h in L.homes(): if L.is_mine(h): f = h
		if f.is_empty() or seen.has(Life.title(f)): continue
		var d := Vector2(f.p[0] - p.x, f.p[2] - p.z).length(); if d > 160 and d < 1500: seen[Life.title(f)] = true; o.append(["%s · %d m · ₹%d" % ["Home" if t == "home" else Life.title(f), int(d), 15 if night else 10], share.bind(f, 15 if night else 10)])
	if o.is_empty(): GameState.toast.emit("Nobody goes far from here", "Walk a little, the share autos stand at the big road."); return
	L._list("Night auto" if night else "Share auto", "\"%s\" There is place for one more. There always is." % ("Last trip! Last trip for sure!" if night else "Vaanga, vaanga! Two more and we go!"), o)
func share(f: Dictionary, fare: int) -> bool:
	var L: Life = main.life; L.close(); if ride != null or not L.pay(fare, "Share auto"): return false
	var P: Player = main.player; var to: Array[Vector3] = [World.P.roadside(Life.front(f, 1.6), 0.6)]; ride = Errand.make(main, "auto", Color(0.95, 0.72, 0.05), P.global_position, to); ride.top = 9.0; ride.mine = true; _to = f; _next_talk = 5.0; ride.stopped.connect(func(_i): _get_down(true))
	var r := RandomNumberGenerator.new(); r.randomize(); var night := GameState.hour >= 21.5 or GameState.hour < 5.0; _talk = []; var idx := range(RIDERS.size()); if not night: idx.erase(7)
	for i in 2: var k: int = idx[r.randi() % idx.size()]; idx.erase(k); _talk.append(RIDERS[k]); var g := CharacterRig.make(RIDERS[k][0], {"skin": Npc.SKINS[r.randi() % 4]}); ride.add_child(g); g.position = Vector3(-0.30 if i else 0.02, 0.02, -0.55); g.sit = 1.0; _fellows.append(g)
	L.busy = {"act": "", "sit": 1.0, "left": INF, "at": _seat_at(), "yaw": ride.rotation.y, "line": " ", "auto": true}; L._hold_player(); GameState.count("ride"); GameState.count("share"); return true
func _seat_at() -> Vector3: return ride.to_global(Vector3(0.36, 0.38, -0.55))
func _riding(dt: float) -> void:
	if not is_instance_valid(ride): ride = null; _fellows.clear(); if main.life.busy.has("auto"): main.life._stop_busy()
	if ride == null: return
	if not main.life.busy.has("auto"): _get_down(false); return
	main.life.busy.at = _seat_at(); main.life.busy.yaw = ride.rotation.y; main.life._hold_player(); for g in _fellows: g.speed = 0; g.animate(dt)
	_next_talk -= dt; if _next_talk < 0 and _talk.size() > 0 and not main.life.asking():
		var q: Array = _talk.pop_front(); _next_talk = 12.0; Voice.say(q[2], 30 + hash(q[1]) % 20, q[0].begins_with("woman"), 1.0, true); var o := []; for a in q[3]: o.append([a[0], func(): main.life.close(); GameState.toast.emit(q[1], a[1])])
		o.append(["Look out of the side", main.life.close]); main.life.ask(q[1], q[2], o)
func _get_down(there: bool) -> void:
	var e := ride; ride = null; _fellows.clear(); _talk = []; if main.life.asking(): main.life.close()
	if main.life.busy.has("auto"): main.life._stop_busy()
	var P: Player = main.player; P.set_physics_process(true); if not is_instance_valid(e): return
	if there: var left := e.global_position.distance_to(Life.at(_to)); if left > 45: main.life._blink(); main.life.skip(left / 9000.0)
	if there: P.teleport(Life.front(_to, 1.6) + Vector3.UP * 0.15, float(_to.get("yaw", 0.0))); GameState.toast.emit(Life.title(_to), "The auto is already full again.")
	else: P.teleport(World.P.roadside(e.global_position, 0.8) + Vector3.UP * 0.15, e.rotation.y)
	e.queue_free()

# --- one day as traffic police ------------------------------------------------------------------------------------
const SHIFT := 80.0
func _posting() -> void:
	var P := World.P; var c: Vector3 = main.spawn_point(); var best := -1; var bs := INF
	for k in P.nodes:
		var arms := 0; for q in P.nodes[k]: if P.ecls(q / 2) <= 5 and P.elen[q / 2] > 14 and not P.ebridge(q / 2): arms += 1
		var d: float = P.npos[k].distance_to(c); if arms < 3 or d < 35 or d > 900: continue
		var s := d - 160.0 * mini(arms, 4) - (120.0 if main.traffic._signals.axis.has(k) else 0.0); if s < bs: bs = s; best = k
	if best < 0: return
	var at := Vector3.INF; for r in [5.0, 6.5, 8.0, 10.0, 12.0, 15.0]: for i in 16: var q: Vector3 = P.npos[best] + Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * r; if at == Vector3.INF and not P.on_road(q, 0.7) and P.corners_near(P.chunk_of(q), Vector2(q.x, q.z), 0.9) == 0: at = Vector3(q.x, P.height(q.x, q.z), q.z)
	if at == Vector3.INF: return
	_post = Node3D.new(); add_child(_post); _post.global_position = at; _post.set_meta("node", best); _post.set_meta("yaw", atan2(P.npos[best].x - at.x, P.npos[best].z - at.z)); var b := MeshBuilder.new(); b.lathe("flat", Vector3(0, -0.1, 0), [Vector2(0.62, 0), Vector2(0.62, 0.34), Vector2(0, 0.34)], 18, Color(0.94, 0.94, 0.92)); for i in 9: b.quad("flat", Vector3(cos(i * TAU / 9) * 0.63, 0.02, sin(i * TAU / 9) * 0.63), Vector3(cos((i + 0.5) * TAU / 9) * 0.63, 0.02, sin((i + 0.5) * TAU / 9) * 0.63), Vector3(cos((i + 0.5) * TAU / 9) * 0.63, 0.2, sin((i + 0.5) * TAU / 9) * 0.63), Vector3(cos(i * TAU / 9) * 0.63, 0.2, sin(i * TAU / 9) * 0.63), Color(0.75, 0.08, 0.08)); b.quad("flat", Vector3(cos((i + 0.5) * TAU / 9) * 0.63, 0.02, sin((i + 0.5) * TAU / 9) * 0.63), Vector3(cos(i * TAU / 9) * 0.63, 0.02, sin(i * TAU / 9) * 0.63), Vector3(cos(i * TAU / 9) * 0.63, 0.2, sin(i * TAU / 9) * 0.63), Vector3(cos((i + 0.5) * TAU / 9) * 0.63, 0.2, sin((i + 0.5) * TAU / 9) * 0.63), Color(0.75, 0.08, 0.08))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 120; _post.add_child(m); var sp := Fair.Spot.new(); sp.label = "Guide the crossing for the traffic police"; sp.hours = [7, 20]; sp.f = _whistle; _post.add_child(sp)
func _whistle() -> void:
	main.life.ask("Traffic officer", "My arms are finished and the lights are dead. Stand on the drum, let one street go, then the other. Nobody should wait too long.", [["Give me the whistle", func(): main.life.close(); begin_duty()], ["Not today", main.life.close]])
func begin_duty() -> void:
	if _post == null or duty.size() > 0: return
	var k: int = _post.get_meta("node"); var S: Signals = main.traffic._signals; var had: bool = S.axis.has(k);
	if not had:
		var best := -1
		for q in World.P.nodes[k]: if best < 0 or World.P.ecls(q / 2) < World.P.ecls(best / 2): best = q
		S.axis[k] = S._dir(best)
	duty = {"k": k, "had": had, "side": 0, "left": SHIFT, "through": 0, "turns": 0, "wait": [0.0, 0.0], "angry": 0, "in": {}}; var L: Life = main.life
	L.busy = {"act": "halt", "left": INF, "at": _post.global_position + Vector3.UP * 0.26, "yaw": _post.get_meta("yaw"), "line": " ", "duty": true}; L._hold_player(); _wave(); GameState.toast.emit("You have the crossing", "Press E to change the street.")
func _wave() -> void:
	var S: Signals = main.traffic._signals; S.hand = {"k": duty.k, "side": duty.side}; var a: Vector3 = S.axis[duty.k]; if int(duty.side) == 1: a = a.cross(Vector3.UP)
	main.life.busy["yaw"] = atan2(a.x, a.z) + PI / 2; main.life.busy["act"] = ["halt", "wave"][int(duty.turns) % 2]; main.life._hold_player()
func _directing(dt: float) -> void:
	if not main.life.busy.has("duty"): _duty_over(false); return
	duty.left -= dt; var S: Signals = main.traffic._signals; var at: Vector3 = World.P.npos[duty.k]; var a: Vector3 = S.axis[duty.k]; var held := [0, 0]
	for c in main.traffic.cars:
		if not is_instance_valid(c): continue
		var d: Vector3 = c.global_position - at; d.y = 0; var near := d.length() < 9.0; var id: int = c.get_instance_id(); if near and not duty.in.has(id): duty.in[id] = true; duty.through += 1
		if d.length() < 40 and c.speed < 0.4 and c.waiting: var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); held[0 if absf(a.dot(f)) > 0.7 else 1] += 1
	for i in 2:
		duty.wait[i] = duty.wait[i] + dt if held[i] > 0 else 0.0; if duty.wait[i] > 16.0: duty.wait[i] = 6.0; duty.angry += 1; Sfx.play("horn_auto", -6); GameState.toast.emit("They lose their patience", "Let the other street go.")
	main.hud.set_dialogue("Crossing", "%d s     through %d     waiting %d and %d" % [ceili(duty.left), duty.through, held[0], held[1]]); if duty.left <= 0: _duty_over(true)
func _duty_over(done: bool) -> void:
	var d := duty; duty = {}; var S: Signals = main.traffic._signals; S.hand = {}; if not d.had and S.axis.has(d.k): S.axis.erase(d.k); if S._at.has(d.k): S._at[d.k].queue_free(); S._at.erase(d.k)
	main.hud.set_dialogue("", ""); if main.life.busy.has("duty"): main.life._stop_busy()
	main.player.set_physics_process(true); if not done: GameState.toast.emit("The officer takes the whistle back", "One tea, and then the arms work again."); return
	var pay_ := clampi(80 + 12 * int(d.through) - 40 * int(d.angry), 40, 400); GameState.coins += pay_; Deeds.add(3); GameState.count("crossing"); Sfx.play("complete", -8); GameState.toast.emit("%d vehicles crossed · ₹%d" % [d.through, pay_], "Nobody shouted. That has never happened here." if int(d.angry) == 0 else "Some shouted. They always do.")
