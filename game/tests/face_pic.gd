extends Node
## A few faces, plain and moving, without a town. --script=face_pic --out=
var main: Node
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void: go.call_deferred()
func go() -> void:
	await get_tree().create_timer(0.4).timeout; var vp := SubViewport.new(); vp.size = Vector2i(1500, 900); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); get_viewport().disable_3d = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.5, 0.6, 0); vp.add_child(l); var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 1.0; c.position = Vector3(0, 1.36, 3); vp.add_child(c)
	var kinds := ["man_shirt", "woman_sari", "man_veshti"]; var t0 := 0
	for row in 3:
		for k in 6:
			var r := CharacterRig.make(kinds[row], {"seed": 3}); vp.add_child(r); r.mesh.visible = false; r.set_process(false); var hy: float = People._eyes[kinds[row] + str(r.tints.who.f)].y; r.position = Vector3((k - 2.5) * 0.27, 1.36 + (1 - row) * 0.31 - hy, 0)
			t0 = Time.get_ticks_usec(); var f := Face.on(r); if k == 0: print("made in ", (Time.get_ticks_usec() - t0) / 1000.0, " ms, lips at ", Face.line(r.head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], AABB(Vector3(-0.045, hy - 0.012, 0.08), Vector3(0.09, 0.024, 0.02))), " eye ", hy)
			if f: f.set_process(false); if k > 0: r.head.set_blend_shape_value(k - 1, 1.0)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png(arg("out", "user://") + "/faces.png"); print("view faces"); get_tree().quit()
