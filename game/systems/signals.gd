class_name Signals extends Node3D
## Traffic lights at the junctions where the map data records them. Two directions take turns.
const GREEN := 13.0
const AMBER := 2.5
var P: Place
var axis := {}                  # node -> direction that is phase 0
var _at := {}                   # node -> the drawn posts
var hand := {}                  # {k, side}: somebody directs this junction by hand
var _tick := 0.0
var _lamp: Array[StandardMaterial3D] = []
var _dark: StandardMaterial3D
func open(p: Place) -> void:
	P = p; axis.clear(); for k in _at: _at[k].queue_free()
	_at.clear()
	for n in P.head.get("signals", []):
		var k := int(n); if not P.nodes.has(k): continue
		var best := -1; for q in P.nodes[k]: if best < 0 or P.ecls(q / 2) < P.ecls(best / 2): best = q
		axis[k] = _dir(best)
func _dir(q: int) -> Vector3: return P.along(q / 2, 2.0, 1 if q % 2 == 0 else -1)[1]
## 0 green, 1 amber, 2 red for traffic heading f into node k. Junctions close together change together.
func light(k: int, f: Vector3) -> int:
	if hand.get("k", -1) == k: return 0 if (absf(axis[k].dot(f)) > 0.7) == (int(hand.side) == 0) else 2
	var c: float = get_parent().clock; var p: Vector3 = P.npos[k]; c += (int(floorf(p.x / 90)) * 7 + int(floorf(p.z / 90)) * 11) % 31; var t := fposmod(c, 2 * (GREEN + AMBER)); var mine: bool = absf(axis[k].dot(f)) > 0.7; if not mine: t = fmod(t + GREEN + AMBER, 2 * (GREEN + AMBER))
	return 0 if t < GREEN else (1 if t < GREEN + AMBER else 2)
func go(k: int, f: Vector3) -> bool: return not axis.has(k) or light(k, f) == 0
func _process(dt: float) -> void:
	if P and not axis.is_empty(): watch(get_parent().player.vehicle, dt)
	_tick -= dt; if _tick > 0 or not P or axis.is_empty(): return
	_tick = 0.25; var f: Vector3 = get_parent().player.global_position
	for k in axis:
		var near: bool = P.npos[k].distance_squared_to(f) < 26000
		if near and not _at.has(k): _build(k)
		elif not near and _at.has(k): _at[k].queue_free(); _at.erase(k)
	for k in _at: for h in _at[k].get_children(): var on := light(k, h.get_meta("f")); for i in 3: h.get_child(i + 1).material_override = _lamp[i] if i == [2, 1, 0][on] else _dark
## Driving over the line on red costs a challan, like a camera at the post.
var _in := -1
var _wait := 0.0
func watch(v: Vehicle, dt: float) -> bool:
	_wait -= dt; var at := -1; if not v or v is Boat or get_parent().get_parent().race.active(): _in = -1; return false
	for k in axis: var q: Vector3 = P.npos[k] - v.global_position; if q.x * q.x + q.z * q.z < 72.0 and absf(q.y) < 4: at = k; break
	var fresh := at >= 0 and at != _in; _in = at; if not fresh or _wait > 0 or v.speed < 2.5: return false
	if light(at, Vector3(sin(v.rotation.y), 0, cos(v.rotation.y))) != 2: return false
	_wait = 25.0; var pay := mini(200, GameState.coins); GameState.coins -= pay; get_parent().get_parent().hud.toast("Red light", "Challan ₹200. Paid ₹%d." % pay); Sfx.play("objective", -6, 0.7); return true
func _build(k: int) -> void:
	if _lamp.is_empty():
		for c in [Color(1, 0.08, 0.04), Color(1, 0.62, 0.05), Color(0.1, 1, 0.35)]: var m := StandardMaterial3D.new(); m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 2.2; _lamp.append(m)
		_dark = StandardMaterial3D.new(); _dark.albedo_color = Color(0.07, 0.07, 0.07); _dark.roughness = 0.4
	var n := Node3D.new(); add_child(n); _at[k] = n; var ball := SphereMesh.new(); ball.radius = 0.12; ball.height = 0.24; ball.radial_segments = 12; ball.rings = 6; var pole := MeshBuilder.new()
	pole.lathe("metal", Vector3.ZERO, [Vector2(0.075, 0), Vector2(0.06, 3.6)], 10, Color(0.75, 0.72, 0.2)); pole.box("flat", Vector3(0, 3.75, 0), Vector3(0.36, 1.15, 0.24), Color(0.06, 0.06, 0.07)); var pm := pole.commit()
	for q in P.nodes[k]:
		if P.ecls(q / 2) > 6 or P.eoneway(q / 2) and q % 2 == 0 or P.elen[q / 2] < 9: continue      # nobody arrives here from a street that only leads away
		var a := P.along(q / 2, 3.0 + P.ewidth(q / 2) * 0.5, 1 if q % 2 == 0 else -1); var into: Vector3 = -a[1]; var p: Vector3 = a[0] + Vector3.UP.cross(into).normalized() * (P.ewidth(q / 2) / 2 + 0.55); if P.on_road(p, 0.2): continue
		p.y = P.height(p.x, p.z) + 0.1; var h := Node3D.new(); n.add_child(h); h.position = p; h.rotation.y = atan2(-into.x, -into.z); h.set_meta("f", into); var m := MeshInstance3D.new(); m.mesh = pm; m.visibility_range_end = 160; h.add_child(m)
		for i in 3: var b := MeshInstance3D.new(); b.mesh = ball; b.position = Vector3(0, 4.1 - i * 0.35, 0.1); b.material_override = _dark; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_end = 160; h.add_child(b)
