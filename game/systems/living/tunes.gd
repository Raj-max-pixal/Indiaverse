class_name Tunes extends CanvasLayer
## The car radio and the phone's music: own songs of the game, one style for each part of the country, and the player's own files from the folder "My music".
## Own files are only read and played on this computer. Nothing is copied, sent or shared.
const RADIO := {"radio_ta": ["Marina Mela", "Tamil"], "radio_ta2": ["Kaveri Kaatru", "Tamil"], "radio_kn": ["Kempu Mannu", "Kannada"], "radio_ml": ["Kayal Mazha", "Malayalam"], "radio_te": ["Godavari Galli", "Telugu"], "radio_hi": ["Purani Dilli ki Shaam", "Hindi"], "radio_pa": ["Sarson de Khet", "Punjabi"], "radio_en": ["Windows Down", "English"], "radio_en2": ["Coast Road", "English"]}
const LOCAL := {"Tamil Nadu": ["radio_ta", "radio_ta2"], "Puducherry": ["radio_ta2", "radio_ta"], "Karnataka": ["radio_kn"], "Kerala": ["radio_ml"], "Telangana": ["radio_te"], "Andhra Pradesh": ["radio_te"], "Punjab": ["radio_pa"], "Delhi": ["radio_hi", "radio_pa"]}
const OLD := [["Kumari Beat", "song_beat"], ["Monsoon Flute", "song_flute"], ["Highway Night", "song_night"], ["Mazindi theme", "theme"], ["Sea waves", "waves"], ["Rain on the roof", "rain"]]
static var mine: Array = []              # full paths of the player's own songs
var card := PanelContainer.new()
var _name := Style.label("", 20, Style.CREAM, false, 700)
var _from := Style.label("", 14, Style.MARI)
var _t := 0.0

func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; card.add_theme_stylebox_override("panel", Style.box(Color(Style.INK, 0.82), 6, 12)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); card.add_child(v); v.add_child(_from); v.add_child(_name); add_child(card); card.hide(); card.mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(dt: float) -> void: if _t > 0.0: _t -= dt; card.modulate.a = clampf(minf(_t * 2.0, (6.0 - _t) * 4.0), 0.0, 1.0); card.visible = _t > 0.0
## The name of the song stands above the small map when it begins.
func announce(id: String, map: Control) -> void:
	_name.text = title(id); _from.text = station(id); _t = 6.0; card.show(); card.reset_size(); var r := map.get_global_rect(); var size := card.get_combined_minimum_size(); var vp := card.get_viewport_rect().size
	card.position = Vector2(clampf(r.position.x, 8.0, maxf(8.0, vp.x - size.x - 8.0)), r.position.y - size.y - 10.0 if r.position.y > size.y + 14.0 else r.end.y + 10.0)
static func title(id: String) -> String:
	if RADIO.has(id): return RADIO[id][0]
	for q in OLD: if q[1] == id: return q[0]
	return id.get_file().get_basename().replace("_", " ").left(44)
static func station(id: String) -> String: return "Radio Mazindi · " + String(RADIO[id][1]) if RADIO.has(id) else ("Your own song" if id.is_absolute_path() else "Mazindi music")
## The stations of a state: its own language first, then Hindi, English, the rest, and your own songs.
static func stations(state: String) -> Array:
	var o: Array = LOCAL.get(state, ["radio_hi"]).duplicate(); for k in ["radio_hi", "radio_en", "radio_en2", "song_beat", "song_flute", "song_night"]: if not k in o: o.append(k)
	return o + mine
static func every() -> Array: return RADIO.keys() + OLD.map(func(q): return q[1])
static func folder() -> String: var d := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC); return (d if d != "" else OS.get_user_data_dir()).path_join("MAZINDI My music")
## Looks for songs. The folder itself is made only when the player opens the page "My music".
static func find(make := false) -> Array:
	mine.clear(); if Web.on(): return mine
	var d := folder(); if make and not DirAccess.dir_exists_absolute(d): DirAccess.make_dir_recursive_absolute(d)
	if not DirAccess.dir_exists_absolute(d): return mine
	var L := Array(DirAccess.get_files_at(d)); L.sort(); for f in L: if String(f).get_extension().to_lower() in ["mp3", "ogg", "wav"] and mine.size() < 300: mine.append(d.path_join(f))
	return mine
static func load_(id: String) -> AudioStream:
	if RADIO.has(id): return load("res://assets/audio/%s.ogg" % id)
	if not id.is_absolute_path(): return Sfx.stream(id)
	if not FileAccess.file_exists(id): return null
	match id.get_extension().to_lower():
		"mp3": return AudioStreamMP3.load_from_file(id)
		"ogg": return AudioStreamOggVorbis.load_from_file(id)
		"wav": return AudioStreamWAV.load_from_file(id)
	return null
