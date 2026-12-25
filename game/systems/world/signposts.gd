class_name Signposts extends Node3D
## Street name plates at the corners, green direction boards before the big junctions, and the usual round and three-cornered road signs.
## The names are those of the open map; a street without a name there gets no plate. Only the signs near the player exist.
const NEAR := 170.0
const WORDS := {
	"Tamil Nadu": {"street": "தெரு", "road": "சாலை", "salai": "சாலை", "theru": "தெரு", "main": "பிரதான", "nagar": "நகர்", "north": "வடக்கு", "south": "தெற்கு", "east": "கிழக்கு", "west": "மேற்கு", "anna": "அண்ணா", "gandhi": "காந்தி", "nehru": "நேரு", "beach": "கடற்கரை", "temple": "கோவில்", "kovil": "கோவில்", "koil": "கோவில்", "church": "தேவாலய", "school": "பள்ளி", "college": "கல்லூரி", "market": "சந்தை", "station": "நிலைய", "new": "புதிய", "old": "பழைய", "car": "தேர்", "kamarajar": "காமராஜர்", "bharathi": "பாரதி", "first": "முதல்", "1st": "1வது", "2nd": "2வது", "3rd": "3வது", "4th": "4வது", "5th": "5வது", "cross": "குறுக்கு", "bypass": "புறவழி", "hospital": "மருத்துவமனை"},
	"Kerala": {"road": "റോഡ്", "street": "തെരുവ്", "main": "മെയിൻ", "beach": "ബീച്ച്", "gandhi": "ഗാന്ധി", "station": "സ്റ്റേഷൻ", "temple": "ക്ഷേത്രം", "church": "പള്ളി", "market": "മാർക്കറ്റ്", "bypass": "ബൈപാസ്", "nagar": "നഗർ"},
	"Karnataka": {"road": "ರಸ್ತೆ", "street": "ಬೀದಿ", "main": "ಮುಖ್ಯ", "cross": "ಅಡ್ಡ", "gandhi": "ಗಾಂಧಿ", "nagar": "ನಗರ", "market": "ಮಾರುಕಟ್ಟೆ", "station": "ನಿಲ್ದಾಣ", "temple": "ದೇವಸ್ಥಾನ", "1st": "1ನೇ", "2nd": "2ನೇ", "3rd": "3ನೇ", "4th": "4ನೇ", "5th": "5ನೇ"},
	"Telangana": {"road": "రోడ్డు", "street": "వీధి", "main": "ప్రధాన", "gandhi": "గాంధీ", "nagar": "నగర్", "market": "మార్కెట్", "station": "స్టేషన్", "temple": "గుడి"},
	"hi": {"road": "मार्ग", "marg": "मार्ग", "street": "गली", "gali": "गली", "main": "मुख्य", "gandhi": "गांधी", "nehru": "नेहरू", "nagar": "नगर", "bazar": "बाज़ार", "bazaar": "बाज़ार", "market": "बाज़ार", "station": "स्टेशन", "temple": "मंदिर", "mandir": "मंदिर", "chowk": "चौक", "new": "नया", "old": "पुराना", "ring": "रिंग"},
}
const PLACES := {"rail": "Railway Station", "bus": "Bus Stand", "hospital": "Hospital", "airport": "Airport", "beach": "Beach", "mall": "Shopping Mall", "metro": "Metro", "college": "College", "police": "Police Station", "temple": "Temple", "fuel": "Petrol Bunk"}
const BLUE := Color(0.03, 0.17, 0.42)
const GREEN := Color(0.01, 0.29, 0.16)
var main: Node
var up := {}                 # street node -> what stands there
var _todo := []
var _last := Vector3.INF
var _key := ""
var _goals := []
## The second line in the script of the state, only when every word is known: a half translated plate would be worse than none.
static func local(n: String, state: String) -> String:
	var d: Dictionary = WORDS.get(state, WORDS.Telangana if state == "Andhra Pradesh" else (WORDS["Tamil Nadu"] if state == "Puducherry" else (WORDS.hi if state in ["Delhi", "Uttar Pradesh", "Rajasthan", "Maharashtra"] else {}))); var o := []
	for w in n.to_lower().replace(".", " ").replace("-", " ").split(" ", false):
		if d.has(w): o.append(d[w])
		elif w.is_valid_int(): o.append(w)
		else: return ""
	return " ".join(o)
