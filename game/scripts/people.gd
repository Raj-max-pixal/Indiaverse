class_name People
## Who somebody is to look at: face, skin, hair, beard, build and clothes, mixed from parts, always the same for the same number.
## A person is three pieces on one skeleton: the body of the kind (assets/characters), a head with one of ten faces and a hairstyle (both assets/people).
## Everything about it travels in the tints under "who", so whoever copies the tints copies the person.
const DIR := "res://assets/people/"
const KINDS := ["man_shirt", "man_formal", "man_tee", "man_veshti", "man_kurta", "man_lungi", "man_work", "woman_sari", "woman_kurta", "woman_tee", "woman_elder", "woman_salwar"]
const FACES := 10
const TONES := [Color(0.92, 0.76, 0.64), Color(0.85, 0.69, 0.57), Color(0.88, 0.70, 0.54), Color(0.78, 0.62, 0.51), Color(0.75, 0.57, 0.43), Color(0.70, 0.54, 0.44), Color(0.64, 0.49, 0.40), Color(0.60, 0.44, 0.33), Color(0.55, 0.42, 0.34), Color(0.49, 0.37, 0.30)]
const BLACK := Color(0.21, 0.17, 0.15)
const HAIR := [BLACK, BLACK, BLACK, Color(0.17, 0.15, 0.15), Color(0.28, 0.20, 0.15), Color(0.34, 0.23, 0.16)]
const GREY := [Color(0.31, 0.28, 0.27), Color(0.66, 0.64, 0.62), Color(0.95, 0.93, 0.90), Color(0.80, 0.78, 0.76)]
const FULL := ["full", "full_g"]            # beards that stand off the face
const TURBAN := [Color(0.86, 0.30, 0.10), Color(0.95, 0.72, 0.15), Color(0.72, 0.10, 0.14), Color(0.90, 0.42, 0.52), Color(0.94, 0.92, 0.86), Color(0.12, 0.22, 0.48), Color(0.16, 0.44, 0.30)]
const RIM := [Color(0.05, 0.05, 0.06), Color(0.05, 0.05, 0.06), Color(0.28, 0.16, 0.08), Color(0.55, 0.50, 0.42)]
## How much of the cloth each pattern covers: for people far away, who are one colour.
const PATTERN := {"check": 0.17, "gingham": 0.42, "plaid": 0.32, "window": 0.07, "pin": 0.09, "stripe": 0.28, "hoop": 0.35, "chest": 0.17, "fine": 0.17, "buti": 0.07, "dots": 0.06, "bandhani": 0.12, "paisley": 0.09, "zigzag": 0.25, "ikat": 0.15, "leaf": 0.12, "temple": 0.21, "bloom": 0.17, "denim": 0.14}
const CREAM := Color(0.96, 0.90, 0.76)
const GOLD := Color(0.93, 0.70, 0.22)
const REGION := {"Tamil Nadu": "south", "Puducherry": "south", "Andhra Pradesh": "south", "Telangana": "south", "Karnataka": "south", "Kerala": "kerala", "Rajasthan": "desert", "Gujarat": "desert", "Punjab": "punjab", "Haryana": "punjab", "Chandigarh": "punjab", "Maharashtra": "west", "Goa": "west"}
## Colours of the cloth, by kind of garment and then by region ("" is everywhere).
const SARI := {"": [Color(0.78, 0.10, 0.22), Color(0.08, 0.42, 0.38), Color(0.55, 0.16, 0.48), Color(0.95, 0.55, 0.10), Color(0.12, 0.24, 0.55), Color(0.86, 0.36, 0.46), Color(0.20, 0.50, 0.28), Color(0.62, 0.72, 0.82), Color(0.46, 0.08, 0.14), Color(0.90, 0.80, 0.52)], "south": [Color(0.72, 0.08, 0.20), Color(0.05, 0.40, 0.34), Color(0.48, 0.10, 0.38), Color(0.93, 0.62, 0.10), Color(0.10, 0.20, 0.52), Color(0.80, 0.30, 0.14), Color(0.06, 0.46, 0.56), Color(0.40, 0.52, 0.16), Color(0.88, 0.40, 0.56)], "kerala": [Color(0.96, 0.93, 0.84), Color(0.96, 0.93, 0.84), Color(0.95, 0.91, 0.80), Color(0.52, 0.10, 0.18), Color(0.12, 0.42, 0.34), Color(0.30, 0.36, 0.62), Color(0.86, 0.66, 0.56)], "desert": [Color(0.86, 0.10, 0.16), Color(0.96, 0.60, 0.08), Color(0.92, 0.20, 0.45), Color(0.96, 0.78, 0.16), Color(0.10, 0.52, 0.36), Color(0.62, 0.10, 0.44)], "west": [Color(0.14, 0.46, 0.22), Color(0.46, 0.12, 0.42), Color(0.92, 0.66, 0.12), Color(0.70, 0.10, 0.22), Color(0.10, 0.34, 0.52)]}
const KURTA := [Color(0.95, 0.42, 0.45), Color(0.25, 0.60, 0.62), Color(0.96, 0.78, 0.30), Color(0.58, 0.45, 0.78), Color(0.16, 0.30, 0.56), Color(0.70, 0.14, 0.24), Color(0.90, 0.88, 0.80), Color(0.38, 0.54, 0.26), Color(0.88, 0.56, 0.36), Color(0.52, 0.72, 0.84), Color(0.24, 0.20, 0.26), Color(0.85, 0.60, 0.72)]
const SHIRT := [Color(0.45, 0.65, 0.90), Color(0.92, 0.85, 0.72), Color(0.85, 0.45, 0.40), Color(0.60, 0.80, 0.62), Color(0.72, 0.56, 0.32), Color(0.93, 0.93, 0.92), Color(0.32, 0.42, 0.58), Color(0.56, 0.22, 0.24), Color(0.80, 0.72, 0.84), Color(0.26, 0.40, 0.34), Color(0.88, 0.70, 0.60), Color(0.55, 0.58, 0.62)]
const TEE := [Color(0.70, 0.20, 0.17), Color(0.17, 0.19, 0.23), Color(0.88, 0.87, 0.83), Color(0.18, 0.38, 0.32), Color(0.85, 0.62, 0.20), Color(0.24, 0.36, 0.58), Color(0.52, 0.54, 0.56), Color(0.44, 0.16, 0.30), Color(0.20, 0.56, 0.66), Color(0.56, 0.60, 0.34), Color(0.92, 0.50, 0.34)]
const PALE := [Color(0.98, 0.97, 0.93), Color(0.70, 0.84, 0.95), Color(0.97, 0.88, 0.66), Color(0.90, 0.80, 0.72), Color(0.78, 0.88, 0.78), Color(0.86, 0.80, 0.90)]
const JEANS := [Color(0.32, 0.40, 0.56), Color(0.22, 0.27, 0.40), Color(0.44, 0.54, 0.68), Color(0.20, 0.21, 0.25), Color(0.50, 0.46, 0.38), Color(0.36, 0.36, 0.38)]
const TROUSERS := [Color(0.18, 0.18, 0.22), Color(0.36, 0.28, 0.20), Color(0.30, 0.34, 0.42), Color(0.46, 0.42, 0.36), Color(0.24, 0.30, 0.26), Color(0.14, 0.18, 0.30)]
const LUNGI := [Color(0.20, 0.34, 0.56), Color(0.52, 0.16, 0.20), Color(0.18, 0.42, 0.34), Color(0.88, 0.86, 0.80), Color(0.40, 0.24, 0.44), Color(0.24, 0.26, 0.30)]
const BORDER := [Color(0.95, 0.74, 0.22), Color(0.95, 0.74, 0.22), Color(0.86, 0.60, 0.20), Color(0.72, 0.10, 0.16), Color(0.88, 0.86, 0.80), Color(0.10, 0.36, 0.26)]
## [pattern, how often]
const PRINTS := {"man_shirt": [["check", 5], ["plaid", 4], ["gingham", 3], ["stripe", 3], ["pin", 3], ["window", 2], ["fine", 2], ["", 6]], "man_formal": [["pin", 3], ["fine", 3], ["window", 2], ["check", 2], ["", 8]], "man_tee": [["hoop", 3], ["chest", 4], ["pin", 1], ["", 9]], "man_veshti": [["", 7], ["check", 2], ["pin", 2], ["fine", 1]], "man_lungi": [["", 6], ["check", 3], ["stripe", 2], ["pin", 2]], "man_kurta": [["", 6], ["buti", 3], ["leaf", 2], ["fine", 3], ["paisley", 1]], "man_work": [["", 1]],
	"woman_sari": [["buti", 4], ["paisley", 3], ["ikat", 2], ["temple", 2], ["dots", 2], ["check", 1], ["zigzag", 1], ["bloom", 2], ["", 4]], "woman_elder": [["", 4], ["check", 2], ["dots", 2], ["buti", 3], ["leaf", 1]], "woman_kurta": [["buti", 3], ["leaf", 3], ["bloom", 3], ["paisley", 2], ["ikat", 2], ["bandhani", 2], ["zigzag", 2], ["", 4]], "woman_salwar": [["bloom", 3], ["leaf", 3], ["bandhani", 3], ["dots", 2], ["buti", 2], ["ikat", 2], ["stripe", 1], ["", 4]], "woman_tee": [["hoop", 3], ["chest", 2], ["dots", 2], ["leaf", 1], ["", 8]]}

