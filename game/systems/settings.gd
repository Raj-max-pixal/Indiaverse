extends Node
## Persistent options + graphics presets. Everything here takes effect immediately.
signal changed
const PATH := "user://settings.cfg"
const PRESETS := {
	"LOW": {"target_height": 900, "shadows": 1, "view_chunks": 1, "detail_range": 65.0, "npcs": 14, "traffic": 7, "texture": 1, "msaa": 1, "glow": true},
	"MEDIUM": {"target_height": 1080, "shadows": 2, "view_chunks": 2, "detail_range": 100.0, "npcs": 24, "traffic": 12, "texture": 1, "msaa": 1, "glow": true},
	"HIGH": {"target_height": 1440, "shadows": 3, "view_chunks": 3, "detail_range": 150.0, "npcs": 38, "traffic": 16, "texture": 2, "msaa": 2, "glow": true},
	"ULTRA": {"target_height": 2160, "shadows": 4, "view_chunks": 5, "detail_range": 340.0, "npcs": 80, "traffic": 28, "texture": 2, "msaa": 2, "glow": true},
}
var v := {
	"film": true,
	"preset": "LOW", "target_height": 900, "shadows": 1, "view_chunks": 1, "detail_range": 65.0, "npcs": 14, "traffic": 7, "texture": 1, "msaa": 1, "glow": true, "auto": true, "auto_top": 2,
	"adaptive": true, "vsync": true, "show_fps": true, "fullscreen": true, "fov": 68.0, "mouse_sens": 1.0, "invert_y": false, "volume": 0.8, "music": 0.6,
	"control_mode": 0, "cam_index": 0, "cam_enabled": false, "cam_preview": true, "cam_sensitivity": 1.0, "cam_confidence": 0.6, "cam_hands": true, "cam_face": false, "stealth_turn": false, "voices": true, "local_talk": true, "weather": 0,
	"rides": true, "hours": true, "events": true, "attacks": true, "local_ai": true,
}
var persist := true
var _adapt := 1.0
var _drops := 0
var _slow := 0.0
var _fast := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in v:
			var x = c.get_value("settings", k, v[k])
			if typeof(x) == typeof(v[k]): v[k] = x
	if PRESETS.has(v.preset): v.merge(PRESETS[v.preset], true)      # presets get better with new versions
	if Web.on() and c.get_value("web", "set", 0) < 2:      # browsers draw slower than the Windows version: start light, everything can be raised in Settings
		v.fullscreen = false; v.preset = "CUSTOM"; var phone := OS.has_feature("web_android") or OS.has_feature("web_ios")
		v.merge({"target_height": 540 if phone else 720, "shadows": 0 if phone else 1, "view_chunks": 1, "detail_range": 40.0 if phone else 55.0, "npcs": 7 if phone else 10, "traffic": 4 if phone else 5, "texture": 0 if phone else 1, "msaa": 0, "glow": false}, true)
	var args := OS.get_cmdline_user_args(); if "--ultra" in args and not v.preset in ["HIGH", "ULTRA", "CUSTOM"]: v.preset = "ULTRA"; v.merge(PRESETS.ULTRA, true)
	if args.size() > 0 and args != PackedStringArray(["--ultra"]): persist = false   # tests never touch the player's options
	apply.call_deferred()

func put(key: String, value) -> void:
	v[key] = value
	if PRESETS.LOW.has(key): v.preset = "CUSTOM"; v.auto = false
	if key == "auto" and value: v.auto_top = 2; if v.preset not in STEPS: v.preset = "LOW"; v.merge(PRESETS.LOW, true)
	apply()

func use_preset(n: String) -> void:
	v.preset = n; v.auto = false; v.merge(PRESETS[n], true); _adapt = 1.0; _drops = 0; apply()

func apply() -> void:
	var w := get_window()
	if DisplayServer.get_name() != "headless":
		if persist:
			var want := Window.MODE_FULLSCREEN if v.fullscreen else Window.MODE_WINDOWED
			if w.mode != want: w.mode = want
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	_scale()
	w.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][v.msaa]
	w.mesh_lod_threshold = [6.0, 3.0, 1.5, 1.0, 0.5][v.shadows]
	w.texture_mipmap_bias = [0.5, -0.35, -0.6][v.texture]
	RenderingServer.directional_shadow_atlas_set_size([256, 2048, 2048, 4096, 8192][v.shadows], v.shadows < 4)
	if DayNight.rich(): _rich(v.shadows)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v.volume, 0.0001)))
	if persist:
		var c := ConfigFile.new()
		for k in v: c.set_value("settings", k, v[k])
		if Web.on(): c.set_value("web", "set", 2)
		c.save(PATH)
	changed.emit()

