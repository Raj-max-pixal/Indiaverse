class_name Inside extends Node3D
## The garage show: the body rises, and underneath one part after the other is seen and named: frame, engine, gearbox and shaft, springs, exhaust, battery and tank, seats and wheel.
var v: Vehicle
var up := 0.0
var want := 1.0
var _was: Array = []               # [node, where it belongs]
var _low: Array = []               # the wheels stay on the ground: [wheel, where it belongs]
var _parts: Array = []             # [node, label]
static func can(w: Vehicle) -> bool: return w != null and w.size.x > 1.2 and w.spec.has("seat") and not w.kind in ["tractor", "digger", "auto", "police_bike", "tipper", "bus"] and not w is Boat and not w is Horse and not w is Aeroplane and w._wheels.size() >= 4
static func open(w: Vehicle) -> Inside:
	var n := Inside.new(); n.v = w; w.add_child(n); n._make(); return n
func _add(n: String, tell: String, at: Vector3, f: Callable) -> void:
	var b := MeshBuilder.new(); f.call(b); var m := MeshInstance3D.new(); m.mesh = b.commit(); add_child(m); var l := Label3D.new(); l.text = n + "\n" + tell; l.font = Style.font(false, 700); l.font_size = 34; l.outline_size = 10; l.pixel_size = 0.0028; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = at; l.modulate = Color("ffe9a8"); add_child(l); m.hide(); l.hide(); _parts.append([m, l])