static func has(kind: String) -> bool: return kind in KINDS
static func fem(kind: String) -> bool: return kind.begins_with("woman")
static func _pick(r: RandomNumberGenerator, L: Array) -> String:      # [[what, how often], ...]
	var s := 0.0
	for q in L: s += q[1]
	s *= r.randf()
	for q in L: s -= q[1]; if s <= 0: return q[0]
	return L[-1][0]
static func region() -> String: return REGION.get(World.P.head.get("state", ""), "") if World.P else ""

## The looks of one person. seed: their number; age in years; opt: job, kid, plain (a uniform: no print).
static func who(kind: String, seed_: int, age := -1, opt := {}) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash([seed_, "look"]); var f := fem(kind); var kid: bool = opt.get("kid", false); var reg := region(); if age < 0: age = 62 + r.randi() % 14 if kind in ["man_veshti", "woman_elder"] else 20 + r.randi() % 34
	if kid: age = 9
	var old := age >= 56 or kind in ["man_veshti", "woman_elder"]; var w := {"k": kind, "f": r.randi() % FACES}; var g := 0 if age < 40 else (2 if old else int(r.randf() < (age - 38) / 22.0))      # hair: 0 dark, 1 some grey, 2 grey or white
	w["p"] = ("fo%d" % (r.randi() % 2) if f else "mo%d" % (r.randi() % 2)) if old else (("f" if f else "m") + str(([0, 1, 2] if age < 34 else [3, 4, 2, 3])[r.randi() % (3 if age < 34 else 4)] if f else ([0, 1, 2, 5] if age < 34 else [3, 4, 3, 2])[r.randi() % 4]))
	var dark := 2.4 if reg in ["south", "kerala"] else (0.6 if reg == "punjab" else 1.4); w["t"] = clampi(int(r.randfn(2.2 + dark, 2.1)), 0, TONES.size() - 1)
	w["c"] = HAIR[r.randi() % HAIR.size()] if g == 0 else (GREY[0] if g == 1 else GREY[1 + r.randi() % 3])
	if g == 2 and r.randf() < 0.18: w["c"] = BLACK if r.randf() < 0.7 else Color(0.40, 0.20, 0.12); w["p"] = "f3" if f else "m3"      # dyed, or henna
	var job: String = opt.get("job", ""); var h := ""; var m := ""
	if kid: h = _pick(r, [["plait", 4], ["ponytail01", 3], ["bob02", 3], ["bob01", 1], ["braid01", 1]] if f else [["short01", 3], ["short02", 3], ["short04", 3], ["afro01", 1], ["short03", 1]]); w["c"] = BLACK
	elif f:
		h = _pick(r, [["bun", 9], ["plait", 2], ["ponytail01", 1], ["bob02", 1]] if old else ([["ponytail01", 5], ["long01", 5], ["bob01", 1], ["bob02", 3], ["braid01", 4], ["bun", 2]] if kind == "woman_tee" else [["plait", 7], ["bun", 4], ["ponytail01", 4], ["braid01", 3], ["long01", 3], ["bob01", 1], ["bob02", 2]]))
		if kind in ["woman_sari", "woman_elder", "woman_salwar"] and r.randf() < {"desert": 0.55, "punjab": 0.35, "": 0.22, "kerala": 0.10}.get(reg, 0.03): h = "veil"
		m = _pick(r, [["sindoor", 3], ["dot", 4], ["big", 3], ["sandal", 1], ["", 2]] if kind in ["woman_sari", "woman_elder"] else [["", 4], ["small", 4], ["kajal", 3], ["dot", 2], ["lips", 3]])
	else:
		h = _pick(r, [["short04", 5], ["horseshoe", 6], ["short02", 2], ["short01", 2], ["", 2]] if old else ([["short01", 5], ["short02", 5], ["short04", 4], ["horseshoe", 3], ["afro01", 1], ["", 1]] if age > 38 else [["short01", 5], ["short02", 5], ["short03", 1.2], ["short04", 5], ["afro01", 3], ["long01", 0.4], ["", 0.8]]))
		m = _pick(r, [["moustache", 5], ["handlebar", 2], ["stubble", 3], ["short", 2], ["full", 1.5], ["", 4]] if old else ([["moustache", 9], ["handlebar", 1.2], ["pencil", 2], ["short", 3], ["stubble", 3], ["goatee", 1.5], ["full", 1], ["", 3]] if age > 34 else [["", 4], ["shadow", 3], ["stubble", 5], ["moustache", 5], ["pencil", 2], ["goatee", 1.6], ["short", 4], ["strap", 1.2], ["full", 1]]))
		if not job in ["police", "traffic police", "security guard", "postman", "fireman", "doctor", "student"]:
			if reg == "punjab" and r.randf() < 0.5: h = "turban"; m = "full" if r.randf() < 0.7 else "short"
			elif reg == "desert" and r.randf() < (0.6 if old else 0.2): h = "turban"; m = "handlebar" if r.randf() < 0.7 else m
			elif reg == "west" and old and r.randf() < 0.45 or kind in ["man_kurta", "man_veshti"] and r.randf() < 0.07: h = "topi"
			elif job == "devotee" and r.randf() < 0.35: h = "long01"; m = "full"
		elif job in ["police", "traffic police", "security guard", "fireman"]: h = ["short02", "short04", "short01"][r.randi() % 3]; m = _pick(r, [["moustache", 6], ["pencil", 2], ["handlebar", 1], ["", 3]])
		if h == "horseshoe": w["p"] = "mb" if not old else w.p
	w["h"] = h; w["m"] = m + ("_g" if g == 2 and m in ["moustache", "short", "stubble", "handlebar", "full"] and w.c.r > 0.5 else ""); r.randi()
	w["fl"] = f and h in ["bun", "plait", "ponytail01"] and not kind == "woman_tee" and r.randf() < {"south": 0.55, "kerala": 0.30, "west": 0.35}.get(reg, 0.15) and not (old and r.randf() < 0.6)
	w["hc"] = TURBAN[r.randi() % TURBAN.size()] if h == "turban" else (Color(0.95, 0.94, 0.90) if h == "topi" else Color.TRANSPARENT)
	w["g"] = 1 + r.randi() % RIM.size() if not kid and r.randf() < (0.42 if old else (0.24 if job in ["office worker", "teacher", "doctor", "bank clerk", "student"] else 0.10)) else 0
	# build: 0 thin .. 1 heavy; people get heavier with the years
	var fat := 0.35 if kid else clampf(r.randfn(0.30 + clampf((age - 20) / 90.0, 0, 0.28), 0.22), 0, 1); w["w"] = [snappedf(lerpf(0.90, 1.09, fat) + r.randf_range(-0.02, 0.02), 0.01), snappedf(lerpf(0.88, 1.14, fat), 0.01), snappedf(maxf(0.0, fat - 0.55) * (1.6 if not f else 0.9), 0.01), snappedf(r.randf_range(0.955, 1.045), 0.005), snappedf(r.randf_range(0.965, 1.04), 0.005)]
	var P: Array = PRINTS[kind]; w["a"] = "" if opt.get("plain", false) else _pick(r, P); w["ai"] = r.randi() % 4; w["d"] = ""; w["n"] = r.randi() % 1000; return w