func _scale() -> void:
	var h := float(get_window().size.y)
	var w := get_window(); var k := clampf(float(v.target_height) / maxf(h, 1.0), 0.25, 2.0 if v.target_height >= 2160 else 1.0) * _adapt      # 4K is drawn in full and scaled down on a smaller screen
	w.scaling_3d_scale = k; if not DayNight.rich(): return
	w.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if k < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR; w.use_taa = k >= 0.99 and k < 1.3; w.use_debanding = true
## Gaming PCs: how finely light, contact shadows and reflections are computed.
func _rich(q: int) -> void:
	var R := RenderingServer; var top := q >= 4; R.directional_soft_shadow_filter_set_quality(R.SHADOW_QUALITY_SOFT_ULTRA if top else R.SHADOW_QUALITY_SOFT_HIGH); R.positional_soft_shadow_filter_set_quality(R.SHADOW_QUALITY_SOFT_HIGH if top else R.SHADOW_QUALITY_SOFT_MEDIUM)
	R.environment_set_ssao_quality(R.ENV_SSAO_QUALITY_ULTRA if top else R.ENV_SSAO_QUALITY_MEDIUM, not top, 0.5, 3, 60, 340); R.environment_set_ssil_quality(R.ENV_SSIL_QUALITY_HIGH if top else R.ENV_SSIL_QUALITY_MEDIUM, not top, 0.5, 4, 50, 300)
	R.environment_set_sdfgi_ray_count(R.ENV_SDFGI_RAY_COUNT_64 if top else R.ENV_SDFGI_RAY_COUNT_16); R.gi_set_use_half_resolution(not top); R.environment_set_volumetric_fog_volume_size(128 if top else 64, 128 if top else 64); R.camera_attributes_set_dof_blur_quality(R.DOF_BLUR_QUALITY_HIGH if top else R.DOF_BLUR_QUALITY_LOW, true); R.camera_attributes_set_dof_blur_bokeh_shape(R.DOF_BOKEH_CIRCLE)

## Finds the best picture this computer can hold: a smooth half minute earns the next preset, a slow one goes back for good.
const STEPS := ["LOW", "MEDIUM", "HIGH"]
var _good := 0.0
var _bad := 0.0
signal picked(preset: String)
func _auto(dt: float, fps: float) -> void:
	var at := STEPS.find(v.preset); if at < 0: return
	_good = _good + dt if fps > 54 and _adapt >= 1.0 else maxf(0.0, _good - dt * 2.0); _bad = _bad + dt if fps < 31 and fps > 1 else maxf(0.0, _bad - dt)
	var to := at
	if _good > 30.0 and at < mini(v.auto_top, 2): to = at + 1
	elif _bad > 8.0 and at > 0: to = at - 1; v.auto_top = to
	if to == at: return
	_good = 0.0; _bad = 0.0; use_preset(STEPS[to]); v.auto = true; apply(); picked.emit(STEPS[to])
func _process(dt: float) -> void:
	if v.auto and persist and not Web.on() and dt < 1.0 and not get_tree().paused and get_tree().get_first_node_in_group("player") and World.P: _auto(dt, Engine.get_frames_per_second())
	# Adaptive resolution: drop the 3D render scale when under 30 FPS, recover above 50.
	if not v.adaptive: 
		if _adapt != 1.0: _adapt = 1.0; _scale()
		return
	var fps := Engine.get_frames_per_second()
	_slow = _slow + dt if fps < 30 and fps > 1 else 0.0
	_fast = _fast + dt if fps > 50 else 0.0
	# Every change of size stops the picture for a moment, so it goes down in two big steps and comes back only while that has been working.
	if _slow > 2.5 and _adapt > 0.65: _adapt = 0.8 if _adapt > 0.85 else 0.65; _slow = 0.0; _drops += 1; _scale()
	elif _fast > 20.0 and _adapt < 1.0 and _drops < 3: _adapt = 0.8 if _adapt < 0.75 else 1.0; _fast = 0.0; _scale()
