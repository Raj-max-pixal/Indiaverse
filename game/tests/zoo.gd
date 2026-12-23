extends Node3D
## Pictures of the animals: godot --path game res://tests/zoo.tscn -- --out=DIR
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0); var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.62, 0.66, 0.70); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.7, 0.75, 0.85); v.ambient_light_energy = 0.6; v.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment = v; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.7, 0); s.light_energy = 1.8; s.shadow_enabled = true; add_child(s); var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(30, 30); g.mesh = p; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.45, 0.40, 0.34); p.material = m; add_child(g)
	var L := [["dog", 0, "", 0.0], ["dog", 0, "sit", 0.0], ["dog", 2, "", 3.8], ["dog", 3, "lie", 0.0], ["cat", 0, "", 0.0], ["cat", 1, "sit", 0.0], ["goat", 0, "", 0.0], ["goat", 1, "graze", 0.0], ["cow", 0, "", 0.9], ["parrot", 0, "", 0.0], ["parrot", 0, "fly", 3.0]]
	var X := [-2.6, -1.9, -1.1, -0.2, 0.5, 0.95, 1.6, 2.4, 3.9, 0.2, 0.75]; var Y := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0.9, 1.0]
	for i in L.size():
		var a := Animal.make(L[i][0], L[i][1]); add_child(a); a.position = Vector3(X[i], Y[i], 0); a.rotation.y = 0.9 if i % 2 == 0 else 1.35; a.act = L[i][2]; a.speed = L[i][3]; for k in 40 + i * 3: a.animate(1 / 30.0)
	var c := Camera3D.new(); add_child(c); c.fov = 28; c.current = true
	for q in [["zoo_all", Vector3(0.7, 1.3, 8.5), Vector3(0.7, 0.6, 0)], ["zoo_dog", Vector3(-1.7, 0.75, 2.9), Vector3(-1.7, 0.35, 0)], ["zoo_cat", Vector3(0.65, 0.85, 2.6), Vector3(0.62, 0.55, 0)], ["zoo_cow", Vector3(3.6, 1.3, 5.2), Vector3(3.0, 0.8, 0)]]:
		c.look_at_from_position(q[1], q[2]); for i in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0].get_slice("=", 1), q[0]])
	get_tree().quit()
