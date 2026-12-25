class_name Terminus extends Node3D
## The central bus station of a town: platforms under long curved roofs, waiting buses with route boards, a foot bridge with stairs down to the platforms,
## a ticket hall and a clock. When it rains, water runs off the roofs and the passengers open their umbrellas.
const Y := 0.32              # height of a platform
const DECK := 5.3            # height of the bridge
var main: Node
var s: Fair.Site
var _folk: Array = []
var _walk: Array = []
var _lamps: Array = []
var _drip: MeshInstance3D
var _t := 0.0
var _wet := false
var _clock: Label3D
static func place(F: Fair) -> void:
	if not World.P.head.kind in ["city", "town"]: return
	for q in [[25.0, 2, 0.07], [25.0, 2, 0.11], [19.5, 1, 0.09], [19.5, 1, 0.15]]:
		var at := F.free_land(q[0], 80, 1500, q[2]); if at == Vector3.INF: continue
		var st := Fair.Site.new(); st.kind = "terminus"; st.r = q[0]; st.fair = F; st.position = at; st.process_mode = Node.PROCESS_MODE_PAUSABLE; F.add_child(st); F.sites.append(st); F._level(st); var n := Terminus.new(); n.main = F.main; n.s = st; st.add_child(n); n.build(F, q[1]); return