## What they wear, colours and all. Returns the tints for CharacterRig.make.
static func wear(kind: String, seed_: int, age := -1, opt := {}, taken: Array = []) -> Dictionary:
	var t := {}      # nobody near looks the same: take the next one from the same number
	for i in 16:
		var s := seed_ + i * 7919; t = _wear(kind, s, who(kind, s, age, opt), opt); if not taken.any(func(q): return clash(q, t)): break
	return t
static func _wear(kind: String, seed_: int, w: Dictionary, opt: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash([seed_, "cloth"]); var c := func(L: Array) -> Color: return L[r.randi() % L.size()]
	var t := {"skin": TONES[w.t]}; var reg := region()
	match kind:
		"man_shirt": t.top = c.call(SHIRT); t.bottom = c.call(TROUSERS)
		"man_formal": t.top = c.call(SHIRT if r.randf() < 0.6 else PALE); t.bottom = c.call(TROUSERS)
		"man_tee": t.top = c.call(TEE); t.bottom = c.call(JEANS); w.d = "denim"
		"man_work": t.top = c.call([Color(0.72, 0.72, 0.70), Color(0.60, 0.62, 0.66), Color(0.80, 0.76, 0.66)]); t.bottom = c.call([Color(0.26, 0.38, 0.62), Color(0.80, 0.42, 0.10), Color(0.30, 0.40, 0.32), Color(0.42, 0.44, 0.48)]); t.accent = t.bottom
		"man_veshti": t.top = c.call(PALE); t.bottom = Color(0.98, 0.97, 0.94); t.accent = c.call([Color(0.75, 0.10, 0.12), Color(0.10, 0.40, 0.18), Color(0.86, 0.64, 0.18), Color(0.14, 0.22, 0.50)])
		"man_lungi":
			t.top = c.call(SHIRT if r.randf() < 0.6 else PALE); t.bottom = c.call(LUNGI); w.d = _pick(r, [["plaid", 4], ["check", 3], ["window", 1], ["gingham", 2]]); t.accent = t.bottom.darkened(0.25)
			if reg in ["south", "kerala"] and r.randf() < 0.35: t.bottom = Color(0.97, 0.96, 0.92); w.d = ""; t.accent = c.call([GOLD, Color(0.12, 0.40, 0.20), Color(0.70, 0.10, 0.14)])
		"man_kurta": t.top = c.call(PALE + [Color(0.30, 0.22, 0.42), Color(0.60, 0.14, 0.18), Color(0.16, 0.36, 0.40), Color(0.86, 0.62, 0.24)]); t.bottom = c.call([Color(0.96, 0.95, 0.90), Color(0.96, 0.95, 0.90), Color(0.24, 0.24, 0.28)]); t.accent = t.top.darkened(0.12)
		"woman_sari": t.bottom = c.call(SARI.get(reg, SARI[""]) + SARI[""]); t.top = GOLD if t.bottom.get_luminance() > 0.8 else c.call(BORDER); t.accent = c.call([Color(0.90, 0.68, 0.20), Color(0.20, 0.45, 0.30), Color(0.85, 0.80, 0.70), Color(0.62, 0.10, 0.20), Color(0.16, 0.20, 0.42), t.bottom.darkened(0.25)])
		"woman_elder": t.bottom = c.call([Color(0.55, 0.42, 0.30), Color(0.36, 0.42, 0.50), Color(0.45, 0.22, 0.24), Color(0.80, 0.76, 0.66), Color(0.30, 0.38, 0.30), Color(0.52, 0.40, 0.52), Color(0.92, 0.90, 0.84), Color(0.64, 0.46, 0.20)]); t.top = c.call([Color(0.70, 0.55, 0.30), Color(0.48, 0.14, 0.16), Color(0.24, 0.32, 0.22)]); t.accent = c.call([Color(0.72, 0.66, 0.56), Color(0.42, 0.34, 0.30), Color(0.86, 0.84, 0.78)])
		"woman_tee": t.top = c.call(TEE); t.bottom = c.call(JEANS); w.d = "denim"
		_: t.top = c.call(KURTA); t.bottom = c.call([Color(0.95, 0.93, 0.88), Color(0.16, 0.16, 0.22), t.top.darkened(0.35), Color(0.80, 0.62, 0.30)]); t.accent = c.call([Color(0.98, 0.92, 0.80), Color(0.85, 0.20, 0.35), t.top.lightened(0.45), Color(0.20, 0.40, 0.44), Color(0.95, 0.72, 0.24)])
	t["who"] = w; if opt.has("folk"): Folk.put_on(t, opt.folk, seed_)
	return t
## Would these two be taken for the same person, or for two in the same clothes?
static func clash(a: Dictionary, b: Dictionary) -> bool:
	if not a.has("who") or not b.has("who"): return false
	var p: Dictionary = a.who; var q: Dictionary = b.who; if p.f == q.f and p.p == q.p and String(p.p)[0] == String(q.p)[0]: return true
	if p.h == q.h and p.m == q.m and p.f == q.f and fem_p(p) == fem_p(q): return true
	var x: Color = a.get("bottom" if fem_p(p) else "top", Color.BLACK); var y: Color = b.get("bottom" if fem_p(q) else "top", Color.BLACK); return p.a == q.a and p.a != "" and fem_p(p) == fem_p(q) and absf(x.r - y.r) + absf(x.g - y.g) + absf(x.b - y.b) < 0.05
static func fem_p(w: Dictionary) -> bool: return String(w.p)[0] == "f"
static func sign_(t: Dictionary) -> String: var w: Dictionary = t.who; return "%d %s %s %s %d | %s %s %s" % [w.f, w.p, w.h, w.m, w.t, t.get("top", ""), t.get("bottom", ""), w.a]
## Somebody from the street: the number is theirs for good. Those of a town are cast together, so that they are as different as can be.
static func dress(b: Brain, near: Array = []) -> Dictionary:
	if b.tints.is_empty() or b.tints.who.k != b.look: b.tints = wear(b.look, b.id, Reply.age(b), {"job": b.job, "folk": b.folk, "plain": b.job in ["police", "doctor", "nurse", "student"] or Work.LOOK.has(b.job)}, near)
	return b.tints.duplicate()
static func cast(L: Array) -> void:
	var seen: Array = []
	for b: Brain in L: dress(b, seen); seen.append(b.tints); if seen.size() > 40: seen.pop_front()

# --- the pieces ------------------------------------------------------------------
static var _src := {}            # kind -> the head with all its faces
static var _heads := {}          # kind and face -> mesh
static var _hair := {}           # kind -> style -> mesh
static var _mats := {}
static var _eyes := {}
static func tex(n: String) -> Texture2D: return load(DIR + n)
static func head(kind: String, f: int, beard: bool) -> ArrayMesh:
	var key := "%s %d %s" % [kind, f, beard]; if _heads.has(key): return _heads[key]
	if not _src.has(kind): var q: Node = load(DIR + "head_%s.glb" % kind).instantiate(); _src[kind] = (q.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh; q.free()
	var m: ArrayMesh = _src[kind]; var o := ArrayMesh.new()
	for i in m.get_surface_count():
		var n := m.surface_get_material(i).resource_name; if n == "beard" and not beard: continue
		var a := m.surface_get_arrays(i)
		if f > 0: var s: Array = _shapes(kind, m, i)[f - 1]; for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT]: a[k] = s[k]
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], Props.simpler(m, i)); o.surface_set_name(o.get_surface_count() - 1, n)      # not packed: a packed mesh does not follow the skeleton, the head stayed behind when somebody bent down
		if n == "eyes":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b := AABB(v[0], Vector3.ZERO)
			for p in v: b = b.expand(p)
			_eyes[kind + str(f)] = Vector3(0, b.get_center().y, b.end.z)
	_heads[key] = o; return o
