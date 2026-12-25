class_name Season extends Node3D
## The year has 28 days in four seasons: winter, summer, monsoon, after the rains. They change grass and leaves, fog, thirst, rain, birds and calves.
## On a festival day the street around you is decorated for that festival.
const NAMES := ["Winter", "Summer", "Monsoon", "After the rains"]
const DRY := [0.25, 1.0, 0.0, 0.05]             # how yellow grass and leaves are
const WET := [0.06, 0.03, 0.75, 0.25]           # chance that the next weather is rain
const LOOK := {"Diwali": "lamps", "Christmas": "stars", "New Year": "stars", "Independence Day": "flags", "Republic Day": "flags", "Eid": "moons", "Onam": "flowers", "Pongal": "flowers", "Holi": "colours", "Temple car festival": "lamps"}
var main: Node
var _deco: Node3D = null
var _deco_at := Vector3.INF
var _for := ""
var _dry := 0.0
var _slow := 0.0
var _birds := MultiMeshInstance3D.new()
var _fly := 0.0
var _heat := 0.0
static func of(d: int) -> int: return posmod(d, 28) / 7
static func now() -> int: return of(GameState.day)
## Thick on winter mornings, thickest in the hills, gone by nine.
static func fog(h: float) -> float: return smoothstep(4.0, 5.5, h) * (1.0 - smoothstep(7.0, 9.0, h)) * [1.0, 0.0, 0.15, 0.35][now()] * (1.0 if not World.P or World.P.head.kind != "hill" else 1.6)
static func heat() -> float: return (1.0 if now() == 1 else 0.35) * smoothstep(10.0, 13.0, GameState.hour) * (1.0 - smoothstep(16.0, 18.5, GameState.hour)) * (1.0 - Weather.rain)
func _ready() -> void:
	var b := MeshBuilder.new(); for s in [-1.0, 1.0]: b.quad("paint", Vector3(0, 0, 0.12), Vector3(0, 0, -0.12), Vector3(s * 0.62, 0.16, -0.18), Vector3(s * 0.62, 0.16, -0.02), Color(0.93, 0.93, 0.92)); b.quad("paint", Vector3(0, 0, -0.12), Vector3(0, 0, 0.12), Vector3(s * 0.62, 0.16, -0.02), Vector3(s * 0.62, 0.16, -0.18), Color(0.80, 0.80, 0.82))
	b.box("paint", Vector3.ZERO, Vector3(0.09, 0.08, 0.62), Color(0.95, 0.95, 0.94), "fblrtd"); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = b.commit(); m.instance_count = 23; _birds.multimesh = m; _birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _birds.hide(); add_child(_birds); _push(DRY[0])
func _push(v: float) -> void: _dry = v; RenderingServer.global_shader_parameter_set("dry", v)
func clear() -> void: if _deco: _deco.queue_free(); _deco = null; _deco_at = Vector3.INF
func arrive() -> void: clear(); _push(DRY[now()]); calves()
func morning() -> void:
	if posmod(GameState.day, 7) == 0: GameState.toast.emit(NAMES[now()], ["Cold mornings with fog. Birds arrive from the north.", "Drink more water. The grass turns yellow.", "Dark clouds over the sea. Take the umbrella.", "Everything is green."][now()]); _fly = 40.0 if now() in [0, 1] else 0.0
	clear(); calves()
## After the rains the farm has young ones. By summer they are grown and sold.
func calves() -> void:
	var s: Fair.Site = main.fair.site("farm") if World.P else null; if s == null: return
	for q in s.beasts.duplicate(): if q[0].has_meta("young"): s.beasts.erase(q); q[0].queue_free()
	if now() == 1: return
	for i in 2 if now() == 3 else 1:
		main.fair._beast(s, ["cow", "goat"][i], -2.0 + i * 2.5, 2.0, 5.0, 4.0, i); var a: Node3D = s.beasts[-1][0]; a.set_meta("young", true); a.scale = Vector3.ONE * lerpf(0.45, 0.7, posmod(GameState.day, 7) / 6.0)