func build(F: Fair, lanes: int) -> void:
	var P := World.P; var r := RandomNumberGenerator.new(); r.seed = hash(P.id) + 77; var e := P.nearest(s.position, 10, 2); var to: Vector3 = (P.along(e[0], e[1])[0] - s.position) if e[0] >= 0 else Vector3.BACK; rotation.y = atan2(to.x, to.z); var B := Basis(Vector3.UP, rotation.y); var X := 19.0 if lanes == 2 else 15.5
	var hh := func(x: float, z: float) -> float: var q := B * Vector3(x, 0, z); return F._y(s, q.x, q.z)
	var top := -99.0; var lo := 99.0; for i in 7: for j in 7: var h: float = hh.call(-X + i * X / 3.0, -13.0 + j * 4.0); top = maxf(top, h); lo = minf(lo, h)
	var y := top + 0.06; var b := MeshBuilder.new(); var d := MeshBuilder.new(); var body := StaticBody3D.new(); body.collision_layer = 17; body.collision_mask = 0; add_child(body); var Z0 := -14.0; var Z1 := 11.0 if lanes == 2 else 2.5
	var solid := func(c: Vector3, z: Vector3, bs := Basis()) -> void: var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = z; cs.shape = bx; cs.transform = Transform3D(bs, c); body.add_child(cs)
	# yard: a level floor, its edge goes down to the ground
	b.box("asphalt", Vector3(0, (y + lo - 1.0) / 2, (Z0 + Z1) / 2), Vector3(X * 2 + 1, y - lo + 1.0, Z1 - Z0), Color(0.34, 0.34, 0.35), "fblrt"); solid.call(Vector3(0, (y + lo - 1.0) / 2, (Z0 + Z1) / 2), Vector3(X * 2 + 1, y - lo + 1.0, Z1 - Z0))
	var g1: float = hh.call(0, Z1 + 3.0); var run := 4.0; b.quad("asphalt", Vector3(-X, g1 + 0.03, Z1 + run), Vector3(X, g1 + 0.03, Z1 + run), Vector3(X, y, Z1), Vector3(-X, y, Z1), Color(0.34, 0.34, 0.35)); solid.call(Vector3(0, (y + g1) / 2 - 0.15, Z1 + run / 2), Vector3(X * 2, 0.3, sqrt(run * run + (y - g1) * (y - g1)) + 0.3), Basis(Vector3.RIGHT, atan2(y - g1, run)))
	var tint := [Color(0.16, 0.42, 0.62), Color(0.62, 0.16, 0.12), Color(0.16, 0.46, 0.30)][absi(hash(P.head.state)) % 3] as Color
	for k in lanes:
		var pz := -8.0 + k * 12.5; var x0 := -X + 11.0; var x1 := X - 0.5; var L := x1 - x0; var xc := (x0 + x1) / 2
		b.box("concrete", Vector3(-0.5, y + Y / 2, pz), Vector3(X * 2 - 2, Y, 4.2), Color(0.70, 0.68, 0.64), "fblrt"); solid.call(Vector3(-0.5, y + Y / 2, pz), Vector3(X * 2 - 2, Y, 4.2)); for z in [-1, 1]: b.box("signpaint", Vector3(-0.5, y + Y + 0.005, pz + z * 2.0), Vector3(X * 2 - 2, 0.01, 0.16), Color(0.92, 0.74, 0.10), "t"); b.box("signpaint", Vector3(-0.5, y + Y / 2, pz + z * 2.11), Vector3(X * 2 - 2, Y * 0.9, 0.01), Color(0.92, 0.74, 0.10) if z > 0 else Color(0.12, 0.12, 0.13), "f" if z > 0 else "b")
		# the roof: a long wing, curved upward at both edges
		var N := 12; var W := 9.4; var prof := func(t: float) -> Vector3: var u := t * 2 - 1; return Vector3(0, y + 4.15 + 1.05 * u * u, pz + u * W / 2)
		for i in N:
			var p0: Vector3 = prof.call(float(i) / N); var p1: Vector3 = prof.call(float(i + 1) / N); b.quad("metal", Vector3(x0, p1.y, p1.z), Vector3(x1, p1.y, p1.z), Vector3(x1, p0.y, p0.z), Vector3(x0, p0.y, p0.z), Color(0.84, 0.86, 0.88)); b.quad("flat", Vector3(x0, p0.y - 0.10, p0.z), Vector3(x1, p0.y - 0.10, p0.z), Vector3(x1, p1.y - 0.10, p1.z), Vector3(x0, p1.y - 0.10, p1.z), Color(0.70, 0.73, 0.76))
			for q in [x0, x1]: b.quad("metal", Vector3(q, p0.y - 0.16, p0.z), Vector3(q, p1.y - 0.16, p1.z), Vector3(q, p1.y + 0.02, p1.z), Vector3(q, p0.y + 0.02, p0.z), tint); b.quad("metal", Vector3(q, p1.y - 0.16, p1.z), Vector3(q, p0.y - 0.16, p0.z), Vector3(q, p0.y + 0.02, p0.z), Vector3(q, p1.y + 0.02, p1.z), tint)
		for z in [-1, 1]: b.box("metal", Vector3(xc, y + 5.12, pz + z * W / 2), Vector3(L, 0.24, 0.06), tint, "fbtd")
		var n := int(L / 5.0); for i in n + 1:
			var x := x0 + 0.8 + i * (L - 1.6) / n; b.lathe("metal", Vector3(x, y + Y, pz), [Vector2(0.20, 0), Vector2(0.20, 0.3), Vector2(0.13, 0.35), Vector2(0.12, 3.75)], 12, Color(0.90, 0.90, 0.90)); solid.call(Vector3(x, y + 2, pz), Vector3(0.36, 4, 0.36))
			for z in [-1, 1]: for t in 5: var a := t / 5.0; var c := (t + 1) / 5.0; var A := Vector3(x, y + 3.1 + 1.0 * a + 0.75 * a * a, pz + z * a * 3.9); var C := Vector3(x, y + 3.1 + 1.0 * c + 0.75 * c * c, pz + z * c * 3.9); for o in [-0.05, 0.05]: b.quad("metal", A + Vector3(o, -0.16, 0), C + Vector3(o, -0.10, 0), C + Vector3(o, 0.06, 0), A + Vector3(o, 0.06, 0), Color(0.86, 0.86, 0.87)); b.quad("metal", C + Vector3(o, -0.10, 0), A + Vector3(o, -0.16, 0), A + Vector3(o, 0.06, 0), C + Vector3(o, 0.06, 0), Color(0.86, 0.86, 0.87))
			if i < n: var xm := x + (L - 1.6) / n / 2; d.box("metal", Vector3(xm, y + Y + 0.45, pz), Vector3(2.0, 0.05, 0.45), Color(0.16, 0.36, 0.56), "fblrtd"); d.box("metal", Vector3(xm, y + Y + 0.75, pz), Vector3(2.0, 0.42, 0.05), Color(0.16, 0.36, 0.56), "fblrtd"); for q in [-0.8, 0.8]: d.box("metal", Vector3(xm + q, y + Y + 0.22, pz), Vector3(0.05, 0.44, 0.40), Color(0.3, 0.3, 0.32), "fblr")
			if i < n: d.box("bulb", Vector3(x + (L - 1.6) / n / 2, y + 3.95, pz), Vector3(1.4, 0.05, 0.10), Color(0.92, 0.96, 1.0), "fblrd")
		b.box("signpaint", Vector3(x0 + 1.4, y + 3.3, pz), Vector3(0.08, 0.6, 2.4), tint, "fblrtd"); for sx in [-1, 1]: _label("PLATFORM %d" % (k + 1), Vector3(x0 + 1.4 + sx * 0.05, y + 3.3, pz), sx * PI / 2, 2.2)
		# buses on both sides of the platform
		var names := _to(); var seats := int((X * 2 - 13.0) / 10.6)
		for z in [-1, 1]:
			for i in seats:
				if (i + k + int(z > 0)) % 5 == 4: continue
				var v := Vehicle.model("bus", [Color(0.92, 0.90, 0.84), Color(0.20, 0.44, 0.70), Color(0.72, 0.16, 0.12), Color(0.18, 0.46, 0.26)][(i + k * 2 + int(z > 0)) % 4]); var bx := x0 + 5.4 + i * 10.6; v.position = Vector3(bx, y + 0.02, pz + z * 3.75); v.rotation.y = -PI / 2 if z > 0 else PI / 2; add_child(v); solid.call(Vector3(bx, y + 1.4, pz + z * 3.75), Vector3(9.4, 2.8, 2.5))
				var nm: String = names[(i + k * 3 + int(z > 0) * 2) % names.size()]; var pin := Vector3(bx, y + Y + 2.55, pz + z * 1.95); d.box("signpaint", pin, Vector3(1.7, 0.34, 0.05), Color(0.10, 0.10, 0.12), "fblrtd"); for u in 2: _label(nm, pin + Vector3(0, 0, 0.03 * (1 if u else -1)), 0.0 if u else PI, 1.6, Color(1.0, 0.72, 0.20))
				d.box("metal", pin + Vector3(0, 0.85, 0), Vector3(0.03, 1.5, 0.03), Color(0.4, 0.4, 0.42), "fblr")
	# the bridge over the lanes, with stairs down to each platform
	var bx0 := -X + 1.2; var bz0 := -10.0; var bz1 := -8.0 + (lanes - 1) * 12.5 + 2.0; if lanes == 1: bz1 = 1.6
	b.box("concrete", Vector3(bx0, y + DECK - 0.15, (bz0 + bz1) / 2), Vector3(2.6, 0.3, bz1 - bz0), Color(0.66, 0.65, 0.62), "fblrtd"); solid.call(Vector3(bx0, y + DECK - 0.15, (bz0 + bz1) / 2), Vector3(2.6, 0.3, bz1 - bz0)); b.box("metal", Vector3(bx0, y + DECK + 2.7, (bz0 + bz1) / 2), Vector3(3.0, 0.08, bz1 - bz0 + 0.6), tint, "fblrtd")
	for q in int((bz1 - bz0) / 2.4) + 1: for sx in [-1, 1]: b.box("metal", Vector3(bx0 + sx * 1.25, y + DECK + 1.35, bz0 + 0.1 + q * 2.4), Vector3(0.07, 2.7, 0.07), Color(0.82, 0.82, 0.83), "fblr")
	b.box("metal", Vector3(bx0 - 1.25, y + DECK + 0.95, (bz0 + bz1) / 2), Vector3(0.05, 0.06, bz1 - bz0), tint, "lrtd"); for q in int((bz1 - bz0) / 0.22): b.box("metal", Vector3(bx0 - 1.25, y + DECK + 0.48, bz0 + q * 0.22), Vector3(0.025, 0.95, 0.025), Color(0.80, 0.80, 0.82), "lr")
	solid.call(Vector3(bx0 - 1.25, y + DECK + 0.6, (bz0 + bz1) / 2), Vector3(0.1, 1.2, bz1 - bz0)); for z in [bz0, bz1]: solid.call(Vector3(bx0, y + DECK + 0.6, z), Vector3(2.6, 1.2, 0.1)); b.box("metal", Vector3(bx0, y + DECK + 0.6, z), Vector3(2.6, 1.0, 0.05), tint, "fblrtd"); b.box("concrete", Vector3(bx0 - 1.0, y + DECK / 2, z + (0.4 if z < 0 else -0.4)), Vector3(0.45, DECK, 0.45), Color(0.62, 0.61, 0.58), "fblr")
	for k in lanes:
		var pz := -8.0 + k * 12.5; var xa := bx0 + 1.3; var rise := DECK - Y; var n := 26; var len_ := 8.0; for i in n: b.box("concrete", Vector3(xa + (i + 0.5) * len_ / n, y + DECK - (i + 1) * rise / n - 0.12, pz), Vector3(len_ / n + 0.01, 0.24, 2.0), Color(0.68, 0.66, 0.62), "fblrtd")
		solid.call(Vector3(xa + len_ / 2, y + (DECK + Y) / 2 - 0.13, pz), Vector3(sqrt(len_ * len_ + rise * rise), 0.24, 2.0), Basis(Vector3.BACK, -atan2(rise, len_)))
		for z in [-1, 1]: var A := Vector3(xa, y + DECK + 0.95, pz + z * 1.0); var C := Vector3(xa + len_, y + Y + 0.95, pz + z * 1.0); for w in [0.0, 0.45]: for f in [1, -1]: b.quad("metal", (A if f > 0 else C) - Vector3(0, w + 0.05, 0), (C if f > 0 else A) - Vector3(0, w + 0.05, 0), (C if f > 0 else A) - Vector3(0, w, 0), (A if f > 0 else C) - Vector3(0, w, 0), tint)
		for z in [-1, 1]: for i in 9: b.box("metal", Vector3(xa + i * 1.0, y + DECK - i * rise / 8.0 + 0.42, pz + z * 1.0), Vector3(0.04, 1.06, 0.04), Color(0.80, 0.80, 0.82), "fblr"); 
		for z in [-1, 1]: solid.call(Vector3(xa + len_ / 2, y + (DECK + Y) / 2 + 0.5, pz + z * 1.05), Vector3(sqrt(len_ * len_ + rise * rise), 1.0, 0.08), Basis(Vector3.BACK, -atan2(rise, len_)))
		var zz := bx0 + 1.25; for part in ([[bz0, pz - 1.0], [pz + 1.0, bz1 if k == lanes - 1 else pz + 6.25]] if k == 0 else [[pz - 6.25, pz - 1.0], [pz + 1.0, bz1]]): if part[1] - part[0] > 0.2: b.box("metal", Vector3(zz, y + DECK + 0.95, (part[0] + part[1]) / 2), Vector3(0.05, 0.06, part[1] - part[0]), tint, "lrtd"); solid.call(Vector3(zz, y + DECK + 0.6, (part[0] + part[1]) / 2), Vector3(0.1, 1.2, part[1] - part[0])); for q in int((part[1] - part[0]) / 0.22): b.box("metal", Vector3(zz, y + DECK + 0.48, part[0] + 0.1 + q * 0.22), Vector3(0.025, 0.95, 0.025), Color(0.80, 0.80, 0.82), "lr")
	# name board and clock towards the street
	for sx in [-1, 1]: b.box("metal", Vector3(sx * 5.4, y + 3.3, Z1 - 0.4), Vector3(0.24, 6.8, 0.24), Color(0.30, 0.31, 0.33), "fblr"); solid.call(Vector3(sx * 5.4, y + 2, Z1 - 0.4), Vector3(0.3, 4, 0.3))
	b.box("signpaint", Vector3(0, y + 6.2, Z1 - 0.4), Vector3(11.4, 1.3, 0.16), tint, "fblrtd"); _label(String(P.head.name).to_upper() + " CENTRAL BUS STATION", Vector3(0, y + 6.2, Z1 - 0.31), 0.0, 10.4); b.box("signpaint", Vector3(0, y + 7.25, Z1 - 0.4), Vector3(2.3, 0.7, 0.16), Color(0.06, 0.06, 0.07), "fblrtd"); _clock = _label("00:00", Vector3(0, y + 7.25, Z1 - 0.31), 0.0, 1.7, Color(1.0, 0.30, 0.16))
	for i in 5: d.box("signpaint", Vector3(-X + 7 + i * (X * 2 - 10) / 4, y + 0.012, Z1 - 1.5), Vector3(0.16, 0.012, 2.6), Color(0.9, 0.9, 0.88), "t")
	for q in [b, d]: var mi := MeshInstance3D.new(); mi.mesh = q.commit(); mi.visibility_range_end = 330 if q == b else 110; add_child(mi)
	# rain running off the roofs
	var w := MeshBuilder.new(); for k in lanes: for z in [-1, 1]: for i in int((X * 2 - 11.5) / 1.5): var xx := -X + 11.2 + i * 1.5; WaterFx.drip(w, Vector3(xx, y + 4.2, -8.0 + k * 12.5 + z * 0.02), Vector3(xx + 0.1, y + 4.2, -8.0 + k * 12.5 + z * 0.02), 0.01, 0.0) if false else WaterFx.drip(w, Vector3(xx, y + 5.0, -8.0 + k * 12.5 + z * 4.72), Vector3(xx + 1.5, y + 5.0, -8.0 + k * 12.5 + z * 4.72), 4.9, r.randf())
	_drip = WaterFx.node(w, 90.0); add_child(_drip); _drip.hide()
	for k in lanes: for i in 2: var o := OmniLight3D.new(); o.position = Vector3(-X + 15.0 + i * (X * 2 - 20), y + 3.7, -8.0 + k * 12.5); o.omni_range = 11; o.light_color = Color(0.90, 0.95, 1.0); o.light_energy = 0; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 80; o.distance_fade_length = 25; add_child(o); _lamps.append(o)
	# people: waiting, sitting, crossing the bridge
	for i in 14 if lanes == 2 else 8:
		var k := i % lanes; var x := r.randf_range(-X + 12.0, X - 2.0); var z := -8.0 + k * 12.5 + (1.35 if i % 3 else -1.35); var q := B * Vector3(x, 0, z); var m := F._man(s, q.x, q.z, rotation.y + (0.0 if z > -8.0 + k * 12.5 else PI) + r.randf_range(-0.5, 0.5), "", ["", "talk", "look", "phone", "", "wave", "talk"][i % 7]); m.position.y = y + Y; _folk.append(m)
	for i in 4: var q := B * Vector3(bx0 + (0.5 if i % 2 else -0.5), 0, bz0 + 1.0 + i * (bz1 - bz0 - 2.0) / 3.0); var m := F._man(s, q.x, q.z, rotation.y, ""); m.position.y = y + DECK; m.pace = 0.9 + 0.2 * i; _walk.append([m, B * Vector3(bx0 + (0.5 if i % 2 else -0.5), 0, bz0 + 0.8) + Vector3(0, y + DECK, 0), B * Vector3(bx0 + (0.5 if i % 2 else -0.5), 0, bz1 - 0.8) + Vector3(0, y + DECK, 0), i % 2])
	for k in lanes: var sp := Fair.Spot.new(); sp.label = "Take a bus"; sp.f = main.life.tickets.bind("bus"); sp.position = Vector3(X - 4.0, y + Y, -8.0 + k * 12.5); add_child(sp)
	var h := B * Vector3(-2, 0, -6.0); var ba := F._man(s, h.x, h.z, rotation.y, "man_shirt", "wave"); ba.position.y = y + Y; F._voice(s, ba, "Platform one, leaving now! Move inside, move inside!|Change ready, change ready!|No standing on the step!|%s, %s, last two seats!" % [_to()[0], _to()[1 % _to().size()]])
