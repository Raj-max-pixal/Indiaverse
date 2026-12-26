class_name BusDress
## What a bus wears over its paint: the board with number and place in front, behind and at the door, lamps inside at night, and for private buses waves, a big name on the glass, stickers and a garland.
const NAMES := {"Tamil Nadu": ["தென்றல்", "முத்து", "வைகை", "பொன்மணி"], "Kerala": ["മഴവില്ല്", "തുമ്പി"], "Karnataka": ["ಮಲ್ಲಿಗೆ", "ಕಾವೇರಿ"], "": ["पवन", "राजहंस", "सागर"]}
const WAVE := [Color(0.95, 0.95, 0.93), Color(0.98, 0.76, 0.06), Color(0.42, 0.12, 0.52)]
const BODY := Color(0.05, 0.40, 0.16)      # stands for the private livery, as the two colours in Livery do
static var _c := {}
static func has(k: String) -> bool: return k in ["bus", "coach"]
static func private_(t: Color) -> bool: return Livery.same(t, BODY)
## The lamps along the ceiling: seen through the windows after dark, one mesh for all buses.
static func _lit(k: String) -> MeshInstance3D:
	var S: Vector3 = Vehicle.SPECS[k].size; if not _c.has(k): var b := MeshBuilder.new(); var y := 2.24; for sd in [-1.0, 1.0]: b.box("flat", Vector3(sd * 0.55, y, 0), Vector3(0.10, 0.03, S.z - 1.8), Color.WHITE, "fblrd"); _c[k] = b.commit()
	if not _c.has("lit"): _c["lit"] = Mats.shader("shader_type spatial; render_mode unshaded, shadows_disabled; global uniform float night; void vertex(){ if(night<0.05) VERTEX=vec3(0.0,-90.0,0.0); } void fragment(){ ALBEDO=vec3(1.0,0.93,0.74)*1.5*night; }"); _c["pane"] = Mats.shader("shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled; global uniform float night; void vertex(){ if(night<0.05) VERTEX=vec3(0.0,-90.0,0.0); } void fragment(){ float bar=smoothstep(0.02,0.06,abs(fract(UV.x*7.0)-0.5)); ALBEDO=vec3(1.0,0.80,0.48)*0.34*night*(0.55+0.45*UV.y)*bar; }")
	var m := MeshInstance3D.new(); m.mesh = _c[k]; m.material_override = _c.lit; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 150; return m
static func _pane(k: String, sd: float) -> MeshInstance3D:      # the warm light in the windows, cheap enough for every bus
	var S: Vector3 = Vehicle.SPECS[k].size; var q := QuadMesh.new(); q.size = Vector2(S.z - 1.9, 0.72); var m := MeshInstance3D.new(); m.mesh = q; m.material_override = _c.pane; m.position = Vector3(sd * (S.x / 2 - 0.09), 1.88, -0.5); m.rotation.y = sd * PI / 2; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 170; return m
static func _board(m: Node3D, w: float, h: float, at: Vector3, yaw: float, size := 40, tilt := 0.0) -> Label3D:
	var n := MeshInstance3D.new(); var b := MeshBuilder.new(); b.box("flat", Vector3.ZERO, Vector3(w, h, 0.03), Color(0.02, 0.02, 0.025), "flrtd"); n.mesh = b.commit(); n.position = at; n.rotation = Vector3(tilt, yaw, 0); n.visibility_range_end = 110; m.add_child(n)
	var l := Label3D.new(); l.font = Style.font(false, 800); l.font_size = size; l.pixel_size = h * 0.72 / size; l.modulate = Color(1.0, 0.66, 0.10); l.outline_size = 0; l.position.z = 0.022; l.visibility_range_end = 75; l.set_meta("w", w - 0.10); n.add_child(l); return l
