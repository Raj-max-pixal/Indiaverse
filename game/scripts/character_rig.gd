class_name CharacterRig extends Node3D
## Procedural animation for the generated people. Bones have identity rest
## rotations, so poses are written as model-space directions (+Z = forward, +X = left).
const DIR := "res://assets/characters/%s.glb"
var skel: Skeleton3D
var mesh: MeshInstance3D
var speed := 0.0            # m/s along the ground
var airborne := 0.0
var crouch := 0.0
var stance := 0.0
var sit := 0.0
var lean := 0.0
var skirt := false
var arm_override := {}      # from BodySync
var override_w := 0.0
var fist := {"l": 0.0, "r": 0.0}
var head_look := Vector2.ZERO
var talking := 0.0
var carry := 0.0
var footstep := Callable()
var _phase := 0.0
var _t := 0.0
var _b := {}
var _rest := {}
var _dir := {}
var _punch := -1.0
var _punch_side := "R"
var _flinch := 0.0
var _hips0 := Vector3.ZERO
var _thigh := 0.0
var _shin := 0.0
var _foot := Vector3.ZERO
var _ankle := 0.0

static func make(kind: String, tints := {}) -> CharacterRig:
	var r := CharacterRig.new(); var m: Node3D = load(DIR % kind).instantiate(); r.add_child(m)
	r.skel = m.find_children("*", "Skeleton3D", true, false)[0]; r.mesh = m.find_children("*", "MeshInstance3D", true, false)[0]
	r.skirt = kind in ["man_veshti", "woman_sari"]; r._setup()
	for i in r.mesh.mesh.get_surface_count():
		var n: String = r.mesh.mesh.surface_get_material(i).resource_name
		if true:
			var c: Color = tints.get(n, Color.WHITE); var k := "%s/%s/%s" % [kind, n, c.to_html()]
			if not _cache.has(k): var q: StandardMaterial3D = r.mesh.mesh.surface_get_material(i).duplicate(); q.albedo_color = c; q.vertex_color_use_as_albedo = true; q.vertex_color_is_srgb = true; _cache[k] = q
			r.mesh.set_surface_override_material(i, _cache[k])
	return r
static var _cache := {}

func _setup() -> void:
	for i in skel.get_bone_count(): _b[skel.get_bone_name(i)] = i
	var g := func(n: String) -> Vector3: return skel.get_bone_global_rest(_b[n]).origin
	_hips0 = skel.get_bone_rest(_b.hips).origin
	for s in ["L", "R"]:
		_dir["u" + s] = (g.call("forearm_" + s) - g.call("upperarm_" + s)).normalized(); _dir["f" + s] = (g.call("hand_" + s) - g.call("forearm_" + s)).normalized()
	_thigh = g.call("thigh_L").y - g.call("shin_L").y; _shin = g.call("shin_L").y - g.call("foot_L").y; _ankle = g.call("foot_L").y; _foot = g.call("toe_L") - g.call("foot_L")

func punch(side := "") -> void:
	if _punch < 0: _punch = 0.0; _punch_side = side if side != "" else ("L" if _punch_side == "R" else "R")
func punching() -> bool: return _punch >= 0
func flinch() -> void: _flinch = 1.0
func _q(b: String, q: Quaternion) -> void: skel.set_bone_pose_rotation(_b[b], q)
func _rx(b: String, a: float) -> void: _q(b, Quaternion(Vector3.RIGHT, a))
static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, PI) if a.dot(b) < -0.9999 else Quaternion(a, b)

func _arm(s: String, up: Vector3, fo: Vector3, fi: float) -> void:
	var gu := _arc(_dir["u" + s], up.normalized()); var gf := _arc(_dir["f" + s], fo.normalized())
	_q("upperarm_" + s, gu); _q("forearm_" + s, gu.inverse() * gf)
	var sx := 1.0 if s == "L" else -1.0; var ax := Vector3(0, 0, -sx)
	_q("fingersA_" + s, Quaternion(ax, 0.25 + fi * 1.2)); _q("fingersB_" + s, Quaternion(ax, 0.3 + fi * 1.5)); _q("thumb_" + s, Quaternion(Vector3(0, 1, 0), sx * -0.7 * fi))

