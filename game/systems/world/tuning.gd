class_name Tuning extends Object
## Parts that a garage fits to a vehicle. The choice is kept in the vehicle's own state ("kit"), so it is saved with the vehicle and seen in the street.
const KIT := {
	"wheel": ["Wheels", [["As it came", 0], ["Silver five", 2500], ["Gold mesh", 4800], ["Black blade", 5600], ["Chrome star", 7400]]],
	"lamp": ["Lamps", [["Warm white", 0], ["Cool white", 900], ["Fog yellow", 1100], ["Sky blue", 1800], ["Roof bar", 3200]]],
	"bumper": ["Bumper", [["As it came", 0], ["Chrome bar", 1800], ["Black guard", 2600], ["Sport lip", 3900]]],
	"spoiler": ["Spoiler", [["None", 0], ["Small lip", 1600], ["Street wing", 3400], ["High race wing", 5200]]],
	"tint": ["Glass", [["Clear", 0], ["Light tint", 700], ["Dark tint", 1200], ["Night black", 1900]]],
	"seat": ["Seats", [["As it came", 0], ["Tan leather", 2200], ["Red and black", 2600], ["Cream", 2400], ["Blue cloth", 1200]]],
	"brake": ["Brakes", [["Standard", 0], ["Strong pads", 1800], ["Large discs", 4600], ["Race brakes", 8800]]],
	"plate": ["Number plate", [["White", 0], ["Black and yellow", 400], ["Green electric", 400], ["Gold letters", 1500]]]}
const RIM := [Color(0.78, 0.80, 0.83), Color(0.86, 0.62, 0.18), Color(0.05, 0.05, 0.06), Color(0.93, 0.95, 0.98)]
const GLOW := [Color(1, 0.93, 0.78), Color(0.88, 0.95, 1.0), Color(1.0, 0.80, 0.22), Color(0.45, 0.72, 1.0), Color(1, 0.95, 0.85)]
const COVER := [Color(0.52, 0.32, 0.15), Color(0.55, 0.03, 0.04), Color(0.82, 0.76, 0.62), Color(0.08, 0.20, 0.50)]
const PLATE := [[Color(0.94, 0.94, 0.92), Color(0.03, 0.03, 0.04)], [Color(0.04, 0.04, 0.05), Color(1.0, 0.80, 0.10)], [Color(0.05, 0.38, 0.16), Color.WHITE], [Color(0.10, 0.02, 0.05), Color(1.0, 0.76, 0.28)]]
static func of(v: Vehicle) -> Dictionary: return Garage.state(v).get_or_add("kit", {})
static func has(v: Vehicle, k: String) -> int: return int(v.get_meta("st").get("kit", {}).get(k, 0)) if v.has_meta("st") else 0
static func fits(v: Vehicle, k: String) -> bool: return not k in ["bumper", "spoiler", "tint"] or v.size.x > 1.0 and v.kind != "tractor" and v.kind != "digger" and (k != "spoiler" or v.size.y < 1.75 and v.kind != "auto")
static func price(v: Vehicle, k: String, i: int) -> int: return int(KIT[k][1][i][1] * (0.4 if v.size.x < 1.0 else 1.0) / 10.0) * 10
## How strongly it brakes, 1 = as it came.
static func brakes(v: Vehicle) -> float: return 1.0 + 0.12 * has(v, "brake")
## The outside of a vehicle, measured once from its painted body: {back, front, top: height over the boot, roof, wide}.
static func measure(v: Vehicle) -> Dictionary:
	if v.has_meta("measure"): return v.get_meta("measure")
	var P := PackedVector3Array(); var inv := v._model.global_transform.affine_inverse()
	for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.name == "pool" or m.name == "lite" or v._wheels.any(func(w): return w.is_ancestor_of(m) or w == m): continue
		var t := inv * m.global_transform if v.is_inside_tree() else m.transform
		for s in m.mesh.get_surface_count(): if m.mesh.surface_get_material(s) and m.mesh.surface_get_material(s).resource_name in ["paint", "glass"]: for p: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: P.append(t * p)
	var o := {"back": -v.size.z / 2, "front": v.size.z / 2, "top": 0.9, "roof": v.size.y, "wide": v.size.x}; if P.is_empty(): v.set_meta("measure", o); return o
	var b := AABB(P[0], Vector3.ZERO); for p in P: b = b.expand(p)
	o.back = b.position.z; o.front = b.end.z; o.wide = b.size.x; o.roof = 0.0; var top := 0.0
	for p in P: if p.z < o.back + 0.42 and absf(p.x) < 0.5: top = maxf(top, p.y)
	for p in P: if absf(p.z - (o.back + o.front) * 0.5 + 0.2) < 0.7 and absf(p.x) < 0.5: o.roof = maxf(o.roof, p.y)
	o.top = top; if o.roof < 0.6: o.roof = b.end.y
	v.set_meta("measure", o); return o