static func put(m: Node3D, k: String, t: Color, sd: int) -> void:
	if not has(k): return
	var S: Vector3 = Vehicle.SPECS[k].size; var z := S.z / 2; var L := [_board(m, 1.7, 0.27, Vector3(0, 2.47 if k == "bus" else S.y - 0.42, z + 0.075), 0.0), _board(m, 1.2, 0.22, Vector3(0, 2.47 if k == "bus" else S.y - 0.42, -z - 0.075), PI), _board(m, 1.05, 0.20, Vector3(S.x / 2 + 0.04, 1.27 if k == "bus" else 1.35, z - 2.6), PI / 2)]
	m.set_meta("boards", L); m.add_child(_lit(k)); for q in [-1.0, 1.0]: m.add_child(_pane(k, q))
	tell(m, "", ""); if private_(t): _private(m, k, sd)
## Number and place: called when the bus gets its route and when it turns round at the end.
static func tell(m: Node3D, no: String, to: String) -> void:
	if not m.has_meta("boards"): return
	if to == "": to = str(World.P.head.name) if World.P else "Town"
	for l: Label3D in m.get_meta("boards"):
		l.text = (no + "  " + to).strip_edges(); var w: float = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size; l.scale = Vector3(minf(1.0, l.get_meta("w") / maxf(w, 0.01)), 1, 1)
static func text(m: Node3D) -> String: return m.get_meta("boards")[0].text if m.has_meta("boards") else ""
static func _private(m: Node3D, k: String, sd: int) -> void:
	var S: Vector3 = Vehicle.SPECS[k].size; if not _c.has("wave" + k): _c["wave" + k] = _waves(S)
	var w := MeshInstance3D.new(); w.mesh = _c["wave" + k]; w.visibility_range_end = 220; m.add_child(w); var st: String = World.P.head.state if World.P else "Tamil Nadu"; var N: Array = NAMES.get(st, NAMES[""]); var n: String = N[absi(sd) % N.size()]
	for q in [[Vector3(0, 2.20, S.z / 2 + 0.005), 0.0, 0.0034], [Vector3(0, 1.12, -S.z / 2 - 0.07), PI, 0.0042]]:
		var l := Label3D.new(); l.text = n; l.font = Style.font(false, 800); l.font_size = 64; l.pixel_size = q[2]; l.modulate = Color(1, 0.90, 0.25); l.outline_size = 14; l.outline_modulate = Color(0.62, 0.05, 0.05); l.position = q[0]; l.rotation.y = q[1]; l.visibility_range_end = 70; m.add_child(l)
static func _waves(S: Vector3) -> ArrayMesh:
	var b := MeshBuilder.new(); var n := 26; var z0 := -S.z / 2 + 0.25; var L := S.z - 0.5
	for sd in [-1.0, 1.0]:
		var x: float = sd * (S.x / 2 + 0.008)
		for c in 3:
			for i in n:
				var a := float(i) / n; var e := float(i + 1) / n; var f := func(u: float) -> float: return 0.80 + c * 0.17 + sin(u * 9.0 + c * 0.5) * 0.10 * (1.0 - 0.4 * u)
				var ya: float = f.call(a); var ye: float = f.call(e); var h := 0.10 - c * 0.015; var za := z0 + a * L; var ze := z0 + e * L
				if sd > 0: b.quad("gloss", Vector3(x, ye, ze), Vector3(x, ya, za), Vector3(x, ya + h, za), Vector3(x, ye + h, ze), WAVE[c])
				else: b.quad("gloss", Vector3(x, ya, za), Vector3(x, ye, ze), Vector3(x, ye + h, ze), Vector3(x, ya + h, za), WAVE[c])
	for i in 13: var a := (i - 6) / 6.0; b.lathe("cloth", Vector3(a * 0.95, 1.36 - 0.16 * (1.0 - a * a), S.z / 2 + 0.05), [Vector2(0.0, 0), Vector2(0.055, 0.03), Vector2(0.0, 0.08)], 7, Color(1.0, 0.55, 0.05) if i % 2 else Color(1.0, 0.82, 0.10))      # the garland under the glass
	for q in [[-0.8, Color(0.85, 0.08, 0.08)], [0.8, Color(0.10, 0.55, 0.20)]]: b.box("gloss", Vector3(q[0], 1.62, S.z / 2 + 0.005), Vector3(0.34, 0.20, 0.02), q[1], "flrt")
	return b.commit()
