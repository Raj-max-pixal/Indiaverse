class_name Wardrobe
## Clothes, caps, spectacles, beards and the face of the hero, cut at runtime out of the bodies in assets/characters.

# --- where things sit ------------------------------------------------------------
static var _eye := {}
## The middle between both eyes, at the front of the eyeballs, in the resting skeleton. Both eyes are one surface, so all of its points count.
static func eyes(rig: CharacterRig) -> Vector3:
	var node := rig.head if rig.head else rig.mesh; var m := node.mesh as ArrayMesh; var k := m.get_instance_id(); if _eye.has(k): return _eye[k]
	var at := rig.skel.get_bone_global_rest(rig.skel.find_bone("head")).origin + Vector3(0, 0.041, 0.10)
	for i in m.get_surface_count():
		var n := m.surface_get_name(i); if m.surface_get_material(i): n = m.surface_get_material(i).resource_name
		if n != "eyes": continue
		var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; var box := AABB(v[0], Vector3.ZERO)
		for p in v: box = box.expand(p)
		at = Vector3(box.get_center().x, box.get_center().y, box.end.z)
	_eye[k] = at; return at

# --- pieces of clothing out of the bodies --------------------------------------------
const ARM := [5, 6, 7, 8, 9, 10, 11]      # numbers of the bones of the left arm; the right one is 11 further. All bodies share them.
const LEG := [12, 13, 14, 15]
static var _src := {}
## Everything about one body file: its mesh and where the joints rest.
static func body(kind: String) -> Dictionary:
	if _src.has(kind): return _src[kind]
	var q: Node = load(CharacterRig.DIR % kind).instantiate(); var mi: MeshInstance3D = q.find_children("*", "MeshInstance3D", true, false)[0]; var sk: Skeleton3D = q.find_children("*", "Skeleton3D", true, false)[0]; var J := PackedVector3Array(); var at := {}
	for i in mi.skin.get_bind_count(): J.append(mi.skin.get_bind_pose(i).affine_inverse().origin)
	for i in mi.mesh.get_surface_count(): at[mi.mesh.surface_get_material(i).resource_name] = i
	_src[kind] = {"mesh": mi.mesh, "joints": J, "at": at}; q.free(); if sk: pass
	return _src[kind]
## One surface of a body, moved over to the joints of another body. All rest rotations are none, so every point goes along with its bones.
static func piece(kind: String, surf: String, to: PackedVector3Array) -> Array:
	var B := body(kind); if not B.at.has(surf): return []
	var a: Array = (B.mesh as Mesh).surface_get_arrays(B.at[surf]); var J: PackedVector3Array = B.joints; if to == J or J.is_empty(): return a
	return _move(a, J, to)
static func _move(a: Array, J: PackedVector3Array, to: PackedVector3Array) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var d := PackedVector3Array(); for i in J.size(): d.append(to[i] - J[i])
	for i in v.size(): var k := i * 4; v[i] += d[b[k]] * w[k] + d[b[k + 1]] * w[k + 1] + d[b[k + 2]] * w[k + 2] + d[b[k + 3]] * w[k + 3]
	a[Mesh.ARRAY_VERTEX] = v; return a
## How the body itself is built: m muscle 0..1, f fat 0..1. Clothes are taken along, so they always fit.
static func _flesh(a: Array, J: PackedVector3Array, m: float, f: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in v.size():
		var p := v[i]; var k := i * 4; var up := 0.0; var fo := 0.0; var th := 0.0; var sh := 0.0; var bo := 0.0; var o := 0
		for j in 4:
			var x := b[k + j]; var y := w[k + j]; if y <= 0.0: continue
			if x >= 16: o = 11
			match x - (11 if x >= 16 else 0):
				6: up += y
				7: fo += y
				12: th += y
				13: sh += y
				2, 3, 5: bo += y
				1: bo += y
		var g := Vector3.ZERO
		if up > 0.0: var A := J[6 + o]; var D := J[7 + o] - A; var t := clampf((p - A).dot(D) / D.length_squared(), 0, 1); var r := p - (A + D * t); g += r * up * m * (0.32 * sin(PI * clampf(t * 0.92 + 0.04, 0, 1)) + 0.05 * (1.0 - t)) + r * up * f * 0.16
		if fo > 0.0: var A := J[7 + o]; var D := J[8 + o] - A; var t := clampf((p - A).dot(D) / D.length_squared(), 0, 1); g += (p - (A + D * t)) * fo * (m * 0.26 * sin(PI * clampf(0.35 + t * 0.62, 0, 1)) + f * 0.10)
		if th > 0.0: var A := J[12 + o]; var D := J[13 + o] - A; var t := clampf((p - A).dot(D) / D.length_squared(), 0, 1); g += (p - (A + D * t)) * th * (m * 0.10 + f * 0.12) * (1.0 - t * 0.5) * Vector3(0.7, 0, 1)
		if sh > 0.0: var A := J[13 + o]; var D := J[14 + o] - A; var t := clampf((p - A).dot(D) / D.length_squared(), 0, 1); g += (p - (A + D * t)) * sh * m * 0.14 * sin(PI * clampf(t * 1.3, 0, 1))
		if bo > 0.0:
			var hi := smoothstep(1.18, 1.40, p.y) * (1.0 - smoothstep(1.50, 1.58, p.y)); var lo := smoothstep(0.92, 1.05, p.y) * (1.0 - smoothstep(1.12, 1.28, p.y))
			g.x += p.x * bo * (hi * m * 0.13 - lo * m * 0.02 + lo * f * 0.14); g.z += (0.030 * hi * m * (1.0 - smoothstep(0.10, 0.17, absf(p.x))) * float(p.z > 0.03) + 0.055 * lo * f * smoothstep(0.0, 0.08, p.z)) * bo; if p.z < 0.0: g.z -= 0.014 * hi * m * bo
			g.y += 0.016 * m * bo * smoothstep(1.46, 1.53, p.y) * (1.0 - smoothstep(1.56, 1.60, p.y)) * smoothstep(0.045, 0.075, absf(p.x))      # the slope from neck to shoulder
		v[i] = p + g
	a[Mesh.ARRAY_VERTEX] = v
## Looser, longer, wider: what makes an oversized shirt or a pair of baggy trousers out of a plain one.
static func _loose(a: Array, J: PackedVector3Array, R: Dictionary, part: String) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if part == "bottom":
		var g: float = R.get("baggy", 0.0); var cuff: float = R.get("cuff", 0.35); var short: float = R.get("short", 0.0)
		for i in v.size():
			var p := v[i]; var o := 0 if p.x > 0 else 11; var A := J[12 + o]; var D := J[14 + o] - A; var t := clampf((A.y - p.y) / (A.y - J[14 + o].y), 0, 1); var c := A + D * t; var r := Vector3(p.x - c.x, 0, p.z - c.z); var inn := 0.45 if r.x * p.x < 0 else 1.0
			var f := g * lerpf(0.35, 1.0, smoothstep(0.0, 0.30, t)) * (1.0 - (1.0 - cuff) * smoothstep(0.72 if cuff < 1.0 else 0.35, 1.0, t)); var an := atan2(r.x, r.z)
			p += r.normalized() * f * inn * (0.036 + 0.006 * sin(an * 3.0 + p.y * 9.0) + 0.006 * sin(p.y * 46.0 + an) * smoothstep(0.62, 0.95, t))
			if short > 0.0: p.y = maxf(p.y, A.y - (A.y - J[14 + o].y) * short)
			v[i] = p
		if short > 0.0:      # cut off above the knee: what is below the hem goes away
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var out := PackedInt32Array(); var y0 := J[12].y - (J[12].y - J[14].y) * short + 0.0005; var t := 0
			while t < ix.size():
				if v[ix[t]].y > y0 or v[ix[t + 1]].y > y0 or v[ix[t + 2]].y > y0: out.append(ix[t]); out.append(ix[t + 1]); out.append(ix[t + 2])
				t += 3
			a[Mesh.ARRAY_INDEX] = out
	else:
		var g: float = R.get("grow", 0.0); var l: float = R.get("len", 0.0); var sl: float = R.get("sleeve", 0.0)
		for i in v.size():
			var p := v[i]; var k := i * 4; var up := 0.0; var o := 0
			for j in 4: var x := b[k + j]; if w[k + j] > 0.0: if x == 6 or x == 17: up += w[k + j]; if x >= 16: o = 11
			var hem := 1.0 - smoothstep(1.02, 1.30, p.y); var nk := smoothstep(1.50, 1.56, p.y); var r := Vector3(n[i].x, n[i].y * 0.3, n[i].z)
			p += r * (g * (1.0 - 0.85 * nk) * (0.7 + 0.9 * hem) + 0.004 * hem * float(g > 0.0) * sin(atan2(p.x, p.z) * 7.0)) * (1.0 - 0.75 * up)
			if up > 0.0: var A := J[6 + o]; var D := J[7 + o] - A; var t := clampf((p - A).dot(D) / D.length_squared(), 0, 1); p += D.normalized() * sl * t * up + n[i] * up * g * 1.5 * smoothstep(0.10, 0.65, t)      # the shoulder stays where it is, the sleeve gets wide
			p.y -= l * (1.0 - smoothstep(0.96, 1.24, p.y)); v[i] = p
	a[Mesh.ARRAY_VERTEX] = v
## A picture on the front and the back of a shirt: the second set of coordinates looks straight at the chest. The picture has the front in its left half, the back in its right half.
const SHORT := Rect2(-0.22, 0.94, 0.44, 0.66)
static func _panel(a: Array, tall := false) -> void:
	var PANEL := Rect2(-0.22, 0.50, 0.44, 1.10) if tall else SHORT
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var u := PackedVector2Array(); u.resize(v.size()); var s := PackedByteArray(); s.resize(v.size())
	for i in v.size():
		var arm := 0.0; for j in 4: var x := b[i * 4 + j] % 11; if b[i * 4 + j] in [6, 7, 17, 18] and x >= 0: arm += w[i * 4 + j]
		var f := v[i].z > 0.015 + 0.0 * n[i].z; s[i] = 0 if arm > 0.55 else (1 if f else 2); var q := Vector2(clampf((v[i].x - PANEL.position.x) / PANEL.size.x, 0, 1), clampf(1.0 - (v[i].y - PANEL.position.y) / PANEL.size.y, 0, 1)); u[i] = Vector2(q.x * 0.5, q.y) if f else Vector2(0.5 + (1.0 - q.x) * 0.5, q.y)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var t := 0; var twin := {}; var add := PackedInt32Array()
	while t < ix.size():      # triangles between front, back and sleeves show nothing of the picture
		if s[ix[t]] != s[ix[t + 1]] or s[ix[t]] != s[ix[t + 2]] or s[ix[t]] == 0:
			for j in 3: var i := ix[t + j]; if not twin.has(i): twin[i] = v.size() + add.size(); add.append(i)
			for j in 3: ix[t + j] = twin[ix[t + j]]
		t += 3
	a[Mesh.ARRAY_INDEX] = ix; var tg: Variant = a[Mesh.ARRAY_TANGENT]; var uv: Variant = a[Mesh.ARRAY_TEX_UV]; var co: Variant = a[Mesh.ARRAY_COLOR]
	for i in add:
		v.append(v[i]); n.append(n[i]); u.append(Vector2.ZERO)
		if tg: for j in 4: tg.append(tg[i * 4 + j])
		if uv: uv.append(uv[i])
		if co: co.append(co[i])
		for j in 4: b.append(b[i * 4 + j]); w.append(w[i * 4 + j])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TANGENT] = tg; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = co; a[Mesh.ARRAY_BONES] = b; a[Mesh.ARRAY_WEIGHTS] = w; a[Mesh.ARRAY_TEX_UV2] = u
