extends Node
const LOOPS := ["city", "waves", "night", "theme", "wind", "rain", "under", "engine_auto", "engine_car", "engine_bus", "engine_prop", "engine_jet", "train", "song_beat", "song_flute", "song_night", "song_chase", "song_dawn", "song_tense", "siren", "siren_amb", "heli", "fire", "crowd", "cheer", "procession", "club", "drill", "temple_chant", "temple_music", "farewell"]
var _s := {}
var _pool: Array[AudioStreamPlayer] = []
var _beds := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8: var p := AudioStreamPlayer.new(); add_child(p); _pool.append(p)
	for n in ["city", "waves", "night", "theme", "wind", "rain", "under"]:
		var p := AudioStreamPlayer.new(); p.stream = stream(n); p.volume_db = -80; add_child(p); _beds[n] = p
func stream(n: String) -> AudioStream:
	if not _s.has(n):
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % n): var o: AudioStream = load("res://assets/audio/%s.ogg" % n) if ResourceLoader.exists("res://assets/audio/%s.ogg" % n) else null; _s[n] = o; return o      # long pieces are ogg
		var w: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
		if n in LOOPS: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate)
		_s[n] = w
	return _s[n]
func play(n: String, db := 0.0, pitch := 1.0) -> void:
	for p in _pool:
		if not p.playing: p.stream = stream(n); p.volume_db = db; p.pitch_scale = pitch; p.play(); return
var _at: Array[AudioStreamPlayer3D] = []
func at(n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void:     # a sound somewhere in the street
	if _at.is_empty(): for i in 8: var q := AudioStreamPlayer3D.new(); q.unit_size = 5; q.max_distance = 45; add_child(q); _at.append(q)
	for q in _at: if not q.playing: q.global_position = p; q.stream = stream(n); q.volume_db = db; q.pitch_scale = pitch; q.play(); return
func bed(n: String, level: float) -> void:
	var p: AudioStreamPlayer = _beds[n]; p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(level, 0.0002)), 0.08)
	if level > 0.001 and not p.playing: p.play()
	elif level <= 0.001 and p.playing and p.volume_db < -60: p.stop()
