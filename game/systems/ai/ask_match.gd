class_name AskMatch extends RefCounted
## Turns a typed question into ideas. English, Tamil script and Tamil in English letters all become one plain
## sound key ("petrol", "pertol", "பெட்ரோல்" -> "petrol"), so spelling hardly matters. No internet, no model, only helper.json.
const TA := {"க": "k", "ங": "n", "ச": "s", "ஞ": "n", "ட": "t", "ண": "n", "த": "t", "ந": "n", "ப": "p", "ம": "m", "ய": "y", "ர": "r", "ல": "l", "வ": "v", "ழ": "l", "ள": "l", "ற": "r", "ன": "n", "ஜ": "s", "ஷ": "s", "ஸ": "s", "ஹ": "h"}
const SIGN := {"ா": "a", "ி": "i", "ீ": "i", "ு": "u", "ூ": "u", "ெ": "e", "ே": "e", "ை": "ai", "ொ": "o", "ோ": "o", "ௌ": "au", "்": ""}
const VOWEL := {"அ": "a", "ஆ": "a", "இ": "i", "ஈ": "i", "உ": "u", "ஊ": "u", "எ": "e", "ஏ": "e", "ஐ": "ai", "ஒ": "o", "ஓ": "o", "ஔ": "au", "ஃ": ""}
const FOLD := [["tch", "s"], ["zh", "l"], ["th", "t"], ["dh", "t"], ["ph", "p"], ["bh", "p"], ["gh", "k"], ["kh", "k"], ["sh", "s"], ["ch", "s"], ["ck", "k"], ["ce", "se"], ["ci", "si"], ["ee", "i"], ["ea", "i"], ["oo", "u"], ["ou", "u"], ["x", "ks"], ["d", "t"], ["b", "p"], ["g", "k"], ["f", "p"], ["j", "s"], ["z", "s"], ["w", "v"], ["q", "k"], ["c", "k"]]
const TAILS := ["ukku", "kku", "ukkum", "kkum", "oda", "kitta", "la", "le", "il", "ilu", "ulla", "ai", "aiyum", "yai", "um", "ah", "a", "u", "ku", "s", "es", "ing", "ed", "unga", "nga", "inka", "unka", "nka", "laya", "va", "ya"]
const TA_TAILS := ["க்கு", "ுக்கு", "ில்", "ிலே", "ில", "ல", "ல்", "ை", "யை", "வை", "ும்", "ுல", "ுங்க", "ங்க", "ா", "வா", "யா"]
var raw := {}                 # exact spelling -> {idea: 1}
var key := {}                 # sound key -> {idea: 1}
var tongue := {}              # exact spelling -> bits: 1 English, 2 Tamil in English letters
var parts := {}               # joined spelling -> number of words
var weak := {}
var bones := {}               # English words without vowels, as in quick typing: phn, brk
var stems := {}               # Tamil verbs without their ending -> {idea: 1}
var short := {}               # wat -> what
var _by := {}                 # first sound -> [keys]
var _memo := {}

func _init(d: Dictionary) -> void:
	for w in d.weak: weak[w] = true
	short = d.short
	for i in 3: _add("", d.glue[i], i)
	for c in d.words: for i in 3: _add(c, d.words[c][i], i)
	for c in d.kinds: for i in 3: _add("@" + c, d.kinds[c].w[i], i)
	for k in key: var f: String = k[0]; if not _by.has(f): _by[f] = []
	for k in key: _by[k[0]].append(k)

func _add(idea: String, words: String, lang: int) -> void:
	for w in words.split(" ", false):
		var j := w.replace("_", ""); parts[j] = maxi(parts.get(j, 0), w.get_slice_count("_")); tongue[j] = int(tongue.get(j, 0)) | (1 << lang)
		if lang == 0 and idea != "" and not "_" in w: var x := bone(j); if x.length() > 2: bones.get_or_add(x, {})[idea] = 1
		if not raw.has(j): raw[j] = {}
		raw[j][idea] = 1; var s := sound(j); if s == "": continue
		if not key.has(s): key[s] = {}
		key[s][idea] = 1; if lang > 0 and idea != "": var m := stem(s); if m.length() > 2 and m != s: stems.get_or_add(m, {})[idea] = 1