static func _thin(a: Array, J: PackedVector3Array) -> void:      # bare lower legs out of tight trousers
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size(): var o := 0 if v[i].x > 0 else 11; var t := clampf((J[13 + o].y - v[i].y) / (J[13 + o].y - J[14 + o].y), 0, 1); var c := J[13 + o].lerp(J[14 + o], t); v[i].x = lerpf(c.x, v[i].x, 0.86); v[i].z = lerpf(c.z, v[i].z, 0.86)
	a[Mesh.ARRAY_VERTEX] = v
static func _press(a: Array) -> Array:      # hair under a cap lies flat, however long it is
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c := Vector3(0, 1.735, 0.050)
	for i in v.size():
		var d := v[i] - c; if d.y < -0.02: continue
		var r := Vector3(d.x / 0.084, d.y / 0.090, d.z / 0.104).length(); if r > 1.0: v[i] = v[i].lerp(c + d / r, smoothstep(-0.02, 0.012, d.y))
	a[Mesh.ARRAY_VERTEX] = v; return a
static func _ears(a: Array) -> void:      # the picture of the skin is black where the ears are: they take the colour of the cheek
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var best := 0; var d := 9.0
	for i in v.size(): var q := v[i].distance_squared_to(Vector3(0.062, 1.655, 0.095)); if q < d: d = q; best = i
	var c := u[best]; for i in v.size(): if absf(v[i].x) > 0.0765 and v[i].y > 1.63 and v[i].y < 1.75: u[i] = c
	a[Mesh.ARRAY_TEX_UV] = u
static func _only_neck(a: Array) -> void:      # what is worn under a jacket shows at the collar only
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var o := PackedInt32Array(); var t := 0
	while t < ix.size():
		var c := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0; if c.y > 1.40 and absf(c.x) < 0.075: o.append(ix[t]); o.append(ix[t + 1]); o.append(ix[t + 2])
		t += 3
	for i in v.size(): v[i].z -= 0.006 * signf(v[i].z)
	a[Mesh.ARRAY_INDEX] = o; a[Mesh.ARRAY_VERTEX] = v
## A piece that is not cut from a body but built: every point hangs on one bone.
static func _solid(b: MeshBuilder, bone: int) -> Array:
	var s: MeshBuilder.Surf = b.surfs.values()[0]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = s.v; a[Mesh.ARRAY_NORMAL] = s.n; a[Mesh.ARRAY_TANGENT] = s.t; a[Mesh.ARRAY_TEX_UV] = s.u; a[Mesh.ARRAY_COLOR] = s.c; a[Mesh.ARRAY_INDEX] = s.i; var bo := PackedInt32Array(); var w := PackedFloat32Array(); bo.resize(s.v.size() * 4); w.resize(s.v.size() * 4)
	for i in s.v.size(): bo[i * 4] = bone; w[i * 4] = 1.0
	a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = w; return a
## A thick soft tube bent along points with their radii, smooth all around.
static func tube(b: MeshBuilder, mat: String, pts: Array, rad: Array, col: Color, n := 10, flat := 1.0) -> void:
	var s := b.surf(mat); var k := s.v.size(); var up := Vector3.UP
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var x := d.cross(up).normalized(); if x.length() < 0.5: x = Vector3.RIGHT
		var y := x.cross(d).normalized()
		for j in n + 1: var t := TAU * j / n; var o := x * cos(t) * flat + y * sin(t); s.v.append(pts[i] + o * rad[i]); s.n.append((x * cos(t) / flat + y * sin(t)).normalized()); s.t.append_array([d.x, d.y, d.z, 1.0]); s.u.append(Vector2(float(j) / n, i * 0.2)); s.c.append(col)
	for i in pts.size() - 1: for j in n: var p := k + i * (n + 1) + j; var q := p + n + 1; s.i.append_array([p, p + 1, q, p + 1, q + 1, q])
static func _hood(col: Color) -> MeshBuilder:      # thrown back: a soft roll round the neck, heavy between the shoulder blades
	var b := MeshBuilder.new(); var P := []; var R := []
	for i in 19: var a := lerpf(-2.55, 2.55, i / 18.0); var k := (cos(a) + 1.0) * 0.5; P.append(Vector3(sin(a) * (0.088 + 0.012 * k), 1.572 - 0.050 * k + (1.0 - k) * -0.075, 0.026 - cos(a) * (0.082 + 0.020 * k) + (1.0 - k) * 0.030)); R.append(0.018 + 0.046 * k * k)
	tube(b, "cloth", P, R, col, 12, 1.0); return b