# --- decorations ------------------------------------------------------------------------------
func deck(f: String, p: Vector3) -> void:
	clear(); _deco_at = p; _for = f; if f == "" or World.P.head.kind == "ruins": return
	var P := World.P; var k: String = LOOK.get(f, "lamps"); _deco = Node3D.new(); _deco.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(_deco); var b := MeshBuilder.new(); var done: Array = []; var r := RandomNumberGenerator.new(); r.seed = hash(f) + int(p.x)
	for i in 60:
		if done.size() >= 7: break
		var a := r.randf() * TAU; var e := P.nearest(p + Vector3(cos(a), 0, sin(a)) * r.randf_range(6, 75), 6, 2); if e[0] < 0 or P.ebridge(e[0]) or P.ewidth(e[0]) > 14 or P.elen[e[0]] < 12: continue
		var c := P.along(e[0], clampf(e[1], 5, P.elen[e[0]] - 5)); var at: Vector3 = c[0]; at.y = World.ground(at + Vector3.UP); if done.any(func(q): return q.distance_to(at) < 13): continue
		done.append(at); _deco.set_meta("at", at); _deco.set_meta("dir", c[1]); var n: Vector3 = c[1].cross(Vector3.UP).normalized(); _string(b, at, n, P.ewidth(e[0]) / 2 + 1.2, k, r)
		var s: Vector3 = at + n * (P.ewidth(e[0]) / 2 + 1.0) + c[1] * 2.0; s.y = World.ground(s + Vector3.UP); if k in ["lamps", "flowers", "colours", "moons"]: _kolam(b, s, k, r)
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _deco.add_child(m)
	if f == "Christmas" and done.size() > 0: _santa(P.roadside(done[0], 1.0, 0.8))
## A string over the street between two poles.
func _string(b: MeshBuilder, at: Vector3, n: Vector3, half: float, k: String, r: RandomNumberGenerator) -> void:
	for s: int in [-1, 1]: var q := at + n * half * float(s); q.y = World.ground(q + Vector3.UP); b.box("wood", Vector3(q.x, (q.y + at.y + 5.6) / 2, q.z), Vector3(0.09, at.y + 5.6 - q.y, 0.09), Color(0.50, 0.38, 0.22), "fblr")
	var N := int(half * 2 / 0.42); var y := atan2(n.x, n.z)
	for i in N + 1:
		var t := float(i) / N; var c := at + n * lerpf(-half, half, t) + Vector3.UP * (5.5 - 0.7 * sin(t * PI)); b.xf = Transform3D(Basis(Vector3.UP, y), c); b.box("wood", Vector3.ZERO, Vector3(0.015, 0.015, 0.44), Color(0.15, 0.13, 0.10), "fblrtd")
		match k:
			"lamps": b.lathe("bulb", Vector3(0, -0.16, 0), [Vector2(0, 0), Vector2(0.055, 0.06), Vector2(0.03, 0.13), Vector2(0, 0.14)], 6, [Color(1, 0.75, 0.25), Color(1, 0.35, 0.15), Color(0.4, 0.9, 0.5), Color(0.5, 0.5, 1)][i % 4])
			"stars":
				if i % 3 == 0: for j in 3: b.xf = Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, j * PI / 3), c - Vector3.UP * 0.34); b.box("bulb", Vector3.ZERO, Vector3(0.03, 0.52, 0.09), [Color(1, 0.85, 0.4), Color(1, 0.25, 0.2), Color(0.6, 0.85, 1)][int(i / 3) % 3], "fblrtd")
				else: b.box("bulb", Vector3(0, -0.05, 0), Vector3(0.05, 0.06, 0.05), Color(1, 0.95, 0.8), "fblrtd")
			"flags": for j in 3: b.box("cloth", Vector3(0, -0.07 - j * 0.09, 0), Vector3(0.012, 0.09, 0.32), [Color(0.95, 0.45, 0.08), Color(0.95, 0.95, 0.93), Color(0.05, 0.42, 0.12)][j], "lrfb")
			"moons": if i % 2 == 0: b.box("cloth", Vector3(0, -0.18, 0), Vector3(0.012, 0.32, 0.30), [Color(0.04, 0.36, 0.20), Color(0.93, 0.93, 0.88)][int(i / 2) % 2], "lrfb"); b.box("bulb", Vector3(0, -0.38, 0), Vector3(0.05, 0.05, 0.05), Color(1, 0.9, 0.6), "fblrtd")
			"flowers": b.lathe("cloth", Vector3(0, -0.12 - 0.06 * (i % 2), 0), [Vector2(0, 0), Vector2(0.10, 0.05), Vector2(0.10, 0.10), Vector2(0, 0.15)], 7, [Color(0.98, 0.55, 0.05), Color(0.98, 0.80, 0.10)][i % 2]); if i % 4 == 0: b.quad("cloth", Vector3(0, -0.02, -0.07), Vector3(0, -0.02, 0.07), Vector3(0, -0.42, 0.02), Vector3(0, -0.42, -0.02), Color(0.16, 0.42, 0.10)); b.quad("cloth", Vector3(0, -0.02, 0.07), Vector3(0, -0.02, -0.07), Vector3(0, -0.42, -0.02), Vector3(0, -0.42, 0.02), Color(0.16, 0.42, 0.10))
			"colours": b.box("cloth", Vector3(0, -0.18, 0), Vector3(0.012, 0.30, 0.26), Color.from_hsv(r.randf(), 0.75, 0.9), "lrfb")
	b.xf = Transform3D()
