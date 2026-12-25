class_name Face extends Node
## The face of the one person you talk to: lips move with the words, eyes blink, the look shows what they feel.
## Only one or two heads at a time get the moving version; everybody else in the street keeps the plain one, so it costs nothing there.
const SHAPES := ["open", "smile", "sad", "brow", "blink"]
const FEEL := {"laugh": [0.9, 0.0, 0.3], "greet": [0.6, 0.0, 0.2], "talk": [0.12, 0.0, 0.1], "happy": [0.75, 0.0, 0.2], "sad": [0.0, 0.9, 0.0], "angry": [0.0, 0.7, -0.5], "afraid": [0.0, 0.5, 0.9], "surprised": [0.1, 0.0, 1.0], "": [0.0, 0.0, 0.0]}
static var _made := {}            # head -> [mesh]; the last few
var rig: CharacterRig
var feel := ""
var _plain: Mesh
var _mats := []
var _text := ""
var _at := -1.0                   # how far the voice is in the text, in letters
var _t := 0.0
var _wink := 1.5
var _v := [0.0, 0.0, 0.0, 0.0, 0.0]
## Gives this person a moving face. Returns null for figures without one (the player's own heroes, uniforms of old models).
static func on(r: CharacterRig) -> Face:
	if r == null or r.head == null or not r.tints.has("who"): return null
	for c in r.get_children(): if c is Face: return c
	var f := Face.new(); f.rig = r; f._plain = r.head.mesh; var m := moving(r)
	if m == null: f.free(); return null
	r.head.mesh = m; r.add_child(f)
	for i in m.get_surface_count():
		var q := r.head.get_surface_override_material(i) as StandardMaterial3D; f._mats.append(q)
		if q and q.normal_enabled: q = q.duplicate(); q.normal_enabled = false; r.head.set_surface_override_material(i, q)
	return f
func off() -> void:
	if is_instance_valid(rig) and rig.head:
		rig.head.mesh = _plain; for i in _mats.size(): rig.head.set_surface_override_material(i, _mats[i])
	queue_free()
func say(t: String, mood := "talk") -> void: _text = t.to_lower(); _at = 0.0; feel = mood if FEEL.has(mood) else ""
func talking() -> bool: return _at >= 0.0
## What a line sounds like: a laugh, a shout, bad news.
static func mood(t: String) -> String:
	var l := t.to_lower()
	for q in [["laugh", ["haha", "ha ha", "joke", "funny"]], ["sad", ["sorry", "died", "lost", "alone", "miss ", "hospital", "ill", "cry", "sad"]], ["angry", ["idiot", "get out", "thief", "how dare", "police!", "stop!", "shame"]], ["afraid", ["help!", "please don't", "run!", "careful"]], ["happy", ["thank", "welcome", "wonderful", "super", "congrat", "friend", "sweet", "happy"]], ["surprised", ["really?", "what!", "you?", "no way", "ayyo", "aiyo"]]]:
		for w in q[1]: if w in l: return q[0]
	return "talk"
## How far the mouth is open for a letter.
static func lips(c: String) -> float:
	if c in "aā": return 1.0
	if c in "oe": return 0.7
	if c in "iu": return 0.45
	if c in "mbp .,!?;:\n": return 0.0
	return 0.25
func _process(dt: float) -> void:
	_t += dt; var open := 0.0
	if _at >= 0.0:
		_at += dt * 15.0; var i := int(_at)
		if i >= _text.length(): _at = -1.0
		else: open = lips(_text[i]) * (0.75 + 0.25 * sin(_t * 9.0)); if _text[i] in ".!?" : _at -= dt * 9.0      # a breath between sentences
	var f: Array = FEEL.get(feel, FEEL[""]); _wink -= dt; var lid := 0.0
	if _wink < 0.0: lid = sin(clampf(-_wink / 0.16, 0, 1) * PI); if _wink < -0.16: _wink = randf_range(1.8, 5.0)
	var to := [open * 0.8, f[0], f[1], f[2], lid]
	for i in 5: _v[i] = lid if i == 4 else lerpf(_v[i], to[i], 1.0 - exp(-(22.0 if i == 0 else 5.0) * dt)); rig.head.set_blend_shape_value(i, _v[i])

