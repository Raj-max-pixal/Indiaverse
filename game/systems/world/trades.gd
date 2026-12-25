class_name Trades extends Civic
## Who works on the footpath: newspaper stand, cobbler, tailor, ironing cart with a steam iron, barber under a tree, repair table, instant photographer, musicians, flower seller at the temple.
## Buyers walk up, bargain, wait while the goods are packed, and carry them home. A queue stands at the medical shop, a loudspeaker tells the news, somebody washes his car.
const PAPERS := [["Kaalai Murasu", 6], ["The Coast Herald", 8], ["Vidiyal", 5], ["City Lantern", 7], ["Sports Sunday", 12]]      # all invented
const DEAL := {
	"news": [["One Vidiyal, please.", "Five rupees. Keep the change ready, sir."], ["Is the exam result in today's paper?", "Page four, small letters.", "Give me two."], ["How much is that old magazine?", "Twenty.", "It is from last year! Ten.", "Fifteen, and you read it to me."]],
	"cobbler": [["The strap has gone.", "Sit two minutes. Thirty rupees.", "Thirty for one stitch? Twenty.", "Twenty-five, and I polish the other one."], ["Can this sole be saved?", "I have saved worse. Come back? No, stand here."]],
	"iron": [["Six shirts by evening.", "Eight rupees one shirt.", "I bring them every week. Seven.", "Seven, for you. Mind the hot one."], ["My sari for the wedding, slowly please.", "This is steam, sister. Not one mark."]],
	"tailoring": [["Shorten these trousers, two fingers.", "Forty rupees.", "Thirty, everybody asks thirty.", "Everybody comes back to me. Thirty-five."], ["The zip is stuck again.", "New zip, or a prayer. Zip is fifty."]],
	"repair": [["The mixer makes a noise but does not turn.", "Belt. Hundred and fifty with fitting.", "A new one costs only—", "A new one breaks in a year. One-twenty."], ["Phone fell in the rice.", "People put it in rice after water. You did it before."]],
	"temple": [["One arm of jasmine.", "Twenty-five.", "Yesterday it was twenty!", "Yesterday was not Friday. Take, twenty."], ["A garland and one coconut.", "Seventy together.", "Sixty, and God sees you.", "He sees the price of flowers too. Sixty-five."], ["Give me two lotus, white ones.", "Pink are fresher. There, wrapped in leaf."]]}
const CALL := {"news": "Paper! Today's paper!", "cobbler": "Shoes, bags, umbrellas repaired!", "iron": "Ironing, steam ironing!", "tailoring": "Stitching, altering, ten minutes!", "repair": "Radio, mixer, phone, all repaired!", "photo": "Photo in one minute! Family photo!", "barber": "Come, come, the chair is free!", "temple": "Malli! Jasmine for the goddess!", "music": ""}
const SPEAK := ["Attention please. Drinking water will be supplied tomorrow from six to eight.", "A brown bag was found at the bus stop. Come to the police booth and tell us what is inside.", "Polio drops for all small children this Sunday at the school.", "The ration shop is open today until six. Bring your card.", "Please do not park before the hospital gate. An ambulance has no time to look for you.", "Temple car festival: the south street is closed for vehicles after four.", "Dengue is about. Empty the pots and tyres behind your house.", "Keep the drain clean. It is not a dustbin, it is the way of the rain."]
var _songs: Array = []

func _extra() -> void:
	var D: Array = main.life.homes(); things = things.filter(func(t): return t.b.is_empty() or not D.any(func(h): var w := Life.front(h, 0.9); return Civic._in_box(t.b, w.x, w.z, 0.7)))      # houses you can own keep their door free
	var c: Vector3 = main.spawn_point(); var T: Array = []; var i := 1000
	for q in P.bi.size() / 6:      # small temples of the map: their front side, as the street builder sees it
		var o := q * 6; if P.bi[o + 3] != 5: continue
		var v0 := P.bi[o]; var n := P.bi[o + 1]; var f := -1; var fl := 0.0; for k in n: var L := P.bv[v0 + k].distance_to(P.bv[v0 + (k + 1) % n]) * (2 if P.be[v0 + k] & 2 else 1); if P.be[v0 + k] & 3 and L > fl: fl = L; f = k
		if f < 0: continue
		var a := P.bv[v0 + f]; var b := P.bv[v0 + (f + 1) % n]; var d := (b - a).normalized(); var nn := Vector3(-d.y, 0, d.x); var m := (a + b) / 2; var w := Vector3(m.x, 0, m.y) + nn * 1.2; if Nav.at(P, w) >= 0 or P.on_road(w, 0.0): continue
		w.y = P.height(w.x, w.z); T.append([w.distance_to(c), w, atan2(nn.x, nn.z)])
	T.sort_custom(func(a, b): return a[0] < b[0]); for t in T.slice(0, 14): things.append(_thing("temple", t[1], t[2], i, 110.0)); i += 1
	var ph: Array = P.head.facilities.filter(func(f): return f.t in ["pharmacy"]); if ph.size() < 2: ph.append_array(P.head.facilities.filter(func(f): return f.t == "hospital").slice(0, 2))
	for f in ph.slice(0, 8): var w := Life.front(f, 1.3); w.y = P.height(w.x, w.z); things.append(_thing("queue", w, f.yaw, i, 80.0)); i += 1
func _thing(k: String, p: Vector3, yaw: float, i: int, far: float) -> Dictionary: return {"kind": k, "p": p, "yaw": yaw, "n": null, "folk": [], "b": [], "seed": absi(hash("%s%s%d" % [P.id, k, i])), "t": 0.0, "far": far}
func arrive() -> void: super.arrive()
func _off_hours(k: String) -> bool:
	var h := GameState.hour; match k:
		"fit": return h < 5.4 or h > 9.5 and h < 17.0 or h > 20.0
		"wash": return h < 6.0 or h > 19.0
		"news": return h < 5.0 or h > 21.0
	return DayNight.dark()
func _drop(t: Dictionary) -> void: t.erase("cust"); super._drop(t)

# --- making them ------------------------------------------------------------------------------------------------------------
func _shade(c: Vector3, r: float, col: Color, h := 2.25) -> void:      # a big umbrella, two colours
	_b.lathe("wood", c, [Vector2(0.03, 0), Vector2(0.03, h + 0.35), Vector2(0, h + 0.37)], 7, WOOD); for i in 8: var a := TAU * i / 8; var b := TAU * (i + 1) / 8; var A := c + Vector3(cos(a) * r, h, sin(a) * r); var B := c + Vector3(cos(b) * r, h, sin(b) * r); var top := c + Vector3(0, h + 0.36, 0); var cc := col if i % 2 else Color(0.94, 0.92, 0.86); _b.quad("cloth", B, A, top, top, cc); _b.quad("cloth", A - Vector3(0, 0.01, 0), B - Vector3(0, 0.01, 0), top - Vector3(0, 0.02, 0), top - Vector3(0, 0.02, 0), cc.darkened(0.45))
