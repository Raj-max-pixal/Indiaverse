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
static func key(k: String) -> String: return state() if k == "auto" and AUTO.has(state()) or k == "bus" and BUS.has(state()) else ""
static func paint(m: Node3D, k: String) -> void:
	var s := key(k); if s == "": return
	var to: Array = AUTO[s] if k == "auto" else BUS[s]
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