func _kolam(b: MeshBuilder, c: Vector3, k: String, r: RandomNumberGenerator) -> void:
	for ring in 3: for i in 8 * (ring + 1): var a := TAU * i / (8 * (ring + 1)); var q := c + Vector3(cos(a), 0, sin(a)) * (0.22 + ring * 0.24); b.box("flat", q + Vector3.UP * 0.03, Vector3(0.10, 0.012, 0.10), Color(0.95, 0.95, 0.93) if k == "lamps" and ring != 1 else Color.from_hsv(fmod(ring * 0.31 + r.randf() * 0.05, 1.0), 0.7, 0.92), "t")
	if k == "lamps": for i in 5: var a := TAU * i / 5; b.lathe("flat", c + Vector3(cos(a) * 0.85, 0.02, sin(a) * 0.85), [Vector2(0.03, 0), Vector2(0.07, 0.03), Vector2(0.05, 0.03), Vector2(0, 0.02)], 8, Color(0.62, 0.30, 0.16)); b.box("bulb", c + Vector3(cos(a) * 0.85, 0.09, sin(a) * 0.85), Vector3(0.025, 0.07, 0.025), Color(1, 0.7, 0.2), "fblrt")
func _santa(p: Vector3) -> void:
	var w := Interior.Person.new(); w.rig = CharacterRig.make("man_formal", {"skin": Npc.SKINS[1], "top": Color(0.78, 0.05, 0.06), "bottom": Color(0.78, 0.05, 0.06), "hair": Color(0.95, 0.95, 0.95), "who": People.who("man_formal", 25, 65, {"plain": true}).merged({"m": "full_g", "h": "short04"}, true)}); w.add_child(w.rig); w.player = main.player; w.act = "wave"; p.y = World.ground(p + Vector3.UP); _deco.add_child(w); w.global_position = p; w.who = "santa"
	var b := MeshBuilder.new(); b.lathe("cloth", Vector3(0, 0.02, -0.01), [Vector2(0.125, 0), Vector2(0.10, 0.10), Vector2(0.03, 0.26), Vector2(0, 0.28)], 14, Color(0.80, 0.05, 0.06)); b.lathe("cloth", Vector3(0, 0.0, -0.01), [Vector2(0.115, 0), Vector2(0.14, 0.02), Vector2(0.135, 0.06), Vector2(0.11, 0.07)], 14, Color(0.96, 0.96, 0.95)); b.lathe("cloth", Vector3(0, 0.27, -0.01), [Vector2(0, 0), Vector2(0.035, 0.03), Vector2(0, 0.07)], 8, Color(0.96, 0.96, 0.95))
	b.xf = Transform3D(Basis(Vector3.RIGHT, -0.18).scaled(Vector3(1, 1, 0.6)), Vector3(0, -0.29, 0.055)); b.lathe("cloth", Vector3.ZERO, [Vector2(0, 0), Vector2(0.045, 0.04), Vector2(0.078, 0.11), Vector2(0.082, 0.16), Vector2(0.05, 0.175)], 14, Color(0.96, 0.96, 0.95)); b.xf = Transform3D(); var m := MeshInstance3D.new(); m.mesh = b.commit(); var at := BoneAttachment3D.new(); at.bone_name = "head"; w.rig.skel.add_child(at); at.add_child(m); m.position = Vector3(0, 0.075, 0)
	var g := MeshBuilder.new(); for i in 5: g.box("cloth", Vector3(-0.8 + i * 0.32, 0.12 + 0.05 * (i % 2), 0.55 - 0.15 * (i % 2)), Vector3(0.24, 0.22 + 0.1 * (i % 2), 0.24), [Color(0.75, 0.08, 0.08), Color(0.08, 0.40, 0.16), Color(0.90, 0.72, 0.15)][i % 3], "fblrt"); g.box("cloth", Vector3(-0.8 + i * 0.32, 0.13 + 0.05 * (i % 2), 0.55 - 0.15 * (i % 2)), Vector3(0.05, 0.24 + 0.1 * (i % 2), 0.25), Color(0.96, 0.92, 0.80), "fblrt")
	var gm := MeshInstance3D.new(); gm.mesh = g.commit(); w.add_child(gm); var s := Fair.Spot.new(); s.label = "Ask Santa for a present"; s.f = present; _deco.add_child(s); s.global_position = p + Vector3(0, 0, 0.9)
