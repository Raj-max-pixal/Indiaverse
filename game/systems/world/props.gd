class_name Props
## Meshes that repeat across the city, drawn with MultiMesh instancing.
static var _c := {}
const RANGE := {"neem": 0.0, "rain": 0.0, "palm": 0.0, "oak": 0.0, "jack": 0.0, "far_neem": -1.0, "far_rain": -1.0, "far_palm": -1.0, "far_oak": -1.0, "lamp": 1.5, "pole": 1.6, "tank": 1.4, "boulder_a": 4.0, "boulder_b": 4.0, "stall": 1.2, "shrub_a": 0.7, "fern": 0.45, "rock": 0.6, "chair": 0.55, "crate": 0.55, "box_a": 0.9, "box_b": 0.9, "tyre": 0.55, "cement": 0.5, "wood_crate": 0.6, "trash": 0.55}   # 0: trees up close, -1: their distant photograph
static func reset() -> void: for n in _c.keys(): if n.begins_with("far_") or n.begins_with("lite_") or n in ["scooter", "auto", "car", "pole"]: _c.erase(n)
## The lighter versions of a surface that the importer made: {size of the error in metres: triangles}.
static func simpler(m: Mesh, i: int) -> Dictionary:
	var q := RenderingServer.mesh_get_surface(m.get_rid(), i); var out := {}
	for l in q.get("lods", []):
		var b: PackedByteArray = l.index_data; var ix := PackedInt32Array()
		if q.vertex_count > 65535: ix = b.to_int32_array()
		else:
			ix.resize(b.size() / 2); for k in ix.size(): ix[k] = b.decode_u16(k * 2)
		out[l.edge_length] = ix
	return out