func _stool(c: Vector3, h := 0.42, col := WOOD) -> void: _b.box("wood", c + Vector3(0, h, 0), Vector3(0.36, 0.05, 0.36), col, "fblrtd"); for x in [-0.14, 0.14]: for z in [-0.14, 0.14]: _b.box("wood", c + Vector3(x, h / 2, z), Vector3(0.045, h, 0.045), col.darkened(0.2), "fblr")
func _table(c: Vector3, w: float, d: float, h: float, col := WOOD) -> void: _x("wood", c + Vector3(0, h, 0), Vector3(w, 0.06, d), col, false, "fblrtd"); _stop_box(c + Vector3(0, h / 2, 0), Vector3(w, h, d)); for x in [-w / 2 + 0.07, w / 2 - 0.07]: for z in [-d / 2 + 0.07, d / 2 - 0.07]: _b.box("wood", c + Vector3(x, h / 2, z), Vector3(0.06, h, 0.06), col.darkened(0.25), "fblr")
func _hue(i: float, s := 0.6, v := 0.75) -> Color: return Color.from_hsv(fposmod(i, 1.0), s, v)
func _k_news(t: Dictionary) -> void:
	_table(Vector3(0, 0, 0.15), 2.0, 0.8, 0.72, Color(0.36, 0.44, 0.40)); for i in 5: var x := -0.8 + i * 0.4; for k in 3: _b.box("paint", Vector3(x, 0.77 + k * 0.022, 0.18 + 0.01 * k), Vector3(0.33, 0.02, 0.44), Color(0.92, 0.91, 0.86) * (1.0 - 0.03 * k), "fblrt")
	for i in 5: var x := -0.8 + i * 0.4; _b.box("paint", Vector3(x, 0.838, 0.06), Vector3(0.29, 0.002, 0.08), _hue(i * 0.21 + 0.02, 0.8, 0.55), "t"); _b.box("paint", Vector3(x - 0.07, 0.838, 0.24), Vector3(0.13, 0.002, 0.14), Color(0.35, 0.37, 0.40), "t"); for k in 5: _b.box("paint", Vector3(x + 0.08, 0.838, 0.16 + k * 0.045), Vector3(0.12, 0.002, 0.018), Color(0.4, 0.4, 0.4), "t")
	for x in [-0.98, 0.98]: _x("wood", Vector3(x, 1.05, -0.62), Vector3(0.06, 2.1, 0.06), WOOD)
	for k in 3: var y := 1.95 - k * 0.42; _x("wire", Vector3(0, y, -0.62), Vector3(1.96, 0.012, 0.012), DARK, false, "fblrtd"); for i in 6: if (i + k) % 6 != 5: var x := -0.8 + i * 0.32; _b.quad("paint", Vector3(x - 0.12, y - 0.36, -0.60), Vector3(x + 0.12, y - 0.36, -0.60), Vector3(x + 0.12, y, -0.61), Vector3(x - 0.12, y, -0.61), _hue(i * 0.17 + k * 0.29, 0.45, 0.85)); _b.quad("paint", Vector3(x - 0.10, y - 0.10, -0.595), Vector3(x + 0.10, y - 0.10, -0.595), Vector3(x + 0.10, y - 0.03, -0.605), Vector3(x - 0.10, y - 0.03, -0.605), _hue(i * 0.17 + k * 0.29 + 0.5, 0.8, 0.5)); _b.lathe("flat", Vector3(x, y - 0.25, -0.595), [Vector2(0, 0), Vector2(0.05, 0.05), Vector2(0, 0.12)], 7, Color(0.55, 0.38, 0.28))
	_x("cloth", Vector3(0, 2.18, 0.05), Vector3(2.3, 0.05, 1.5), _hue(t.seed * 0.13, 0.6, 0.5), false, "fblrtd"); _seller(t, Vector3(0.55, 0, -0.42), "man_shirt" if t.seed % 2 else "man_veshti", "read"); _use(Vector3(0, 0.3, 1.0), "Buy a newspaper", _papers)
func _headline(i: int) -> String:
	var N = Town.book().news.filter(func(q): return q[3] == P.id); var r := RandomNumberGenerator.new(); r.seed = hash("%s%d%d" % [P.id, GameState.day, i]); var L := ["Rain: %s" % ["expected by the weekend", "not before next week", "the sea is rough, boats stay in"][r.randi() % 3], "Onions cheaper, tomatoes not", "Bridge will be painted, says the engineer. Colour not yet decided", "Local girl wins the state chess prize", "%s to get %d new street lights" % [P.head.name, r.randi_range(20, 90)], "Dog returns alone by bus after four days", "Teacher retires, whole street comes to say goodbye"]
	if i == 4: return ["Last ball six: %s wins by one wicket" % P.head.name, "Kabaddi final on Sunday, tickets gone"][r.randi() % 2]
	return str(N[0][0]) + ". " + str(N[0][1]) if N.size() > 0 and i == 0 else L[(r.randi() + i) % L.size()]
func _papers() -> void: main.life._list("Newspaper stand", "Which one? All from this morning.", range(PAPERS.size()).map(func(i): return ["%s · ₹%d" % PAPERS[i], func(): if _pay(PAPERS[i][1], "Newspaper"): stats["papers"] = int(stats.get("papers", 0)) + 1; main.life._do("read", 3.0, func(): _toast(PAPERS[i][0], _headline(i)))]))
func _k_cobbler(t: Dictionary) -> void:
	_shade(Vector3(-0.7, 0, -0.3), 1.15, _hue(t.seed * 0.17, 0.7, 0.35), 1.95); _x("cloth", Vector3(0, 0.02, 0), Vector3(1.7, 0.03, 1.2), Color(0.45, 0.32, 0.22), false, "fblrt"); _x("wood", Vector3(0.62, 0.18, -0.25), Vector3(0.42, 0.34, 0.5), WOOD, true)
	_b.lathe("metal", Vector3(0.12, 0.03, 0.28), [Vector2(0.10, 0), Vector2(0.03, 0.04), Vector2(0.025, 0.24), Vector2(0.05, 0.27), Vector2(0, 0.29)], 9, DARK); _b.box("metal", Vector3(0.12, 0.33, 0.32), Vector3(0.08, 0.035, 0.24), DARK, "fblrtd")
	for i in 5: for k in 2: _b.box("hide", Vector3(-0.72 + i * 0.30 + k * 0.11, 0.07, 0.46), Vector3(0.085, 0.07, 0.25), [Color(0.12, 0.09, 0.07), Color(0.42, 0.22, 0.10), Color(0.55, 0.10, 0.10), Color(0.75, 0.62, 0.40), Color(0.10, 0.10, 0.12)][i], "fblrt"); _b.box("hide", Vector3(-0.72 + i * 0.30 + k * 0.11, 0.12, 0.39), Vector3(0.085, 0.07, 0.10), [Color(0.12, 0.09, 0.07), Color(0.42, 0.22, 0.10), Color(0.55, 0.10, 0.10), Color(0.75, 0.62, 0.40), Color(0.10, 0.10, 0.12)][i], "fblrt")
	for i in 3: _b.lathe("gloss", Vector3(0.52 + i * 0.09, 0.35, -0.3 + i * 0.09), [Vector2(0.035, 0), Vector2(0.035, 0.05), Vector2(0, 0.05)], 8, [Color(0.05, 0.05, 0.05), Color(0.45, 0.2, 0.08), Color(0.6, 0.1, 0.1)][i])
	_seller(t, Vector3(0.05, 0, -0.18), "man_veshti", "kneel"); _use(Vector3(0, 0.3, 1.1), "Have your shoes stitched · ₹30", func(): if _pay(30, "Cobbler"): main.life._do("look", 3.5, func(): main.player.stamina = 1.0; GameState.energy = minf(1.0, GameState.energy + 0.06); _served("shoes"); _toast("Good for another year", "The heel no longer eats your sock. You walk lighter.")))
