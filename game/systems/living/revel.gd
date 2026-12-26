class_name Revel
## The stage as at a village festival: a striped cloth roof with a wavy edge on red and yellow poles, round printed cloth under it, pleated sides, leaves, wooden speakers,
## a banner of the goddess with small lamps, a poster with invented faces, the fire pot on its three legs, women with joined hands and two friends who dance in step.
const RED := Color(0.76, 0.10, 0.08)
const STRIPE := [Color(0.76, 0.10, 0.08), Color(0.08, 0.42, 0.18), Color(0.40, 0.12, 0.50), Color(0.95, 0.74, 0.12)]
const PINK := Color(0.92, 0.36, 0.55)
static func dress(F: Fair, s: Fair.Site) -> void:
	var b := MeshBuilder.new(); var z := -s.r * 0.5; var y := F._y(s, 0, z); var hx := 5.2; var z0 := z - 2.4; var z1 := z + 3.6; var top := y + 5.6
	for x in [-hx, 0.0, hx]: for zz in ([z1] if x == 0.0 else [z0, z1]):      # poles wound in red and yellow
		if x == 0.0: continue
		for i in 12: b.lathe("cloth", Vector3(x, F._y(s, x, zz) + i * 0.46, zz), [Vector2(0.075, 0), Vector2(0.075, 0.46)], 8, RED if i % 2 else STRIPE[3])
	var n := 20
	for i in n:      # the roof hangs a little between the poles
		var u := float(i) / n; var v := float(i + 1) / n; var c: Color = STRIPE[i % 4]; var f := func(k: float, d: float) -> Vector3: return Vector3(-hx + 2 * hx * k, top - 0.55 * sin(PI * k) * 0.6 + 0.5 * sin(PI * d), lerpf(z0, z1, d))
		for j in 4: var d0 := j / 4.0; var d1 := (j + 1) / 4.0; b.quad("cloth", f.call(u, d1), f.call(v, d1), f.call(v, d0), f.call(u, d0), c); b.quad("cloth", f.call(u, d0), f.call(v, d0), f.call(v, d1), f.call(u, d1), c.darkened(0.25))
		for q in [[1.0, 1.0], [0.0, -1.0]]:      # the wavy edge
			var A: Vector3 = f.call(u, q[0]); var B: Vector3 = f.call(v, q[0]); var m := (A + B) / 2 - Vector3.UP * 0.62; var A2 := A - Vector3.UP * 0.34; var B2 := B - Vector3.UP * 0.34
			b.quad("cloth", A2, B2, B, A, c); b.quad("cloth", B2, A2, A, B, c); b.quad("cloth", A2, m, B2, B2, c); b.quad("cloth", B2, m, A2, A2, c)
	for k in 3:      # round prints under the roof
		var c := Vector3(-3.2 + k * 3.2, top - 0.42, z + 0.7); for r in [[1.15, Color(0.95, 0.45, 0.06)], [0.86, Color(0.98, 0.80, 0.25)], [0.60, RED], [0.32, Color(0.98, 0.92, 0.78)]]:
			c.y -= 0.012; for i in 16: var a := i * TAU / 16; var e := (i + 1) * TAU / 16; var w: float = r[0] * (1.0 if i % 2 else 0.90); var w2: float = r[0] * (0.90 if i % 2 else 1.0); b.quad("cloth", c, c + Vector3(cos(a) * w, 0, sin(a) * w), c + Vector3(cos(e) * w2, 0, sin(e) * w2), c, r[1])
	for sd in [-1.0, 1.0]:      # pleated sides, pink, with a cream and gold band above
		var x: float = sd * (hx - 0.1); var N := 22
		for i in N:
			var a := lerpf(z0, z1 - 1.4, float(i) / N); var e := lerpf(z0, z1 - 1.4, float(i + 1) / N); var oa := 0.07 if i % 2 else -0.07; var A := Vector3(x + oa, y + 0.2, a); var B := Vector3(x - oa, y + 0.2, e); var H := Vector3.UP * 3.6; var c := PINK.darkened(0.12 * (i % 2)); b.quad("cloth", A, B, B + H, A + H, c); b.quad("cloth", B, A, A + H, B + H, c)
		b.box("cloth", Vector3(x, y + 4.05, (z0 + z1 - 1.4) / 2), Vector3(0.18, 0.55, z1 - 1.4 - z0), Color(0.96, 0.90, 0.70), "fblrtd"); b.box("gloss", Vector3(x, y + 3.80, (z0 + z1 - 1.4) / 2), Vector3(0.20, 0.08, z1 - 1.4 - z0), Color(0.90, 0.68, 0.16), "fblrtd")
		for i in 7: var a := i * 0.9 - 2.7; b.xf = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.75), Vector3(sd * hx, F._y(s, sd * hx, z1) + 3.2, z1 + 0.1)); b.box("gloss", Vector3(0, 0.85, 0), Vector3(0.36, 1.7, 0.02), Color(0.22, 0.52, 0.14).lightened(0.06 * (i % 3)), "fblrtd")      # a banana plant tied to each front pole
		b.xf = Transform3D(); b.lathe("dirt", Vector3(sd * (hx + 0.16), F._y(s, sd * hx, z1), z1 + 0.1), [Vector2(0.13, 0), Vector2(0.09, 3.3)], 9, Color(0.45, 0.55, 0.26))
		for k in 2:      # speakers of wood, one upon the other
			var c := Vector3(sd * 5.95, F._y(s, sd * 5.95, z1 - 0.4) + 0.55 + k * 1.1, z1 - 0.4); b.box("wood", c, Vector3(0.95, 1.08, 0.75), Color(0.34, 0.20, 0.10), "fblrt"); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), c + Vector3(0, 0, 0.38)); b.lathe("flat", Vector3.ZERO, [Vector2(0.38, 0), Vector2(0.36, 0.03), Vector2(0.10, -0.05), Vector2(0, 0.0)], 20, Color(0.05, 0.05, 0.055)); b.xf = Transform3D()
	for i in 34: var x := -hx + (i + 0.5) * 2 * hx / 34; b.xf = Transform3D(Basis(Vector3.BACK, sin(i * 2.1) * 0.15), Vector3(x, top - 0.55 * sin(PI * (x + hx) / (2 * hx)) * 0.6 - 0.66, z1 + 0.03)); b.quad("gloss", Vector3(-0.07, -0.02, 0), Vector3(0.0, -0.38, 0.03), Vector3(0.07, -0.02, 0), Vector3(0, 0.04, 0), Color(0.16, 0.42, 0.10).lightened(0.05 * (i % 3)))      # mango leaves
	b.xf = Transform3D(); _banner(F, s, b, Vector3(0, y + 4.25, z0 + 0.42)); _poster(F, s, b); _fire(F, s, b); F._mesh(s, b)
	var W := [["woman_sari", {"bottom": Color(0.10, 0.45, 0.22), "accent": Color(0.90, 0.72, 0.18)}], ["woman_sari", {"bottom": Color(0.93, 0.88, 0.74), "accent": RED}], ["woman_sari", {"bottom": RED, "accent": Color(0.95, 0.78, 0.2)}], ["woman_sari", {"bottom": Color(0.95, 0.76, 0.10), "accent": Color(0.50, 0.1, 0.3)}], ["woman_salwar", {"top": Color(0.14, 0.32, 0.66)}]]
	for i in W.size(): F._man(s, 3.4 + i * 0.75, s.r * 0.28 + 0.3 * (i % 2), atan2(4.9 - (3.4 + i * 0.75), 1.4), W[i][0], "pray", 0.0, W[i][1])
	var A := F._man(s, -4.4, s.r * 0.42, 0.3, "man_shirt", "dance", 0.0, {"top": Color(0.30, 0.48, 0.80), "bottom": Color(0.52, 0.64, 0.78)}); var B := F._man(s, -3.0, s.r * 0.42, 0.3, "man_veshti", "dance", 0.0, {"top": Color(0.94, 0.94, 0.92), "bottom": Color(0.10, 0.36, 0.18)}); B.rig._t = A.rig._t; s.set_meta("friends", [A, B])
