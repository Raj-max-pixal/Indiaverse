class_name Voice
## Speaks lines aloud with the voices already installed in Windows. Nothing is sent anywhere; without a voice it stays silent.
static var _all: Array = []
static var _asked := false
static func voices() -> Array:
	if not _asked:
		_asked = true; if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return _all
		var v := DisplayServer.tts_get_voices(); var pick := v.filter(func(q): return str(q.language).replace("-", "_").begins_with("en_IN")); if pick.is_empty(): pick = v.filter(func(q): return str(q.language).begins_with("en"))
		for q in pick: _all.append([q.id, str(q.name)])
	return _all
static func _woman(n: String) -> bool: return ["Heera", "Zira", "Hazel", "Susan", "Catherine", "Linda", "Female", "Neerja"].any(func(w): return n.contains(w))
## seed_ keeps one person's pitch and pace the same every time. loud 0..1. Talk to the player interrupts talk in the street.
static func say(t: String, seed_: int, woman: bool, loud := 1.0, first := false) -> void:
	if not Settings.v.voices or Settings.v.volume <= 0.01 or loud < 0.06 or voices().is_empty(): return
	if DisplayServer.tts_is_speaking() and not first: return
	var o := _all.filter(func(q): return _woman(q[1]) == woman); var hit := not o.is_empty(); if not hit: o = _all
	var h := absi(hash(seed_)); DisplayServer.tts_speak(t.replace("₹", "rupees "), o[h % o.size()][0], int(100 * loud * Settings.v.volume), (1.0 if hit else (1.35 if woman else 0.72)) * (0.88 + 0.24 * ((h / 7) % 100) / 100.0), 0.95 + 0.25 * ((h / 700) % 100) / 100.0, 0, first)
static func hush() -> void: if _asked and not _all.is_empty(): DisplayServer.tts_stop()
