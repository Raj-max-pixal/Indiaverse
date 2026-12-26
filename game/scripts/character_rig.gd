class_name CharacterRig extends Node3D
## Procedural animation for the generated people. Bones have identity rest
## rotations, so poses are written as model-space directions (+Z = forward, +X = left).
const DIR := "res://assets/characters/%s.glb"
const SKIRTS := ["hero_veshti", "man_veshti", "man_lungi", "woman_sari", "woman_elder"]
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
var act := ""                 # named gesture from _gesture(), blended in and out
var down := 0.0             # 0 standing, 1 lying on the ground
## On a two-wheeler: {hand: grip of the left hand in this figure's space, th, sh, splay, lean}. Empty when not riding.
var ride := {}
var astride := 0.0          # sitting with a leg on each side of something wide
var cross := 0.0            # legs folded while sitting on the ground
var _act_w := 0.0
var _act_n := ""
var _held: BoneAttachment3D
var _held_n := ""
var _phase := 0.0
var _t := 0.0
var _b := {}
var _rest := {}
var _dir := {}
var _punch := -1.0
var _punch_side := "R"
var _fists := 0.0
var _flinch := 0.0
var _kick := -1.0
var style := ""                # which blow: jab, hook, upper, heavy, swing, knee
var wind := 0.0                # a heavy blow being drawn back, 0 to 1
var club := false              # the hand holds something to hit with
var lame := 0.0                # one leg that does not want to carry
var _mv := ""                  # a movement that runs once: stagger, throw, shove ...
var _mv_t := 0.0
var _mv_v := 1.4
func play(n: String, seconds := 0.7) -> void: _mv = n; _mv_t = 0.0; _mv_v = 1.0 / seconds
func playing() -> String: return _mv
func _whole(dt: float) -> Array:      # what the whole body does now, and how strongly
	if _mv != "":
		_mv_t += dt * _mv_v; if _mv_t >= 1.0: _mv = ""
		else: var M := Moves.once(_mv, _mv_t); return [M, M.get("w", 0.0)]
	if _punch >= 0: var M := Moves.blow(style, _punch_side, _punch); return [M, M.w]
	if wind > 0.02: var M := Moves.wind(wind, club); return [M, M.w]
	var G := _gesture(_act_n) if _act_w > 0 else {}; return [G, _act_w * _act_w * (3 - 2 * _act_w)]
var ear := false             # the phone in the right hand is held to the ear, also while walking
var guard := 0.0             # both arms up in front of the face
var rag: Ragdoll             # set while the body falls freely
var _from := []              # the pose the body fell into, blended out while getting up
var _from_w := 0.0
var _hips0 := Vector3.ZERO
var _thigh := 0.0
var _shin := 0.0
var _splay := 0.0            # how far apart the legs are in the modelled pose
var _foot := Vector3.ZERO
var _ankle := 0.0

## How this person walks: length of the step, swing of the arms, sway of the hips, how far they bend forward, how much they bob. Set with stride().
var gait := [1.0, 1.0, 0.0, 0.0, 0.0]
var burden := 0.0                 # 0 nothing .. 1 a heavy load in the arms: short steps, weight leaned back, a slight sway
## Their own way of walking from who they are: the old are careful, the brave walk wide, the hurried lean in, the heavy sway.
func stride(old := false, brave := 0.5, hurry := 0.5, belly := 0.0, seed_ := 0) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_ + 7; var e := func(a: float) -> float: return r.randf_range(-a, a)
	gait = [clampf(1.0 + (brave - 0.5) * 0.22 + (hurry - 0.5) * 0.16 - belly * 0.12 + e.call(0.07), 0.78, 1.2), clampf(1.0 + (brave - 0.5) * 0.8 + e.call(0.2), 0.45, 1.6), clampf(0.02 + belly * 0.05 + maxf(0, brave - 0.6) * 0.06 + e.call(0.015), 0.0, 0.09), (hurry - 0.5) * 0.10 - maxf(0, brave - 0.6) * 0.14 + e.call(0.025), clampf(e.call(0.012), 0, 0.012)]
	if old: gait = [0.68 + e.call(0.05), 0.55, 0.035, 0.20 + e.call(0.05), 0.0]
var tints := {}
var head: MeshInstance3D      # townspeople: their face and hair are pieces of their own, see People
var hair: MeshInstance3D
var haul := ""                # something they carry through the street, see Folk.give
var freight: Node3D
var rims: MeshInstance3D      # glasses
var lite: MeshInstance3D      # drawn instead of the full body from a distance
static func make(kind: String, tints_ := {}) -> CharacterRig:
	var r := CharacterRig.new(); r.tints = tints_; var many := People.has(kind); if many and not tints_.has("who"): r.tints = tints_.duplicate(); r.tints["who"] = People.who(kind, hash([kind, str(tints_)]), -1, {"plain": tints_.get("plain", false), "kid": tints_.get("kid", false)})
	tints_ = r.tints; var pr := {}; if many: pr = {"top": [tints_.who.a, tints_.who.ai], "bottom": [tints_.who.d, 0 if tints_.who.d == "denim" else tints_.who.ai]} if not kind in ["woman_sari", "woman_elder"] else {"bottom": [tints_.who.a, tints_.who.ai], "accent": [tints_.who.d, 0]}
	var m: Node3D = load(DIR % kind).instantiate(); r.add_child(m)
	r.skel = m.find_children("*", "Skeleton3D", true, false)[0]; r.mesh = m.find_children("*", "MeshInstance3D", true, false)[0]
	r.skirt = kind in SKIRTS; r._setup()
	for i in r.mesh.mesh.get_surface_count():
		var n: String = r.mesh.mesh.surface_get_material(i).resource_name
		if true:
			var c: Color = tints_.get(n, Color.WHITE); var p: Array = pr.get(n, ["", 0]); var k := "%s/%s/%s/%s%d" % [kind, n, c.to_html(), p[0], p[1]]
			if not _cache.has(k): var q: StandardMaterial3D = r.mesh.mesh.surface_get_material(i).duplicate(); q.albedo_color = c; q.vertex_color_use_as_albedo = true; q.vertex_color_is_srgb = true; _cache[k] = q; if p[0] != "": People.cloth(q, p[0], People.ink(c, p[1]))
			r.mesh.set_surface_override_material(i, _cache[k])
	if many: People.build(r, kind)
	Lite.person(r, kind); return r