static func _banner(F: Fair, s: Fair.Site, b: MeshBuilder, o: Vector3) -> void:
	b.box("cloth", o, Vector3(5.4, 1.5, 0.05), PINK, "fb"); b.box("cloth", o + Vector3(0, 0, 0.03), Vector3(5.1, 1.24, 0.02), Color(0.80, 0.10, 0.34), "f"); for i in 26: b.lathe("glow", o + Vector3(-2.62 + i * 0.21, 0.72, 0.05), [Vector2(0, 0), Vector2(0.035, 0.03), Vector2(0, 0.07)], 6, STRIPE[3] if i % 2 else Color(1, 0.35, 0.2))
	for i in 26: b.lathe("glow", o + Vector3(-2.62 + i * 0.21, -0.78, 0.05), [Vector2(0, 0), Vector2(0.035, 0.03), Vector2(0, 0.07)], 6, Color(1, 0.35, 0.2) if i % 2 else STRIPE[3])
	var w: String = {"Tamil Nadu": "அருள்மிகு அம்மன் திருவிழா", "Kerala": "ദേവി ഉത്സവം", "Karnataka": "ದೇವಿ ಜಾತ್ರೆ"}.get(World.P.head.state, "देवी उत्सव"); var l := Label3D.new(); l.text = w; l.font = Style.font(false, 800); l.font_size = 60; l.pixel_size = minf(0.0085, 4.7 / maxf(1.0, l.font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x)); l.modulate = Color(1, 0.93, 0.45); l.outline_size = 12; l.outline_modulate = Color(0.35, 0.02, 0.10); l.position = o + Vector3(0, 0, 0.06); l.visibility_range_end = 70; s.add_child(l)