# --- the moving head ------------------------------------------------------------------------------
static func moving(r: CharacterRig) -> ArrayMesh:
	var m := r.head.mesh as ArrayMesh; if m == null or m.get_blend_shape_count() > 0: return m
	var key := m.get_instance_id(); if _made.has(key): return _made[key]
	while _made.size() > 5: _made.erase(_made.keys()[0])
	var eye := AABB(); var skin := -1
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "skin": skin = i
		if m.surface_get_name(i) == "eyes": var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]; eye = AABB(v[0], Vector3.ZERO); for p in v: eye = eye.expand(p)
	if skin < 0 or eye.size == Vector3.ZERO: return null
	var lip := line(m.surface_get_arrays(skin)[Mesh.ARRAY_VERTEX], eye); var o := ArrayMesh.new()
	for n in SHAPES: o.add_blend_shape(n)
	o.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i); a[Mesh.ARRAY_TANGENT] = null      # the blending mixes up tangents where the two halves of the skin meet: dark triangles
		var S := []; var eyes: bool = m.surface_get_name(i) == "eyes"
		for k in SHAPES.size():
			var s := []; s.resize(Mesh.ARRAY_MAX); s[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
			s[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX] if eyes else bend(a[Mesh.ARRAY_VERTEX], k, eye, lip); S.append(s)
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, S); o.surface_set_name(i, m.surface_get_name(i)); o.surface_set_material(i, m.surface_get_material(i))
	_made[key] = o; return o
## Where the lips meet: below the eyes, in the middle, the deepest place between the two lips. [height, front]
static func line(v: PackedVector3Array, eye: AABB) -> Vector2:
	var y0 := eye.get_center().y; var front := {}
	for p in v:
		if absf(p.x) > 0.007 or p.y > y0 - 0.052 or p.y < y0 - 0.095: continue
		var k := int(p.y * 1000 / 2); if not front.has(k) or p.z > front[k]: front[k] = p.z
	var best := y0 - 0.071; var deep := -1.0; var top := 0.0
	for k in front: top = maxf(top, front[k])
	for k in front:
		var up := 0.0; var down := 0.0
		for q in range(1, 6): up = maxf(up, front.get(k + q, 0.0)); down = maxf(down, front.get(k - q, 0.0))
		var d: float = minf(up, down) - front[k]; if d > deep and up > 0 and down > 0 and absf(k * 0.002 - (y0 - 0.071)) < 0.014: deep = d; best = k * 0.002 + 0.001
	return Vector2(best, top)
static func bend(src: PackedVector3Array, k: int, eye: AABB, lip: Vector2) -> PackedVector3Array:
	var v := src.duplicate(); var y0 := eye.get_center().y; var ex := (eye.end.x) * 0.52
	for i in v.size():
		var p := v[i]; var ax := absf(p.x); if p.z < 0.02 or p.y < lip.x - 0.075 or p.y > y0 + 0.045: continue
		match k:
			0:      # jaw: everything below the line of the lips goes down and a little back
				if p.y < lip.x + 0.0005:
					var w := exp(-pow(ax / 0.036, 4.0)) * smoothstep(lip.x - 0.072, lip.x - 0.030, p.y) * smoothstep(0.03, 0.075, p.z); var c := 1.0 - 0.55 * smoothstep(0.010, 0.026, ax) * smoothstep(lip.x - 0.010, lip.x, p.y); v[i] = p + Vector3(0, -0.0125, -0.0035) * w * c
			1, 2:      # the corners of the mouth, up and out, or down
				var w := exp(-pow((ax - 0.026) / 0.013, 2.0) - pow((p.y - lip.x) / 0.013, 2.0)) * smoothstep(0.05, 0.085, p.z); var s := signf(p.x)
				var ch := exp(-pow((ax - 0.036) / 0.014, 2.0) - pow((p.y - lip.x - 0.026) / 0.014, 2.0)) * smoothstep(0.05, 0.08, p.z)
				v[i] = p + (Vector3(s * 0.0050, 0.0062, -0.0022) * w + Vector3(0, 0.0022, 0.0022) * ch if k == 1 else Vector3(-s * 0.001, -0.0055, 0) * w)
				if k == 2: v[i].y += 0.0040 * exp(-pow((ax - 0.012) / 0.010, 2.0) - pow((p.y - y0 - 0.021) / 0.008, 2.0))
			3: v[i] = p + Vector3(0, 0.0055, 0) * exp(-pow((ax - ex) / 0.024, 2.0) - pow((p.y - y0 - 0.021) / 0.009, 2.0)) * smoothstep(0.05, 0.08, p.z)
			4:      # the upper lid comes down over the eye
				var w := exp(-pow((ax - ex) / 0.0165, 4.0)) * smoothstep(0.04, 0.07, p.z); if p.y > y0 - 0.002 and p.y < y0 + 0.016: var d := p.y - y0 + 0.004; v[i] = p + Vector3(0, -d * 0.92 * (1.0 - smoothstep(0.006, 0.016, p.y - y0)), 0.0022) * w
	return v