## Puts everything on that the state asks for, and takes off what was there.
static func fit(v: Vehicle, trying := {}) -> void:
	if v is Boat or v is Aeroplane or v is Horse or v._model == null: return
	var s: Dictionary = v.get_meta("st") if v.has_meta("st") else {}; var K: Dictionary = s.get("kit", {}).merged(trying, true); if K.is_empty() and not v.has_meta("fitted"): return
	v.set_meta("fitted", true); for n in v.get_meta("kit_nodes", []): if is_instance_valid(n): n.get_parent().remove_child(n); n.queue_free()
	var N: Array = []; var M := measure(v); var big := v.size.x > 1.0; v.set_meta("kit_nodes", N)
	var w := int(K.get("wheel", 0)); if w > 0: for q in v._wheels: _rim(q, w, N, big)
	if v._lamp: v._lamp.light_color = GLOW[int(K.get("lamp", 0))]; v._lamp.light_energy = 5.0 if int(K.get("lamp", 0)) == 0 else 7.0
	var b := MeshBuilder.new(); var any := false; var wide: float = M.wide * 0.86
	var bu := int(K.get("bumper", 0)); if big and bu > 0: any = true; _bumper(b, bu, M, wide)
	var sp := int(K.get("spoiler", 0)); if fits(v, "spoiler") and sp > 0:
		any = true; var c := v.tint.darkened(0.1); var h: float = [0.05, 0.20, 0.36][sp - 1]; var z: float = M.back + 0.20; var y: float = M.top
		if sp == 1: b.box("gloss", Vector3(0, y + 0.03, z - 0.06), Vector3(wide * 0.92, 0.05, 0.16), c, "fblrtd")
		else:
			b.box("gloss", Vector3(0, y + h, z - 0.08), Vector3(wide * (0.95 if sp == 2 else 1.05), 0.035, 0.26 if sp == 2 else 0.32), c if sp == 2 else Color(0.03, 0.03, 0.035), "fblrtd"); for x in [-1.0, 1.0]: b.box("metal", Vector3(x * wide * 0.33, y + h / 2, z - 0.05), Vector3(0.035, h, 0.13), Color(0.05, 0.05, 0.06), "fblr"); if sp == 3: b.box("gloss", Vector3(x * wide * 0.52, y + h, z - 0.08), Vector3(0.025, 0.16, 0.36), c, "fblrtd")
	if int(K.get("lamp", 0)) == 4 and big:
		any = true; b.box("metal", Vector3(0, M.roof + 0.05, 0.05), Vector3(wide * 0.72, 0.05, 0.08), Color(0.04, 0.04, 0.05), "fblrtd"); for i in 4: b.box("gloss", Vector3((i - 1.5) * wide * 0.19, M.roof + 0.12, 0.05), Vector3(0.15, 0.12, 0.11), Color(0.05, 0.05, 0.06), "blrtd"); b.box("lampw", Vector3((i - 1.5) * wide * 0.19, M.roof + 0.12, 0.112), Vector3(0.12, 0.09, 0.012), Color(1, 0.96, 0.85), "fblrtd")
	elif int(K.get("lamp", 0)) > 0 and big:
		any = true; var g: Color = GLOW[int(K.lamp)]; for x in [-1.0, 1.0]: b.box("gloss", Vector3(x * wide * 0.30, 0.40, M.front + 0.01), Vector3(0.17, 0.10, 0.06), Color(0.04, 0.04, 0.05), "fblrtd"); b.box("lampw", Vector3(x * wide * 0.30, 0.40, M.front + 0.045), Vector3(0.13, 0.065, 0.012), g, "fblrtd")
	if any: var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 120; m.name = "kit"; v._model.add_child(m); N.append(m)
	if K.has("plate"): _plates(v, int(K.plate), str(s.get("plate", "")), M, big, N, bu)
	_glass(v, int(K.get("tint", 0))); _seats(v, int(K.get("seat", 0)))