## The pieces that make up the full figure (not the light one for the distance).
func pieces() -> Array[MeshInstance3D]:
	var L: Array[MeshInstance3D] = [mesh]; if head: L.append(head); L.append(hair)
	return L
func until(d: float) -> void: for q in pieces(): q.visibility_range_end = d
func shadows(on: bool) -> void: for q in pieces(): q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
static var _cache := {}

func _setup() -> void:
	for i in skel.get_bone_count(): _b[skel.get_bone_name(i)] = i
	var g := func(n: String) -> Vector3: return skel.get_bone_global_rest(_b[n]).origin
	_hips0 = skel.get_bone_rest(_b.hips).origin
	for s in ["L", "R"]:
		_dir["u" + s] = (g.call("forearm_" + s) - g.call("upperarm_" + s)).normalized(); _dir["f" + s] = (g.call("hand_" + s) - g.call("forearm_" + s)).normalized()
		var F: Vector3 = (g.call("fingersB_" + s) - g.call("fingersA_" + s)).normalized(); var T: Vector3 = g.call("thumb_" + s) - g.call("hand_" + s); T = T - F * T.dot(F); T = _knuckles(s, F, T); _dir["c" + s] = T.normalized() * (-1.0 if s == "L" else 1.0) if T.length() > 0.005 else Vector3(0, 0, -1.0 if s == "L" else 1.0); _dir["t" + s] = F      # the line of the knuckles: fingers close round it
	_thigh = g.call("thigh_L").y - g.call("shin_L").y; _shin = g.call("shin_L").y - g.call("foot_L").y; _ankle = g.call("foot_L").y; _splay = atan2(g.call("foot_L").x - g.call("thigh_L").x, g.call("thigh_L").y - g.call("foot_L").y); _foot = g.call("toe_L") - g.call("foot_L")

