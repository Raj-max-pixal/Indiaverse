class_name Recorder extends CanvasLayer
## Makes a real film file of what you play, with sound: F9 starts and stops. The film is an AVI that every player and phone app opens.
## Nothing is sent anywhere. The pictures are pressed on other processor threads, so that the game itself only has to fetch them.
const DIR := "user://videos/"
const FPS := 15
const LONGEST := 300.0
const WIDE := 854
var main: Node
var on := false
var path := ""
var frames := 0
var _f: FileAccess
var _index: Array = []          # [kind, offset, size]
var _jobs: Array = []           # [task id, frame number]
var _done := {}
var _next := 0
var _t := 0.0
var _long := 0.0
var _size := Vector2i(854, 480)
var _movi := 0
var _biggest := 0
var _lock := Mutex.new()
var _rec: AudioEffectRecord
var _bus := 0
var _dot := Label.new()
func _ready() -> void:
	layer = 9; process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_dot); _dot.add_theme_font_override("font", Style.font(false, 800)); _dot.add_theme_font_size_override("font_size", 20); _dot.add_theme_color_override("font_color", Color(1, 0.25, 0.2)); _dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); _dot.add_theme_constant_override("outline_size", 6); _dot.position = Vector2(24, 8); _dot.hide()
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F9 and not Web.on() and main.state == main.PLAY: toggle(); get_viewport().set_input_as_handled()
func toggle() -> void:
	if on: stop()
	else: start()
func start() -> void:
	DirAccess.make_dir_recursive_absolute(DIR); path = DIR + "mazindi_%s.avi" % Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"); _f = FileAccess.open(path, FileAccess.WRITE)
	if _f == null: GameState.toast.emit("No film", "The file could not be made. Is the disk full?"); return
	var s := get_viewport().get_visible_rect().size; _size = Vector2i(WIDE, int(WIDE * s.y / maxf(1.0, s.x)) / 2 * 2); frames = 0; _index.clear(); _jobs.clear(); _done.clear(); _next = 0; _t = 0; _long = 0; _biggest = 0
	_rec = AudioEffectRecord.new(); _rec.format = AudioStreamWAV.FORMAT_16_BITS; AudioServer.add_bus_effect(0, _rec); _rec.set_recording_active(true); _head(0, 0, 0); _movi = _f.get_position(); on = true; _dot.show()
func _process(dt: float) -> void:
	if not on: return
	_long += dt; _t += dt; _dot.text = "● REC  %d:%02d   F9 stops" % [int(_long) / 60, int(_long) % 60]; _dot.modulate.a = 1.0 if fmod(_long, 1.0) < 0.6 else 0.45
	_write_ready()
	# as many pictures as time has passed, so that the film is never too fast on a slow computer
	var due := int(_long * FPS) - frames
	if due > 0 and _jobs.size() < 8:
		var im := _picture(); if im:
			var id := frames; frames += due; var job := WorkerThreadPool.add_task(_press.bind(im, id, due)); _jobs.append(job)
	if _long > LONGEST: stop()
func _picture() -> Image:
	var t := get_viewport().get_texture(); return t.get_image() if t else null
func _press(im: Image, id: int, times: int) -> void:
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGB8); im.resize(_size.x, _size.y, Image.INTERPOLATE_BILINEAR); var d := im.save_jpg_to_buffer(0.82); _lock.lock(); _done[id] = [d, times]; _lock.unlock()
func _write_ready() -> void:
	while not _jobs.is_empty() and WorkerThreadPool.is_task_completed(_jobs[0]): WorkerThreadPool.wait_for_task_completion(_jobs.pop_front())
	_lock.lock(); var L := []
	while _done.has(_next): L.append(_done[_next]); var n: int = _done[_next][1]; _done.erase(_next); _next += n
	_lock.unlock()
	for q in L:
		_chunk("00dc", q[0]); _biggest = maxi(_biggest, q[0].size())
		for i in q[1] - 1: _index.append(_empty())     # an empty entry means: show the last picture again
