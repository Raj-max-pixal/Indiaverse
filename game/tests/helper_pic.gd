extends Node
## Pictures of the helper: its window with answers in three languages, the card, the pause menu, the phone. --out= --tag=
var main: Node
var out := "user://"
var tag := ""
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; go.call_deferred()
func go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--tag="): tag = a.substr(6)
	Settings.use_preset("LOW"); Settings.v.show_fps = false; Settings.v.opening = false; Settings.v.dive = false; flat(true); while main.state != 0: await get_tree().process_frame
	main.new_game(); while main.state != 2: await get_tree().process_frame
	GameState.more["helper"] = 2; await get_tree().create_timer(2.0).timeout; var U: HelperUi = main.helper.ui
	if tag == "one": U.open(); U.send("எனக்கு பசிக்குது"); await snap("hungry"); get_tree().quit(); return
	U.open(); await snap("open"); U.send("where is the petrol bunk?"); await snap("bunk"); U.send("ippo enna pannanum"); await snap("now"); U.send("போலீஸ் கிட்ட இருந்து எப்படி தப்பிக்கிறது"); await snap("police"); U.send("who built the pyramids"); await snap("unknown"); U.send("how do I earn money"); await snap("money"); U.send("எனக்கு பசிக்குது"); await snap("hungry"); U.close()
	U.offer("o_first", "", 14.0); await snap("card"); U.offer("o_move", "stuck", 10.0); await snap("card2"); U.card.hide(); main.phone.open(); await snap("phone"); main.phone.close(); main.pause(); await snap("pause"); main.menu.open("controls"); await snap("controls"); main.menu.tab = "Life"; main.menu.open("settings"); await snap("settings"); main.menu.open("keys"); await snap("keys"); main.menu.open("pause"); main.resume()
	Touch.on = true; U.open(); U.send("how do I get into a car"); await snap("touch"); U.close(); await snap("touch2"); get_tree().quit()
func snap(n: String) -> void:
	flat(not n in ["bunk", "card"]); await get_tree().create_timer(0.8).timeout; for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/helper%s_%s.png" % [out, tag, n]); print("PIC ", n)
func flat(yes: bool) -> void: main.menu.set_process(not yes); get_viewport().disable_3d = yes
