extends Node
## How often are people inside a building outline, and do they jump? Run: --script=walls --part=<place>
var main: Node
var _was := {}
func _ready() -> void: _go.call_deferred()
func _go() -> void:
	main = get_parent(); await get_tree().create_timer(0.5).timeout; var id := "chennai"; for q in OS.get_cmdline_user_args(): if q.begins_with("--part="): id = q.get_slice("=", 1)
	main.new_game("chennai"); while main.state != 2: await get_tree().process_frame
	if World.P.id != id: main.travel(id); while main.state != 2: await get_tree().process_frame
	Settings.v.npcs = 40; var T: Traffic = main.traffic; var seen := 0; var bad := 0; var jumps := 0; var who := {}; var stuck := {}; var still := 0; var states := {}
	for h in [9.0, 13.0, 18.0]:
		GameState.hour = h; main.traffic.clear(); main.traffic.fresh = 1.5; _was.clear()
		for i in 60 * 16:
			await get_tree().physics_frame
			for n in T.people:
				if not is_instance_valid(n) or n.dead: continue
				var p: Vector3 = n.global_position; var k: int = n.get_instance_id()
				if _was.has(k) and Vector2(p.x - _was[k].x, p.z - _was[k].z).length() > 1.6 and n.visible and p.distance_to(main.player.global_position) < 90: jumps += 1; states["jump " + n.state] = states.get("jump " + n.state, 0) + 1
				_was[k] = p
				if i % 15 or i < 120: continue
				seen += 1; if Nav.at(World.P, p) >= 0 and not (n.action in ["sell", "serve"]) and not (n.state == "commute" and n.legs.is_empty()): bad += 1; who[k] = 1; var s: String = "%s/%s" % [n.state, n.action]; states[s] = states.get(s, 0) + 1
	var pc := 100.0 * bad / maxi(seen, 1); var top := states.keys(); top.sort_custom(func(a, b): return states[a] > states[b])
	print("WALLS %s: seen %d, inside %d (%.2f%%), people %d, jumps %d, gave up %d, went in %d  %s" % [World.P.id, seen, bad, pc, who.size(), jumps, main.traffic.stats.get("gave_up", 0), main.traffic.stats.get("at_work", 0), top.slice(0, 9).map(func(q): return "%s %d" % [q, states[q]])])
	print("RESULT " + ("PASS" if pc < 0.3 and jumps == 0 else "FAIL")); get_tree().quit()
