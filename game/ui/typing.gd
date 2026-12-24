class_name Typing extends CanvasLayer
## One line to type what you want to say.
var main: Node
var on := false
var _root := PanelContainer.new()
var _edit := LineEdit.new()
var _done := Callable()
func _ready() -> void:
	layer = 7; process_mode = Node.PROCESS_MODE_ALWAYS; _root.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.96), 8, 14)); add_child(_root); _root.anchor_left = 0.5; _root.anchor_right = 0.5; _root.anchor_top = 1; _root.anchor_bottom = 1; _root.offset_left = -360; _root.offset_right = 360; _root.offset_top = -84; _root.offset_bottom = -28; _root.hide()
	_edit.placeholder_text = "Type what you want to say, then press Enter"; _edit.max_length = 200; _edit.add_theme_font_override("font", Style.font(false, 600)); _edit.add_theme_font_size_override("font_size", 20); _edit.add_theme_color_override("font_color", Style.CREAM); _edit.add_theme_stylebox_override("normal", Style.box(Color(Style.PLUM, 0.9), 5, 12)); _edit.add_theme_stylebox_override("focus", Style.box(Color(Style.PLUM, 0.9), 5, 12)); _root.add_child(_edit); _edit.text_submitted.connect(send); _edit.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: _edit.accept_event(); close())
func open(f: Callable, hint := "") -> void: on = true; _done = f; _edit.text = ""; _edit.placeholder_text = hint if hint != "" else "Type what you want to say, then press Enter"; _root.show(); main.busy(true); _edit.grab_focus.call_deferred()
func close() -> void:
	if not on: return
	on = false; _root.hide(); _edit.release_focus(); if main.state == main.PLAY: main.busy(false)
func send(t: String) -> void: var f := _done; close(); if t.strip_edges() != "" and f.is_valid(): f.call(t.strip_edges())
