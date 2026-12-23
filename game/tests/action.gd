extends Node
## Pictures of a kick and of a fall: --script=action --out=DIR
var main: Node
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; go.call_deferred()
func shot(n: String) -> void:
	get_tree().paused = true; get_viewport().disable_3d = false; for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(arg("out", "user://") + "/act_" + n + ".png"); get_viewport().disable_3d = true; get_tree().paused = false
func go() -> void:
	Settings.use_preset(arg("preset", "LOW")); Settings.v.npcs = 0; Settings.v.traffic = 0; Settings.v.adaptive = false; GameState.reset(); GameState.mission = 99; GameState.place = "chennai"; GameState.hour = 9.5; get_viewport().disable_3d = true; main._enter()
	while main.state != 2 or World.P.id != "chennai": await get_tree().process_frame
	var P: Player = main.player; P.teleport(Vector3(-297, 10.6, 316), 1.57); while main.world.pending() > 0: await get_tree().process_frame
	main.hud.visible = false; P.teleport(Vector3(-297, World.P.height(-297, 316) + 0.2, 316), 1.57); for i in 30: await get_tree().physics_frame
	var f := Vector3(sin(P.heading), 0, cos(P.heading)); var b: Brain = main.traffic.residents[3]; var n := Npc.make(b); n.mgr = main.traffic; n.player = P; main.traffic.add_child(n); n.global_position = P.global_position + f * 1.1; n.state = "act"; n.action = "stand"; n._t = 99; b.health = 100
	main.cam.yaw = P.heading + PI / 2 + 0.3; main.cam.pitch = -0.12; main.cam.snap(); for i in 10: await get_tree().physics_frame
	P.rig.kick(); P._kick_hit = false; P._stance = 0.0; for i in 12: await get_tree().physics_frame
	P._boot(); await get_tree().physics_frame; await shot("kick"); for i in 10: await get_tree().physics_frame
	await shot("fall"); for i in 70: await get_tree().physics_frame
	await shot("down"); get_tree().quit()
