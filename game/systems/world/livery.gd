class_name Livery extends Object
## Autos and city buses in the colours of the state. The models are painted once in the Tamil Nadu colours; here the paint in the mesh is exchanged, shading kept, and stored for the place.
## Delhi green and yellow, Mumbai and Kerala black and yellow; where sources differ, the most common one is taken. No emblem of a real company is used.
## auto: lower body, stripe, hood. bus: lower body, upper body.
const Y := Color(0.98, 0.66, 0.02)
const K := Color(0.03, 0.03, 0.035)
const AUTO := {"Kerala": [K, Y, Y], "Maharashtra": [K, Y, Y], "Delhi": [Color(0.02, 0.36, 0.14), Y, Y], "Uttar Pradesh": [Color(0.03, 0.40, 0.16), Y, Y], "Karnataka": [Color(0.03, 0.34, 0.15), Y, Y], "Rajasthan": [Color(0.03, 0.34, 0.16), Y, K]}
const BUS := {"Kerala": [Color(0.72, 0.05, 0.03), Color(0.95, 0.70, 0.12)], "Karnataka": [Color(0.10, 0.34, 0.62), Color(0.90, 0.92, 0.92)], "Andhra Pradesh": [Color(0.10, 0.42, 0.24), Color(0.92, 0.90, 0.80)], "Telangana": [Color(0.70, 0.06, 0.05), Color(0.93, 0.92, 0.88)], "Maharashtra": [Color(0.74, 0.03, 0.03), Color(0.74, 0.03, 0.03)], "Delhi": [Color(0.05, 0.42, 0.20), Color(0.86, 0.78, 0.20)], "Uttar Pradesh": [Color(0.90, 0.42, 0.06), Color(0.94, 0.92, 0.86)], "Rajasthan": [Color(0.12, 0.38, 0.66), Color(0.94, 0.94, 0.92)], "Puducherry": [Color(0.12, 0.40, 0.55), Color(0.94, 0.93, 0.86)]}
static var _c := {}
static func state() -> String: return World.P.head.state if World.P else "Tamil Nadu"
## Two colours stand for a whole livery: a green auto with a black hood and a blue-white city bus. They drive in every state beside the common ones.
const GREEN := Color(0.03, 0.35, 0.14)
const BLUE := Color(0.07, 0.24, 0.55)
static func same(a: Color, b: Color) -> bool: return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.012
static func special(k: String, t: Color) -> bool: return k == "auto" and same(t, GREEN) or k == "bus" and (same(t, BLUE) or BusDress.private_(t))
static func over(k: String, t: Color) -> Color: return Color.WHITE if special(k, t) else t      # the colour the paint shader still has to lay on
static func key(k: String) -> String: return state() if k == "auto" and AUTO.has(state()) or k == "bus" and BUS.has(state()) else ""
static func tag(k: String, t: Color) -> String: return ("private" if BusDress.private_(t) else "special") if special(k, t) else ("jeep" if file(k) != k else key(k))
## Police drive the open jeep outside the big cities.
static func file(k: String) -> String: return "police_jeep" if k == "police" and World.P and World.P.head.kind != "city" else k
## What colour one of them is likely to have on the street.
static func common(k: String, r: RandomNumberGenerator, other: Color) -> Color:
	match k:
		"auto": return GREEN if r.randf() < 0.35 else Color.WHITE
		"bus": var x := r.randf(); return BLUE if x < 0.36 else (BusDress.BODY if x > 0.74 else Color.WHITE)
		"kutti": return Color(0.90, 0.90, 0.88) if r.randf() < 0.7 else other
		"rani": return Color(0.60, 0.03, 0.03) if r.randf() < 0.6 else other
		"raja": return [Color(0.88, 0.86, 0.78), Color(0.90, 0.90, 0.88), Color(0.05, 0.05, 0.06), Color(0.42, 0.55, 0.60)][r.randi() % 4]
		"jeep": return [Color(0.20, 0.24, 0.12), Color(0.55, 0.06, 0.04), Color(0.88, 0.87, 0.82), Color(0.07, 0.07, 0.08)][r.randi() % 4]
		"vandi": return [Color(0.35, 0.55, 0.62), Color(0.78, 0.74, 0.60), Color(0.12, 0.25, 0.40), Color(0.45, 0.07, 0.06)][r.randi() % 4]
	return other
static func paint(m: Node3D, k: String, t := Color.WHITE) -> void:
	var s := key(k); var to: Array
	if special(k, t): s = "private" if BusDress.private_(t) else "special"; to = [GREEN, Y, K] if k == "auto" else ([BusDress.BODY, Color(0.94, 0.95, 0.92)] if s == "private" else [BLUE, Color(0.93, 0.94, 0.94)])
	elif s == "": return
	else: to = AUTO[s] if k == "auto" else BUS[s]
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var id := "%s|%s|%s" % [k, s, mi.name]; if not _c.has(id): _c[id] = _swap(mi.mesh, k, to)
		mi.mesh = _c[id]
static func _swap(src: Mesh, k: String, to: Array) -> Mesh:
	var r := ArrayMesh.new()
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i); var mat := src.surface_get_material(i); var n: String = mat.resource_name; var C = a[Mesh.ARRAY_COLOR]; var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if C != null and (n == "paint" or k == "auto" and n == "matte"):
			var D: PackedColorArray = C.duplicate()
			for q in D.size():
				var c := D[q]; var t := Color(0, 0, 0, 0); var f := 1.0
				if n == "matte":
					if V[q].y > 1.42 and c.s < 0.6 and c.v < 0.12: t = to[2]; f = clampf(0.55 + c.v * 4.0, 0.55, 1.0) if to[2] != K else 1.0
				elif k == "auto": f = c.r / 0.98 if c.r > c.g else c.g / 0.32; t = to[0] if c.r > c.g else to[1]
				else: f = c.r / 0.70 if c.r > c.g * 2.5 else c.r / 0.96; t = to[0] if c.r > c.g * 2.5 else to[1]
				if t.a > 0: D[q] = Color(t.r * f, t.g * f, t.b * f, c.a)
			a[Mesh.ARRAY_COLOR] = D
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); r.surface_set_material(i, mat)
	return r