## Tamil verbs in one form: thappikka, thappikurathu, thappikanum -> tapi.
const ENDS := ["kuratu", "kiratu", "uratu", "iratu", "aratu", "kiran", "ratu", "vatu", "kanum", "anum", "kalam", "alam", "katuma", "atuma", "ka", "a"]
static func stem(s: String) -> String:
	for e in ENDS: if s.ends_with(e): return s.left(-e.length())
	return s
static func bone(w: String) -> String:
	var r := ""; for c in w: if not c in "aeiou": r += c
	return r
static func is_tamil(t: String) -> bool:
	for c in t: if c.unicode_at(0) >= 0x0B80 and c.unicode_at(0) <= 0x0BFF: return true
	return false
static func latin(t: String) -> String:
	var r := ""; var open := false
	for c in t:
		if SIGN.has(c): r += SIGN[c]; open = false; continue
		if open: r += "a"; open = false
		if TA.has(c): r += TA[c]; open = true
		elif VOWEL.has(c): r += VOWEL[c]
		else: r += c
	return r + ("a" if open else "")
static func sound(t: String) -> String:
	var s := latin(t) if is_tamil(t) else t.to_lower()
	for q in FOLD: s = s.replace(q[0], q[1])
	var r := ""
	for i in s.length():
		var c := s[i]; if r != "" and r[-1] == c or c == "h" and i > 0: continue
		r += c
	if r.length() > 3 and r.ends_with("e"): r = r.left(-1)
	if r.ends_with("y"): r = r.left(-1) + "i"
	return r
static func words_of(t: String) -> PackedStringArray:
	var s := ""
	for c in t.to_lower().left(240):
		var u := c.unicode_at(0)
		if c == "'" or u == 0x2019 or u == 0x200c or u == 0x200d: continue
		s += c if u >= 97 and u <= 122 or u >= 48 and u <= 57 or u >= 0x0B80 and u <= 0x0BFF else " "
	return s.split(" ", false)

## How different two sound keys are. A wrong vowel counts half, two letters in the wrong order count as one mistake.
static func far(a: String, b: String, most: float) -> float:
	var n := a.length(); var m := b.length(); if absi(n - m) > ceili(most * 2): return 99.0
	var p2 := PackedFloat32Array(); var p := PackedFloat32Array(); p.resize(m + 1); p[0] = 0.0
	for j in m: p[j + 1] = p[j] + _w(b[j])
	for i in n:
		var c := PackedFloat32Array(); c.resize(m + 1); c[0] = p[0] + _w(a[i]); var low := c[0]
		for j in m:
			var v := minf(minf(p[j + 1] + _w(a[i]), c[j] + _w(b[j])), p[j] + (0.0 if a[i] == b[j] else (0.5 if _w(a[i]) < 1 and _w(b[j]) < 1 else 1.0)))
			if i > 0 and j > 0 and a[i] == b[j - 1] and a[i - 1] == b[j]: v = minf(v, p2[j - 1] + 0.8)
			c[j + 1] = v; low = minf(low, v)
		if low > most: return 99.0
		p2 = p; p = c
	return p[m]
static func _w(c: String) -> float: return 0.5 if c in "aeiouy" else 1.0
static func _most(n: int) -> float: return 0.0 if n <= 3 else (0.5 if n == 4 else (1.0 if n <= 6 else (1.6 if n <= 9 else 2.2)))

## One word (or some words written together): [ideas, how sure 0..1, exact spelling found].
func look(w: String, joined := 1) -> Array:
	var id := "%d%s" % [joined, w]; if _memo.has(id): return _memo[id]
	var r := _look(w, joined); if _memo.size() > 4000: _memo.clear()
	_memo[id] = r; return r
