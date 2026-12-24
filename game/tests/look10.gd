extends "res://tests/look9.gd"
## Pictures of the 0.9.1 fixes: --show=home|shop
func s_home(_l: PackedStringArray) -> void:
	var h: Dictionary = main.life.homes()[0]; GameState.home = {"place": World.P.id, "x": h.p[0], "z": h.p[2], "rent": 100, "owned": true, "due": 9}
	for i in 3:
		var f: Dictionary = main.life.homes()[i]; var s := Arrive.street(World.P, Life.at(f), f); P.teleport(s[0], s[1]); main.hud.show(); main.cam.cam.current = true; await secs(3.0); await snap("home%d" % i)
	var a := World.P.nearest(Life.at(h), 8, 4); var q := World.P.along(a[0], maxf(1.0, a[1] - 22.0)); var d: Vector3 = Life.at(h) - q[0]; P.teleport(q[0] + Vector3.UP * 0.3, atan2(d.x, d.z)); await secs(3.0); await snap("home_far")
func s_shop(L: PackedStringArray) -> void:
	for t in L: var f: Dictionary = main.life.nearest(t, P.global_position); var s := Arrive.street(World.P, Life.at(f), f); P.teleport(s[0], s[1]); main.hud.show(); main.cam.cam.current = true; await secs(3.0); await snap("shop_" + t)