static func _bumper(b: MeshBuilder, k: int, M: Dictionary, w: float) -> void:
	for d in [1.0, -1.0]:
		var z: float = (M.front if d > 0 else M.back) + d * 0.07
		match k:
			1: for y in [0.34, 0.50]: b.box("metal", Vector3(0, y, z), Vector3(w * 0.9, 0.055, 0.055), Color(0.90, 0.92, 0.95), "fblrtd"); if y < 0.4: for x in [-0.33, 0.33]: b.box("metal", Vector3(x * w, 0.42, z), Vector3(0.05, 0.24, 0.07), Color(0.90, 0.92, 0.95), "fblrtd")
			2: b.box("metal", Vector3(0, 0.36, z), Vector3(w * 0.96, 0.20, 0.11), Color(0.05, 0.05, 0.055), "fblrtd"); if d > 0: for x in [-0.26, 0.26]: b.box("metal", Vector3(x * w, 0.62, z), Vector3(0.05, 0.42, 0.05), Color(0.05, 0.05, 0.055), "fblrtd"); if d > 0: b.box("metal", Vector3(0, 0.82, z), Vector3(w * 0.58, 0.05, 0.05), Color(0.05, 0.05, 0.055), "fblrtd")
			3: b.box("gloss", Vector3(0, 0.20, z - d * 0.02), Vector3(w * 1.02, 0.045, 0.24), Color(0.03, 0.03, 0.035), "fblrtd"); b.box("gloss", Vector3(0, 0.245, z + d * 0.07), Vector3(w * 0.98, 0.02, 0.05), Color(0.75, 0.05, 0.05), "fblrtd")
## A new face for the wheel: a rim ring and its spokes, on the outside of a car wheel and on both sides of a bike wheel.
static func _rim(q: Node3D, k: int, N: Array, big: bool) -> void:
	var r: float = q.get_meta("r", 0.0); var hw := 0.1; var ab := AABB(); var first := true
	for m in ([q] if q is MeshInstance3D else []) + q.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or N.has(m): continue
		var a: AABB = (Transform3D() if m == q else m.transform) * m.mesh.get_aabb(); ab = a if first else ab.merge(a); first = false
	r = ab.size.y / 2; hw = ab.size.x / 2; var cx := ab.get_center().x; var b := MeshBuilder.new(); var c: Color = RIM[k - 1]; var R := r * (0.70 if big else 0.80); var sides: Array = [signf(q.position.x)] if big and absf(q.position.x) > 0.2 else [-1.0, 1.0]
	for sd: float in sides:
		b.xf = Transform3D(Basis(Vector3(0, 0, 1), -sd * PI / 2), Vector3(cx + sd * (hw - (0.012 if big else hw * 0.55)), 0, 0)); if big: b.lathe("metal", Vector3.ZERO, [Vector2(R, 0.0), Vector2(R * 0.98, 0.022), Vector2(R * 0.86, 0.012), Vector2(R * 0.84, -0.02), Vector2(0, -0.02)], 20, Color(0.04, 0.04, 0.045))
		b.lathe("metal", Vector3.ZERO, [Vector2(R, 0.006), Vector2(R * 0.98, 0.030), Vector2(R * 0.87, 0.024), Vector2(R * 0.86, 0.0)], 24, c); b.lathe("metal", Vector3.ZERO, [Vector2(R * 0.22, 0.0), Vector2(R * 0.20, 0.034), Vector2(0, 0.04)], 12, c)
		var n: int = [5, 12, 7, 6][k - 1]; var wd: float = [0.20, 0.07, 0.13, 0.17][k - 1] * R; var base := b.xf
		for i in n: b.xf = base * Transform3D(Basis(Vector3.UP, i * TAU / n), Vector3.ZERO); b.box("metal", Vector3(0, 0.018, R * 0.52), Vector3(wd, 0.018, R * 0.72), c, "fblrtd"); if k == 4: b.box("metal", Vector3(0, 0.020, R * 0.75), Vector3(wd * 1.9, 0.014, R * 0.12), c, "fblrtd")
	var m := MeshInstance3D.new(); m.mesh = b.commit(); m.visibility_range_end = 60; m.name = "rim"; q.add_child(m); N.append(m)