func animate(dt: float) -> void:
	_t += dt; var run := smoothstep(2.4, 4.6, speed); var mv := smoothstep(0.05, 0.9, speed); var spr := smoothstep(4.5, 6.5, speed)
	var amp := lerpf(0.40, 0.72, run) + spr * 0.16
	if skirt: amp = minf(amp, 0.30)
	var step := 2.0 * (_thigh + _shin) * sin(amp) * (1.0 + 0.38 * run); var before := _phase
	_phase = fposmod(_phase + dt * PI * speed / maxf(step, 0.3), TAU)
	if mv > 0.5 and airborne < 0.3 and footstep.is_valid() and (before < PI) != (_phase < PI): footstep.call()
	amp *= mv; var s := sin(_phase); var c := cos(_phase); var kn := (lerpf(0.95, 1.75, run) if not skirt else 0.75) * mv
	var br := sin(_t * 1.7) * 0.012; var low := 1e9
	var cr := crouch * (1.0 - sit)
	for side in ["L", "R"]:
		var q := s if side == "L" else -s; var k := c if side == "L" else -c
		var th := amp * q + 0.10 * run * mv; var sh := kn * maxf(0.0, k) + 0.08 + 0.18 * run * maxf(0.0, -k)
		th = lerpf(th, th * 0.6 + 1.15, cr); sh = lerpf(sh, sh * 0.5 + 1.75, cr)
		if airborne > 0: th = lerpf(th, 0.75 if side == "L" else -0.1, airborne); sh = lerpf(sh, 1.1 if side == "L" else 0.55, airborne)
		th = lerpf(th, 0.28 if side == "L" else -0.22, stance * (1.0 - mv)); sh = lerpf(sh, 0.38, stance * (1.0 - mv))
		th = lerpf(th, 1.45, sit); sh = lerpf(sh, 1.45, sit)
		var ft := clampf(sh - th - 0.25 * run * maxf(0.0, -q), -0.5, 0.6); var splay := (0.05 if side == "L" else -0.05) + (0.10 if side == "L" else -0.10) * (cr + stance * 0.7 + sit * 0.8)
		_q("thigh_" + side, Quaternion(Vector3.BACK, splay) * Quaternion(Vector3.RIGHT, -th)); _rx("shin_" + side, sh); _q("foot_" + side, Quaternion(Vector3.RIGHT, th - sh + (sh - th - ft) * 0.6) * Quaternion(Vector3.BACK, -splay))
		var rest_a := (sh - th - ft) * 0.6
		var ay := -_thigh * cos(th) - _shin * cos(sh - th); low = minf(low, minf(ay - _ankle, ay + _foot.y * cos(rest_a) - _foot.z * sin(rest_a) - (_ankle + _foot.y)))
	var hy: float = (-low) - (_thigh + _shin + _ankle)
	if airborne > 0: hy *= 1.0 - airborne
	hy += 0.05 * run * mv * absf(c)
	skel.set_bone_pose_position(_b.hips, _hips0 + Vector3(0, lerpf(hy, 0.0, sit), 0))
	_flinch = maxf(0.0, _flinch - dt * 2.0)
	var tw := s * lerpf(0.10, 0.20, run) * mv; var fwd := lerpf(0.03, 0.20, run) * mv + 0.12 * spr + 0.55 * cr + 0.12 * stance - 0.5 * _flinch + br
	if _punch >= 0:
		_punch += dt * 3.2
		if _punch > 1.0: _punch = -1.0
	var pk := sin(clampf(_punch, 0, 1) * PI) if _punch >= 0 else 0.0; var px := (1.0 if _punch_side == "R" else -1.0) * pk
	_q("hips", Quaternion(Vector3.UP, -tw * 0.6 + px * 0.15) * Quaternion(Vector3.BACK, lean * 0.25 + s * 0.02 * mv))
	_q("spine", Quaternion(Vector3.UP, tw + px * 0.3) * Quaternion(Vector3.RIGHT, fwd * 0.5) * Quaternion(Vector3.BACK, lean * 0.35))
	_q("chest", Quaternion(Vector3.UP, tw * 0.8 + px * 0.35) * Quaternion(Vector3.RIGHT, fwd * 0.5)); _rx("neck", -fwd * 0.4)
	_q("head", Quaternion(Vector3.UP, head_look.x - tw * 1.2 - px * 0.6) * Quaternion(Vector3.RIGHT, head_look.y - fwd * 0.45 + sin(_t * 3.1) * 0.05 * talking))
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0; var sw := -s * sx * lerpf(0.42, 0.85, run) * mv; var bend := lerpf(0.18 + 0.25 * mv, 1.45, run)
		var up := Vector3(sx * (0.17 + 0.05 * run), -cos(sw), sin(sw)); var fo := Vector3(sx * lerpf(0.07, -0.18, run), -cos(sw + bend), sin(sw + bend)); var fi := lerpf(0.25, 0.8, run)
		if talking > 0 and side == "R": var w := talking * (0.5 + 0.5 * sin(_t * 2.6)); up = up.lerp(Vector3(-0.35, -0.8, 0.4), w); fo = fo.lerp(Vector3(-0.1, 0.35, 0.9), w); fi = 0.1
		if carry > 0: up = up.lerp(Vector3(sx * 0.15, -0.85, 0.35), carry); fo = fo.lerp(Vector3(-sx * 0.22, -0.05, 1.0), carry)
		if airborne > 0: up = up.lerp(Vector3(sx * 0.75, -0.45, 0.2), airborne); fo = fo.lerp(Vector3(sx * 0.6, 0.0, 0.7), airborne)
		if stance > 0: up = up.lerp(Vector3(sx * 0.30, -0.75, 0.45), stance); fo = fo.lerp(Vector3(-sx * 0.25, 0.75, 0.60), stance); fi = lerpf(fi, 1.0, stance)
		if sit > 0: up = up.lerp(Vector3(sx * 0.18, -0.62, 0.62), sit); fo = fo.lerp(Vector3(-sx * 0.05, 0.12, 1.0), sit); fi = lerpf(fi, 0.8, sit)
		if _punch >= 0 and side == _punch_side: up = up.lerp(Vector3(-sx * 0.05, 0.02, 1.0), pk); fo = fo.lerp(Vector3(-sx * 0.22, 0.05, 1.0), pk); fi = 1.0
		if _flinch > 0: up = up.lerp(Vector3(sx * 0.3, -0.1, 0.9), _flinch); fo = fo.lerp(Vector3(-sx * 0.3, 0.9, 0.3), _flinch)
		var k: String = side.to_lower()
		if override_w > 0 and arm_override.has(k + "u"): up = up.normalized().slerp(arm_override[k + "u"].normalized(), override_w); fo = fo.normalized().slerp(arm_override[k + "f"].normalized(), override_w); fi = lerpf(fi, fist[k], override_w)
		_arm(side, up, fo, fi)