# --- putting the hero together ----------------------------------------------------------
static var _done := {}
static func fit_key() -> String: var B := Body.book(); return "%d %d %s" % [roundi(B.fit * 6), roundi(B.fat * 5), str(GameState.more.get("face", {}))]
## The mesh the hero wears today: only what can be seen, shaped, cut and printed. R is the recipe of the outfit.
static func hero_mesh(model: String, R: Dictionary, shoes: String, hat := false) -> ArrayMesh:
	var key := "%s|%s|%s|%s|%s" % [model, str(R), shoes, fit_key() + hair_style(), hat]; if _done.has(key): return _done[key]
	var B := Body.book(); var own := float((GameState.more.get("face", {}) as Dictionary).get("body", 0.0)); var m := clampf(0.42 + 0.68 * float(B.fit) + 0.32 * own, 0, 1.25); var f := clampf(float(B.fat) * 0.9 - 0.05 + 0.10 * maxf(0.0, own), 0, 1); var S := body(model); var J: PackedVector3Array = S.joints; var o := ArrayMesh.new(); var L := []; var F: Dictionary = GameState.more.get("face", {})
	for n in S.at:
		if n in ["shoes01", "shoes02", "shoes03", "sandals"] and n != shoes or n == "feet" and not shoes in ["sandals", "bare"]: continue
		if n == "top" and R.has("top") or n == "bottom" and R.has("bottom") or n == "accent" and (R.has("top") or R.has("bottom")) or n == "hair" and hair_style() != "": continue
		L.append([n, model, n])
	for n in ["top", "bottom", "accent"]: if R.has(n) and R[n] != "": L.append([n, String(R[n]).get_slice(":", 0), String(R[n]).get_slice(":", 1) if ":" in String(R[n]) else n])
	if R.has("bare"): L.append(["shin", "man_kurta", "bottom"])
	if R.has("inner"): L.append(["inner", R.inner, "top"])
	for q in L:
		var a := piece(q[1], q[2], J); if a.is_empty(): continue
		var n: String = q[0]; if n == "skin": _ears(a)
		if n in ["skin", "brow", "lash", "eyes", "hair"]: face(a, F, n)
		if not n in ["brow", "lash", "eyes", "hair", "shoes01", "shoes02", "shoes03", "sandals", "feet"]: _flesh(a, J, m, f)
		if n == "inner": _only_neck(a)
		if n == "shin": _thin(a, J)
		if n == "hair" and hat: _press(a)
		if n == "top" or n == "bottom" or n == "accent" and R.has("len"): _loose(a, J, R, "bottom" if n == "bottom" else "top")
		if n == "top" and model == "hero_veshti" and R.is_empty(): _loose(a, J, {"grow": 0.012}, "top")
		if n == "top" and R.has("print"): _panel(a, R.print in ["zari", "sherwani", "mirror"])
		_add(o, a, n, body(q[1]).mesh.surface_get_material(body(q[1]).at[q[2]]), {} if n == "inner" or n == "bottom" and R.has("short") or n == "top" and R.has("print") else Props.simpler(body(q[1]).mesh, body(q[1]).at[q[2]]))
	if R.has("hood"): var a := _solid(_hood(Color.WHITE), 2); _flesh(a, J, m, 0.0); _add(o, a, "top", null, {})
	var hs := hair_style(); if hs != "": var a := other_hair(hs, J); if not a.is_empty(): face(a, F, "hair"); _add(o, _press(a) if hat else a, "hair", null, {})
	if _done.size() > 10: _done.erase(_done.keys()[0])
	_done[key] = o; return o
static func _add(o: ArrayMesh, a: Array, n: String, src: Material, lods: Dictionary) -> void:
	a[Mesh.ARRAY_CUSTOM0] = null; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods); var i := o.get_surface_count() - 1; o.surface_set_name(i, n); var m: StandardMaterial3D
	if src: m = src.duplicate() as StandardMaterial3D
	if m == null: m = StandardMaterial3D.new(); m.roughness = 0.92
	m.resource_name = n; o.surface_set_material(i, m)

# --- hair of the hero ----------------------------------------------------------------------
const CUTS := {"": "Short and neat", "short01": "Side parting", "short02": "Textured top", "short03": "Long on top", "afro01": "Curly", "long01": "Long hair"}
static func hair_style() -> String: return String(GameState.more.get("cut", ""))
static func other_hair(h: String, J: PackedVector3Array) -> Array:
	var m: ArrayMesh = People.hair("man_tee", h); if m == null: return []
	var a := m.surface_get_arrays(0); return _move(a, body("man_tee").joints, J)