func _k_tailoring(t: Dictionary) -> void:
	_table(Vector3(0, 0, 0.1), 1.15, 0.52, 0.74); var gm := Color(0.05, 0.05, 0.06); _b.box("gloss", Vector3(0.05, 0.81, 0.1), Vector3(0.42, 0.07, 0.17), gm, "fblrt"); _b.box("gloss", Vector3(0.22, 0.95, 0.1), Vector3(0.09, 0.24, 0.10), gm, "fblrt"); _b.box("gloss", Vector3(0.04, 1.04, 0.1), Vector3(0.40, 0.08, 0.09), gm, "fblrtd"); _b.box("gloss", Vector3(-0.13, 0.94, 0.1), Vector3(0.06, 0.18, 0.07), gm, "fblr"); _b.box("gold", Vector3(0.04, 1.04, 0.147), Vector3(0.26, 0.025, 0.002), Color(0.9, 0.7, 0.3), "f")
	for x in [-0.45, 0.45]: _x("metal", Vector3(x, 0.38, 0.1), Vector3(0.05, 0.7, 0.42), gm); 
	_x("metal", Vector3(0, 0.12, 0.05), Vector3(0.5, 0.03, 0.26), gm, false, "fblrt"); var wh := MeshBuilder.new(); for i in 6: var a := PI * i / 6; wh.box("metal", Vector3.ZERO, Vector3(0.02, 0.17, 0.015), STEEL, "fblrtd") if i == 0 else wh.quad("metal", Vector3(0.01, -sin(a) * 0.085, -cos(a) * 0.085), Vector3(0.01, -sin(a) * 0.085 + 0.012, -cos(a) * 0.085), Vector3(0.01, sin(a) * 0.085 + 0.012, cos(a) * 0.085), Vector3(0.01, sin(a) * 0.085, cos(a) * 0.085), STEEL)
	var w := MeshInstance3D.new(); w.mesh = wh.commit(); w.position = Vector3(0.29, 1.0, 0.1); w.visibility_range_end = 30; _n.add_child(w); t["wheel"] = w; _b.quad("cloth", Vector3(-0.5, 0.775, 0.34), Vector3(0.0, 0.775, 0.34), Vector3(0.0, 0.775, -0.05), Vector3(-0.5, 0.775, -0.05), _hue(t.seed * 0.11, 0.7, 0.7)); _b.quad("cloth", Vector3(-0.5, 0.35, 0.37), Vector3(-0.05, 0.42, 0.37), Vector3(0.0, 0.775, 0.36), Vector3(-0.5, 0.775, 0.36), _hue(t.seed * 0.11, 0.7, 0.65))
	for x in [-1.0, 1.0]: _x("wood", Vector3(x, 1.05, -0.55), Vector3(0.05, 2.1, 0.05), WOOD); _x("wood", Vector3(0, 2.05, -0.55), Vector3(2.0, 0.04, 0.04), WOOD, false, "fblrtd"); 
	for i in 5: var x := -0.8 + i * 0.4; var c := _hue(i * 0.23 + t.seed * 0.07, 0.55, 0.75); _b.box("cloth", Vector3(x, 1.62, -0.55), Vector3(0.36, 0.66, 0.05), c, "fblrtd"); _b.box("cloth", Vector3(x, 1.86, -0.55), Vector3(0.52, 0.16, 0.045), c, "fblrtd")
	_x("cloth", Vector3(0, 2.25, 0.05), Vector3(2.2, 0.04, 1.6), Color(0.20, 0.34, 0.50), false, "fblrtd"); for x in [-1.02, 1.02]: _x("wood", Vector3(x, 1.1, 0.75), Vector3(0.05, 2.25, 0.05), WOOD)
	_stool(Vector3(0, 0, -0.42)); var m := _seller(t, Vector3(0, 0, -0.42), "man_shirt", "type"); m.sit = 1.0; _use(Vector3(0, 0.3, 1.05), "Street tailor", func(): _ask("Tailor", "Loose, tight, torn, too long? Give it here.", [["Repair what I wear · ₹40", func(): if _pay(40, "Tailor"): main.life._do("look", 4.0, func(): _served("stitch"); GameState.more["neat"] = GameState.day; _toast("Like new", "You cannot see the stitch. He can."))], ["Have something new made", func(): main.life.close(); main.trade.tailor()]]))
func _k_iron(t: Dictionary) -> void:
	_x("wood", Vector3(0, 0.80, 0), Vector3(2.0, 0.08, 0.95), WOOD, false, "fblrtd"); _stop_box(Vector3(0, 0.45, 0), Vector3(2.0, 0.9, 0.95)); _x("cloth", Vector3(-0.2, 0.86, 0), Vector3(1.5, 0.05, 0.9), Color(0.90, 0.88, 0.80), false, "fblrt"); _x("wood", Vector3(0, 0.36, 0), Vector3(1.9, 0.04, 0.85), WOOD.darkened(0.2), false, "fblrtd")
	for x in [-0.95, 0.95]: for z in [-0.42, 0.42]: _x("wood", Vector3(x, 1.12, z), Vector3(0.06, 2.24, 0.06), WOOD.darkened(0.2))
	for s in [-1.0, 1.0]: for q in [0, 1]: _b.lathe("rail", Vector3(s * 0.7, 0.28, 0.5 * (1 if q else -1)), [Vector2(0, -0.0)], 3, DARK) if false else null
	for z in [-0.48, 0.48]: for x in [-0.62, 0.62]: for k in 8: var a := TAU * k / 8; var b := TAU * (k + 1) / 8; _b.xf = Transform3D(Basis(Vector3.BACK, (a + b) / 2), Vector3(x, 0.27, z) + Vector3(cos((a + b) / 2), sin((a + b) / 2), 0) * 0.24); _b.box("flat", Vector3.ZERO, Vector3(0.045, 0.21, 0.05), DARK, "fblr")
	_b.xf = Transform3D(); _x("tin", Vector3(0, 2.28, 0), Vector3(2.4, 0.05, 1.4), _hue(t.seed * 0.19, 0.5, 0.6), false, "fblrtd"); for i in 6: _b.box("cloth", Vector3(0.72, 0.92 + i * 0.055, 0.1), Vector3(0.36, 0.05, 0.44), _hue(i * 0.19, 0.35, 0.9), "fblrt")
	for i in 5: _b.box("cloth", Vector3(-0.75 + i * 0.36, 0.44 + 0.03 * (i % 2), 0), Vector3(0.32, 0.14, 0.5), _hue(i * 0.31 + 0.1, 0.5, 0.7), "fblrt")
	_b.box("cloth", Vector3(-0.25, 0.892, 0.02), Vector3(0.62, 0.012, 0.66), _hue(t.seed * 0.07, 0.4, 0.9), "fblrt"); var ir := MeshBuilder.new(); ir.box("metal", Vector3(0, 0.02, 0), Vector3(0.12, 0.03, 0.24), Color(0.8, 0.8, 0.82), "fblrtd"); ir.box("gloss", Vector3(0, 0.07, 0.01), Vector3(0.10, 0.07, 0.20), Color(0.08, 0.24, 0.52), "fblrt"); ir.box("gloss", Vector3(0, 0.145, 0), Vector3(0.035, 0.03, 0.18), DARK, "fblrtd"); for z in [-0.08, 0.08]: ir.box("gloss", Vector3(0, 0.115, z), Vector3(0.03, 0.05, 0.025), DARK, "fblr")
	var im := MeshInstance3D.new(); im.mesh = ir.commit(); im.position = Vector3(-0.25, 0.90, 0); im.visibility_range_end = 40; _n.add_child(im); t["iron"] = im; var st := CPUParticles3D.new(); st.amount = 14; st.lifetime = 1.3; st.direction = Vector3.UP; st.spread = 18; st.initial_velocity_min = 0.3; st.initial_velocity_max = 0.6; st.gravity = Vector3(0, 0.25, 0); var qm := QuadMesh.new(); qm.size = Vector2(0.16, 0.16); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color = Color(1, 1, 1, 0.13); mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mt.albedo_texture = _puff(); qm.material = mt; st.mesh = qm; st.visibility_range_end = 30; st.position = Vector3(0, 0.03, 0); im.add_child(st)
	_seller(t, Vector3(-0.25, 0, -0.78), "man_shirt" if t.seed % 2 else "woman_sari", "wipe"); _use(Vector3(0.2, 0.3, 1.05), "Steam-iron your clothes · ₹15", func(): if _pay(15, "Ironing"): main.life._do("look", 3.5, func(): GameState.more["neat"] = GameState.day; _served("ironed"); _toast("Sharp creases", "Warm from the iron. People look twice.")))
static var _pf: Texture2D
static func _puff() -> Texture2D: 
	if _pf == null: var g := GradientTexture2D.new(); g.width = 32; g.height = 32; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); g.gradient = gr; _pf = g
	return _pf
