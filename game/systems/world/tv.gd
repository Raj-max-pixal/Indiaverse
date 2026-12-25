class_name TvSet extends Node3D
## A television or a cinema screen that really shows something: a news room, a cricket match, a song and a film, played live by the game's own people.
const CHANNELS := ["News", "Cricket", "Songs", "Film", "Weather", "Cooking", "Exercise"]
var channel := -1
var size := Vector2(1.1, 0.62)
var _vp := SubViewport.new()
var _set: Node3D
var _over := Control.new()
var _cam := Camera3D.new()
var _scr := MeshInstance3D.new()
var _t := 0.0
var film := 0                  # which of the four films is on
var _who: Array[CharacterRig] = []
var _snd := AudioStreamPlayer3D.new()
var _runs := 34
var _wk := 1
var _balls := 26
var _ball := Vector2.ZERO
var _hit := Vector2.ZERO
var _msg := ""
var _glow := OmniLight3D.new()

static func make(s: Vector2, px := 480) -> TvSet: var t := TvSet.new(); t.size = s; t._vp.size = Vector2i(px, int(px * s.y / s.x)); return t
func _ready() -> void:
	_vp.own_world_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _vp.msaa_3d = Viewport.MSAA_2X; add_child(_vp); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.03, 0.07); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.64, 0.75); e.ambient_light_energy = 0.8; var w := WorldEnvironment.new(); w.environment = e; _vp.add_child(w); _vp.add_child(_cam); _cam.fov = 38
	_over.size = Vector2(480, 480 * size.y / size.x); _over.scale = Vector2.ONE * (_vp.size.x / 480.0); _over.draw.connect(_paint); _vp.add_child(_over); var q := QuadMesh.new(); q.size = size; _scr.mesh = q; _scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_scr); off()
	_snd.unit_size = 3; _snd.max_distance = 30; add_child(_snd); _glow.position = Vector3(0, 0, 0.8); _glow.light_energy = 0.0; _glow.omni_range = 4.5; _glow.light_color = Color(0.65, 0.75, 1.0); add_child(_glow)
func off() -> void:
	channel = -1; _snd.stop(); _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _glow.light_energy = 0; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.012, 0.012, 0.015); m.roughness = 0.12; _scr.material_override = m; _clear()
func _clear() -> void: _who.clear(); if _set: _set.queue_free(); _set = null
func show_channel(i: int) -> void:
	if not is_inside_tree(): tree_entered.connect(show_channel.bind(i), CONNECT_ONE_SHOT | CONNECT_DEFERRED); return
	channel = posmod(i, CHANNELS.size()); _clear(); _t = 0; _set = Node3D.new(); _vp.add_child(_set); _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_texture = _vp.get_texture(); m.albedo_color = Color(1.25, 1.25, 1.25); _scr.material_override = m; _glow.light_energy = 0.7
	match channel:
		0: _news(); _sound("song_night", -22)
		1: _sound("city", -10)
		2: _stage(); _sound("song_beat", -4)
		3: _film(); _sound("song_flute", -6)
		_: TvMore.make(self)
func _sound(n: String, db: float) -> void: _snd.stream = Sfx.stream(n); _snd.volume_db = db; _snd.play()
func _person(k: String, p: Vector3, yaw: float, act: String, tint := {}) -> CharacterRig:
	var t := {"skin": Npc.SKINS[_who.size() % 4]}; t.merge(tint); var r := CharacterRig.make(k, t); _set.add_child(r); r.position = p; r.rotation.y = yaw; r.act = act; _who.append(r); return r
