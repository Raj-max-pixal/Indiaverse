class_name Film extends Node
## Film feeling: the camera glides from play into a shot and back, the story is told from changing sides, getting into a vehicle is seen,
## music follows what happens, and every town has its own small sounds. "Film camera" in the settings switches the shots off.
const LONG := 0.55                 # seconds from play to film and back
const TOWN := {                    # own sounds of a region: [sound, loudness, from hour, to hour]
	"Tamil Nadu": [["bell", -15, 5, 21], ["crow", -14, 6, 18], ["horn_auto", -17, 7, 22], ["cooker", -20, 7, 13], ["goat", -18, 7, 18]],
	"Kerala": [["ferry", -14, 6, 19], ["chirp", -14, 5, 18], ["horn_bus", -18, 6, 22], ["cooker", -20, 7, 13], ["bell", -18, 5, 9]],
	"Karnataka": [["bell", -17, 6, 20], ["crow", -15, 6, 18], ["horn_car", -18, 8, 22], ["cooker", -20, 7, 13], ["monkey", -19, 8, 17]],
	"Andhra Pradesh": [["crow", -14, 6, 18], ["bell", -16, 5, 21], ["horn_auto", -17, 7, 22], ["moo", -17, 6, 19]],
	"Telangana": [["horn_auto", -16, 7, 23], ["crow", -15, 6, 18], ["horn_beep", -17, 7, 23], ["cooker", -20, 7, 13]],
	"Delhi": [["peacock", -17, 5, 9], ["horn_car", -15, 7, 23], ["horn_beep", -17, 7, 23], ["crow", -16, 6, 18]],
	"Uttar Pradesh": [["bell", -14, 4, 21], ["peacock", -17, 5, 10], ["horn_bell", -16, 6, 21], ["monkey", -18, 7, 18]],
	"Rajasthan": [["peacock", -13, 5, 19], ["bell", -17, 5, 21], ["goat", -16, 6, 19], ["horn_bell", -17, 6, 21]],
	"Puducherry": [["bell", -19, 8, 19], ["horn_bell", -15, 6, 21], ["crow", -14, 6, 18], ["ferry", -18, 7, 18]],
	"Maharashtra": [["horn_beep", -16, 6, 24], ["horn_car", -15, 7, 24], ["crow", -14, 6, 18], ["ferry", -19, 7, 18]]}
const HILL := [["chirp", -13, 5, 18], ["wind", -20, 0, 24], ["monkey", -17, 7, 18], ["horn_air", -21, 7, 20]]
var main: Node
var k := 0.0                       # 0 play, 1 film
var want := false
var cut := false                   # inside a scene the picture jumps, only the way in and out is smooth
var shots := 0
var last := ""                     # the kind of the last shot
var piece := ""                    # what is playing
var vol := 0.0
var _x := Transform3D()
var _fov := 50.0
var _left := 0.0
var _who: Node3D
var _face: Face
var _my: Face
var _drift := Vector3.ZERO
var _t := 0.0
var _next := 6.0
var _a := AudioStreamPlayer.new()
## Black bars above and below, the small things of the screen step back, and what is behind the speaker goes soft.
const TALK := ["over", "close", "side", "low", "far"]
var _bars := Control.new()
var _soft := 0.0
var _bar := 0.0
func _draw_bars() -> void: var z := _bars.size; var h := z.y * 0.095 * _bar; _bars.draw_rect(Rect2(0, 0, z.x, h), Color.BLACK); _bars.draw_rect(Rect2(0, z.y - h, z.x, h + 1), Color.BLACK)
func _scene(dt: float) -> void:
	var on_: bool = want and last in TALK and _who != null; var b := move_toward(_bar, 1.0 if on_ else 0.0, dt / LONG)
	if b != _bar:
		_bar = b; _bars.queue_redraw(); for c in main.hud.root.get_children(): if not c in [main.hud._dlg, main.hud._prompt, main.hud._banner, main.hud._card] and c is CanvasItem: c.modulate.a = 1.0 - ease_(b)
	var at: CameraAttributesPractical = main.sky.attributes(); if at == null: return
	var rich: bool = Settings.v.shadows >= 2
	if on_ and rich and k > 0.6 and is_instance_valid(_who):
		var d: float = main.cam.cam.global_position.distance_to(eyes(_who)); _soft = move_toward(_soft, 1.0, dt * 2.0); at.dof_blur_far_distance = d + (0.9 if last != "far" else 3.0); at.dof_blur_far_transition = 7.0; at.dof_blur_amount = 0.045 + 0.05 * _soft
	elif _soft > 0.0: _soft = 0.0; at.dof_blur_far_distance = 140.0; at.dof_blur_far_transition = 420.0; at.dof_blur_amount = 0.045