func _process(_dt: float) -> void:
	if main.state != main.PLAY or World.P == null or main.life.room: return
	if _key != World.P.id: _key = World.P.id; clear()
	var p: Vector3 = main.player.global_position
	if _last == Vector3.INF or _last.distance_to(p) > 35.0: _last = p; _look(p)
	if not _todo.is_empty(): var n: int = _todo.pop_back(); up[n] = _corner(n)
func clear() -> void:
	for n in up: if is_instance_valid(up[n]): up[n].queue_free()
	up.clear(); _todo.clear(); _last = Vector3.INF; _goals.clear()
	for t in PLACES: for f in main.life.facilities(): if f.t == t: _goals.append([PLACES[t], Life.front(f, 2.0)])
func _look(p: Vector3) -> void:
	var P := World.P
	for n in up.keys(): if P.npos[n].distance_to(p) > NEAR * 1.4: if is_instance_valid(up[n]): up[n].queue_free()
	for n in up.keys(): if P.npos[n].distance_to(p) > NEAR * 1.4: up.erase(n)
	_todo.clear(); var seen := {}
	for x in range(floori((p.x - NEAR) / 50), floori((p.x + NEAR) / 50) + 1): for z in range(floori((p.z - NEAR) / 50), floori((p.z + NEAR) / 50) + 1):
		for e in P.grid.get(Vector2i(x, z), []): for k in 2: seen[P.enode(e, k)] = true
	for n in seen: if not up.has(n) and P.nodes.get(n, []).size() >= 3 and P.npos[n].distance_to(p) < NEAR: _todo.append(n)
	_todo.sort_custom(func(a, b): return P.npos[a].distance_to(p) > P.npos[b].distance_to(p))
## A place beside street e, s metres from the junction, on the left of somebody who comes towards it.
func _side(e: int, end: int, s: float, extra: float) -> Array:
	var P := World.P; if P.ebridge(e) or P.elen[e] < s + 2.0: return []
	var a := P.along(e, s if end == 0 else P.elen[e] - s); var d: Vector3 = a[1] * (-1.0 if end == 0 else 1.0); var q: Vector3 = a[0] - d.cross(Vector3.UP).normalized() * (P.ewidth(e) / 2 + extra)
	if P.on_road(q, 0.15) or Arrive.inside(P, q): return []
	q.y = P.height(q.x, q.z); return [q, d]
func _corner(n: int) -> Node3D:
	var P := World.P; var o := Node3D.new(); add_child(o); var names := {}; var big := 9; var r := RandomNumberGenerator.new(); r.seed = n * 7919 + 13
	for k in P.nodes[n]: var e: int = k / 2; if P.ename(e) != "" and P.ecls(e) <= 5: names[P.ename(e)] = k
	for k in P.nodes[n]: big = mini(big, P.ecls(k / 2))
	if not names.is_empty(): _plates(o, n, names)
	# before a junction of a main street: where the ways lead to
	for k in P.nodes[n]:
		var e: int = k / 2; var end: int = k % 2; if P.eoneway(e) and end == 0: continue
		var large: bool = P.ecls(e) <= 2 and P.elen[e] > 45.0; if not large and not (P.ecls(e) <= 4 and P.elen[e] > 40.0 and r.randf() < 0.45): continue
		var s := _side(e, end, minf(38.0, P.elen[e] * 0.7) if large else minf(26.0, P.elen[e] * 0.6), 0.9 if large else 0.55); if s.is_empty(): continue
		if large: _direction(o, s, n)
		else: _sign(o, s, r)
	return o
