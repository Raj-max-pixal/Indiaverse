class_name Kids extends Node3D
## Children in the street: small groups with a grown-up on the way to school and back, and games in the late afternoon.
## They have no body for the physics and are in no list of targets. When there is shooting, a fight or a fast car near, they go inside at once.
class Walker extends Node3D:
	var rig: CharacterRig; var kid := false; var off := Vector3.ZERO
class Group extends Node3D:
	var folk: Array = []; var way := PackedVector3Array(); var s := 0.0; var pace := 1.15; var game := ""; var life := 90.0; var to := ""; var gone := false
var main: Node
var groups: Array = []
var _t := 2.0
var stats := {"school": 0, "home": 0, "play": 0, "hid": 0}
const SHIRT := Color(0.90, 0.92, 0.95)
const SKIRT := [Color(0.09, 0.12, 0.24), Color(0.30, 0.06, 0.08), Color(0.06, 0.24, 0.16)]
static func when(h: float, day: int) -> String:
	if day % 7 == 6: return "play" if h > 9 and h < 18.5 else ""
	if h > 7.4 and h < 8.8: return "school"
	if h > 15.4 and h < 16.8: return "home"
	return "play" if h > 16.8 and h < 18.8 else ""
func clear() -> void:
	for g in groups: g.queue_free()
	groups.clear()
func danger(p: Vector3) -> bool:
	if main.traffic.law.stars() > 0 or main.traffic.law.trouble > 0: return true
	if main.arms.id != "" and main.arms.drawn() and main.player.global_position.distance_to(p) < 45: return true
	var v: Vehicle = main.player.vehicle; if v and absf(v.speed) > 6 and v.global_position.distance_to(p) < 9: return true
	return main.traffic.people.any(func(n): return n.state == "fight" and n.global_position.distance_to(p) < 30)
func _walker(look: String, kid: bool, col: Color, uniform: bool) -> Walker:
	var w := Walker.new(); w.kid = kid; var t := {"skin": Npc.SKINS[randi() % 4], "kid": kid}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][randi() % Npc.LOOKS[look][k].size()]
	if kid and uniform: t["top"] = SHIRT; t["bottom"] = col
	w.rig = CharacterRig.make(look, t); w.add_child(w.rig); if kid: Kin.small(w.rig, randf_range(0.62, 0.78))
	if kid and uniform: w.rig.hold.call_deferred("bags")
	return w
func add(what: String) -> bool:
	var P := World.P; var p: Vector3 = main.player.global_position; var a := randf() * TAU; var from := P.roadside(p + Vector3(cos(a), 0, sin(a)) * randf_range(38, 70), 1.0 if randf() < 0.5 else -1.0, 1.2); if from.distance_to(p) < 24 or main.traffic._in_view(from) or absf(from.y - p.y) > 25 or danger(from): return false
	var g := Group.new(); var pal: Color = SKIRT[absi(hash(P.id)) % 3]
	if what == "play": g.game = ["tag", "cricket", "ring"][randi() % 3]; g.position = from
	else:
		var L: Array = main.life.facilities("school") + main.life.facilities("college"); var goal: Vector3 = Life.front(L[0]) if L.size() > 0 else p; if what == "home" or goal.distance_to(p) > 400: goal = p - (from - p)
		var r := P.route(from, goal); var pts := PackedVector3Array([from]); var d := 0.0
		for i in r.size() - 1:
			var n := maxi(1, int(r[i].distance_to(r[i + 1]) / 5.0)); for k in n: var q := r[i].lerp(r[i + 1], float(k) / n); d += r[i].distance_to(r[i + 1]) / n; if d < 150: var side := (r[i + 1] - r[i]).cross(Vector3.UP).normalized(); var w := P.nearest(q, 8, 3); q += side * ((P.ewidth(w[0]) / 2 if w[0] >= 0 else 3.0) + 1.1); q.y = World.ground(q + Vector3.UP * 0.6); if q.distance_to(pts[-1]) > 1.5: pts.append(q)
		if pts.size() < 5: g.free(); return false
		g.way = pts
	var n := 2 + randi() % 3; if g.game == "": var ad := _walker(["woman_sari", "man_shirt", "woman_kurta"][randi() % 3], false, pal, false); ad.off = Vector3(0.45, 0, 0); g.folk.append(ad)
	for i in n: var w := _walker(["man_tee", "woman_tee", "man_shirt"][randi() % 3], true, pal, what != "play"); w.off = Vector3(-0.35 + 0.35 * (i % 2), 0, -0.75 * int((i + 1) / 2.0)) if g.game == "" else Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * 1.6; g.folk.append(w)
	for w in g.folk: g.add_child(w)
	g.top_level = true; add_child(g); groups.append(g); stats[what] += 1; _place(g, 0.0, 0.02); return true
