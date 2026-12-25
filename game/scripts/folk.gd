class_name Folk
## Everybody who lives in an Indian street, and those who visit: Hindus, Muslims, Christians, Sikhs, travellers from abroad, office people with
## their card on a ribbon, people with fine clothes, young women in jeans, and people who carry things. Each with the clothes, the names and the words that are theirs.
const FAITH := {"Imran": "muslim", "Ayesha": "muslim", "Yusuf": "muslim", "Fathima": "muslim", "Rafiq": "muslim", "Salim": "muslim", "Bashir": "muslim", "Tariq": "muslim", "Nasreen": "muslim", "Rubina": "muslim", "Yasin": "muslim", "Shazia": "muslim", "Parveena": "muslim", "Jose": "christian", "Louis": "christian", "Marie": "christian", "Mary": "christian", "Rosy": "christian", "Grace": "christian", "Lalrin": "christian", "Gurpreet": "sikh", "Harjit": "sikh", "Manpreet": "sikh", "Simran": "sikh", "Jaspreet": "sikh", "Balwinder": "sikh", "Ranjit": "sikh", "Parminder": "sikh"}
const NAME := {"muslim": [["Basheer", "Nazeer", "Kareem", "Rahim", "Ismail", "Sadiq", "Haneef", "Farhan"], ["Farida", "Zainab", "Rehana", "Noor", "Ameena", "Salma", "Shabana", "Mumtaz"]], "christian": [["Joseph", "Thomas", "Anthony", "Francis", "George", "Xavier"], ["Mercy", "Stella", "Rosy", "Philomina", "Teresa", "Jenifer"]], "sikh": [["Harpreet", "Gurmeet", "Amarjit", "Kuldeep"], ["Amrit", "Navneet", "Harleen", "Kirandeep"]]}
## Travellers: [names of men, names of women, skins, hairs, where from]
const ABROAD := [
	[["Lucas", "Hans", "Oliver", "Pierre", "Erik"], ["Emma", "Chloe", "Olga", "Sofia", "Ingrid"], [Color(1.16, 0.98, 0.88), Color(1.12, 0.94, 0.84), Color(1.18, 0.96, 0.84)], [Color(0.98, 0.78, 0.46), Color(0.72, 0.52, 0.30), Color(0.78, 0.36, 0.16), Color(0.42, 0.29, 0.20)], ["Berlin", "Lyon", "Oslo", "Leeds", "Porto"]],
	[["Kenji", "Wei", "Minho", "Haruto"], ["Yuki", "Mei", "Jiwoo", "Linh"], [Color(1.08, 0.92, 0.76), Color(1.02, 0.85, 0.70)], [Color(0.14, 0.12, 0.13), Color(0.18, 0.14, 0.13)], ["Osaka", "Taipei", "Busan", "Hanoi"]],
	[["Kwame", "Tunde", "Marcus", "Sipho"], ["Amara", "Zola", "Nia", "Efua"], [Color(0.40, 0.29, 0.23), Color(0.47, 0.34, 0.27), Color(0.55, 0.41, 0.33)], [Color(0.13, 0.11, 0.11)], ["Accra", "Lagos", "Durban", "Nairobi"]],
	[["Mateo", "Diego", "Omar", "Karim"], ["Camila", "Lucia", "Leila", "Valentina"], [Color(0.98, 0.80, 0.66), Color(0.92, 0.74, 0.60)], [Color(0.20, 0.15, 0.13), Color(0.32, 0.22, 0.16)], ["Lima", "Bogota", "Cairo", "Madrid"]]]
const WORDS := {
	"foreign": ["Excuse me, is this the way to the beach?", "So many horns! I love it.", "One more photo, please. The light is perfect.", "Too spicy! ... Can I have another one?", "How do you cross this road?", "Hello! Vanakkam! Did I say it right?", "My map says we are in the sea.", "Is it one rupee or one hundred?", "The coffee here is the best of my trip."],
	"muslim": ["Assalamu alaikum.", "Inshallah, tomorrow.", "Mashallah, what a fine day."], "christian": ["God bless you.", "Choir practice is at six.", "See you on Sunday."], "sikh": ["Sat sri akal!", "Come, eat with us, there is enough for all."],
	"office": ["I have a call in five minutes.", "The lift is broken again. Eleven floors!", "Send me the file. No, the final final one.", "Where did I put my card? Ah. Around my neck."],
	"rich": ["The driver is late again.", "I only came for the mangoes.", "Call the bank and say I will be there at four."], "modern": ["Wait, I look for the right filter.", "We go for momos after class?", "This song again! Listen.", "My exam is tomorrow and I am here. Perfect."],
	"load": ["Side, side! Heavy!", "Careful, it is full.", "Only two more streets.", "Move a little, brother."]}