## Arms [upper, forearm, grip] for right and left, spine bend, head (turn, nod) and crouch for every street gesture.
func _gesture(n: String) -> Dictionary:
	var a := sin(_t * 2.0); var b := sin(_t * 5.0); var c := sin(_t * 9.0); var sip := smoothstep(0.35, 0.8, sin(_t * 1.1)); var rest := [Vector3(0.2, -1, 0.05), Vector3(0.1, -1, 0.25), 0.25]
	match n:
		"call": return {"r": [Vector3(-0.42, -0.62, 0.42), Vector3(0.20, 0.95, -0.12), 0.8], "l": [Vector3(0.45, -0.85, -0.05 + a * 0.05), Vector3(-0.45, -0.55, 0.6 + a * 0.1), 0.2] if a > -0.4 else rest, "head": Vector2(-0.12 + a * 0.08, 0.05)}
		"haul": return {"r": [Vector3(-0.10, -0.55, 0.85 + a * 0.05), Vector3(0.25, 0.05, 0.95), 1.0], "l": [Vector3(0.10, -0.65, 0.72 + a * 0.05), Vector3(-0.28, 0.02, 0.92), 1.0], "bend": 0.30 + 0.05 * a, "head": Vector2(0, -0.12)}
		"scroll": return {"r": [Vector3(-0.12, -0.92, 0.22), Vector3(0.18, 0.30, 0.90), 0.7], "head": Vector2(-0.05, 0.50), "bend": 0.08}
		"film": return {"r": [Vector3(-0.05, -0.18, 0.95), Vector3(0.10, 0.32, 0.92), 0.8], "l": [Vector3(0.05, -0.22, 0.92), Vector3(-0.12, 0.32, 0.92), 0.6]}
		"selfie": return {"r": [Vector3(-0.42, 0.18, 0.85), Vector3(-0.10, 0.45, 0.88), 0.8], "l": [Vector3(0.55, -0.6, 0.2), Vector3(-0.2, 0.9, 0.3), 0.3], "head": Vector2(-0.22, -0.10), "bend": -0.05}
		"drink": return {"r": [Vector3(-0.22, -0.82, 0.42), Vector3(0.10, 0.10, 0.95).lerp(Vector3(0.22, 0.95, 0.22), sip), 0.8], "head": Vector2(0, -0.18 * sip)}
		"eat": return {"r": [Vector3(-0.25, -0.75, 0.45), Vector3(0.05, 0.15, 0.95).lerp(Vector3(0.28, 0.95, 0.15), smoothstep(0.2, 0.8, sin(_t * 2.4))), 0.7], "l": [Vector3(0.12, -0.9, 0.3), Vector3(-0.35, 0.10, 0.9), 0.5], "head": Vector2(0, 0.12)}
		"pray": return {"r": [Vector3(-0.32, -0.78, 0.42), Vector3(0.52, 0.62, 0.55), 0.05], "l": [Vector3(0.32, -0.78, 0.42), Vector3(-0.52, 0.62, 0.55), 0.05], "head": Vector2(0, 0.34), "bend": 0.10}
		"greet": return {"r": [Vector3(-0.32, -0.80, 0.40), Vector3(0.52, 0.55, 0.60), 0.05], "l": [Vector3(0.32, -0.80, 0.40), Vector3(-0.52, 0.55, 0.60), 0.05], "head": Vector2(0, 0.22 + 0.12 * a), "bend": 0.12}
		"sweep": return {"r": [Vector3(-0.25 + a * 0.20, -0.85, 0.45), Vector3(0.10 + a * 0.55, -0.75, 0.62), 0.9], "l": [Vector3(0.18 + a * 0.2, -0.80, 0.50), Vector3(-0.35 + a * 0.35, -0.55, 0.65), 0.9], "head": Vector2(a * 0.12, 0.42), "bend": 0.55, "twist": a * 0.22}
		"read": return {"r": [Vector3(-0.25, -0.85, 0.35), Vector3(0.02, 0.42, 0.88), 0.8], "l": [Vector3(0.25, -0.85, 0.35), Vector3(-0.02, 0.42, 0.88), 0.8], "head": Vector2(a * 0.06, 0.38)}
		"tightrope": return {"r": [Vector3(-1, 0.18 + 0.30 * c, 0.1), Vector3(-1, 0.35 - 0.30 * c, 0.1), 0.0], "l": [Vector3(1, 0.18 - 0.30 * c, 0.1), Vector3(1, 0.35 + 0.30 * c, 0.1), 0.0], "side": b * 0.10, "head": Vector2(c * 0.12, -0.05)}
		"stretch": return {"r": [Vector3(-0.30, 1, 0), Vector3(0.20, 1, -0.05), 0.6], "l": [Vector3(0.30, 1, 0), Vector3(-0.20, 1, -0.05), 0.6], "bend": -0.12, "side": sin(_t * 1.1) * 0.35, "head": Vector2(0, -0.12)}
		"yoga": return {"r": [Vector3(-0.35, 1, 0.05), Vector3(0.45, 1, 0.05), 0.0], "l": [Vector3(0.35, 1, 0.05), Vector3(-0.45, 1, 0.05), 0.0], "head": Vector2(0, -0.15)}
		"dance": return {"r": [Vector3(-0.8, 0.25 * b, 0.35), Vector3(-0.1, 0.85, 0.35 + 0.3 * b), 0.2], "l": [Vector3(0.8, -0.25 * b, 0.35), Vector3(0.1, 0.85, 0.35 - 0.3 * b), 0.2], "side": b * 0.26, "twist": sin(_t * 2.5) * 0.35, "crouch": 0.12 + 0.12 * absf(b), "head": Vector2(a * 0.2, 0)}
		"wave": return {"r": [Vector3(-0.65, 0.35, 0.25), Vector3(-0.15 + b * 0.35, 1, 0.15), 0.0]}
		"hail": return {"r": [Vector3(-0.45, 0.15, 0.85), Vector3(-0.35, 0.25 + 0.3 * b, 0.9), 0.0]}
		"point": return {"r": [Vector3(-0.12, -0.05, 1), Vector3(0.0, 0.05 + 0.12 * c, 1), 0.7], "bend": 0.12}
		"shout": return {"r": [Vector3(-0.30, -0.10, 0.9), Vector3(0.0, 0.45 + 0.4 * c, 0.9), 0.8], "l": [Vector3(0.45, -0.75, 0.3), Vector3(0.2, 0.1 + 0.3 * b, 0.9), 0.2], "bend": 0.16, "head": Vector2(0, 0.05 * c)}
		"argue": return {"r": [Vector3(-0.35, -0.75, 0.45), Vector3(-0.35 + 0.3 * b, 0.35 + 0.3 * b, 0.8), 0.1], "l": [Vector3(0.35, -0.75, 0.45), Vector3(0.35 - 0.25 * a, 0.30 + 0.3 * a, 0.8), 0.1], "head": Vector2(0.1 * b, 0.05)}
		"talk": return {"r": [Vector3(-0.28, -0.85, 0.32), Vector3(-0.12, 0.05 + 0.45 * maxf(0, a), 0.9), 0.15], "head": Vector2(0.06 * a, 0.05 * b)}
		"laugh": return {"r": [Vector3(-0.25, -0.85, 0.25), Vector3(0.55, 0.05, 0.75), 0.4], "bend": -0.10 + 0.07 * c, "head": Vector2(0, -0.22 + 0.06 * c)}
		"watch": return {"l": [Vector3(0.10, -0.72, 0.55), Vector3(-0.75, 0.22, 0.55), 0.4], "head": Vector2(0.15, 0.42)}
		"cower": return {"r": [Vector3(-0.35, 0.05, 0.75), Vector3(0.35, 0.95, -0.15), 0.3], "l": [Vector3(0.35, 0.05, 0.75), Vector3(-0.35, 0.95, -0.15), 0.3], "crouch": 0.95, "bend": 0.45, "head": Vector2(0, 0.55), "side": c * 0.03}
		"halt": return {"r": [Vector3(-0.18, 0.12, 0.97), Vector3(0.0, 1.0, 0.12), 0.0], "l": [Vector3(0.25, -0.95, 0.15), Vector3(0.0, -0.95, 0.25), 0.5]}
		"surrender": return {"r": [Vector3(-0.60, 0.35, 0.10), Vector3(-0.05, 1, 0.10), 0.0], "l": [Vector3(0.60, 0.35, 0.10), Vector3(0.05, 1, 0.10), 0.0]}
		"clap": return {"r": [Vector3(-0.25, -0.72, 0.5), Vector3(0.22 + 0.2 * c, 0.35, 0.85), 0.0], "l": [Vector3(0.25, -0.72, 0.5), Vector3(-0.22 - 0.2 * c, 0.35, 0.85), 0.0]}
		"load": return {"r": [Vector3(-0.72, 0.62, 0.05), Vector3(0.55, 0.85, 0.0), 0.3]}
		"akimbo": return {"r": [Vector3(-0.60, -0.78, -0.18), Vector3(0.70, -0.55, 0.42), 0.6], "l": [Vector3(0.60, -0.78, -0.18), Vector3(-0.70, -0.55, 0.42), 0.6], "head": Vector2(a * 0.35, 0)}
		"fold": return {"r": [Vector3(-0.18, -0.88, 0.38), Vector3(0.92, 0.12, 0.42), 0.4], "l": [Vector3(0.18, -0.88, 0.38), Vector3(-0.92, 0.02, 0.50), 0.4], "head": Vector2(a * 0.2, 0)}
		"look": return {"head": Vector2(sin(_t * 0.9) * 0.75, sin(_t * 0.5) * 0.10 - 0.05)}
		"lookup": return {"r": [Vector3(-0.55, 0.35, 0.65), Vector3(0.45, 0.65, 0.2), 0.0], "head": Vector2(a * 0.12, -0.42), "bend": -0.08}
		"fan": return {"r": [Vector3(-0.35, -0.62, 0.55), Vector3(0.30, 0.82, 0.35 + 0.35 * c), 0.6]}
		"kneel": return {"r": [Vector3(-0.15, -0.72, 0.65), Vector3(0.05, -0.55, 0.8 + 0.1 * b), 0.2], "l": [Vector3(0.15, -0.72, 0.65), Vector3(-0.05, -0.55, 0.8 - 0.1 * b), 0.2], "crouch": 1.0, "bend": 0.35, "head": Vector2(0, 0.35)}
		"skydive": return {"r": [Vector3(-1, 0.10 + 0.03 * c, -0.25), Vector3(-0.35, 1, -0.35 + 0.04 * c), 0.1], "l": [Vector3(1, 0.10 - 0.03 * c, -0.25), Vector3(0.35, 1, -0.35 - 0.04 * c), 0.1], "head": Vector2(0, -0.55), "bend": -0.18}
		"chute": return {"r": [Vector3(-0.42, 0.95, 0.12), Vector3(0.12, 1, 0.10), 0.95], "l": [Vector3(0.42, 0.95, 0.12), Vector3(-0.12, 1, 0.10), 0.95], "head": Vector2(a * 0.15, 0.18)}
		"paddle": return {"r": [Vector3(-0.55, 0.35 + 0.4 * a, 0.35 - 0.5 * absf(a)), Vector3(-0.15, 0.4 * a, 0.85), 0.2], "l": [Vector3(0.55, 0.35 - 0.4 * a, 0.35 - 0.5 * absf(a)), Vector3(0.15, -0.4 * a, 0.85), 0.2], "head": Vector2(0, -0.55)}
		"climb": return {"r": [Vector3(-0.28, 0.72 + 0.22 * a, 0.40), Vector3(0.05, 0.92, 0.35), 0.9], "l": [Vector3(0.28, 0.72 - 0.22 * a, 0.40), Vector3(-0.05, 0.92, 0.35), 0.9], "crouch": 0.45, "bend": -0.05, "head": Vector2(0, -0.55)}
		"hang": return {"r": [Vector3(-0.10, 0.85, 0.35), Vector3(0.05, 0.95, 0.10), 0.9], "l": [Vector3(0.12, 0.55, 0.55), Vector3(-0.05, 0.9, 0.2), 0.9], "crouch": 0.25, "head": Vector2(0, -0.3)}
		"fill": return {"r": [Vector3(-0.10, -0.80, 0.52), Vector3(0.10, -0.02, 0.98), 0.95], "head": Vector2(0.1 * a, 0.22), "bend": 0.06}
		"rein": return {"r": [Vector3(-0.16, -0.80, 0.45), Vector3(0.10, 0.05, 0.95), 0.9], "l": [Vector3(0.16, -0.80, 0.45), Vector3(-0.10, 0.05, 0.95), 0.9]}
		"surf": return {"r": [Vector3(-0.95, 0.10 + 0.12 * a, 0.15), Vector3(-0.75, 0.25 + 0.1 * a, 0.45), 0.1], "l": [Vector3(0.95, 0.02 - 0.12 * a, 0.10), Vector3(0.80, 0.10 - 0.1 * a, 0.40), 0.1], "crouch": 0.62, "bend": 0.28, "head": Vector2(0.75, -0.05)}
		"helm": return {"r": [Vector3(-0.22, -0.72, 0.60), Vector3(0.05, 0.05, 0.98), 0.9], "l": [Vector3(0.22, -0.72, 0.60), Vector3(-0.05, 0.05, 0.98), 0.9], "head": Vector2(a * 0.15, 0)}
		"splash": return {"r": [Vector3(-0.45, -0.55 + 0.45 * maxf(0, b), 0.65), Vector3(-0.1, -0.1 + 0.8 * maxf(0, b), 0.75), 0.1], "l": [Vector3(0.45, -0.55 + 0.45 * maxf(0, -b), 0.65), Vector3(0.1, -0.1 + 0.8 * maxf(0, -b), 0.75), 0.1], "bend": 0.22, "head": Vector2(0.1 * b, 0.1)}
		"swim": return {"r": [Vector3(-0.7, 0.2, 0.4 + 0.5 * a), Vector3(-0.35, 0.0, 0.8 * a), 0.0], "l": [Vector3(0.7, 0.2, 0.4 + 0.5 * a), Vector3(0.35, 0.0, 0.8 * a), 0.0], "bend": 0.15, "head": Vector2(0, -0.2)}
		"aim": var y := sin(aim); return {"r": [Vector3(-0.14, y + 0.02, 1), Vector3(0.10, y + 0.04, 1), 0.9], "l": [Vector3(0.02, y - 0.25, 0.92), Vector3(-0.38, y + 0.14, 0.92), 0.7], "head": Vector2(0, -aim * 0.6), "bend": 0.04}
		"aim2": var y := sin(aim); return {"r": [Vector3(-0.35, y - 0.55, 0.70), Vector3(0.12, y + 0.35, 0.90), 0.9], "l": [Vector3(-0.05, y - 0.22, 0.95), Vector3(-0.30, y + 0.20, 0.95), 0.8], "head": Vector2(0.08, -aim * 0.6), "bend": 0.06, "twist": -0.25}
		"ready": return {"r": [Vector3(-0.14, -0.92, 0.25), Vector3(0.12, -0.50, 0.85), 0.9]}
		"reload": return {"r": [Vector3(-0.15, -0.80, 0.45), Vector3(0.20, 0.10, 0.95), 0.9], "l": [Vector3(0.18, -0.80, 0.45), Vector3(-0.42, 0.05 + 0.20 * b, 0.85), 0.8], "head": Vector2(0, 0.35)}
		"brush": return {"r": [Vector3(-0.55, -0.55, 0.45), Vector3(0.55 + 0.08 * c, 0.75, 0.30), 0.8], "head": Vector2(0.03 * c, 0.05)}
		"type": return {"r": [Vector3(-0.15, -0.88, 0.40), Vector3(0.08, -0.05 + 0.05 * c, 0.98), 0.3], "l": [Vector3(0.15, -0.88, 0.40), Vector3(-0.08, -0.05 - 0.05 * c, 0.98), 0.3], "head": Vector2(a * 0.05, 0.12)}
		"lift": return {"r": [Vector3(-0.12, -0.98, 0.10), Vector3(0.0, -0.9 + 1.7 * smoothstep(-0.6, 0.6, a), 0.55), 0.9], "l": [Vector3(0.12, -0.98, 0.10), Vector3(0.0, -0.9 + 1.7 * smoothstep(-0.6, 0.6, -a), 0.55), 0.9]}
		"pushup": return {"r": [Vector3(-0.35, -0.1, 0.95), Vector3(0.0, -0.05, 1), 0.0], "l": [Vector3(0.35, -0.1, 0.95), Vector3(0.0, -0.05, 1), 0.0], "head": Vector2(0, -0.4)}
		"batting": var k := smoothstep(0.2, 0.9, sin(_t * 1.4)); return {"r": [Vector3(-0.10 + 0.5 * k, -0.55 + 0.5 * k, 0.65), Vector3(0.20 + 0.5 * k, -0.75 + 1.2 * k, 0.55), 0.9], "l": [Vector3(0.05 + 0.3 * k, -0.6 + 0.5 * k, 0.65), Vector3(-0.15 + 0.7 * k, -0.7 + 1.1 * k, 0.55), 0.9], "twist": -0.35 + 0.9 * k, "bend": 0.20, "crouch": 0.20}
		"bowl": var k := fposmod(_t * 0.9, 1.0) * TAU; return {"r": [Vector3(-0.15, cos(k), sin(k)), Vector3(-0.10, cos(k), sin(k)), 0.6], "bend": 0.12, "twist": 0.2 * sin(k)}
		"cast": var k := smoothstep(0.5, 1.0, sin(_t * 0.7)); return {"r": [Vector3(-0.25, -0.35 + 0.6 * k, 0.75), Vector3(0.05, 0.30 + 0.7 * k, 0.85 - 0.7 * k), 0.9], "l": [Vector3(0.10, -0.55, 0.75), Vector3(-0.30, 0.10, 0.90), 0.8], "head": Vector2(0, 0.10)}
		"drum": return {"r": [Vector3(-0.45, -0.62, 0.45), Vector3(0.35, -0.25 + 0.35 * maxf(0, c), 0.75), 0.6], "l": [Vector3(0.45, -0.62, 0.45), Vector3(-0.35, -0.25 + 0.35 * maxf(0, -c), 0.75), 0.6], "side": b * 0.08}
		"mic": return {"r": [Vector3(-0.30, -0.70, 0.45), Vector3(0.30, 0.72, 0.42), 0.8], "l": [Vector3(0.55, -0.35 + 0.3 * a, 0.45), Vector3(0.25, 0.35 + 0.3 * b, 0.7), 0.1], "side": b * 0.08, "head": Vector2(a * 0.2, 0.0)}
		"limp": return {"side": 0.10, "bend": 0.10}
		"hands": return {"r": [Vector3(-0.42, -0.70, 0.35), Vector3(0.95, 0.10, 0.10), 0.1], "l": [Vector3(0.42, -0.70, 0.35), Vector3(-0.95, 0.10, 0.10), 0.1]}
		"wipe": return {"r": [Vector3(-0.30, -0.10, 0.85), Vector3(0.0 + 0.4 * b, 0.35 + 0.2 * a, 0.9), 0.3]}
		"spray": return {"r": [Vector3(-0.15, -0.65, 0.6), Vector3(0.05, -0.1, 0.98), 0.9], "l": [Vector3(0.10, -0.55, 0.75), Vector3(-0.25, 0.15 + 0.08 * b, 0.95), 0.8]}
	return Moves.gesture(n, _t)