func _look(w: String, joined: int) -> Array:
	if raw.has(w) and (joined == 1 or parts[w] > 1 or w.length() > 5): return [raw[w], 1.0, w]
	var s := sound(w); if s == "" or joined > 1 and s.length() < 5: return [{}, 0.0, ""]
	if (s.length() > 3 or w.length() > 1 and is_tamil(w)) and key.has(s): return [key[s], 0.9, ""]
	if joined == 1:
		var cut: Array = []
		var tam := is_tamil(w); for q in (TA_TAILS if tam else []): if w.ends_with(q) and w.length() - q.length() >= 2: cut.append(w.left(-q.length())); cut.append(w.left(-q.length()) + "்"); cut.append(w.left(-q.length()) + "ு"); cut.append(w.left(-q.length()) + "ம்")
		for q in ([] if tam else TAILS): if w.ends_with(q) and w.length() - q.length() >= 3: cut.append(w.left(-q.length()))
		for c in cut: if raw.has(c): return [raw[c], 0.88, ""]
		for c in cut: if sound(c).length() > 3 and key.has(sound(c)): return [key[sound(c)], 0.82, ""]
	if joined == 1 and w.length() < 7 and bones.has(bone(w)) and w.length() - bone(w).length() < 2: return [bones[bone(w)], 0.75, ""]
	var m := stem(s); if m != s and m.length() > (2 if joined == 1 else 5) and stems.has(m): return [stems[m], 0.8, ""]
	var most := _most(s.length()) if joined == 1 else minf(_most(s.length()), 1.0); if most <= 0 or joined > 1 and s.length() < 8: return [{}, 0.0, ""]
	var best := 99.0; var hit := {}
	for k in _by.get(s[0], []):
		if k.length() < 4: continue
		var d := far(s, k, minf(most, best)); if d < best: best = d; hit = key[k].duplicate()
		elif d == best and d < 99: hit.merge(key[k])
	if best > most: return [{}, 0.0, ""]
	return [hit, 0.85 - 0.35 * best / maxf(most, 0.1) * (1.0 if s.length() < 7 else 0.6), ""]

## The whole question as pieces: [{w: text, ideas: {}, q: sure, n: words}], the split that explains most.
func read(t: String) -> Dictionary:
	var w := words_of(t); for i in w.size(): w[i] = short.get(w[i], w[i])
	if w.size() > 30: w = w.slice(0, 30)
	var n := w.size(); var best: Array[float] = [0.0]; var from: Array = [null]
	for i in range(1, n + 1):
		var top := -1.0; var how = null
		for k in range(1, mini(7, i) + 1):
			var j := "".join(w.slice(i - k, i)); if k > 4 and not raw.has(j): continue
			var L := look(j, k); var one := k == 1; if L[0].is_empty() and not one: continue
			var q: float = L[1]; var glue: bool = L[0].size() == 1 and L[0].has("")
			var s: float = best[i - k] + q * k * (0.9 if glue else 1.0) + (0.12 * (k - 1) if not one else 0.0)
			if s > top: top = s; how = {"w": " ".join(w.slice(i - k, i)), "j": j, "ideas": L[0], "q": q, "n": k, "at": i - k, "exact": L[2]}
		best.append(top); from.append(how)
	var r: Array = []; var i := n
	while i > 0: r.push_front(from[i]); i = from[i].at
	var en := 0; var tl := 0; var ta := is_tamil(t)
	for q in r:
		var b: int = tongue.get(q.exact, 0); if b == 0: continue
		if b & 3 == 2: tl += 1 if q.exact.length() < 3 else 2
		elif b & 3 == 1 and q.ideas.has(""): en += 2
	return {"bits": r, "words": w, "lang": 2 if ta else (1 if tl > en else 0)}
