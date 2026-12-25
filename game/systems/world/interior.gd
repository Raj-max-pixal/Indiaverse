class_name Interior extends Node3D
## Reusable rooms: one builder, many layouts (homes, shops, mall and cinema are in rooms.gd). A room stands far above the map, straight over its own door, and exists only while somebody is in it.
const UP_AT := 3000.0
const FLOOR := {"shed": "concrete", "den": "concrete", "bus": "plaster", "coach": "plaster", "plane": "cloth", "metro": "plaster", "gym": "plaster", "studio": "cloth", "club": "plaster"}
static var ROOM := {"motors": "motors", "tailor": "store", "hospital": "ward", "home": "home", "mall": "mall", "bank": "bank", "govt": "office", "office": "office", "police": "station", "gym": "gym", "radio": "studio", "club": "club", "games": "games", "workshop": "shed", "gang": "den", "dealer": "den", "ride_bus": "bus", "ride_train": "coach", "ride_plane": "plane", "ride_metro": "metro", "fire": "office", "library": "class", "school": "class", "college": "campus", "food": "food", "hotel": "lobby", "cinema": "cinema", "rail": "hall", "metro": "hall", "bus": "hall", "airport": "hall", "ferry": "hall"}
static var SIZE := {"bank": Vector3(14, 3.8, 12), "campus": Vector3(24, 3.6, 16), "motors": Vector3(18, 4.4, 13), "flat": Vector3(8.4, 2.8, 7.6), "villa": Vector3(16, 5.9, 13), "pent": Vector3(16, 3.0, 11), "lobby": Vector3(14, 3.6, 11), "hotelroom": Vector3(8.4, 2.8, 8.4), "station": Vector3(13, 3.2, 10), "gym": Vector3(12, 3.6, 10), "studio": Vector3(8, 3.0, 7), "club": Vector3(15, 4.6, 13), "games": Vector3(15, 3.6, 12), "shed": Vector3(11, 4.2, 9), "den": Vector3(9, 3.0, 8), "bus": Vector3(2.7, 2.35, 10.6), "coach": Vector3(3.3, 2.75, 15.0), "plane": Vector3(3.7, 2.35, 15.0), "metro": Vector3(2.9, 2.35, 18.0), "ward": Vector3(11, 3.3, 9), "home": Vector3(13.4, 2.95, 10.4), "store": Vector3(8.4, 3.3, 7.8), "mall": Vector3(35, 9.7, 19), "cinema": Vector3(17, 6.6, 19), "office": Vector3(10, 3.2, 8.5), "class": Vector3(9.5, 3.3, 9), "food": Vector3(9.5, 3.2, 9), "hall": Vector3(15, 4.4, 11)}
static var PAINT := {"campus": [Color(0.92, 0.90, 0.80), Color(0.40, 0.50, 0.60)], "motors": [Color(0.94, 0.94, 0.95), Color(0.8, 0.82, 0.85)], "flat": [Color(0.93, 0.91, 0.85), Color(0.9, 0.88, 0.8)], "villa": [Color(0.95, 0.94, 0.90), Color(0.9, 0.88, 0.84)], "pent": [Color(0.90, 0.89, 0.86), Color(0.85, 0.84, 0.8)], "lobby": [Color(0.92, 0.88, 0.80), Color(0.86, 0.80, 0.70)], "hotelroom": [Color(0.86, 0.80, 0.70), Color(0.8, 0.74, 0.64)], "station": [Color(0.90, 0.88, 0.80), Color(0.55, 0.16, 0.12)], "gym": [Color(0.24, 0.26, 0.30), Color(0.75, 0.34, 0.06)], "studio": [Color(0.24, 0.20, 0.26), Color(0.16, 0.13, 0.18)], "club": [Color(0.10, 0.06, 0.16), Color(0.07, 0.04, 0.12)], "games": [Color(0.24, 0.32, 0.30), Color(0.15, 0.22, 0.20)], "shed": [Color(0.70, 0.70, 0.66), Color(0.30, 0.36, 0.42)], "den": [Color(0.45, 0.40, 0.34), Color(0.28, 0.24, 0.20)], "bus": [Color(0.80, 0.82, 0.78), Color(0.10, 0.32, 0.30)], "coach": [Color(0.72, 0.78, 0.80), Color(0.16, 0.24, 0.40)], "plane": [Color(0.94, 0.94, 0.95), Color(0.84, 0.85, 0.88)], "metro": [Color(0.92, 0.93, 0.94), Color(0.80, 0.82, 0.85)], "ward": [Color(0.86, 0.92, 0.90), Color(0.45, 0.66, 0.62)], "home": [Color(0.95, 0.92, 0.85), Color(0.93, 0.89, 0.80)], "store": [Color(0.94, 0.93, 0.89), Color(0.88, 0.86, 0.81)], "mall": [Color(0.95, 0.94, 0.92), Color(0.86, 0.84, 0.80)], "cinema": [Color(0.20, 0.09, 0.12), Color(0.13, 0.06, 0.08)], "bank": [Color(0.92, 0.91, 0.86), Color(0.26, 0.46, 0.38)], "office": [Color(0.86, 0.87, 0.82), Color(0.44, 0.50, 0.56)], "class": [Color(0.90, 0.88, 0.74), Color(0.36, 0.54, 0.44)], "food": [Color(0.95, 0.84, 0.62), Color(0.66, 0.22, 0.12)], "hall": [Color(0.88, 0.86, 0.80), Color(0.60, 0.36, 0.18)]}
class Person extends Node3D:           # staff and customers: they stay at their place, and turn to whoever comes near
	var rig: CharacterRig; var act := ""; var yaw := 0.0; var sit := 0.0; var who := ""; var _t := randf() * 6.0; var player: Player; var lie := false; var go := Vector3.INF; var pace := 1.0; var drop := 0.36
	func _process(dt: float) -> void:
		if go != Vector3.INF:
			var w := go - position; w.y = 0; if w.length() < 0.08: go = Vector3.INF; rig.speed = 0
			else: position += w.limit_length(pace * dt); rotation.y = lerp_angle(rotation.y, atan2(w.x, w.z), 1 - exp(-8 * dt)); rig.speed = pace; rig.act = act; rig.animate(dt); return
		_t += dt; var d := player.global_position - global_position if player else Vector3.ZERO; var near := player != null and d.length() < 3.2 and sit == 0.0 and not lie; rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z) if near else yaw, 1 - exp(-4 * dt)); rig.act = ("talk" if fmod(_t, 9.0) < 4.0 else "") if near else act; rig.sit = sit; rig.position.y = -drop * sit; rig.animate(dt)