var aim := 0.0                   # how far a gun points up
## Puts something in the right hand (or on the head): phone, glass, plate, paper, broom, lathi, bag, load. "" empties it.
static var _hm := {}
var phone_col := Color(0.05, 0.05, 0.06)
func hold(n: String) -> void:
	if n == _held_n: return
	_held_n = n; club = n in Arms.CLUBS; if _held: _held.queue_free(); _held = null
	if n == "": return
	if n == "umbrella": _held = BoneAttachment3D.new(); _held.bone_name = "hand_R"; skel.add_child(_held); var u := Umbrella.new(); u.rig = self; _held.add_child(u); return
	var key := n if n != "phone" else "phone" + phone_col.to_html(); if not _hm.has(key):
		var b := MeshBuilder.new(); var f := Color(0.93, 0.90, 0.82)
		match n:
			"phone": b.box("flat", Vector3(0, 0.03, 0), Vector3(0.076, 0.155, 0.010), phone_col); b.box("interior", Vector3(0, 0.03, 0.006), Vector3(0.068, 0.142, 0.002), Color(0.55, 0.75, 1.0), "f")
			"nozzle": b.box("flat", Vector3(0, 0.02, 0.02), Vector3(0.04, 0.17, 0.05), Color(0.05, 0.35, 0.14)); b.box("metal", Vector3(0, 0.17, 0.03), Vector3(0.022, 0.16, 0.022), Color(0.7, 0.7, 0.72))
			"glass": b.lathe("metal", Vector3(0, -0.05, 0), [Vector2(0.0, 0), Vector2(0.028, 0.0), Vector2(0.036, 0.10), Vector2(0.032, 0.10), Vector2(0.0, 0.085)], 10, Color(0.80, 0.80, 0.78))
			"bucket": b.lathe("metal", Vector3(0, -0.34, 0), [Vector2(0.0, 0), Vector2(0.10, 0.0), Vector2(0.13, 0.22), Vector2(0.12, 0.22), Vector2(0.10, 0.17), Vector2(0.0, 0.17)], 14, Color(0.74, 0.75, 0.77)); for s in [-1, 1]: b.box("wire", Vector3(s * 0.062, -0.06, 0), Vector3(0.13, 0.008, 0.008), Color(0.6, 0.6, 0.62), "fblrtd")
			"plate": b.lathe("metal", Vector3(0, -0.01, 0), [Vector2(0.0, 0), Vector2(0.085, 0.0), Vector2(0.11, 0.02), Vector2(0.09, 0.012), Vector2(0.0, 0.03)], 14, Color(0.78, 0.76, 0.70))
			"paper": for s in [-1, 1]: b.quad("wire", Vector3(minf(0, s * 0.30), -0.16, 0.06 * (1 if s < 0 else 0)), Vector3(maxf(0, s * 0.30), -0.16, 0.06 * (1 if s > 0 else 0)), Vector3(maxf(0, s * 0.30), 0.26, 0.06 * (1 if s > 0 else 0)), Vector3(minf(0, s * 0.30), 0.26, 0.06 * (1 if s < 0 else 0)), f)
			"broom": b.lathe("flat", Vector3(0, -0.95, 0), [Vector2(0.10, 0), Vector2(0.05, 0.42), Vector2(0.016, 0.5), Vector2(0.016, 1.15)], 8, Color(0.66, 0.50, 0.25))
			"flag": b.lathe("wood", Vector3(0, -0.12, 0), [Vector2(0.008, 0), Vector2(0.007, 0.62)], 6, Color(0.78, 0.60, 0.34)); for k in 3: b.box("cloth", Vector3(0.0, 0.46 - k * 0.075, 0.17), Vector3(0.006, 0.075, 0.34), FlagDay.TRI[k], "lr")
			"lathi": b.lathe("flat", Vector3(0, -0.75, 0), [Vector2(0.016, 0), Vector2(0.018, 1.15)], 7, Color(0.45, 0.28, 0.14))
			"bag": b.box("flat", Vector3(0, -0.30, 0), Vector3(0.34, 0.34, 0.14), Color(0.70, 0.55, 0.22)); b.box("flat", Vector3(0, -0.06, 0), Vector3(0.18, 0.14, 0.02), Color(0.55, 0.42, 0.16))
			"load": b.lathe("flat", Vector3(0, 0.05, 0), [Vector2(0.10, 0), Vector2(0.30, 0.10), Vector2(0.33, 0.24), Vector2(0.24, 0.36), Vector2(0.0, 0.42)], 12, Color(0.62, 0.52, 0.36))
			"cap": b.lathe("flat", Vector3(0, 0, 0), [Vector2(0.100, -0.03), Vector2(0.101, 0.018)], 18, Color(0.10, 0.075, 0.05)); b.lathe("flat", Vector3(0, 0, 0), [Vector2(0.102, 0.018), Vector2(0.128, 0.052), Vector2(0.122, 0.066), Vector2(0.0, 0.076)], 18, Color(0.36, 0.28, 0.16)); b.box("flat", Vector3(0, -0.026, 0.108), Vector3(0.15, 0.008, 0.07), Color(0.07, 0.055, 0.045)); b.box("flat", Vector3(0, 0.032, 0.112), Vector3(0.03, 0.034, 0.012), Color(0.72, 0.58, 0.25))
			_: Arms.shape(b, n)
		_hm[key] = b.commit()
	var m := MeshInstance3D.new(); m.mesh = _hm[key]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _held = BoneAttachment3D.new(); _held.bone_name = "head" if n == "load" else "hand_R"; skel.add_child(_held)
	if n == "load": m.position = Vector3(0, 0.20, 0.0)
	else: var d: Vector3 = _dir["fR"]; var z := -d; var y := (Vector3.BACK - z * Vector3.BACK.dot(z)).normalized(); m.transform = Transform3D(Basis(y.cross(z), y, z), d * 0.085) if n != "bag" else Transform3D(Basis(), d * 0.10)
	_held.add_child(m)
