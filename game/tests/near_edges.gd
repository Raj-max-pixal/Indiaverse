extends Node
## Prints streets round a point: -- --script=near_edges --at=place,x,z,r
var main: Node
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--at="): continue
		var q := a.get_slice("=", 1).split(","); var P := Place.load_place(q[0]); var c := Vector2(float(q[1]), float(q[2]))
		for e in P.elen.size():
			var o := P.ei[e * 8 + 2]; var n := P.ei[e * 8 + 3]; var hit := false; for i in range(o, o + n - 1): if Geometry2D.get_closest_point_to_segment(c, Vector2(P.ep[i].x, P.ep[i].z), Vector2(P.ep[i + 1].x, P.ep[i + 1].z)).distance_to(c) < float(q[3]): hit = true
			if hit: printerr(e, " class ", P.ecls(e), " w ", P.ewidth(e), " bridge ", P.ebridge(e), " ", range(o, o + n).map(func(i): return "%.0f,%.0f y%.1f g%.1f" % [P.ep[i].x, P.ep[i].z, P.ep[i].y, P.height(P.ep[i].x, P.ep[i].z)]))
	get_tree().quit()
