class_name Saves
## Copies of the saved game: five places to keep one by hand, a copy the game makes itself, and the way back when the file is broken.
## Files lie beside the normal save of the player who is logged in: <save>.bak, <save>.bak2 and <save>.slot1 to .slot5.
const N := 5
const AFTER := 240.0               # seconds between two copies the game makes itself
static func slot(i: int) -> String: return GameState.PATH + ".slot%d" % i
static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(p)) != OK or not j.data is Dictionary: return {}
	return j.data if int(j.data.get("version", 0)) in [1, 2, 3] else {}
static func ok(p: String) -> bool: return not _read(p).is_empty()
## Before the save is written anew: a good older one is put aside, so two mistakes in a row still leave one.
static func aside() -> void:
	var p := GameState.PATH; if not ok(p): return
	var b := p + ".bak"; if FileAccess.file_exists(b) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(b) < AFTER: return
	if ok(b): DirAccess.copy_absolute(b, p + ".bak2")
	DirAccess.copy_absolute(p, b)
## The normal file cannot be read: the newest copy that can be read takes its place. The broken one is kept as .broken.
static func rescue() -> bool:
	if ok(GameState.PATH): return false
	for b in [GameState.PATH + ".bak", GameState.PATH + ".bak2"]:
		if ok(b): if FileAccess.file_exists(GameState.PATH): DirAccess.rename_absolute(GameState.PATH, GameState.PATH + ".broken")
		if ok(b): return DirAccess.copy_absolute(b, GameState.PATH) == OK
	return false
static func has_any() -> bool: return ok(GameState.PATH) or ok(GameState.PATH + ".bak") or ok(GameState.PATH + ".bak2")
static func keep(i: int) -> bool: return ok(GameState.PATH) and DirAccess.copy_absolute(GameState.PATH, slot(i)) == OK
static func take(i: int) -> bool:
	if not ok(slot(i)): return false
	if ok(GameState.PATH): DirAccess.copy_absolute(GameState.PATH, GameState.PATH + ".bak")
	return DirAccess.copy_absolute(slot(i), GameState.PATH) == OK
static func about(p: String) -> String:
	var d := _read(p); if d.is_empty(): return "empty" if not FileAccess.file_exists(p) else "cannot be read"
	var pl: String = Place.index().get(str(d.get("place", "")), {}).get("name", "?"); var t := int(d.get("playtime", 0)); return "%s,  day %d,  ₹%s,  %d missions,  played %d h %02d min" % [pl, int(d.get("day", 0)) + 1, Store.money(int(d.get("coins", 0))), (d.get("done", []) as Array).size(), t / 3600, t / 60 % 60]