func _ready() -> void:
	var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl); cl.add_child(_bars); _bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _bars.mouse_filter = Control.MOUSE_FILTER_IGNORE; _bars.draw.connect(_draw_bars)
	process_priority = 20; process_mode = PROCESS_MODE_PAUSABLE; add_child(_a); _a.volume_db = -80
	main.missions.dialogue.connect(line); main.missions.completed.connect(func(_t2, _r): finish())
static func ease_(v: float) -> float: return v * v * (3.0 - 2.0 * v)
func on() -> bool: return bool(Settings.v.get("shots", true)) and main.state == main.PLAY and main.cam.active and main.player.air == null
## Holds a shot for some seconds; the camera of the game goes on underneath, so that the way back always ends where play is.
func shot(x: Transform3D, fov: float, secs: float, kind: String, drift := Vector3.ZERO) -> void: _x = x; _fov = fov; _left = secs; want = true; last = kind; shots += 1; _drift = drift
func stop() -> void: want = false; _left = 0
func robbing() -> bool: return not main.heist.job.is_empty() or not main.heist.plan.is_empty()
func clear_(a: Vector3, b: Vector3) -> bool:
	return main.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 17)).is_empty()

# --- the story --------------------------------------------------------------------------------------
func line(who: String, t: String) -> void:
	var n: Npc = main.missions.people.get(who.get_slice(",", 0)) if t != "" else null
	if n == null or not is_instance_valid(n) or who.contains("on the phone"):
		if _who: _who = null; stop(); _quiet()
		return
	if _who != n: _quiet(); _face = Face.on(n.rig); _my = Face.on(main.player.rig)
	_who = n; var m := Face.mood(t); if _face: _face.say(t, m)
	if _my: _my.feel = {"laugh": "happy", "sad": "sad", "angry": "surprised", "afraid": "surprised"}.get(m, "")
	if not on() or main.player.vehicle or main.traffic.law.stars() > 0: return
	view(n, m)
## The person you talk to in the street gets a moving face, the camera stays where it is.
func chat(n: Npc, t: String) -> void:
	if _face == null or not is_instance_valid(_face) or _face.rig != n.rig: _quiet(); _face = Face.on(n.rig)
	if _face: _face.say(t, Face.mood(t) if n.brain.opinion > -0.4 else "angry")
func chat_end() -> void: if _who == null: _quiet()
func _quiet() -> void:
	if is_instance_valid(_face): _face.off()
	if is_instance_valid(_my): _my.off()
	_face = null; _my = null
