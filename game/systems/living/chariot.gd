class_name Chariot extends Node3D
## The temple car: a carved tower on four wheels as high as a man, two ropes, and a crowd of up to two hundred people who pull it down the street.
## Most of them are one still picture of a body, drawn many times in one go and rocked by the graphics chip, so a weak laptop can show them. The dozen around you are full people.
const ROCK := "shader_type spatial; render_mode cull_disabled; instance uniform float dummy = 0.0; void vertex(){ float a = INSTANCE_CUSTOM.x*6.283; float w = sin(TIME*2.6+a); float up = max(VERTEX.y,0.0); VERTEX.z += w*0.10*up; VERTEX.y += abs(w)*0.03; VERTEX.x += sin(TIME*1.3+a*2.0)*0.02*up; if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(COLOR.rgb/12.92, pow((COLOR.rgb+0.055)/1.055, vec3(2.4)), step(0.04045, COLOR.rgb)); } void fragment(){ ALBEDO = COLOR.rgb; ROUGHNESS = 0.8; SPECULAR = 0.4; }"
const LOOKS := ["man_veshti", "man_veshti", "woman_sari", "man_shirt", "man_lungi", "woman_sari"]
static var _bodies: Array = []
var main: Node
var fair: Fair
var groups: Array = []                 # [multimesh, [[metres ahead of the car, sideways, turn, phase, pulls], ..]]
var near: Array = []                   # [rig, ahead, sideways]
var ropes := MeshInstance3D.new()
var ups := PackedFloat32Array()        # street height every two metres of the way
var count := 0
var boost := 0.0
var _part := 0
var _spot: Fair.Spot

static func crowd() -> int: return clampi(60 + int(Settings.v.npcs) * 3, 70, 200)
static func bodies() -> Array:         # six people, each frozen once
	if _bodies.size() > 0: return _bodies
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = ROCK.replace("instance uniform float dummy = 0.0; ", ""); var g := RandomNumberGenerator.new(); g.seed = 77
	for i in LOOKS.size() * 2:
		var k: String = LOOKS[i % LOOKS.size()]; var t := {"skin": Npc.SKINS[g.randi() % 4]}; for q in Npc.LOOKS[k]: t[q] = Npc.LOOKS[k][q][g.randi() % Npc.LOOKS[k][q].size()]
		if k == "man_veshti": t["top"] = [Color(0.95, 0.94, 0.90), Color(0.92, 0.55, 0.10), Color(0.86, 0.80, 0.30)][i % 3]
		var r := CharacterRig.make(k, t); r.act = "haul" if i < LOOKS.size() else ["clap", "wave", "greet"][i % 3]; Engine.get_main_loop().root.add_child(r); for f in 30: r.animate(0.05)
		_bodies.append([_freeze(r, m), i < LOOKS.size()]); r.free()
	return _bodies
## The light figure in the pose it has right now, without bones.
static func _freeze(r: CharacterRig, m: Material) -> ArrayMesh:
	var src: ArrayMesh = r.lite.mesh; var a := src.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var k := b.size() / v.size(); var B: Array[Transform3D] = []; var sk: Skin = r.lite.skin
	for i in sk.get_bind_count():
		var j := sk.get_bind_bone(i); if j < 0: j = r.skel.find_bone(sk.get_bind_name(i))
		B.append(r.skel.get_bone_global_pose(j) * sk.get_bind_pose(i))
	var X := r.global_transform.affine_inverse() * r.skel.global_transform; var V := PackedVector3Array(); var N := PackedVector3Array(); V.resize(v.size()); N.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO; var q := Vector3.ZERO; for j in k: var u := w[i * k + j]; if u > 0.0: p += (B[b[i * k + j]] * v[i]) * u; q += (B[b[i * k + j]].basis * n[i]) * u
		V[i] = X * p; N[i] = (X.basis * q).normalized()
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = V; o[Mesh.ARRAY_NORMAL] = N; o[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR]; o[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); am.surface_set_material(0, m); return am