# --- the face ----------------------------------------------------------------------------------
## [id, name, lowest, highest word]
const FACE := [["wide", "Face", "narrow", "wide"], ["long", "Face length", "short", "long"], ["jaw", "Jaw", "soft", "strong"], ["chin", "Chin", "small", "large"], ["cheek", "Cheeks", "thin", "full"], ["eye", "Eyes", "small", "large"], ["eyegap", "Eyes apart", "close", "far"], ["eyeup", "Eyes height", "low", "high"], ["brow", "Eyebrows", "low", "high"], ["nosew", "Nose", "narrow", "wide"], ["nosel", "Nose length", "short", "long"], ["noseo", "Nose bridge", "flat", "high"], ["lipw", "Mouth", "narrow", "wide"], ["lipf", "Lips", "thin", "full"], ["ears", "Ears", "close", "wide"]]
static func _b(p: Vector3, c: Vector3, r: float) -> float: return exp(-p.distance_squared_to(c) / (r * r))
## Moves the points of the hero's head. Every slider goes from -1 to 1; what is not set stays as it is.
static func face(a: Array, F: Dictionary, part: String) -> void:
	if F.is_empty(): return
	var g := {}; for q in FACE: g[q[0]] = clampf(float(F.get(q[0], 0.0)), -1.0, 1.0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var Y := 1.704; var hairy := part == "hair"
	for i in v.size():
		var p := v[i]; if p.y < 1.50: continue
		var s := signf(p.x); var x := absf(p.x); var q := Vector3(x, p.y, p.z); var d := Vector3.ZERO; var hd := smoothstep(1.55, 1.62, p.y)
		d.x += x * 0.085 * g.wide * hd; d.y += (p.y - Y) * 0.075 * g.long * hd
		if not hairy:
			var ey := Vector3(0.032, Y, 0.14); var we := _b(q, ey, 0.026); d.x += 0.0050 * g.eyegap * we; d.y += 0.0055 * g.eyeup * we
			if part == "eyes": d += (q - Vector3(0.032, Y, 0.122)) * 0.05 * g.eye
			else: d.y += (p.y - Y) * 0.34 * g.eye * _b(q, Vector3(0.032, Y, 0.147), 0.018); d.x += (x - 0.032) * 0.14 * g.eye * _b(q, Vector3(0.032, Y, 0.147), 0.018)
			d.y += 0.0050 * g.brow * (1.0 if part == "brow" else _b(q, Vector3(0.034, 1.720, 0.15), 0.014))
			if part == "skin":
				d.x += 0.0100 * g.jaw * _b(q, Vector3(0.055, 1.615, 0.075), 0.034); d.y -= 0.004 * g.jaw * _b(q, Vector3(0.050, 1.60, 0.08), 0.03)
				d.z += 0.0085 * g.chin * _b(q, Vector3(0.0, 1.598, 0.155), 0.024); d.y -= 0.0070 * g.chin * _b(q, Vector3(0.0, 1.588, 0.15), 0.026)
				var ch := _b(q, Vector3(0.046, 1.655, 0.125), 0.030); d.x += 0.0085 * g.cheek * ch; d.z += 0.0055 * g.cheek * ch
				var nw := _b(q, Vector3(0.014, 1.663, 0.160), 0.017); d.x += 0.0050 * g.nosew * nw * float(x > 0.002); d.y -= 0.0070 * g.nosel * _b(q, Vector3(0.0, 1.662, 0.17), 0.018); d.z += 0.0055 * g.noseo * _b(q, Vector3(0.0, 1.688, 0.160), 0.016)
				var lp := _b(q, Vector3(0.0, 1.633, 0.162), 0.030) * float(p.z > 0.13); d.x += x * 0.20 * g.lipw * lp; var lf := exp(-pow((p.y - 1.632) / 0.010, 2.0)) * smoothstep(0.034, 0.016, x) * float(p.z > 0.150); d.y += (p.y - 1.6325) * 0.42 * g.lipf * lf; d.z += 0.0034 * g.lipf * lf
				d.x += 0.0110 * g.ears * smoothstep(0.076, 0.088, x) * smoothstep(1.64, 1.67, p.y)
		elif p.y < 1.74: d.x += 0.004 * maxf(0, g.ears) * float(x > 0.07)
		v[i] = p + Vector3(d.x * s, d.y, d.z)
	a[Mesh.ARRAY_VERTEX] = v

# --- what the shops hang up -------------------------------------------------------------------
## [name, colour of the top, colour of the bottom, price, body, recipe]. Recipe: top, bottom, accent = whose piece it is; grow, len, sleeve = looser and longer; baggy, cuff, short = trousers; print = picture on the chest; pat, patb = woven pattern; plain = no wrinkled picture of the old cloth; ac = colour of the third piece; k = shelf.
const W := Color(0.95, 0.95, 0.93)
const K := Color(0.075, 0.075, 0.085)
const OVER := {"grow": 0.028, "len": 0.135, "sleeve": 0.075}
const HOOD := {"grow": 0.022, "len": 0.10, "hood": 1, "plain": 1, "inner": "man_tee"}
static func _r(a: Dictionary, b: Dictionary) -> Dictionary: var o := a.duplicate(); o.merge(b, true); return o
static func kind(i: int) -> String: var o: Array = Goods.OUTFITS[i]; return o[5].get("k", "Everyday") if o.size() > 5 else "Everyday"
static func kinds() -> Array:
	var L := []; for i in Goods.OUTFITS.size(): if not kind(i) in L: L.append(kind(i))
	return L
static func more() -> Array:
	var B := {"baggy": 1.0, "cuff": 1.15}; var J := {"baggy": 0.8, "cuff": 0.45, "bottom": "man_shirt", "patb": "denim"}; var KU := {"top": "man_kurta", "bottom": "man_kurta", "accent": "man_kurta"}
	return [
		# young and loose
		["Black hoodie, namma area", K, Color(0.30, 0.38, 0.54), 1450, "hero_stripe", _r(HOOD, {"print": "hood_area", "baggy": 0.7, "cuff": 0.8, "k": "Hoodies"})], ["Lilac zip hoodie, grey joggers", Color(0.60, 0.52, 0.76), Color(0.42, 0.43, 0.46), 1650, "hero_stripe", _r(HOOD, _r(J, {"print": "hood_zip", "patb": "", "k": "Hoodies"}))], ["Mustard hoodie, black baggies", Color(0.86, 0.58, 0.12), K, 1550, "hero_stripe", _r(HOOD, _r(J, {"print": "hood_og", "patb": "", "k": "Hoodies"}))], ["Bottle green hoodie, cargos", Color(0.08, 0.30, 0.22), Color(0.46, 0.42, 0.32), 1750, "hero_stripe", _r(HOOD, _r(J, {"print": "hood_area", "patb": "", "k": "Hoodies"}))],
		["Oversized Vera Level tee, baggies", K, Color(0.34, 0.42, 0.58), 799, "hero", _r(OVER, _r(B, {"print": "vera", "k": "Gen Z"}))], ["Oversized Kaapi Club tee", Color(0.30, 0.17, 0.10), Color(0.62, 0.55, 0.42), 799, "hero", _r(OVER, _r(J, {"print": "kaapi", "patb": "", "k": "Gen Z"}))], ["Oversized auto tee, black baggies", Color(0.16, 0.17, 0.19), Color(0.12, 0.12, 0.14), 849, "hero", _r(OVER, _r(B, {"print": "auto", "k": "Gen Z"}))], ["Oversized kolam tee", Color(0.36, 0.08, 0.14), W, 799, "hero", _r(OVER, _r(J, {"print": "kolam", "patb": "", "k": "Gen Z"}))],
		["Oversized Marina tee, wide jeans", Color(0.10, 0.17, 0.28), Color(0.44, 0.54, 0.70), 799, "hero", _r(OVER, _r(B, {"print": "marina", "k": "Gen Z"}))], ["Oversized Sleep Not Found tee", Color(0.17, 0.15, 0.30), Color(0.20, 0.21, 0.25), 799, "hero", _r(OVER, _r(B, {"print": "sleep", "k": "Gen Z"}))], ["White Semma tee, sky baggies", W, Color(0.55, 0.66, 0.80), 849, "hero", _r(OVER, _r(B, {"print": "semma", "k": "Gen Z"}))], ["Cream peacock tee, olive cargos", Color(0.92, 0.88, 0.76), Color(0.34, 0.36, 0.24), 849, "hero", _r(OVER, _r(J, {"print": "peacock", "patb": "", "k": "Gen Z"}))],
		["Retro stripe tee, wide jeans", W, Color(0.36, 0.44, 0.62), 749, "hero", _r(OVER, _r(B, {"print": "retro", "k": "Gen Z"}))], ["Gully XI jersey and joggers", Color(0.05, 0.36, 0.42), Color(0.10, 0.11, 0.14), 999, "hero", {"grow": 0.016, "len": 0.125, "sleeve": 0.04, "print": "gully", "bottom": "man_shirt", "baggy": 0.5, "cuff": 0.3, "k": "Sport"}], ["Blue fan jersey and shorts", Color(0.10, 0.26, 0.66), Color(0.10, 0.20, 0.50), 999, "hero", {"grow": 0.016, "len": 0.125, "sleeve": 0.04, "print": "jersey", "bottom": "man_shirt", "baggy": 0.5, "cuff": 1.0, "short": 0.50, "bare": 1, "k": "Sport"}],
		["College jacket, black jeans", Color(0.36, 0.07, 0.10), Color(0.15, 0.15, 0.18), 2900, "hero_stripe", {"grow": 0.018, "len": 0.01, "plain": 1, "inner": "man_tee", "print": "varsity", "k": "Modern"}],
		["Holiday shirt and shorts", Color(0.10, 0.44, 0.50), Color(0.80, 0.72, 0.56), 950, "hero", {"top": "man_shirt", "accent": "man_shirt", "grow": 0.012, "print": "holiday", "bottom": "man_shirt", "baggy": 0.4, "cuff": 1.0, "short": 0.50, "bare": 1, "k": "Modern"}], ["Linen shirt, beige trousers", Color(0.80, 0.86, 0.80), Color(0.74, 0.66, 0.52), 1350, "hero", {"top": "man_shirt", "accent": "man_shirt", "grow": 0.008, "print": "buttons", "bottom": "man_shirt", "baggy": 0.25, "k": "Modern"}], ["Checked shirt, black trousers", Color(0.86, 0.36, 0.26), Color(0.13, 0.13, 0.15), 1100, "hero", {"top": "man_shirt", "accent": "man_shirt", "grow": 0.006, "pat": "plaid", "bottom": "man_shirt", "k": "Modern"}], ["Black evening shirt and trousers", K, K, 1900, "hero_formal", {"plain": 1, "k": "Modern"}], ["Sand suit and tie", Color(1.9, 1.65, 1.30), Color(1.9, 1.65, 1.30), 12500, "hero_suit", {"k": "Modern"}],
		# from all over the country
		["White cotton kurta pyjama", W, Color(0.95, 0.94, 0.90), 1200, "hero", _r(KU, {"print": "buttons", "k": "Traditional"})], ["Royal blue kurta with zari", Color(0.10, 0.18, 0.50), W, 2400, "hero", _r(KU, {"print": "zari", "k": "Traditional"})], ["Maroon wedding sherwani", Color(0.42, 0.04, 0.10), Color(0.93, 0.88, 0.74), 9800, "hero", _r(KU, {"print": "sherwani", "grow": 0.012, "ac": Color(0.85, 0.66, 0.28), "k": "Traditional"})], ["Ivory sherwani with gold", Color(0.94, 0.89, 0.76), Color(0.42, 0.06, 0.12), 11500, "hero", _r(KU, {"print": "sherwani", "grow": 0.012, "ac": Color(0.85, 0.66, 0.28), "k": "Traditional"})], ["Kurta with green waistcoat", Color(0.96, 0.94, 0.86), W, 3200, "hero", _r(KU, {"print": "nehru", "k": "Traditional"})], ["Kurta with blue waistcoat", Color(0.88, 0.66, 0.30), W, 3200, "hero", _r(KU, {"print": "nehru_blue", "k": "Traditional"})], ["Garba kurta with mirror work", Color(0.78, 0.12, 0.30), Color(0.96, 0.95, 0.90), 2900, "hero", _r(KU, {"print": "mirror", "grow": 0.014, "k": "Traditional"})], ["Block print kurta and jeans", Color(0.22, 0.42, 0.36), Color(0.30, 0.38, 0.54), 1300, "hero", _r(KU, {"pat": "leaf", "bottom": "man_kurta", "patb": "denim", "k": "Traditional"})],
		["Checked lungi and vest shirt", W, Color(0.20, 0.40, 0.34), 420, "hero", {"top": "man_lungi", "bottom": "man_lungi", "accent": "man_lungi", "grow": 0.008, "patb": "plaid", "k": "Traditional"}], ["Kerala mundu, cream and gold", Color(0.95, 0.90, 0.76), Color(0.96, 0.92, 0.80), 1600, "hero", {"top": "man_lungi", "bottom": "man_lungi", "accent": "man_lungi", "grow": 0.008, "ac": Color(0.88, 0.66, 0.20), "k": "Traditional"}], ["Old style: bush shirt, bell bottoms", Color(0.90, 0.62, 0.20), Color(0.42, 0.20, 0.12), 1250, "hero", {"top": "man_shirt", "accent": "man_shirt", "pat": "bloom", "bottom": "man_shirt", "baggy": 0.7, "cuff": 2.6, "k": "Old style"}], ["Old style: hero check shirt, 1980s", Color(0.40, 0.62, 0.86), Color(0.90, 0.88, 0.82), 1150, "hero", {"top": "man_shirt", "accent": "man_shirt", "pat": "gingham", "grow": 0.004, "bottom": "man_shirt", "baggy": 0.35, "cuff": 2.0, "k": "Old style"}], ["Old style: freedom days khadi", Color(0.93, 0.90, 0.80), Color(0.92, 0.89, 0.80), 900, "hero", _r(KU, {"pat": "fine", "print": "", "k": "Old style"})]]
## Material of one surface: its own colour, the print, the woven pattern.
static func cloth_(m: StandardMaterial3D, n: String, R: Dictionary, o: Array) -> void:
	if n == "inner": m.albedo_color = Color(0.92, 0.92, 0.90); return
	if n == "shin": m.albedo_texture = null; m.normal_enabled = false; m.albedo_color = tone() * Lite.FLESH; m.roughness = 0.6; return
	if n == "accent": m.albedo_color = R.get("ac", o[1].darkened(0.10) if R.get("accent", "") != "man_lungi" else o[2].darkened(0.35)); return
	if n == "top" and R.get("plain", 0) == 1: m.albedo_texture = null; m.normal_enabled = false; m.normal_texture = null; m.roughness = 0.95
	if n == "top" and R.get("print", "") != "":
		m.detail_enabled = true; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX; m.detail_albedo = load(People.DIR + "panel_%s.png" % R.print)
	elif n == "top" and R.get("pat", "") != "": People.cloth(m, R.pat, People.ink(o[1], 0))
	if n == "bottom" and R.get("patb", "") != "": People.cloth(m, R.patb, People.ink(o[2], 0) if R.patb != "denim" else o[2].lightened(0.25))
static func tone() -> Color: var F: Dictionary = GameState.more.get("face", {}); return Player.SKIN if not F.has("tone") else (People.TONES[clampi(int(F.tone), 0, People.TONES.size() - 1)] as Color) * Color(1.0, 0.985, 0.97)
const BEARDS := {"": "Clean shaven", "moustache": "Moustache", "handlebar": "Big handlebar moustache", "pencil": "Thin moustache", "goatee": "Goatee", "short": "Short boxed beard", "stubble": "Three days old", "strap": "Chin strap"}
## The cut of the beard, painted on the skin. What grows by itself is put over it by Body.
static func beard(m: StandardMaterial3D) -> void:
	var b := String(GameState.more.get("beard", "")); if b == "" or not BEARDS.has(b): return
	m.detail_enabled = true; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX; m.detail_albedo = People.tex("mark_%s.png" % b)
static func hair_mat(m: StandardMaterial3D, c: Color) -> void:
	var h := hair_style(); if h == "": return
	People._cards(m, "hair_%s.png" % People.PIC.get(h, h), 0.35, People.BLACK * c if c != Color.WHITE else People.BLACK)

# --- caps, spectacles and everything else that is put on --------------------------------------------
const GEAR := {
	"snap_black": {"n": "Snapback, worn backwards", "p": 450, "slot": "cap", "m": "snapback", "c": Color(0.06, 0.06, 0.07)}, "snap_red": {"n": "Red snapback, backwards", "p": 450, "slot": "cap", "m": "snapback", "c": Color(0.60, 0.07, 0.08)}, "cap_white": {"n": "White cricket cap", "p": 220, "slot": "cap", "m": "cap", "c": Color(0.92, 0.92, 0.90)}, "bucket": {"n": "Bucket hat, olive", "p": 520, "slot": "cap", "m": "bucket", "c": Color(0.32, 0.34, 0.22)}, "bucket_c": {"n": "Bucket hat, cream", "p": 520, "slot": "cap", "m": "bucket", "c": Color(0.90, 0.85, 0.72)}, "beanie": {"n": "Woollen cap", "p": 280, "slot": "cap", "m": "beanie", "c": Color(0.20, 0.24, 0.38)}, "beanie_m": {"n": "Monkey cap of the hills, maroon", "p": 240, "slot": "cap", "m": "beanie", "c": Color(0.42, 0.08, 0.12)},
	"topi": {"n": "White prayer cap", "p": 120, "slot": "cap", "m": "topi", "c": Color(0.95, 0.95, 0.93)}, "gandhi": {"n": "White khadi cap", "p": 90, "slot": "cap", "m": "gandhi", "c": Color(0.95, 0.94, 0.90)}, "turban_o": {"n": "Turban, saffron", "p": 650, "slot": "cap", "m": "turban", "c": Color(0.92, 0.42, 0.08)}, "turban_b": {"n": "Turban, navy", "p": 650, "slot": "cap", "m": "turban", "c": Color(0.10, 0.16, 0.36)}, "turban_p": {"n": "Rajasthani turban, pink", "p": 900, "slot": "cap", "m": "turban", "c": Color(0.86, 0.22, 0.44)}, "straw": {"n": "Straw hat", "p": 350, "slot": "cap", "m": "straw", "c": Color(0.82, 0.68, 0.40)},
	"specs": {"n": "Black reading glasses", "p": 550, "slot": "eyes", "m": "specs", "c": Color(0.04, 0.04, 0.05)}, "specs_b": {"n": "Brown horn-rim glasses", "p": 750, "slot": "eyes", "m": "specs", "c": Color(0.26, 0.13, 0.06)}, "round": {"n": "Round wire glasses", "p": 690, "slot": "eyes", "m": "round", "c": Color(0.70, 0.55, 0.25)}, "round_d": {"n": "Round dark glasses", "p": 890, "slot": "eyes", "m": "round_dark", "c": Color(0.08, 0.08, 0.09)}, "sport_g": {"n": "Blue sports glasses", "p": 1200, "slot": "eyes", "m": "sport_dark", "c": Color(0.08, 0.26, 0.60)}, "big_g": {"n": "Large white sunglasses", "p": 990, "slot": "eyes", "m": "big_dark", "c": Color(0.90, 0.90, 0.88)},
	"idcard": {"n": "ID card on a red ribbon", "p": 40, "slot": "neck", "m": "idcard", "c": Color(0.75, 0.05, 0.07)}, "cross": {"n": "Small silver cross", "p": 900, "slot": "neck", "m": "cross", "c": Color(0.84, 0.85, 0.88)}, "rudra": {"n": "Rudraksha beads", "p": 260, "slot": "neck", "m": "beads", "c": Color(0.30, 0.13, 0.06)}, "pearls": {"n": "Pearl string for a wedding", "p": 1400, "slot": "neck", "m": "beads", "c": Color(0.93, 0.90, 0.82)}, "muffler": {"n": "Checked muffler", "p": 320, "slot": "neck", "m": "muffler", "c": Color(0.60, 0.14, 0.14)}, "angavas": {"n": "Angavastram with gold border", "p": 480, "slot": "neck", "m": "angavas", "c": Color(0.95, 0.92, 0.82)}, "tie_b": {"n": "Phones round the neck", "p": 2400, "slot": "neck", "m": "neckphones", "c": Color(0.08, 0.08, 0.09)},
	"smart": {"n": "Smart watch, black", "p": 3900, "slot": "wrist", "m": "smart", "c": Color(0.05, 0.05, 0.06)}, "bands": {"n": "Friendship bands", "p": 60, "slot": "wrist", "m": "bands", "c": Color(0.90, 0.30, 0.15)}, "thread": {"n": "Red temple thread", "p": 10, "slot": "wrist", "m": "bands", "c": Color(0.72, 0.04, 0.05)}, "stud": {"n": "Ear stud, silver", "p": 350, "slot": "ears", "m": "stud", "c": Color(0.88, 0.89, 0.92)}, "stud_g": {"n": "Ear stud, gold", "p": 4200, "slot": "ears", "m": "stud", "c": Color(0.95, 0.70, 0.22)},
	"sling": {"n": "Black sling bag", "p": 850, "slot": "back", "m": "sling", "c": Color(0.07, 0.07, 0.08)}, "jolna": {"n": "Cloth shoulder bag, jolna", "p": 260, "slot": "back", "m": "sling", "c": Color(0.62, 0.34, 0.12)},
	"kolha": {"n": "Kolhapuri sandals", "p": 650, "slot": "shoes", "m": "sandals", "c": Color(0.80, 0.50, 0.28)}, "flip": {"n": "Blue rubber slippers", "p": 120, "slot": "shoes", "m": "sandals", "c": Color(0.35, 0.60, 1.25)}, "sneak_w": {"n": "White street sneakers", "p": 2600, "slot": "shoes", "m": "shoes02", "c": Color(2.6, 2.6, 2.5)}, "sneak_g": {"n": "Neon green runners", "p": 2300, "slot": "shoes", "m": "shoes02", "c": Color(0.9, 2.2, 0.5)}, "sneak_p": {"n": "Pink and black high street shoes", "p": 2800, "slot": "shoes", "m": "shoes02", "c": Color(2.3, 0.7, 1.4)}, "jutti": {"n": "Golden wedding shoes", "p": 1800, "slot": "shoes", "m": "shoes01", "c": Color(2.4, 1.7, 0.7)}, "loaf_b": {"n": "Oxblood loafers", "p": 2100, "slot": "shoes", "m": "shoes01", "c": Color(1.0, 0.35, 0.30)}, "white_f": {"n": "White dress shoes", "p": 2700, "slot": "shoes", "m": "shoes03", "c": Color(7.0, 7.0, 6.6)}}
const SHELVES := {"access": ["cap_white", "snap_black", "snap_red", "bucket", "bucket_c", "beanie", "beanie_m", "straw", "gandhi", "topi", "turban_o", "turban_b", "turban_p", "specs", "specs_b", "round", "round_d", "sport_g", "big_g", "idcard", "cross", "rudra", "pearls", "muffler", "angavas", "smart", "bands", "thread", "stud", "sling", "jolna"], "shoes": ["sneak_w", "sneak_g", "sneak_p", "kolha", "flip", "jutti", "loaf_b", "white_f"], "jewel": ["stud", "stud_g", "cross", "pearls"], "mobile": ["smart", "tie_b"], "sports": ["cap_white", "sneak_g"], "clothes": []}
static func dome(b: MeshBuilder, mat: String, at: Vector3, rx: float, rz: float, prof: Array, c: Color, tilt := 0.0, n := 22) -> void:
	var was := b.xf; b.xf = was * Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(1, 1, rz / rx)), at); b.lathe(mat, Vector3.ZERO, prof.map(func(p): return Vector2(p.x * rx, p.y)), n, c); b.xf = was