func wear_cap() -> void: hold("cap"); var c := _held; _held = null; _held_n = ""; c.bone_name = "head"; c.get_child(0).transform = Transform3D(Basis(Vector3.RIGHT, 0.10).scaled(Vector3(0.96, 1.0, 1.12)), Vector3(0, 0.106, 0.010))
func punch(side := "", how := "") -> void:
	if _punch < 0: style = how if how != "" else ("swing" if club else "jab"); wind = 0.0
	if club: side = "R"
	if _punch < 0: _punch = 0.0; _punch_side = side if side != "" else ("L" if _punch_side == "R" else "R")
func punching() -> bool: return _punch >= 0
func flinch() -> void: _flinch = 1.0
func kick() -> void: if _kick < 0 and _punch < 0: _kick = 0.0
func kicking() -> bool: return _kick >= 0
## The fall is over: remember the pose, so that the next animation grows out of it.
## New clothes are a new body: it goes on exactly in the pose and the step of the one before.
func take_over(o: CharacterRig) -> void:
	_t = o._t; _phase = o._phase; _act_n = o._act_n; _act_w = o._act_w; act = o.act; speed = o.speed; sit = o.sit; stance = o.stance; crouch = o.crouch; down = o.down; carry = o.carry; burden = o.burden; gait = o.gait
	for i in mini(skel.get_bone_count(), o.skel.get_bone_count()): skel.set_bone_pose_rotation(i, o.skel.get_bone_pose_rotation(i))
	if _b.has("hips") and o._b.has("hips"): skel.set_bone_pose_position(_b.hips, _hips0 + o.skel.get_bone_pose_position(o._b.hips) - o._hips0)
