extends "res://tests/smoke.gd"
## Triangles in the picture, by kind of thing, at the distance each stands. --script=tris
func n_of(m: Mesh) -> int:
	var t := 0
	for i in m.get_surface_count(): var a := m.surface_get_arrays(i); t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	return t
func _ready() -> void:
	main = get_parent(); await secs(0.5); main.new_game("chennai")
	while main.state != 2: await get_tree().process_frame
	await secs(6.0); var c: Vector3 = main.cam.cam.global_position; var D := {}
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree(): continue
		var d: float = g.global_position.distance_to(c); if g.visibility_range_end > 0 and d > g.visibility_range_end or d < g.visibility_range_begin: continue
		var t := 0; var m: Mesh = null
		if g is MultiMeshInstance3D: m = g.multimesh.mesh; t = n_of(m) * g.multimesh.instance_count if m else 0
		elif g is MeshInstance3D and g.mesh: m = g.mesh; t = n_of(m)
		if t == 0: continue
		var o: Node = g; while o and o.get_script() == null: o = o.get_parent()
		var k: String = (str(o.get_script().resource_path.get_file()) if o else "?") + " " + (str(g.get_meta("tree")) if g.has_meta("tree") else str(g.name).rstrip("0123456789@"))
		if o is Vehicle: k = "vehicle " + o.kind + (" lite" if g.name == "lite" else " full")
		var q: Array = D.get(k, [0, 0, 0]); q[0] += t; q[1] += 1; q[2] += m.get_surface_count(); D[k] = q
	var L := []; for k in D: L.append([D[k][0], k, D[k]])
	L.sort_custom(func(a, b): return a[0] > b[0]); for q in L.slice(0, 34): print("TRI %8d  %-40s %s" % [q[0], q[1], q[2]])
	var seen := {}
	for k in Lite._c: if Lite._c[k] is Mesh: if not seen.has(str(k).left(9)): seen[str(k).left(9)] = 1; print("LITE ", str(k).left(20), " ", n_of(Lite._c[k]))
	get_tree().quit()