const FINE := [Color(0.46, 0.05, 0.14), Color(0.04, 0.20, 0.24), Color(0.10, 0.10, 0.26), Color(0.62, 0.46, 0.14), Color(0.88, 0.80, 0.62), Color(0.22, 0.06, 0.24), Color(0.04, 0.26, 0.14)]
const SCARF := [Color(0.90, 0.86, 0.78), Color(0.12, 0.13, 0.20), Color(0.55, 0.30, 0.36), Color(0.26, 0.42, 0.42), Color(0.68, 0.60, 0.72), Color(0.42, 0.10, 0.18), Color(0.76, 0.66, 0.54), Color(0.05, 0.05, 0.06)]
const WRAPS := {"scarf": "", "burqa": "", "niqab": "", "kufi": "short04", "cap": "short04", "sunhat": "short04", "caphair": "ponytail01", "sunhair": "long01"}      # what is wound or worn on the head -> the hair that still shows
const LOADS := ["sack", "basket", "pots", "case", "gas", "bags"]

## Who this is, decided once from the number: a faith or "foreign", then a way of life. Only the name and the clothes depend on it, never the character.
static func settle(b: Brain, state: String) -> void:
	var f := b.look.begins_with("woman"); var h := absi(hash([b.id, "folk"])) % 1000; var u := absi(hash([b.id, "way"])) % 1000; var o := []; var who := String(FAITH.get(b.name, ""))
	if b.job == "tourist" and u < 620: b.look = "woman_tee" if f else ("man_tee" if h % 3 else "man_shirt"); b.folk = PackedStringArray(["foreign"]); var A: Array = ABROAD[_land(b.id)]; var L: Array = A[int(f)]; b.name = L[h % L.size()]; return
	if who == "":
		var m: int = {"Kerala": 200, "Telangana": 170, "Uttar Pradesh": 180, "West Bengal": 200, "Jammu and Kashmir": 500}.get(state, 110); var c: int = {"Kerala": 160, "Goa": 220, "Puducherry": 100, "Meghalaya": 500, "Mizoram": 600, "Nagaland": 600}.get(state, 70); var s: int = {"Punjab": 480, "Haryana": 120, "Chandigarh": 300, "Delhi": 60}.get(state, 25)
		who = "muslim" if h < m else ("christian" if h < m + c else ("sikh" if h < m + c + s else "")); if who != "": var L: Array = NAME[who][int(f)]; b.name = L[u % L.size()]
	if who != "": o.append(who)
	if b.job in ["office worker", "bank clerk"]: o.append("office")
	elif b.job in ["home maker", "retired", "shopkeeper", "tourist"] and u % 100 < 14:
		o.append("rich"); if not f: b.look = "man_formal" if h % 2 else "man_kurta"
	elif f and b.job == "student" and who != "muslim" and u % 100 < 62: o.append("modern"); b.look = "woman_tee"
	elif b.job in ["labourer", "home maker", "street vendor", "farmer", "driver", "retired", "worker"] and u % 100 < 45: o.append("load")
	if who == "muslim":
		if f: o.append("burqa" if u % 10 < 3 else ("niqab" if u % 10 == 3 else ("scarf" if u % 10 < 9 else ""))); b.look = "woman_elder" if o[-1] in ["burqa", "niqab"] else ("woman_salwar" if b.look != "woman_sari" or h % 2 else b.look)
		elif h % 10 < 6: o.append("kufi"); if h % 10 < 3 and not "office" in o and not b.job in ["police", "traffic police", "postman", "security guard", "doctor", "fireman"]: b.look = "man_kurta"
	b.folk = PackedStringArray(o)
static func _land(id: int) -> int: return absi(hash([id, "land"])) % ABROAD.size()
static func is_(b: Brain, k: String) -> bool: return k in b.folk
## Something they would say, or "".
static func words(b: Brain, r: RandomNumberGenerator, loaded := false) -> String:
	if loaded: return WORDS.load[r.randi() % WORDS.load.size()]
	var L := []; for k in b.folk: L.append_array(WORDS.get(k, []))
	return L[r.randi() % L.size()] if L.size() > 0 else ""