static func tower() -> ArrayMesh:
	var b := MeshBuilder.new(); var dark := Color(0.34, 0.17, 0.08); var red := Color(0.80, 0.10, 0.10); var yel := Color(0.95, 0.74, 0.14); var grn := Color(0.08, 0.42, 0.24); var wht := Color(0.95, 0.93, 0.88)
	for sx in [-1.0, 1.0]: for sz in [-1.15, 1.15]:
		b.xf = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(sx * 1.45 + 0.16, 0.95, sz)); b.lathe("wood", Vector3.ZERO, [Vector2(0, 0), Vector2(0.95, 0), Vector2(0.95, 0.32), Vector2(0, 0.32)], 28, Color(0.42, 0.22, 0.10)); b.lathe("metal", Vector3(0, -0.02, 0), [Vector2(0.84, 0), Vector2(0.96, 0), Vector2(0.96, 0.36), Vector2(0.84, 0.36)], 28, Color(0.18, 0.17, 0.16)); b.lathe("wood", Vector3(0, -0.06, 0), [Vector2(0, 0), Vector2(0.24, 0), Vector2(0.24, 0.44), Vector2(0, 0.44)], 14, Color(0.55, 0.32, 0.14))
	b.xf = Transform3D()
	for i in 5: var f := 1.20 + 0.11 * i; b.box("carving", Vector3(0, 0.85 + i * 0.28, 0), Vector3(2.0 * f * 0.92, 0.26, 2.5 * f * 0.92), dark.lightened(0.05 * (i % 2)), "fblrtd")
	b.box("wood", Vector3(0, 2.28, 0), Vector3(3.2, 0.10, 3.7), Color(0.48, 0.26, 0.12), "fblrtd")
	for i in 30: var a := i * TAU / 30; b.box("cloth", Vector3(cos(a) * 1.55, 2.16, sin(a) * 1.82), Vector3(0.30, 0.36, 0.05) if absf(sin(a)) > 0.7 else Vector3(0.05, 0.36, 0.34), [red, yel, wht][i % 3], "fblrd")
	for x in [-0.95, 0.95]: for z in [-1.15, 1.15]: b.lathe("wood", Vector3(x, 2.33, z), [Vector2(0.10, 0), Vector2(0.07, 0.2), Vector2(0.07, 1.25), Vector2(0.12, 1.4)], 10, yel)
	b.box("cloth", Vector3(0, 2.75, -0.3), Vector3(0.8, 0.8, 0.5), Color(0.52, 0.05, 0.09), "fblrt"); b.lathe("gold", Vector3(0, 2.4, 0.1), [Vector2(0.30, 0), Vector2(0.34, 0.12), Vector2(0.20, 0.3), Vector2(0.24, 0.62), Vector2(0.12, 0.8), Vector2(0.15, 0.98), Vector2(0.05, 1.2), Vector2(0, 1.26)], 14, Color(1.0, 0.80, 0.32))
	var y := 3.75      # the cloth tower: eight-sided drums that become narrow, wide, and narrow again
	for i in 11:
		var r0: float = [1.35, 1.55, 1.68, 1.70, 1.62, 1.48, 1.30, 1.10, 0.88, 0.64, 0.42][i]; var r1: float = [1.55, 1.68, 1.70, 1.62, 1.48, 1.30, 1.10, 0.88, 0.64, 0.42, 0.26][i]; for k in 16: var a0 := k * TAU / 16; var a1 := (k + 1) * TAU / 16; var A := Vector3(cos(a0) * r0, y, sin(a0) * r0 * 1.08); var B_ := Vector3(cos(a1) * r0, y, sin(a1) * r0 * 1.08); var C := Vector3(cos(a1) * r1, y + 0.30, sin(a1) * r1 * 1.08); var D := Vector3(cos(a0) * r1, y + 0.30, sin(a0) * r1 * 1.08); b.quad("cloth", D, C, B_, A, [red, wht, yel, grn][(k + i) % 4] if i % 3 != 2 else [yel, red][k % 2])
		y += 0.30
	b.lathe("gold", Vector3(0, y - 0.02, 0), [Vector2(0.27, 0), Vector2(0.36, 0.12), Vector2(0.14, 0.30), Vector2(0.20, 0.42), Vector2(0.05, 0.62), Vector2(0, 0.86)], 14, Color(1.0, 0.80, 0.32))
	for i in 34: var a := i * TAU / 34; b.lathe("cloth", Vector3(cos(a) * 1.42, 3.70 - 0.14 * absf(sin(a * 4.0)), sin(a) * 1.56), [Vector2(0, 0), Vector2(0.08, 0.04), Vector2(0.08, 0.10), Vector2(0, 0.15)], 6, Color(0.97, 0.55, 0.05) if i % 3 else Color(0.98, 0.94, 0.80))
	for x in [-1.5, 1.5]: for z in [-1.7, 1.7]: b.box("cloth", Vector3(x, 3.1, z), Vector3(0.10, 1.5, 0.10), grn, "fblr"); for k in 5: b.quad("cloth", Vector3(x, 2.5 + k * 0.32, z), Vector3(x * 1.25, 2.9 + k * 0.32, z * 1.2), Vector3(x * 1.28, 2.75 + k * 0.32, z * 1.2), Vector3(x, 2.35 + k * 0.32, z), Color(0.20, 0.52, 0.14)); b.quad("cloth", Vector3(x, 2.35 + k * 0.32, z), Vector3(x * 1.28, 2.75 + k * 0.32, z * 1.2), Vector3(x * 1.25, 2.9 + k * 0.32, z * 1.2), Vector3(x, 2.5 + k * 0.32, z), Color(0.20, 0.52, 0.14))      # banana plants at the corners
	return b.commit()

