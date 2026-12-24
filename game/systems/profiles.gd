class_name Profiles
## Separate players on one computer, each with an own saved game and, if they want, a PIN. Everything stays on this computer.
const FILE := "user://profiles.json"
static var file := FILE
static func all() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	return d if d is Dictionary and d.get("list") is Array else {"now": "", "list": []}
static func _keep(d: Dictionary) -> void: var f := FileAccess.open(file, FileAccess.WRITE); if f: f.store_string(JSON.stringify(d))
static func _hash(name_: String, pin: String, salt: String) -> String:
	var h := (salt + name_ + pin); for i in 2000: h = h.sha256_text()
	return h
static func find(n: String) -> Dictionary:
	for q in all().list: if str(q.name).to_lower() == n.strip_edges().to_lower(): return q
	return {}
static func path(q: Dictionary) -> String: return "user://save.json" if q.is_empty() else "user://save_%s.json" % q.id
## "" when it worked, or what is wrong.
static func create(n: String, pin := "") -> String:
	n = n.strip_edges(); if n.length() < 2 or n.length() > 20: return "A name has 2 to 20 letters."
	if not find(n).is_empty(): return "That name is taken on this computer."
	if pin != "" and (pin.length() < 4 or not pin.is_valid_int()): return "A PIN is at least 4 numbers."
	var d := all(); var salt := Crypto.new().generate_random_bytes(8).hex_encode(); d.list.append({"name": n, "id": Crypto.new().generate_random_bytes(5).hex_encode(), "salt": salt, "pin": _hash(n.to_lower(), pin, salt) if pin != "" else ""}); _keep(d); return login(n, pin)
static func login(n: String, pin := "") -> String:
	var q := find(n); if q.is_empty(): return "No such player here."
	if q.pin != "" and q.pin != _hash(str(q.name).to_lower(), pin, q.salt): return "Wrong PIN."
	var d := all(); d.now = q.id; _keep(d); use(); return ""
static func logout() -> void: var d := all(); d.now = ""; _keep(d); use()
static func current() -> Dictionary:
	var d := all(); for q in d.list: if q.id == d.now: return q
	return {}
static func use() -> void: GameState.PATH = path(current())