## The clothes that go with it: changes the tints made by People.wear.
static func put_on(t: Dictionary, k: PackedStringArray, seed_: int) -> void:
	var w: Dictionary = t.who; var f: bool = People.fem(w.k); var r := RandomNumberGenerator.new(); r.seed = hash([seed_, "folk"]); var x := []; var uni: bool = false
	if "muslim" in k or "christian" in k or "foreign" in k or "sikh" in k:
		if f and w.m in ["sindoor", "dot", "big", "sandal", "small"]: w.m = ""      # no mark on the forehead
		w.fl = w.fl and "christian" in k
	if "foreign" in k:
		var A: Array = ABROAD[_land(seed_)]; t.skin = A[2][r.randi() % A[2].size()]; w.c = A[3][r.randi() % A[3].size()]; w.m = "lips" if f and r.randf() < 0.3 else ("" if f else ["", "", "stubble", "shadow", "short"][r.randi() % 5]); w.h = ["long01", "bob01", "bob02", "ponytail01", "braid01", "sunhair", "caphair"][r.randi() % 7] if f else ["short01", "short02", "short04", "afro01", "sunhat", "cap", "short02"][r.randi() % 7]; w.hc = [Color(0.90, 0.82, 0.62), Color(0.80, 0.72, 0.55), Color(0.62, 0.16, 0.12), Color(0.16, 0.26, 0.42)][r.randi() % 4] if WRAPS.has(w.h) else Color.TRANSPARENT; w.g = 1 + r.randi() % 3 if r.randf() < 0.25 else 0
		t.top = [Color(0.30, 0.62, 0.66), Color(0.95, 0.93, 0.88), Color(0.90, 0.46, 0.36), Color(0.62, 0.70, 0.44), Color(0.95, 0.78, 0.36), Color(0.52, 0.62, 0.86)][r.randi() % 6]; t.bottom = [Color(0.72, 0.64, 0.50), Color(0.50, 0.60, 0.74), Color(0.40, 0.44, 0.34), Color(0.86, 0.83, 0.76)][r.randi() % 4]; if r.randf() < 0.8: x.append("pack")
		if r.randf() < 0.6: x.append("camera")
	if "sikh" in k and not f: w.h = "turban"; w.hc = [Color(0.10, 0.18, 0.42), Color(0.86, 0.36, 0.08), Color(0.50, 0.06, 0.12), Color(0.06, 0.06, 0.08), Color(0.92, 0.90, 0.84), Color(0.14, 0.36, 0.24)][r.randi() % 6]; w.m = "full" + ("_g" if w.c.r > 0.5 else "")
	if "sikh" in k and f and w.k != "woman_tee" and r.randf() < 0.6: w.h = "veil"
	if "christian" in k: x.append("cross"); if f and w.h == "veil": w.h = "bun"
	if "kufi" in k: w.h = "kufi"; w.hc = [Color(0.96, 0.95, 0.92), Color(0.96, 0.95, 0.92), Color(0.90, 0.87, 0.78), Color(0.12, 0.13, 0.16)][r.randi() % 4]; if r.randf() < 0.45: w.m = "short" + ("_g" if w.c.r > 0.5 else "")
	if "kufi" in k and w.k == "man_kurta": t.top = People.PALE[r.randi() % 3]; t.bottom = Color(0.96, 0.95, 0.90); t.accent = t.top; w.a = ""
	if "burqa" in k or "niqab" in k: w.h = "niqab" if "niqab" in k else "burqa"; var c: Color = [Color(0.040, 0.040, 0.048), Color(0.040, 0.040, 0.048), Color(0.06, 0.07, 0.14), Color(0.16, 0.09, 0.10)][r.randi() % 4]; t.top = c; t.bottom = c; t.accent = c; w.hc = c; w.a = ""; w.d = ""; w.m = ""
	elif "scarf" in k: w.h = "scarf"; w.hc = SCARF[r.randi() % SCARF.size()]; w.fl = false
	if "office" in k: x.append("card"); w.g = 1 + r.randi() % 4 if w.g == 0 and r.randf() < 0.65 else w.g
	if "rich" in k: t.top = FINE[r.randi() % FINE.size()]; x.append("gold"); w.a = ["buti", "paisley", ""][r.randi() % 3]; if f: t.bottom = FINE[r.randi() % FINE.size()]; t.top = People.GOLD; t.accent = People.GOLD if r.randf() < 0.5 else t.bottom.lightened(0.3)
	if "rich" in k and w.k == "man_formal": t.top = Color(0.97, 0.97, 0.98); t.bottom = Color(0.07, 0.07, 0.10); w.a = ""; x.append("watch")
	if "modern" in k: w.h = ["long01", "bob01", "bob02", "ponytail01"][r.randi() % 4]; w.m = ["kajal", "lips", ""][r.randi() % 3]; w.c = [w.c, Color(0.34, 0.20, 0.13), Color(0.44, 0.18, 0.12)][r.randi() % 3]; x.append(["sling", "phones", "sling"][r.randi() % 3])
	w["x"] = x

# --- what is wound around the head ------------------------------------------------------------------
static var _made := {}
static var _prof := {}
## How far the body reaches at a height and in a direction (0 is the front), measured on the rest pose without the arms: [first height, table of 32 directions]
static func profile(kind: String) -> Dictionary:
	if _prof.has(kind): return _prof[kind]
	var V := PackedVector3Array(); var m: Node = load(CharacterRig.DIR % kind).instantiate(); var mi: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]; var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]; var J := {}
	for b in ["hips", "spine", "chest", "neck", "head", "upperarm_L"]: J[b] = sk.get_bone_global_rest(sk.find_bone(b)).origin
	for i in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[0]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var n := B.size() / v.size()
		for k in v.size():
			var arm := 0.0; for j in n: var b := B[k * n + j]; if b >= 7 and b <= 11 or b >= 18 and b <= 22 or (b == 6 or b == 17) and v[k].y < J.chest.y + 0.10: arm += W[k * n + j]
			if arm < 0.5: V.append(v[k])
	m.free(); var H: ArrayMesh = People.head(kind, 0, false); for i in H.get_surface_count(): V.append_array(H.surface_get_arrays(i)[0])
	var top := 0.0; for p in V: top = maxf(top, p.y)
	var N := 32; var y0 := 0.80; var dy := 0.02; var rows := int((top - y0) / dy) + 2; var T := []; for i in rows: var q := PackedFloat32Array(); q.resize(N); T.append(q)
	for p in V:
		var i := int((p.y - y0) / dy + 0.5); if i < 0 or i >= rows: continue
		var z := p.z - _axis(J, p.y); var a := posmod(int(round(atan2(p.x, z) / TAU * N)), N); var q := Vector2(p.x, z).length(); T[i][a] = maxf(T[i][a], q)
	for i in rows:      # fill the gaps from the neighbours
		for s in 8:
			for a in N: if T[i][a] <= 0.0: T[i][a] = maxf(T[i][(a + 1) % N], T[i][(a + N - 1) % N]) * 0.98
	_prof[kind] = {"T": T, "y0": y0, "dy": dy, "top": top, "J": J, "eye": People._eyes.get(kind + "0", Vector3(0, top - 0.11, 0.1))}; return _prof[kind]