func present() -> void:
	if int(GameState.more.get("santa", -1)) == GameState.day: GameState.toast.emit("Santa", "One each! The queue is long."); return
	GameState.more["santa"] = GameState.day; var id: String = ["teddy", "toycar", "comics", "cake"][randi() % 4]; Goods.give(id); GameState.toast.emit("Ho ho ho!", "%s, wrapped in newspaper." % Goods.info(id).n); Sfx.play("complete", -6)

func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	_deco_show(); if _dry != DRY[now()]: _push(move_toward(_dry, DRY[now()], dt / 20.0))
	_heat = heat(); if _heat > 0.5 and main.life.room == null and main.player.vehicle == null: var B: Dictionary = Living.book(); B.thirst = minf(1.0, float(B.thirst) + dt * 0.0006 * _heat)
	_flock(dt); _slow -= dt; if _slow > 0: return
	_slow = 1.5; var p: Vector3 = main.player.global_position; if main.life.room or main.fly.on: return
	var f := Fair.festival(GameState.day); if f != _for or f != "" and p.distance_to(_deco_at) > 95: deck(f, p)
	if now() == 0 and _fly <= 0 and GameState.hour > 6.5 and GameState.hour < 9 and randf() < 0.02: _fly = 40.0
func _deco_show() -> void: if _deco: _deco.visible = main.life.room == null
func _flock(dt: float) -> void:
	_fly -= dt; var on: bool = _fly > 0 and main.life.room == null and World.night < 0.6; _birds.visible = on; if not on: return
	var c: Vector3 = main.player.global_position + Vector3(-60, 55, 0) + Vector3(0.35, 0, 1) * (20.0 - _fly) * 9.0; var y := atan2(0.35, 1.0)
	for i in 23: var row := (i + 1) / 2; var sd := -1.0 if i % 2 else 1.0; var o := Basis(Vector3.UP, y) * Vector3(sd * row * 1.9, sin(_fly * 2 + i) * 0.4, -row * 1.6); var fl := absf(sin(_fly * 5.0 + i * 0.7)); _birds.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, y).scaled(Vector3(1.3, 0.4 + 5.0 * (fl - 0.5), 1.3)), c + o))
	_birds.custom_aabb = AABB(c - Vector3.ONE * 60, Vector3.ONE * 120)
