extends Node
## Height above the starting point that can be walked to in each place. --script=relief --place=a,b
var main: Node
func _ready() -> void: go.call_deferred()
func go() -> void:
	var ids := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--place="): ids = a.substr(8)
	for id in ids.split(","):
		var P := Place.load_place(id); if P == null: print("REL none ", id); continue
		World.P = P; var a: Vector3 = main.spawn_point(); var d := {}
		for r: float in [150, 300, 600, 900.0]:
			var hi := -INF; for k in 72: var x := a.x + cos(k * TAU / 72) * r; var z := a.z + sin(k * TAU / 72) * r; if maxf(absf(x), absf(z)) < P.R - 25: hi = maxf(hi, P.height(x, z))
			d[r] = snappedf(hi - P.height(a.x, a.z), 0.1)
		print("REL ", id, " R ", P.R, " ", d)
	get_tree().quit()