func rise() -> void:
	if not rag: return
	rag = null; _from.clear(); _from_w = 1.0; for i in skel.get_bone_count(): _from.append(skel.get_bone_pose_rotation(i))
func _q(b: String, q: Quaternion) -> void: skel.set_bone_pose_rotation(_b[b], q)
func _rx(b: String, a: float) -> void: _q(b, Quaternion(Vector3.RIGHT, a))
static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, PI) if a.dot(b) < -0.9999 else Quaternion(a, b)

## Directions of upper arm and forearm that bring the palm to a point given in this figure's own space.
func reach(s: String, p: Vector3) -> Array:
	var t: Vector3 = (global_transform.affine_inverse() * skel.global_transform).affine_inverse() * p; var A := skel.get_bone_global_pose(_b["upperarm_" + s]).origin; var L1 := skel.get_bone_rest(_b["forearm_" + s]).origin.length(); var L2 := skel.get_bone_rest(_b["hand_" + s]).origin.length() + 0.07
	var d := t - A; var l := clampf(d.length(), absf(L1 - L2) + 0.02, (L1 + L2) * 0.992); d = d.normalized(); var a := acos(clampf((L1 * L1 + l * l - L2 * L2) / (2 * L1 * l), -1, 1)); var out := Vector3(0.75 if s == "L" else -0.75, -0.75, -0.2); out = (out - d * out.dot(d)).normalized()
	var u := d * cos(a) + out * sin(a); var f := (d * l - u * L1).normalized(); var C := skel.get_bone_parent(_b["upperarm_" + s]); var R := (skel.get_bone_global_pose(C).basis.orthonormalized() * skel.get_bone_global_rest(C).basis.orthonormalized().inverse()).inverse(); return [R * u, R * f]
func _arm(s: String, up: Vector3, fo: Vector3, fi: float) -> void:
	var gu := _arc(_dir["u" + s], up.normalized()); var gf := _arc(_dir["f" + s], fo.normalized())
	_q("upperarm_" + s, gu); _q("forearm_" + s, gu.inverse() * gf)
	var sx := 1.0 if s == "L" else -1.0; var ax: Vector3 = _dir["c" + s]
	_q("fingersA_" + s, Quaternion(ax, 0.22 + fi * 1.2)); _q("fingersB_" + s, Quaternion(ax, 0.3 + fi * 1.25)); _q("thumb_" + s, Quaternion(_dir["t" + s], sx * (2.0 * _fists - 1.0) * fi) * Quaternion(ax, (0.5 + 0.5 * _fists) * fi)); _q("hand_" + s, Quaternion(_dir["f" + s], sx * -1.3 * _fists))      # fists: the backs of the hands turn outwards