func _to() -> Array:
	var o := []; for q in main.life.routes("bus").slice(0, 9): o.append(String(q[1]))
	return o if o.size() > 0 else ["City circle"]
func _label(t: String, p: Vector3, yaw: float, w: float, c := Color(1, 0.97, 0.90)) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Style.font(false, 800); l.font_size = 64; l.pixel_size = minf(0.006 if w < 5 else 0.012, w / maxf(1.0, l.font.get_string_size(t, 0, -1, 64).x)); l.modulate = c; l.outline_size = 0; l.position = p; l.rotation.y = yaw; l.double_sided = false; l.visibility_range_end = 60 if w < 5 else 260; add_child(l); return l
func _process(dt: float) -> void:
	if not s.visible: return
	for q in _walk: var m: Interior.Person = q[0]; if m.go == Vector3.INF: q[3] = 1 - q[3]; m.go = q[1 + q[3]]
	_t -= dt; if _t > 0: return
	_t = 0.8; var on := smoothstep(0.3, 0.75, World.night) * float(not main.fair.cut); for l in _lamps: l.light_energy = 2.0 * on; l.visible = on > 0.02
	_clock.text = "%02d:%02d" % [int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60)]; var wet := Weather.rain > 0.25; _drip.visible = wet; if wet == _wet: return
	_wet = wet; for i in _walk.size(): _walk[i][0].rig.hold("umbrella" if wet else "")