func _mesh(b: MeshBuilder) -> void: var m := MeshInstance3D.new(); m.mesh = b.commit(); _set.add_child(m)
func _spot(p: Vector3, c: Color, e := 2.0, r := 9.0) -> OmniLight3D: var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r; _set.add_child(l); return l
func _news() -> void:
	var b := MeshBuilder.new(); b.box("paint", Vector3(0, 1.4, -1.6), Vector3(6, 3.4, 0.1), Color(0.07, 0.12, 0.30), "f"); for i in 9: b.box("room_light", Vector3(-2.4 + i * 0.6, 1.5, -1.53), Vector3(0.30, 1.9 + 0.5 * sin(i * 1.7), 0.02), Color(0.10, 0.22 + 0.03 * (i % 3), 0.50), "f")
	b.box("gloss", Vector3(0, 0.52, 0.45), Vector3(2.3, 0.95, 0.6), Color(0.55, 0.08, 0.10)); b.box("gloss", Vector3(0, 1.0, 0.45), Vector3(2.5, 0.05, 0.75), Color(0.90, 0.88, 0.84)); _mesh(b); _person("woman_sari", Vector3(-0.42, 0.10, -0.1), 0.1, "talk", {"top": Color(0.85, 0.65, 0.2), "bottom": Color(0.10, 0.36, 0.42), "accent": Color(0.85, 0.65, 0.2)}); _person("man_formal", Vector3(0.48, 0.10, -0.1), -0.1, "", {"top": Color(0.85, 0.88, 0.95), "bottom": Color(0.15, 0.15, 0.18)}); _spot(Vector3(1.6, 2.6, 2.4), Color(1, 0.95, 0.88), 2.4); _spot(Vector3(-1.8, 2.2, 2.2), Color(0.75, 0.85, 1), 1.2); _cam.transform = Transform3D(Basis(), Vector3(0, 1.45, 3.1))
func _stage() -> void:
	var b := MeshBuilder.new(); b.box("gloss", Vector3(0, -0.05, 0), Vector3(9, 0.1, 6), Color(0.10, 0.05, 0.12), "t"); for i in 11: b.box("room_light", Vector3(-4 + i * 0.8, 1.6, -2.6), Vector3(0.12, 3.2, 0.05), Color.from_hsv(i / 11.0, 0.75, 0.8), "f")
	_mesh(b); var k := [["man_tee", 0.0, 0.6], ["woman_kurta", -1.15, 0.0], ["woman_tee", 1.15, 0.0], ["man_formal", -2.2, -0.8], ["woman_kurta", 2.2, -0.8]]
	for q in k: var L: Dictionary = Npc.LOOKS[q[0]]; var t := {}; for s in L: t[s] = L[s][(_who.size() * 2 + 1) % L[s].size()]; _person(q[0], Vector3(q[1], 0, q[2]), 0, "dance", t)
	_spot(Vector3(-2.5, 3, 2.5), Color(1, 0.35, 0.6), 3.0); _spot(Vector3(2.5, 3, 2.5), Color(0.35, 0.65, 1), 3.0); _spot(Vector3(0, 2.4, 3), Color(1, 0.9, 0.75), 1.6)
func _film() -> void:
	var b := MeshBuilder.new(); b.box("granite", Vector3(0, -0.05, 0), Vector3(16, 0.1, 16), Color(0.75, 0.62, 0.48), "t"); b.box("room_light", Vector3(0, 3.5, -7.5), Vector3(20, 9, 0.1), [Color(0.95, 0.48, 0.22), Color(0.10, 0.16, 0.34), Color(0.40, 0.72, 0.92), Color(0.36, 0.42, 0.44)][film], "f"); b.lathe("room_light", Vector3(-1.6, 1.0, -7.3), [Vector2(0, 0.0), Vector2(1.0, 0.6), Vector2(1.0, 1.4), Vector2(0, 2.0)], 24, Color(1, 0.85, 0.5))
	for i in 7: b.box("flat", Vector3(-6 + i * 2.1, 0.7 + 0.35 * (i % 3), -6.2), Vector3(1.7, 1.4 + 0.7 * (i % 3), 0.6), Color(0.13, 0.08, 0.10), "fblrt")
	_mesh(b); _person(["man_shirt", "man_formal", "woman_elder", "man_tee"][film], Vector3(-0.75, 0, 0), PI / 2 - 0.25, "", {"top": Color(0.85, 0.80, 0.70), "bottom": Color(0.20, 0.17, 0.15)}); _person(["man_veshti", "woman_kurta", "man_tee", "man_shirt"][film], Vector3(0.85, 0, 0), -PI / 2 + 0.25, "", {"top": Color(0.16, 0.13, 0.14), "bottom": Color(0.88, 0.85, 0.78), "accent": Color(0.6, 0.1, 0.1)}); _spot(Vector3(-2, 2.4, 3), Color(1, 0.72, 0.45), 2.4); _spot(Vector3(3, 2.0, -2), Color(1, 0.5, 0.25), 2.6)