func _k_barber(t: Dictionary) -> void:
	_x("cloth", Vector3(0, 2.25, -0.1), Vector3(2.4, 0.04, 1.8), Color(0.86, 0.84, 0.78), false, "fblrtd"); for x in [-1.12, 1.12]: for z in [-0.9, 0.7]: _x("wood", Vector3(x, 1.12, z), Vector3(0.06, 2.24, 0.06), WOOD)
	_x("wood", Vector3(0, 1.35, -0.88), Vector3(1.0, 1.0, 0.05), WOOD); _x("mirror", Vector3(0, 1.38, -0.85), Vector3(0.84, 0.84, 0.01), Color(0.80, 0.86, 0.90), false, "f"); _x("wood", Vector3(0, 0.82, -0.72), Vector3(1.3, 0.04, 0.32), WOOD, false, "fblrtd"); for i in 5: _b.lathe("gloss", Vector3(-0.5 + i * 0.22, 0.84, -0.74), [Vector2(0.035, 0), Vector2(0.035, 0.11), Vector2(0.012, 0.15), Vector2(0, 0.16)], 8, _hue(i * 0.22, 0.6, 0.75))
	_x("hide", Vector3(0, 0.46, 0.1), Vector3(0.52, 0.10, 0.50), Color(0.45, 0.08, 0.08), true, "fblrtd"); _x("hide", Vector3(0, 0.86, 0.38), Vector3(0.50, 0.55, 0.07), Color(0.45, 0.08, 0.08), false, "fblrtd"); for s in [-0.3, 0.3]: _x("wood", Vector3(s, 0.68, 0.12), Vector3(0.06, 0.05, 0.46), WOOD, false, "fblrtd"); _x("wood", Vector3(s, 0.34, 0.1), Vector3(0.05, 0.68, 0.05), WOOD)
	var g := _who(Vector3(0, 0.04, 0.10), PI, "man_shirt", "", {"top": Color(0.93, 0.93, 0.92)}); g.sit = 1.0; g.name = "guest"; _seller(t, Vector3(0.10, 0, 0.78), "man_formal", "wipe", PI); _sign(["Raja Hair Dresser", "Style King", "New Look Saloon"][t.seed % 3], "Cutting 60   Shaving 30", Vector3(0, 2.44, 0.72), 1.9, 0.36, _hue(t.seed * 0.23, 0.7, 0.45))
	_use(Vector3(-0.95, 0.3, 0.4), "Roadside barber", func(): _ask("Barber", "Sit, sit. He is finished anyway.", [["Shave · ₹30", _trim.bind(30, "Shave", main.body.shave)], ["Haircut · ₹60", _trim.bind(60, "Haircut", main.body.trim)], ["Head massage · ₹40", _trim.bind(40, "Head massage", func(): GameState.energy = minf(1.0, GameState.energy + 0.1); main.player.stamina = 1.0)]]))
func _trim(n: int, what: String, f: Callable) -> void:
	if not _pay(n, what): return
	main.life._do("", 4.5, func(): f.call(); _served("cut"); _toast(what, "He holds up a second mirror so you can see the back. Very serious work.")); Sfx.play("click", -16, 1.9)
func _k_repair(t: Dictionary) -> void:
	_table(Vector3(0, 0, 0.1), 1.8, 0.75, 0.76, Color(0.40, 0.36, 0.32)); _b.box("flat", Vector3(-0.6, 0.93, -0.05), Vector3(0.42, 0.30, 0.30), Color(0.20, 0.20, 0.22), "fblrt"); _b.box("gloss", Vector3(-0.63, 0.94, 0.105), Vector3(0.28, 0.22, 0.01), Color(0.10, 0.14, 0.14), "f"); _b.box("wood", Vector3(0.62, 0.90, -0.02), Vector3(0.40, 0.22, 0.16), WOOD, "fblrt"); _b.lathe("metal", Vector3(0.53, 0.90, 0.062), [Vector2(0.07, -0.001), Vector2(0.07, 0.0)], 10, DARK)
	_b.box("paint", Vector3(0.02, 0.80, 0.2), Vector3(0.24, 0.02, 0.17), Color(0.08, 0.34, 0.18), "fblrt"); for i in 9: _b.box("gloss", Vector3(-0.06 + (i % 3) * 0.075, 0.822, 0.15 + int(i / 3) * 0.05), Vector3(0.03, 0.025, 0.025), [DARK, Color(0.8, 0.6, 0.1), Color(0.6, 0.6, 0.62)][i % 3], "fblrt")
	for i in 5: _b.box("gloss", Vector3(0.25 + i * 0.09, 0.80, 0.36), Vector3(0.07, 0.012, 0.14), [DARK, Color(0.85, 0.85, 0.85), Color(0.1, 0.2, 0.45)][i % 3], "fblrt"); _b.lathe("rail", Vector3(-0.28, 0.79, 0.0), [Vector2(0.06, 0), Vector2(0.015, 0.02), Vector2(0.015, 0.34), Vector2(0.09, 0.32), Vector2(0.02, 0.40), Vector2(0, 0.40)], 10, STEEL)
	_x("bulb", Vector3(-0.28, 1.09, 0.0), Vector3(0.08, 0.02, 0.08), Color(1, 0.9, 0.7), false, "fblrd"); _shade(Vector3(0.85, 0, -0.45), 1.35, Color(0.12, 0.30, 0.52), 2.05); _stool(Vector3(0, 0, -0.5)); var m := _seller(t, Vector3(0, 0, -0.5), "man_tee", "type"); m.sit = 1.0
	_sign("Repairs", "Radio  Mixer  Phone  Torch", Vector3(-0.05, 0.42, 0.49), 1.3, 0.42, Color(0.92, 0.88, 0.78), Color(0.55, 0.08, 0.08)); _use(Vector3(0, 0.3, 1.05), "Repair table", func(): _ask("Repair man", "If it had a wire once, it will have one again.", [["Watch and learn for half an hour", func(): main.life.close(); if not _again("solder", "Enough for today", "He has customers. Come tomorrow."): GameState.more["solder"] = GameState.day; main.life._do("look", 5.0, func(): main.life.skip(0.5); GameState.skill += 1; _served("learnt"); _toast("You learned something", "Red to red, and never hurry the solder. Study level %d." % GameState.skill))], ["Clean my phone inside · ₹50", func(): if _pay(50, "Phone repair"): main.life._do("look", 4.0, func(): _served("phone"); _toast("Phone cleaned", "Half a beach came out of the loudspeaker."))]]))
func _k_photo(t: Dictionary) -> void:
	for x in [-1.2, 1.2]: _x("wood", Vector3(x, 1.15, -0.75), Vector3(0.06, 2.3, 0.06), WOOD); 
	var n := 7; for i in n: var f := float(i) / n; _b.quad("cloth", Vector3(-1.2, 0.1 + f * 2.1, -0.74), Vector3(1.2, 0.1 + f * 2.1, -0.74), Vector3(1.2, 0.1 + (f + 1.0 / n) * 2.1, -0.74), Vector3(-1.2, 0.1 + (f + 1.0 / n) * 2.1, -0.74), Color(0.28, 0.50, 0.34).lerp(Color(0.50, 0.72, 0.90), clampf(f * 2.0 - 0.4, 0, 1)))
	_b.quad("cloth", Vector3(1.2, 0.1, -0.75), Vector3(-1.2, 0.1, -0.75), Vector3(-1.2, 2.2, -0.75), Vector3(1.2, 2.2, -0.75), Color(0.45, 0.43, 0.40)); _b.quad("cloth", Vector3(-0.9, 0.8, -0.73), Vector3(0.1, 0.8, -0.73), Vector3(-0.4, 1.55, -0.73), Vector3(-0.4, 1.55, -0.73), Color(0.90, 0.92, 0.95)); _b.quad("cloth", Vector3(-0.2, 0.8, -0.728), Vector3(1.0, 0.8, -0.728), Vector3(0.45, 1.4, -0.728), Vector3(0.45, 1.4, -0.728), Color(0.75, 0.80, 0.88))
	for i in 3: var a := TAU * i / 3 + 0.4; var o := Vector3(0.75, 0, 0.75); var f := o + Vector3(cos(a) * 0.32, 0, sin(a) * 0.32); var top := o + Vector3(0, 1.25, 0); for k in 6: _b.box("wood", f.lerp(top, (k + 0.5) / 6), Vector3(0.03, 0.23, 0.03), WOOD, "fblr")
	_x("hide", Vector3(0.75, 1.36, 0.75), Vector3(0.26, 0.22, 0.26), DARK, false, "fblrtd"); _b.box("metal", Vector3(0.75, 1.36, 0.58), Vector3(0.10, 0.10, 0.09), STEEL, "fblrtd"); _seller(t, Vector3(1.12, 0, 0.95), "man_formal", "look"); for i in 8: _b.quad("paint", Vector3(-1.12 + (i % 2) * 0.16, 0.62 + int(i / 2) * 0.24, 0.35), Vector3(-1.0 + (i % 2) * 0.16, 0.62 + int(i / 2) * 0.24, 0.35), Vector3(-1.0 + (i % 2) * 0.16, 0.80 + int(i / 2) * 0.24, 0.33), Vector3(-1.12 + (i % 2) * 0.16, 0.80 + int(i / 2) * 0.24, 0.33), _hue(i * 0.21, 0.25, 0.9))
	_x("wood", Vector3(-0.98, 0.75, 0.32), Vector3(0.4, 1.5, 0.03), WOOD); var g := _n.global_transform * Vector3(0, 0.1, -0.2); _use(Vector3(0, 0.3, 0.1), "Instant photo · ₹50", func(): if _pay(50, "Street photo"): _photo(g, t.yaw))