var f: Dictionary
var kind := ""
var spots: Array = []                  # [position, what, label]
var enter := Vector3.ZERO
var bed := Vector3.INF
var staff: Array[Person] = []
var _body := StaticBody3D.new()
var _b := MeshBuilder.new()
var _fans: Array[Node3D] = []
var _r := RandomNumberGenerator.new()
var _at := Transform3D()              # where the part being built stands in the room
var tvs: Array[TvSet] = []
var lamps: Array[OmniLight3D] = []     # in the order they were hung, for the switches (systems/living/house.gd)
var wins: Array = []                   # [where, width, height] of each window
var fan_any := true
static var OWN := ["bank", "campus", "motors", "home", "flat", "villa", "pent", "lobby", "hotelroom", "mall", "cinema", "store", "studio", "club", "games", "den", "bus", "coach", "plane", "metro"]      # rooms that hang their own lamps

static func make(fac: Dictionary) -> Interior:
	var i: Interior = RoomsCivic.fresh(fac); i.f = fac; i.kind = fac.rk if fac.has("rk") else ROOM.get(fac.t, "store" if Goods.SOLD.has(fac.t) else "office"); i._r.seed = hash("%s%d%d" % [fac.t, int(fac.p[0]), int(fac.p[2])]); i.position = Vector3(fac.p[0], UP_AT, fac.p[2]); i._build(); return i
func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _process(dt: float) -> void: for q in _fans: q.rotate_y(dt * 9.0 * q.get_meta("v", 1.0))
func _solid(c: Vector3, s: Vector3) -> void: var q := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; q.shape = x; q.transform = _at * Transform3D(Basis(), c); _body.add_child(q)
## A wall, floor or ceiling, darker towards its edges as light is in a real corner.
func _panel(m: String, o: Vector3, u: Vector3, v: Vector3, c: Color, edge := 0.55, dark := 0.62) -> void:
	var L := Vector2(u.length(), v.length()); var xs := [0.0, minf(edge, L.x / 2) / L.x, 1.0 - minf(edge, L.x / 2) / L.x, 1.0]; var ys := [0.0, minf(edge, L.y / 2) / L.y, 1.0 - minf(edge, L.y / 2) / L.y, 1.0]
	for i in 3:
		for j in 3:
			_b.quad(m, o + u * xs[i] + v * ys[j], o + u * xs[i + 1] + v * ys[j], o + u * xs[i + 1] + v * ys[j + 1], o + u * xs[i] + v * ys[j + 1], c); var s := _b.surf(m); var k := s.c.size() - 4; var n := 0
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: var out := int(q[0] in [0, 3]) + int(q[1] in [0, 3]); s.c[k + n] = c * [1.0, dark, dark * dark * 1.1][out]; s.c[k + n].a = 1; n += 1
func _shade(c: Vector3, s: Vector2, grow := 0.55) -> void: var h := (s + Vector2.ONE * grow) / 2; _b.quad("blob", Vector3(c.x - h.x, 0.012, c.z + h.y), Vector3(c.x + h.x, 0.012, c.z + h.y), Vector3(c.x + h.x, 0.012, c.z - h.y), Vector3(c.x - h.x, 0.012, c.z - h.y))
func _box(m: String, c: Vector3, s: Vector3, col: Color, solid := false, faces := "fblrtd") -> void: _b.box(m, c, s, col, faces, true); if solid: _solid(c, s); _shade(c, Vector2(s.x, s.z))
func _table(c: Vector3, s: Vector3, col: Color, m := "gloss") -> void:
	_b.box(m, c + Vector3(0, s.y - 0.02, 0), Vector3(s.x, 0.045, s.z), col, "fblrtd"); _b.box(m, c + Vector3(0, s.y - 0.09, 0), Vector3(s.x - 0.1, 0.09, s.z - 0.1), col.darkened(0.25), "fblrd")
	for x in [-1, 1]: for z in [-1, 1]: _b.box("paint", c + Vector3(x * (s.x / 2 - 0.05), s.y / 2 - 0.02, z * (s.z / 2 - 0.05)), Vector3(0.045, s.y - 0.04, 0.045), col.darkened(0.45), "fblr", true)
	_solid(c + Vector3(0, s.y / 2, 0), s); _shade(c, Vector2(s.x, s.z), 0.4)