static func peak(b: MeshBuilder, at: Vector3, rx: float, rz: float, long: float, c: Color, back := false) -> void:      # the shade of a cap: a curved tongue, thick enough to be seen from the side
	var s := -1.0 if back else 1.0; var P := []; for i in 11: var t := lerpf(-1.05, 1.05, i / 10.0); var in_ := at + Vector3(sin(t) * rx, 0, s * cos(t) * rz); P.append([in_, in_ + Vector3(sin(t) * 0.012, -0.016 - 0.012 * absf(sin(t)), s * long * pow(cos(t * 0.95), 0.6))])
	for i in 10: var q: Array = [P[i], P[i + 1]] if not back else [P[i + 1], P[i]]; b.quad("cloth", q[0][1], q[1][1], q[1][0], q[0][0], c.darkened(0.10)); b.quad("cloth", q[0][0] - Vector3(0, 0.004, 0), q[1][0] - Vector3(0, 0.004, 0), q[1][1] - Vector3(0, 0.004, 0), q[0][1] - Vector3(0, 0.004, 0), c.darkened(0.4)); b.quad("cloth", q[0][1] - Vector3(0, 0.004, 0), q[1][1] - Vector3(0, 0.004, 0), q[1][1], q[0][1], c.darkened(0.2))
## Spectacles in the right place for both eyes. E is the middle between the eyes, seen from the head bone.
static func spectacles(b: MeshBuilder, E: Vector3, k: String, c: Color, dark: bool, fine := true) -> void:
	var y := E + Vector3(0, 0.0, 0.017); var S: Array = {"specs": [0.0245, 0.0170, 4.0, 0.0034], "round": [0.0215, 0.0215, 2.0, 0.0018], "sport": [0.0300, 0.0165, 3.0, 0.0030], "big": [0.0290, 0.0250, 2.6, 0.0040], "glasses": [0.0260, 0.0200, 3.4, 0.0032], "aviator": [0.0265, 0.0225, 2.4, 0.0018]}.get(k, [0.025, 0.018, 3.5, 0.003]); var n := 18 if fine else 10
	for s in [-1, 1]:
		var m := y + Vector3(s * 0.0325, -0.003, 0); var L := []; for i in n: var a := TAU * i / n; var e: float = 2.0 / S[2]; var q := Vector2(signf(cos(a)) * pow(absf(cos(a)), e), signf(sin(a)) * pow(absf(sin(a)), e)); L.append(Vector3(q.x * S[0] * (1.0 if k != "aviator" else 1.0 + 0.10 * q.y), q.y * S[1], -0.10 * absf(q.x * s + 1.0) * 0.0 - 0.006 * maxf(0.0, q.x * s)))
		for i in n:
			var p: Vector3 = L[i]; var q: Vector3 = L[(i + 1) % n]; var t: float = S[3]; var po := p * (1.0 + t / 0.022); var qo := q * (1.0 + t / 0.022); po.z = p.z; qo.z = q.z; var z := Vector3(0, 0, 0.0025); b.quad("gloss", m + p + z, m + po + z, m + qo + z, m + q + z, c); b.quad("gloss", m + po + z, m + po - z, m + qo - z, m + qo + z, c); if fine: b.quad("gloss", m + q - z, m + qo - z, m + po - z, m + p - z, c)
			if dark: b.quad("carglass", m, m + p, m + q, m, Color.WHITE)
		b.box("gloss", y + Vector3(s * 0.0655, 0.007, -0.050), Vector3(0.003, 0.005, 0.108), c, "fblrtd"); if fine: b.box("gloss", y + Vector3(s * 0.0665, 0.002, -0.106), Vector3(0.003, 0.014, 0.006), c, "fblrtd")
	b.box("gloss", y + Vector3(0, 0.004 if k != "aviator" else 0.012, 0), Vector3(0.017, S[3] + 0.001, 0.004), c, "fblrtd"); if k == "aviator": b.box("gloss", y + Vector3(0, 0.002, 0), Vector3(0.016, 0.002, 0.003), c, "fblrtd")