## Faces drawn from numbers: nobody real.
static func _poster(F: Fair, s: Fair.Site, b: MeshBuilder) -> void:
	var x := -7.6; var z := -1.2; var y := F._y(s, x, z); var r := RandomNumberGenerator.new(); r.seed = 41; b.xf = Transform3D(Basis(Vector3.UP, 0.55), Vector3(x, y, z)); for sd in [-1.7, 1.7]: b.box("wood", Vector3(sd, 1.7, -0.06), Vector3(0.09, 3.4, 0.09), Color(0.46, 0.32, 0.18), "fblrt")
	b.box("cloth", Vector3(0, 2.35, 0), Vector3(3.5, 2.3, 0.05), STRIPE[3], "fb"); b.box("cloth", Vector3(0, 3.22, 0.03), Vector3(3.4, 0.46, 0.02), RED, "f"); b.box("cloth", Vector3(0, 1.36, 0.03), Vector3(3.4, 0.26, 0.02), RED, "f")
	for i in 10:
		var c := Vector3(-1.32 + (i % 5) * 0.66, 2.62 - int(i / 5) * 0.72, 0.035); var skin: Color = Npc.SKINS[r.randi() % 4]; var hair := Color(0.05, 0.04, 0.04) if r.randf() < 0.75 else Color(0.55, 0.54, 0.52)
		for q in [[0.29, Color(0.98, 0.95, 0.85), Vector3.ZERO], [0.175, hair, Vector3(0, 0.055, 0.004)], [0.145, skin, Vector3(0, 0.005, 0.008)]]:
			for k in 14: var a := k * TAU / 14; var e := (k + 1) * TAU / 14; var o: Vector3 = c + q[2]; b.quad("flat", o, o + Vector3(cos(a), sin(a), 0) * q[0], o + Vector3(cos(e), sin(e), 0) * q[0], o, q[1])
		b.quad("flat", c + Vector3(-0.20, -0.255, 0.012), c + Vector3(0.20, -0.255, 0.012), c + Vector3(0.11, -0.13, 0.012), c + Vector3(-0.11, -0.13, 0.012), Color(0.95, 0.95, 0.93) if i % 3 else RED)
		for sd in [-0.055, 0.055]: b.box("flat", c + Vector3(sd, 0.02, 0.012), Vector3(0.035, 0.018, 0.006), Color(0.05, 0.03, 0.03), "f")
		b.box("flat", c + Vector3(0, -0.075, 0.012), Vector3(0.07, 0.014, 0.006), Color(0.50, 0.16, 0.14), "f"); if r.randf() < 0.6: b.box("flat", c + Vector3(0, -0.045, 0.013), Vector3(0.10, 0.022, 0.006), hair, "f")
	for i in 16: var a := i / 15.0; b.lathe("cloth", Vector3(-1.7 + 3.4 * a, 3.55 - 0.35 * sin(PI * a), 0.07), [Vector2(0, 0), Vector2(0.07, 0.05), Vector2(0, 0.11)], 6, Color(1, 0.55, 0.05) if i % 2 else Color(1, 0.85, 0.15))
	b.xf = Transform3D()
## The fire pot on an orange stand with three legs, garlands and a yellow cloth.
static func _fire(F: Fair, s: Fair.Site, b: MeshBuilder) -> void:
	var c := Vector3(4.9, F._y(s, 4.9, s.r * 0.28 + 1.4), s.r * 0.28 + 1.4); for i in 3: var a := i * TAU / 3 + 0.3; b.xf = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.20), c + Vector3(sin(a), 0, cos(a)) * 0.34); b.box("paint", Vector3(0, 0.52, -0.10), Vector3(0.07, 1.06, 0.07), Color(0.95, 0.42, 0.05), "fblrt")
	b.xf = Transform3D(); b.lathe("cloth", c + Vector3.UP * 0.86, [Vector2(0.30, 0), Vector2(0.33, 0.10), Vector2(0.30, 0.18)], 14, STRIPE[3]); b.lathe("dirt", c + Vector3.UP * 1.0, [Vector2(0, 0), Vector2(0.24, 0.06), Vector2(0.32, 0.22), Vector2(0.25, 0.36), Vector2(0.28, 0.42), Vector2(0.20, 0.38)], 16, Color(0.42, 0.18, 0.09))
	for i in 20: var a := i * TAU / 20; b.lathe("cloth", c + Vector3(cos(a) * 0.33, 1.14 - 0.10 * absf(sin(a * 2.5)), sin(a) * 0.33), [Vector2(0, 0), Vector2(0.05, 0.04), Vector2(0, 0.09)], 6, Color(1, 0.55, 0.05) if i % 2 else Color(0.98, 0.95, 0.9))
	var p := CPUParticles3D.new(); p.position = c + Vector3.UP * 1.36; var q := QuadMesh.new(); q.size = Vector2(0.34, 0.44); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = Spray._soft(); q.material = m
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1.0, 0.75, 0.25, 0.9), Color(1.0, 0.35, 0.05, 0.6), Color(0.5, 0.08, 0.0, 0.0)]); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0]); p.mesh = q; p.amount = 22; p.lifetime = 0.7; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.12; p.direction = Vector3.UP; p.spread = 12; p.gravity = Vector3(0, 1.2, 0); p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.3; p.color_ramp = g; p.visibility_range_end = 70; s.add_child(p)