func _chair(c: Vector3, yaw: float, col: Color) -> void:       # moulded plastic chair
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("gloss", Vector3(0, 0.44, 0), Vector3(0.44, 0.035, 0.42), col, "fblrtd"); for i in 4: _b.box("gloss", Vector3(-0.165 + i * 0.11, 0.68, -0.205 - 0.02), Vector3(0.075, 0.42, 0.022), col, "fblr"); _b.box("gloss", Vector3(0, 0.90, -0.228), Vector3(0.46, 0.07, 0.03), col, "fblrtd")
	for x in [-0.195, 0.195]:
		for z in [-0.185, 0.185]: _b.box("gloss", Vector3(x, 0.215, z), Vector3(0.04, 0.43, 0.04), col.darkened(0.15), "fblr", true)
		_b.box("gloss", Vector3(x * 1.12, 0.66, -0.02), Vector3(0.04, 0.03, 0.40), col, "fblrtd"); _b.box("gloss", Vector3(x * 1.12, 0.55, 0.16), Vector3(0.035, 0.22, 0.035), col, "fblr")
	_b.xf = _at; _shade(c, Vector2(0.44, 0.44), 0.3)
func _text(t: String, p: Vector3, yaw: float, w: float, h: float, c: Color) -> void:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 700); l.font_size = 72; l.outline_size = 0; l.modulate = c; l.double_sided = false; var s := l.font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 72); l.pixel_size = minf(w / maxf(s.x, 1), h / maxf(s.y, 1)); l.transform = _at * Transform3D(Basis(Vector3.UP, yaw), p); add_child(l)
func _who(p: Vector3, yaw: float, look: String, act := "", sit := 0.0, tint := {}) -> Person:
	var q := Person.new(); var t := {"skin": Npc.SKINS[_r.randi() % 4]}; for k in Npc.LOOKS[look]: t[k] = Npc.LOOKS[look][k][_r.randi() % Npc.LOOKS[look][k].size()]
	t.merge(tint, true); q.rig = CharacterRig.make(look, t); q.add_child(q.rig); yaw += _at.basis.get_euler().y; q.position = _at * p; q.yaw = yaw; q.rotation.y = yaw; q.act = act; q.sit = sit; q.set_meta("woman", look.begins_with("woman")); add_child(q); staff.append(q); return q
