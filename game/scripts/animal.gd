class_name Animal extends Node3D
## A sculpted animal and its procedural walk. +Z is forward. Bones have identity rest rotations.
## leg = hip height, step = stride length in metres at an easy trot, sit/lie = how far the body sinks.
const KINDS := {
	"dog": {"leg": 0.42, "step": 0.62, "trot": 4.2, "name": "dog", "coats": [Color(0.76, 0.60, 0.43), Color(0.50, 0.38, 0.28), Color(0.10, 0.09, 0.09), Color(0.90, 0.82, 0.70), Color(0.42, 0.38, 0.35)], "look": 0.60, "sound": "bark"},
	"cat": {"leg": 0.225, "step": 0.36, "trot": 3.2, "name": "cat", "coats": [Color(0.80, 0.60, 0.41), Color(0.55, 0.52, 0.48), Color(0.13, 0.12, 0.12), Color(0.93, 0.89, 0.82)], "look": 0.30, "sound": "meow"},
	"goat": {"leg": 0.56, "step": 0.66, "trot": 3.4, "name": "goat", "coats": [Color(0.46, 0.33, 0.24), Color(0.17, 0.11, 0.10), Color(0.75, 0.55, 0.36)], "look": 0.80, "sound": "goat"},
	"cow": {"leg": 0.95, "step": 1.15, "trot": 2.4, "name": "cow", "coats": [Color(0.94, 0.92, 0.88), Color(0.72, 0.68, 0.64), Color(0.60, 0.34, 0.20), Color(0.30, 0.24, 0.21)], "look": 1.20, "sound": "moo"},
	"parrot": {"leg": 0.05, "step": 0.1, "trot": 9.0, "name": "parakeet", "coats": [Color.WHITE], "look": 0.15, "sound": "chirp"},
	"tiger": {"leg": 0.62, "step": 1.0, "trot": 3.4, "name": "tiger", "coats": [Color(0.94, 0.67, 0.35)], "look": 0.85, "sound": "growl"},
	"leopard": {"leg": 0.5, "step": 0.85, "trot": 3.6, "name": "leopard", "coats": [Color(0.94, 0.79, 0.53)], "look": 0.7, "sound": "growl"},
	"deer": {"leg": 0.74, "step": 0.95, "trot": 3.8, "name": "deer", "coats": [Color(0.77, 0.57, 0.39)], "look": 1.05, "sound": "goat"},
	"horse": {"leg": 1.05, "step": 1.5, "trot": 4.0, "name": "horse", "coats": [Color(0.50, 0.375, 0.30), Color(0.91, 0.90, 0.87), Color(0.32, 0.27, 0.24)], "look": 1.6, "sound": "neigh"},
	"camel": {"leg": 1.38, "step": 1.7, "trot": 3.2, "name": "camel", "coats": [Color(0.87, 0.74, 0.57)], "look": 2.2, "sound": "moo"},
	"elephant": {"leg": 1.62, "step": 1.5, "trot": 2.6, "name": "elephant", "coats": [Color(0.65, 0.63, 0.61)], "look": 2.2, "sound": "elephant"},
	"buffalo": {"leg": 0.92, "step": 1.05, "trot": 2.4, "name": "buffalo", "coats": [Color(0.39, 0.37, 0.37), Color(0.30, 0.28, 0.28)], "look": 1.1, "sound": "moo"},
	"pig": {"leg": 0.36, "step": 0.5, "trot": 2.6, "name": "pig", "coats": [Color(0.58, 0.51, 0.48), Color(0.37, 0.35, 0.35), Color(0.91, 0.77, 0.73)], "look": 0.45, "sound": "oink"},
	"monkey": {"leg": 0.3, "step": 0.5, "trot": 3.0, "name": "monkey", "coats": [Color(0.77, 0.68, 0.57)], "look": 0.4, "sound": "monkey"},
	"hen": {"leg": 0.1, "step": 0.14, "trot": 1.0, "name": "hen", "coats": [Color(0.82, 0.55, 0.32), Color(0.95, 0.94, 0.91), Color(0.47, 0.37, 0.30), Color(0.69, 0.47, 0.27)], "look": 0.3, "sound": "cluck"},
	"crow": {"leg": 0.055, "step": 0.1, "trot": 1.0, "name": "crow", "coats": [Color(1.00, 1.00, 1.00)], "look": 0.2, "sound": "crow"},
	"peacock": {"leg": 0.24, "step": 0.26, "trot": 1.2, "name": "peacock", "coats": [Color(1.00, 1.00, 1.00)], "look": 0.8, "sound": "peacock"},
}
const COAT := "shader_type spatial; render_mode diffuse_burley; uniform vec4 coat = vec4(1.0); uniform float smooth_ = 0.0; uniform sampler2D fur : source_color, filter_linear_mipmap_anisotropic, repeat_enable; varying vec4 c; void vertex(){ c=COLOR; } void fragment(){ float k=mix(texture(fur,UV).r,0.72+0.14*texture(fur,UV*vec2(4.0,2.5)).r,smooth_); vec3 a=c.rgb*mix(vec3(1.0),coat.rgb,c.a); a=pow(a,vec3(2.0)); ALBEDO=a*(0.38+0.72*k); ROUGHNESS=mix(0.95,0.5,step(c.r+c.g+c.b,0.12)); SPECULAR=0.2; }"
var kind := "dog"
var k: Dictionary
var skel: Skeleton3D
var speed := 0.0
var turn := 0.0                      # the way the head looks, left positive
var nod := 0.0
var act := ""                        # "", sit, lie, graze, fly, eat
var wag := 0.0
var mouth := 0.0
var _w := {"sit": 0.0, "lie": 0.0, "graze": 0.0, "fly": 0.0, "eat": 0.0}
var _p := 0.0
var _t := randf() * 9.0
var _b := {}
var _h0 := Vector3.ZERO
static var _mats := {}