static func eyes(n: Node3D) -> Vector3: var s: Skeleton3D = n.rig.skel; return (s.global_transform * s.get_bone_global_pose(s.find_bone("head"))).origin + Vector3.UP * 0.07
## The next side to look from: over the shoulder, close, both of them from the side, from below when it is serious.
func view(n: Npc, m := "talk") -> bool:
	var a := eyes(main.player); var b := eyes(n); var d := (b - a) * Vector3(1, 0, 1); if d.length() < 0.4 or d.length() > 7: return false
	d = d.normalized(); var s := Vector3(-d.z, 0, d.x); var mid := (a + b) * 0.5; var order: Array = ["low", "close", "over"] if m in ["angry", "afraid"] else [["over", "close", "side", "far"], ["close", "side", "over", "far"], ["side", "over", "close", "far"]][shots % 3]
	for k_ in order:
		var p := Vector3.ZERO; var to := b; var f := 42.0
		match k_:
			"over": p = a - d * 0.75 + s * 0.42 + Vector3.UP * 0.10; to = b + s * 0.05; f = 44
			"close": p = b - d * 1.05 + s * 0.30 + Vector3.UP * 0.01; f = 36
			"side": p = mid + s * maxf(2.3, a.distance_to(b) * 1.3) + Vector3.UP * 0.05; to = mid - Vector3.UP * 0.12; f = 46
			"low": p = b - d * 1.25 + s * 0.40 - Vector3.UP * 0.55; f = 48
			"far": p = mid + s * 4.0 + Vector3.UP * 1.3; to = mid; f = 42
		if clear_(to, p) and clear_(p, p + Vector3.DOWN * 0.3): shot(Transform3D(Basis.looking_at(to - p, Vector3.UP), p), f, 14.0, k_, (to - p).normalized() * 0.02); cut = k > 0.95; return true
	return false
## A mission is done: one slow look at you from the front, only when you stand and nobody is after you.
func finish() -> void:
	var P: Player = main.player; if not on() or P.vehicle or main.traffic.law.stars() > 0 or P.velocity.length() > 1.5 or main.life.room: return
	var h := eyes(P); var f := Vector3(sin(P.heading), 0, cos(P.heading)); var p := h + f * 2.1 + Vector3(f.z, 0, -f.x) * 0.9 - Vector3.UP * 0.45
	if clear_(h, p): shot(Transform3D(Basis.looking_at(h - Vector3.UP * 0.1 - p, Vector3.UP), p), 45, 2.6, "done", Vector3(f.z, 0, -f.x) * -0.18)
## Getting in: seen from beside the front wheel, then the camera goes back behind the vehicle. Any key for driving ends it.
func board(v: Vehicle) -> void:
	if not on() or main.cam.view == 2 or main.traffic.law.stars() > 0 or v.spec.has("water") or v is Aeroplane or main.life.room: return
	if main.race.active() or robbing(): return
	var b := v.global_transform.basis; var c := v.global_position + Vector3.UP * 0.95; var S: Vector3 = v.size
	for sd in [1.0, -1.0]:
		var p: Vector3 = v.global_position + b.x * sd * (S.x * 0.5 + 1.7) + b.z * (S.z * 0.5 + 0.9) + Vector3.UP * 0.75
		if clear_(c, p): shot(Transform3D(Basis.looking_at(c - p, Vector3.UP), p), 50, 1.25, "door", b.z * -0.35); return
func leave(v: Vehicle) -> void:
	if not on() or main.cam.view == 2 or main.traffic.law.stars() > 0 or v.spec.has("water") or v is Aeroplane or main.race.active() or robbing(): return
	var P := eyes(main.player); var b := v.global_transform.basis; var p := v.global_position + b.z * (v.size.z * 0.5 + 2.0) + (P - v.global_position).slide(b.z).normalized() * 1.6 + Vector3.UP * 0.4
	if clear_(P, p): shot(Transform3D(Basis.looking_at(P - Vector3.UP * 0.25 - p, Vector3.UP), p), 48, 0.9, "out", Vector3.UP * 0.12)
func _process(dt: float) -> void:
	_t += dt; if _left > 0: _left -= dt; if _left <= 0: want = false
	if want and last in ["door", "out", "done"] and (GameInput.move_vector().length() > 0.2 or GameInput.throttle() > 0.1 or not on()): want = false
	if want and not on(): want = false
	k = move_toward(k, 1.0 if want else 0.0, dt / LONG)
	if k > 0:
		_x.origin += _drift * dt; var C: Camera3D = main.cam.cam; var e := ease_(k); var a := C.global_transform
		C.global_transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(_x.basis.get_rotation_quaternion(), e)), a.origin.lerp(_x.origin, e)); C.fov = lerpf(C.fov, _fov, e)
	_scene(dt); _music(dt); _town(dt)

