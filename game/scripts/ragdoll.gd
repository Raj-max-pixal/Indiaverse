class_name Ragdoll
## A falling body: thirteen joints held together by their real distances, pulled down by gravity, stopped by the ground and by walls.
## It costs a few hundred multiplications a frame, so several people can fall at once on a laptop.
const NAMES := ["thigh_L", "thigh_R", "upperarm_L", "upperarm_R", "head", "forearm_L", "forearm_R", "hand_L", "hand_R", "shin_L", "shin_R", "foot_L", "foot_R"]
const RAD := [0.11, 0.11, 0.09, 0.09, 0.12, 0.05, 0.05, 0.04, 0.04, 0.06, 0.06, 0.05, 0.05]
const LINKS := [[0, 1], [2, 3], [0, 2], [1, 3], [0, 3], [1, 2], [4, 2], [4, 3], [4, 0], [4, 1], [2, 5], [5, 7], [3, 6], [6, 8], [0, 9], [9, 11], [1, 10], [10, 12]]
const LIMITS := [[2, 7, 0.45], [3, 8, 0.45], [0, 11, 0.62], [1, 12, 0.62], [9, 10, 0.5], [11, 12, 0.5]]      # elbows, knees and legs never fold flat or cross through
var rig: CharacterRig
var p := PackedVector3Array()
var o := PackedVector3Array()
var len := PackedFloat32Array()
var low := PackedFloat32Array()
var time := 0.0
var still := 0.0             # seconds without movement
var _acc := 0.0
var _y := PackedFloat32Array()
var _n := 0
## Takes over from the animation: every joint starts where it is and moves with v; the blow lands at height hit.
static func start(r: CharacterRig, v: Vector3, blow := Vector3.ZERO, hit := 1.2) -> Ragdoll:
	var d := Ragdoll.new(); d.rig = r; var g := r.skel.global_transform; var dt := 1.0 / 60.0; var base := r.global_position.y
	for n in NAMES: d.p.append(g * r.skel.get_bone_global_pose(r._b[n]).origin)
	d.p[4] += g.basis.y.normalized() * 0.10
	for i in d.p.size(): var k := clampf(1.0 - absf(d.p[i].y - base - hit) / 0.9, 0.0, 1.0); d.o.append(d.p[i] - (v + blow * k) * dt); d._y.append(-INF)
	for q in LINKS: d.len.append(d.p[q[0]].distance_to(d.p[q[1]]))
	for q in LIMITS: d.low.append(q[2] * (d.p[q[0]].distance_to(d.p[q[1]]) if q[0] > 8 else (0.55 if q[0] > 1 else 0.85)))
	r.rag = d; return d
func centre() -> Vector3: return (p[0] + p[1] + p[2] + p[3]) / 4
func pelvis() -> Vector3: return (p[0] + p[1]) / 2
func facing() -> float: var d := pelvis() - (p[2] + p[3]) / 2; return atan2(d.x, d.z)      # the heading a person lying on the back would have
func push(v: Vector3) -> void: for i in p.size(): o[i] -= v / 60.0
func tick(dt: float) -> void:
	time += dt; _acc = minf(_acc + dt, 0.07); while _acc >= 1.0 / 60.0: _acc -= 1.0 / 60.0; _step()
	pose()
func _step() -> void:
	_n += 1; var w := rig.get_world_3d().direct_space_state; var fastest := 0.0
	for i in p.size():
		var v := (p[i] - o[i]) * 0.992; if v.length() > 0.45: v = v.normalized() * 0.45
		o[i] = p[i]; p[i] += v + Vector3(0, -9.8 / 3600.0 * 1.15, 0); fastest = maxf(fastest, v.length())
	if fastest > 0.02 or _n % 10 == 0:      # walls: only the trunk and the head are tested, the limbs follow
		for i in [0, 2, 3, 4]:
			var q := PhysicsRayQueryParameters3D.create(o[i], p[i] + (p[i] - o[i]).normalized() * RAD[i], 16 | 8); var h := w.intersect_ray(q)
			if h: var n: Vector3 = h.normal; var v := p[i] - o[i]; p[i] = h.position + n * RAD[i]; o[i] = p[i] - (v - n * v.dot(n) * 1.25) * 0.6
	for k in 6:
		for j in LINKS.size(): var a: int = LINKS[j][0]; var b: int = LINKS[j][1]; var d := p[b] - p[a]; var L := maxf(d.length(), 0.001); var e := d * (0.5 * (L - len[j]) / L); p[a] += e; p[b] -= e
		for j in LIMITS.size(): var a: int = LIMITS[j][0]; var b: int = LIMITS[j][1]; var d := p[b] - p[a]; var L := maxf(d.length(), 0.001); if L < low[j]: var e := d * (0.5 * (L - low[j]) / L); p[a] += e; p[b] -= e
	for i in p.size():
		if (_n + i) % 4 == 0 or _y[i] == -INF: var g := World.surface(p[i] + Vector3.UP * 0.15, 0.5, 4.0); _y[i] = g if g != INF else World.ground(p[i])
		var y: float = _y[i] + RAD[i]; if p[i].y >= y: continue
		var v := p[i] - o[i]; p[i].y = y; o[i] = p[i] - Vector3(v.x * 0.72, maxf(0.0, -v.y * 0.22), v.z * 0.72)
	still = still + 1.0 / 60.0 if fastest < 0.006 else 0.0
static func _frame(x: Vector3, y: Vector3) -> Basis: x = x.normalized(); var z := x.cross(y).normalized(); return Basis(x, z.cross(x), z)
## Writes the joints back as bone rotations.
func pose() -> void:
	var s := rig.skel; var inv := s.global_transform.affine_inverse(); var q: Array[Vector3] = []; for v in p: q.append(inv * v)
	var hip := (q[0] + q[1]) / 2; var sh := (q[2] + q[3]) / 2; var H := _frame(q[0] - q[1], sh - hip); var C := _frame(q[2] - q[3], sh - hip); if not H.is_finite() or not C.is_finite(): return
	var hq := H.get_rotation_quaternion(); var cq := C.get_rotation_quaternion(); var th: Vector3 = (s.get_bone_global_rest(rig._b.thigh_L).origin + s.get_bone_global_rest(rig._b.thigh_R).origin) / 2 - s.get_bone_global_rest(rig._b.hips).origin
	s.set_bone_pose_position(rig._b.hips, hip - H * th); rig._q("hips", hq); var twist := hq.inverse() * cq; rig._q("spine", Quaternion.IDENTITY.slerp(twist, 0.5)); rig._q("chest", Quaternion.IDENTITY.slerp(twist, 0.5)); rig._rx("neck", 0.0)
	var up := (cq.inverse() * (q[4] - sh)).normalized(); rig._q("head", Quaternion.IDENTITY.slerp(CharacterRig._arc(Vector3.UP, up), 0.8))
	for k in 2:
		var side: String = ["L", "R"][k]; var u := cq.inverse() * (q[5 + k] - q[2 + k]); var f := cq.inverse() * (q[7 + k] - q[5 + k]); rig._arm(side, u, f, 0.35)
		var t := (hq.inverse() * (q[9 + k] - q[k])).normalized(); var c := (hq.inverse() * (q[11 + k] - q[9 + k])).normalized(); var a := CharacterRig._arc(Vector3.DOWN, t); var b := CharacterRig._arc(Vector3.DOWN, c); rig._q("thigh_" + side, a); rig._q("shin_" + side, a.inverse() * b); rig._rx("foot_" + side, 0.35)
