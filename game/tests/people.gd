extends Node3D
## Pictures of the people: godot --path game res://tests/people.tscn -- --out=DIR --tag=x --show=faces|hair|beards|clothes|crowd [--kind=man_tee] [--sides] [--list=a,b]
func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d
func show_face() -> bool: return arg("show", "faces") in ["faces", "hair", "beards"]
func _ready() -> void:
	RenderingServer.global_shader_parameter_set("night", 0.0); var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(0.45, 0.50, 0.55); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.6, 0.65, 0.75); v.ambient_light_energy = 0.55; v.tonemap_mode = Environment.TONE_MAPPER_AGX; e.environment = v; add_child(e)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.35, -0.5 if arg("light") == "" else 0.5, 0); s.light_energy = 1.15; s.shadow_enabled = not show_face(); add_child(s); var kind := arg("kind", "man_tee"); var show := arg("show", "faces"); var L := []; var f := People.fem(kind)
	var one := func(k: String, w: Dictionary, n := 5): var t := People.wear(k, n, 30 if not "old" in arg("x") else 65); t.who.merge(w, true); L.append([k, t])
	match show:
		"faces": for i in People.FACES: one.call(kind, {"f": i, "m": "", "h": "ponytail01" if f else "short04", "fl": false, "g": 0, "p": ("f%d" if f else "m%d") % (i % 5), "t": 1 + i % 5, "w": [1, 1, 0, 1, 1]}, 5 + i)
		"hair": for h in arg("list", "ponytail01,braid01,long01,bob01,bob02,bun,plait,veil" if f else "short01,short02,short03,short04,afro01,horseshoe,turban,topi,long01").split(","): one.call(kind, {"h": h, "f": 1, "m": "", "fl": arg("flowers") != "", "g": 0, "hc": Color(0.86, 0.30, 0.10) if h == "turban" else (Color(0.95, 0.94, 0.90) if h == "topi" else Color.TRANSPARENT), "p": "f0" if f else ("mb" if h == "horseshoe" else "m0")})
		"beards": for m in arg("list", "dot,small,big,sindoor,kajal,lips,sandal" if f else "shadow,stubble,moustache,pencil,handlebar,goatee,short,strap,full,full_g").split(","): one.call(kind, {"m": m, "f": 0, "g": 0, "p": "f1" if f else "m1", "t": 3})
		"clothes": for i in 8: L.append([kind, People.wear(kind, 100 + i * 7 + int(arg("seed", "0")))])
		"crowd": for i in 24: var b := Brain.make(int(arg("seed", "7000")) + i * 131, arg("state", "Tamil Nadu")); L.append([b.look, People.dress(b, L.map(func(q): return q[1]))])
		_: for k in arg("list", ",".join(People.KINDS)).split(","): one.call(k, {})
	var sides := [0.0, 0.8, 1.571, 3.14159] if "--sides" in OS.get_cmdline_user_args() else [0.35]; var half := maxi(1, ceili(L.size() / 2.0)) if sides.size() == 1 else L.size(); var c := Camera3D.new(); add_child(c); c.fov = 12; c.current = true; var face := show in ["faces", "hair", "beards"]; var gap := float(arg("gap", "0.30")) if face else 0.85
	if show == "crowd": half = 12
	var rows_ := sides.size() if sides.size() > 1 else ceili(L.size() / float(half))
	for i in L.size():
		for j in sides.size():
			var r := CharacterRig.make(L[i][0], L[i][1].duplicate()); add_child(r); var row: int = j if sides.size() > 1 else i / half; r.position = Vector3((i % half - (half - 1) / 2.0) * gap, -row * (gap * 1.05 if face else 2.0), 0); r.rotation.y = sides[j] * (1 if sides.size() > 1 else (0 if show != "faces" else 1)); r.lite.hide(); r.until(0.0); if arg("walk") != "": r.speed = 1.4
			for k in 12: r.animate(1 / 30.0)
			if face:       # only the heads, so that the rows do not cover each other
				if rows_ > 1: r.mesh.hide()
	var rows := sides.size() if sides.size() > 1 else ceili(L.size() / float(half)); var y0 := float(arg("y", "1.62")) if face else 0.92; var pitch := gap * 1.05 if face else 2.0; var mid := y0 - (rows - 1) * pitch / 2; var hgt := maxf(rows * pitch, half * gap * 9.0 / 16.0) * 1.03; var d := hgt / 2 / tan(deg_to_rad(6)); c.look_at_from_position(Vector3(0, mid + d * 0.03, d), Vector3(0, mid, 0))
	if face: v.background_color = Color(0.45, 0.50, 0.55)
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/people_%s.png" % [arg("out"), arg("tag", show)]); get_tree().quit()