static var _open := {}           # the unpacked faces of the last kinds: unpacking is the slow part
static func _shapes(kind: String, m: ArrayMesh, i: int) -> Array:
	var k := "%s %d" % [kind, i]
	if not _open.has(k):
		while _open.size() > 11: _open.erase(_open.keys()[0])
		_open[k] = m.surface_get_blend_shape_arrays(i)
	return _open[k]
static func hair(kind: String, h: String, flowers := false) -> Mesh:
	if h == "": return null
	if Folk.WRAPS.has(h): return Folk.wrap(kind, h)
	if not _hair.has(kind):
		var q: Node = load(DIR + "hair_%s.glb" % kind).instantiate(); var d := {}
		for i: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false): d[String(i.name)] = i.mesh
		_hair[kind] = d; q.free()
	var m: ArrayMesh = _hair[kind].get(h); if flowers or m == null or m.surface_get_material(m.get_surface_count() - 1).resource_name != "flower": return m
	if not _hair[kind].has(h + "-"): var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0), [], Props.simpler(m, 0)); o.surface_set_material(0, m.surface_get_material(0)); _hair[kind][h + "-"] = o
	return _hair[kind][h + "-"]
static func ink(c: Color, k: int) -> Color:      # the second colour of the cloth
	if c.get_luminance() < 0.42: return [CREAM, GOLD, c.lightened(0.45), CREAM][k]
	return [c.darkened(0.50), Color(0.52, 0.10, 0.16), c.darkened(0.35), Color(0.14, 0.18, 0.40)][k]
