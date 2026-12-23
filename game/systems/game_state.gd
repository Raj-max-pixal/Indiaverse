extends Node
## Player progress and the save file.
signal toast(title: String, body: String)
const PATH := "user://save.json"
var coins := 0
var health := 100.0
var hour := 9.0
var mission := 0
var step := 0
var place := "chennai"
var visited: Array = []
var position := Vector3.ZERO
var yaw := 0.0
var playtime := 0.0
var best := {}             # "place/kind" -> best race time
var races := 0
var wins := 0
var jumps := 0
var best_jump := -1.0
var done: Array = []

func has_save() -> bool: return FileAccess.file_exists(PATH)
func reset() -> void:
	coins = 0; health = 100.0; hour = 9.0; mission = 0; step = 0; place = "chennai"; visited = []; position = Vector3.ZERO; yaw = 0.0; playtime = 0.0; done = []; best = {}; races = 0; wins = 0; jumps = 0; best_jump = -1.0
func save_game() -> bool:
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify({"version": 2, "place": place, "visited": visited, "coins": coins, "health": health, "hour": hour, "mission": mission, "step": step, "pos": [position.x, position.y, position.z], "yaw": yaw, "playtime": playtime, "best": best, "races": races, "wins": wins, "jumps": jumps, "best_jump": best_jump, "done": done}, "\t")); f.close()
	return DirAccess.rename_absolute(PATH + ".tmp", PATH) == OK   # a crash mid-write never destroys the old save
func load_game() -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if has_save() else null
	if not d is Dictionary or not int(d.get("version", 0)) in [1, 2]: return false
	coins = int(d.get("coins", 0)); health = clampf(float(d.get("health", 100)), 1, 100); hour = fposmod(float(d.get("hour", 9)), 24); mission = int(d.get("mission", 0)); step = int(d.get("step", 0)); yaw = float(d.get("yaw", 0)); playtime = float(d.get("playtime", 0)); done = d.get("done", [])
	var p = d.get("pos", []); position = Vector3(p[0], p[1], p[2]) if p is Array and p.size() == 3 else Vector3.ZERO
	place = str(d.get("place", "chennai")); visited = d.get("visited", [])
	var bt = d.get("best", {}); best = bt if bt is Dictionary else {}; races = int(d.get("races", 0)); wins = int(d.get("wins", 0)); jumps = int(d.get("jumps", 0)); best_jump = float(d.get("best_jump", -1))
	if not Place.index().has(place): place = "chennai"; position = Vector3.ZERO
	if int(d.version) == 1: position = Vector3.ZERO; mission = 0; step = 0      # the old block city is gone: keep the money, start in the real one
	return true