const TALKS := [["Everyone says you left this town, Muthu.", "The town left me. I only came back for the boat.", "That boat is mine now!", "Then why does it still carry my mother's name?", "Ten years I waited for this evening.", "And I waited eleven. Come, let us finish it."],
	["Whose suitcase is this?", "Not mine. It was here before the train.", "It is ticking.", "That is my watch. I hope.", "Do not touch the lock!", "Then you open it. I have a family."],
	["Paatti, that is the third signal!", "Red means the others stop.", "The police are behind us!", "Good. They can carry the vegetables.", "You are ninety, slow down!", "Exactly. I have no time to lose."],
	["One ball, six runs, no umbrella.", "The pitch is a lake.", "Then we play in a lake.", "My shoes are floating.", "Let them field at long on!", "He hit it! Run! Swim! Run!"]]
func _process(dt: float) -> void:
	if channel < 0: return
	_t += dt; _over.queue_redraw(); if not _snd.playing: _snd.play()
	for r in _who: r.animate(dt)
	match channel:
		4, 5, 6: TvMore.step(self)
		0: var a := int(_t / 6) % 2; for i in _who.size(): _who[i].act = "talk" if i == a else ""
		1: _match(dt)
		2: _cam.transform = Transform3D(Basis(), Vector3(sin(_t * 0.35) * 2.2, 1.5 + 0.4 * sin(_t * 0.21), 4.6 + 0.9 * sin(_t * 0.27))).looking_at(Vector3(0, 0.95, 0)); _glow.light_color = Color.from_hsv(fmod(_t * 0.12, 1), 0.4, 1)
		3:
			var i := int(_t / 5.0); var fight := i % 12 >= 6; if _who.size() == 2:
				for k in 2: _who[k].stance = 1.0 if fight else 0.0; _who[k].act = "" if fight else ("argue" if i % 2 == k else ""); if fight and fmod(_t + k * 0.9, 1.8) < dt: _who[k].punch(); Sfx.play("swing", -26)
				_who[0].position.x = -0.75 + (0.18 if fight else 0.0); _who[1].position.x = 0.85 - (0.18 if fight else 0.0)
			var c: Array = [[Vector3(0, 1.4, 4.2), Vector3(0, 1.1, 0)], [Vector3(1.5, 1.6, 1.3), Vector3(-0.75, 1.45, 0)], [Vector3(-1.4, 1.6, 1.4), Vector3(0.85, 1.45, 0)]][0 if fight and i % 3 else 1 + i % 2]; _cam.transform = Transform3D(Basis(), c[0] + Vector3(0.10 * sin(_t * 0.6), 0, 0)).looking_at(c[1])
## A match that is really scored, ball by ball.
func _match(_dt: float) -> void:
	var f := fmod(_t, 7.0); if f < _dt:
		if _wk >= 10 or _balls >= 120: _runs = 0; _wk = 0; _balls = 0
		_balls += 1; var r: int = [0, 1, 1, 2, 4, 0, 6, 1, 0, 4, -1, 1, 2][randi() % 13]; var a := randf() * TAU; _hit = Vector2(cos(a), sin(a) * 0.62) * (0.0 if r <= 0 else [0, 70, 105, 120, 165, 0, 215][r]); _msg = {-1: "OUT!", 0: "Dot ball", 4: "FOUR!", 6: "SIX!"}.get(r, "%d run%s" % [r, "s" if r > 1 else ""]); if r < 0: _wk += 1
		else: _runs += r
	_ball = Vector2(0, 34).lerp(Vector2(0, -30), clampf((f - 1.0) / 0.55, 0, 1)) if f < 1.55 else Vector2(0, -30).lerp(_hit, clampf((f - 1.55) / 1.8, 0, 1))
