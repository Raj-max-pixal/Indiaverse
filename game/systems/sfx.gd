extends Node
const LOOPS := ["city", "waves", "night", "theme", "engine_auto", "engine_car", "engine_bus"]
var _s := {}
var _pool: Array[AudioStreamPlayer] = []
var _beds := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8: var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)
	for n in ["city", "waves", "night", "theme"]:
		var p := AudioStreamPlayer.new(); p.stream = stream(n); p.volume_db = -80; add_child(p); _beds[n] = p
func stream(n: String) -> AudioStream:
	if not _s.has(n):
		var w: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
		if n in LOOPS: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate)
		_s[n] = w
	return _s[n]
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	for p in _pool:
		if not p.playing: p.stream = stream(n); p.volume_db = db; p.pitch_scale = pitch; p.play(); return
func bed(n: String, level: float) -> void:
	var p: AudioStreamPlayer = _beds[n]; p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(level, 0.0002)), 0.08)
	if level > 0.001 and not p.playing: p.play()
	elif level <= 0.001 and p.playing and p.volume_db < -60: p.stop()
