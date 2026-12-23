extends Node
## Runs the test robot from the command line: -- --script=robot --places=a,b
var main: Node
func arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + n + "="): return a.get_slice("=", 1)
	return d
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Settings.use_preset("LOW"); Settings.v.traffic = 14; while main.state != 0: await get_tree().process_frame
	main.new_game(arg("places").get_slice(",", 0)); while main.state != 2: await get_tree().process_frame
	var r := Playtester.new(); r.main = main; main.add_child(r); await r.start(Array(arg("places").split(","))); printerr(r.text()); get_tree().quit(1 if r.bugs.size() > 0 else 0)