static func _plates(v: Vehicle, k: int, t: String, M: Dictionary, big: bool, N: Array, bu: int) -> void:
	var w := 0.50 if big else 0.22; var h := 0.115 if big else 0.13; if not big and t.length() > 6: t = t.substr(0, 5) + "\n" + t.substr(6)
	for d in ([1.0, -1.0] if big else [-1.0]):
		var z: float = (M.front if d > 0 else M.back) + d * (0.115 if bu > 0 else 0.02); if not big: z = -v.size.z * 0.5 + 0.03
		var b := MeshBuilder.new(); b.box("signpaint", Vector3.ZERO, Vector3(w, h, 0.014), PLATE[k][0], "fblrtd"); var m := MeshInstance3D.new(); m.mesh = b.commit(); m.position = Vector3(0, 0.46 if big else 0.56, z); m.rotation.y = 0.0 if d > 0 else PI; m.visibility_range_end = 45; v._model.add_child(m); N.append(m)
		var l := Label3D.new(); l.text = t; l.font = Style.font(false, 800); l.font_size = 48; l.line_spacing = -10; l.outline_size = 0; l.shaded = true; l.double_sided = false; l.modulate = PLATE[k][1]; l.pixel_size = minf(w * 0.92 / maxf(1.0, l.font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 48).x), h * 0.85 / 48.0); l.position.z = 0.009; l.visibility_range_end = 30; m.add_child(l)
static func _each(v: Vehicle, name_: String, f: Callable) -> void:
	for m: MeshInstance3D in v._model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh: for i in m.mesh.get_surface_count(): if m.mesh.surface_get_material(i) and m.mesh.surface_get_material(i).resource_name == name_: f.call(m, i)
static func _glass(v: Vehicle, k: int) -> void:
	if not v.has_meta("mats"): if k == 0 or not v.is_inside_tree() or not v.get_parent().get("garage"): return
	if not v.has_meta("mats"): v.get_parent().garage.look(v)
	var g: ShaderMaterial = v.get_meta("mats")[1]; if k == 0: g.next_pass = null; return
	var d := StandardMaterial3D.new(); d.albedo_color = Color(0.01, 0.012, 0.016, [0.45, 0.76, 0.94][k - 1]); d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; d.roughness = 0.06; d.metallic = 0.3; d.render_priority = 1; d.cull_mode = BaseMaterial3D.CULL_DISABLED; g.next_pass = d
static func _seats(v: Vehicle, k: int) -> void:
	if k == 0 and not v.has_meta("covers"): return
	v.set_meta("covers", true); var d: StandardMaterial3D = null; if k > 0: d = StandardMaterial3D.new(); d.albedo_color = COVER[k - 1]; d.roughness = 0.55
	_each(v, "cloth", func(m, i): m.set_surface_override_material(i, d))
