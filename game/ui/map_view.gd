class_name MapView extends Control
## The place as a street map you can drag and zoom: every road, house, name and landmark in the data. Click somewhere to see it from the air.
signal picked(p: Vector3)
var main: Node
var at := Vector2.ZERO           # map metres in the middle of the view
var zoom := 0.35                 # pixels per metre
var under := false               # drawn as the street layer of the big map, which adds names and pins itself
var _drag := false
var _moved := 0.0
const LAND := [Color("c9b48f"), Color("a9bd78"), Color("6f9a5a"), Color("83ad5b"), Color("b9c878"), Color("ecd9a4"), Color("a79d90"), Color("bdb6ab"), Color("7fb0bd"), Color("93bf74")]
static var _pic := {}
static func ground(P: Place) -> Texture2D:       # land cover painted once per place
	if not _pic.has(P.id):
		_pic.clear(); var im := Image.create(P.N, P.N, false, Image.FORMAT_RGB8); for j in P.N: for i in P.N: var k := j * P.N + i; im.set_pixel(i, j, Color("5d97ad") if P.sea and P.h[k] < -0.1 else LAND[mini(P.land[k] & 15, 9)].darkened(0.12))
		_pic[P.id] = ImageTexture.create_from_image(im)
	return _pic[P.id]
func _ready() -> void: clip_contents = true; mouse_filter = Control.MOUSE_FILTER_STOP; var p: Vector3 = main.player.global_position; at = Vector2(p.x, p.z)
func to(x: float, z: float) -> Vector2: return (Vector2(x, z) - at) * zoom + size / 2
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _drag = true; _moved = 0
			else:
				_drag = false; if _moved < 6: var q: Vector2 = (e.position - size / 2) / zoom + at; picked.emit(World.clamp_pos(Vector3(q.x, 0, q.y)))
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: zoom_by(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, e.position)
		accept_event()
	elif e is InputEventMouseMotion and _drag: at -= e.relative / zoom; _moved += e.relative.length(); _keep(); queue_redraw()
func zoom_by(k: float, m := Vector2.INF) -> void: var c := size / 2 if m == Vector2.INF else m; var q := (c - size / 2) / zoom + at; zoom = clampf(zoom * k, size.y / (2.0 * World.P.R), 6.0); at = q - (c - size / 2) / zoom; _keep(); queue_redraw()
func _keep() -> void: var R := World.P.R; at = at.clampf(-R, R)
# Shapes are collected here and sent to the graphics chip together: thousands of single draws would stall a small laptop.
var _tp := PackedVector2Array()
var _tc := PackedColorArray()
var _ti := PackedInt32Array()
func _flush() -> void:
	if _ti.size() > 0: RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _ti, _tp, _tc)
	_tp = PackedVector2Array(); _tc = PackedColorArray(); _ti = PackedInt32Array()
func _fill(p: PackedVector2Array, t: PackedInt32Array, c: Color) -> void:
	var b := _tp.size(); _tp.append_array(p); for i in p.size(): _tc.append(c)
	for i in t: _ti.append(b + i)
func _band(p: PackedVector2Array, c: Color, w: float) -> void:
	for i in p.size() - 1:
		var d := (p[i + 1] - p[i]).normalized() * w * 0.5; var n := d.orthogonal(); var e := d * 0.4; var b := _tp.size()
		_tp.append(p[i] - e + n); _tp.append(p[i + 1] + e + n); _tp.append(p[i + 1] + e - n); _tp.append(p[i] - e - n); for j in 4: _tc.append(c)
		_ti.append(b); _ti.append(b + 1); _ti.append(b + 2); _ti.append(b); _ti.append(b + 2); _ti.append(b + 3)