func start(f: Fair, way: PackedVector3Array) -> Dictionary:
	fair = f; main = f.main; var len_ := 0.0; for i in range(1, way.size()): len_ += way[i].distance_to(way[i - 1])
	for i in int(len_ / 2.0) + 2: var p: Vector3 = Fair.at_way(way, i * 2.0)[0]; var y := World.surface(p, 2, 5); ups.append(y if y != INF else World.ground(p))
	var c := AnimatableBody3D.new(); c.sync_to_physics = false; c.collision_layer = 16; c.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(3.2, 6, 3.7); cs.shape = bx; cs.position.y = 3.0; c.add_child(cs); var m := MeshInstance3D.new(); m.mesh = tower(); c.add_child(m); add_child(c); var l := OmniLight3D.new(); l.position = Vector3(0, 3.0, 1.6); l.omni_range = 11; l.light_color = Color(1, 0.76, 0.42); l.light_energy = 1.5; c.add_child(l)
	var g := RandomNumberGenerator.new(); g.seed = GameState.day; var L := bodies(); var n := crowd(); var lists := {}; count = 0
	for i in n:
		var pulls := i < n * 3 / 4; var q: Array
		if pulls: var row := i / 4; q = [5.0 + row * 1.05 + g.randf_range(-0.2, 0.2), [-1.55, -0.65, 0.65, 1.55][i % 4] + g.randf_range(-0.08, 0.08), 0.0, g.randf(), true]
		else: q = [g.randf_range(-6.0, 5.0 + n * 0.2), (3.0 + g.randf() * 0.9) * (1.0 if i % 2 else -1.0), 0.0, g.randf(), false]; q[2] = -PI / 2 * signf(q[1])
		var k := g.randi() % LOOKS.size() + (0 if pulls else LOOKS.size()); if not lists.has(k): lists[k] = []
		if pulls and q[0] > 5.0 + n * 3 / 16 * 1.05 - 3.3: _person(q, g); continue      # the front rows, where you join, are full people
		lists[k].append(q); count += 1
	for k in lists:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true; mm.mesh = L[k][0]; mm.instance_count = lists[k].size(); for i in lists[k].size(): mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(lists[k][i][3], 0, 0)); mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-6000, -1000, -6000), Vector3(12000, 5000, 12000)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.top_level = true; add_child(mi); groups.append([mm, lists[k]])
	ropes.top_level = true; ropes.custom_aabb = AABB(Vector3(-6000, -1000, -6000), Vector3(12000, 5000, 12000)); add_child(ropes); _spot = Fair.Spot.new(); _spot.label = "Take hold of the rope"; _spot.f = _pull; add_child(_spot); _spot.top_level = true
	return {"node": self, "way": way, "s": 6.0, "folk": [], "car": c, "len": len_ - front(), "v": 0.45, "big": self}