func _photo(g: Vector3, yaw: float) -> void:
	main.player.teleport(g, yaw); main.cam.yaw = yaw; main.cam.pitch = -0.04; main.cam.snap(); main.life._do(["selfie", "wave", "akimbo", "greet"][randi() % 4], 2.6, func(): pass); var tree := get_tree(); await tree.create_timer(1.3, false).timeout; if main.life.room != null or P != World.P: return
	main.hud.visible = false; await RenderingServer.frame_post_draw if DisplayServer.get_name() != "headless" else tree.process_frame; var im: Image = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null; main.hud.visible = true; Sfx.play("click", -4, 1.6); _served("photos")
	if im == null: im = Image.create(64, 64, false, Image.FORMAT_RGB8)
	var s := mini(im.get_width(), im.get_height()); im = im.get_region(Rect2i((im.get_width() - s) / 2, 0, s, s)); im.resize(320, 320); var L := CanvasLayer.new(); L.layer = 40; add_child(L); var fl := ColorRect.new(); fl.set_anchors_preset(Control.PRESET_FULL_RECT); fl.color = Color(1, 1, 1, 0.9); fl.mouse_filter = Control.MOUSE_FILTER_IGNORE; L.add_child(fl)
	var card := Panel.new(); card.add_theme_stylebox_override("panel", Style.box(Color(0.97, 0.96, 0.92), 3, 10)); card.size = Vector2(352, 412); card.mouse_filter = Control.MOUSE_FILTER_IGNORE; var tr := TextureRect.new(); tr.texture = ImageTexture.create_from_image(im); tr.position = Vector2(16, 16); card.add_child(tr); var l := Style.label("%s, day %d" % [P.head.name, GameState.day], 22, Color(0.15, 0.12, 0.12), true); l.position = Vector2(20, 348); card.add_child(l); var vs := get_viewport().get_visible_rect().size; card.pivot_offset = Vector2(176, 206); card.position = Vector2(vs.x * 0.70 - 176, vs.y + 20); card.rotation = 0.05; L.add_child(card)
	var tw := create_tween(); tw.tween_property(fl, "color:a", 0.0, 0.35); tw.parallel().tween_property(card, "position:y", vs.y * 0.5 - 206, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_interval(3.6); tw.tween_property(card, "position:y", vs.y + 30, 0.6); tw.tween_callback(L.queue_free)
func _k_music(t: Dictionary) -> void:
	_x("cloth", Vector3(0, 0.02, 0), Vector3(2.6, 0.03, 1.5), _hue(t.seed * 0.29, 0.6, 0.45), false, "fblrt"); _b.box("wood", Vector3(-0.6, 0.22, 0.28), Vector3(0.62, 0.28, 0.30), WOOD, "fblrt"); for i in 12: _b.box("paint", Vector3(-0.85 + i * 0.045, 0.365, 0.33), Vector3(0.038, 0.012, 0.16), Color(0.95, 0.94, 0.90) if i % 3 != 1 else DARK, "fblrt"); _b.box("cloth", Vector3(-0.6, 0.44, 0.17), Vector3(0.58, 0.18, 0.06), Color(0.45, 0.10, 0.10), "fblrt")
	for i in 2: _b.lathe("hide", Vector3(0.45 + i * 0.36, 0.03, 0.30), [Vector2(0.09, 0), Vector2(0.15, 0.10), Vector2(0.13, 0.26), Vector2(0.0, 0.265)], 14, [Color(0.55, 0.30, 0.15), Color(0.65, 0.66, 0.68)][i]); _b.lathe("flat", Vector3(0.45 + i * 0.36, 0.297, 0.30), [Vector2(0.05, 0), Vector2(0, 0.002)], 10, DARK)
	_b.lathe("rail", Vector3(0.05, 0.03, 0.62), [Vector2(0.10, 0), Vector2(0.16, 0.05), Vector2(0.15, 0.05), Vector2(0, 0.02)], 12, STEEL); for i in 5: _b.box("gold", Vector3(0.02 + 0.03 * i, 0.062, 0.60 + 0.02 * (i % 3)), Vector3(0.03, 0.005, 0.03), Color(0.9, 0.8, 0.5), "t")
	var a := _seller(t, Vector3(-0.6, 0, -0.14), "man_veshti", "type"); var b := _who(Vector3(0.62, 0, -0.14), 0, "man_shirt", "drum"); a.rig.cross = 1.0; b.rig.cross = 1.0; for q in [a, b]: q.sit = 1.0; q.drop = 0.80
	_who(Vector3(-0.05, 0, -0.55), 0, "woman_sari" if t.seed % 2 else "woman_elder", "mic"); _who(Vector3(-1.1, 0, 2.1), PI - 0.3, "man_tee", "clap"); _who(Vector3(0.9, 0, 2.3), PI + 0.2, "woman_kurta", "look"); var s := AudioStreamPlayer3D.new(); s.stream = Sfx.stream("song_flute" if t.seed % 2 else "song_beat"); s.unit_size = 4.0; s.max_distance = 42; s.volume_db = -6; s.position = Vector3(0, 1, 0); _n.add_child(s); t["song"] = s
	_use(Vector3(0.05, 0.3, 1.15), "Give the musicians ₹10", func(): if main.life.pay(10, "Musicians"): _served("tips"); main.life._do("clap", 2.5, func(): _toast("The singer bows", ["The next song is for you.", "They know one hundred and eight songs, they say.", "The drummer plays a little faster now."][randi() % 3])))
func _k_speaker(t: Dictionary) -> void:
	_post(Vector3.ZERO, 5.2, 0.06, Color(0.35, 0.37, 0.40)); _stop_box(Vector3(0, 1.5, 0), Vector3(0.2, 3, 0.2)); for s in [0.0, PI]:
		_b.xf = Transform3D(Basis(Vector3.UP, s + 0.6) * Basis(Vector3.RIGHT, PI / 2 - 0.12), Vector3(0, 4.7, 0)); _b.lathe("metal", Vector3(0, 0.08, 0), [Vector2(0.07, 0), Vector2(0.09, 0.14), Vector2(0.13, 0.30), Vector2(0.22, 0.42), Vector2(0.33, 0.48), Vector2(0.32, 0.48), Vector2(0.08, 0.2), Vector2(0, 0.18)], 16, Color(0.72, 0.74, 0.74))
	_b.xf = Transform3D(); _x("metal", Vector3(0, 1.5, 0.12), Vector3(0.26, 0.38, 0.16), Color(0.45, 0.48, 0.50)); t.t = _r.randf_range(4, 25); var b := Bubble.on(_n, 5.4); t["bub"] = b
func _k_wash(t: Dictionary) -> void:
	var big: bool = t.seed % 3 > 0; var c := MeshInstance3D.new(); c.mesh = Props.lite("car" if big else "scooter"); c.rotation.y = PI / 2; c.position = Vector3(0, 0.02, -0.4); c.visibility_range_end = 110; _n.add_child(c); _stop_box(Vector3(0, 0.7, -0.4), Vector3(3.8, 1.4, 1.65) if big else Vector3(1.8, 1.0, 0.6)); _x("gloss", Vector3(0, 0.012, 0.3), Vector3(4.0, 0.012, 2.0), Color(0.10, 0.10, 0.10, 1), false, "t")
	_b.lathe("gloss", Vector3(1.1, 0, 1.05), [Vector2(0.13, 0), Vector2(0.17, 0.28), Vector2(0.16, 0.28), Vector2(0, 0.22)], 12, _hue(t.seed * 0.37, 0.8, 0.8)); _b.lathe("cloth", Vector3(1.1, 0.24, 1.05), [Vector2(0.15, 0), Vector2(0.10, 0.06), Vector2(0, 0.08)], 10, Color(0.97, 0.98, 1.0)); for i in 9: _b.lathe("cloth", Vector3(-1.6 + i * 0.4 if big else -0.5 + i * 0.12, (0.72 + 0.10 * sin(i * 2.1)) if big else 0.5 + 0.08 * sin(i * 2.1), 0.42 if big else -0.12), [Vector2(0, -0.04), Vector2(0.07, 0), Vector2(0, 0.035)], 7, Color(0.95, 0.97, 1.0))
	_seller(t, Vector3(-0.5, 0, 0.92 if big else 0.4), ["man_tee", "man_shirt", "woman_tee"][t.seed % 3], "wipe", PI); _use(Vector3(1.4, 0.3, 1.5), "Help to wash", func(): if not _again("washed", "Already shining", "Tomorrow the crows will come again."): main.life._do("wipe", 4.0, func(): GameState.more["washed"] = GameState.day; _served("washed"); GameState.coins += 20; Sfx.play("coin", -8); _toast("₹20 and a cold drink", "\"Next Sunday also?\"")))
func _k_fit(t: Dictionary) -> void:
	_b.lathe("paving", Vector3.ZERO, [Vector2(3.0, -0.3), Vector2(3.0, 0.04), Vector2(0, 0.04)], 20, Color(0.72, 0.60, 0.46)); for x in [-2.6, -1.4]: _x("metal", Vector3(x, 1.15, -1.7), Vector3(0.07, 2.3, 0.07), Color(0.85, 0.55, 0.08), true)
	_x("metal", Vector3(-2.0, 2.25, -1.7), Vector3(1.3, 0.05, 0.05), Color(0.85, 0.55, 0.08), false, "fblrtd"); for i in 4: _x("cloth", Vector3(-0.9 + (i % 2) * 1.8, 0.05, -0.7 + int(i / 2) * 1.8), Vector3(0.65, 0.015, 1.6), _hue(i * 0.27 + 0.4, 0.5, 0.65), false, "fblrt")
	for i in 4: _who(Vector3(-0.9 + (i % 2) * 1.8, 0.05, -0.7 + int(i / 2) * 1.8), PI, ["man_tee", "woman_tee", "man_tee", "woman_kurta"][i], ["yoga", "stretch", "yoga", "stretch"][i]); 
	_who(Vector3(0, 0.05, -1.9), 0, "man_tee", "stretch"); _use(Vector3(2.2, 0.3, 1.8), "Exercise with the group", func(): if not _again("fit", "Rest now", "Muscles grow while you sit."): main.life._do("stretch", 6.0, func(): GameState.more["fit"] = GameState.day; _served("fit"); main.player.stamina = 1.0; main.living.heal(25); _toast("Arms up, breathe out", "Your back says thank you.")))
func _k_friends(t: Dictionary) -> void:
	var L := ["man_tee", "woman_kurta", "man_shirt", "woman_tee", "woman_sari"]; for i in 4: _who(Vector3(-0.95 + i * 0.62, 0, -0.5 - 0.1 * (i % 2)), 0.12 * (1.5 - i), L[(i + t.seed) % 5], ["wave", "laugh", "akimbo", "greet"][(i + t.seed) % 4])
	var c := _who(Vector3(0.1, 0, 1.45), PI, L[(t.seed + 4) % 5], "film"); c.rig.hold("phone"); t["sell"] = c; t["call"] = "Closer! Closer! Smile!"; t["bub"] = Bubble.on(c, 2.0); _use(Vector3(1.0, 0.3, 1.5), "Take the photo for them", func(): main.player.rig.hold("phone"); main.life._do("film", 2.6, func(): main.player.rig.hold(""); Sfx.play("click", -6, 1.5); _served("friends"); GameState.energy = minf(1.0, GameState.energy + 0.02); _toast("Click", "Now everybody is in the picture. \"One more! Somebody blinked.\"")))
func _k_temple(t: Dictionary) -> void:
	var sd := 1.0; for s in [2.6, -2.6, 3.4, -3.4]: var q := _n.global_transform * Vector3(s, 0, 0.2); if Nav.at(P, q) < 0 and not P.on_road(q, 0.7): sd = s; break
	t["shop"] = sd; if absf(sd) > 1.5:
		var y := gy(sd, 0.2); var c := Vector3(sd, y, 0.0); _table(c, 1.5, 0.75, 0.66); for i in 4: for k in 3: _b.lathe("cloth", c + Vector3(-0.55 + i * 0.36, 0.69, -0.2 + k * 0.2), [Vector2(0, 0), Vector2(0.13, 0.03), Vector2(0.12, 0.08), Vector2(0, 0.11)], 8, [Color(0.98, 0.98, 0.94), Color(0.98, 0.55, 0.05), Color(0.90, 0.10, 0.18), Color(0.98, 0.80, 0.12)][i])
		for i in 6: var x := sd - 0.7 + i * 0.28; for k in 7: _b.lathe("cloth", Vector3(x, y + 1.95 - k * 0.095, -0.35), [Vector2(0, 0), Vector2(0.045, 0.04), Vector2(0, 0.085)], 6, [Color(0.98, 0.55, 0.05), Color(0.98, 0.97, 0.92), Color(0.98, 0.80, 0.12)][i % 3])
		_x("wood", Vector3(sd, y + 2.03, -0.35), Vector3(1.6, 0.04, 0.04), WOOD, false, "fblrtd"); for x in [-0.8, 0.8]: _x("wood", Vector3(sd + x, y + 1.02, -0.35), Vector3(0.05, 2.05, 0.05), WOOD)
		_b.lathe("flat", c + Vector3(0.95, 0, 0.1), [Vector2(0.12, 0), Vector2(0.22, 0.2), Vector2(0, 0.22)], 10, Color(0.50, 0.38, 0.20)); for i in 4: _b.lathe("bark", c + Vector3(0.87 + 0.12 * (i % 2), 0.2, 0.02 + 0.13 * int(i / 2)), [Vector2(0, 0), Vector2(0.075, 0.07), Vector2(0.05, 0.13), Vector2(0, 0.16)], 8, Color(0.55, 0.38, 0.22))
		_seller(t, Vector3(sd, y, -0.75), "woman_sari" if t.seed % 3 else "woman_elder", "fold"); _use(Vector3(sd, y + 0.3, 0.9), "Buy flowers", func(): _ask("Flower seller", "Jasmine for the hair, marigold for the god.", [["Jasmine string · ₹30", _flower.bind("jasmine", 30)], ["Marigold garland · ₹80", _flower.bind("marigold", 80)], ["Too much! Half?", func(): _ask("Flower seller", "Half? Half the garland then. Take the jasmine, twenty.", [["All right · ₹20", _flower.bind("jasmine", 20)]])]]))
	# steps, a lamp post and sandals left at the door
	_x("granite", Vector3(0, 0.05, -0.75), Vector3(2.4, 0.16, 0.7), Color(0.75, 0.73, 0.70)); _b.lathe("gold", Vector3(-1.5, 0, -0.6), [Vector2(0.20, 0), Vector2(0.06, 0.08), Vector2(0.05, 0.85), Vector2(0.17, 0.95), Vector2(0.15, 0.97), Vector2(0, 0.93)], 14, Color(0.95, 0.75, 0.4)); _b.lathe("bulb", Vector3(-1.38, 0.96, -0.6), [Vector2(0.018, 0), Vector2(0.02, 0.03), Vector2(0, 0.08)], 6, Color(1, 0.72, 0.25))
	for i in 5: for k in 2: _b.box("hide", Vector3(-1.1 + i * 0.27 + k * 0.10 - (3.0 if false else 0.0), 0.02, 0.05 + 0.08 * (i % 2)), Vector3(0.08, 0.025, 0.23), [Color(0.35, 0.20, 0.10), Color(0.10, 0.10, 0.12), Color(0.10, 0.25, 0.50), Color(0.6, 0.45, 0.25), Color(0.5, 0.08, 0.10)][i], "fblrt")
	var g := _n.global_transform * Vector3(0, 0.15, 0.4); _use(Vector3(0, 0.3, 0.2), "Go into the temple", func(): temple(g, t.yaw), [5, 24])
func temple(g: Vector3, yaw: float) -> void: main.life.go_in({"t": "mandir", "rk": "mandir", "n": "Temple", "p": [g.x, g.y - 0.15, g.z], "yaw": yaw}); main.life.out_at = g; stats["temples"] = int(stats.get("temples", 0)) + 1
func _flower(id: String, n: int) -> void: if _pay(n, "Flowers"): Goods.give(id); _served("flowers"); _toast(Goods.info(id).n, "Wrapped in a banana leaf. Offer it inside, or give it to somebody.")
func _k_queue(t: Dictionary) -> void:
	var sd := 1.0 if t.seed % 2 else -1.0
	for s in [sd, -sd]:
		var ok := true; for i in 4: var q := _n.global_transform * Vector3(s * (1.1 + i * 0.8), 0, -0.3); if Nav.at(P, q) >= 0 or P.on_road(q, 0.1): ok = false
		if ok: sd = s; break
	t["sd"] = sd; t["line"] = []; t["t"] = 6.0; for i in 3 + t.seed % 3: var x = sd * (1.1 + i * 0.78); var w := _who(Vector3(x, gy(x, -0.3), -0.3), -sd * PI / 2, ["man_shirt", "woman_sari", "woman_elder", "man_veshti", "woman_kurta"][(i + t.seed) % 5], ["", "fold", "scroll", "look", "fold"][i]); t.line.append(w); if i == 2: w.rig.hold("phone")
	t["bub"] = Bubble.on(t.line[1], 2.0)
func _seller(t: Dictionary, p: Vector3, look: String, act: String, yaw := 0.0) -> Interior.Person: var w := _who(p, yaw, look, act); t["sell"] = w; t["act"] = act; t["bub"] = Bubble.on(w, 2.0 if act != "kneel" and act != "type" else 1.5); t["t"] = _r.randf_range(2, 9); t["said"] = _r.randf_range(3, 14); return w
func _served(k: String) -> void: stats[k] = int(stats.get(k, 0)) + 1

# --- life at the stands -------------------------------------------------------------------------------------------------------
func _live(dt: float) -> void:
	super._live(dt); var me: Vector3 = main.player.global_position; var dark := false
	for t in things:
		if t.n == null or t.p.distance_squared_to(me) > 1600.0: if t.has("song") and is_instance_valid(t.song) and t.song.playing and t.n: t.song.stop()
		if t.n == null or t.p.distance_squared_to(me) > 1600.0: continue
		dark = _off_hours(t.kind); if t.has("song"): t.song.stream_paused = false; if t.song.playing == dark: t.song.playing = not dark
		if dark:
			if t.has("cust"): _end_deal(t)
			continue
		t.t -= dt; match t.kind:
			"iron": t.iron.position.x = -0.25 + 0.2 * sin(Time.get_ticks_msec() * 0.0016); t.iron.position.z = 0.12 * sin(Time.get_ticks_msec() * 0.0009)
			"tailoring": t.wheel.rotation.x += dt * (14.0 if fmod(Time.get_ticks_msec() * 0.001, 5.0) < 3.4 else 0.0)
			"speaker": if t.t < 0: _announce(t)
			"queue": _queue(t)
		if t.has("said") and t.has("bub"): t.said -= dt; if t.said < 0 and not t.has("cust"): t.said = randf_range(11, 24); var c: String = t.get("call", CALL.get(t.kind, "")); if c != "": t.bub.put(c, 3.0); if t.p.distance_to(me) < 16 and main.partner == null: Voice.say(c, t.seed % 90, false, 0.8)
		if DEAL.has(t.kind) and t.has("sell"): _deal(t, dt)
func _announce(t: Dictionary) -> void:
	t.t = randf_range(35, 60); var L: Array = SPEAK.duplicate(); var f := Fair.festival(GameState.day + 1); if f != "": L.append("Tomorrow is %s. The whole town is invited." % f)
	L.append_array(news()); var s: String = L[randi() % L.size()]; t.bub.put(s, 7.0); Sfx.at("beep", t.n.global_position + Vector3.UP * 4, -10, 0.8); if main.partner == null: Voice.say(s, 33, true, 0.8); _served("spoken")
func news() -> Array: return []      # more for the loudspeaker, see Politics
## One buyer after the other: walks up, talks about the price, waits for the parcel, goes home with it.
func _deal(t: Dictionary, dt: float) -> void:
	if not t.has("cust"):
		if t.t > 0: return
		t.t = randf_range(8, 20); var off: float = t.get("shop", 0.0); var z: float = 0.95 if t.kind == "temple" else (KINDS[t.kind][1] / 2 + 0.35); var sd := 1.0 if randf() < 0.5 else -1.0
		for s in [sd, -sd]:      # comes from where nobody looks, or from far enough
			var x: float = off + s * 15.0; var g: Vector3 = t.n.global_transform * Vector3(x, 0, z); if Nav.at(P, g) >= 0 or P.on_road(g, 0.0) or main.traffic._in_view(g) and g.distance_to(main.player.global_position) < 13: continue
			if not _way(t, off, x, z): continue
			var look: String = ["woman_sari", "man_shirt", "woman_kurta", "man_veshti", "woman_elder", "man_tee"][randi() % 6]; var keep_n := _n; var keep_f := _folk; _n = t.n; _folk = t.folk; var w := _who(Vector3(x, 0, z), 0, look); _n = keep_n; _folk = keep_f; w.rig.hold({"cobbler": "bag", "iron": "bag", "tailoring": "bag"}.get(t.kind, "")); w.player = null; w.pace = 1.25; w.go = Vector3(off + s * 0.15, 0, z); var D: Array = DEAL[t.kind]
			t["cust"] = {"w": w, "ph": 0, "i": 0, "t": 0.0, "s": D[randi() % D.size()], "z": z, "x": off, "away": -s, "bub": Bubble.on(w, 2.0)}; return
		return
	var C: Dictionary = t.cust; var w: Interior.Person = C.w; if not is_instance_valid(w): t.erase("cust"); return
	if Engine.get_process_frames() % 3 == 0: _n = t.n; w.position.y = lerpf(w.position.y, gy(w.position.x, w.position.z), 0.5)
	C.t -= dt; match C.ph:
		0: if w.go == Vector3.INF: C.ph = 1; C.t = 0.4; w.yaw = PI; w.rotation.y = PI
		1:
			if C.t > 0: return
			if C.i < C.s.size():
				var mine: bool = C.i % 2 == 0; var l: String = C.s[C.i]; (C.bub if mine else t.bub).put(l, 2.9); w.act = "argue" if mine and C.i > 0 else ("talk" if mine else "fold"); t.sell.act = t.act if mine else "talk"; C.i += 1; C.t = 3.0
				if t.p.distance_to(main.player.global_position) < 14 and main.partner == null: Voice.say(l, 20 + t.seed % 50 + (30 if mine else 0), mine, 0.8)
			else: C.ph = 2; C.t = 4.0; t.sell.act = "kneel" if t.kind != "temple" else "type"; w.act = "look"; t.bub.put(["One minute, I pack it.", "Paper, string, ready.", "I put it in a bag for you."][t.seed % 3], 2.6)
		2:
			if C.t > 0: return
			C.ph = 3; t.sell.act = t.act; w.rig.hold("bag" if t.kind != "news" else "paper"); w.act = ""; _served("sold")
			if t.kind == "temple": w.go = Vector3(0, 0, 0.15); C.ph = 4
			else: w.go = Vector3(C.x + C.away * 15.0, 0, C.z)
		3: if w.go == Vector3.INF: _end_deal(t)
		4: if w.go == Vector3.INF: w.yaw = PI; w.act = "pray"; w.rig.hold(""); C.ph = 5; C.t = 5.0; _served("prayed"); Sfx.at("chirp", w.global_position, -8, 0.5)
		5: if C.t < 0: w.act = ""; w.go = Vector3(C.x + C.away * 15.0, 0, C.z); C.ph = 3
func _way(t: Dictionary, a: float, b: float, z: float) -> bool:
	for i in 9: var g: Vector3 = t.n.global_transform * Vector3(lerpf(a, b, i / 8.0), 0, z); if Nav.at(P, g) >= 0 or P.on_road(g, 0.0): return false
	return true
func _end_deal(t: Dictionary) -> void:
	var w = t.cust.w; t.folk.erase(w); if is_instance_valid(w): w.queue_free()
	t.erase("cust"); t.t = randf_range(6, 16)
## The first of the line goes in, comes out with a paper bag, the others move up and somebody new stands at the end.
func _queue(t: Dictionary) -> void:
	_n = t.n; for w in t.line: if is_instance_valid(w): w.position.y = 0.0 + gy(w.position.x, w.position.z) if Engine.get_process_frames() % 8 == 0 and w.go != Vector3.INF else w.position.y
	if t.t > 0: return
	t.t = randf_range(12, 17); var L: Array = t.line; if L.is_empty(): return
	if t.has("inside") and not is_instance_valid(t.inside): t.erase("inside")
	if t.has("inside"): var o: Interior.Person = t.inside; t.erase("inside"); o.position = Vector3(0, gy(0, -0.2), -0.2); o.show(); o.set_process(true); o.act = ""; o.rig.hold("bag"); o.player = null; o.go = Vector3(-t.sd * 13.0, 0, 1.2); o.pace = 1.2; t.get_or_add("gone", []).append(o); _served("queue"); if t.folk.find(o) < 0: t.folk.append(o)
	var f: Interior.Person = L.pop_front(); f.go = Vector3(0, 0, -0.6); f.pace = 1.0; for i in L.size(): L[i].go = Vector3(t.sd * (1.1 + i * 0.78), 0, -0.3); L[i].pace = 0.7
	get_tree().create_timer(2.4, false).timeout.connect(_inside.bind(t, f.get_instance_id()))
	for q in t.get("gone", []).duplicate():
		if not is_instance_valid(q): t.gone.erase(q)
		elif q.go == Vector3.INF or not q.visible: t.gone.erase(q); q.rig.hold(""); q.position = Vector3(t.sd * 12.0, 0, 0.8); q.show(); q.go = Vector3(t.sd * (1.1 + L.size() * 0.78), 0, -0.3); q.pace = 1.2; L.append(q); break
	if randf() < 0.5 and L.size() > 1: t.bub.queue_free(); t.bub = Bubble.on(L[1], 2.0); t.bub.put(["Is the doctor's paper needed?", "My tablet since ten years, and still they ask the name.", "One strip only, I am in a hurry!", "Please, let the old lady go first."][randi() % 4], 3.5)

# --- people who film ---------------------------------------------------------------------------------------------------------------
var _posted := -9999.0
## A crash in the street: one or two who stand near hold up the phone, and some seconds later everybody has seen it.
func crash(at: Vector3) -> void:
	var L: Array = main.traffic.people.filter(func(n): return is_instance_valid(n) and not n.dead and n.named == "" and n.state == "act" and n.brain.job != "police" and n.global_position.distance_to(at) < 24.0); if L.is_empty(): return
	L.sort_custom(func(a, b): return a.global_position.distance_to(at) < b.global_position.distance_to(at)); for n in L.slice(0, 2): n._start("film", null, at); _served("filming")
	L[0].bark("I have it on video!", 3.0); var now := Time.get_ticks_msec() / 1000.0; if now - _posted < 240.0: return
	_posted = now; var who: String = L[0].brain.name; var where := World.place_name(at); get_tree().create_timer(7.0, false).timeout.connect(_post_film.bind(who, where, at))
func _post_film(who: String, where: String, at := Vector3.INF) -> void:
	main.feed.event("crash", "crash%d" % int(House.clock() * 60), at, who)
	var n := randi_range(3, 90) * 100; main.town._news("Crash filmed near %s" % where, "%s held up the phone. %d people have watched it. Nobody is badly hurt." % [who, n]); Phone.msg("Street Talk", "%s posted a video: \"Crash near %s\". %d views, and everybody knows better who was at fault." % [who, where, n]); _served("posted")
## Two who fight in the street: those who stand near film it instead of helping, and post it.
var _fought := -9999.0
func fight(at: Vector3) -> void:
	var now := Time.get_ticks_msec() / 1000.0; if now - _fought < 150.0: return
	var L: Array = main.traffic.people.filter(func(n): return is_instance_valid(n) and not n.dead and n.named == "" and n.state in ["act", "watch", "film"] and n.brain.job != "police" and n.global_position.distance_to(at) < 26.0 and Feed.grown(n)); if L.is_empty(): return
	_fought = now; L.sort_custom(func(a, b): return a.global_position.distance_to(at) < b.global_position.distance_to(at)); for n in L.slice(0, 2): n._start("film", null, at); _served("filming")
	L[0].bark("Stop it, both of you! ... Wait, I am recording.", 3.5); main.feed.event("fight", "fight%d" % int(House.clock() * 60), at, L[0].brain.full); get_tree().create_timer(8.0, false).timeout.connect(_post_fight.bind(L[0].brain.name, World.place_name(at), at))
func _post_fight(who: String, where: String, at: Vector3) -> void:
	main.town._news("A fight near %s, filmed" % where, "%s posted it. Most comments ask both to say sorry and drink a tea." % who, at); Phone.msg("Street Talk", "%s posted a video: \"Fight near %s\". See it on Paaru." % [who, where]); _served("posted")

func _inside(t: Dictionary, id: int) -> void:
	var f := instance_from_id(id) as Interior.Person; if f == null or t.n == null: return
	f.hide(); f.set_process(false); t.folk.erase(f); t["inside"] = f

# --- the temple from inside, the passage under the road ---------------------------------------------------------------------------
func at_spot(q: Array) -> bool:
	match q[1]:
		"other": main.life.go_out(main.life.room.f.other)
		"bell":
			Sfx.play("complete", -8, 0.55); Sfx.play("lock", -6, 0.5); var b: Node3D = main.life.room.bell; if b: var tw := create_tween(); for k in 5: tw.tween_property(b, "rotation:z", 0.5 * pow(-0.7, k), 0.32)
			_served("bell")
		"pray":
			var had := ""; for id in ["marigold", "jasmine", "lotus"]: if Goods.count(id) > 0: had = id
			main.life._do("pray", 6.0, _prayed.bind(had))
		"prasad": if not _again("prasad", "One each", "The priest smiles. The line is long."): GameState.more["prasad"] = GameState.day; main.life.eat(0.2, 10); _served("prasad"); _toast("Sweet rice from the temple", "Warm, on a leaf, with cashew if you are lucky.")
		"round": main.life._do("greet", 5.0, func(): GameState.energy = minf(1.0, GameState.energy + 0.05); _toast("Three times round", "Always with the shrine on your right."))
		"tip": if main.life.pay(10, "Musician"): _toast("The flute goes on", "Down here every note comes back twice.")
		_: return false
	return true
func _prayed(had: String) -> void:
	GameState.energy = minf(1.0, GameState.energy + 0.12); main.living.heal(15); _served("pray")
	if had == "": _toast("It is quiet inside you", "The lamp does not even flicker."); return
	Goods.take(had); main.life.room.offer(); _toast("The priest lays your flowers before the lamp", "He gives you a little red powder and a kind word.")
## True, with a few words, when this was already done today.
func _again(k: String, a: String, b: String) -> bool:
	if int(GameState.more.get(k, -1)) != GameState.day: return false
	_toast(a, b); return true