static func make(kind_: String, coat := 0) -> Animal:
	var a := Animal.new(); a.kind = kind_; a.k = KINDS[kind_]; var m: Node3D = load("res://assets/animals/%s.glb" % kind_).instantiate(); a.add_child(m); a.skel = m.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]; var c: Color = a.k.coats[coat % a.k.coats.size()]
	for i in mi.mesh.get_surface_count():
		var src: StandardMaterial3D = mi.mesh.surface_get_material(i)
		if src.resource_name == "eye":
			if not _mats.has("eye"): var e: StandardMaterial3D = src.duplicate(); e.vertex_color_use_as_albedo = true; e.vertex_color_is_srgb = false; e.roughness = 0.06; e.metallic_specular = 0.8; _mats.eye = e
			mi.set_surface_override_material(i, _mats.eye)
		else:
			var key := kind_ + c.to_html(); if not _mats.has(key): _mats[key] = Mats.shader(COAT, {"coat": Vector4(c.r, c.g, c.b, 1), "fur": src.albedo_texture, "smooth_": 1.0 if kind_ in ["horse", "cow", "buffalo"] else 0.0})
			mi.set_surface_override_material(i, _mats[key])
	for i in a.skel.get_bone_count(): a._b[a.skel.get_bone_name(i)] = i
	a._h0 = a.skel.get_bone_rest(a._b.body).origin; mi.extra_cull_margin = 0.5; return a

func _rot(b: String, x: float, y := 0.0, z := 0.0) -> void: skel.set_bone_pose_rotation(_b[b], Quaternion.from_euler(Vector3(x, y, z)))
func animate(dt: float) -> void:
	_t += dt; for q in _w: _w[q] = move_toward(_w[q], 1.0 if act == q else 0.0, dt * (2.2 if q != "fly" else 4.0))
	if kind == "parrot": _bird(dt); return
	if kind in ["hen", "crow", "peacock"]: _fowl(dt); return
	var v := absf(speed); var fast := smoothstep(k.trot * 0.75, k.trot * 1.4, v); var st: float = k.step * (1.0 + 0.9 * fast) * clampf(0.55 + 0.45 * v / k.trot, 0.55, 1.3); _p = fmod(_p + speed * dt / st * PI, TAU * 8)
	var go := clampf(v / 0.35, 0, 1); var walk := 1.0 - smoothstep(k.trot * 0.35, k.trot * 0.6, v); var amp: float = asin(clampf(st * 0.36 / k.leg, 0, 0.8)) * go
	var s := smoothstep(0.0, 1.0, _w.sit); var l := smoothstep(0.0, 1.0, _w.lie); var g := smoothstep(0.0, 1.0, maxf(_w.graze, _w.eat)); var L: float = k.leg; var up := (absf(sin(_p)) - 0.5) * 0.035 * L * go * (1.0 + 2.5 * fast)
	skel.set_bone_pose_position(_b.body, _h0 + Vector3(0, up - L * (0.36 * s + 0.72 * l), -L * 0.12 * s)); var br := sin(_t * (1.8 if v < 0.5 else 4.0)) * 0.012
	var gal := sin(_p) * 0.13 * fast; _rot("body", -0.62 * s + gal, 0, 0); _rot("chest", 0.05 * s - gal * 1.4 + br, clampf(turn, -0.5, 0.5) * 0.15, 0)
	_rot("neck", 0.42 * s - 0.10 * l + nod * 0.45 + g * 1.15 - 0.12 * fast + sin(_p * 2) * 0.03 * go, turn * 0.45, 0); _rot("head", 0.18 * s + nod * 0.55 + g * (0.28 + 0.07 * sin(_t * 7) * float(act == "eat")) - mouth * 0.10 + 0.10 * fast, turn * 0.55, sin(_t * 0.4) * 0.04)
	for q in [["L", 1.0], ["R", -1.0]]: _rot("ear" + q[0], 0.25 * fast + (0.35 if fmod(_t * 0.37 + q[1] * 0.2, 1.0) > 0.96 else 0.0), 0, q[1] * (0.12 * sin(_t * 0.7 + q[1]) * 0.5 + 0.10 * absf(sin(_p)) * go))
	var wg := sin(_t * 15.0) * wag * 0.65 + sin(_t * 1.3) * 0.12; _rot("tail1", (0.55 * s + 0.4 * l) - 0.45 * fast, wg * 0.6, 0); _rot("tail2", 0.1 - 0.3 * fast + 0.5 * l, wg * 0.7, 0); _rot("tail3", 0.0, wg * 0.7, 0)
	# diagonal pairs at a trot, one leg after another at a walk, front and hind pairs at a gallop
	for q in [["fuL", 0.0, 0.5], ["fuR", PI, PI + 0.5], ["huL", PI - walk * PI * 0.5, 2.6], ["huR", -walk * PI * 0.5, 2.9]]:
		var ph: float = _p + lerpf(q[1], q[2], fast); var sw := sin(ph); var lift := maxf(0.0, cos(ph)) * go; var f: bool = q[0][0] == "f"; var sd: String = q[0][2]
		if f: _rot(q[0], lerpf(-sw * amp - lift * 0.18, 0.60 * s, s) * (1 - l) - 1.25 * l, 0, 0); _rot("fl" + sd, lerpf(lift * 1.05, 0.02, s) * (1 - l) - 0.25 * l, 0, 0); _rot("fp" + sd, lerpf(lift * 0.9, 0.0, s) * (1 - l) + 1.45 * l, 0, 0)
		else: _rot(q[0], lerpf(-sw * amp - lift * 0.12, -0.62, s) * (1 - l) - 1.0 * l, 0, (0.14 * s + 0.2 * l) * (1 if sd == "L" else -1)); _rot("hl" + sd, lerpf(lift * 0.55, 1.62, s) * (1 - l) + 1.5 * l, 0, 0); _rot("hp" + sd, lerpf(-lift * 0.35 + sw * amp * 0.25, -0.42, s) * (1 - l) - 0.35 * l, 0, 0)
	if g > 0.01 and s < 0.1: for sd in ["L", "R"]: _rot("fu" + sd, skel.get_bone_pose_rotation(_b["fu" + sd]).get_euler().x - 0.12 * g)