func _fan(p: Vector3) -> void:
	var b := MeshBuilder.new(); b.lathe("paint", Vector3(0, -0.06, 0), [Vector2(0, -0.05), Vector2(0.13, -0.03), Vector2(0.13, 0.05), Vector2(0.03, 0.09), Vector2(0.015, 0.42)], 14, Color(0.42, 0.30, 0.20))
	for i in 3: b.xf = Transform3D(Basis(Vector3.UP, i * TAU / 3) * Basis(Vector3.RIGHT, 0.14), Vector3.ZERO); b.box("paint", Vector3(0.38, -0.05, 0), Vector3(0.62, 0.012, 0.14), Color(0.50, 0.37, 0.25), "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.position = _at * (p - Vector3(0, 0.42, 0)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _fans.append(m)
func _light(p: Vector3, e := 1.0, r := 8.0) -> void: var l := OmniLight3D.new(); l.position = _at * p; l.light_energy = e; l.omni_range = r; l.light_color = Color(1, 0.95, 0.86); l.omni_attenuation = 1.1; l.shadow_enabled = false; add_child(l); lamps.append(l)
func _window(c: Vector3, w: float, h: float, yaw: float) -> void:
	wins.append([_at * Transform3D(Basis(Vector3.UP, yaw), c), w, h])
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("daylight", Vector3(0, 0, 0.012), Vector3(w, h, 0.01), Color(0.85, 0.93, 1.0), "f"); var g := Color(0.32, 0.22, 0.15)
	for x in [-w / 2, 0.0, w / 2]: _b.box("paint", Vector3(x, 0, 0.04), Vector3(0.055, h + 0.05, 0.05), g, "flrtd")
	for y in [-h / 2, h / 2]: _b.box("paint", Vector3(0, y, 0.04), Vector3(w + 0.05, 0.055, 0.05), g, "flrtd")
	for i in 7: _b.box("paint", Vector3(0, -h / 2 + h * (i + 1) / 8.0, 0.045), Vector3(w, 0.014, 0.014), g.darkened(0.3), "ft")
	_b.box("paint", Vector3(0, -h / 2 - 0.06, 0.09), Vector3(w + 0.24, 0.045, 0.18), Color(0.80, 0.78, 0.74), "flrtd"); _b.xf = _at

func _build() -> void:
	var S: Vector3 = SIZE[kind]; var C: Array = PAINT[kind]; var x := S.x / 2; var z := S.z / 2; var H := S.y; _body.collision_layer = 17; _body.collision_mask = 0; add_child(_body)
	_panel(FLOOR.get(kind, "tile"), Vector3(-x, 0, z), Vector3(S.x, 0, 0), Vector3(0, 0, -S.z), {"shed": Color(0.44, 0.44, 0.43), "den": Color(0.42, 0.38, 0.33), "bus": Color(0.30, 0.31, 0.32), "coach": Color(0.36, 0.38, 0.40), "plane": Color(0.24, 0.28, 0.38), "metro": Color(0.46, 0.48, 0.52), "gym": Color(0.20, 0.20, 0.22), "studio": Color(0.30, 0.25, 0.30), "club": Color(0.16, 0.13, 0.18), "home": Color(0.93, 0.89, 0.82), "mall": Color(0.95, 0.94, 0.92), "cinema": Color(0.26, 0.10, 0.12)}.get(kind, Color(0.90, 0.87, 0.81))); _panel("plaster" if not kind in OWN else "wallpaint", Vector3(-x, H, -z), Vector3(S.x, 0, 0), Vector3(0, 0, S.z), Color(0.93, 0.93, 0.91) if kind != "cinema" else Color(0.10, 0.06, 0.08), 0.8, 0.72)
	for q in [[Vector3(-x, 0, -z), Vector3(S.x, 0, 0)], [Vector3(x, 0, -z), Vector3(0, 0, S.z)], [Vector3(-x, 0, z), Vector3(0, 0, -S.z)], [Vector3(x, 0, z), Vector3(-S.x, 0, 0)]]:
		if kind == "metro" and absf(q[1].x) < 0.1: continue      # its side walls have real openings
		if kind in OWN: _panel("wallpaint", q[0], q[1], Vector3.UP * H, C[0], 0.7, 0.74); var sk: Vector3 = Vector3.UP.cross(q[1]).normalized() * 0.012; _b.quad("wood", q[0] + sk, q[0] + q[1] + sk, q[0] + q[1] + sk + Vector3.UP * 0.11, q[0] + sk + Vector3.UP * 0.11, C[1].darkened(0.6)); continue
		_panel("plaster", q[0] + Vector3.UP * 1.1, q[1], Vector3.UP * (H - 1.1), C[0], 0.6, 0.66); _panel("gloss", q[0], q[1], Vector3.UP * 1.1, C[1], 0.5, 0.60); var n: Vector3 = Vector3.UP.cross(q[1]).normalized() * -0.012; n = -n; _b.quad("gloss", q[0] + n, q[0] + q[1] + n, q[0] + q[1] + n + Vector3.UP * 0.12, q[0] + n + Vector3.UP * 0.12, C[1].darkened(0.55)); _b.quad("gloss", q[0] + n + Vector3.UP * 1.08, q[0] + q[1] + n + Vector3.UP * 1.08, q[0] + q[1] + n + Vector3.UP * 1.13, q[0] + n + Vector3.UP * 1.13, C[1].darkened(0.35))
	for q in [[Vector3(0, -0.5, 0), Vector3(S.x + 2, 1, S.z + 2)], [Vector3(0, H + 0.5, 0), Vector3(S.x + 2, 1, S.z + 2)], [Vector3(-x - 0.5, H / 2, 0), Vector3(1, H, S.z)], [Vector3(x + 0.5, H / 2, 0), Vector3(1, H, S.z)], [Vector3(0, H / 2, -z - 0.5), Vector3(S.x, H, 1)], [Vector3(0, H / 2, z + 0.5), Vector3(S.x, H, 1)]]: _solid(q[0], q[1])
	_b.box("wood", Vector3(0, 1.05, z - 0.03), Vector3(1.05, 2.1, 0.05), Color(0.55, 0.36, 0.22), "b"); for q in [[-0.58, 1.08, 0.10, 2.16], [0.58, 1.08, 0.10, 2.16], [0, 2.16, 1.26, 0.10]]: _b.box("wood", Vector3(q[0], q[1], z - 0.05), Vector3(q[2], q[3], 0.10), Color(0.36, 0.22, 0.13), "blrtd")
	_b.box("rail", Vector3(0.40, 1.02, z - 0.09), Vector3(0.05, 0.18, 0.06), Color(0.8, 0.7, 0.4), "blrtd"); _b.box("flat", Vector3(0, 0.008, z - 0.55), Vector3(1.1, 0.012, 0.62), Color(0.35, 0.16, 0.12), "tfblr"); spots.append([Vector3(0, 0, z - 0.6), "exit", "Go out"]); enter = Vector3(0, 0.05, z - 1.3)
	_b.box("paint", Vector3(0.95, 1.35, z - 0.02), Vector3(0.24, 0.16, 0.03), Color(0.92, 0.92, 0.88), "blrtd"); for i in 4: _b.box("paint", Vector3(0.87 + i * 0.05, 1.36, z - 0.04), Vector3(0.025, 0.06, 0.015), Color(0.2, 0.2, 0.2) if i > 0 else Color(0.8, 0.1, 0.1), "b")
	if kind in OWN: call("_" + kind, S); if staff.size() > 0: staff[0].who = f.get("staff", "")
	if kind in OWN: _at = Transform3D(); _commit(); return
	_commit(); var nx := maxi(1, roundi(S.x / 5.0)); for i in nx: var lx := -x + S.x * (i + 0.5) / nx; _b.box("room_light", Vector3(lx, H - 0.05, -z * 0.35), Vector3(1.25, 0.05, 0.09), Color(1, 0.98, 0.92), "fblrd"); _light(Vector3(lx, H - 0.55, -z * 0.35), 1.25, 9.0); if S.z > 8.6: _light(Vector3(lx, H - 0.55, z * 0.5), 0.8, 8.0); _b.box("room_light", Vector3(lx, H - 0.05, z * 0.5), Vector3(1.25, 0.05, 0.09), Color(1, 0.98, 0.92), "fblrd")
	for i in nx: _fan(Vector3(-x + S.x * (i + 0.5) / nx, H, 0.35))
	call("_" + kind, S); var who: String = f.get("staff", ""); if staff.size() > 0: staff[0].who = who
	_at = Transform3D(); _commit()
func _spot(p: Vector3, what: String, label: String, more = null) -> void: spots.append([_at * p, what, label, more, _at.basis.get_euler().y])
## Closes the mesh made so far, so that each part of a big room has its own lamps.
func _commit() -> void: var m := MeshInstance3D.new(); m.mesh = _b.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _b = MeshBuilder.new(); _b.xf = _at
func _counter(c: Vector3, w: float, col: Color, label: String, glass := false) -> void:
	_box("gloss", c + Vector3(0, 0.5, 0), Vector3(w, 1.0, 0.55), col, true); _b.box("gloss", c + Vector3(0, 1.02, 0.03), Vector3(w + 0.08, 0.05, 0.68), Color(0.24, 0.20, 0.18), "fblrtd"); _spot(c + Vector3(0, 0, 0.75), "counter", label)
	if glass:
		for i in int(w / 1.5) + 1: _b.box("rail", c + Vector3(-w / 2 + i * w / int(w / 1.5), 1.55, 0.1), Vector3(0.04, 1.0, 0.04), Color(0.7, 0.7, 0.7), "fblr")
		_b.box("rail", c + Vector3(0, 2.05, 0.1), Vector3(w, 0.05, 0.05), Color(0.7, 0.7, 0.7), "fblrtd"); _b.box("glass", c + Vector3(0, 1.62, 0.1), Vector3(w, 0.80, 0.01), Color(0.6, 0.75, 0.75, 0.15), "f")
func _desk_pc(c: Vector3, yaw := 0.0) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("paint", Vector3(0, 0.30, 0), Vector3(0.52, 0.32, 0.03), Color(0.06, 0.06, 0.07), "fblrtd"); _b.box("screen", Vector3(0, 0.30, 0.017), Vector3(0.48, 0.28, 0.004), Color(0.35, 0.55, 0.75), "f"); _b.box("paint", Vector3(0, 0.08, 0), Vector3(0.05, 0.16, 0.05), Color(0.1, 0.1, 0.1), "fblr"); _b.box("paint", Vector3(0, 0.01, 0.22), Vector3(0.42, 0.02, 0.14), Color(0.12, 0.12, 0.13), "fblrt"); _b.xf = _at
func _work(p: Vector3) -> void: spots.append([p, "work", "Work here"])
func _files(c: Vector3, yaw: float) -> void:
	_b.xf = _at * Transform3D(Basis(Vector3.UP, yaw), c); _b.box("paint", Vector3(0, 0.95, 0), Vector3(0.95, 1.9, 0.42), Color(0.46, 0.50, 0.50), "fblrt", true); for i in 4: _b.box("paint", Vector3(0, 0.28 + i * 0.45, 0.215), Vector3(0.88, 0.40, 0.02), Color(0.55, 0.59, 0.58), "fblrtd"); _b.box("rail", Vector3(0, 0.36 + i * 0.45, 0.24), Vector3(0.16, 0.025, 0.03), Color(0.8, 0.8, 0.8), "ftd")
	_b.xf = _at; _solid(c + Vector3(0, 0.95, 0), Vector3(0.95, 1.9, 0.95) if absf(sin(yaw)) > 0.5 else Vector3(0.95, 1.9, 0.42)); _shade(c, Vector2(0.95, 0.5) if absf(sin(yaw)) < 0.5 else Vector2(0.5, 0.95))
func _bed_at(c: Vector3, col: Color, steel := true) -> void:
	var fr := Color(0.86, 0.88, 0.90) if steel else Color(0.38, 0.22, 0.13); var mt := "paint" if steel else "wood"
	_b.box(mt, c + Vector3(0, 0.36, 0), Vector3(0.95, 0.07, 2.0), fr, "fblrtd"); _b.box("cloth", c + Vector3(0, 0.47, 0), Vector3(0.90, 0.16, 1.92), Color(0.93, 0.93, 0.91), "fblrt", true); _b.box("cloth", c + Vector3(0, 0.555, 0.32), Vector3(0.94, 0.05, 1.28), col, "fblrt"); _b.box("cloth", c + Vector3(0, 0.60, -0.76), Vector3(0.60, 0.12, 0.34), Color(0.97, 0.97, 0.96), "fblrt", true)
	for e in [[-1.0, 1.05], [1.0, 0.78]]:
		for x in [-0.45, 0.45]: _b.box(mt, c + Vector3(x, e[1] / 2, e[0]), Vector3(0.05, e[1], 0.05), fr, "fblrt", true)
		for y in ([0.62, 0.80, e[1]] if steel else [0.70, 0.88]): _b.box(mt, c + Vector3(0, minf(y, e[1]), e[0]), Vector3(0.90, 0.04 if steel else 0.16, 0.035), fr, "fblrtd")
	_solid(c + Vector3(0, 0.3, 0), Vector3(0.95, 0.6, 2.0)); _shade(c, Vector2(0.95, 2.0))

func _ward(S: Vector3) -> void:
	var z := S.z / 2; for i in 4:
		var c := Vector3(-S.x / 2 + 1.1 + i * 2.05, 0, -z + 1.12); _bed_at(c, [Color(0.55, 0.75, 0.78), Color(0.62, 0.80, 0.66)][i % 2]); _box("gloss", c + Vector3(0.85, 0.36, -0.75), Vector3(0.42, 0.72, 0.42), Color(0.88, 0.89, 0.88), true); _b.lathe("rail", c + Vector3(-0.68, 0, -0.75), [Vector2(0.18, 0), Vector2(0.16, 0.03), Vector2(0.015, 0.06), Vector2(0.015, 1.75)], 8, Color(0.8, 0.8, 0.82)); _b.box("gloss", c + Vector3(-0.68, 1.60, -0.75), Vector3(0.11, 0.22, 0.05), Color(0.80, 0.90, 0.92), "fblrtd")
		_b.box("cloth", c + Vector3(1.02, 1.25, 0.1), Vector3(0.03, 1.7, 1.9), Color(0.42, 0.68, 0.64), "lrfb", true); _b.box("rail", c + Vector3(1.02, 2.12, 0.1), Vector3(0.03, 0.03, 2.1), Color(0.8, 0.8, 0.8), "fblrtd"); if i < 3: _window(c + Vector3(1.0, 1.95, -1.12), 1.0, 1.0, 0)
	bed = Vector3(-S.x / 2 + 1.1, 0.56, -z + 1.12); var p := _who(Vector3(-S.x / 2 + 1.1 + 2 * 2.05, 0.60, -z + 2.0), PI, "man_veshti"); p.lie = true; p.rig.down = 1.0; p.rig.rotation.x = -PI / 2
	_counter(Vector3(3.2, 0, 1.6), 3.0, Color(0.90, 0.92, 0.92), "Ask the nurse"); _desk_pc(Vector3(3.9, 1.05, 1.55), PI); _b.box("signpaint", Vector3(3.2, 2.45, 1.6), Vector3(2.0, 0.42, 0.05), Color(0.70, 0.08, 0.08), "fblrtd"); _text("RECEPTION", Vector3(3.2, 2.45, 1.635), 0, 1.7, 0.26, Color.WHITE)
	_who(Vector3(3.0, 0, 0.75), 0, "woman_kurta", "", 0, {"top": Color(0.96, 0.97, 0.98), "bottom": Color(0.94, 0.95, 0.96), "accent": Color(0.9, 0.93, 0.95)}); _who(Vector3(-2.4, 0, -1.2), PI, "man_shirt", "read", 0, {"top": Color(0.95, 0.96, 0.97), "bottom": Color(0.20, 0.22, 0.28)}); _work(Vector3(1.0, 0, 1.0))
	_spot(Vector3(-2.4, 0, -0.35), "doctor", "See the doctor"); _spot(bed + Vector3(1.0, -0.56, 1.5), "ward", "Stay for the night · ₹400"); _pharm(Vector3(S.x / 2 - 1.35, 0, -z + 1.75))
	for i in 4: _chair(Vector3(-S.x / 2 + 0.45, 0, 0.9 + i * 0.62), PI / 2, Color(0.20, 0.42, 0.62)); _who(Vector3(-S.x / 2 + 0.55, 0, 1.52), PI / 2, "woman_sari", "", 1.0)
## The medicine counter of the hospital.
func _pharm(c: Vector3) -> void:
	_counter(c, 2.3, Color(0.88, 0.94, 0.92), "Buy medicines"); spots[-1][1] = "pharm"; _box("gloss", c + Vector3(0, 1.0, -1.5), Vector3(2.2, 2.0, 0.34), Color(0.92, 0.95, 0.95), true)
	for y in 4: for i in 9: _b.box("gloss", c + Vector3(-0.94 + i * 0.235, 0.42 + y * 0.46, -1.32), Vector3(0.17, 0.12 + 0.04 * ((i + y) % 3), 0.05), [Color(0.80, 0.16, 0.14), Color(0.16, 0.42, 0.72), Color(0.95, 0.95, 0.93), Color(0.20, 0.58, 0.36), Color(0.95, 0.72, 0.18)][(i * 2 + y) % 5], "fblrt")
	_b.box("signpaint", c + Vector3(0, 2.45, -1.62), Vector3(1.9, 0.38, 0.05), Color(0.06, 0.42, 0.24), "f"); _text("PHARMACY", c + Vector3(0, 2.45, -1.585), 0, 1.6, 0.24, Color.WHITE); _who(c + Vector3(0.2, 0, -0.75), 0, "woman_kurta", "", 0, {"top": Color(0.93, 0.96, 0.95)})
func _bank(S: Vector3) -> void:
	var z := S.z / 2; _counter(Vector3(-1.2, 0, -z + 2.0), 6.0, Color(0.52, 0.36, 0.24), "Counter", true); for i in 3: _desk_pc(Vector3(-3.4 + i * 2.1, 1.05, -z + 1.85), PI); _who(Vector3(-3.0 + i * 2.1, 0, -z + 1.05), 0, ["man_shirt", "woman_sari", "man_shirt"][i])
	_b.box("signpaint", Vector3(-1.2, 2.72, -z + 0.03), Vector3(5.4, 0.5, 0.04), Color(0.05, 0.28, 0.18), "f"); _text(Life.shop_name(f), Vector3(-1.2, 2.72, -z + 0.06), 0, 4.8, 0.32, Color(1, 0.9, 0.6)); _files(Vector3(3.2, 0, -z + 0.25), 0); _files(Vector3(4.2, 0, -z + 0.25), 0); for i in 5: _chair(Vector3(S.x / 2 - 0.45, 0, -0.6 + i * 0.6), -PI / 2, Color(0.45, 0.47, 0.50)); _who(Vector3(S.x / 2 - 0.55, 0, 0.6), -PI / 2, "man_veshti", "read", 1.0); _work(Vector3(2.6, 0, -z + 2.0))
	_box("paint", Vector3(-S.x / 2 + 0.45, 0.85, 1.6), Vector3(0.7, 1.7, 0.75), Color(0.12, 0.30, 0.50), true); _b.box("screen", Vector3(-S.x / 2 + 0.81, 1.25, 1.6), Vector3(0.01, 0.32, 0.42), Color(0.35, 0.65, 0.85), "r"); _text("ATM", Vector3(-S.x / 2 + 0.82, 1.56, 1.6), PI / 2, 0.4, 0.14, Color.WHITE); spots.append([Vector3(-S.x / 2 + 1.4, 0, 1.6), "atm", "Use the ATM"])
func _office(S: Vector3) -> void:
	var z := S.z / 2; for i in 4: var c := Vector3(-3.4 + (i % 2) * 2.7, 0, -z + 1.6 + int(i / 2) * 2.3); _table(c, Vector3(1.5, 0.75, 0.7), Color(0.58, 0.42, 0.28), "wood"); _desk_pc(c + Vector3(0.2, 0.76, 0.05), PI); _b.box("cloth", c + Vector3(-0.5, 0.79, 0), Vector3(0.24, 0.05 + 0.05 * i, 0.32), Color(0.88, 0.82, 0.66), "fblrt"); _chair(c + Vector3(0, 0, -0.65), 0, Color(0.16, 0.16, 0.18)); if i != 1: _who(c + Vector3(0, 0, -0.60), 0, ["man_shirt", "", "woman_kurta", "man_shirt"][i], "scroll", 1.0)
	for i in 4: _files(Vector3(1.6 + i * 0.98, 0, -z + 0.25), 0)
	_counter(Vector3(3.0, 0, 0.3), 2.8, Color(0.50, 0.40, 0.32), "Enquiry"); staff.reverse(); _who(Vector3(3.0, 0, -0.6), 0, "man_shirt", "", 0, {"top": Color(0.62, 0.50, 0.30), "bottom": Color(0.58, 0.46, 0.28)} if f.t == "police" else {}); staff.reverse(); _work(Vector3(1.0, 0, 0.4)); _window(Vector3(-S.x / 2, 1.8, 0.4), 1.5, 1.1, PI / 2); _window(Vector3(-S.x / 2, 1.8, -2.4), 1.5, 1.1, PI / 2)
func _class(S: Vector3) -> void:
	var z := S.z / 2; _b.box("wood", Vector3(-0.6, 1.72, -z + 0.03), Vector3(4.6, 1.42, 0.05), Color(0.40, 0.25, 0.15), "fblrtd"); _b.box("flat", Vector3(-0.6, 1.72, -z + 0.062), Vector3(4.4, 1.24, 0.01), Color(0.06, 0.15, 0.11), "f"); var chalk: String = ["a² + b² = c²", "Water cycle", "Today: fractions", "The Himalaya"][_r.randi() % 4]; _text(chalk, Vector3(-0.8, 1.9, -z + 0.08), 0, 2.2, 0.42, Color(0.9, 0.92, 0.88)); _text("Date: %d" % (GameState.day + 1), Vector3(1.1, 2.2, -z + 0.08), 0, 0.5, 0.12, Color(0.9, 0.9, 0.85))
	_table(Vector3(2.9, 0, -z + 1.5), Vector3(1.3, 0.78, 0.65), Color(0.52, 0.34, 0.20), "wood"); spots.append([Vector3(2.0, 0, -z + 1.7), "counter", "Talk to the teacher"]); _who(Vector3(0.9, 0, -z + 1.2), 0, "woman_sari", "point"); _work(Vector3(-1.6, 0, -z + 1.5))
	for r in 3:
		for q in 3:
			var c := Vector3(-3.0 + q * 2.6, 0, -0.6 + r * 1.45); if r == 2 and q == 1: continue
			_table(c, Vector3(1.5, 0.70, 0.40), Color(0.60, 0.42, 0.26), "wood"); _b.box("wood", c + Vector3(0, 0.42, 0.55), Vector3(1.5, 0.05, 0.28), Color(0.55, 0.38, 0.23), "fblrtd"); for sx in [-0.6, 0.6]: _b.box("wood", c + Vector3(sx, 0.2, 0.55), Vector3(0.05, 0.4, 0.24), Color(0.45, 0.30, 0.18), "fblr"); _b.box("cloth", c + Vector3(0.25, 0.72, 0), Vector3(0.22, 0.02, 0.28), Color(0.9, 0.9, 0.85), "fblrt"); if _r.randf() < 0.6: _who(c + Vector3(_r.randf_range(-0.35, 0.35), 0.0, 0.58), PI, ["man_shirt", "woman_kurta"][_r.randi() % 2], "read" if _r.randf() < 0.4 else "", 1.0, {"top": Color(0.88, 0.92, 0.97), "bottom": Color(0.14, 0.20, 0.38)})
	for i in 2: _window(Vector3(-S.x / 2, 1.8, -1.6 + i * 3.0), 1.6, 1.15, PI / 2); _window(Vector3(S.x / 2, 1.8, -1.6 + i * 3.0), 1.6, 1.15, -PI / 2)
func _food(S: Vector3) -> void:
	var z := S.z / 2; for i in 4:
		var c := Vector3(-3.0 + (i % 2) * 2.5, 0, -0.9 + int(i / 2) * 2.5); _table(c, Vector3(1.1, 0.75, 0.8), Color(0.86, 0.84, 0.80))
		for s in [-1, 1]:
			_chair(c + Vector3(0, 0, s * 0.72), PI if s > 0 else 0.0, Color(0.72, 0.10, 0.06)); if s > 0 or i == 3: _spot(c + Vector3(-0.75, 0, s * 0.72), "dine", "Sit down at this table", [c + Vector3(0, 0, s * 0.68), PI if s > 0 else 0.0, c + Vector3(0, 0.77, s * 0.18)]); continue
			_b.box("gloss", c + Vector3(0, 0.765, s * 0.18), Vector3(0.40, 0.006, 0.24), Color(0.20, 0.46, 0.14), "t"); _b.lathe("cloth", c + Vector3(-0.06, 0.765, s * 0.18), [Vector2(0.08, 0), Vector2(0.05, 0.04), Vector2(0, 0.055)], 10, Color(0.95, 0.93, 0.88)); _b.lathe("cloth", c + Vector3(0.1, 0.765, s * 0.18), [Vector2(0.035, 0), Vector2(0, 0.015)], 8, Color(0.80, 0.45, 0.08))
		_b.lathe("rail", c + Vector3(0.38, 0.77, 0), [Vector2(0.035, 0), Vector2(0.04, 0.12)], 10, Color(0.85, 0.85, 0.85)); if i != 3: _who(c + Vector3(0, 0, -0.68), 0, ["man_shirt", "woman_sari", "man_veshti"][i], "eat", 1.0)
	_counter(Vector3(S.x / 2 - 1.7, 0, -0.6), 2.6, Color(0.60, 0.20, 0.10), "Order food"); staff.reverse(); _who(Vector3(S.x / 2 - 1.7, 0, -1.5), 0, "man_veshti"); staff.reverse(); _work(Vector3(S.x / 2 - 3.6, 0, -1.2)); _b.box("signpaint", Vector3(S.x / 2 - 1.7, 2.35, -z + 0.03), Vector3(2.8, 1.0, 0.04), Color(0.20, 0.08, 0.06), "f"); _text("MEALS 80   DOSA 50\nIDLI 30   BIRYANI 140\nCOFFEE 15   TEA 10", Vector3(S.x / 2 - 1.7, 2.35, -z + 0.06), 0, 2.5, 0.8, Color(1, 0.88, 0.55))
	_box("rail", Vector3(-1.4, 0.45, -z + 0.45), Vector3(4.6, 0.9, 0.7), Color(0.62, 0.63, 0.65), true); for i in 4: _b.lathe("rail", Vector3(-3.2 + i * 1.15, 0.9, -z + 0.45), [Vector2(0.24, 0), Vector2(0.28, 0.06), Vector2(0.28, 0.32), Vector2(0.30, 0.33), Vector2(0.10, 0.40), Vector2(0, 0.41)], 18, Color(0.82, 0.82, 0.83))
func _hall(S: Vector3) -> void:
	var z := S.z / 2; var air: bool = f.t == "airport"; var c: Color = Hubs.SIGN.get(f.t, Color(0.2, 0.2, 0.3)); _counter(Vector3(-2.0, 0, -z + 2.1), 7.5, Color(0.40, 0.34, 0.30) if not air else Color(0.75, 0.77, 0.80), "Check-in and tickets" if air else "Ticket counter", not air); for i in 3: _desk_pc(Vector3(-4.6 + i * 2.6, 1.05, -z + 1.95), PI); _who(Vector3(-4.2 + i * 2.6, 0, -z + 1.1), 0, ["man_shirt", "woman_kurta", "man_shirt"][i], "", 0, {"top": Color(0.90, 0.92, 0.96), "bottom": Color(0.12, 0.16, 0.30)})
	_b.box("signpaint", Vector3(-2.0, 3.35, -z + 0.04), Vector3(8.0, 0.8, 0.05), c, "f"); _text(f.n if f.n != "" else Life.shop_name(f), Vector3(-2.0, 3.35, -z + 0.08), 0, 7.2, 0.5, Color(0.08, 0.06, 0.05) if f.t == "rail" else Color.WHITE)
	_b.box("paint", Vector3(4.9, 2.8, -z + 0.05), Vector3(4.2, 1.7, 0.08), Color(0.03, 0.03, 0.035), "fblrtd"); var rows := ""; var ds: Array = Life.current.routes(f.t) if Life.current else []; for i in mini(5, ds.size()): rows += "%02d:%02d   %s\n" % [(int(GameState.hour) + 1 + i) % 24, (i * 17 + 10) % 60, ds[i][1]]
	_text(rows.strip_edges() if rows != "" else "WELCOME", Vector3(4.9, 2.8, -z + 0.10), 0, 3.7, 1.4, Color(1.0, 0.66, 0.14)); _work(Vector3(3.0, 0, -z + 2.2))
	for r in 2:
		for k in 2:
			var o := Vector3(-3.6 + k * 5.4, 0, 0.7 + r * 2.0); for i in 5: _b.box("rail" if not air else "gloss", o + Vector3(-1.2 + i * 0.6, 0.44, 0), Vector3(0.54, 0.04, 0.46), Color(0.62, 0.64, 0.66) if not air else Color(0.14, 0.18, 0.26), "fblrtd"); _b.box("rail" if not air else "gloss", o + Vector3(-1.2 + i * 0.6, 0.72, -0.24), Vector3(0.54, 0.48, 0.04), Color(0.62, 0.64, 0.66) if not air else Color(0.14, 0.18, 0.26), "fblrtd")
			for i in 2: _b.box("paint", o + Vector3(-1.1 + i * 2.2, 0.21, 0), Vector3(0.06, 0.42, 0.44), Color(0.2, 0.2, 0.2), "fblr"); _solid(o + Vector3(0, 0.25, 0), Vector3(3.0, 0.5, 0.5)); _shade(o, Vector2(3.0, 0.5))
			if (r + k) % 2 == 0: _who(o + Vector3(-0.6, 0, 0.05), 0, ["woman_sari", "man_shirt"][r], "scroll" if r else "", 1.0)
	for i in 3: _window(Vector3(-S.x / 2, 2.2, -3.0 + i * 2.9), 1.7, 1.6, PI / 2); _window(Vector3(S.x / 2, 2.2, -3.0 + i * 2.9), 1.7, 1.6, -PI / 2)
	if f.t in ["rail", "metro"] and f.has("halt"): spots.append([Vector3(S.x / 2 - 0.9, 0, 2.6), "platform", "To the platform"]); _b.box("signpaint", Vector3(S.x / 2 - 0.02, 1.25, 2.6), Vector3(0.04, 2.3, 1.3), Color(0.06, 0.10, 0.12), "l"); _b.box("signpaint", Vector3(S.x / 2 - 0.04, 2.6, 2.6), Vector3(0.05, 0.34, 1.6), c, "l"); _text("PLATFORM", Vector3(S.x / 2 - 0.08, 2.6, 2.6), -PI / 2, 1.3, 0.2, Color(0.08, 0.06, 0.05) if f.t == "rail" else Color.WHITE)
	if air: spots.append([Vector3(S.x / 2 - 0.9, 0, 2.6), "apron", "To the aircraft"]); _b.box("signpaint", Vector3(S.x / 2 - 0.04, 2.6, 2.6), Vector3(0.05, 0.34, 1.6), Color(0.95, 0.72, 0.08), "l"); _text("GATE 1", Vector3(S.x / 2 - 0.08, 2.6, 2.6), -PI / 2, 1.3, 0.2, Color(0.06, 0.05, 0.05)); _b.box("glass", Vector3(S.x / 2 - 0.03, 1.2, 2.6), Vector3(0.03, 2.3, 1.4), Color(0.4, 0.55, 0.6, 0.3), "l")