func _place(g: Group, _s: float, dt: float) -> void:
	if g.game != "":
		g.s += dt; for i in g.folk.size():
			var w: Walker = g.folk[i]; var a := TAU * i / g.folk.size(); var q := w.off; var act := "clap"
			match g.game:
				"tag": a += g.s * 0.9 + sin(g.s * 1.7 + i) * 0.5; q = Vector3(cos(a), 0, sin(a)) * (1.7 + 0.5 * sin(g.s * 1.3 + i * 2)); act = ""
				"ring": a += g.s * 0.45; q = Vector3(cos(a), 0, sin(a)) * 1.3; act = "clap"
				"cricket": act = ["bat", "clap", "look", "cheer"][i % 4]
			var d := q - w.position; d.y = 0; if d.length() > 0.004 and g.game != "cricket": w.rotation.y = atan2(d.x, d.z)
			else: w.rotation.y = atan2(-q.x, -q.z)
			w.rig.speed = clampf(d.length() / maxf(dt, 0.001), 0, 3.0) if g.game != "cricket" else 0.0; w.rig.act = act; q.y = World.ground(g.position + q + Vector3.UP * 0.6) - g.position.y; w.position = q; w.rig.animate(dt)
		return
	g.s += g.pace * dt; var L := 0.0; var n := g.way.size(); for i in n - 1:
		var l := g.way[i].distance_to(g.way[i + 1]); if g.s < L + l or i == n - 2:
			var f := clampf((g.s - L) / maxf(l, 0.01), 0, 1); var p := g.way[i].lerp(g.way[i + 1], f); var d := g.way[i + 1] - g.way[i]; g.position = p; g.rotation.y = lerp_angle(g.rotation.y, atan2(d.x, d.z), 1 - exp(-5 * dt)) if dt < 0.1 and g.s > 1 else atan2(d.x, d.z); if f >= 1.0: g.gone = true
			break
		L += l
	for w: Walker in g.folk: var at := g.position + Basis(Vector3.UP, g.rotation.y) * w.off; w.position = Vector3(w.off.x, World.ground(at + Vector3.UP * 0.7) - g.position.y, w.off.z); w.rig.speed = g.pace * (1.35 if w.kid else 1.0); w.rig.animate(dt)
func _process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	visible = main.life.room == null; if not visible: return
	var p: Vector3 = main.player.global_position
	for g: Group in groups.duplicate():
		g.life -= dt; var d := g.position.distance_to(p); if danger(g.position) and d < 60: g.gone = true; stats.hid += 1
		if g.gone or d > 95 or g.life < 0 and not main.traffic._in_view(g.position): groups.erase(g); g.queue_free(); continue
		if d < 45 or Engine.get_process_frames() % 3 == 0: _place(g, 0, dt if d < 45 else dt * 3)
	_t -= dt; if _t < 0:
		_t = 2.5; var w := when(GameState.hour, GameState.day); if w != "" and groups.size() < clampi(int(Settings.v.npcs) / 12, 1, 3) and main.player.vehicle == null and World.P.head.kind != "ruins": add(w)