func _mesh(o: Node3D, b: MeshBuilder, at: Vector3, yaw: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 190; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.add_child(m); m.position = at; m.rotation.y = yaw; return m
func _write(m: Node3D, t: String, w: float, h: float, at: Vector3, yaw := 0.0, c := Color(1, 1, 0.97), far := 70.0) -> void: var l: Label3D = main.hubs._text(t, w, h, c, 0.01); l.position = at; l.rotation.y = yaw; l.visibility_range_end = far; m.add_child(l)
func _plates(o: Node3D, n: int, names: Dictionary) -> void:
	var P := World.P; var at := []
	for k in P.nodes[n]: if at.is_empty(): at = _side(k / 2, k % 2, 3.0 + P.ewidth(k / 2) * 0.5, 0.45)
	if at.is_empty(): return
	var b := MeshBuilder.new(); b.lathe("paint", Vector3.ZERO, [Vector2(0.038, 0), Vector2(0.038, 2.95), Vector2(0, 3.0)], 7, Color(0.62, 0.63, 0.64)); var m := _mesh(o, b, at[0], 0.0); var y := 2.75
	for t in names.keys().slice(0, 2):
		var e: int = names[t] / 2; var a := P.along(e, 1.0 if names[t] % 2 == 0 else P.elen[e] - 1.0); var d: Vector3 = a[1]; var sub := local(t, P.head.state); var H := 0.34 if sub != "" else 0.24; var W := clampf(0.45 + t.length() * 0.085, 0.9, 1.9); var g := MeshBuilder.new()
		g.box("signpaint", Vector3(W / 2 + 0.04, 0, 0), Vector3(W, H, 0.025), Color(0.95, 0.95, 0.93), "fblrtd"); for s in [-1, 1]: g.box("signpaint", Vector3(W / 2 + 0.04, 0, s * 0.012), Vector3(W - 0.04, H - 0.04, 0.008), BLUE, "fb")
		var q := MeshInstance3D.new(); q.mesh = g.commit(); q.position.y = y; q.rotation.y = atan2(-d.z, d.x) + (0.0 if names[t] % 2 == 0 else PI); q.visibility_range_end = 120; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q)
		for s in [1, -1]:
			_write(q, t, W - 0.12, H * (0.42 if sub != "" else 0.62), Vector3(W / 2 + 0.04, H * 0.20 if sub != "" else 0.0, s * 0.018), 0.0 if s > 0 else PI, Color(1, 1, 0.97), 45); if sub != "": _write(q, sub, W - 0.12, H * 0.40, Vector3(W / 2 + 0.04, -H * 0.22, s * 0.018), 0.0 if s > 0 else PI, Color(1, 1, 0.97), 45)
		y -= H + 0.05
