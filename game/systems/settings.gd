extends Node
## Persistent options + graphics presets. Everything here takes effect immediately.
signal changed
const PATH := "user://settings.cfg"
const PRESETS := {
	"LOW": {"target_height": 900, "shadows": 1, "view_chunks": 1, "detail_range": 65.0, "npcs": 14, "traffic": 7, "texture": 1, "msaa": 0, "glow": false},
	"MEDIUM": {"target_height": 1080, "shadows": 2, "view_chunks": 2, "detail_range": 100.0, "npcs": 24, "traffic": 12, "texture": 1, "msaa": 1, "glow": true},
	"HIGH": {"target_height": 1440, "shadows": 3, "view_chunks": 3, "detail_range": 150.0, "npcs": 38, "traffic": 16, "texture": 2, "msaa": 2, "glow": true},
	"ULTRA": {"target_height": 2160, "shadows": 3, "view_chunks": 4, "detail_range": 220.0, "npcs": 60, "traffic": 22, "texture": 2, "msaa": 2, "glow": true},
}
var v := {
	"preset": "LOW", "target_height": 900, "shadows": 1, "view_chunks": 1, "detail_range": 65.0, "npcs": 14, "traffic": 7, "texture": 1, "msaa": 0, "glow": false,
	"adaptive": true, "vsync": true, "show_fps": true, "fullscreen": true, "fov": 68.0, "mouse_sens": 1.0, "invert_y": false, "volume": 0.8, "music": 0.6,
	"control_mode": 0, "cam_index": 0, "cam_enabled": false, "cam_preview": true, "cam_sensitivity": 1.0, "cam_confidence": 0.6, "cam_hands": true, "cam_face": false, "stealth_turn": false, "voices": true, "local_talk": true, "weather": 0,
}
var persist := true
var _adapt := 1.0
var _slow := 0.0
var _fast := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in v:
			var x = c.get_value("settings", k, v[k])
			if typeof(x) == typeof(v[k]): v[k] = x
	var args := OS.get_cmdline_user_args(); if "--ultra" in args and not v.preset in ["HIGH", "ULTRA", "CUSTOM"]: v.preset = "ULTRA"; v.merge(PRESETS.ULTRA, true)
	if args.size() > 0 and args != PackedStringArray(["--ultra"]): persist = false   # tests never touch the player's options
	apply.call_deferred()

func put(key: String, value) -> void:
	v[key] = value
	if PRESETS.LOW.has(key): v.preset = "CUSTOM"
	apply()

func use_preset(n: String) -> void:
	v.preset = n; v.merge(PRESETS[n], true); _adapt = 1.0; apply()

func apply() -> void:
	var w := get_window()
	if DisplayServer.get_name() != "headless":
		if persist:
			var want := Window.MODE_FULLSCREEN if v.fullscreen else Window.MODE_WINDOWED
			if w.mode != want: w.mode = want
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	_scale()
	w.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][v.msaa]
	w.mesh_lod_threshold = [6.0, 3.0, 1.5, 1.0][v.shadows]
	w.texture_mipmap_bias = [1.0, 0.0, -0.4][v.texture]
	RenderingServer.directional_shadow_atlas_set_size([256, 1024, 2048, 4096][v.shadows], true)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v.volume, 0.0001)))
	if persist:
		var c := ConfigFile.new()
		for k in v: c.set_value("settings", k, v[k])
		c.save(PATH)
	changed.emit()

func _scale() -> void:
	var h := float(get_window().size.y)
	get_window().scaling_3d_scale = clampf(float(v.target_height) / maxf(h, 1.0), 0.25, 1.0) * _adapt

func _process(dt: float) -> void:
	# Adaptive resolution: drop the 3D render scale when under 30 FPS, recover above 50.
	if not v.adaptive: 
		if _adapt != 1.0: _adapt = 1.0; _scale()
		return
	var fps := Engine.get_frames_per_second()
	_slow = _slow + dt if fps < 30 and fps > 1 else 0.0
	_fast = _fast + dt if fps > 50 else 0.0
	if _slow > 2.0 and _adapt > 0.6: _adapt = maxf(_adapt - 0.1, 0.6); _slow = 0.0; _scale()
	elif _fast > 6.0 and _adapt < 1.0: _adapt = minf(_adapt + 0.1, 1.0); _fast = 0.0; _scale()
