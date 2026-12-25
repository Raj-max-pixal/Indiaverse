class_name Air extends Node3D
## What floats in the air of a street: dust in the sunlight and now and then a leaf that comes down. Few, small, and only around the camera.
var main: Node
var _dust: CPUParticles3D
var _leaf: CPUParticles3D
var _t := 0.0
func _make(n: int, life: float, sz: Vector2, m: StandardMaterial3D) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; var q := QuadMesh.new(); q.size = sz; q.material = m; p.mesh = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.emitting = false; add_child(p); return p
func _ready() -> void:
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 32; g.height = 32; var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); g.gradient = gr
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = g; m.albedo_color = Color(1.0, 0.86, 0.62, 0.42); m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 0.5; m.distance_fade_max_distance = 1.4
	_dust = _make(70, 7.0, Vector2(0.018, 0.018), m); _dust.emission_box_extents = Vector3(7, 2.4, 7); _dust.direction = Vector3(1, 0.1, 0.4); _dust.spread = 60; _dust.gravity = Vector3(0, -0.01, 0); _dust.initial_velocity_min = 0.05; _dust.initial_velocity_max = 0.28; _dust.scale_amount_min = 0.5; _dust.scale_amount_max = 1.6
	var l := StandardMaterial3D.new(); l.albedo_color = Color(0.52, 0.42, 0.12); l.cull_mode = BaseMaterial3D.CULL_DISABLED; l.roughness = 0.9
	_leaf = _make(7, 7.5, Vector2(0.035, 0.075), l); _leaf.emission_box_extents = Vector3(2.6, 0.5, 2.6); _leaf.direction = Vector3(1, -0.3, 0.3); _leaf.spread = 50; _leaf.gravity = Vector3(0.05, -0.16, 0.03); _leaf.initial_velocity_min = 0.1; _leaf.initial_velocity_max = 0.5; _leaf.angular_velocity_min = -160; _leaf.angular_velocity_max = 160; _leaf.particle_flag_rotate_y = true; _leaf.damping_min = 0.1; _leaf.damping_max = 0.2
func _process(dt: float) -> void:
	_t -= dt; if _t > 0: return
	_t = 0.4; var cam := get_viewport().get_camera_3d(); var out: bool = main.state == main.PLAY and World.P != null and cam != null and main.life.room == null and not main.player.air and cam.global_position.y < World.ground(cam.global_position) + 9.0
	var sun_: bool = out and World.night < 0.5 and Weather.rain < 0.15; _dust.emitting = sun_ and Settings.v.shadows > 0; if not out: _leaf.emitting = false; return
	_dust.global_position = cam.global_position - cam.global_basis.z * 5.0; (_dust.mesh.material as StandardMaterial3D).albedo_color.a = 0.42 * (1.0 - World.night)
	# the nearest tree on the way lets its leaves fall
	var P := World.P; var p := cam.global_position; var c := P.chunk_of(p); var best := 24.0; var at := Vector3.INF; if P.has_chunk(c) and P.ix.has("tree"): var q := P.span("tree", c); for i in range(q.x, q.x + q.y): var o := i * 5; if P.trees[o + 4] > 0 and not int(P.trees[o + 3]) in [2, 6]: var t := Vector3(P.trees[o], P.trees[o + 1], P.trees[o + 2]); var d := Vector2(t.x - p.x, t.z - p.z).length(); if d < best: best = d; at = t
	_leaf.emitting = at != Vector3.INF and Weather.rain < 0.4; if at != Vector3.INF: _leaf.global_position = at + Vector3(0, 4.2, 0)
