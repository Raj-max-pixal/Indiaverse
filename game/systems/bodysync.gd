extends Node
## Receives BodySync tracking from the local vision process (127.0.0.1 only).
signal gesture(name: String)
signal status_changed(text: String)
signal preview(tex: ImageTexture)
const PORT_IN := 47800
const PORT_OUT := 47801
const TIMEOUT := 1.2
var status := "Off"
var held := {}
var walk := 0.0
var wheel := 0.0
var wheel_valid := false
var drive := 0                # 1 hands on the wheel, -1 both hands up: brake and reverse
var head := Vector2.ZERO
var arms := {}               # "lu","lf","ru","rf" -> Vector3 in body space (x = player's left, y up, z forward)
var fists := {"l": false, "r": false}
var confidence := 0.0
var fps := 0.0
var calibrated := false
var counts := {}
var _udp := PacketPeerUDP.new()
var _out := PacketPeerUDP.new()
var _last := -99.0
var _hello := -99.0
var _pid := -1
var _retry := 0.0
var _seq := -1
var _session := ""
var _want := false
var _ping := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out.set_dest_address("127.0.0.1", PORT_OUT)

func now() -> float: return Time.get_ticks_msec() / 1000.0
func tracking() -> bool: return now() - _last < TIMEOUT and confidence >= 0.35
func linked() -> bool: return now() - _hello < 3.0

func start() -> void:
	if Web.on(): Settings.v.cam_enabled = false; _status("The webcam controls need the Windows version."); return
	_want = true; Settings.v.cam_enabled = true
	if not _udp.is_bound() and _udp.bind(PORT_IN, "127.0.0.1", 1 << 20) != OK:
		_status("Port %d is busy. Close other copies of INDIAVERSE." % PORT_IN); return
	if not linked() and not OS.is_process_running(_pid): _launch()
	push_config()

func stop() -> void:
	_want = false; Settings.v.cam_enabled = false; send({"cmd": "quit"}); _clear(); _status("Off"); _pid = -1

func _launch() -> void:
	var base := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var dir := base.path_join("vision-ai"); var win := OS.get_name() == "Windows"
	var py := ""
	for c in ([dir.path_join("runtime/python.exe"), dir.path_join(".venv/Scripts/python.exe")] if win else [dir.path_join(".venv/bin/python")]):
		if FileAccess.file_exists(c): py = c; break
	if py == "": _status("Webcam add-on not installed. See vision-ai/README.md. Keyboard controls still work."); return
	_pid = OS.create_process(py, ["-I", dir.path_join("main.py"), "--camera", str(Settings.v.cam_index), "--supervised"])
	_status("Starting camera…" if _pid > 0 else "Could not start the webcam add-on.")

func send(d: Dictionary) -> void: _out.put_packet(JSON.stringify(d).to_utf8_buffer())
func push_config() -> void:
	send({"cmd": "config", "camera": Settings.v.cam_index, "sensitivity": Settings.v.cam_sensitivity, "confidence": Settings.v.cam_confidence, "preview": Settings.v.cam_preview, "hands": Settings.v.cam_hands, "face": Settings.v.cam_face or Settings.v.stealth_turn, "stealth": Settings.v.stealth_turn})
func calibrate() -> void: send({"cmd": "calibrate"})
func _status(s: String) -> void:
	if s != status: status = s; status_changed.emit(s)
func _clear() -> void: held = {}; walk = 0.0; wheel_valid = false; drive = 0; arms = {}; head = Vector2.ZERO; confidence = 0.0

func _process(dt: float) -> void:
	if not _udp.is_bound(): return
	_ping += dt
	if _want and _ping > 1.0: _ping = 0.0; send({"cmd": "ping"})
	while _udp.get_available_packet_count() > 0:
		var p := _udp.get_packet()
		if _udp.get_packet_ip() != "127.0.0.1": continue
		if p.size() > 4 and p.slice(0, 4).get_string_from_ascii() == "IVJ1": _show(p.slice(4))
		else: _parse(p.get_string_from_utf8())
	if now() - _last > TIMEOUT and (held.size() > 0 or walk > 0 or wheel_valid or arms.size() > 0): _clear()
	if _want and not linked():
		_retry += dt
		if _retry > 4.0:
			_retry = 0.0
			if _hello > 0: _status("Webcam lost. Reconnecting… keyboard is active.")
			if not OS.is_process_running(_pid): _launch()
			push_config()

func _show(b: PackedByteArray) -> void:
	var im := Image.new()
	if im.load_jpg_from_buffer(b) == OK: preview.emit(ImageTexture.create_from_image(im))

func _v3(a) -> Vector3: return Vector3(a[0], a[1], a[2]) if a is Array and a.size() == 3 else Vector3.DOWN

func _parse(s: String) -> void:
	var d = JSON.parse_string(s)
	if not d is Dictionary or d.get("v") != 1: return
	if _hello < 0 or now() - _hello > 3.0 or d.get("session", "") != _session: _seq = -1; _session = d.get("session", ""); push_config.call_deferred()
	_hello = now()
	if d.has("status"): _status(str(d.status))
	if d.get("t") != "state": return
	var q := int(d.get("seq", 0))
	if q <= _seq: return
	_seq = q; _last = now(); confidence = float(d.get("conf", 0)); fps = float(d.get("fps", 0)); calibrated = bool(d.get("cal", false))
	held = d.get("held", {}); walk = clampf(float(d.get("walk", 0)), 0, 1)
	wheel_valid = d.get("wheel") != null; wheel = clampf(float(d.wheel), -1, 1) if wheel_valid else 0.0
	drive = int(d.get("drive", 1 if wheel_valid else 0)); var h = d.get("head", [0, 0]); head = Vector2(h[0], h[1])
	arms = {}
	for k in d.get("arms", {}): arms[k] = _v3(d.arms[k])
	var f = d.get("fists", [false, false]); fists = {"l": f[0], "r": f[1]}
	for g in d.get("events", []): counts[g] = counts.get(g, 0) + 1; gesture.emit(str(g))

func _exit_tree() -> void:
	if _want: send({"cmd": "quit"})