## Builds a thing and says which bone carries it. j gives the resting place of a bone. "" when it is not known here.
static func gear(what: String, b: MeshBuilder, j: Callable, E: Vector3, c: Color) -> String:
	var top := E + Vector3(0, 0.034, -0.0985); var D := c.darkened(0.22)      # the middle of the head at the height of the forehead
	match what:
		"cap", "snapback":
			var B := what == "snapback"; dome(b, "cloth", top, 0.0915, 0.1130, [Vector2(0.99, -0.006), Vector2(1.0, 0.018), Vector2(0.965, 0.045), Vector2(0.86, 0.070), Vector2(0.64, 0.090), Vector2(0.34, 0.100), Vector2(0.0, 0.103)], c, -0.06); dome(b, "cloth", top + Vector3(0, 0.099, -0.006), 0.008, 0.008, [Vector2(1, 0), Vector2(0.8, 0.005), Vector2(0, 0.007)], D, 0.0, 8)
			peak(b, top + Vector3(0, 0.004, 0.0), 0.090, 0.112, 0.068, c, B)
		"helmet":
			dome(b, "gloss", top + Vector3(0, -0.02, 0), 0.112, 0.134, [Vector2(0.92, -0.085), Vector2(1.0, -0.04), Vector2(1.02, 0.03), Vector2(0.94, 0.085), Vector2(0.72, 0.125), Vector2(0.38, 0.145), Vector2(0, 0.150)], c, -0.10); b.box("carglass", top + Vector3(0, -0.02, 0.128), Vector3(0.15, 0.075, 0.012), Color.WHITE)
		"bucket":
			dome(b, "cloth", top, 0.0925, 0.1140, [Vector2(1.38, -0.040), Vector2(1.36, -0.043), Vector2(1.02, -0.002), Vector2(0.98, 0.040), Vector2(0.90, 0.076), Vector2(0.80, 0.084), Vector2(0.0, 0.088)], c); dome(b, "cloth", top, 0.0925, 0.1140, [Vector2(1.02, -0.005), Vector2(1.36, -0.044)], D)
		"straw":
			dome(b, "bark", top, 0.0935, 0.1150, [Vector2(1.72, -0.010), Vector2(1.70, -0.013), Vector2(1.05, 0.002), Vector2(1.0, 0.030), Vector2(0.94, 0.082), Vector2(0.82, 0.096), Vector2(0.0, 0.098)], c); dome(b, "cloth", top, 0.0935, 0.1150, [Vector2(1.05, 0.002), Vector2(1.70, -0.015)], D); dome(b, "cloth", top + Vector3(0, 0.005, 0), 0.0960, 0.1180, [Vector2(1.0, 0), Vector2(0.99, 0.020)], Color(0.36, 0.10, 0.10))
		"beanie":
			dome(b, "cloth", top + Vector3(0, -0.012, 0), 0.0925, 0.1150, [Vector2(1.0, -0.006), Vector2(1.04, 0.004), Vector2(1.03, 0.030), Vector2(0.99, 0.034), Vector2(0.96, 0.064), Vector2(0.80, 0.096), Vector2(0.48, 0.114), Vector2(0.0, 0.120)], c, -0.12)
		"topi": dome(b, "cloth", top + Vector3(0, 0.018, -0.004), 0.0890, 0.1100, [Vector2(1.0, -0.004), Vector2(1.0, 0.040), Vector2(0.90, 0.056), Vector2(0.50, 0.063), Vector2(0.0, 0.065)], c, -0.10)
		"gandhi":
			var P := []; for i in 21: var a := TAU * i / 20.0; P.append([top + Vector3(sin(a) * 0.0900, 0.006 - 0.010 * cos(a), cos(a) * 0.1130), top + Vector3(sin(a) * 0.022, 0.092 + 0.010 * absf(cos(a)), cos(a) * 0.1220)])
			for i in 20: b.quad("cloth", P[i][0], P[i + 1][0], P[i + 1][1], P[i][1], c, D)
			for i in 10: b.quad("cloth", P[i][1], P[i + 1][1], P[19 - i][1], P[20 - i][1], D)
		"turban":
			for i in 8:      # bands of cloth, wound one over the other, leaning left and right in turn
				var u := i / 7.0; var r := lerpf(1.06, 0.66, u * u); dome(b, "cloth", top + Vector3(0, 0.004 + 0.084 * u, -0.006 * u), 0.0930 * r, 0.1140 * r, [Vector2(0.96, -0.012), Vector2(1.03, -0.008), Vector2(1.055, 0.003), Vector2(1.01, 0.013), Vector2(0.90, 0.018)], c if i % 2 == 0 else c.darkened(0.07), (0.16 if i % 2 == 0 else -0.10) * (1.0 - u))
			dome(b, "cloth", top + Vector3(0, 0.088, -0.005), 0.072, 0.086, [Vector2(1.0, 0), Vector2(0.7, 0.018), Vector2(0, 0.024)], c.darkened(0.05)); var F := top + Vector3(0, 0.012, 0.128); b.quad("cloth", F + Vector3(-0.022, 0, 0), F + Vector3(0.022, 0, 0), F + Vector3(0.004, 0.085, -0.042), F + Vector3(-0.004, 0.085, -0.042), D)
		"specs", "round", "glasses", "aviator", "round_dark", "sport_dark", "big_dark": spectacles(b, E, what.trim_suffix("_dark"), c, what.ends_with("_dark") or what in ["glasses", "aviator"])
		"headset":
			for s in [-1, 1]: b.xf = Transform3D(Basis(Vector3.BACK, -s * PI / 2), E + Vector3(s * 0.084, -0.022, -0.108)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.0, 0.026), Vector2(0.030, 0.024), Vector2(0.036, 0.012), Vector2(0.034, 0.0)], 16, c)
			b.xf = Transform3D(); var P := []; var R := []; for i in 15: var a := PI * i / 14.0; P.append(E + Vector3(cos(a) * 0.098, sin(a) * 0.128 - 0.018, -0.106)); R.append(0.008)
			tube(b, "gloss", P, R, c, 6)
		"neckphones":
			var N: Vector3 = j.call("neck") - j.call("chest"); var P := []; var R := []; for i in 15: var a := lerpf(-2.3, 2.3, i / 14.0); P.append(N + Vector3(sin(a) * 0.086, -0.012 - 0.028 * (1.0 - cos(a)) * 0.5, 0.012 - cos(a) * 0.088)); R.append(0.008)
			tube(b, "gloss", P, R, c, 6); for s in [-1, 1]: b.xf = Transform3D(Basis(Vector3.RIGHT, 0.9), N + Vector3(s * 0.070, -0.070, 0.082)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.0, 0.026), Vector2(0.030, 0.024), Vector2(0.038, 0.012), Vector2(0.036, 0.0), Vector2(0, 0)], 14, c)
			b.xf = Transform3D(); return "chest"
		"stud":
			for s in [-1, 1]: b.box("metal", E + Vector3(s * 0.0885, -0.034, -0.096), Vector3(0.006, 0.006, 0.006), c, "fblrtd")
		"idcard", "cross", "beads", "muffler", "angavas": necks(what, b, j.call("neck") - j.call("chest"), c); return "chest"
		"smart", "bands":
			var d: Vector3 = j.call("hand_L") - j.call("forearm_L"); var y := d.normalized(); var x := Vector3.BACK.cross(y).normalized(); b.xf = Transform3D(Basis(x, y, x.cross(y)), d * 0.90)
			if what == "smart": b.lathe("cloth", Vector3(0, -0.010, 0), [Vector2(0.034, 0), Vector2(0.0370, 0.003), Vector2(0.0370, 0.017), Vector2(0.034, 0.020)], 18, c); b.xf = b.xf * Transform3D(Basis(Vector3.UP, PI * 0.5)); b.box("gloss", Vector3(0, 0, 0.040), Vector3(0.034, 0.038, 0.010), c); b.box("signpaint", Vector3(0, 0, 0.0455), Vector3(0.028, 0.032, 0.001), Color(0.10, 0.55, 0.60), "f")
			else: for i in 3: b.lathe("cloth", Vector3(0, -0.018 + i * 0.012, 0), [Vector2(0.034, 0), Vector2(0.0375, 0.004), Vector2(0.034, 0.008)], 14, [c, c.lightened(0.25), Color.from_hsv(fposmod(c.h + 0.45, 1.0), c.s * 0.8, 0.7)][i] if c.h > 0.02 else c)
			return "forearm_L"
		"sling":
			var P := []; var R := []; for i in 21: var a := TAU * i / 20.0; P.append(Vector3(sin(a) * 0.190, 0.10 + cos(a) * 0.215 + sin(a) * -0.10, (0.175 if a > PI * 0.5 and a < PI * 1.5 else 0.15) * -sin(a * 0.5 + 0.0) * 0.0 + (0.165 if i % 20 != 0 else 0.10) * cos(a + PI * 0.5)))
			for s in [1, -1]: P = []; R = []; for i in 9: var t := i / 8.0; P.append(Vector3(lerpf(0.115, -0.185, t), lerpf(0.290, -0.130, t), s * (0.030 + 0.135 * sin(PI * clampf(t * 0.92 + 0.06, 0, 1))) + 0.012)); R.append(0.011); if i == 8: tube(b, "cloth", P, R, c.darkened(0.2), 6)
			b.box("cloth", Vector3(-0.215, -0.19, 0.02), Vector3(0.075, 0.20, 0.25), c, "fblrtd", true); b.box("metal", Vector3(-0.254, -0.13, 0.02), Vector3(0.004, 0.012, 0.05), Color(0.8, 0.75, 0.6)); return "chest"
		_: return ""
	return "head"