static func _axis(J: Dictionary, y: float) -> float: return lerpf(J.chest.z, J.head.z + 0.01, smoothstep(J.chest.y, J.head.y, y))
static func reach(P: Dictionary, y: float, a: float) -> float:
	var T: Array = P.T; var f := clampf((y - P.y0) / P.dy, 0, T.size() - 1.001); var i := int(f); var g := fposmod(a / TAU * 32.0, 32.0); var j := int(g) % 32; var o := 0.0
	for d in [-1, 0, 1, 2]: var q := clampi(i + d, 0, T.size() - 1); o = maxf(o, lerpf(T[q][j], T[q][(j + 1) % 32], g - int(g)) * (1.0 if d in [0, 1] else 0.97))
	return o
class Drape:      # a cloth with bones: rings from top to bottom
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var X := PackedInt32Array(); var B := PackedInt32Array(); var W := PackedFloat32Array(); var J: Dictionary
	func _bones(y: float, only := -1) -> void:
		if only >= 0: B.append_array([only, 0, 0, 0]); W.append_array([1.0, 0.0, 0.0, 0.0]); return
		var S := [[4, J.head.y + 0.03], [3, J.neck.y + 0.02], [2, J.chest.y + 0.05], [1, J.spine.y], [0, J.hips.y]]; var a := 0; while a < 4 and y < S[a][1]: a += 1
		if a == 0: B.append_array([4, 0, 0, 0]); W.append_array([1.0, 0.0, 0.0, 0.0]); return
		var k := clampf((S[a - 1][1] - y) / maxf(0.01, S[a - 1][1] - S[a][1]), 0, 1); B.append_array([S[a - 1][0], S[a][0], 0, 0]); W.append_array([1.0 - k, k, 0.0, 0.0])
	func grid(P: Array, c: Callable, only := -1) -> void:      # P: rows of points
		var o := V.size(); var n: int = P[0].size()
		for i in P.size():
			for j in n:
				var p: Vector3 = P[i][j]; var du: Vector3 = P[i][mini(j + 1, n - 1)] - P[i][maxi(j - 1, 0)]; var dv: Vector3 = P[mini(i + 1, P.size() - 1)][j] - P[maxi(i - 1, 0)][j]; var q := du.cross(dv); q = q.normalized() if q.length() > 1e-9 else Vector3.UP; V.append(p); N.append(q); U.append(Vector2(float(j) / n, float(i) / P.size())); C.append(c.call(i, j)); _bones(p.y, only)
		for i in P.size() - 1:
			for j in n - 1: var a := o + i * n + j; X.append_array([a, a + n, a + 1, a + 1, a + n, a + n + 1])
	func arrays() -> Array: var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = X; a[Mesh.ARRAY_BONES] = B; a[Mesh.ARRAY_WEIGHTS] = W; return a