static func nature(n: String) -> Mesh:
	var src: Node3D = load("res://assets/nature/%s.glb" % n).instantiate(); var out := ArrayMesh.new()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(i); var m: Material = mi.mesh.surface_get_material(i); var lods := simpler(mi.mesh, i); var ks := lods.keys(); ks.sort()
			if n.begins_with("shrub") and ks.size() > 0: var pick: int = mini({"shrub_a": 2, "shrub_b": 1}[n], ks.size()) - 1; a[Mesh.ARRAY_INDEX] = lods[ks[pick]]; for z in pick + 1: lods.erase(ks[z])      # hundreds stand on open plots: a lighter bush looks the same from standing height
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods)
			if n in ["shrub_a", "shrub_b", "fern"]: m = Mats.shader(Shaders.LEAF.replace("c=COLOR.rgb", "c=COLOR.rgb*1.15"), {"tex": m.albedo_texture, "sway": 0.08, "cut": 0.35, "tint": Color(0.80, 1.0, 0.62)})
			else: m = m.duplicate(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.albedo_color = Color(1.25, 1.18, 1.12)
			out.surface_set_material(out.get_surface_count() - 1, m)
	src.free(); return out
## A parked vehicle as one piece with painted-on colours and few triangles, for everything farther away than NEAR metres.
const LITE := ["scooter", "auto", "car"]
const NEAR := 26.0
const FLAT := {"paint": Color(1, 1, 1), "glass": Color(0.10, 0.12, 0.14), "signs": Color(0.75, 0.7, 0.6)}
static func lite(n: String) -> Mesh:
	var k := "lite_" + n; if _c.has(k): return _c[k]
	var m := mesh(n); var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var X := PackedInt32Array(); var names: Array = m.get_meta("names", [])
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i); var lods := simpler(m, i); var ks := lods.keys(); ks.sort(); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for e in ks: if ix.size() > 540 and e < 0.12: ix = lods[e]
		var mt := m.surface_get_material(i); var c: Color = FLAT.get(names[i] if i < names.size() else "", mt.albedo_color if mt is StandardMaterial3D else Color(0.5, 0.5, 0.5)); var o := V.size(); var vc: Variant = a[Mesh.ARRAY_COLOR]
		V.append_array(a[Mesh.ARRAY_VERTEX]); N.append_array(a[Mesh.ARRAY_NORMAL]); for j in a[Mesh.ARRAY_VERTEX].size(): C.append((c * vc[j] if vc else c))
		for j in ix: X.append(o + j)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_INDEX] = X
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.roughness = 0.42; s.metallic_specular = 0.6; out.surface_set_material(0, s); _c[k] = out; return out
static func mesh(n: String) -> Mesh:
	if _c.has(n): return _c[n]
	var b := MeshBuilder.new(); var r := RandomNumberGenerator.new(); r.seed = hash(n)
	match n:
		"neem", "rain", "jack", "oak", "bougain":     # photographed leaf clusters on cards around a real branching trunk
			var q: Array = {"neem": [3.0, 2.6, 0.80, 60, "leaf_a", 1.0], "rain": [3.4, 4.4, 0.55, 84, "leaf_b", 1.05], "jack": [2.2, 1.9, 1.05, 44, "leaf_c", 0.85], "oak": [7.0, 1.7, 3.1, 60, "leaf_a", 0.92], "bougain": [0.7, 1.0, 0.8, 22, "leaf_bougain", 1.0]}[n]
			var h: float = q[0]; var R: float = q[1]; var flat: float = q[2]; var N: int = q[3]; var col := Color(0.95, 0.88, 0.80); var top := h + R * flat * (0.75 if n != "oak" else 0.55); var bg := n == "bougain"; var th := 1.0 if not bg else 0.3
			var bend := [Vector3.ZERO, Vector3(0.10, h * 0.45, 0.05), Vector3(0.02, h, -0.06)]; b.lathe("bark", bend[0], [Vector2(0.42, -0.4) * th, Vector2(0.30, 0.25) * th, Vector2(0.21, h * 0.5), Vector2(0.17, h)] if not bg else [Vector2(0.05, 0), Vector2(0.03, h)], 9, col)
			if not bg:
				for i in 6:
					var a := i * TAU / 6 + r.randf() * 0.6; var up := 0.9 if n != "oak" else 1.6; var d := Vector3(cos(a), up, sin(a)).normalized(); var keep := b.xf; b.xf = Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(0, h * (0.80 + 0.03 * i), 0)); var L := R * 0.95; b.lathe("bark", Vector3.ZERO, [Vector2(0.13, 0), Vector2(0.08, L * 0.5), Vector2(0.03, L)], 6, col)
					b.xf = b.xf * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, L * 0.5, 0)); b.lathe("bark", Vector3.ZERO, [Vector2(0.06, 0), Vector2(0.02, L * 0.55)], 5, col); b.xf = keep
				if n == "oak": b.lathe("bark", Vector3(0, h, 0), [Vector2(0.17, 0), Vector2(0.04, R * flat * 1.2)], 7, col)
			var ctr := Vector3(0, top, 0)
			for i in N:
				var y := 1.0 - 1.72 * (i + 0.5) / N; var a := i * 2.39996; var w := sqrt(maxf(0, 1 - y * y)); var dir := Vector3(cos(a) * w, y, sin(a) * w); var rad := r.randf_range(0.55, 0.95) * (1.0 + 0.16 * sin(a * 3.0)); var p := ctr + dir * Vector3(R, R * flat, R) * rad
				var s := R * (r.randf_range(0.36, 0.48) if not bg else r.randf_range(0.40, 0.56)) * (1.0 if n != "oak" else 1.15); var nb := Basis(Quaternion(Vector3.BACK, (dir + Vector3(r.randf() - 0.5, 0.35 + r.randf() * 0.5, r.randf() - 0.5) * 1.1).normalized())) * Basis(Vector3.BACK, r.randf() * TAU); var ao := lerpf(0.42, 1.05, clampf(dir.y * 0.5 + 0.5, 0, 1)) * lerpf(0.62, 1.0, rad) * float(q[5])
				var uv := Rect2((i % 2) * 0.5, (i / 2 % 2) * 0.5, 0.5, 0.5) if not bg else Rect2(0, 0, 1, 1); b.card(q[4], p + nb * Vector3(-s, -s, 0), p + nb * Vector3(s, -s, 0), p + nb * Vector3(s, s, 0), p + nb * Vector3(-s, s, 0), dir + Vector3.UP * 0.45, Color(ao, ao, ao), uv)
		"far_neem", "far_rain", "far_oak":     # two crossed photographs of the whole tree
			var q: Array = {"far_neem": ["far_leaf_a", 3.2, 6.4, 0.103], "far_rain": ["far_leaf_b", 5.4, 8.6, 0.11], "far_oak": ["far_leaf_c", 2.6, 14.5, 0.11]}[n]; var w: float = q[1]; var H: float = q[2]; var y0: float = -H * q[3]
			for i in 2: var d := Vector3(w, 0, 0).rotated(Vector3.UP, i * PI / 2 + 0.4); b.card(q[0], -d + Vector3.UP * y0, d + Vector3.UP * y0, d + Vector3.UP * (H + y0), -d + Vector3.UP * (H + y0), Vector3(0, 1, 0.2), Color(0.82, 0.82, 0.82), Rect2(i * 0.5, 0, 0.5, 1))
		"far_palm":
			b.quad("far_palmbark", Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), Vector3(1.0, 8.6, 0), Vector3(0.75, 8.6, 0), Color(0.6, 0.55, 0.5)); b.quad("far_palmbark", Vector3(0, 0, -0.16), Vector3(0, 0, 0.16), Vector3(0.87, 8.6, 0.12), Vector3(0.87, 8.6, -0.12), Color(0.6, 0.55, 0.5)); var top := Vector3(0.87, 8.6, 0)
			for i in 9:
				var a := i * 2.39996; var up := lerpf(0.8, -0.35, i / 8.0); var o := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-sin(a), 0, cos(a)) * 0.75; var p := top; var v := (o + Vector3.UP * up).normalized()
				for g in 2: var e := p + v * 1.75; b.card("far_palm", p + sd, p - sd, e - sd, e + sd, Vector3.UP + o * 0.4, Color(0.8, 0.8, 0.8) * lerpf(0.7, 1.0, up * 0.5 + 0.5), Rect2(0, 0.5 - g * 0.5, 1, 0.5)); p = e; v = (v + Vector3.DOWN * 0.62).normalized()
		"boulder_a", "boulder_b", "rock", "shrub_a", "shrub_b", "fern", "chair", "crate", "box_a", "box_b", "tyre", "cement", "wood_crate", "trash": _c[n] = nature(n); return _c[n]
		"grass":     # real blades: no see-through cards, so it stays cheap and crisp
			for i in 22:
				var a := i * 2.4; var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.27); var d := Vector3(cos(a + r.randf()), 0, sin(a + r.randf())); var H := r.randf_range(0.09, 0.25); var wd := Vector3(-d.z, 0, d.x) * 0.008; var m := o + Vector3.UP * H * 0.6 + d * H * 0.12; var t := o + Vector3.UP * H + d * H * 0.42; var c := Color(0.20, 0.27, 0.09).lerp(Color(0.42, 0.44, 0.17), r.randf()); var dk := c.darkened(0.25); var up := Vector3(0, 1, 0) + d * 0.25
				b.quad("grass", o - wd, o + wd, m + wd * 0.8, m - wd * 0.8, c, dk); b.quad("grass", m - wd * 0.8, m + wd * 0.8, t + wd * 0.1, t - wd * 0.1, c.lightened(0.08), c)
				var q := b.surf("grass"); for k in 8: q.n[q.n.size() - 1 - k] = up.normalized()
		"tea":      # clipped tea bush, 1.2 m wide
			for i in 3: b.lathe("leaf_solid", Vector3((i - 1) * 0.75, 0, 0.06 * (i - 1)), [Vector2(0.42, 0.0), Vector2(0.60, 0.38), Vector2(0.55, 0.70), Vector2(0.34, 0.84), Vector2(0.0, 0.88)], 8, Color(0.62, 0.62, 0.62) if i % 2 else Color(0.72, 0.72, 0.72))
			for i in 22: var a := i * 2.4; var x := r.randf_range(-1.15, 1.15); var z := r.randf_range(-0.42, 0.42); var y := 0.76 - 0.5 * z * z; var s := r.randf_range(0.20, 0.32); var nb := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, r.randf_range(-1.3, -0.5)); b.card("leaf_a", Vector3(x, y, z) + nb * Vector3(-s, -s, 0), Vector3(x, y, z) + nb * Vector3(s, -s, 0), Vector3(x, y, z) + nb * Vector3(s, s, 0), Vector3(x, y, z) + nb * Vector3(-s, s, 0), Vector3(x * 0.2, 1, z), Color(0.92, 1.05, 0.72), Rect2((i % 2) * 0.5, (i / 2 % 2) * 0.5, 0.5, 0.5))
		"palm":
			var H := 8.6; var prev := Vector3.ZERO; var pr := []
			for i in 9: pr.append(Vector3(sin(i / 8.0 * 1.3) * 0.9, i / 8.0 * H, 0))
			for i in 8:
				var d: Vector3 = pr[i + 1] - pr[i]; var k := b.xf; b.xf = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), pr[i]); b.lathe("palmbark", Vector3.ZERO, [Vector2(0.21 - i * 0.012, 0), Vector2(0.185 - i * 0.012, d.length() + 0.02)], 8, Color(0.95, 0.92, 0.88)); b.xf = k
			var top: Vector3 = pr[8]
			for i in 17:
				var a := i * 2.39996; var up := lerpf(1.0, -0.45, i / 16.0); var o := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-sin(a), 0, cos(a)); var p := top; var v := (o + Vector3.UP * up).normalized(); var L := 3.5 / 4
				for g in 4:
					var e := p + v * L; var w := 0.62; var droop := Vector3.DOWN * 0.16; b.card("leaf_palm", p + sd * w + droop, p - sd * w + droop, e - sd * w + droop, e + sd * w + droop, Vector3.UP + o * 0.4, Color(1, 1, 1) * lerpf(0.62, 1.0, clampf(up * 0.5 + 0.5, 0, 1)), Rect2(0, 0.75 - g * 0.25, 1, 0.25)); p = e; v = (v + Vector3.DOWN * 0.30).normalized()
			for i in 6: b.xf = Transform3D(Basis(), top + Vector3(cos(i), -0.35, sin(i)) * 0.28); b.lathe("flat", Vector3.ZERO, [Vector2(0.01, -0.15), Vector2(0.13, -0.05), Vector2(0.13, 0.05), Vector2(0.01, 0.15)], 7, Color(0.42, 0.50, 0.15))
		"lamp":
			b.lathe("metal", Vector3.ZERO, [Vector2(0.09, 0), Vector2(0.08, 0.8), Vector2(0.055, 0.85), Vector2(0.045, 6.4)], 7, Color(0.42, 0.44, 0.46)); b.box("metal", Vector3(0, 6.42, 0.75), Vector3(0.06, 0.06, 1.6), Color(0.42, 0.44, 0.46)); b.box("flat", Vector3(0, 6.42, 1.65), Vector3(0.24, 0.10, 0.62), Color(0.3, 0.31, 0.33)); b.box("bulb", Vector3(0, 6.355, 1.65), Vector3(0.18, 0.04, 0.5), Color.WHITE, "dlrfb")
		"pole":
			b.lathe("concrete", Vector3.ZERO, [Vector2(0.17, 0), Vector2(0.11, 8.2)], 8, Color(0.85, 0.83, 0.80)); for y in [7.9, 7.3]: b.box("metal", Vector3(0, y, 0), Vector3(1.7, 0.09, 0.09), Color(0.3, 0.3, 0.32), "fblrtd"); for x in [-0.75, 0, 0.75]: b.box("flat", Vector3(x, y + 0.12, 0), Vector3(0.08, 0.16, 0.08), Color(0.55, 0.25, 0.18))
			b.box("flat", Vector3(0, 1.5, 0.2), Vector3(0.34, 0.5, 0.16), Color(0.55, 0.58, 0.55), "fblrtd"); b.quad("signs", Vector3(-0.2, 2.1, 0.17), Vector3(0.2, 2.1, 0.17), Vector3(0.2, 2.7, 0.165), Vector3(-0.2, 2.7, 0.165), Color.WHITE, Color(0, 0, 0, 0), Rect2(0.5, 0.875, 0.084, 0.125))
		"tank":
			var p := [Vector2(0.62, 0)]; for i in 5: p.append_array([Vector2(0.66, 0.12 + i * 0.22), Vector2(0.62, 0.23 + i * 0.22)])
			p.append_array([Vector2(0.55, 1.28), Vector2(0.24, 1.42), Vector2(0.24, 1.5), Vector2(0.0, 1.52)]); b.lathe("flat", Vector3(0, 0.35, 0), p, 14, Color(0.07, 0.07, 0.08)); for x in [-0.4, 0.4]: b.box("concrete", Vector3(x, 0.17, 0), Vector3(0.3, 0.36, 1.2))
		"bench":
			b.box("concrete", Vector3(0, 0.46, 0), Vector3(1.8, 0.09, 0.5), Color.WHITE, "fblrtd"); b.box("concrete", Vector3(0, 0.80, -0.22), Vector3(1.8, 0.45, 0.07)); for x in [-0.65, 0.65]: b.box("concrete", Vector3(x, 0.22, 0), Vector3(0.14, 0.44, 0.42))
		"boat":   # painted fibre fishing boat
			var st := [[-3.2, 0.10, 0.95], [-2.2, 0.62, 0.72], [-0.6, 0.90, 0.62], [1.2, 0.88, 0.62], [2.6, 0.70, 0.68]]
			for i in 4:
				for s in [-1.0, 1.0]:
					var A = st[i]; var B = st[i + 1]; var p := [Vector3(s * A[1] * 0.45, 0.05 + (0.35 if i == 0 else 0.0), A[0]), Vector3(s * B[1] * 0.45, 0.05, B[0]), Vector3(s * B[1], B[2], B[0]), Vector3(s * A[1], A[2], A[0])]
					if s < 0: p = [p[0], p[1], p[2], p[3]]
					else: p = [p[1], p[0], p[3], p[2]]
					b.quad("flat", p[0], p[1], p[2], p[3], Color(0.10, 0.45, 0.62), Color(0.85, 0.30, 0.12)); b.quad("flat", p[1], p[0], p[3], p[2], Color(0.80, 0.78, 0.70))
				b.quad("flat", Vector3(-st[i][1] * 0.45, 0.12, st[i][0]), Vector3(-st[i + 1][1] * 0.45, 0.12, st[i + 1][0]), Vector3(st[i + 1][1] * 0.45, 0.12, st[i + 1][0]), Vector3(st[i][1] * 0.45, 0.12, st[i][0]), Color(0.55, 0.42, 0.28))
			b.box("flat", Vector3(0, 0.38, 2.6), Vector3(1.4, 0.62, 0.06), Color(0.95, 0.75, 0.1)); for z in [-1.4, 0.3, 1.6]: b.box("flat", Vector3(0, 0.5, z), Vector3(1.6, 0.05, 0.25), Color(0.6, 0.45, 0.3), "tdfb")
		"stall":   # beach cart with umbrella
			b.box("flat", Vector3(0, 0.75, 0), Vector3(1.7, 0.6, 0.9), Color(0.85, 0.22, 0.16), "fblrtd"); b.box("metal", Vector3(0, 1.07, 0), Vector3(1.8, 0.05, 1.0), Color(0.7, 0.72, 0.74)); for x in [-0.8, 0.8]: for z in [-0.4, 0.4]: b.box("flat", Vector3(x, 1.5, z), Vector3(0.04, 0.95, 0.04), Color(0.9, 0.9, 0.85)); b.box("flat", Vector3(x, 0.24, z), Vector3(0.08, 0.48, 0.3), Color(0.08, 0.08, 0.08))
			for i in 6: b.box("flat", Vector3(-0.8 + i * 0.32, 2.0, 0), Vector3(0.32, 0.06, 1.3), Color(0.98, 0.78, 0.14) if i % 2 else Color(0.95, 0.95, 0.92), "fblrtd"); b.box("flat", Vector3(-0.65 + i * 0.26, 1.16, 0.1), Vector3(0.18, 0.15, 0.3), [Color(0.9, 0.5, 0.1), Color(0.35, 0.6, 0.2), Color(0.95, 0.85, 0.3)][i % 3])
		"scooter", "auto", "car":
			var src := Vehicle.model(n, Color.WHITE, false); var am := ArrayMesh.new(); var by := {}
			for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var nm: String = mi.mesh.surface_get_material(i).resource_name; if not by.has(nm): var st := SurfaceTool.new(); by[nm] = [st, mi.get_surface_override_material(i) if mi.get_surface_override_material(i) else mi.mesh.surface_get_material(i)]
					by[nm][0].append_from(mi.mesh, i, mi.transform)
			for k in by:
				am = by[k][0].commit(am); var mt: Material = by[k][1]; if mt is StandardMaterial3D: mt = mt.duplicate(); mt.vertex_color_use_as_albedo = true
				am.surface_set_material(am.get_surface_count() - 1, mt)
			var im := ImporterMesh.new()      # with lighter versions for the far end of the street
			for i in am.get_surface_count(): im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(i), [], {}, am.surface_get_material(i))
			im.generate_lods(25.0, 60.0, []); src.free(); _c[n] = im.get_mesh(); _c[n].set_meta("names", by.keys()); return _c[n]
	_c[n] = b.commit(); return _c[n]