static var _front := {}; static var _back := {}; static var _top := {}
const CELL := 0.02
## How far the clothes come out at the chest, the back and the shoulders, so that a chain lies on them and not inside. Seen from the chest bone.
static func feel(mesh: Mesh, C: Vector3) -> void:
	_front.clear(); _back.clear(); _top.clear(); if mesh == null: return
	for si in mesh.get_surface_count():
		var m := mesh.surface_get_material(si); if m and m.resource_name in ["hair", "eyes", "brow", "lash"]: continue
		var v: PackedVector3Array = mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
		for q in v:
			var p := q - C; if absf(p.x) > 0.17 or p.y < -0.22 or q.y > 1.585: continue
			var k := Vector2i(roundi(p.x / CELL), roundi(p.y / CELL)); _front[k] = maxf(_front.get(k, -1.0), p.z); _back[k] = minf(_back.get(k, 1.0), p.z)
			if absf(p.x) > 0.05: var t := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL)); _top[t] = maxf(_top.get(t, -1.0), p.y)
static func _near(d: Dictionary, a: float, b_: float, s: float, or_: float) -> float:
	var k := Vector2i(roundi(a / CELL), roundi(b_ / CELL)); var r := -9.0
	for i in range(-1, 2): for j in range(-1, 2): if d.has(k + Vector2i(i, j)): r = maxf(r, d[k + Vector2i(i, j)] * s)
	return r * s if r > -9.0 else or_