func _empty() -> Array: var o := _f.get_position() - _movi + 4; _f.store_buffer("00dc".to_ascii_buffer()); _f.store_32(0); return ["00dc", o, 0]
func _chunk(k: String, d: PackedByteArray) -> void:
	_index.append([k, _f.get_position() - _movi + 4, d.size()]); _f.store_buffer(k.to_ascii_buffer()); _f.store_32(d.size()); _f.store_buffer(d); if d.size() % 2: _f.store_8(0)
func stop() -> void:
	if not on: return
	on = false; _dot.hide(); for j in _jobs: WorkerThreadPool.wait_for_task_completion(j)
	_jobs.clear(); _write_ready(); _rec.set_recording_active(false); var w: AudioStreamWAV = _rec.get_recording(); for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1): if AudioServer.get_bus_effect(0, i) == _rec: AudioServer.remove_bus_effect(0, i)
	var rate := 0; var bytes := 0
	if w and w.data.size() > 0:
		rate = w.mix_rate; var d := w.data; var st := 4 if w.stereo else 2; if not w.stereo: rate = -rate
		var one := absi(rate) / 2 * st; for i in range(0, d.size(), one): _chunk("01wb", d.slice(i, mini(d.size(), i + one)))
		bytes = d.size()
	var end := _f.get_position(); _f.store_buffer("idx1".to_ascii_buffer()); _f.store_32(_index.size() * 16)
	for q in _index: _f.store_buffer(String(q[0]).to_ascii_buffer()); _f.store_32(16); _f.store_32(q[1]); _f.store_32(q[2])
	var all := _f.get_position(); _f.seek(0); _head(all, end - _movi, rate, bytes); _f.close(); GameState.toast.emit("Film saved", "%d seconds. Phone, Photos, “Open the films”." % int(_long)); GameState.count("film")
## The head of the file. Written once with zeros and again at the end, when the lengths are known.
func _head(all: int, movi: int, rate: int, sound := 0) -> void:
	var a := func(t: String) -> void: _f.store_buffer(t.to_ascii_buffer())
	var st := 4 if rate >= 0 else 2; var hz := maxi(8000, absi(rate)); var n := _next; a.call("RIFF"); _f.store_32(maxi(0, all - 8)); a.call("AVI "); a.call("LIST"); _f.store_32(4 + 64 + 124 + 100); a.call("hdrl")
	a.call("avih"); _f.store_32(56); for v in [1000000 / FPS, _biggest * FPS + hz * st, 0, 0x10, n, 0, 2 if sound > 0 else 1, _biggest, _size.x, _size.y, 0, 0, 0, 0]: _f.store_32(v)
	a.call("LIST"); _f.store_32(116); a.call("strl"); a.call("strh"); _f.store_32(56); a.call("vids"); a.call("MJPG"); for v in [0, 0, 0, 1, FPS, 0, n, _biggest, 0xFFFFFFFF, 0]: _f.store_32(v)
	_f.store_16(0); _f.store_16(0); _f.store_16(_size.x); _f.store_16(_size.y); a.call("strf"); _f.store_32(40); for v in [40, _size.x, _size.y]: _f.store_32(v)
	_f.store_16(1); _f.store_16(24); a.call("MJPG"); for v in [_size.x * _size.y * 3, 0, 0, 0, 0]: _f.store_32(v)
	a.call("LIST"); _f.store_32(92); a.call("strl"); a.call("strh"); _f.store_32(56); a.call("auds"); for v in [0, 0, 0, 0, st, hz * st, 0, sound / st, hz * st / 2, 0xFFFFFFFF, st]: _f.store_32(v)
	for i in 4: _f.store_16(0)
	a.call("strf"); _f.store_32(16); _f.store_16(1); _f.store_16(st / 2); _f.store_32(hz); _f.store_32(hz * st); _f.store_16(st); _f.store_16(16)
	a.call("LIST"); _f.store_32(movi + 4); a.call("movi")
