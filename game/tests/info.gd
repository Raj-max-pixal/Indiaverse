extends Node
## Prints the facilities of a place: --script=info --place=ID,ID
func _ready() -> void:
	var ids := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--place="): ids = a.substr(8)
	for id in ids.split(","):
		var p := Place.load_place(id); var k := {}
		for f in p.head.get("facilities", []): k[f.t] = k.get(f.t, 0) + 1
		print(id, " spawn ", p.head.spawn, " R ", p.R, " sea ", p.sea, " ", k, "\n  sights ", p.head.landmarks.map(func(l): return [l.name, l.type, int(l.p[0]), int(l.p[2])]))
	get_tree().quit()