static func wrap(kind: String, h: String) -> ArrayMesh:
	var key := kind + h; if _made.has(key): return _made[key]
	var P := profile(kind); var J: Dictionary = P.J; var S := Drape.new(); S.J = J; var o := ArrayMesh.new(); var base: String = WRAPS[h]; var eye: Vector3 = P.eye; var top: float = P.top
	if base != "" and not People.fem(kind) and base in ["ponytail01", "long01"]: base = "short04"
	if base != "":
		var src := People.hair(kind, base); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(0), [], Props.simpler(src, 0)); o.surface_set_material(0, src.surface_get_material(0))
	var white := func(_i, _j) -> Color: return Color.WHITE
	if h in ["scarf", "burqa", "niqab"]:
		var chin := eye.y - 0.112; var mid := (eye.y + 0.052 + chin) / 2 ; var hh := (eye.y + 0.052 - chin) / 2 + 0.012; var low: float = J.chest.y + 0.09 if h == "scarf" else J.hips.y - 0.04; var ys := []; var y := top + 0.012
		while y > low: ys.append(y); y -= 0.018 if y > J.neck.y else 0.030
		ys.append(low); var M := 40; var R := []; var prev := PackedFloat32Array(); prev.resize(M + 1)
		for i in ys.size():
			var row := []; y = ys[i]; var open := 0.0; var z := (y - mid) / hh; if absf(z) < 1.0: open = 0.90 * sqrt(1.0 - z * z)
			if h == "niqab" and (y < eye.y - 0.022 or y > eye.y + 0.024): open = 0.0
			for j in M + 1:
				var a := lerpf(open, TAU - open, float(j) / M); var side := sin(a); var q := 0.004 if i == 0 else reach(P, y, a) + 0.016 + 0.010 * maxf(0.0, -cos(a)) * smoothstep(J.neck.y, top, y)
				if y < chin: q = maxf(q, prev[j] * (0.992 if y > J.chest.y + 0.12 else 1.0))      # hangs, does not follow the neck
				if y < J.chest.y + 0.10 and h != "scarf": var g := smoothstep(J.chest.y + 0.10, J.hips.y, y); var e := 1.0 / sqrt(pow(sin(a) / lerpf(0.235, 0.335, g), 2) + pow(cos(a) / lerpf(0.16, 0.215, g), 2)); q = maxf(q, e)
				if h == "scarf" and y < J.neck.y: q = minf(q, lerpf(0.30, absf(J.upperarm_L.x) + 0.005, smoothstep(J.neck.y + 0.02, J.neck.y - 0.05, y)) / maxf(0.35, absf(side)))
				if h == "scarf" and y < J.neck.y: q *= 1.0 + 0.012 * sin(a * 9.0 + y * 20.0)      # folds
				elif y < J.neck.y: q *= 1.0 + 0.018 * sin(a * 11.0) * smoothstep(J.neck.y, low, y)
				prev[j] = q; var yy := y - (0.055 * maxf(0.0, cos(a)) - 0.02 * absf(side) if h == "scarf" and i == ys.size() - 1 else 0.0); row.append(Vector3(sin(a) * q, yy, cos(a) * q + _axis(J, y)))
			R.append(row)
		S.grid(R, func(i, _j) -> Color: return Color.WHITE.darkened(0.10 * absf(sin(i * 1.3)) if ys[i] < J.neck.y else 0.0))
	else:
		var T := {}; var hv: PackedVector3Array = People.hair(kind, base).surface_get_arrays(0)[0]; var ht := top; for p in hv: ht = maxf(ht, p.y)
		var rim := eye.y + (0.062 if h != "kufi" else 0.070); var M := 28; var r0 := 0.0; var ax := _axis(J, eye.y + 0.05); var rr := PackedFloat32Array(); rr.resize(M + 1)
		for p in hv: if p.y > rim - 0.01 and p.y < rim + 0.06: var a := posmod(int(round(atan2(p.x, p.z - ax) / TAU * M)), M); rr[a] = maxf(rr[a], Vector2(p.x, p.z - ax).length())
		for j in M: rr[j] = maxf(rr[j], maxf(reach(P, rim + 0.01, j * TAU / M), reach(P, rim + 0.05, j * TAU / M))) + 0.006
		var sm := rr.duplicate(); for j in M: rr[j] = maxf((sm[j] * 2 + sm[(j + 1) % M] + sm[(j + M - 1) % M]) / 4.0, sm[j] - 0.004)
		rr[M] = rr[0]; var F := [[0.0, 1.0], [0.30, 0.985], [0.60, 0.93], [0.80, 0.80], [0.93, 0.55], [1.0, 0.02]] if h != "kufi" else [[0.0, 1.0], [0.55, 0.985], [0.86, 0.95], [0.95, 0.80], [1.0, 0.45], [1.01, 0.02]]; F.reverse()
		var ring := func(k: float, y: float, d := 0.0) -> Array:
			var row := []; for j in M + 1: row.append(Vector3(sin(j * TAU / M) * (rr[j] * k + d), y, cos(j * TAU / M) * (rr[j] * k + d) + ax))
			return row
		S.grid(F.map(func(q): return ring.call(q[1], lerpf(rim, ht + 0.014, q[0]))), white, 4)
		if h.begins_with("sun"):
			S.grid([[1.0, 0.0], [1.35, -0.006], [1.75, -0.026], [1.72, -0.032], [1.0, -0.006]].map(func(q): return ring.call(q[0], rim + q[1])), white, 4); S.grid([ring.call(1.0, rim + 0.035, 0.003), ring.call(1.0, rim + 0.002, 0.003)], func(_i, _j) -> Color: return Color(0.35, 0.22, 0.14), 4)
		elif h.begins_with("cap"):
			var pk := []
			for i in 5:
				var row := []; for j in 13: var a := lerpf(-1.0, 1.0, j / 12.0); var e: float = rr[posmod(int(round(a / TAU * M)), M)] + 0.075 * i / 4.0 * sqrt(maxf(0.0, 1.0 - pow(a / 1.02, 2))); row.append(Vector3(sin(a) * e, rim + 0.004 - 0.016 * i / 4.0 - 0.012 * a * a, cos(a) * e + ax))
				pk.append(row)
			S.grid(pk, func(_i, _j) -> Color: return Color(0.82, 0.82, 0.82), 4)
	var m := StandardMaterial3D.new(); m.resource_name = "cloth"; o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, S.arrays()); o.surface_set_material(o.get_surface_count() - 1, m); _made[key] = o; return o

