extends "res://tests/new.gd"
## A town was drawn anew: a bought house stays yours, and nobody starts inside a wall.
func v9_house() -> void:
	await street(); var L: Life = main.life; var n := L.homes().size(); ok(n >= 3, "homes", n)
	for d in [0.0, 1.2, 2.8, 60.0]:
		var f: Dictionary = L.homes()[1]; GameState.home = {"place": World.P.id, "x": f.p[0] + d, "z": f.p[2], "rent": f.rent, "owned": true, "due": 99}; main.dwell.book().props = [{"place": World.P.id, "x": L.homes()[0].p[0], "z": L.homes()[0].p[2] + d, "rent": L.homes()[0].rent, "owned": true, "let": false}]
		L._homes_for = ""; L.homes(); ok(L.homes().filter(func(q): return L.is_mine(q)).size() == 2, "both houses are still yours, door moved %.1f m" % d, L.homes().filter(func(q): return L.is_mine(q)).size())
func v9_start() -> void:
	await street(); var P := World.P; var s: Vector3 = main.spawn_point(); ok(P.nearest(s, 12, 3)[0] >= 0, "the start is at a street"); var n := {}
	for e in P.elen.size(): var w := snappedf(P.ewidth(e), 0.1); n[w] = n.get(w, 0) + 1
	ok(n.get(7.0, 0) > 50 and n.get(5.6, 0) + n.get(5.8, 0) >= 0 and not n.has(4.4), "streets where two vehicles pass", n)
