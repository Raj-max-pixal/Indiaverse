class_name Bubble extends Node3D
## Words above a head. "script|how it sounds|meaning" becomes three lines; anything else is one line.
var text := ""
var _l: Array[Label3D] = []
static func on(n: Node3D, y: float) -> Bubble: var b := Bubble.new(); b.position.y = y; n.add_child(b); return b
func _ready() -> void:
	for q in [[44, 700, Style.CREAM], [31, 600, Style.MARI], [27, 500, Color(0.86, 0.84, 0.80)]]:
		var a := Label3D.new(); a.billboard = BaseMaterial3D.BILLBOARD_ENABLED; a.font = Style.font(false, q[1]); a.font_size = q[0]; a.outline_size = 14; a.pixel_size = 0.0056; a.no_depth_test = true; a.modulate = q[2]; a.outline_modulate = Style.INK; a.visibility_range_end = 20; a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; a.width = 620; a.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; add_child(a); _l.append(a)
func put(t: String, keep: float) -> void:
	text = t; var q := t.split("|"); var y := 26.0; visible = true
	for i in [2, 1, 0]:
		var on_: bool = i < q.size(); _l[i].visible = on_; if not on_: continue
		_l[i].text = q[i]; _l[i].offset = Vector2(0, y); var f := _l[i].font; y += f.get_multiline_string_size(q[i], HORIZONTAL_ALIGNMENT_CENTER, 620, _l[i].font_size).y + 2
	get_tree().create_timer(keep).timeout.connect(func(): if is_instance_valid(self) and text == t: visible = false)