static func cloth(m: StandardMaterial3D, p: String, c: Color) -> void:
	m.detail_enabled = true; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX; m.detail_albedo = _ink(p, c); m.set_meta("print", p); m.set_meta("ink", c)
static var _inks := {}
static func _ink(p: String, c: Color) -> Texture2D:      # the pattern is white with alpha; the ink is painted in once per colour, 128 dots are enough
	var k := p + c.to_html(false)
	if not _inks.has(k):
		var im := tex("pat_%s.png" % p).get_image(); if im.is_compressed(): im.decompress()
		im.clear_mipmaps(); im.convert(Image.FORMAT_RGBA8); im.resize(128, 128, Image.INTERPOLATE_BILINEAR); var d := im.get_data().to_int32_array(); var q := c.r8 | c.g8 << 8 | c.b8 << 16
		for i in d.size(): d[i] = d[i] & 0xFF000000 | q
		im = Image.create_from_data(128, 128, false, Image.FORMAT_RGBA8, d.to_byte_array()); im.generate_mipmaps(); _inks[k] = ImageTexture.create_from_image(im)
	return _inks[k]
static func _std(k: String, f: Callable) -> StandardMaterial3D:
	if not _mats.has(k): var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; f.call(m); _mats[k] = m
	return _mats[k]