func _direction(o: Node3D, s: Array, n: int) -> void:
	var P := World.P; var d: Vector3 = s[1]; var c: Vector3 = P.npos[n]; var L := []
	for g in _goals:
		if L.size() >= 3: break
		var air: float = g[1].distance_to(c); if air < 90 or air > 2600: continue
		var w: PackedVector3Array = P.route(c, g[1]); if w.size() < 3: continue
		var far := 0.0; var f := Vector3.ZERO
		for i in range(1, w.size()): far += w[i].distance_to(w[i - 1]); if f == Vector3.ZERO and far > 14.0: f = (w[i] - c); f.y = 0; f = f.normalized()
		var side := f.dot(d.cross(Vector3.UP)); var ar := "↑" if f.dot(d) > 0.72 else ("→" if side > 0 else "←"); if f.dot(d) < -0.8: continue
		if not L.any(func(q): return q[1] == g[0]): L.append([ar, g[0], far])
	if L.is_empty(): return
	var H := 0.42 * L.size() + 0.16; var W := 3.1; var y := 2.35 + H / 2; var b := MeshBuilder.new(); for x in [-1.05, 1.05]: b.lathe("paint", Vector3(x, 0, -0.06), [Vector2(0.05, 0), Vector2(0.05, y + H / 2)], 8, Color(0.55, 0.56, 0.58))
	b.box("signpaint", Vector3(0, y, 0), Vector3(W, H, 0.05), Color(0.94, 0.95, 0.93), "fblrtd"); b.box("signpaint", Vector3(0, y, 0.027), Vector3(W - 0.07, H - 0.07, 0.006), GREEN, "f")
	var m := _mesh(o, b, s[0] - d.cross(Vector3.UP).normalized() * 1.2, atan2(-d.x, -d.z)); m.set_meta("lines", L)
	for i in L.size(): var yy := y + H / 2 - 0.29 - i * 0.42; _write(m, L[i][0], 0.4, 0.34, Vector3(-W / 2 + 0.28, yy, 0.036), 0, Color(1, 1, 1), 110); _write(m, L[i][1], W - 1.35, 0.27, Vector3(-0.16, yy, 0.036), 0, Color(1, 1, 1), 110); _write(m, ("%.1f km" % (L[i][2] / 1000.0)) if L[i][2] >= 950 else "%d m" % (roundi(L[i][2] / 50.0) * 50), 0.62, 0.20, Vector3(W / 2 - 0.40, yy, 0.036), 0, Color(1, 0.9, 0.4), 110)
func _sign(o: Node3D, s: Array, r: RandomNumberGenerator) -> void:
	var d: Vector3 = s[1]; var b := MeshBuilder.new(); b.lathe("paint", Vector3.ZERO, [Vector2(0.032, 0), Vector2(0.032, 2.5)], 7, Color(0.62, 0.63, 0.64)); var near_ := ""; var t: String
	for g in _goals: if g[1].distance_to(s[0]) < 120.0 and g[0] in ["Hospital", "College"]: near_ = g[0]
	t = {"Hospital": "horn", "College": "school"}.get(near_, ["40", "30", "bump", "bend", "40"][r.randi() % 5]); var red := Color(0.78, 0.05, 0.05); var white := Color(0.96, 0.96, 0.94)
	var disc := func(rad: float, k: int, z: float, c: Color, turn: float) -> void: for i in k: var a := TAU * i / k + turn; var q := TAU * (i + 1) / k + turn; b.quad("signpaint", Vector3(0, 2.3, z), Vector3(cos(a) * rad, 2.3 + sin(a) * rad, z), Vector3(cos(q) * rad, 2.3 + sin(q) * rad, z), Vector3(0, 2.3, z), c)
	var tri := t in ["bump", "bend", "school"]; disc.call(0.36 if tri else 0.30, 3 if tri else 20, 0.040, red, PI / 2 if tri else 0.0); disc.call(0.25 if tri else 0.235, 3 if tri else 20, 0.045, white, PI / 2 if tri else 0.0); b.box("metal", Vector3(0, 2.3, 0.030), Vector3(0.10, 0.4, 0.01), Color(0.5, 0.5, 0.52), "b")
	if t == "bump": for i in 2: b.box("signpaint", Vector3(-0.055 + i * 0.11, 2.23, 0.050), Vector3(0.08, 0.045, 0.004), Color(0.03, 0.03, 0.03), "f")
	var m := _mesh(o, b, s[0], atan2(-d.x, -d.z)); m.set_meta("sign", t); if t != "bump": _write(m, {"horn": "NO\nHORN", "school": "SCHOOL", "bend": "↱"}.get(t, t), 0.20 if tri else 0.34, 0.16 if t == "school" else 0.22, Vector3(0, 2.26 if tri else 2.3, 0.052), 0, Color(0.03, 0.03, 0.03), 60)