func _paint() -> void:
	var c := _over; var s := c.size; var f := Style.font(false, 700)
	match channel:
		4, 5, 6: TvMore.paint(self)
		0:
			c.draw_rect(Rect2(0, s.y - 62, s.x, 34), Color(0.70, 0.06, 0.08)); c.draw_rect(Rect2(0, s.y - 28, s.x, 28), Color(0.02, 0.04, 0.10)); c.draw_rect(Rect2(0, s.y - 62, 92, 34), Color(1, 0.75, 0.1)); c.draw_string(f, Vector2(9, s.y - 38), "KUMARI 24", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.1, 0.05, 0.1))
			var P: Dictionary = World.P.head if World.P else {"name": "Nagercoil", "facilities": []}; var N := ["Good day from %s" % P.name, "Fares on town buses stay at ten rupees", "%s expected today" % ("Rain" if Weather.rain > 0.3 else "A bright day is"), "Traders in %s report a busy week" % P.name]; if Life.current and World.P: N = N.slice(0, 1) + Life.current.main.herald.tv()
			c.draw_string(f, Vector2(102, s.y - 38), N[int(_t / 6) % N.size()], HORIZONTAL_ALIGNMENT_LEFT, s.x - 110, 17, Color.WHITE)
			var tk := "   ·   ".join(PackedStringArray(["Fishermen of the coast return with a good catch", "Street race winners honoured", "Lost parakeet found on a temple tower", "Schools hold sports day", "New town bus on the beach road"])); c.draw_string(f, Vector2(s.x - fmod(_t * 60, 2300), s.y - 9), tk, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.92, 1)); c.draw_string(f, Vector2(s.x - 62, 24), "%02d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1) * 60)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		1:
			var o := Vector2(s.x / 2, s.y / 2 - 8); c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.16, 0.20, 0.30)); for i in 46: c.draw_circle(o + Vector2(cos(i * TAU / 46) * 232, sin(i * TAU / 46) * 146), 9, Color.from_hsv(fmod(i * 0.37, 1), 0.5, 0.35 + 0.2 * (0.5 + 0.5 * sin(_t * 6 + i * 2.0))))
			for k in 2:
				var pts := PackedVector2Array(); for i in 48: pts.append(o + Vector2(cos(i * TAU / 48) * [215, 120][k], sin(i * TAU / 48) * [133, 76][k]))
				c.draw_colored_polygon(pts, [Color(0.16, 0.46, 0.15), Color(0.20, 0.53, 0.18)][k]); pts.append(pts[0]); c.draw_polyline(pts, Color(1, 1, 1, 0.75), 1.5)
			c.draw_rect(Rect2(o - Vector2(9, 40), Vector2(18, 80)), Color(0.78, 0.66, 0.44)); for y in [-34, 34]: c.draw_rect(Rect2(o + Vector2(-4, y - 1), Vector2(8, 2)), Color.WHITE)
			var fr := fmod(_t, 7.0)
			for i in 9:
				var a := i * TAU / 9 + 0.3; var p := o + Vector2(cos(a) * 150, sin(a) * 92); if fr > 1.6 and _hit != Vector2.ZERO: p = p.lerp(o + _hit * 0.8, 0.45 * clampf((fr - 1.6) / 2.0, 0, 1) * float(i % 3 == int(_hit.x) % 3 or p.distance_to(o + _hit) < 90))
				c.draw_circle(p + Vector2(2, 3), 5, Color(0, 0, 0, 0.3)); c.draw_circle(p, 5, Color(0.95, 0.80, 0.15)); c.draw_circle(p - Vector2(0, 2), 2.4, Color(0.35, 0.22, 0.14))
			for q in [Vector2(0, -32), Vector2(6, 36)]: c.draw_circle(o + q, 5, Color(0.12, 0.28, 0.75)); c.draw_circle(o + q - Vector2(0, 2), 2.4, Color(0.35, 0.22, 0.14))
			var by := lerpf(95, 36, clampf(fr, 0, 1)); c.draw_circle(o + Vector2(-5, by), 5, Color(0.95, 0.80, 0.15)); c.draw_circle(o + _ball, 3, Color(0.75, 0.05, 0.05)); if fr > 3.2: var w := f.get_string_size(_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x; c.draw_string(f, o + Vector2(-w / 2, 14), _msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1, 0.85, 0.2))
			c.draw_rect(Rect2(0, s.y - 30, s.x, 30), Color(0.05, 0.10, 0.32)); c.draw_string(f, Vector2(12, s.y - 9), "KUMARI KINGS   %d / %d     %d.%d overs" % [_runs, _wk, _balls / 6, _balls % 6], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE); c.draw_string(f, Vector2(s.x - 160, s.y - 9), "Target 171, need %d" % maxi(0, 171 - _runs), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.85, 0.3))
		2: c.draw_string(f, Vector2(14, s.y - 14), "Kumari Beat", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.85))
		3:
			c.draw_rect(Rect2(0, 0, s.x, 24), Color.BLACK); c.draw_rect(Rect2(0, s.y - 40, s.x, 40), Color.BLACK); var i := int(_t / 5.0); if i % 12 < 6: var t: String = TALKS[film][i % 6]; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; c.draw_string(f, Vector2((s.x - w) / 2, s.y - 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.95, 0.8))