# --- what hangs on the body, near only ---------------------------------------------------------------
static func _front(P: Dictionary, x: float, y: float, d: float) -> Vector3:
	var q := 0.12; for i in 3: q = sqrt(maxf(0.0004, pow(reach(P, y, atan2(x, q)), 2) - x * x))
	return Vector3(x, y, _axis(P.J, y) + q + d)
static func finish(r: CharacterRig, kind: String) -> void:
	var X: Array = r.tints.who.get("x", []); if X.is_empty(): return
	var key := "x " + kind + str(X)
	if not _made.has(key):
		var P := profile(kind); var J: Dictionary = P.J; var b := MeshBuilder.new(); var h := MeshBuilder.new(); var c: Vector3 = J.chest; var some := false
		var at := func(x: float, y: float, d := 0.008) -> Vector3: return _front(P, x, y, d) - c
		var ribbon := func(L: Array, w: float, col: Color, mat := "cloth") -> void:      # a band lying on the clothes; L: [x, y] from top to bottom
			for i in L.size() - 1:
				var A: Vector3 = at.call(L[i][0], L[i][1]); var B: Vector3 = at.call(L[i + 1][0], L[i + 1][1]); var s := (B - A).normalized().cross(Vector3.BACK).normalized() * w / 2; b.quad(mat, A + s, A - s, B - s, B + s, col); b.quad(mat, B + s, B - s, A - s, A + s, col)
		var ny: float = J.neck.y; for x in X:
			match x:
				"card":
					for s in [-1, 1]: ribbon.call([[s * 0.072, ny + 0.012], [s * 0.066, ny - 0.03], [s * 0.052, ny - 0.09], [s * 0.030, ny - 0.17], [s * 0.004, ny - 0.255]], 0.014, Color(0.80, 0.05, 0.07))
					var q: Vector3 = at.call(0.0, ny - 0.30, 0.012); b.box("gloss", q, Vector3(0.062, 0.090, 0.004), Color(0.95, 0.96, 0.98), "fblrtd"); b.box("paint", q + Vector3(0, 0.034, 0.0025), Vector3(0.062, 0.018, 0.002), Color(0.10, 0.30, 0.62), "f"); b.box("paint", q + Vector3(-0.012, 0.004, 0.0025), Vector3(0.026, 0.032, 0.002), Color(0.55, 0.38, 0.28), "f"); b.box("paint", q + Vector3(0, -0.026, 0.0025), Vector3(0.044, 0.006, 0.002), Color(0.2, 0.2, 0.24), "f")
				"cross":
					for s in [-1, 1]: ribbon.call([[s * 0.062, ny + 0.008], [s * 0.052, ny - 0.03], [s * 0.030, ny - 0.07], [s * 0.003, ny - 0.105]], 0.0035, Color(0.90, 0.72, 0.30), "metal")
					var q: Vector3 = at.call(0.0, ny - 0.125, 0.009); b.box("metal", q, Vector3(0.006, 0.034, 0.004), Color(0.93, 0.74, 0.28), "fblrtd"); b.box("metal", q + Vector3(0, 0.006, 0), Vector3(0.022, 0.006, 0.004), Color(0.93, 0.74, 0.28), "fblrtd")
				"gold":
					for k in 2: for s in [-1, 1]: ribbon.call([[s * 0.066, ny + 0.006 - k * 0.01], [s * 0.056, ny - 0.03 - k * 0.02], [s * 0.034, ny - 0.07 - k * 0.04], [s * 0.002, ny - 0.095 - k * 0.055]], 0.008, Color(0.95, 0.72, 0.20), "metal")
				"camera":
					for s in [-1, 1]: ribbon.call([[s * 0.072, ny + 0.010], [s * 0.066, ny - 0.06], [s * 0.060, ny - 0.16], [s * 0.055, ny - 0.25]], 0.018, Color(0.07, 0.07, 0.08))
					var q: Vector3 = at.call(0.0, ny - 0.29, 0.035); b.box("paint", q, Vector3(0.125, 0.078, 0.055), Color(0.06, 0.06, 0.07), "fblrtd"); b.box("paint", q + Vector3(0, 0.048, 0), Vector3(0.05, 0.022, 0.045), Color(0.06, 0.06, 0.07), "fblrtd"); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), q + Vector3(0, -0.004, 0.025)); b.lathe("gloss", Vector3.ZERO, [Vector2(0.033, 0), Vector2(0.033, 0.045), Vector2(0.026, 0.047), Vector2(0.024, 0.040), Vector2(0, 0.038)], 14, Color(0.08, 0.08, 0.10)); b.xf = Transform3D()
				"pack":
					var col: Color = [Color(0.72, 0.22, 0.12), Color(0.12, 0.32, 0.42), Color(0.30, 0.36, 0.20)][absi(hash(str(r.tints.top))) % 3]; var zb := _axis(J, c.y) - reach(P, c.y, PI) - 0.085 - c.z; b.box("cloth", Vector3(0, 0.02, zb), Vector3(0.30, 0.44, 0.17), col, "fblrtd", true); b.box("cloth", Vector3(0, 0.255, zb + 0.01), Vector3(0.26, 0.05, 0.15), col.darkened(0.25), "fblrtd", true); b.box("cloth", Vector3(0, -0.06, zb - 0.105), Vector3(0.22, 0.20, 0.05), col.darkened(0.15), "fblrtd", true)
					for s in [-1, 1]: ribbon.call([[s * 0.125, ny - 0.030], [s * 0.122, ny - 0.10], [s * 0.135, ny - 0.20], [s * 0.150, ny - 0.29]], 0.036, col.darkened(0.35))
				"sling":
					var L := []; for i in 9: L.append([lerpf(0.105, -0.140, i / 8.0), lerpf(ny - 0.01, ny - 0.42, i / 8.0)])
					ribbon.call(L, 0.014, Color(0.30, 0.17, 0.10)); b.box("cloth", at.call(-0.150, ny - 0.47, 0.02) + Vector3(-0.02, 0, -0.03), Vector3(0.07, 0.15, 0.19), [Color(0.55, 0.28, 0.16), Color(0.80, 0.62, 0.62), Color(0.12, 0.12, 0.14)][absi(hash(str(r.tints.top))) % 3], "fblrtd", true)
				"phones":
					some = true; var e: Vector3 = P.eye - J.head; for s in [-1, 1]: h.box("gloss", Vector3(s * (reach(P, P.eye.y, s * PI / 2) + 0.012), e.y - 0.004, 0.0), Vector3(0.026, 0.062, 0.052), Color(0.92, 0.90, 0.88), "fblrtd", true)
					for i in 10: var a0 := lerpf(-1.62, 1.62, i / 10.0); var a1 := lerpf(-1.62, 1.62, (i + 1) / 10.0); var rx := reach(P, P.eye.y, PI / 2) + 0.012; var ry: float = P.top + 0.02 - P.eye.y; var A := Vector3(sin(a0) * rx, e.y + cos(a0) * ry, 0); var B := Vector3(sin(a1) * rx, e.y + cos(a1) * ry, 0); var z := Vector3(0, 0, 0.012); h.quad("gloss", A - z, A + z, B + z, B - z, Color(0.92, 0.90, 0.88)); h.quad("gloss", B - z, B + z, A + z, A - z, Color(0.3, 0.3, 0.3))
		_made[key] = [b.commit(), h.commit() if some else null]
	for i in 2:
		var m: Mesh = _made[key][i]; if m == null or m.get_surface_count() == 0: continue
		var a := BoneAttachment3D.new(); a.bone_name = ["chest", "head"][i]; r.skel.add_child(a); var o := MeshInstance3D.new(); o.mesh = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = Lite.near(true); a.add_child(o)

