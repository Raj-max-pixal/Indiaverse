class_name Style
## Hand-painted-signboard look: ink, marigold, vermilion, sea teal.
const INK := Color("180e15"); const PLUM := Color("35152a"); const MARI := Color("ffb81f"); const VERM := Color("e4432d"); const TEAL := Color("1fa89a"); const CREAM := Color("fff3dc"); const DIM := Color("cbb8a8")
static var _f := {}
static func font(display := false, w := 500) -> Font:
	var k := "%s%d" % [display, w]
	if not _f.has(k): var v := FontVariation.new(); v.base_font = load("res://assets/fonts/%s.ttf" % ("BalooThambi2" if display else "AnekTamil")); v.fallbacks = ["AnekMalayalam", "AnekKannada", "AnekTelugu", "AnekDevanagari"].map(func(n): return load("res://assets/fonts/%s.ttf" % n)) as Array[Font]; v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}; _f[k] = v
	return _f[k]
static func box(c: Color, r := 6, pad := 12, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * 0.5; s.content_margin_bottom = pad * 0.5; s.border_color = border; s.set_border_width_all(bw); return s
static func label(t: String, size := 18, c := CREAM, display := false, w := 500) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(display, w)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); return l
static func button(t: String, size := 20, cb := Callable()) -> Button:
	var b := Button.new(); b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", font(false, 600)); b.add_theme_font_size_override("font_size", size)
	for q in [["normal", box(Color(INK, 0.0), 5, 16)], ["hover", box(MARI, 5, 16)], ["focus", box(Color.TRANSPARENT, 5, 16, MARI, 2)], ["pressed", box(VERM, 5, 16)], ["disabled", box(Color.TRANSPARENT, 5, 16)]]: b.add_theme_stylebox_override(q[0], q[1])
	b.add_theme_color_override("font_color", CREAM); b.add_theme_color_override("font_hover_color", INK); b.add_theme_color_override("font_focus_color", CREAM); b.add_theme_color_override("font_pressed_color", CREAM); b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.35))
	if cb.is_valid(): b.pressed.connect(func(): Sfx.play("click", -10); cb.call())
	return b