func front() -> float: return 5.0 + crowd() * 3 / 16 * 1.05
func _person(q: Array, g: RandomNumberGenerator) -> void:
	var k: String = LOOKS[g.randi() % LOOKS.size()]; var t := {"skin": Npc.SKINS[g.randi() % 4]}; for c in Npc.LOOKS[k]: t[c] = Npc.LOOKS[k][c][g.randi() % Npc.LOOKS[k][c].size()]
	var r := CharacterRig.make(k, t); r.act = "haul"; r.top_level = true; add_child(r); r._t = g.randf() * 9; near.append([r, q[0], q[1]]); count += 1
func _y(s: float) -> float: var i := clampf(s / 2.0, 0.0, ups.size() - 1.001); return lerpf(ups[int(i)], ups[int(i) + 1], fposmod(i, 1.0))
## Everybody takes his place for where the car is now. Half of the still crowd moves in each step.
func walk(par: Dictionary, dt: float) -> void:
	boost = maxf(0.0, boost - dt); par.v = 0.45 + 0.35 * minf(1.0, boost); var far: float = par.car.global_position.distance_to(main.player.global_position); visible = far < 170; if not visible: return
	_part = (_part + 1) % 2
	for g in groups:
		for i in range(_part, g[1].size(), 2): var q: Array = g[1][i]; var a := Fair.at_way(par.way, par.s + q[0]); var p: Vector3 = a[0] + Vector3.UP.cross(a[1]) * q[1]; p.y = _y(par.s + q[0]); g[0].set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(a[1].x, a[1].z) + q[2]), p))
	for q in near: var a := Fair.at_way(par.way, par.s + q[1]); var r: CharacterRig = q[0]; var p: Vector3 = a[0] + Vector3.UP.cross(a[1]) * q[2]; p.y = _y(par.s + q[1]); r.global_position = p; r.rotation.y = atan2(a[1].x, a[1].z); r.speed = par.v; if far < 90: r.animate(dt)
	if _part == 0: _rope(par)
	var e := Fair.at_way(par.way, par.s + front() + 0.6); _spot.global_position = Vector3(e[0].x, _y(par.s + front() + 0.6), e[0].z)
	if main.play.on and main.play.id == "rope" and main.life.busy.size() > 0:
		var at := _spot.global_position + Vector3.UP.cross(e[1]) * 1.1; main.life.busy.at = at + Vector3.UP * 0.02; main.life.busy.yaw = atan2(e[1].x, e[1].z); main.player.global_position = main.life.busy.at; main.player.heading = main.life.busy.yaw; if main.play.got > int(get_meta("got", 0)): boost = 2.5
		set_meta("got", main.play.got)
func _rope(par: Dictionary) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(0.62, 0.50, 0.32)); var n := int(front() / 1.5)
	for sd in [-1.1, 1.1]:
		var was: Array = []
		for i in n + 1:
			var s := 1.9 + i * 1.5; var a := Fair.at_way(par.way, par.s + s); var x: Vector3 = Vector3.UP.cross(a[1]); var c: Vector3 = a[0] + x * sd; c.y = _y(par.s + s) + 0.92 + 0.05 * sin(i * 1.7); var ring := []; for k in 5: var u := k * TAU / 5; ring.append([c + (x * cos(u) + Vector3.UP * sin(u)) * 0.05, x * cos(u) + Vector3.UP * sin(u)])
			if was.size() > 0: for k in 5: var k2 := (k + 1) % 5; for q in [was[k], ring[k], ring[k2], was[k], ring[k2], was[k2]]: st.set_normal(q[1]); st.add_vertex(q[0])
			was = ring
	if ropes.material_override == null: var m := StandardMaterial3D.new(); m.albedo_color = Color(0.62, 0.50, 0.32); m.roughness = 0.95; m.cull_mode = BaseMaterial3D.CULL_DISABLED; ropes.material_override = m
	ropes.mesh = st.commit()
func _pull() -> void:
	set_meta("got", 0); main.play.begin("rope", [], func(share: float): if share >= 0.5: Deeds.add(2); GameState.count("chariot"); GameState.toast.emit("The car rolls", "Your hands burn. Somebody puts sugar cane juice into them."); main.life.eat(0.2, 15) if main.life.has_method("eat") else null)
