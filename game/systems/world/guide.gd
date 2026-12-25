class_name Guide extends Node3D
## So that you can see where you are going: name boards at your home and at houses to rent, a signpost on the street,
## and a floating name with the distance over your home and over the mark on the map.
const MINE := Color(0.02, 0.36, 0.20)
const RENT := Color(0.60, 0.30, 0.02)
var main: Node
var _root: Node3D
var _key := 0
var _t := 0.0
var _home := _tag(Color(0.62, 1.0, 0.70))
var _pin := _tag(Color(1.0, 0.78, 0.25))
var _lets: Array[Label3D] = [_tag(Color(1.0, 0.86, 0.62)), _tag(Color(1.0, 0.86, 0.62)), _tag(Color(1.0, 0.86, 0.62))]
static func _tag(c: Color) -> Label3D:
	var l := Label3D.new(); l.font = Style.font(false, 800); l.font_size = 44; l.outline_size = 14; l.outline_modulate = Color(0.05, 0.04, 0.06, 0.9); l.modulate = c; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.fixed_size = true; l.no_depth_test = true; l.pixel_size = 0.00072; l.shaded = false; l.render_priority = 20; l.outline_render_priority = 19; l.hide(); return l
func _ready() -> void:
	for l in [_home, _pin] + _lets: add_child(l)
func _process(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = 0.12; var on: bool = main.state == main.PLAY and World.P != null and main.life.room == null and not main.fly.on and not main.race.active() and not main.missions.talking()
	if World.P: var k := hash([World.P.id, GameState.home]); if k != _key: _key = k; _build()
	if not on: for l in [_home, _pin] + _lets: l.hide()
	if not on: return
	var p: Vector3 = main.player.global_position; var i := 0; _home.hide(); for l in _lets: l.hide()
	for f in main.life.homes():
		var mine: bool = main.life.is_mine(f)
		if mine: _put(_home, "MY HOME", Life.front(f, 0.0) + Vector3.UP * 4.3, p, 2000.0)
		elif i < _lets.size() and not f.get("sale", false): _put(_lets[i], "HOUSE TO RENT", Life.front(f, 0.0) + Vector3.UP * 4.3, p, 90.0); i += 1
	_pin.hide(); if GameState.pin == Vector2.INF or Place.at_latlon(GameState.pin) != World.P.id: return
	var q := World.P.from_latlon(GameState.pin); q.y = World.ground(q) + 4.3; if _home.visible and _home.global_position.distance_to(q) < 12: return
	_put(_pin, GameState.pin_name.get_slice(",", 0) if GameState.pin_name != "" else "Your mark", q, p, 5000.0)
func _put(l: Label3D, t: String, at: Vector3, p: Vector3, most: float) -> void:
	var d := Vector2(at.x - p.x, at.z - p.z).length(); if d > most or d < 5.0: return
	l.show(); l.global_position = at; l.text = t + ("\n%d m" % roundi(d) if d < 1000 else "\n%.1f km" % (d / 1000))
func _build() -> void:
	if _root: _root.queue_free()
	_root = Node3D.new(); add_child(_root)
	for f in main.life.homes(): if not f.get("own_place", false) and (not f.get("sale", false) or main.life.is_mine(f)): _board(f, main.life.is_mine(f))
func _text(t: String, w: float, h: float) -> Label3D: var l: Label3D = main.hubs._text(t, w, h, Color(1, 0.98, 0.90), 0.006); l.visibility_range_end = 160; return l
func _board(f: Dictionary, mine: bool) -> void:
	var P := World.P; var c := MINE if mine else RENT; var W := 3.2; var H := 1.05; var y := 3.05; var b := MeshBuilder.new()
	for o in main.life.facilities(): if Vector2(o.p[0] - f.p[0], o.p[2] - f.p[2]).length() < 5.0: y = 4.15      # above the board of a shop next door
	b.box("signpaint", Vector3(0, y, 0), Vector3(W + 0.16, H + 0.16, 0.08), Color(0.95, 0.90, 0.72), "fblrtd"); b.box("signpaint", Vector3(0, y, 0.02), Vector3(W, H, 0.10), c, "f")
	for x in [-W / 2 + 0.1, W / 2 - 0.1]: b.lathe("paint", Vector3(x, 0, -0.08), [Vector2(0.05, 0), Vector2(0.05, y + H / 2)], 8, Color(0.42, 0.43, 0.45))
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 260; _root.add_child(m); var yaw: float = f.yaw; m.basis = Basis(Vector3.UP, yaw); m.position = Life.at(f) - Vector3(sin(yaw), 0, cos(yaw)) * 0.35; m.position.y = P.height(m.position.x, m.position.z)
	var t := _text("MY HOME" if mine else "HOUSE TO RENT", W - 0.3, H * 0.52); t.position = Vector3(0, y + H * 0.17, 0.08); m.add_child(t); var u := _text("Welcome" if mine else "₹%d a week  ·  ask here" % f.rent, W - 0.5, H * 0.27); u.position = Vector3(0, y - H * 0.29, 0.08); m.add_child(u)
	var n := P.nearest(Life.front(f, 2.0), 8, 4); if n[0] < 0: return      # a signpost at the edge of the street, read from both sides
	var a := P.along(n[0], n[1]); var o: Vector3 = Life.at(f) - a[0]; var s: Vector3 = a[1].cross(Vector3.UP).normalized(); if s.dot(o) < 0: s = -s
	for k in [3.0, -3.0, 5.0, -5.0, 0.0]:
		var e := P.along(n[0], clampf(n[1] + k, 0.5, maxf(0.5, P.elen[n[0]] - 0.5))); var q: Vector3 = e[0] + s * (P.ewidth(n[0]) / 2 + 0.25); if Arrive.inside(P, q) or P.on_road(q, 0.1): continue
		q.y = P.height(q.x, q.z); var g := MeshBuilder.new(); g.lathe("paint", Vector3.ZERO, [Vector2(0.04, 0), Vector2(0.04, 2.95)], 8, Color(0.42, 0.43, 0.45)); g.box("signpaint", Vector3(0, 2.6, 0), Vector3(1.5, 0.46, 0.05), c, "fblrtd")
		var h := MeshInstance3D.new(); h.mesh = g.commit(); h.visibility_range_end = 160; _root.add_child(h); h.basis = Basis(Vector3.UP, atan2(e[1].x, e[1].z)); h.position = q + s * -0.0
		for z in [1.0, -1.0]:
			var l := _text("", 1.4, 0.3); h.add_child(l); l.position = Vector3(0, 2.6, 0.03 * z); l.rotation.y = 0.0 if z > 0 else PI; var right: Vector3 = l.global_basis.x; var to: Vector3 = Life.at(f) - q; var w := "MY HOME" if mine else "TO RENT"
			l.text = w + "  →" if right.dot(to) > 0 else "←  " + w; l.pixel_size = minf(0.0032, 1.36 / maxf(1.0, l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 96).x))
		return
