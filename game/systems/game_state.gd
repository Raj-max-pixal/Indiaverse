extends Node
## Player progress and the save file.
signal toast(title: String, body: String)
var PATH := "user://save.json"      # each profile has its own file (systems/profiles.gd)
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
var pin := Vector2.INF           # lat, lon of the mark on the map
var pin_name := ""
var bank := {"open": false, "balance": 0, "log": []}
var jobs := {}                   # job id -> good shifts done
var shifts := 0                  # worked today
var skill := 0                   # classes attended
var home := {}                   # {place, x, z, rent, owned, due}
var hunger := 0.2
var energy := 1.0
var day := 0
var wardrobe: Array = [0]
var outfit := 0
var bag := {}                    # things you carry: id -> how many
var worn := {}                   # shoes, cap, eyes, wrist, back, neck, ears, hair, phone -> id
var mail: Array = []             # messages on the phone: [from, text, day, hour]
var orders: Array = []           # on the way to you: [id, playtime when it arrives]
var people := {}                 # what residents think of you, by id
var bonds := {}                  # friendships and what people remember of you, by id
var pets: Array = []             # [{kind, coat, name, love, fed}]
var pet := -1                    # the one that walks with you
var tally := {}                  # what you have done so far, counted: for challenges, medals and the story
var owned := {}                  # businesses: place/x/z -> {t, name, stock, day}
var garage: Array = []           # own vehicles: {kind, c, tune}
var feathers := {}               # place -> numbers of the peacock feathers found
var arrive := ""                 # not saved: the kind of station to arrive at
var more := {}                   # everything the newer systems keep, each under its own name
const NEW := {"more": {}, "tally": {}, "owned": {}, "garage": [], "feathers": {}, "pets": [], "bank": {"open": false, "balance": 0, "log": []}, "jobs": {}, "home": {}, "wardrobe": [0], "people": {}, "bonds": {}, "bag": {}, "worn": {}, "mail": [], "orders": []}

signal counted(what: String, n: float)
func count(what: String, n := 1.0) -> void: tally[what] = float(tally.get(what, 0)) + n; counted.emit(what, n)
func has_save() -> bool: return FileAccess.file_exists(PATH)
func reset() -> void:
	pet = -1; coins = 0; health = 100.0; hour = 9.0; mission = 0; step = 0; place = "chennai"; visited = []; position = Vector3.ZERO; yaw = 0.0; playtime = 0.0; done = []; best = {}; races = 0; wins = 0; jumps = 0; best_jump = -1.0; pin = Vector2.INF; pin_name = ""; shifts = 0; skill = 0; hunger = 0.2; energy = 1.0; day = 0; outfit = 0; for k in NEW: set(k, NEW[k].duplicate(true))
func save_game() -> bool:
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify({"version": 3, "more": more, "tally": tally, "owned": owned, "garage": garage, "feathers": feathers, "pin": [pin.x, pin.y] if pin != Vector2.INF else [], "pin_name": pin_name, "bank": bank, "jobs": jobs, "shifts": shifts, "skill": skill, "home": home, "hunger": hunger, "energy": energy, "day": day, "wardrobe": wardrobe, "outfit": outfit, "people": people, "bonds": bonds, "bag": bag, "worn": worn, "mail": mail, "orders": orders, "pets": pets, "pet": pet, "place": place, "visited": visited, "coins": coins, "health": health, "hour": hour, "mission": mission, "step": step, "pos": [position.x, position.y, position.z], "yaw": yaw, "playtime": playtime, "best": best, "races": races, "wins": wins, "jumps": jumps, "best_jump": best_jump, "done": done}, "\t")); f.close()
	Saves.aside(); return DirAccess.rename_absolute(PATH + ".tmp", PATH) == OK   # a crash mid-write never destroys the old save
func load_game() -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if has_save() else null
	if not d is Dictionary or not int(d.get("version", 0)) in [1, 2, 3]: return false
	coins = int(d.get("coins", 0)); health = clampf(float(d.get("health", 100)), 1, 100); hour = fposmod(float(d.get("hour", 9)), 24); mission = int(d.get("mission", 0)); step = int(d.get("step", 0)); yaw = float(d.get("yaw", 0)); playtime = float(d.get("playtime", 0)); done = d.get("done", [])
	var p = d.get("pos", []); position = Vector3(p[0], p[1], p[2]) if p is Array and p.size() == 3 else Vector3.ZERO
	place = str(d.get("place", "chennai")); visited = d.get("visited", [])
	var bt = d.get("best", {}); best = bt if bt is Dictionary else {}; races = int(d.get("races", 0)); wins = int(d.get("wins", 0)); jumps = int(d.get("jumps", 0)); best_jump = float(d.get("best_jump", -1))
	var pn = d.get("pin", []); pin = Vector2(pn[0], pn[1]) if pn is Array and pn.size() == 2 else Vector2.INF; pin_name = str(d.get("pin_name", "")); for k in NEW: var q = d.get(k); set(k, q if typeof(q) == typeof(NEW[k]) else NEW[k].duplicate(true))
	shifts = int(d.get("shifts", 0)); skill = int(d.get("skill", 0)); hunger = clampf(float(d.get("hunger", 0.2)), 0, 1); energy = clampf(float(d.get("energy", 1)), 0, 1); day = int(d.get("day", 0)); outfit = clampi(int(d.get("outfit", 0)), 0, Goods.OUTFITS.size() - 1)
	bank = {"open": bool(bank.get("open", false)), "balance": maxi(0, int(bank.get("balance", 0))), "log": (bank.get("log", []) as Array).map(func(l): return [int(l[0]), str(l[1]), int(l[2])])}; wardrobe = wardrobe.map(func(i): return clampi(int(i), 0, Goods.OUTFITS.size() - 1)); if home.size() > 0: home.rent = int(home.rent); home.due = int(home.due)
	for k in bag.keys(): if not Goods.ITEMS.has(k) or int(bag[k]) < 1: bag.erase(k)
	for k in worn.keys(): if Goods.ITEMS.get(worn[k], {}).get("slot", "") != k: worn.erase(k)
	mail = mail.filter(func(q): return q is Array and q.size() == 4).slice(0, 30); orders = orders.filter(func(q): return q is Array and q.size() == 2 and not Goods.info(str(q[0])).is_empty())
	pets = pets.filter(func(q): return q is Dictionary and Animal.KINDS.has(q.get("kind", ""))).slice(0, 8); for q in pets: q.name = str(q.get("name", "Mani")).left(16); q.coat = int(q.get("coat", 0)); q.love = clampf(float(q.get("love", 0.5)), 0, 1); q.fed = float(q.get("fed", 0))
	pet = clampi(int(d.get("pet", -1)), -1, pets.size() - 1)
	if not Place.index().has(place): place = "chennai"; position = Vector3.ZERO
	if int(d.version) == 1: position = Vector3.ZERO; mission = 0; step = 0      # the old block city is gone: keep the money, start in the real one
	return true
