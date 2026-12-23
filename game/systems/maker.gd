class_name Maker extends Node
## Builds any spot in India on this PC: runs the World Maker add-on (tools/places/maker.py) and watches its progress file.
signal progress(f: float, text: String)
signal finished(id: String, error: String)
const OUT := "user://places/"
var busy := false
var id := ""
var at := Vector2.INF      # the pin it is building for
var _pid := -1
var _t := 0.0
var _seen := 0.0
static func _tool() -> Array:            # [python, script] or empty when the add-on is not there
	var e := OS.get_environment("INDIAVERSE_MAKER"); if e.contains("|"): return Array(e.split("|"))
	var d := OS.get_executable_path().get_base_dir(); for py in ["world_maker/python/python.exe", "world_maker/python/bin/python3"]: if FileAccess.file_exists(d.path_join(py)): return [d.path_join(py), d.path_join("world_maker/maker.py")]
	return []
static func available() -> bool: return not _tool().is_empty()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; if Web.on(): set_process(false); return
	DirAccess.make_dir_recursive_absolute(OUT)
func start(ll: Vector2, title: String, area: String, r := 1200, airport := false) -> bool:
	var t := _tool(); if busy or t.is_empty(): return false
	at = ll; id = "x%d_%d" % [roundi(ll.x * 1e4), roundi(ll.y * 1e4)]; DirAccess.remove_absolute(OUT + id + ".progress")
	var a := PackedStringArray(["-I", t[1], "%.5f" % ll.x, "%.5f" % ll.y, ProjectSettings.globalize_path(OUT), "--id", id, "--name", title, "--area", area, "--r", str(r)]); if airport: a.append("--airport")
	_pid = OS.create_process(t[0], a); busy = _pid > 0; _t = 0; _seen = 0; return busy
func cancel() -> void: if busy: OS.kill(_pid); busy = false; finished.emit(id, "Stopped.")
func _process(dt: float) -> void:
	if not busy: return
	_t += dt; _seen += dt; if _t < 0.4: return
	_t = 0; var f := OUT + id + ".progress"; var w := FileAccess.get_file_as_string(f) if FileAccess.file_exists(f) else ""; var d = JSON.parse_string(w) if w.ends_with("}") else null
	if d is Dictionary:
		progress.emit(float(d.f), d.text); if d.get("done", false): _end(""); return
		if d.get("error", false): _end(d.text); return
	if not OS.is_process_running(_pid) and _seen > 1.5: _end("The World Maker stopped before it finished.")
func _end(e: String) -> void:
	busy = false; DirAccess.remove_absolute(OUT + id + ".progress"); if e == "": Place.refresh()
	finished.emit(id, e)