func _draw() -> void:
	var P := World.P; if not under: draw_rect(Rect2(Vector2.ZERO, size), Style.PLUM)
	var a := to(-P.R, -P.R); draw_texture_rect(ground(P), Rect2(a, Vector2.ONE * 2 * P.R * zoom), false); var half := size / 2 / zoom; var lo := at - half; var hi := at + half
	if zoom > 0.55:
		var c0 := P.chunk_of(Vector3(lo.x, 0, lo.y)); var c1 := P.chunk_of(Vector3(hi.x, 0, hi.y)); var cols := [Color("e3d2b8"), Color("d9785a"), Color("a9a9ad"), Color("e8e4ff"), Color("d6f0dc"), Color("ffc06a"), Color("c8b088"), Color("d5d0c4")]
		for x in range(maxi(c0.x, 0), mini(c1.x, P.nc - 1) + 1):
			for z in range(maxi(c0.y, 0), mini(c1.y, P.nc - 1) + 1):
				var sp := P.span("bld", Vector2i(x, z))
				for q in range(sp.x, sp.x + sp.y):
					var pts := PackedVector2Array(); for i in range(P.bi[q * 6], P.bi[q * 6] + P.bi[q * 6 + 1]): pts.append(to(P.bv[i].x, P.bv[i].y))
					var col: Color = cols[clampi(P.bi[q * 6 + 3], 0, 7)]; _fill(pts, Geometry2D.triangulate_polygon(pts), col)
					if zoom > 1.2: pts.append(pts[0]); _band(pts, col.darkened(0.45), 1.0)
		_flush()
	for pass_ in 2:
		for e in P.elen.size():
			var k := P.ecls(e); if k > 8 and zoom < 0.5: continue
			var o := P.ei[e * 8 + 2]; var m := P.ep[o]; if m.x < lo.x - P.elen[e] or m.x > hi.x + P.elen[e] or m.z < lo.y - P.elen[e] or m.z > hi.y + P.elen[e]: continue
			var pts := PackedVector2Array(); for i in range(o, o + P.ei[e * 8 + 3]): pts.append(to(P.ep[i].x, P.ep[i].z))
			var w := maxf(P.ewidth(e) * zoom, 3.0 if k <= 2 else (1.8 if k <= 5 else 1.0)); if pass_ == 0:
				if zoom > 0.4 and k <= 8: _band(pts, Color("5b4a3f"), w + 2.0)
			else: _band(pts, Color("ffd27a") if k <= 2 else (Color("fff6e2") if k <= 8 else Color("d8c6a4")), w)
	_flush()
	if P.apron.size() > 0:
		for i in range(0, P.apron.size() - 2, 3): var t := PackedVector2Array([to(P.apron[i].x, P.apron[i].z), to(P.apron[i + 1].x, P.apron[i + 1].z), to(P.apron[i + 2].x, P.apron[i + 2].z)]); if absf((t[1] - t[0]).cross(t[2] - t[0])) > 0.5: _fill(t, PackedInt32Array([0, 1, 2]), Color("8c8f96"))
	_flush()
	for l in P.head.get("rails", []): var pts := PackedVector2Array(); for i in range(0, l.p.size(), 3): pts.append(to(l.p[i], l.p[i + 2])); if pts.size() > 1: _band(pts, Color("2b2530") if l.k == "rail" else Color("7a3fa0"), 4.0); _band(pts, Color("f2f2f2") if l.k == "rail" else Color("d8b8f0"), 1.5)
	_flush()
	if zoom > 0.8: _streets(P)
	if under: return
	var gp: PackedVector3Array = main.way; if gp.size() > 1: var pts := PackedVector2Array(); for q in gp: pts.append(to(q.x, q.z)); draw_polyline(pts, Style.INK, 7); draw_polyline(pts, Color("3fa7ff"), 4)
	var taken: Array[Rect2] = []; var f := Style.font(false, 700)
	for q in P.head.get("pois", []):
		var s := to(q[0], q[1]); if s.x < 0 or s.y < 14 or s.x > size.x or s.y > size.y or q[3] != "sight" and zoom < 0.5: continue
		var fs := 15 if q[3] == "sight" else 13; var w := f.get_string_size(q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var rc := Rect2(s.x - 6, s.y - fs, w + 20, fs + 8); if taken.any(func(r): return r.intersects(rc)): continue
		taken.append(rc); draw_circle(s, 5, Style.INK); draw_circle(s, 3.5, FlyView.NAME_COL.get(q[3], Style.CREAM)); draw_string_outline(f, s + Vector2(8, 5), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Style.INK); draw_string(f, s + Vector2(8, 5), q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.CREAM)
	for q in main.life.facilities("dealer") + main.shade.signs(): var s := to(q.p[0], q.p[2]); draw_circle(s, 8, Style.CREAM); draw_circle(s, 6.5, BigMap.FAC[q.t][1]); draw_string(f, s + Vector2(-4, 5), BigMap.FAC[q.t][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.CREAM)
	var m: Vector3 = main.missions.marker; if m != Vector3.INF: draw_circle(to(m.x, m.z), 8, Style.VERM, false, 3)
	var p: Vector3 = main.player.global_position; var c := to(p.x, p.z); draw_circle(c, 9, Style.INK); draw_circle(c, 7, Style.CREAM); draw_circle(c, 5, Style.VERM)
func _streets(P: Place) -> void:
	var taken: Array[Rect2] = []; var f := Style.font(false, 700)
	var said := {}
	for e in P.elen.size():
		var n := P.ename(e); if n == "" or P.elen[e] * zoom < 60 or said.get(n, 0) > 2: continue
		var q: Array = P.along(e, P.elen[e] / 2); var s := to(q[0].x, q[0].z); if s.x < 40 or s.y < 20 or s.x > size.x - 40 or s.y > size.y - 10: continue
		var w := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; var ang := atan2(q[1].z, q[1].x); if absf(ang) > PI / 2: ang += PI
		var rc := Rect2(s - Vector2(w / 2, 8), Vector2(w, 16)); if taken.any(func(r): return r.intersects(rc)): continue
		taken.append(rc); said[n] = said.get(n, 0) + 1; draw_set_transform(s, ang); draw_string_outline(f, Vector2(-w / 2, 5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(Style.CREAM, 0.95)); draw_string(f, Vector2(-w / 2, 5), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.INK); draw_set_transform(Vector2.ZERO)
