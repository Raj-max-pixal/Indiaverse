extends Node
## Pictures of the night's work. --part= --out=
var main: Node
var out := "user://"
func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; go.call_deferred()
func shot(n: String) -> void: await get_tree().create_timer(0.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/n_%s.png" % [out, n]); print("view ", n)
func go() -> void:
	var part := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = a.substr(7)
	while main.state != 0: await get_tree().process_frame
	await call("p_" + part); get_tree().quit()
func p_menu() -> void:
	GameState.reset(); main.new_game(); while main.state != 2: await get_tree().process_frame
	main.pause(); await shot("pause"); main.menu.open("main"); await shot("main")