## Lays a line of points over the clothes: f runs from 1 in front to 0 behind the neck.
static func lay(p: Vector3, f: float, up: float) -> Vector3:
	if f > 0.5: p.z = maxf(p.z if _front.is_empty() else -1.0, _near(_front, p.x, p.y, 1.0, p.z) + up)
	elif f < 0.22: p.z = minf(p.z, _near(_back, p.x, p.y, -1.0, p.z) - up)
	else: p.y = maxf(p.y, _near(_top, p.x, p.z, 1.0, p.y) + up)
	return p
## The way of a string from behind the neck over the shoulder at x down the chest to low: to the middle (vee) or straight down.
static func path(N: Vector3, x: float, low: float, vee: bool, up: float, n := 14) -> Array:
	var zb := _near(_back, x * 0.4, N.y - 0.02, -1.0, N.z - 0.07) * 1.0 - up; var ty := maxf(_near(_top, x, N.z + 0.02, 1.0, N.y - 0.02), N.y - 0.05) + up; var P := [Vector3(0, N.y - 0.006, zb), Vector3(x * 0.60, N.y + 0.002, zb + 0.018), Vector3(x * 0.95, lerpf(N.y, ty, 0.5) + 0.004, N.z - 0.030), Vector3(x, ty, N.z + 0.015)]
	var last := N.z + 0.045
	for i in n:
		var t := (i + 1.0) / n; var y := lerpf(ty - 0.004, N.y + low, t); var q := x * (1.0 - pow(t, 1.5)) if vee else x; var z := _near(_front, q, y, 1.0, last) + up; z = maxf(z, last) if t < 0.5 else maxf(z, last - 0.008); z = minf(z, last + 0.035); last = z; P.append(Vector3(q, y, z))
	return P
static func necks(what: String, b: MeshBuilder, N: Vector3, c: Color) -> void:
	match what:
		"idcard", "cross", "beads":
			var low := {"idcard": -0.330, "cross": -0.135, "beads": -0.215}[what] as float; var n := 34 if what == "beads" else 24; var P := []; var R := []
			var h := path(N, 0.082, low, true, 0.004, 18 if what == "beads" else 14); P = h.map(func(p): return Vector3(-p.x, p.y, p.z)); P.reverse(); P = P + h.slice(1); P = P.slice(0); var e: Vector3 = h[-1]
			for p in P: R.append(0.0035 if what == "idcard" else 0.0022)
			if what == "beads":
				for i in P.size() - 1: for k in 1: var p: Vector3 = P[i].lerp(P[i + 1], k * 0.5); b.box("cloth" if c.get_luminance() < 0.5 else "gloss", p, Vector3(0.013, 0.012, 0.012), c, "fblrtd")
			else: tube(b, "cloth" if what == "idcard" else "metal", P, R, c, 4)
			if what == "idcard": b.box("gloss", e + Vector3(0, -0.045, 0.006), Vector3(0.060, 0.085, 0.004), Color(0.95, 0.95, 0.94), "fblrtd"); b.box("signpaint", e + Vector3(0, -0.018, 0.0085), Vector3(0.058, 0.018, 0.001), c, "f"); b.box("signpaint", e + Vector3(-0.012, -0.050, 0.0085), Vector3(0.024, 0.030, 0.001), Color(0.45, 0.32, 0.25), "f"); for k in 3: b.box("signpaint", e + Vector3(0.016, -0.042 - k * 0.011, 0.0085), Vector3(0.022, 0.004, 0.001), Color(0.2, 0.2, 0.25), "f")
			elif what == "cross": b.box("metal", e + Vector3(0, -0.018, 0.003), Vector3(0.0055, 0.034, 0.004), c, "fblrtd"); b.box("metal", e + Vector3(0, -0.011, 0.003), Vector3(0.021, 0.0055, 0.004), c, "fblrtd")
		"muffler":      # wound once, flat against the neck, both ends down the chest
			for w in 2:
				var P := []; var R := []; for i in 21: var a := TAU * i / 20.0; P.append(N + Vector3(sin(a) * (0.074 + w * 0.012), 0.020 - w * 0.030 - 0.030 * maxf(0, cos(a)) * (1 + w), 0.016 + cos(a) * (0.076 + 0.020 * w))); R.append(0.019)
				tube(b, "cloth", P, R, c.lightened(0.18 * w), 7)
			for s in [-1, 1]:
				var L := []; for k in 9: L.append(lay(N + Vector3(s * (0.030 + 0.004 * k), -0.050 - k * 0.036, 0.0), 1.0, 0.010))
				for k in 8: var x := Vector3(0.030, 0, 0); var q := c if k % 2 == 0 else c.lightened(0.5); b.quad("cloth", L[k + 1] - x, L[k + 1] + x, L[k] + x, L[k] - x, q); b.quad("cloth", L[k + 1] + x, L[k + 1] - x, L[k] - x, L[k] + x, q)
		"angavas":
			for s in [-1, 1]:
				var P := path(N, 0.098, -0.42, false, 0.008, 12).map(func(p): return Vector3(p.x * s, p.y, p.z)).slice(1); var Z := P.size() - 1
				for i in Z: var p: Vector3 = P[i]; var q: Vector3 = P[i + 1]; var x := Vector3(0.040, 0, 0); var gold := i == Z - 1; for z in [0.0, -0.004]: b.quad("cloth", q - x + Vector3(0, 0, z), q + x + Vector3(0, 0, z), p + x + Vector3(0, 0, z), p - x + Vector3(0, 0, z), Color(0.85, 0.62, 0.18) if gold else c); b.quad("cloth", q + x, q - x, p - x, p + x, Color(0.85, 0.62, 0.18) if gold else c)
				b.quad("cloth", P[Z] - Vector3(0.040, 0, -0.001), P[Z] + Vector3(0.040, 0, 0.001), P[Z - 1] + Vector3(0.040, 0, 0.001), P[Z - 1] - Vector3(0.040, 0, -0.001), Color(0.85, 0.62, 0.18))
