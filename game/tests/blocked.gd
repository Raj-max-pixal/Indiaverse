extends SceneTree
## What stands in a street:  godot --headless --path game -s tests/blocked.gd   (edit nothing, pass --at=place,x,z)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var q := a.trim_prefix("--at=").split(","); var P := Place.load_place(q[0]); var p := Vector3(float(q[1]), 0, float(q[2])); var n := P.nearest(p, 9, 1); print(q[0], " street ", n, " class ", P.ecls(n[0]), " width ", P.ewidth(n[0]), " bridge ", P.ebridge(n[0]), " len ", P.elen[n[0]], " low ", P.low.size(), " corners in 4 m ", P.corners_near(P.chunk_of(p), Vector2(p.x, p.z), 4.0))
			var L: float = P.elen[n[0]]; var prof := ""; for s in range(int(maxf(0, n[1] - 16)), int(minf(L, n[1] + 16)), 2): var w: Vector3 = P.along(n[0], s)[0]; prof += "%.1f/%.1f " % [w.y, P.height(w.x, w.z)]
			print("  along: ", prof)
	quit()
