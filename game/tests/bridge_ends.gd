extends Node
## Measures steps between bridge decks and the ground they join. -- --script=bridge_ends
var main: Node
func _ready() -> void:
	for id in Array(OS.get_environment("ONLY").split(",")) if OS.get_environment("ONLY") != "" else Place.index().keys():
		var P := Place.load_place(id); var n := 0; var big := 0; var worst := 0.0; var w_at := Vector3.ZERO; var over := 0; var deck_low := 0; var ends := 0
		for e in P.elen.size():
			if not P.ebridge(e) or P.ecls(e) > 11: continue
			n += 1
			for k in 2:
				var nd := P.enode(e, k); var land := false; for q in P.nodes[nd]: if not P.ebridge(q / 2) and P.ecls(q / 2) <= 11: land = true
				if not land: continue
				var p: Vector3 = P.along(e, 0 if k == 0 else P.elen[e])[0]; var d := p.y - P.height(p.x, p.z); ends += 1; if absf(d) > 0.3: big += 1
				if absf(d) > absf(worst): worst = d; w_at = p
			for i in range(0, int(P.elen[e]), 4):
				var p: Vector3 = P.along(e, i)[0]
				if P.height(p.x, p.z) > p.y + 0.15: over += 1; break
		var sunk := 0; for e in P.elen.size(): if not P.ebridge(e) and P.ecls(e) <= 8 and P.ecls(e) > 0: for i in range(P.ei[e * 8 + 2], P.ei[e * 8 + 2] + P.ei[e * 8 + 3]): if P.ep[i].y - P.height(P.ep[i].x, P.ep[i].z) > 0.5: sunk += 1
		printerr("lifted %d, still sunk %d" % [P.lifted, sunk]); printerr("%-22s bridges %4d ends %4d steps>0.3m %3d worst %.1f at %.0f,%.0f  ground above deck %d" % [id, n, ends, big, worst, w_at.x, w_at.z, over])
	get_tree().quit()
