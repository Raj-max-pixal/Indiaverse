extends Node3D
## Portraits of the people: godot --path game res://tests/people.tscn -- --out=DIR
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0); var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.62, 0.66, 0.70); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.6, 0.65, 0.75); v.ambient_light_energy = 0.7; v.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment = v; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.6, 0); s.light_energy = 1.8; s.shadow_enabled = true; add_child(s); var kinds: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--kinds=")).map(func(a): return a.get_slice("=", 1)); var L: Array = Array((kinds[0] if kinds.size() > 0 else "man_formal,man_shirt,man_tee,woman_sari,woman_kurta").split(","))
	for i in L.size():
		var r := CharacterRig.make(L[i]); add_child(r); r.position.x = (i - (L.size() - 1) / 2.0) * 0.62; if i == 0: r.wear_cap()
		for k in 30: r.animate(1 / 30.0)
	var c := Camera3D.new(); add_child(c); c.fov = 24; c.current = true
	for q in [["people_face", Vector3(0.0, 1.62, 3.6), Vector3(0, 1.50, 0)], ["people_side", Vector3(-3.2, 1.75, 1.8), Vector3(-0.6, 1.6, 0)], ["people_all", Vector3(0, 1.4, 6.0), Vector3(0, 0.92, 0)]]:
		c.look_at_from_position(q[1], q[2]); for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0].get_slice("=", 1), q[0]])
	get_tree().quit()