## Hens, crows and peacocks: hop, peck, look about, spread the wings.
func _fowl(dt: float) -> void:
	var v := absf(speed); _p += dt * (v / k.step * 2.2 if v > 0.02 else 0.0); var g := smoothstep(0.0, 1.0, maxf(_w.graze, _w.eat)); var f: float = _w.fly; var peck := g * (0.75 + 0.35 * maxf(0, sin(_t * 9.0))); var jerk := signf(sin(_t * 0.9)) * 0.45 * float(sin(_t * 2.3) > 0.4) if v < 0.05 and g < 0.1 else 0.0
	skel.set_bone_pose_position(_b.body, _h0 + Vector3(0, absf(sin(_p)) * 0.06 * k.leg * float(v > 0.02) - k.leg * 0.6 * _w.sit, 0)); _rot("body", peck * 0.75 + 0.25 * f, 0, sin(_p) * 0.05 * float(v > 0.02)); _rot("head", peck * 0.7 + nod + 0.10 * sin(_p * 2), turn * 0.8 + jerk, 0); _rot("tail1", -0.25 * f + 0.03 * sin(_t))
	var fl := sin(_t * 26.0); for q in [["wingL", 1.0], ["wingR", -1.0]]: skel.set_bone_pose_rotation(_b[q[0]], Quaternion.IDENTITY.slerp(Quaternion(Vector3.BACK, q[1] * (1.3 + fl * 0.8)), f)); skel.set_bone_pose_scale(_b[q[0]], Vector3.ONE.lerp(Vector3(1.7, 1.5, 1.6), f))
func _bird(dt: float) -> void:
	var f: float = _w.fly; _p += dt * (9.0 if speed > 1 else 13.0) * TAU * 0.55; var fl := sin(_p); skel.set_bone_pose_position(_b.body, _h0 + Vector3(0, -fl * 0.006 * f, 0)); _rot("body", lerpf(0.02 * sin(_t), 1.05, f)); _rot("head", lerpf(0.0, -0.95, f) + nod + 0.06 * sin(_t * 3.1), turn + 0.3 * signf(sin(_t * 0.7)) * float(sin(_t * 1.9) > 0.6), 0.25 * signf(sin(_t * 0.5)) * float(sin(_t * 1.3) > 0.7)); _rot("tail1", 0.1 * fl * f)
	for q in [["wingL", 1.0], ["wingR", -1.0]]: skel.set_bone_pose_rotation(_b[q[0]], Quaternion.IDENTITY.slerp(Quaternion(Vector3.BACK, q[1] * (1.45 + fl * 0.75)) * Quaternion(Vector3.RIGHT, 0.2 * cos(_p)), f)); skel.set_bone_pose_scale(_b[q[0]], Vector3.ONE.lerp(Vector3(1.7, 1.75, 1.7), f))