# --- what they carry ----------------------------------------------------------------------------------
const POSE := {"sack": "onshoulder", "gas": "onshoulder", "basket": "onhead", "pots": "onhead2", "case": "pull", "bags": ""}
static func load_for(b: Brain) -> String:
	if not "load" in b.folk: return "case" if "foreign" in b.folk and absi(b.id) % 4 == 0 else ("bags" if "rich" in b.folk and absi(b.id) % 2 else "")
	return (["pots", "basket", "bags"] if b.look.begins_with("woman") else ["sack", "gas", "sack", "basket", "bags"])[absi(hash([b.id, "load"])) % (3 if b.look.begins_with("woman") else 5)]
static func give(r: CharacterRig, k: String) -> void:
	if r.freight and is_instance_valid(r.freight): r.freight.queue_free()
	r.freight = null; r.haul = ""; if k == "": return
	var b := MeshBuilder.new(); var bone := "head"; var P := profile(r.tints.who.k if r.tints.has("who") else "man_shirt"); var J: Dictionary = P.J; var top: float = P.top - J.head.y
	match k:
		"basket":
			var c := Color(0.68, 0.48, 0.24); b.lathe("cloth", Vector3(0, top + 0.005, 0.01), [Vector2(0.05, 0), Vector2(0.095, 0.0), Vector2(0.10, 0.025), Vector2(0.05, 0.035)], 14, Color(0.75, 0.16, 0.14)); b.lathe("cloth", Vector3(0, top + 0.03, 0.01), [Vector2(0, 0), Vector2(0.19, 0.0), Vector2(0.24, 0.07), Vector2(0.27, 0.16), Vector2(0.28, 0.165), Vector2(0.26, 0.155), Vector2(0.18, 0.13), Vector2(0, 0.14)], 18, c)
			for i in 14: var a := i * 2.4; var q := 0.035 + 0.17 * sqrt(i / 14.0); b.lathe("paint", Vector3(cos(a) * q, top + 0.155 + 0.02 * (1.0 - i / 14.0), 0.01 + sin(a) * q), [Vector2(0, 0), Vector2(0.034, 0.012), Vector2(0.040, 0.035), Vector2(0.026, 0.062), Vector2(0, 0.068)], 8, [Color(0.86, 0.20, 0.10), Color(0.95, 0.66, 0.12), Color(0.42, 0.60, 0.18)][i % 3])
		"pots":
			for i in 2: var y := top + 0.03 + i * 0.205; var s := 1.0 - 0.22 * i; b.lathe("metal", Vector3(0, y, 0.01), [Vector2(0, 0), Vector2(0.07 * s, 0), Vector2(0.145 * s, 0.06 * s), Vector2(0.155 * s, 0.11 * s), Vector2(0.10 * s, 0.185 * s), Vector2(0.062 * s, 0.205 * s), Vector2(0.075 * s, 0.232 * s), Vector2(0.082 * s, 0.238 * s), Vector2(0.055 * s, 0.215 * s), Vector2(0, 0.20 * s)], 18, Color(0.86, 0.60, 0.26))
			b.lathe("cloth", Vector3(0, top + 0.002, 0.01), [Vector2(0.045, 0), Vector2(0.09, 0.0), Vector2(0.095, 0.022), Vector2(0.05, 0.035)], 14, Color(0.20, 0.40, 0.50))
		"sack", "gas":
			bone = "chest"; var y: float = J.upperarm_L.y - J.chest.y + (0.215 if k == "sack" else 0.225); var x := -0.165
			if k == "sack":
				var c := Color(0.74, 0.64, 0.46); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.2), Vector3(x, y, -0.36)); b.lathe("cloth", Vector3.ZERO, [Vector2(0, 0), Vector2(0.09, 0.005), Vector2(0.150, 0.06), Vector2(0.165, 0.20), Vector2(0.155, 0.40), Vector2(0.165, 0.55), Vector2(0.14, 0.66), Vector2(0.05, 0.715), Vector2(0.075, 0.76), Vector2(0, 0.755)], 14, c); b.xf = Transform3D()
			else:
				var c := Color(0.80, 0.09, 0.07); b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, y, -0.27)); b.lathe("paint", Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.115, 0.0), Vector2(0.115, 0.035), Vector2(0.10, 0.04), Vector2(0.150, 0.07), Vector2(0.158, 0.13), Vector2(0.158, 0.40), Vector2(0.145, 0.47), Vector2(0.06, 0.52), Vector2(0.03, 0.53), Vector2(0.03, 0.56), Vector2(0, 0.56)], 18, c)
				b.lathe("paint", Vector3.ZERO, [Vector2(0.085, 0.49), Vector2(0.095, 0.49), Vector2(0.095, 0.60), Vector2(0.085, 0.60)], 14, c.darkened(0.2)); b.xf = Transform3D()
		"case":
			bone = ""; var c: Color = [Color(0.10, 0.30, 0.42), Color(0.60, 0.12, 0.14), Color(0.20, 0.20, 0.23)][absi(hash(str(r.tints.get("top")))) % 3]; b.xf = Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(-0.27, 0.05, -0.34)); b.box("gloss", Vector3(0, 0.30, 0), Vector3(0.38, 0.54, 0.21), c, "fblrtd", true); for y in [0.16, 0.30, 0.44]: b.box("gloss", Vector3(0, y, 0), Vector3(0.386, 0.02, 0.216), c.lightened(0.12), "fblrtd")
			for s in [-1, 1]: b.box("metal", Vector3(s * 0.08, 0.76, 0.03), Vector3(0.012, 0.40, 0.012), Color(0.7, 0.7, 0.72), "fblrtd"); b.box("paint", Vector3(s * 0.15, 0.0, -0.06), Vector3(0.03, 0.06, 0.06), Color(0.05, 0.05, 0.05), "fblrtd")
			b.box("paint", Vector3(0, 0.96, 0.03), Vector3(0.18, 0.024, 0.024), Color(0.06, 0.06, 0.07), "fblrtd"); b.xf = Transform3D()
		"bags":
			bone = ""; for s in [-1, 1]: var c: Color = [Color(0.86, 0.82, 0.70), Color(0.76, 0.20, 0.30), Color(0.20, 0.46, 0.40)][absi(hash([str(r.tints.get("top")), s])) % 3]; b.box("cloth", Vector3(s * 0.32, 0.46, 0.05), Vector3(0.11, 0.30, 0.30), c, "fblrtd", true); for z in [-0.05, 0.13]: b.box("cloth", Vector3(s * 0.31, 0.68, 0.045 + z * 0.4), Vector3(0.010, 0.16, 0.012), c.darkened(0.3), "fblrtd")
	var o := MeshInstance3D.new(); o.mesh = b.commit(); o.visibility_range_end = 90.0; r.haul = k
	if bone == "": r.add_child(o); r.freight = o
	else: var a := BoneAttachment3D.new(); a.bone_name = bone; r.skel.add_child(a); a.add_child(o); r.freight = a