# --- music ------------------------------------------------------------------------------------------
## What fits now: [piece, loudness]. Most of the time a street needs no music at all.
func mood_now() -> Array:
	if main.state != main.PLAY or main.phone.song >= 0: return ["", 0.0]
	var L: Law = main.traffic.law; if L.stars() >= 2: return ["song_chase", 0.42]
	if main.race.active(): return ["song_beat", 0.40]
	if L.stars() == 1 or GameState.health < 22 or robbing(): return ["song_tense", 0.45]
	var hd: float = GameState.hour; if hd >= 4.8 and hd < 6.7 and Weather.rain < 0.4 and hymn() > 0.0: return ["suprabhatam", hymn()]
	if main.life.room: return ["song_flute", 0.16] if main.life.room.f.t == "temple" else ["", 0.0]
	var h: float = GameState.hour
	if h >= 5.2 and h < 7.2 and Weather.rain < 0.2: return ["song_dawn", 0.22]
	if Weather.rain > 0.5 and not main.player.vehicle: return ["song_flute", 0.13]
	if main.player.vehicle and World.night > 0.6 and absf(main.player.vehicle.speed) > 8: return ["song_night", 0.20]
	return ["", 0.0]
## The morning hymn comes from the loudspeaker of the nearest temple: loud before it, faint two streets away, soft at home.
var _hy := [0.0, -9.0]
func hymn() -> float:
	if _t - _hy[1] < 1.0: return _hy[0]
	_hy[1] = _t; var v := 0.0; if main.life.room: v = 0.16 if main.life.room.kind in ["home", "flat", "villa", "pent"] else 0.0; _hy[0] = v; return v
	var p: Vector3 = main.player.global_position; var d := 999.0; for f in World.P.head.get("facilities", []): if f.t == "temple": d = minf(d, Vector2(f.p[0] - p.x, f.p[2] - p.z).length())
	var ts := TempleSite.here(main); if ts: d = minf(d, Vector2(ts.global_position.x - p.x, ts.global_position.z - p.z).length())
	v = 0.5 * clampf(1.0 - d / 190.0, 0.0, 1.0); _hy[0] = v if v > 0.03 else 0.0; return _hy[0]
func _music(dt: float) -> void:
	var q := mood_now(); var to: float = float(q[1]) * float(Settings.v.music) if q[0] == piece else 0.0
	vol = move_toward(vol, to, dt * 0.16); if vol <= 0.001 and q[0] != piece: piece = q[0]; _a.stop(); if piece != "": _a.stream = Sfx.stream(piece); _a.play()
	_a.volume_db = linear_to_db(maxf(vol, 0.0002))
	if piece == "" and _a.playing: _a.stop()

# --- the sounds of a town -----------------------------------------------------------------------------
func sounds() -> Array: return HILL if World.P and World.P.head.kind in ["hill", "hills", "forest", "island", "ruins"] else TOWN.get(World.P.head.state if World.P else "", TOWN["Tamil Nadu"])
func _town(dt: float) -> void:
	_next -= dt; if _next > 0 or main.state != main.PLAY or main.life.room or World.P == null: return
	_next = randf_range(7, 19); var h: float = GameState.hour; var L := sounds().filter(func(q): return h >= q[2] and h < q[3] and not (q[0] == "wind")); if L.is_empty(): return
	var q: Array = L[randi() % L.size()]; var a := randf() * TAU; Sfx.at(q[0], main.player.global_position + Vector3(cos(a) * 16, 4, sin(a) * 16), q[1] + linear_to_db(maxf(0.01, Settings.v.vol_city)) + 8.0, randf_range(0.94, 1.05))
