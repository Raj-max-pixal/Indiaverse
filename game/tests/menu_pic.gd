extends Node
## Pictures of the start menu and the Premium page, and a check of the switch. --out=
var main: Node
func _ready() -> void: go.call_deferred()
func go() -> void:
	var out := "user://"; for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	while main.state != 0: await get_tree().process_frame
	for p in ["main", "premium"]:
		main.menu.open(p); await get_tree().create_timer(0.6).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/menu_%s.png" % [out, p])
	print("CARD ", [Settings.card("NVIDIA GeForce RTX 3050"), Settings.card("AMD Radeon(TM) Graphics"), Settings.card("AMD Radeon RX 6600"), Settings.card("Intel(R) Iris(R) Xe Graphics"), Settings.card("llvmpipe")], " premium ", Settings.premium())
	get_tree().quit()
