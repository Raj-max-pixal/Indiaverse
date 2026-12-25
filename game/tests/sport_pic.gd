extends Node
## Pictures of the small games without a town, quick to look at. --script=sport_pic --out=
var main: Node
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func w(t: float) -> void: await get_tree().create_timer(t).timeout
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [arg("out", "user://"), n]); print("view " + n)
func _ready() -> void: go.call_deferred()
func go() -> void:
	get_viewport().disable_3d = true; await w(0.5); var S: Sport = main.sport
	for k in ["chess", "pool", "carrom", "bowling", "archery", "badminton", "tabletennis", "volleyball"]:
		S.begin(k, "Selvam", 0.6, func(_r: float): pass); S.set_process(false); var i := {"m": Vector2(620, 260), "down": false, "hit": false, "up": false, "x": 0.0, "y": 0.0, "jump": false}
		if k == "chess": S.g.go([52, 36]); S.g.white = true; S.g.pick = 62; S.g.may = S.g.legal(true).filter(func(m): return m[0] == 62)
		if k in ["badminton", "tabletennis", "volleyball"]: S.g.serve = 1; for n in 60: S.advance(0.02, i)
		else: S.advance(0.02, i)
		await w(0.3); await _snap("sp_" + k); S.quit()
	get_tree().quit()