## The line across the knuckles, measured on the mesh: the widest direction of the first finger bones across the fingers.
static var _kn := {}
func _knuckles(s: String, F: Vector3, T: Vector3) -> Vector3:
	var m: Mesh = mesh.mesh; var key := [m.get_rid().get_id(), s]; if _kn.has(key): return _kn[key]
	var b := skel.find_bone("fingersA_" + s); var P := PackedVector3Array(); var c := Vector3.ZERO
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i); if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_BONES].is_empty(): continue
		var v: PackedVector3Array = a[0]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var n := B.size() / v.size()
		for k in v.size(): for j in n: if B[k * n + j] == b and W[k * n + j] > 0.6: P.append(v[k]); c += v[k]
	if P.size() < 8: _kn[key] = T; return T
	c /= P.size(); var x := T.normalized() if T.length() > 0.005 else F.cross(Vector3.RIGHT).normalized(); var y := F.cross(x); var xx := 0.0; var yy := 0.0; var xy := 0.0
	for p in P: var d := p - c; var u := d.dot(x); var w := d.dot(y); xx += u * u; yy += w * w; xy += u * w
	var g := 0.5 * atan2(2.0 * xy, xx - yy); var k := x * cos(g) + y * sin(g); if k.dot(T) < 0: k = -k
	_kn[key] = k * 0.03; return _kn[key]
