extends Node3D
## The hero and the townspeople in an empty room, for pictures: godot --path game res://tests/studio_people.tscn -- --out=DIR --tag=x --show=heads|...
var P: Player
func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0); var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.45, 0.50, 0.55); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.6, 0.65, 0.75); v.ambient_light_energy = 0.6; v.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment = v; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.45, 0.6, 0); s.light_energy = 1.15; add_child(s); GameState.reset(); P = Player.new(); P.process_mode = Node.PROCESS_MODE_DISABLED; await call(arg("show", "heads")); get_tree().quit()
func _hero(at: Vector3, yaw: float, act := "") -> CharacterRig:
	var old := P.rig; P.rig = null; P.look = ""; Goods.dress(P); var r := P.rig
	if P._parcel and P._parcel.get_parent(): P._parcel.get_parent().remove_child(P._parcel)
	P.remove_child(r); P.rig = null; if old: pass
	add_child(r); r.position = at; r.rotation.y = yaw; r.act = act; for k in 14: r.animate(1 / 30.0)
	if r.lite: r.lite.hide()
	r.until(0.0); return r
func _snap(w: float, h: float, y: float, name_: String) -> void:
	var c := Camera3D.new(); add_child(c); c.fov = 10; c.current = true; var hgt := maxf(h, w * 9.0 / 16.0); var d := hgt / 2 / tan(deg_to_rad(5)); c.look_at_from_position(Vector3(0, y + d * 0.03, d), Vector3(0, y, 0))
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ppl_%s.png" % [arg("out"), name_]); print("view ", name_)
	for o in get_children(): if o is CharacterRig: remove_child(o); o.queue_free()
const MODELS := [0, 1, 6, 7, 8, 5]
func heads() -> void:      # every model of the hero with cap and glasses, front and side
	var list := arg("list", "cap_red+aviator").split(",")
	for set_ in list:
		GameState.worn = {}; for id in set_.split("+"): if id != "": GameState.worn[Goods.info(id).slot] = id
		for j in 2:
			for i in 6: GameState.outfit = MODELS[i]; if arg("cuts") != "": GameState.more["cut"] = Wardrobe.CUTS.keys()[i]
			for i in 6: GameState.outfit = MODELS[i]; GameState.more["cut"] = Wardrobe.CUTS.keys()[i] if arg("cuts") != "" else ""; _hero(Vector3((i - 2.5) * 0.36, 0, 0), [0.0, 1.571][j])
			await _snap(2.1, 0.5, 1.66, "heads_%s_%s%s" % [set_.replace("+", "_"), ["front", "side"][j], arg("cuts")])
func bodies() -> void:
	for i in 6: GameState.outfit = MODELS[i]; for j in 2: _hero(Vector3((i - 2.5) * 0.85 + j * 0.0, -j * 2.0, 0), [0.35, 2.2][j])
	await _snap(5.2, 4.1, -0.08, "bodies")
func outfits() -> void:
	var a := int(arg("from", "14")); var n := int(arg("n", "12")); for i in n:
		GameState.outfit = a + i; if GameState.outfit < Goods.OUTFITS.size(): _hero(Vector3((i % 6 - 2.5) * 0.85, -(i / 6) * 2.0, 0), 0.3 if arg("back") == "" else 2.9)
	await _snap(5.2, 4.1, -0.08, "outfits%d%s" % [a, arg("back")])

## Blows, throws, dances: --show=moves --list=jab:0.38+heavy:0.13+...  a name with a number is a moment, a name alone runs for a second
func moves() -> void:
	GameState.outfit = int(arg("outfit", "15")); var L := arg("list", "").split("+"); var i := 0
	for q in L:
		var n := q.get_slice(":", 0); var u := float(q.get_slice(":", 1)) if ":" in q else -1.0; var r := _hero(Vector3((i % 7 - 3) * 1.05, -2.3 * (i / 7), 0), float(arg("yaw", "0.7"))); i += 1
		if n in ["jab", "hook", "upper", "heavy", "swing", "knee"]:
			if n == "swing": r.hold(arg("club", "bat"))
			r.stance = 1.0; for z in 12: r.animate(1 / 30.0)
			r.punch("L" if n in ["jab", "hook"] else "R", n); r._punch = u; r.animate(0.0001)
		elif n in ["stagger", "doubled", "reel", "throw", "shove"]: r.play(n); r._mv_t = u; r.animate(0.0001)
		elif n == "wind": r.stance = 1.0; r.wind = u; r.animate(0.0001)
		else: r.act = n; r._t = maxf(u, 0.0); for k in 20: r.animate(1 / 60.0)
	await _snap(float(arg("wide", "7.6")), 0.2 if arg("wide", "") != "" else 4.3, float(arg("y", "1.2")) if arg("wide", "") != "" else -0.15, "moves_" + arg("name", "a"))

## --show=folk --list=muslim,burqa;christian;...   --kind=woman_salwar
func folk() -> void:
	var L := arg("list").split(";"); var i := 0
	for q in L:
		var k := q.get_slice("@", 0); var f := PackedStringArray(q.get_slice("@", 1).split(",")); var ld := q.get_slice("@", 2) if q.count("@") > 1 else ""; var t := People.wear(k, 100 + i * 37 + int(arg("seed", "0")), -1, {"folk": f}); var r := CharacterRig.make(k, t); add_child(r); r.position = Vector3((i % 7 - 3) * 1.0, 0, -2.3 * (i / 7)); r.rotation.y = float(arg("yaw", "0.4")); if ld != "": Folk.give(r, ld)
		r.lite.hide(); r.until(0.0); for m in r.find_children("*", "MeshInstance3D", true, false): if m != r.lite: m.visibility_range_end = 0.0
		if arg("walk") != "": r.speed = 1.2
		for z in 30: r.animate(1 / 30.0)
		if arg("lite") != "": r.lite.show(); r.lite.visibility_range_begin = 0; r.until(0.01)
		i += 1
	await _snap(float(arg("wide", "7.2")), 0.2, float(arg("y", "0.95")), "folk_" + arg("name", "a"))