static func _cards(m: StandardMaterial3D, t: String, cut: float, c: Color) -> void: m.albedo_texture = tex(t); m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = cut; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.62
const PIC := {"horseshoe": "short04", "topi": "short04", "turban": "short04", "bun": "ponytail01", "plait": "ponytail01", "veil": "ponytail01", "kufi": "short04", "cap": "short04", "sunhat": "short04", "caphair": "ponytail01", "sunhair": "long01"}

## Puts head and hair on a body that was just made.
static func build(r: CharacterRig, kind: String) -> void:
	var t := r.tints; var w: Dictionary = t.who; var full: bool = String(w.m).trim_suffix("_g") == "full"; var par := r.mesh.get_parent(); var hc: Color = t.get("hair", w.c)
	r.head = MeshInstance3D.new(); r.head.name = "head"; r.head.mesh = head(kind, w.f, full); r.hair = MeshInstance3D.new(); r.hair.name = "hair"; r.hair.mesh = hair(kind, w.h, w.fl)
	for o: MeshInstance3D in [r.head, r.hair]: par.add_child(o); o.transform = r.mesh.transform; o.skin = r.mesh.skin; o.skeleton = r.mesh.skeleton
	var tone: Color = t.get("skin", TONES[w.t]); var mark: String = "short" + String(w.m).substr(4) if full else w.m
	for i in r.head.mesh.get_surface_count():
		match (r.head.mesh as ArrayMesh).surface_get_name(i):
			"skin": r.head.set_surface_override_material(i, _std("skin %s %s %s" % [w.p, mark, tone.to_html()], func(m): m.albedo_texture = tex("skin_%s.jpg" % w.p); m.albedo_color = tone; m.roughness = 0.52; m.normal_enabled = true; m.normal_texture = tex("skin_%s_n.jpg" % w.p); if mark != "": m.detail_enabled = true; m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX; m.detail_albedo = tex("mark_%s.png" % mark)))
			"eyes": r.head.set_surface_override_material(i, _std("eyes", func(m): m.albedo_texture = tex("eye.jpg"); m.roughness = 0.08))
			"beard": r.head.set_surface_override_material(i, _std("beard " + hc.to_html(), func(m): _cards(m, "beard.png", 0.45, hc)))
	if r.hair.mesh:
		for i in r.hair.mesh.get_surface_count():
			match r.hair.mesh.surface_get_material(i).resource_name:
				"hair": var p: String = PIC.get(w.h, w.h); r.hair.set_surface_override_material(i, _std("hair %s %s" % [p, hc.to_html()], func(m): _cards(m, "hair_%s.png" % p, 0.35, hc)))
				"flower": r.hair.set_surface_override_material(i, _std("flower", func(m): m.roughness = 0.8))
				"cloth": var c: Color = w.hc if w.hc.a > 0 else (t.get("bottom", CREAM) if kind in ["woman_sari", "woman_elder"] else t.get("accent", CREAM)); r.hair.set_surface_override_material(i, _std("wrap " + c.to_html(), func(m): m.albedo_color = c; m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED))
	if w.g > 0: _glasses(r, kind, w)
	Folk.finish(r, kind)
	shape(r, w.w)