func _make() -> void:
	for c in v._model.get_children(): if c is Node3D and not String(c.name).begins_with("wheel"): _was.append([c, c.position])
	for w in v._wheels: if _was.any(func(q): return q[0].is_ancestor_of(w)): _low.append([w, w.position])
	var W := []; for w in v._wheels: W.append(v.to_local(w.global_position))
	var x := 0.0; var zf := -9.0; var zb := 9.0; var y := 0.3; for q in W: x = maxf(x, absf(q.x)); zf = maxf(zf, q.z); zb = minf(zb, q.z); y = q.y
	var hx := x - 0.24; var L := zf - zb; var iron := Color(0.20, 0.21, 0.23); var st := Garage.state(v); var big: bool = v.kind in ["sport", "luxury", "suv", "racer"]
	_add("Frame", "carries everything", Vector3(0, y + 0.35, zb - 0.35), func(b: MeshBuilder):
		for sd in [-1.0, 1.0]: b.box("metal", Vector3(sd * hx * 0.72, y + 0.02, (zf + zb) / 2), Vector3(0.10, 0.13, L + 1.1), iron, "fblrtd")
		for i in 5: b.box("metal", Vector3(0, y + 0.02, zb - 0.35 + (L + 0.7) * i / 4.0), Vector3(hx * 1.44, 0.09, 0.08), iron.lightened(0.05), "fbtd"))
	_add("Engine", "%d%% healthy" % int(st.engine), Vector3(0, y + 0.95, zf + 0.1), func(b: MeshBuilder):
		b.box("metal", Vector3(0, y + 0.32, zf + 0.05), Vector3(0.50, 0.42, 0.62), Color(0.42, 0.43, 0.45), "fblrtd"); b.box("gloss", Vector3(0, y + 0.57, zf + 0.05), Vector3(0.36, 0.09, 0.56), Color(0.70, 0.08, 0.06) if big else Color(0.12, 0.12, 0.13), "fblrt")
		for i in 4: b.xf = Transform3D(Basis(Vector3.BACK, 1.1), Vector3(-0.26, y + 0.42, zf - 0.15 + i * 0.14)); b.lathe("metal", Vector3.ZERO, [Vector2(0.028, 0), Vector2(0.028, 0.26)], 8, Color(0.62, 0.50, 0.38))
		b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.12, y + 0.30, zf + 0.36)); b.lathe("metal", Vector3.ZERO, [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.05), Vector2(0, 0.05)], 14, Color(0.55, 0.56, 0.58)); b.xf = Transform3D()
		b.box("flat", Vector3(0, y + 0.34, zf + 0.58), Vector3(0.72, 0.44, 0.05), Color(0.10, 0.10, 0.11), "fblrt"))
	_add("Gearbox and shaft", "%d gears" % int(Cabin._gears(v)), Vector3(hx * 0.5, y + 0.55, (zf + zb) / 2 + 0.3), func(b: MeshBuilder):
		b.box("metal", Vector3(0, y + 0.20, zf - 0.48), Vector3(0.28, 0.26, 0.46), Color(0.50, 0.51, 0.53), "fblrtd"); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y + 0.14, zb)); b.lathe("metal", Vector3.ZERO, [Vector2(0.045, 0), Vector2(0.045, L - 0.7)], 10, Color(0.66, 0.67, 0.70)); b.xf = Transform3D()
		b.box("metal", Vector3(0, y + 0.10, zb), Vector3(0.26, 0.26, 0.26), Color(0.36, 0.37, 0.39), "fblrtd"); b.box("metal", Vector3(0, y, zb), Vector3(x * 2 - 0.2, 0.08, 0.08), iron, "fbtd"); b.box("metal", Vector3(0, y, zf), Vector3(x * 2 - 0.2, 0.07, 0.07), iron, "fbtd"))
	_add("Springs and brakes", "four of each", Vector3(-x, y + 0.80, zf), func(b: MeshBuilder):
		for z: float in [zf, zb]: for sd in [-1.0, 1.0]:
			var c := Vector3(sd * (x - 0.22), y + 0.04, z); for i in 7: b.lathe("gloss", c + Vector3(0, i * 0.055, 0), [Vector2(0.075, 0), Vector2(0.092, 0.015), Vector2(0.075, 0.03)], 12, Color(0.92, 0.62, 0.05))
			b.lathe("metal", c, [Vector2(0.03, 0), Vector2(0.03, 0.46)], 8, Color(0.75, 0.76, 0.78)); b.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(sd * (x - 0.10) + 0.012, y, z)); b.lathe("metal", Vector3.ZERO, [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.024), Vector2(0, 0.024)], 18, Color(0.72, 0.73, 0.75)); b.xf = Transform3D())
	_add("Exhaust", "keep it clean", Vector3(hx * 0.5, y + 0.05, zb - 0.6), func(b: MeshBuilder):
		b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(hx * 0.42, y - 0.08, zb - 0.62)); b.lathe("metal", Vector3.ZERO, [Vector2(0.03, 0), Vector2(0.03, L + 0.3)], 10, Color(0.60, 0.55, 0.50)); b.lathe("metal", Vector3(0, 0.25, 0), [Vector2(0.03, 0), Vector2(0.10, 0.04), Vector2(0.10, 0.52), Vector2(0.03, 0.56)], 12, Color(0.68, 0.66, 0.62)); b.xf = Transform3D())
	_add("Battery and tank", "%d%% charged" % int(st.get("bat", 100.0)), Vector3(-hx * 0.6, y + 0.60, zb + 0.35), func(b: MeshBuilder):
		b.box("gloss", Vector3(-hx * 0.42, y + 0.42, zf + 0.34), Vector3(0.28, 0.20, 0.18), Color(0.08, 0.08, 0.09), "fblrt"); for k in 2: b.lathe("metal", Vector3(-hx * 0.42 - 0.08 + k * 0.16, y + 0.52, zf + 0.34), [Vector2(0.018, 0), Vector2(0.018, 0.04), Vector2(0, 0.04)], 8, Color(0.8, 0.2, 0.1) if k else Color(0.6, 0.6, 0.6))
		b.box("metal", Vector3(0, y + 0.22, zb + 0.42), Vector3(hx * 1.1, 0.24, 0.44), Color(0.32, 0.33, 0.35), "fblrtd"))
	_add("Seats and wheel", "sit well, drive well", Vector3(hx * 0.5, y + 1.15, (zf + zb) / 2 - 0.2), func(b: MeshBuilder):
		var zs := (zf + zb) / 2 - 0.05; var cl := Color(0.50, 0.14, 0.08) if big else Color(0.16, 0.17, 0.20)
		for sd in [-1.0, 1.0]: b.box("cloth", Vector3(sd * hx * 0.45, y + 0.34, zs), Vector3(0.46, 0.14, 0.48), cl, "fblrt"); b.box("cloth", Vector3(sd * hx * 0.45, y + 0.68, zs - 0.26), Vector3(0.44, 0.60, 0.13), cl.lightened(0.05), "fblrt"); b.box("cloth", Vector3(sd * hx * 0.45, y + 1.05, zs - 0.28), Vector3(0.22, 0.13, 0.09), cl, "fblrt")
		b.xf = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(v.spec.seat.x if absf(v.spec.seat.x) > 0.1 else -hx * 0.45, y + 0.72, zs + 0.52)); for i in 16: var a := i * TAU / 16; b.box("gloss", Vector3(cos(a) * 0.17, 0, sin(a) * 0.17), Vector3(0.05, 0.03, 0.05), Color(0.06, 0.06, 0.07), "fblrtd")
		b.box("gloss", Vector3.ZERO, Vector3(0.30, 0.02, 0.04), Color(0.10, 0.10, 0.11), "fblrtd"); b.xf = Transform3D())
func _process(dt: float) -> void:
	if not is_instance_valid(v): return
	up = move_toward(up, want, dt * (0.16 if want > 0 else 0.8)); var h := smoothstep(0.0, 0.30, up) * 1.75
	for q in _was: if is_instance_valid(q[0]): q[0].position = q[1] + Vector3.UP * h
	for q in _low: if is_instance_valid(q[0]): q[0].position = q[1] - _down(q[0], h)
	for i in _parts.size(): var on: bool = up > 0.26 + i * 0.10; _parts[i][0].visible = on; _parts[i][1].visible = on and up < 0.38 + i * 0.10 or up >= 0.999 and i in [0, 1, 5]
	if want <= 0.0 and up <= 0.0: done()
static func _down(w: Node3D, h: float) -> Vector3: return (w.get_parent() as Node3D).global_basis.inverse() * (Vector3.UP * h)
## The body sits where it was, whatever happens in between.
func done() -> void:
	for q in _was: if is_instance_valid(q[0]): q[0].position = q[1]
	for q in _low: if is_instance_valid(q[0]): q[0].position = q[1]
	_was.clear(); _low.clear(); set_process(false); queue_free()
