class_name Salon
## The chair in front of the mirror: change the face with sliders, the hair, the beard and the body, look at it at once, pay only for what you keep.
## Everything is a number in GameState.more["face"] (-1..1 for each slider, see Wardrobe.FACE), so any later way of making a face only has to call put().
const PRICE := {"face": 500, "hair": 120, "beard": 60}
const TABS := [["face", "Change face"], ["hair", "Hair"], ["beard", "Beard"]]
static var tab := "face"
static var was := {}
static func book() -> Dictionary: return {"face": (GameState.more.get("face", {}) as Dictionary).duplicate(), "cut": String(GameState.more.get("cut", "")), "beard": String(GameState.more.get("beard", ""))}
static func start() -> void: was = book(); tab = "face"
## Sets the whole face at once from numbers: unknown names are left out, all others are kept between -1 and 1.
static func put(d: Dictionary, P: Player = null) -> void:
	var f := {}; for q in Wardrobe.FACE: if d.has(q[0]) and absf(float(d[q[0]])) > 0.02: f[q[0]] = snappedf(clampf(float(d[q[0]]), -1.0, 1.0), 0.05)
	if d.has("body") and absf(float(d.body)) > 0.02: f["body"] = snappedf(clampf(float(d.body), -1.0, 1.0), 0.1)
	if d.has("tone"): f["tone"] = clampi(int(d.tone), 0, People.TONES.size() - 1)
	GameState.more["face"] = f; if P: Goods.dress(P)
static func changed() -> int:      # what it costs
	var n := book(); var c := 0; if n.face.hash() != was.face.hash(): c += PRICE.face
	if n.cut != was.cut: c += PRICE.hair
	if n.beard != was.beard: c += PRICE.beard
	return c
static func back(P: Player) -> void:
	if was.is_empty(): return
	var same := changed() == 0; GameState.more["face"] = was.face.duplicate(); GameState.more["cut"] = was.cut; GameState.more["beard"] = was.beard; if not same: Goods.dress(P)
static func fill(S: Store, v: VBoxContainer) -> void:
	var P: Player = S.main.player; var h := HFlowContainer.new(); v.add_child(h); S._sub.text = "Move a slider and look in the mirror. A and D turn you round. You pay only for what you keep."
	for t in TABS:
		var b := Style.button(t[1], 17, func(): tab = t[0]; S.fill()); h.add_child(b); if t[0] == tab: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 12))
	for t in S._types: if t != "salon": h.add_child(Style.button(Goods.LABEL.get(t, GoodsNew.LABEL.get(t, t)), 17, func(): back(P); S._t = t; S.fill()))
	match tab:
		"face":
			var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 4); v.add_child(Style.label("Skin", 16, Style.DIM)); v.add_child(g)
			for i in People.TONES.size():
				var b := Style.button(" ", 15, func(): var d: Dictionary = book().face; d["tone"] = i; put(d, P); S.fill()); b.custom_minimum_size = Vector2(44, 34); g.add_child(b); var c: Color = People.TONES[i] * Color(0.86, 0.68, 0.55); c.a = 1; var on: bool = int(book().face.get("tone", -1)) == i; var bx := Style.box(c, 5, 6); bx.set_border_width_all(3 if on else 0); bx.border_color = Style.MARI; for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, bx)
			for q in Wardrobe.FACE + [["body", "Body", "slim", "broad"]]: _row(v, q, P, S)
			v.add_child(Style.button("As I was born", 16, func(): put({}, P); S.fill()))
		"hair": for k in Wardrobe.CUTS: _pick(v, Wardrobe.CUTS[k], "cut", k, P, S)
		"beard": for k in Wardrobe.BEARDS: _pick(v, Wardrobe.BEARDS[k], "beard", k, P, S)
	var c := changed(); if c > 0: var b := Style.button("Keep it · ₹%d" % c, 20, func(): keep(S)); b.name = "keep"; v.add_child(b); v.move_child(b, 1); v.add_child(Style.button("Back as it was", 16, func(): back(P); S.fill()))
static func keep(S: Store) -> bool:
	var c := changed(); if c <= 0: return true
	if not S.main.life.pay(c, "Salon"): return false
	was = book(); GameState.count("salon"); S.main.hud.toast("That is you now", "Not bad at all."); S.fill(); return true
static func _pick(v: Control, text: String, key: String, k: String, P: Player, S: Store) -> void:
	var f := func():
		GameState.more[key] = k; if key == "beard": Body.book().beard = 0.0
		Goods.dress(P); S.fill()
	var b := Style.button(text, 18, f); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(b); if String(GameState.more.get(key, "")) == k: b.add_theme_stylebox_override("normal", Style.box(Style.VERM, 5, 12))
static func _row(v: Control, q: Array, P: Player, S: Store) -> void:
	var r := HBoxContainer.new(); v.add_child(r); var a := Style.label(q[1], 16, Style.CREAM, false, 600); a.custom_minimum_size = Vector2(118, 0); r.add_child(a); var lo := Style.label(q[2], 13, Style.DIM); lo.custom_minimum_size = Vector2(56, 0); r.add_child(lo)
	var s := HSlider.new(); s.min_value = -1.0; s.max_value = 1.0; s.step = 0.05; s.value = float(book().face.get(q[0], 0.0)); s.custom_minimum_size = Vector2(190, 32); s.set_meta("id", q[0]); s.add_theme_stylebox_override("slider", Style.box(Color(Style.CREAM, 0.25), 3, 3)); s.add_theme_stylebox_override("grabber_area", Style.box(Style.MARI, 3, 3)); s.add_theme_stylebox_override("grabber_area_highlight", Style.box(Style.MARI, 3, 3)); r.add_child(s); r.add_child(Style.label(q[3], 13, Style.DIM))
	s.value_changed.connect(func(x: float): S.later(func(): var d: Dictionary = book().face; d[q[0]] = x; put(d, P)))
	s.drag_ended.connect(func(_c): S.later(S.fill))