## Thin, heavy, broad, narrow: the skeleton is widened, the head keeps its size.
static func shape(r: CharacterRig, q: Array) -> void:
	r.skel.scale = Vector3(q[0], 1, q[1]); var s := func(b: String, v: Vector3): r.skel.set_bone_pose_scale(r.skel.find_bone(b), v)
	var belly := Vector3(1.0 + 0.10 * q[2], 1, 1.0 + 0.24 * q[2]); s.call("spine", belly); s.call("chest", Vector3.ONE / belly); s.call("head", Vector3(q[3] / q[0], q[4], (q[3] * 0.5 + 0.5) / q[1]))
static func _glasses(r: CharacterRig, kind: String, w: Dictionary) -> void:
	var c: Color = RIM[w.g - 1]; var k := "glasses" + c.to_html()
	if not _mats.has(k):
		var b := MeshBuilder.new(); var y := Vector3(0, 0, 0.016)
		for s in [-1, 1]:
			var m := y + Vector3(s * 0.033, -0.003, 0); for q in [[0, 0.015, 0.050, 0.003], [0, -0.015, 0.044, 0.002], [-0.024, 0, 0.002, 0.030], [0.024, 0, 0.002, 0.030]]: b.box("gloss", m + Vector3(q[0], q[1], 0), Vector3(q[2], q[3], 0.005), c)
			b.box("gloss", y + Vector3(s * 0.0665, 0.008, -0.052), Vector3(0.003, 0.005, 0.108), c)
		b.box("gloss", y + Vector3(0, 0.006, 0), Vector3(0.016, 0.0035, 0.005), c); _mats[k] = b.commit()
	var a := BoneAttachment3D.new(); a.bone_name = "head"; r.skel.add_child(a); var o := MeshInstance3D.new(); o.mesh = _mats[k]; o.position = _eyes[kind + str(w.f)] - r.skel.get_bone_global_rest(r.skel.find_bone("head")).origin; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = Lite.near(true); a.add_child(o); r.rims = o