func animate(dt: float) -> void:
	if rag: return
	_t += dt; var run := smoothstep(2.4, 4.6, speed); var mv := smoothstep(0.05, 0.9, speed); var spr := smoothstep(4.5, 6.5, speed)
	var amp := lerpf(0.40, 0.72, run) + spr * 0.16
	amp *= lerpf(gait[0], 1.0, run) * (1.0 - 0.34 * burden); if skirt: amp = minf(amp, 0.30)
	var step := 2.0 * (_thigh + _shin) * sin(amp) * (1.0 + 0.38 * run); var before := _phase
	_phase = fposmod(_phase + dt * PI * speed / maxf(step, 0.3), TAU)
	if mv > 0.5 and airborne < 0.3 and footstep.is_valid() and (before < PI) != (_phase < PI): footstep.call()
	amp *= mv; var s := sin(_phase); var c := cos(_phase); var kn := (lerpf(0.95, 1.75, run) if not skirt else 0.75) * mv
	var br := sin(_t * 1.7) * 0.012; var low := 1e9
	if freight: freight.visible = sit < 0.1 and down < 0.1 and _held_n == "" and (act == "" or act == Folk.POSE[haul])
	var act := act if act != "" or haul == "" or sit > 0.1 or down > 0.1 or _held_n != "" else String(Folk.POSE[haul])
	if act != _act_n:
		_act_w = move_toward(_act_w, 0.0, dt * 5)
		if _act_w <= 0:
			_act_n = act
	else: _act_w = move_toward(_act_w, 1.0 if act != "" else 0.0, dt * 4)
	var W := _whole(dt); var G: Dictionary = W[0]; var gw: float = W[1]; var hip: float = G.get("hip", 0.0) * gw; var spl: float = G.get("splay", 0.0) * gw
	var cr := maxf(crouch, G.get("crouch", 0.0) * gw) * (1.0 - sit)
	for side in ["L", "R"]:
		var q := s if side == "L" else -s; var k := c if side == "L" else -c
		var th := amp * q + 0.10 * run * mv; var sh := kn * maxf(0.0, k) + 0.08 + 0.18 * run * maxf(0.0, -k)
		th = lerpf(th, th * 0.6 + 1.15, cr); sh = lerpf(sh, sh * 0.5 + 1.75, cr)
		if airborne > 0: th = lerpf(th, 0.75 if side == "L" else -0.1, airborne); sh = lerpf(sh, 1.1 if side == "L" else 0.55, airborne)
		th = lerpf(th, 0.28 if side == "L" else -0.22, stance * (1.0 - mv)); sh = lerpf(sh, 0.38, stance * (1.0 - mv))
		if lame > 0 and side == "R": th = lerpf(th, th * 0.35 + 0.06, lame); sh = lerpf(sh, 0.10 + 0.25 * maxf(0.0, k) * mv, lame)
		if G.has("legs") and gw > 0: var lg: Array = G.legs; var g0 := gw * (1.0 - 0.8 * mv); th = lerpf(th, lg[0 if side == "L" else 2], g0); sh = lerpf(sh, lg[1 if side == "L" else 3], g0)
		if _kick >= 0:      # knee up, leg out, back down; the other leg stays bent under the weight
			var a := smoothstep(0.0, 0.32, _kick) * (1.0 - smoothstep(0.62, 1.0, _kick)); var x := smoothstep(0.26, 0.46, _kick) * (1.0 - smoothstep(0.55, 0.78, _kick))
			if side == "R": th = lerpf(th, lerpf(1.35, 1.62, x), a); sh = lerpf(sh, lerpf(1.9, 0.10, x), a)
			else: th = lerpf(th, 0.12, a); sh = lerpf(sh, 0.34, a)
		th = lerpf(th, 1.45, sit); sh = lerpf(sh, 1.45 + cross * 0.95, sit); if astride > 0: th = lerpf(th, 0.80, astride); sh = lerpf(sh, 1.00, astride)
		if ride.size() > 0: th = ride.th; sh = ride.sh; if ride.has("pedal"): var pw := sin(float(ride.pedal) + (0.0 if side == "L" else PI)); th += 0.34 * pw; sh += 0.42 * cos(float(ride.pedal) + (0.0 if side == "L" else PI))
		var ft := clampf(sh - th - 0.25 * run * maxf(0.0, -q), -0.5, 0.6); var splay := (0.035 - _splay if side == "L" else _splay - 0.035) + (0.10 if side == "L" else -0.10) * (cr + stance * 0.7 + sit * 0.8 + cross * 7.0 + astride * 3.6) + (spl if side == "L" else -spl) + (float(ride.get("splay", 0.0)) * (1.0 if side == "L" else -1.0))
		_q("thigh_" + side, Quaternion(Vector3.UP, -hip * 0.8) * Quaternion(Vector3.BACK, splay) * Quaternion(Vector3.RIGHT, -th)); _rx("shin_" + side, sh); _q("foot_" + side, Quaternion(Vector3.RIGHT, th - sh + (sh - th - ft) * 0.6) * Quaternion(Vector3.BACK, -splay))
		var rest_a := (sh - th - ft) * 0.6
		var ay := -_thigh * cos(th) - _shin * cos(sh - th); low = minf(low, minf(ay - _ankle, ay + _foot.y * cos(rest_a) - _foot.z * sin(rest_a) - (_ankle + _foot.y)))
	var hy: float = (-low) - (_thigh + _shin + _ankle)
	if _kick >= 0: _kick += dt * 2.3; if _kick > 1.0: _kick = -1.0
	if airborne > 0: hy *= 1.0 - airborne
	hy += (0.05 * run + gait[4]) * mv * absf(c)
	skel.set_bone_pose_position(_b.hips, _hips0 + Vector3(0, lerpf(hy, 0.0, sit) + float(G.get("bob", 0.0)) * gw - lame * mv * 0.035 * maxf(0.0, s), float(G.get("fwd", 0.0)) * gw))
	_flinch = maxf(0.0, _flinch - dt * 2.0); _fists = move_toward(_fists, 1.0 if (stance > 0.5 or guard > 0.5 or _punch >= 0 or wind > 0.1) and _held_n == "" else 0.0, dt * 6)
	var tw := s * lerpf(0.10, 0.20, run) * mv; var fwd: float = lerpf(0.03, 0.20, run) * mv + 0.12 * spr + float(gait[3]) * (1.0 - run) * (1.0 - sit) - 0.15 * burden + 0.55 * cr + 0.12 * stance - 0.5 * _flinch - 0.42 * (sin(clampf(_kick, 0, 1) * PI) if _kick >= 0 else 0.0) + br + G.get("bend", 0.0) * gw + float(ride.get("lean", 0.0))
	var gt: float = G.get("twist", 0.0) * gw; var gs: float = G.get("side", 0.0) * gw; var gh: Vector2 = G.get("head", Vector2.ZERO) * gw
	if _punch >= 0:
		_punch += dt * (3.2 if style in ["", "jab", "hook"] else 2.5)
		if _punch > 1.0: _punch = -1.0
	_q("hips", Quaternion(Vector3.UP, -tw * 0.6 + hip) * Quaternion(Vector3.BACK, lean * 0.25 + 0.09 * lame * mv * s + s * (0.02 + float(gait[2]) * (1.0 - run) + 0.05 * burden) * mv))
	_q("spine", Quaternion(Vector3.UP, tw + gt) * Quaternion(Vector3.RIGHT, fwd * 0.5) * Quaternion(Vector3.BACK, lean * 0.35 + gs))
	_q("chest", Quaternion(Vector3.UP, tw * 0.8 + gt * 0.6) * Quaternion(Vector3.RIGHT, fwd * 0.5)); _rx("neck", -fwd * 0.4)
	_q("head", Quaternion(Vector3.UP, head_look.x + gh.x - tw * 1.2 - hip * 0.6) * Quaternion(Vector3.RIGHT, head_look.y + gh.y - fwd * 0.45 + sin(_t * 3.1) * 0.05 * talking))
	for side in ["L", "R"]:
		var sx := 1.0 if side == "L" else -1.0; var sw := -s * sx * lerpf(0.42 * float(gait[1]), 0.85, run) * mv; var bend := lerpf(0.18 + 0.25 * mv, 1.45, run)
		var up := Vector3(sx * (0.17 + 0.05 * run), -cos(sw), sin(sw)); var fo := Vector3(sx * lerpf(0.07, -0.18, run), -cos(sw + bend), sin(sw + bend)); var fi := lerpf(0.25, 0.8, run)
		if talking > 0 and side == "R": var w := talking * (0.5 + 0.5 * sin(_t * 2.6)); up = up.lerp(Vector3(-0.35, -0.8, 0.4), w); fo = fo.lerp(Vector3(-0.1, 0.35, 0.9), w); fi = 0.1
		if ear and side == "R" and sit < 0.5: up = Vector3(-0.42, -0.62, 0.42); fo = Vector3(0.20, 0.95, -0.12); fi = 0.8
		if _held_n == "umbrella" and side == "R": up = Vector3(-0.16, -0.95, 0.22); fo = Vector3(0.16, 0.80, 0.52); fi = 0.95
		if carry > 0: up = up.lerp(Vector3(sx * 0.15, -0.85, 0.35), carry); fo = fo.lerp(Vector3(-sx * 0.22, -0.05, 1.0), carry)
		if airborne > 0: up = up.lerp(Vector3(sx * 0.75, -0.45, 0.2), airborne); fo = fo.lerp(Vector3(sx * 0.6, 0.0, 0.7), airborne)
		if stance > 0: up = up.lerp(Vector3(sx * 0.30, -0.75, 0.45), stance); fo = fo.lerp(Vector3(-sx * 0.25, 0.75, 0.60), stance); fi = lerpf(fi, 1.0, stance)
		if guard > 0: up = up.lerp(Vector3(sx * 0.22, -0.42, 0.88), guard); fo = fo.lerp(Vector3(-sx * 0.34, 1.0, 0.12), guard); fi = lerpf(fi, 1.0, guard)
		if gw > 0 and G.has(side.to_lower()): var g: Array = G[side.to_lower()]; up = up.lerp(g[0], gw); fo = fo.lerp(g[1], gw); fi = lerpf(fi, g[2], gw)
		if sit > 0: var sw2 := sit * (1.0 - gw * float(G.has(side.to_lower()))); up = up.lerp(Vector3(sx * 0.18, -0.62, 0.62), sw2); fo = fo.lerp(Vector3(-sx * 0.05, 0.12, 1.0), sw2); fi = lerpf(fi, 0.8, sw2)
		if ride.size() > 0 and not (gw > 0 and G.has(side.to_lower())): var h := reach(side, ride.hand * Vector3(sx, 1, 1)); up = h[0]; fo = h[1]; fi = 0.95
		if _flinch > 0: up = up.lerp(Vector3(sx * 0.3, -0.1, 0.9), _flinch); fo = fo.lerp(Vector3(-sx * 0.3, 0.9, 0.3), _flinch)
		var k: String = side.to_lower()
		if override_w > 0 and arm_override.has(k + "u"): up = up.normalized().slerp(arm_override[k + "u"].normalized(), override_w); fo = fo.normalized().slerp(arm_override[k + "f"].normalized(), override_w); fi = lerpf(fi, fist[k], override_w)
		_arm(side, up, fo, fi)
	if _from_w > 0:
		_from_w = maxf(0.0, _from_w - dt * 1.7); var w := smoothstep(0.0, 1.0, _from_w); for i in _from.size(): skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(_from[i], w))
