class_name Props
## Meshes that repeat across the city, drawn with MultiMesh instancing.
static var _c := {}
const RANGE := {"neem": 1.8, "rain": 1.8, "palm": 1.9, "lamp": 1.5, "pole": 1.5, "tank": 1.3, "boat": 1.8}
static func mesh(n: String) -> Mesh:
	if _c.has(n): return _c[n]
	var b := MeshBuilder.new(); var r := RandomNumberGenerator.new(); r.seed = hash(n)
	match n:
		"neem", "rain", "bougain":
			var h := {"neem": 3.4, "rain": 3.8, "bougain": 0.7}[n] as float; var R := {"neem": 2.3, "rain": 3.8, "bougain": 1.0}[n] as float; var flat := {"neem": 0.85, "rain": 0.55, "bougain": 0.8}[n] as float; var col := Color(0.40, 0.33, 0.27)
			b.lathe("bark", Vector3(0, 0, 0), [Vector2(0.32, 0) * minf(1, h / 3), Vector2(0.20 * h / 3.4, h * 0.3), Vector2(0.15 * h / 3.4, h)], 8, col)
			for i in (5 if n != "bougain" else 0):
				var a := i * TAU / 5 + r.randf() * 0.6; var d := Vector3(cos(a), 0.75, sin(a)).normalized(); var keep := b.xf; b.xf = Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(0, h * 0.86, 0)); b.lathe("bark", Vector3.ZERO, [Vector2(0.11, 0), Vector2(0.03, R * 0.85)], 5, col); b.xf = keep
			var ctr := Vector3(0, h + R * flat * 0.75, 0)
			var N: int = {"neem": 34, "rain": 46, "bougain": 12}[n]
			for i in N:
				var y := 1.0 - 1.75 * (i + 0.5) / N; var a := i * 2.39996; var q := sqrt(maxf(0, 1 - y * y)); var dir := Vector3(cos(a) * q, y, sin(a) * q); var p := ctr + dir * Vector3(R, R * flat, R) * r.randf_range(0.62, 0.95)
				var s := R * r.randf_range(0.36, 0.50); var nb := Basis(Quaternion(Vector3.BACK, (dir + Vector3(r.randf() - 0.5, 0.45, r.randf() - 0.5)).normalized())) * Basis(Vector3.BACK, r.randf() * TAU); var ao := lerpf(0.50, 1.05, clampf(dir.y * 0.5 + 0.5, 0, 1))
				b.card("leaf_" + n, p + nb * Vector3(-s, -s, 0), p + nb * Vector3(s, -s, 0), p + nb * Vector3(s, s, 0), p + nb * Vector3(-s, s, 0), dir + Vector3.UP * 0.35, Color(ao, ao, ao))
		"palm":
			var H := 8.6; var prev := Vector3.ZERO; var pr := []
			for i in 9: pr.append(Vector3(sin(i / 8.0 * 1.3) * 0.9, i / 8.0 * H, 0))
			for i in 8:
				var d: Vector3 = pr[i + 1] - pr[i]; var k := b.xf; b.xf = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), pr[i]); b.lathe("bark", Vector3.ZERO, [Vector2(0.21 - i * 0.012, 0), Vector2(0.185 - i * 0.012, d.length() + 0.02)], 8, Color(0.72, 0.66, 0.57)); b.xf = k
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
			var src := Vehicle.model(n); var am := ArrayMesh.new(); var by := {}
			for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var nm: String = mi.mesh.surface_get_material(i).resource_name; if not by.has(nm): var st := SurfaceTool.new(); by[nm] = [st, mi.get_surface_override_material(i) if mi.get_surface_override_material(i) else mi.mesh.surface_get_material(i)]
					by[nm][0].append_from(mi.mesh, i, mi.transform)
			for k in by:
				am = by[k][0].commit(am); var mt: Material = by[k][1]; if mt is StandardMaterial3D: mt = mt.duplicate(); mt.vertex_color_use_as_albedo = true
				am.surface_set_material(am.get_surface_count() - 1, mt)
			src.free(); _c[n] = am; return am
	_c[n] = b.commit(); return _c[n]
